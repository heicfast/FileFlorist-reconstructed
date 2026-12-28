import Foundation

// TidyCore/FolderWatcher.swift — watching the chosen folders for new and changed files.
// Evidence: __swift5_fieldmd (FolderWatcher{queue: OS_dispatch_queue, stream: OpaquePointer?,
// handler: Handler?}; Handler{roots: [(url: URL, path: String)], changes: ((URL, Set<URL>?) -> Void)?})
// + demangled symbols (start/stop/handle).

public final class FolderWatcher: @unchecked Sendable {
    public var queue: DispatchQueue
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

    /// Watch the given folders, calling `handler` when something changes.
    public func start(_ folders: [URL], handler: @escaping (URL, Set<URL>?) -> Void) {
        self.handler = Handler(roots: folders.map { (url: $0, path: $0.path) },
                                changes: handler)
    }

    /// Stop watching everything.
    public func stop() {
        handler = nil
    }

    /// Stop watching one folder.
    public func stop(_ url: URL) {
        handler?.roots.removeAll { $0.url == url }
    }
}

public final class Handler: @unchecked Sendable {
    public var roots: [(url: URL, path: String)]
    public var changes: ((URL, Set<URL>?) -> Void)?

    init(roots: [(url: URL, path: String)], changes: ((URL, Set<URL>?) -> Void)?) {
        self.roots = roots
        self.changes = changes
    }
}
