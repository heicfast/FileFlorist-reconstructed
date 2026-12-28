import Foundation

// TidyCore/MoveJournal.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public final class MoveJournal: @unchecked Sendable {
    public var url: URL
    public var lock: NSLock
    public init(url: URL, lock: NSLock) {
        self.url = url
        self.lock = lock
    }
}

public enum Journal {
    public static func record(_ entry: HistoryEntry, to: URL?) {}
}
