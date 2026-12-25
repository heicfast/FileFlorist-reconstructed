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

/// Naming photo sets from the calendar: the occasion a group of photos
/// belongs to, named after the event those days hold.
/// Evidence: static name(for: Occasion, moments: [Date], events:
/// [CalendarEvent], birthdays: [Birthday], calendar: Calendar) -> String?;
/// static bestEvent(for: Occasion, moments: [Date], among: [CalendarEvent],
/// calendar: Calendar) -> CalendarEvent?; static kindWords: [OccasionKind:
/// [String]] — the words that mark each kind.
public enum OccasionContext {

    /// The words that mark each kind of occasion in what's near it.
    /// Evidence: kindWords : [OccasionKind : [String]].
    public static let kindWords: [OccasionKind: [String]] = [
        .wedding: ["wedding", "marriage", "bride", "groom", "shaadi"],
        .birthday: ["birthday", "b'day", "janamdin", "cake"],
        .graduation: ["graduation", "convocation", "degree", "commencement"],
        .christmas: ["christmas", "xmas", "noel", "advent"],
        .diwali: ["diwali", "deepavali", "festival of lights", "दिवाली"],
        .halloween: ["halloween", "costume", "pumpkin"],
        .newYear: ["new year", "newyear", "नववर्ष", "countdown"],
        .concert: ["concert", "live music", "gig", "tour"],
        .festival: ["festival", "melã", "fair", "utsav"],
        .sports: ["match", "game", "tournament", "marathon", "cricket"],
        .party: ["party", "celebration", "get-together", "reunion"],
        .trip: ["trip", "travel", "holiday", "vacation", "tour"],
    ]

    /// The calendar event the photos of one occasion most likely belong to.
    /// Evidence: bestEvent(for:moments:among:calendar:) -> CalendarEvent?.
    public static func bestEvent(for occasion: Occasion, moments: [Date],
                                 among events: [CalendarEvent],
                                 calendar: Calendar) -> CalendarEvent? {
        let candidates = events.filter { event in
            moments.contains { moment in
                moment >= event.start && moment <= event.end
            }
        }
        return candidates.first { event in
            kindWords[occasion.kind]?.contains { word in
                event.title.lowercased().contains(word.lowercased())
            } ?? false
        } ?? candidates.first
    }

    /// The name a photo set gets: the event's own title, or the birthday
    /// person's, as the calendar tells it.
    /// Evidence: name(for:moments:events:birthdays:calendar:) -> String?.
    public static func name(for occasion: Occasion, moments: [Date],
                            events: [CalendarEvent], birthdays: [Birthday],
                            calendar: Calendar) -> String? {
        if occasion.kind == .birthday,
           let person = birthdays.first(where: { birthday in
               moments.contains { moment in
                   calendar.dateComponents([.month, .day], from: moment)
                       == DateComponents(month: birthday.month, day: birthday.day)
               }
           }) {
            return "\(person.name)'s birthday"
        }
        guard let event = bestEvent(for: occasion, moments: moments,
                                     among: events, calendar: calendar) else { return nil }
        return event.title
    }
}

/// The name Apple Intelligence gives an occasion, and the streaming shape
/// it comes in. Evidence: AIOccasionName (name: String) with nested
/// PartiallyGenerated (id: FoundationModels.GenerationID, name: String?).
public struct AIOccasionName: Codable, Equatable, Sendable {
    public var name: String
    public init(name: String) {
        self.name = name
    }

    public struct PartiallyGenerated: Codable, Equatable, Sendable {
        public var id: FoundationModels.GenerationID
        public var name: String?
        public init(id: FoundationModels.GenerationID, name: String?) {
            self.id = id
            self.name = name
        }
    }
}
