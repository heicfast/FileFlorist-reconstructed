// TidyCore/OccasionContext.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct Occasion: Codable, Equatable, Sendable {
    public let kind: OccasionKind
    public let name: String
    public let start: Date
    public let end: Date
    public let members: [Foundation.URL]
    public init(kind: OccasionKind, name: String, start: Date, end: Date, members: [Foundation.URL]) {
        self.kind = kind
        self.name = name
        self.start = start
        self.end = end
        self.members = members
    }
}

public enum OccasionContext { /* members from spec */ }
