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
    let queue: DispatchQueue
    var stream: OpaquePointer?
    var handler: Unmanaged<Handler>?

    public init() {
        self.queue = DispatchQueue(label: "Tidy.FolderWatcher", qos: .unspecified)
        self.stream = nil
        self.handler = nil
    }

    /// The FSEvents callback (0x1004247e0 → its specialization 0x100424ce4):
    /// with UseCFTypes set, `paths` is one CFArray of CFStrings, not a C array
    /// of pointers — the binary retains it as an NSArray (objc_retain at
    /// 0x100424d1c), bridges it with Array._conditionallyBridgeFromObjectiveC
    /// into [String] (0x100424d30) and falls back to [] (the csel at
    /// 0x100424d4c); the flags are memcpy'd into a [UInt32] (0x100424d70);
    /// both go to the Handler. (Run 52825227354's rebuilt crashed in
    /// objc_retain here: reading the CFArray as a pointer array.)
    private static let callback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
        guard let info else { return }
        let handler = Unmanaged<Handler>.fromOpaque(info).takeUnretainedValue()
        let names = (unsafeBitCast(paths, to: NSArray.self) as? [String]) ?? []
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
final class Handler: @unchecked Sendable {
    let roots: [URL]
    let changes: @Sendable (URL, Set<URL>?) -> Void

    init(roots: [URL], changes: @escaping @Sendable (URL, Set<URL>?) -> Void) {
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
