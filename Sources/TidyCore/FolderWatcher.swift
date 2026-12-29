import Foundation

// TidyCore/FolderWatcher.swift — watching the chosen folders with FSEvents so
// new files are sorted as they arrive.
// Evidence: __swift5_fieldmd (FolderWatcher{queue: OS_dispatch_queue (private,
// "Tidy.FolderWatcher", .unspecified), stream: OpaquePointer?, handler:
// Unmanaged<Handler>?}; Handler{roots: [URL], changes: @Sendable (URL,
// Set<URL>?) -> ()}) + demangled symbols: watch(_:changes:) 0x100423c04,
// stop() 0x100423f70 (closure 0x1004247f4), Handler.init(roots:changes:)
// 0x100424a00, Handler.receive(_:flags:) 0x100424048 and the @objc FSEvents
// callback 0x1004247e0.

public final class FolderWatcher: @unchecked Sendable {
    public let queue: DispatchQueue
    var stream: OpaquePointer?
    var handler: Unmanaged<Handler>?

    public init() {
        self.queue = DispatchQueue(label: "Tidy.FolderWatcher", qos: .unspecified)
        self.stream = nil
        self.handler = nil
    }

    /// The FSEvents callback (0x1004247e0): the C array of paths (CFStrings,
    /// toll-free bridged here as NSString) and the parallel flags array go to
    /// the Handler as two Swift arrays.
    private static let callback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
        guard let info, let paths, let flags else { return }
        let handler = Unmanaged<Handler>.fromOpaque(info).takeUnretainedValue()
        let raw = UnsafeBufferPointer(start: paths.assumingMemoryBound(to: UnsafeRawPointer?.self), count: count)
        let names: [String] = raw.map { pointer in
            pointer.map { Unmanaged<NSString>.fromOpaque($0).takeUnretainedValue() as String } ?? ""
        }
        let bits = Array(UnsafeBufferPointer(start: flags, count: count))
        handler.receive(names, flags: bits)
    }

    /// Watch the given folders (watch(_:changes:) 0x100423c04): the work runs
    /// on the queue (closure #1 0x100423e20): an earlier stream is stopped,
    /// then a stream is made over the roots' paths — latency 0.3 s, since
    /// now, flags 0x17 (UseCFTypes | NoDefer | WatchRoot | FileEvents) — and
    /// started on the queue. No folders means only the stop.
    public func watch(_ folders: [URL], changes: @escaping @Sendable (URL, Set<URL>?) -> Void) {
        queue.async(group: nil, qos: .unspecified, flags: [], execute: { [self] in
            stop()
            guard !folders.isEmpty else { return }
            let handler = Handler(roots: folders, changes: changes)
            var context = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(handler).toOpaque(),
                                               retain: nil, release: nil, copyDescription: nil)
            let paths = folders.map(\.path) as CFArray
            guard let stream = FSEventStreamCreate(nil, FolderWatcher.callback, &context, paths,
                                                  FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.3,
                                                  FSEventStreamCreateFlags(0x17)) else { return }
            FSEventStreamSetDispatchQueue(stream, queue)
            _ = FSEventStreamStart(stream)
            self.stream = stream
            self.handler = .passRetained(handler)
        })
    }

    /// Stop watching everything (stop() 0x100423f70, inlined at 0x100423e60):
    /// the stream is stopped, invalidated and released, the handler let go.
    public func stop() {
        if let stream {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
            self.stream = nil
        }
        if let handler { handler.release() }
        handler = nil
    }

    deinit {
        stop()
    }
}

/// What the stream is watching and whom to tell.
public final class Handler: @unchecked Sendable {
    public let roots: [URL]
    public let changes: @Sendable (URL, Set<URL>?) -> Void

    public init(roots: [URL], changes: @escaping @Sendable (URL, Set<URL>?) -> Void) {
        self.roots = roots
        self.changes = changes
    }

    /// One batch of events (receive(_:flags:) 0x100424048). A coarse flag
    /// (0xe7: MustScanSubDirs | UserDropped | KernelDropped | EventIdsWrapped
    /// | HistoryDone | RootChanged | Mount/Unmount) marks every root equal
    /// to, under, or above that path for a full scan; a file-level event is
    /// filed under the root that contains it. Every root is then reported:
    /// a rescan or an untouched root as nil, otherwise the changed files.
    func receive(_ paths: [String], flags: [UInt32]) {
        var changed: [String: Set<URL>] = [:]
        var rescans: Set<String> = []
        for (raw, flag) in zip(paths, flags) {
            let url = URL(fileURLWithPath: raw).standardizedFileURL
            let path = url.path
            if flag & 0xe7 != 0 {
                for root in roots {
                    let rootPath = root.path
                    if path == rootPath || path.hasPrefix(rootPath + "/") || rootPath.hasPrefix(path + "/") {
                        rescans.insert(rootPath)
                    }
                }
                continue
            }
            let parent = (path as NSString).deletingLastPathComponent
            if let root = roots.first(where: { parent == $0.path || parent.hasPrefix($0.path + "/") }) {
                changed[root.path, default: []].insert(url)
            } else {
                let again = URL(fileURLWithPath: parent).appendingPathComponent((parent as NSString).lastPathComponent)
                changed[parent, default: []].insert(again)
            }
        }
        for root in roots {
            changes(root, rescans.contains(root.path) ? nil : changed[root.path])
        }
    }
}
