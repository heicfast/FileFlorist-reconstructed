// TidyCore/Cleanup.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public enum Cleanup { /* members from spec */ }

public struct CleanupItem: Codable, Equatable, Sendable {
    public let url: URL
    public let reason: Reason
    public let size: X9b
    public init(url: URL, reason: Reason, size: X9b) {
        self.url = url
        self.reason = reason
        self.size = size
    }
}


enum Duplicates {
    static func gather(_ urls: [URL], at: URL?) async -> [[SortedFile]] { [] }
}

