import Foundation

// TidyCore/FolderWatcher.swift — watching the chosen folders for new and changed files.
// Evidence: __swift5_fieldmd (FolderWatcher{queue: OS_dispatch_queue, stream: OpaquePointer?,
// handler: Handler?}; Handler{roots: [(url: URL, path: String)], changes: ((URL, Set<URL>?) -> Void)?})
// + demangled symbols (start/stop/handle).

public final class FolderWatcher: @unchecked Sendable {
    public let queue: DispatchQueue
    public var stream: OpaquePointer?
    public var handler: Handler?

    public init() {
        self.queue = DispatchQueue(label: "tidy.folders")
        self.stream = nil
        self.handler = nil
    }

    init(queue: DispatchQueue, stream: OpaquePointer?, handler: Handler?) {
        self.queue = queue
        self.stream = stream
        self.handler = handler
    }

    /// Watch the given folders, calling `changes` when something in one of
    /// them changes (watch(_:changes:) 0x100423c04; the FSEvents stream is
    /// started on `queue` and its events go to Handler.receive).
    public func watch(_ folders: [URL], changes: @escaping @Sendable (URL, Set<URL>?) -> Void) {
        self.handler = Handler(roots: folders.map { (url: $0, path: $0.path) },
                                changes: changes)
    }

    /// Stop watching everything. (The binary has stop() only — no per-folder
    /// stop: Handler.roots is a let there and AppModel.removeFolder(_:)
    /// 0x10005e1bc never calls the watcher.)
    public func stop() {
        handler = nil
    }
}

public final class Handler: @unchecked Sendable {
    public let roots: [(url: URL, path: String)]
    public let changes: ((URL, Set<URL>?) -> Void)?

    init(roots: [(url: URL, path: String)], changes: ((URL, Set<URL>?) -> Void)?) {
        self.roots = roots
        self.changes = changes
    }
}
