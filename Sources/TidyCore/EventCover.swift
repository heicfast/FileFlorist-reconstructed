import Foundation

// TidyCore/EventCover.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata

// Moment: fields from field metadata
public struct Moment: Codable, Equatable, Sendable {
    public var taken: Foundation.Date?
    public var latitude: Double?
    public var longitude: Double?
    public var labels: [String]
    public var faces: Int
    public var text: String
}

public enum EventCover { /* members from spec */ }
