import Foundation

// TidyCore/Cleanup.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct CleanupItem: Codable, Equatable, Sendable {
    public let url: URL
    public let reason: Reason
    public let size: Int
    public init(url: URL, reason: Reason, size: Int) {
        self.url = url
        self.reason = reason
        self.size = size
    }
}

public enum Cleanup { /* members from spec */ }
