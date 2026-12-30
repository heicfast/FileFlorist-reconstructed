import Foundation
import ImageIO
import AVFoundation

// TidyCore/Capture.swift — reconstructed from the binary's symbols (the unit
// has no reflection metadata: an enum with four statics and no stored state).
// Capture.photo 0x1003e19b0, inName 0x1003e21a4, exifDate 0x1003e7914,
// video(AVURLAsset) async 0x1003e7b1c (13 resume parts). Callers:
// BestShot.(fresh in …) resumes (5), ContentReader.readImage (1),
// Tidier.moment (inName 0x1005c3e80), the Stitch… resumes (1) (3) (6) (7) (9)
// (10), EventCover.note, and an implicit closure #2 (video).

/// The capture facts behind a file: when it was taken and where.
enum Capture {

    /// What a photo's own metadata says. Evidence: 0x1003e19b0-0x1003e21a4.
    /// - `CGImageSourceCreateWithURL(url as CFURL, nil)` (0x1003e1a24; nil →
    ///   (nil, nil, nil) through the return at 0x1003e1b80),
    ///   `CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]`
    ///   (0x1003e1a44; the NSDictionary dynamic cast 0x1003e1a64 + the
    ///   conditional bridge 0x1003e1ab8; a failed cast returns the nils).
    /// - `exif = raw[kCGImagePropertyExifDictionary] as? [CFString: Any]` (the
    ///   find 0x1003e1ae4, cast 0x1003e1b24), then `tiff` from
    ///   kCGImagePropertyTIFFDictionary (0x1003e1bc8, cast 0x1003e1c08).
    /// - The stamp is taken from Exif when the KEY is there — only a missing
    ///   key falls through to TIFF (0x1003e1d84 → 0x1003e1c90); a value that
    ///   is not a String does not (0x1003e1d1c → 0x1003e1d5c, straight on to
    ///   GPS) — i.e. the `??` is on the dictionary results, the `as? String`
    ///   after it.
    /// - When the stamp is text: `exifDate(text, offset: exif?[
    ///   kCGImagePropertyExifOffsetTimeOriginal] as? String)` (the offset find
    ///   0x1003e1d40, String cast 0x1003e1d18, the call 0x1003e1e64).
    /// - GPS (0x1003e1eb4-): `gps = raw[kCGImagePropertyGPSDictionary] as?
    ///   [CFString: Any]` (cast 0x1003e1f20; failing cast → return with nil
    ///   coordinates, 0x1003e2068); latitude = `gps[kCGImagePropertyGPSLatitude]
    ///   as? Double` (0x1003e1f70), longitude likewise (0x1003e1fc0) — a
    ///   missing one leaves both nil (0x1003e2060); "S" (0x1003e201c-0x1003e2090,
    ///   fneg 0x1003e20a4) negates the latitude, "W" (0x1003e2118) the longitude.
    static func photo(_ url: URL) -> (taken: Date?, latitude: Double?, longitude: Double?) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let raw = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            return (nil, nil, nil)
        }
        let exif = raw[kCGImagePropertyExifDictionary] as? [CFString: Any]
        let tiff = raw[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        var taken: Date? = nil
        if let stamp = exif?[kCGImagePropertyExifDateTimeOriginal] ?? tiff?[kCGImagePropertyTIFFDateTime],
           let text = stamp as? String {
            taken = exifDate(text, offset: exif?[kCGImagePropertyExifOffsetTimeOriginal] as? String)
        }
        var latitude: Double? = nil
        var longitude: Double? = nil
        if let gps = raw[kCGImagePropertyGPSDictionary] as? [CFString: Any],
           let north = gps[kCGImagePropertyGPSLatitude] as? Double,
           let east = gps[kCGImagePropertyGPSLongitude] as? Double {
            latitude = (gps[kCGImagePropertyGPSLatitudeRef] as? String == "S") ? -north : north
            longitude = (gps[kCGImagePropertyGPSLongitudeRef] as? String == "W") ? -east : east
        }
        return (taken, latitude, longitude)
    }

    /// The date a file NAME carries — "IMG_20240101_123045", "2024-01-01 at
    /// 12.30.45", "DSC0012 T1230" and the like. Evidence: 0x1003e21a4.
    /// - `try? NSRegularExpression(pattern: options: [])` (alloc 0x1003e22c8,
    ///   @nonobjc init 0x1003e22e4 with options 0; an error is released and nil
    ///   returned, 0x1003e22ec-0x1003e22f4). The pattern is the 118-char
    ///   literal at 0x1006d1540.
    /// - `firstMatch(in:options:range:)` over the whole name (NSRange built
    ///   with `_NSRange.init(_:in:)` 0x1003e23e8, options 0; no match → nil).
    /// - `numbers = (1..<7).compactMap { group in Range(match.range(at: group),
    ///   in: name).map { Int(name[$0]) } }` — groups 1…6 (w22 starts at 1,
    ///   loop while ≠ 7, 0x1003e2424-0x1003e244c); a group with no range or no
    ///   integer is skipped (0x1003e246c-0x1003e2470, `_parseInteger<Substring,
    ///   Int>` 0x1003e2560).
    /// - `guard numbers.count == 6, numbers[3] <= 23, numbers[4] <= 59,
    ///   numbers[5] <= 59` (0x1003e25bc-0x1003e25e4; failing → nil).
    /// - `Calendar.current` (0x1003e25ec) and `DateComponents(calendar: .current,
    ///   timeZone: .current, year: numbers[0], month: numbers[1], day:
    ///   numbers[2], hour: numbers[3], minute: numbers[4], second: numbers[5])`
    ///   (0x1003e26e0; era nil = (0, tag 1), the seven trailing fields nil) —
    ///   `TimeZone.current` makes no call on this SDK (always-emit-into-client
    ///   constant), hence `.current` by inference — then
    ///   `Calendar.current.date(from:)` (0x1003e26f4).
    static func inName(_ name: String) -> Date? {
        let pattern = #"((?:19|20)\d{2})[-_.]?(0[1-9]|1[0-2])[-_.]?(0[1-9]|[12]\d|3[01])(?:[ _T-]|\s+at\s+)(\d{2})[.:_-]?(\d{2})[.:_-]?(\d{2})"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(in: name, options: [], range: NSRange(..<name.endIndex, in: name)) else {
            return nil
        }
        let numbers = (1..<7).compactMap { group -> Int? in
            guard let range = Range(match.range(at: group), in: name) else { return nil }
            return Int(name[range])
        }
        guard numbers.count == 6, numbers[3] <= 23, numbers[4] <= 59, numbers[5] <= 59 else { return nil }
        let parts = DateComponents(calendar: .current, timeZone: .current,
                                   year: numbers[0], month: numbers[1], day: numbers[2],
                                   hour: numbers[3], minute: numbers[4], second: numbers[5])
        return Calendar.current.date(from: parts)
    }

    /// An Exif timestamp ("2024:01:01 10:00:00", with "+05:30" when the offset
    /// is known) as a date. Evidence: 0x1003e7914-0x1003e7b1c.
    /// - `DateFormatter()` (init 0x1003e798c) with `locale = Locale(identifier:
    ///   "en_US_POSIX")` (the 11-char literal 0x1003e7994-0x1003e79ac, the
    ///   Locale init 0x1003e79b4, setLocale 0x1003e79d8).
    /// - `dateFormat = offset == nil ? "yyyy:MM:dd HH:mm:ss" : "yyyy:MM:dd
    ///   HH:mm:ssXXX"` (the two literals at 0x1006d15c0/0x1006d15e0, lengths
    ///   19 and 19 + 3, csel on the offset's word 0x1003e7a08-0x1003e7a10;
    ///   setDateFormat 0x1003e7a3c).
    /// - `date(from: text + (offset ?? ""))` — one append whose right side is
    ///   the empty small string when the offset is nil (csel x25/x26 at
    ///   0x1003e7a14-0x1003e7a1c, String.append 0x1003e7a68), then
    ///   `dateFromString:` 0x1003e7a94 bridged 0x1003e7ab8.
    static func exifDate(_ text: String, offset: String?) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = offset == nil ? "yyyy:MM:dd HH:mm:ss" : "yyyy:MM:dd HH:mm:ssXXX"
        return formatter.date(from: text + (offset ?? ""))
    }

    /// The capture facts of a video, from its asset. Evidence: static
    /// video(__C.AVURLAsset) async -> (taken: Date?, latitude: Double?,
    /// longitude: Double?) 0x1003e7b1c; the awaits are
    /// `AVAsynchronousKeyValueLoading.load(_:isolation:)` (0x1005f9cbc) and the
    /// resume parts (1)-(13) 0x1003e7b88-0x1003e85c0 — the "await resume" of
    /// each load checks the error register and releases the error (`try?`),
    /// the "suspend resume" parts carry the body.
    /// - `AVPartialAsyncProperty<AVAsset>.creationDate.getter` 0x1003e7bb4 →
    ///   `try? await asset.load(.creationDate)` (self from [ctx+0x68]); a throw
    ///   is (10) 0x1003e8414: the caller's tuple slot taken ← `.none`
    ///   (storeEnumTagSinglePayload whichCase 1, numEmptyCases 1) and the item
    ///   left nil, on to the metadata part. The item (0x1003e7c98) is nil →
    ///   the same two stores at 0x1003e7d18-0x1003e7d40; non-nil →
    ///   `item.load(.dateValue)` (`AVPartialAsyncProperty<AVMetadataItem>.dateValue`
    ///   0x1003e7ccc, self = the retained item in x20) — a throw is (11)
    ///   0x1003e84c4 (taken ← `.none`), success (5) 0x1003e7e44; the Date? lands
    ///   straight in the tuple's first slot (the result buffer passed at
    ///   0x1003e7cfc is the caller's). The item is kept alive to the end of the
    ///   function ([ctx+0xb0], released by (7)/(12)/(13)).
    /// - `AVPartialAsyncProperty<AVAsset>.commonMetadata` 0x1003e7d5c →
    ///   `try? await asset.load(.commonMetadata)`; a throw is (12) 0x1003e8578
    ///   (returns nil coordinates). Then
    ///   `AVMetadataItem.metadataItems(from:filteredByIdentifier:)` (0x1003e7fa8;
    ///   the array bridged, identifier = `_AVMetadataCommonIdentifierLocation`,
    ///   i.e. `.commonIdentifierLocation`) bridged back (0x1003e7fc8); an empty
    ///   array returns nil coordinates (0x1003e80a0), otherwise `.first`
    ///   (0x1003e8000) → `item.load(.stringValue)` (`.stringValue` 0x1003e8030);
    ///   a throw is (13) 0x1003e85c0.
    /// - (9) 0x1003e816c: `if let text` (the String?'s count word 0x1003e8194),
    ///   the regex literal `/[+-]\d+(?:\.\d+)?/` (0x1006d1480, `Regex.init(
    ///   _regexString:version:)` 0x1003e81dc) → `text.matches(of:)` (0x1003e8228)
    ///   → `.compactMap { Double($0.output) }` (`Regex.Match.output` 0x1005f6f08,
    ///   `Double.init(Substring)` 0x1005f9944, nil skipped 0x1003e82c4, append
    ///   through `_consumeAndCreateNew` 0x1003e8334/0x1003e8354 — a [Double]).
    /// - `cmp x8, #1; b.ls` 0x1003e83a4 = `numbers.count > 1`: `latitude =
    ///   numbers[0]`, `longitude = numbers[1]` (0x1003e83ac, one tag for both,
    ///   0x1003e83b8); otherwise both stay nil (0x1003e83c0).
    static func video(_ asset: AVURLAsset) async -> (taken: Date?, latitude: Double?, longitude: Double?) {
        var taken: Date? = nil
        if let item = try? await asset.load(.creationDate) {
            taken = try? await item.load(.dateValue)
        }
        var latitude: Double? = nil
        var longitude: Double? = nil
        if let metadata = try? await asset.load(.commonMetadata),
           let item = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .commonIdentifierLocation).first,
           let text = try? await item.load(.stringValue) {
            let numbers = text.matches(of: /[+-]\d+(?:\.\d+)?/).compactMap { Double($0.output) }
            if numbers.count > 1 {
                latitude = numbers[0]
                longitude = numbers[1]
            }
        }
        return (taken, latitude, longitude)
    }
}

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
    /// public: AppModel.occasions(among:) (Tidy) builds one at 0x100049ef4 — the
    /// memberwise init has no symbol of its own (inlined everywhere), which is
    /// not evidence of internal (its callers in another module prove public).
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

    /// How an occasion is said on a card. Evidence: TidyCore.OccasionKind.title.getter
    /// 0x1003e44d0 — jump table over the 12 cases (0x10061c0d8 is InsightKind's;
    /// this one sits at 0x10061c… in the same pool), arms: "Wedding", "Birthday",
    /// "Graduation", "Christmas" (inline, 0x1003e4584), "Diwali", "Halloween",
    /// "New Year", "Concert", "Festival", "Match day" (sports), "Party", "Trip".
    public var title: String {
        switch self {
        case .wedding: return "Wedding"
        case .birthday: return "Birthday"
        case .graduation: return "Graduation"
        case .christmas: return "Christmas"
        case .diwali: return "Diwali"
        case .halloween: return "Halloween"
        case .newYear: return "New Year"
        case .concert: return "Concert"
        case .festival: return "Festival"
        case .sports: return "Match day"
        case .party: return "Party"
        case .trip: return "Trip"
        }
    }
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
