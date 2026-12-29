import Foundation

// TidyCore/Events.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata
// TidyCore/OccasionContext.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct Occasion: Codable, Equatable, Sendable {
    public var kind: OccasionKind
    public var name: String
    public var start: Date
    public var end: Date
    public var members: [Foundation.URL]
    public init(kind: OccasionKind, name: String, start: Date, end: Date, members: [Foundation.URL]) {
        self.kind = kind
        self.name = name
        self.start = start
        self.end = end
        self.members = members
    }

    /// The folder an occasion's photos go into: its span of days, then its
    /// name, or the other way round. Evidence: folderName(datePosition:)
    /// 0x1003e3b38 — the day string is start.formatted(NameBuilder.dayFormat)
    /// (the static's storage at 0x100776060 projected at 0x1003e3c3c);
    /// start and end on the same day keep just that (Calendar.current,
    /// isDate(_:inSameDayAs:) at 0x1003e3cc0); otherwise " to " (0x7420206f)
    /// is appended, followed by end.formatted(NameBuilder.dayFormat) when
    /// both dates fall in one month (Calendar.Component.month via GOT
    /// 0x100751eb0, compared at 0x1003e3d64, the append path 0x1003e3e54)
    /// or by String(format: "%02d") of end's day-of-month (Component.day,
    /// GOT 0x100751e98; 0x1003e3e14-0x1003e3e24); .start then gets a space
    /// and the occasion's name, .end the name first, a space, then the days
    /// (0x1003e3eb0-0x1003e3f04); the whole goes through NameBuilder.sanitize
    /// (0x1003e3f10). Its callers are AppModel.(occasions in _8EE52FBD…)
    /// (among:), resume parts (3), (5) and (7) — not yet reconstructed.
    public func folderName(datePosition: TidySettings.DatePosition) -> String {
        let calendar = Calendar.current
        let day = start.formatted(NameBuilder.dayFormat)
        var name = day
        if !calendar.isDate(start, inSameDayAs: end) {
            name += " to "
            if calendar.component(.month, from: start) == calendar.component(.month, from: end) {
                name += end.formatted(NameBuilder.dayFormat)
            } else {
                name += String(format: "%02d", calendar.component(.day, from: end))
            }
        }
        if datePosition == .end {
            name = self.name + " " + name
        } else {
            name += " " + self.name
        }
        return NameBuilder.sanitize(name)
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
/// Tidy.AppModel's occasion grouping calls `occasions(in:calendar:)` and
/// `named(_:moments:)` (0x10004c680 / 0x10004b51c in the binary), so both are
/// public; `find` stays internal.
public enum EventFinder {

    /// The calendar events between two dates (EventKit).
    static func find(from: Date, to: Date) async -> [CalendarEvent] { [] }

    /// Cluster the files by their moments into occasions — each span of days
    /// its own occasion.
    /// Evidence: occasions(in:calendar:) -> [Occasion].
    public static func occasions(in files: [(url: URL, moment: Moment)], calendar: Calendar) -> [Occasion] {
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
    public static func named(_ occasion: Occasion, moments: [Moment]) async -> Occasion {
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
