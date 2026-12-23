import Foundation

// TidyCore/FolderWatcher.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public final class FolderWatcher: @unchecked Sendable {
    public var queue: DispatchQueue
    public var stream: String
    public var handler: String
    public init(queue: DispatchQueue, stream: String, handler: String) {
        self.queue = queue
        self.stream = stream
        self.handler = handler
    }
}

public final class Handler: @unchecked Sendable {
    public var roots: String
    public var changes: String
    public init(roots: String, changes: String) {
        self.roots = roots
        self.changes = changes
    }
}
