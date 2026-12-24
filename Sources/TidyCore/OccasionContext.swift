import Foundation

// TidyCore/Models.swift — data structures reconstructed from field metadata
// TidyCore/OccasionContext.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

// CalendarEvent: fields from field metadata
public struct CalendarEvent: Codable, Equatable, Sendable {
    public var title: String
    public var start: Date
    public var end: Date
    public var allDay: Bool

    public init(title: String, start: Date, end: Date, allDay: Bool) {
        self.title = title
        self.start = start
        self.end = end
        self.allDay = allDay
    }
}

/// One person's birthday, for naming files around it.
public struct Birthday: Codable, Equatable, Sendable {
    public var name: String
    public var month: Int
    public var day: Int

    public init(name: String, month: Int, day: Int) {
        self.name = name
        self.month = month
        self.day = day
    }
}

public enum OccasionContext { /* members from spec */ }
