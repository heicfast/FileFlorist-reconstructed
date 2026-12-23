// TidyCore/ReadingGuard.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public final class ReadingGuard: Codable, Equatable, Sendable {
    public var log: String
    public var lock: NSLock
    public var open: [String: Int]
    public var handle: So12NSFileHandleCSg
    public var suspects: Set<String>
    public init(log: String, lock: NSLock, open: [String: Int], handle: So12NSFileHandleCSg, suspects: Set<String>) {
        self.log = log
        self.lock = lock
        self.open = open
        self.handle = handle
        self.suspects = suspects
    }
}

public final class ReadingGuard: Codable, Equatable, Sendable {
    public var log: String
    public var lock: NSLock
    public var open: [String: Int]
    public var handle: So12NSFileHandleCSg
    public var suspects: Set<String>
    public init(log: String, lock: NSLock, open: [String: Int], handle: So12NSFileHandleCSg, suspects: Set<String>) {
        self.log = log
        self.lock = lock
        self.open = open
        self.handle = handle
        self.suspects = suspects
    }
}
