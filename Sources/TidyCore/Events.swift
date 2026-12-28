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

/// The kinds of occasion a photo set can belong to. Evidence: fieldmd —
/// an enum, twelve cases exactly in this order.
public enum OccasionKind: String, Codable, Equatable, Sendable, CaseIterable {
    case wedding
    case birthday
    case graduation
    case christmas
    case diwali
    case halloween
    case newYear
    case concert
    case festival
    case sports
    case party
    case trip
}

/// Finding the occasions in a heap of photos: cluster by moment, then name.
/// Evidence: static occasions(in: [(url: URL, moment: Moment)], calendar:
/// Calendar) -> [Occasion]; static named(_: Occasion, moments: [Moment])
/// async -> Occasion.
enum EventFinder {

    /// The calendar events between two dates (EventKit).
    static func find(from: Date, to: Date) async -> [CalendarEvent] { [] }

    /// Cluster the files by their moments into occasions — each span of days
    /// its own occasion.
    /// Evidence: occasions(in:calendar:) -> [Occasion].
    static func occasions(in files: [(url: URL, moment: Moment)], calendar: Calendar) -> [Occasion] {
        let dated = files.sorted { ($0.moment.taken ?? .distantPast) < ($1.moment.taken ?? .distantPast) }
        var found: [Occasion] = []
        var group: [(url: URL, moment: Moment)] = []
        var gap = 0.0
        for file in dated {
            if let taken = file.moment.taken,
               let last = group.last?.moment.taken {
                gap = taken.timeIntervalSince(last)
            }
            // a day and a half apart starts a new occasion
            if !group.isEmpty && gap > 129_600 {
                found.append(makeOccasion(from: group, calendar: calendar))
                group = []
            }
            group.append(file)
        }
        if !group.isEmpty {
            found.append(makeOccasion(from: group, calendar: calendar))
        }
        return found
    }

    private static func makeOccasion(from group: [(url: URL, moment: Moment)],
                                     calendar: Calendar) -> Occasion {
        let dates = group.compactMap { $0.moment.taken }
        let start = dates.first ?? .now
        let end = dates.last ?? start
        return Occasion(kind: guessKind(group: group), name: "", start: start, end: end,
                        members: group.map(\.url))
    }

    private static func guessKind(group: [(url: URL, moment: Moment)]) -> OccasionKind {
        let text = group.map { $0.moment.text }.joined(separator: " ").lowercased()
        for (kind, words) in OccasionContext.kindWords {
            if words.contains(where: { text.contains($0.lowercased()) }) {
                return kind
            }
        }
        return .trip
    }

    /// Name an occasion from its moments — the calendar and birthdays first.
    /// Evidence: named(_:moments:) async -> Occasion.
    static func named(_ occasion: Occasion, moments: [Moment]) async -> Occasion {
        let events = await find(from: occasion.start, to: occasion.end)
        let name = OccasionContext.name(for: occasion,
                                        moments: moments.compactMap(\.taken),
                                        events: events,
                                        birthdays: [],
                                        calendar: Calendar.current)
        return Occasion(kind: occasion.kind, name: name ?? occasion.name,
                        start: occasion.start, end: occasion.end, members: occasion.members)
    }
}
