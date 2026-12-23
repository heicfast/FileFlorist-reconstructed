// TidyCore/FolderWatcher.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public final class FolderWatcher: Codable, Equatable, Sendable {
    public var queue: DispatchQueue
    public var stream: String
    public var handler: String
    public init(queue: DispatchQueue, stream: String, handler: String) {
        self.queue = queue
        self.stream = stream
        self.handler = handler
    }
}

public final class Handler: Codable, Equatable, Sendable {
    public var roots: String
    public var changes: String
    public init(roots: String, changes: String) {
        self.roots = roots
        self.changes = changes
    }
}

public final class FolderWatcher: Codable, Equatable, Sendable {
    public var queue: DispatchQueue
    public var stream: String
    public var handler: String
    public init(queue: DispatchQueue, stream: String, handler: String) {
        self.queue = queue
        self.stream = stream
        self.handler = handler
    }
}
