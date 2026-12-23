import Foundation

// TidyCore/Events.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata
// TidyCore/OccasionContext.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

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

// OccasionKind: fields from field metadata
public struct OccasionKind: Codable, Equatable, Sendable {
    public var wedding: String
    public var birthday: String
    public var graduation: String
    public var christmas: String
    public var diwali: String
    public var halloween: String
    public var newYear: String
    public var concert: String
    public var festival: String
    public var sports: String
    public var party: String
    public var trip: String
}

enum EventFinder {
    static func find(from: Date, to: Date) async -> [CalendarEvent] { [] }
}
