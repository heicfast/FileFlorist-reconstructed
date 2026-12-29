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

public enum EventCover {
    /// The note for an occasion's files (SeasonVignette-style words, by
    /// calendar). Evidence: static EventCover.note(for: [URL], calendar:
    /// Calendar) -> String 0x1003df81c — body not yet decoded; called by
    /// AppModel.coverOccasions' task (0x100053bfc).
    public static func note(for files: [URL], calendar: Calendar) -> String { "" }

    /// Give the occasion folder its cover photo and note. Evidence: static
    /// EventCover.apply(to: URL, photo: URL, note: String?) -> Bool 0x1003df670
    /// — body not yet decoded; called on the main actor (0x100053d78).
    public static func apply(to folder: URL, photo: URL, note: String?) -> Bool { false }
}
