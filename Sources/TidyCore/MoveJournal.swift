// TidyCore/MoveJournal.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public final class MoveJournal: Codable, Equatable, Sendable {
    public var url: URL
    public var lock: NSLock
    public init(url: URL, lock: NSLock) {
        self.url = url
        self.lock = lock
    }
}

public final class MoveJournal: Codable, Equatable, Sendable {
    public var url: URL
    public var lock: NSLock
    public init(url: URL, lock: NSLock) {
        self.url = url
        self.lock = lock
    }
}


enum Journal {
    static func record(_ entry: HistoryEntry, to: URL?) {}
}

