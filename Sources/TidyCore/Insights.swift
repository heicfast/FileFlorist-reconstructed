// TidyCore/Insights.swift — reconstructed from binary reflection metadata + symbols
// Evidence: __swift5_fieldmd (Insight 10 fields + nested Month/Mini/Row/Section/MonthUnit,
// InsightFile, InsightKind 10 cases, Insights.Context)
import Foundation

/// The kinds of insight File Florist can surface.
public enum InsightKind: String, Codable, CaseIterable, Sendable {
    case bills, expiring, spending, trips, tax, studies, memories, screenshots, videos, storage

    /// The card's name. Evidence: TidyCore.InsightKind.title.getter 0x10044e724 —
    /// jump table 0x10061c0d8, "Bills" set before the jump; "IDs & expiry dates"
    /// (0x1006d2480, 18), "Spending", "Trips", "Tax papers", "Studies",
    /// "Memories", "Screenshots", "Videos", "Storage".
    public var title: String {
        switch self {
        case .bills: return "Bills"
        case .expiring: return "IDs & expiry dates"
        case .spending: return "Spending"
        case .trips: return "Trips"
        case .tax: return "Tax papers"
        case .studies: return "Studies"
        case .memories: return "Memories"
        case .screenshots: return "Screenshots"
        case .videos: return "Videos"
        case .storage: return "Storage"
        }
    }

    /// The SF Symbol a kind wears. Evidence: TidyCore.InsightKind.symbol.getter
    /// 0x10044e830 — jump table 0x10061c0e2: "doc.text", "hourglass",
    /// "chart.bar.xaxis", "airplane", "building.columns" (0x1006d24c0, 16),
    /// "book", "photo.on.rectangle" (0x1006d24a0, 18), "camera.viewfinder"
    /// (0x1006c8c10, 17), "film", "internaldrive".
    public var symbol: String {
        switch self {
        case .bills: return "doc.text"
        case .expiring: return "hourglass"
        case .spending: return "chart.bar.xaxis"
        case .trips: return "airplane"
        case .tax: return "building.columns"
        case .studies: return "book"
        case .memories: return "photo.on.rectangle"
        case .screenshots: return "camera.viewfinder"
        case .videos: return "film"
        case .storage: return "internaldrive"
        }
    }
}

/// One file distilled for insight-making.
public struct InsightFile: Sendable {
    public var url: URL
    public var category: FileCategory?
    public var date: Date
    public var size: Int64
    public var folder: String
    public var details: KeyDetails?
    public var suggestedName: String?

    /// The card's title: the suggested name or file name without its extension
    /// and money amounts, with the date stamp kept unless what's left ends in an
    /// academic- or fiscal-year tag. Evidence: InsightFile.title.getter 0x10044e42c:
    /// suggestedName (metadata field offset, nil test on its bridge word) ??
    /// url.lastPathComponent; (raw as NSString).deletingPathExtension; a copy of
    /// NameBuilder.withoutStamp's result as the receiver of range(of: "(?i)\\b(AY|FY)$",
    /// options: .regularExpression) -- a match keeps the stamp-less name, no match
    /// restores the name with its stamp; then replacingOccurrences of
    /// "\\s*(?:[₹$€£]|\\bRs\\.?|\\bINR)\\s?\\d[\\d,]*(?:\\.\\d{1,2})?" (0x1006d2440, 57)
    /// with "" (.regularExpression), trimmingCharacters(in: .whitespaces), and
    /// count > 2 ? that : the name before the amount was cut.
    public var title: String {
        let raw = suggestedName ?? url.lastPathComponent
        let base = (raw as NSString).deletingPathExtension
        let stripped = NameBuilder.withoutStamp(base)
        let kept = stripped.range(of: "(?i)\\b(AY|FY)$", options: .regularExpression) != nil ? stripped : base
        let trimmed = kept.replacingOccurrences(of: "\\s*(?:[₹$€£]|\\bRs\\.?|\\bINR)\\s?\\d[\\d,]*(?:\\.\\d{1,2})?",
                                                with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        return trimmed.count > 2 ? trimmed : kept
    }

    public init(url: URL, category: FileCategory?, date: Date, size: Int64,
                folder: String, details: KeyDetails?, suggestedName: String?) {
        self.url = url
        self.category = category
        self.date = date
        self.size = size
        self.folder = folder
        self.details = details
        self.suggestedName = suggestedName
    }
}

/// One insight: a figure, a line, and what backs it.
public struct Insight: Identifiable, Equatable, Sendable {
    public var kind: InsightKind
    public var relevance: Double
    public var figure: String
    public var figureLabel: String
    public var line: String
    public var months: [Insight.Month]
    public var monthUnit: Insight.MonthUnit
    public var sections: [Insight.Section]
    public var files: [URL]
    public var minis: [Insight.Mini]

    public var id: String { kind.rawValue }

    /// One month of a charted series.
    public struct Month: Equatable, Sendable {
        public var start: Date
        public var value: Double
        init(start: Date, value: Double) {
            self.start = start
            self.value = value
        }
    }

    /// What a month's numbers count.
    /// fieldmd: kind 2, 3 cases -- money carries its currency code (String),
    /// count and bytes carry nothing. InsightChart.describe formats each.
    public enum MonthUnit: Equatable, Sendable {
        case money(String), count, bytes
    }

    /// A small figure shown beside the headline.
    public struct Mini: Equatable, Sendable {
        public var value: String
        public var label: String
        init(value: String, label: String) {
            self.value = value
            self.label = label
        }
    }

    /// One line inside a section.
    public struct Row: Equatable, Sendable {
        public var title: String
        public var detail: String
        public var value: String
        public var fraction: Double?
        public var date: Date?
        public var urgent: Bool
        public var files: [URL]
        init(title: String, detail: String, value: String, fraction: Double?,
                    date: Date?, urgent: Bool, files: [URL]) {
            self.title = title
            self.detail = detail
            self.value = value
            self.fraction = fraction
            self.date = date
            self.urgent = urgent
            self.files = files
        }

        /// The row's identity: its three words joined with "|". Evidence:
        /// TidyCore.Insight.Row.id.getter 0x10044f3a0 (212 bytes): three String.append
        /// calls of the "|" small string (0x7c, 0xE1) after title (+0), detail (+0x10)
        /// and value (+0x20).
        public var id: String { title + "|" + detail + "|" + value }
    }

    /// A titled group of rows.
    public struct Section: Equatable, Sendable {
        public var title: String
        public var note: String?
        public var rows: [Insight.Row]
        init(title: String, note: String?, rows: [Insight.Row]) {
            self.title = title
            self.note = note
            self.rows = rows
        }

        /// Evidence: TidyCore.Insight.Section.id.getter 0x10044f7ec (44 bytes) returns the first field, title.
        public var id: String { title }
    }

    /// The card's name. Evidence: TidyCore.Insight.title.getter 0x1004504fc —
    /// a jump table over `kind` (0x10061c0f6); "Bills" is set before the
    /// switch (the default arm) and the other nine return their own strings:
    /// expiring → "IDs & expiry dates" (0x1006d2480, 18), spending "Spending",
    /// trips "Trips", tax "Tax paperwork", studies "Studies", memories
    /// "Memories", screenshots "Screenshots", videos "Videos", storage "Storage".
    public var title: String {
        switch kind {
        case .bills: return "Bills"
        case .expiring: return "IDs & expiry dates"
        case .spending: return "Spending"
        case .trips: return "Trips"
        case .tax: return "Tax papers"
        case .studies: return "Studies"
        case .memories: return "Memories"
        case .screenshots: return "Screenshots"
        case .videos: return "Videos"
        case .storage: return "Storage"
        }
    }

    /// The SF Symbol the card wears. Evidence: TidyCore.Insight.symbol.getter
    /// 0x100450604 — jump table 0x10061c100; "doc.text" is the default (bills),
    /// expiring "hourglass", spending "chart.bar.xaxis", trips "airplane",
    /// tax "building.columns" (0x1006d24c0, 16), studies "book", memories
    /// "photo.on.rectangle" (0x1006d24a0, 18 — `orr x0, x8, #2` at 0x100450710),
    /// screenshots "camera.viewfinder", videos "film", storage "interval".
    public var symbol: String {
        switch kind {
        case .bills: return "doc.text"
        case .expiring: return "hourglass"
        case .spending: return "chart.bar.xaxis"
        case .trips: return "airplane"
        case .tax: return "building.columns"
        case .studies: return "book"
        case .memories: return "photo.on.rectangle"
        case .screenshots: return "camera.viewfinder"
        case .videos: return "film"
        case .storage: return "internaldrive"
        }
    }

    init(kind: InsightKind, relevance: Double, figure: String, figureLabel: String,
                line: String, months: [Insight.Month], monthUnit: Insight.MonthUnit,
                sections: [Insight.Section], files: [URL], minis: [Insight.Mini]) {
        self.kind = kind
        self.relevance = relevance
        self.figure = figure
        self.figureLabel = figureLabel
        self.line = line
        self.months = months
        self.monthUnit = monthUnit
        self.sections = sections
        self.files = files
        self.minis = minis
    }
}

/// The making of insights from files.
/// The static builders are the original's exact API (demangled symbols):
///   bills/expiring/memories/screenshots/spending/storage/studies/tax/trips/videos
///     (Context) -> Insight?      — one per InsightKind case
///   found(in:mine:now:calendar:) -> [Insight]   found([InsightFile])'s driver
///   day(Date) -> String, money(Double, String) -> String, plural(Int, String, String) -> String,
///   payee(String?) -> String?, subject(of: String) -> String?
public enum Insights {
    /// What the insights are made from.
    struct Context {
        let files: [InsightFile]
        let now: Date
        let calendar: Calendar

        init(files: [InsightFile], now: Date, calendar: Calendar) {
            self.files = files
            self.now = now
            self.calendar = calendar
        }

        /// The files of one kind, newest first.
        /// Evidence: Context.of(TidyCore.FileCategory...) -> [TidyCore.InsightFile]
        func of(_ categories: FileCategory...) -> [InsightFile] {
            files.filter { entry in
                guard let category = entry.category else { return false }
                return categories.contains(category)
            }
        }

        /// Days from today until a date (negative once past).
        /// Evidence: Context.days(until: Date) -> Int
        func days(until date: Date) -> Int {
            calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                    to: calendar.startOfDay(for: date)).day ?? 0
        }

        /// The last twelve months of some files, each month starting on the first
        /// day: the value every file adds to the month of its date. Evidence:
        /// Context.months(_: [InsightFile], date: (InsightFile) -> Date, value:
        /// (InsightFile) -> Double) -> [Insight.Month], specialization
        /// 0x100459960 (2756 bytes): calendar.dateInterval(of: .month, for: now)
        /// (0x100459c9c), the eleventh month before its start (date(byAdding: .month,
        /// value: -11) 0x100459d7c), twelve month starts made by adding 0...11
        /// months (the dictionary literal of [Date: Double], 0x100459e08), every
        /// file dated on or after the first start (>= 0x100459f10) adding value to
        /// the bucket of its own month's start (dateInterval(of: .month) 0x100459f48,
        /// find 0x10045a024/0x10045a08c, fadd 0x10045a12c); the result maps the
        /// starts to Month(start, totals[start] ?? 0) (0x10045a1d8-0x10045a2c0).
        /// months(_:date:value:) 0x100459960 takes both closures as default
        /// arguments: `date` is the key path \.date (the specialization's
        /// Arg[1] is "Closure Propagated: … Constant Propagated KeyPath
        /// <InsightFile, Date> … implicit closure #1 in default argument 1")
        /// and `value` is { _ in 1 } (closure #1 in default argument 2).
        func months(_ files: [InsightFile], date: (InsightFile) -> Date = \.date,
                    value: (InsightFile) -> Double = { _ in 1 }) -> [Insight.Month] {
            guard let current = calendar.dateInterval(of: .month, for: now),
                  let first = calendar.date(byAdding: .month, value: -11, to: current.start) else { return [] }
            let starts = (0..<12).compactMap { calendar.date(byAdding: .month, value: $0, to: first) }
            var totals = Dictionary(uniqueKeysWithValues: starts.map { ($0, 0.0) })
            for file in files where date(file) >= first {
                guard let interval = calendar.dateInterval(of: .month, for: date(file)),
                      let bucket = totals.index(forKey: interval.start) else { continue }
                totals.values[bucket] += value(file)
            }
            return starts.map { Insight.Month(start: $0, value: totals[$0] ?? 0) }
        }

        /// A date said the relative way: "Today", "Tomorrow", "Yesterday",
        /// "in 5 days", "3 days ago", "in 2 months", "in 1 years"…
        /// Evidence: Context.when(Date) -> String 0x10045af54 (568 bytes). The
        /// day count is days(until:) (0x10045afb4); -1 is "Yesterday" (cmn #1,
        /// 0x10045afb8, the 9-byte small string at 0x10045aff8), 0 "Today"
        /// (cbz, 0x10045afc0), 1 "Tomorrow" (cmp #1, 0x10045afc4); day - 2 <= 58
        /// (0x10045b018-0x10045b020) is "in " + day + " days" (lowercase "in ",
        /// 0x10045b024, " days" 0x10045b064); every other negative count is
        /// -day + " days ago" (cmn #2 / b.gt 0x10045b078, negs 0x10045b080,
        /// " days ago" 0x10045b0a8); a count past 60 falls to the month count
        /// calendar.dateComponents([.month], from: now, to: date).month
        /// (0x10045b19c, the getter 0x10045b1b0), taken as 1 when nil or under
        /// 1 (csinc gt 0x10045b1d0, csinc ne 0x10045b1d8), "in " + months +
        /// " months" up to 23 (cmp #0x17 0x10045b1e8, " months" 0x10045b224)
        /// else "in " + months / 12 + " years" (umulh 0x10045b244, " years"
        /// 0x10045b280). Callers that show it after a word capitalise its first
        /// letter (trips' rows).
        func `when`(_ date: Date) -> String {
            let day = days(until: date)
            if day == -1 { return "Yesterday" }
            if day == 0 { return "Today" }
            if day == 1 { return "Tomorrow" }
            if (2...60).contains(day) { return "in \(day) days" }
            if day < 0 { return "\(-day) days ago" }
            let months = max(calendar.dateComponents([.month], from: now, to: date).month ?? 1, 1)
            if months < 24 { return "in \(months) months" }
            return "in \(months / 12) years"
        }
    }

    /// A date said shortly, for rows and figures: "5 Oct 2026".
    /// Evidence: day(Date) -> String, specialization <Arg[1] = Dead> 0x10046fc20
    /// — Date.FormatStyle.dateTime (0x10046fd80), day(.defaultDigits)
    /// (0x10046fd88/0x10046fd94), month(.abbreviated) (0x10046fdbc/0x10046fdcc),
    /// year(.defaultDigits) (0x10046fdf4/0x10046fe04), Date.formatted
    /// (0x10046fe54); the same four calls are inlined into trips' taken rows
    /// (0x10047531c-0x100475408).
    static func day(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).year())
    }

    /// An amount of money with its currency. Evidence: money(Double, String) -> String,
    /// specialization <Arg[2] = Dead> 0x10046f864: Currency(code:locale:) with
    /// Locale.autoupdatingCurrent, .precision(.fractionLength(n)) with n = 0 when
    /// value.rounded() == value else 2 (frinta + fcmp + csel 0/2), BinaryFloatingPoint.formatted.
    static func money(_ value: Double, _ currency: String) -> String {
        #if compiler(>=6.3)
        // The 6.3 SDK (the CI runner's Swift 6.3.3) no longer takes `locale:` in
        // the String-taking Currency initializer; the 6.2 spelling below is the
        // original's (FloatingPointFormatStyle.Currency.init(code:locale:)).
        value.formatted(.currency(code: currency).locale(.autoupdatingCurrent)
            .precision(.fractionLength(value.rounded() == value ? 0 : 2)))
        #else
        value.formatted(.currency(code: currency, locale: .autoupdatingCurrent)
            .precision(.fractionLength(value.rounded() == value ? 0 : 2)))
        #endif
    }

    /// "1 receipt" / "3 receipts". Evidence: plural(Int, String, String) -> String.
    static func plural(_ count: Int, _ one: String, _ many: String) -> String {
        count == 1 ? "1 \(one)" : "\(count) \(many)"
    }

    /// Who was paid, from a file name; nil when it can't be told.
    /// Evidence: payee(String?) -> String?
    public static func payee(_ name: String?) -> String? {
        guard let name, !name.isEmpty else { return nil }
        let subject = subject(of: name)
        return subject?.isEmpty == false ? subject : name
    }

    /// The words that name a paper's kind rather than its subject. Evidence:
    /// the one-time initializer 0x10045c2ac (its only reader is subject(of:),
    /// 0x10046e2ac) builds a Set<String> from the static array at 0x100737090.
    private static let studyWords: Set<String> = [
        "notes", "note", "assignment", "assignments", "lecture", "lectures", "chapter", "unit",
        "module", "lab", "tutorial", "practical", "worksheet", "homework", "class", "lesson",
        "revision", "summary", "questions", "answers", "exercise", "exercises", "exam", "test",
        "quiz", "syllabus", "slides", "handout", "study", "material", "final", "draft", "part",
        "week", "sem", "semester", "ncert", "pdf", "solutions", "solved",
    ]

    /// A number or code that names a part rather than a subject ("3", "Q3", "No.
    /// 12", "#7A", "ch12", "hw03"). Evidence: the two literal patterns compared
    /// with range(of:options:.regularExpression) in subject(of:) at
    /// 0x10046e1d8 and 0x10046e270.
    private static let partNumber = #"^(q|no\.?|#)?\d+(st|nd|rd|th)?\.?$"#
    private static let partCode = #"^[a-z]{2,4}\d{2,4}[a-z]?$"#

    /// What a paper is about, from its name: the part before any " - ", " – ",
    /// "(", "," or ": ", without the words that only say what kind of paper it
    /// is, its numbers and codes, the roman-numeral parts (i … vi) and a
    /// trailing "and / of / for / the / on / in / to"; at most the first four
    /// words, the first capitalised and the rest lowercased unless they are a
    /// short acronym (two to five letters, all caps) — nil when nothing is
    /// left. Evidence: subject(of:) 0x10046d9c8 — the five cuts in this order
    /// at 0x10046dab8 / 0x10046db74 / 0x10046dc3c / 0x10046dcfc / 0x10046ddb8
    /// (each a plain range(of:) and text[..<lowerBound]), split(separator: " ")
    /// (0x10046de80, maxSplits Int.max, omitting empty) mapped to Strings; the
    /// filter drops a word whose lowercased form is in studyWords (0x10046e038)
    /// or in ["i", "ii", "iii", "iv", "v", "vi"] (0x100736f80) or matches
    /// partNumber / partCode (0x10046e1d8, 0x10046e270); the trailing
    /// stop words come off last-in-first (0x10046e390–0x10046e54c); the first
    /// four words (0x10046e594) are kept as they are when they are an acronym
    /// of two to five letters (count ≤ 5 and == uppercased(), 0x10046e604–
    /// 0x10046e670), otherwise the first is prefix(1).uppercased() +
    /// dropFirst().lowercased() (0x10046e69c–0x10046e764) and the rest
    /// lowercased (0x10046e674); joined with " " (0x10046e878); no words
    /// left answers nil (0x10046e7dc).
    public static func subject(of name: String) -> String? {
        var text = name
        for separator in [" - ", " – ", "(", ",", ": "] {
            if let range = text.range(of: separator) {
                text = String(text[..<range.lowerBound])
            }
        }
        var kept = text.split(separator: " ", maxSplits: .max, omittingEmptySubsequences: true)
            .map(String.init)
            .filter { word in
                let lower = word.lowercased()
                if studyWords.contains(lower) || romanParts.contains(lower) { return false }
                if lower.range(of: partNumber, options: .regularExpression) != nil { return false }
                if lower.range(of: partCode, options: .regularExpression) != nil { return false }
                return true
            }
        while let last = kept.last, trailingWords.contains(last.lowercased()) {
            kept.removeLast()
        }
        let shown = kept.prefix(4).enumerated().map { index, word -> String in
            if word.count <= 5, word.count > 1, word == word.uppercased() { return word }
            if index == 0 { return word.prefix(1).uppercased() + word.dropFirst().lowercased() }
            return word.lowercased()
        }
        return shown.isEmpty ? nil : shown.joined(separator: " ")
    }

    /// The roman numerals dropped from a subject. Evidence: the Set built from
    /// the static array at 0x100736f80 (six Strings) at 0x10046de48.
    private static let romanParts: Set<String> = ["i", "ii", "iii", "iv", "v", "vi"]

    /// The words a subject does not end with. Evidence: the static array at
    /// 0x100737020 destroyed with count 7 at 0x10046de38 and 0x10046e588 (seven
    /// compares in a row, 0x10046e3b0–0x10046e4f0).
    private static let trailingWords: [String] = ["and", "of", "for", "the", "on", "in", "to"]

    /// Every insight worth showing, best first.
    /// Evidence: found(in:mine:now:calendar:) -> [Insight] builds the full list.
    /// Evidence: found(in:mine:now:calendar:) 0x100450734. The files are
    /// filtered first: a file with a category stays (category byte non-zero,
    /// 0x100450834); one without stays unless `mine` holds the lowercased
    /// payee(details?.vendor) ?? details?.vendor (payee 0x100450890, the
    /// vendor's own words when payee answers nil 0x1004508d0, lowercased
    /// 0x1004508ec, the Set probe 0x100450900-0x100450990) — `mine` is the
    /// billing names marked "not a bill". The ten builders run on the rest
    /// (0x100450adc-0x100450c70); a nil result is a 69th tag byte of zero and
    /// is dropped (cbnz 0x100450d08); the sort (closure #1 0x100457cc0) is
    /// relevance descending, ties in the declaration order of InsightKind
    /// (firstIndex(of:) over 0x100736bf8), which a stable sort already gives.
    public static func found(in files: [InsightFile], mine: Set<String>,
                             now: Date, calendar: Calendar) -> [Insight] {
        let kept = files.filter { file in
            guard file.category == nil else { return true }
            guard let name = payee(file.details?.vendor) ?? file.details?.vendor else { return true }
            return !mine.contains(name.lowercased())
        }
        let context = Context(files: kept, now: now, calendar: calendar)
        let all: [Insight?] = [
            bills(context), expiring(context), spending(context), trips(context),
            tax(context), studies(context), memories(context), screenshots(context),
            videos(context), storage(context),
        ]
        return all.compactMap { $0 }.sorted { $0.relevance > $1.relevance }
    }

    /// Turn files into insights, best first.
    static func make(_ context: Context) -> [Insight] {
        found(in: context.files, mine: [], now: context.now, calendar: context.calendar)
    }

    /// Bills due soon and the ones that come back. Evidence: bills(Context) ->
    /// Insight? 0x100450ed8 (10 100 bytes). The due papers are context.files
    /// (not Context.of) whose details are some and whose details.due is some
    /// (0x1004512b4-0x1004513bc; the expires test fed a temp set to nil at
    /// 0x100451320 and the Date == at 0x100451488 on that temp are dead, as in
    /// expiring), kept when the category byte is at most 3 and not 1 — invoice,
    /// bankStatement or taxDocument (cmp #3; b.hi / cmp #1; b.eq 0x100451410) —
    /// and then within thirty days by context.days(until:), with no lower bound:
    /// day + 3 <= 33 (0x1004517ec), a nil day kept; sorted by details!.due! <
    /// (closure #1, the force unwraps trap at 0x1004620d4-0x1004620fc). The
    /// papers due within two weeks are that list filtered by day <= 14 (0x100451b2c).
    /// The papers that come back: context.of(.invoice) (the static array
    /// 0x1007375a8 = [0]) with details and value some (0x100451c9c-0x100451cac),
    /// Dictionary(grouping:) by payee(details?.vendor) ?? title (0x10046d11c,
    /// closure #2: payee at 0x10046d220, the title getter at 0x10046d23c), the
    /// groups of more than one kept (_NativeDictionary.filter, closure #4 at
    /// 0x10045b2c0: count > 1). Nothing due and nothing coming back answers nil
    /// (0x100451d94 -> 0x1004522cc -> 0x100452c28). Section "Due soon" / "the
    /// next 30 days" (0x100452274-0x100452294) has one row per due paper: title
    /// payee(vendor) ?? title (0x100451e9c-0x100451ecc), detail "Due " +
    /// context.when(due) (0x100451ed0-0x100451efc), value details.amount ?? "",
    /// fraction nil, date due, urgent when days(until:) < 4 (ccmp #4 at
    /// 0x1004520e8), files [url]. Section "Bills that come back" / "latest
    /// first" (0x1006d2ae0, 0x100617be0) is added only when there are groups
    /// (0x1004522b0): closure #6 (0x10045b2d4) sorts a group's papers latest
    /// first by details?.date ?? date (inner closure 0x10045bb34, Date.>
    /// 0x10045be0c), starts the detail with plural(count, "bill", "bills")
    /// (0x10045b538), and when both lead papers have values and the earlier
    /// value is positive (fcmp; b.le 0x10045b5bc) and their currencies are
    /// equal (0x10045b5c0-0x10045b670) compares them: change = (latest -
    /// earlier) / earlier (0x10045b674-0x10045b678); abs(change) < 0.01 (0x3f74
    /// 7ae1 47ae 147b at 0x10045b680) appends " · the same as last time"
    /// (0x1006d2b80), else " · " + abs(change).formatted(.percent.precision
    /// (.fractionLength(0)).locale(.autoupdatingCurrent)) (0x10045b6f4-
    /// 0x10045b74c) + (change > 0 ? "more" : "less" at 0x10045b7fc-0x10045b80c)
    /// + " than last time" (0x10045b818); the row is titled by the key, valued
    /// details?.amount ?? "", dated details?.due ?? date of the latest paper,
    /// never urgent, files the group's urls; the rows sort by (date ??
    /// .distantPast) > (closure #7, Date.> 0x10045f01c, distantPast
    /// 0x10045efe0). relevance is 0.5 with nothing due, 0.7 with something due
    /// but nothing within two weeks, else 1.0, or 1.3 (0x3ff4cccccccccccd) when
    /// a paper within two weeks is due in three days (cmp #3; b.le 0x100452590,
    /// fcsel 0x100453224). The line is "Next: " + (payee(vendor) ?? title) +
    /// (amount.map { ", " + $0 } ?? "") + ", due " + when(due) + "." for the
    /// first due paper not yet overdue (0x1004527c0-0x100452db8), else plural
    /// (groups.count, "bill comes", "bills come") + " back regularly; how each
    /// compares with the last is inside." (0x1004527f8-0x100452880). figure is
    /// the two-week count and its label "bill due in the next two weeks" /
    /// "bills due in the next two weeks" (0x1006d2b20 / 0x1006d2b00, csel
    /// 0x10045328c); months [], monthUnit .count; files the due papers' urls
    /// then every group's (append(contentsOf:) 0x1004532a8). The minis
    /// (with(_:_:) 0x1004534cc) are (money(the not-overdue papers' values,
    /// Set of their currencies .first ?? ""), "due in the next 30 days"
    /// (0x1006d2840, Set.first 0x100453174, money 0x100453198)) and
    /// (groups.count, "bill comes back" / "bills come back" at 0x100453420-
    /// 0x10045345c).
    static func bills(_ context: Context) -> Insight? {
        let due = context.files.filter { file in
            guard let details = file.details, details.due != nil else { return false }
            guard let category = file.category else { return false }
            return category == .invoice || category == .bankStatement || category == .taxDocument
        }
        let soon = due.filter { context.days(until: $0.details!.due!) <= 30 }
            .sorted { $0.details!.due! < $1.details!.due! }
        let twoWeeks = soon.filter { context.days(until: $0.details!.due!) <= 14 }
        let invoices = context.of(.invoice).filter { file in
            guard let details = file.details else { return false }
            return details.value != nil
        }
        let recurring = Dictionary(grouping: invoices) { payee($0.details?.vendor) ?? $0.title }
            .filter { $0.value.count > 1 }
        guard !soon.isEmpty || !recurring.isEmpty else { return nil }
        let dueRows = soon.map { file -> Insight.Row in
            let details = file.details!
            let date = details.due!
            return Insight.Row(title: payee(details.vendor) ?? file.title,
                               detail: "Due " + context.when(date),
                               value: details.amount ?? "", fraction: nil, date: date,
                               urgent: context.days(until: date) < 4, files: [file.url])
        }
        var sections = [Insight.Section(title: "Due soon", note: "the next 30 days", rows: dueRows)]
        let back = recurring.map { key, files -> Insight.Row in
            let files = files.sorted { ($0.details?.date ?? $0.date) > ($1.details?.date ?? $1.date) }
            let latest = files[0], earlier = files[1]
            var detail = plural(files.count, "bill", "bills")
            if let a = latest.details, let b = earlier.details, let latestValue = a.value,
               let earlierValue = b.value, earlierValue > 0, a.currency == b.currency {
                let change = (latestValue - earlierValue) / earlierValue
                if abs(change) < 0.01 {
                    detail += " · the same as last time"
                } else {
                    detail += " · " + abs(change).formatted(.percent.precision(.fractionLength(0))
                        .locale(.autoupdatingCurrent)) + (change > 0 ? "more" : "less") + " than last time"
                }
            }
            return Insight.Row(title: key, detail: detail,
                               value: latest.details?.amount ?? "", fraction: nil,
                               date: latest.details?.due ?? latest.date, urgent: false,
                               files: files.map(\.url))
        }.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
        if !back.isEmpty {
            sections.append(Insight.Section(title: "Bills that come back", note: "latest first", rows: back))
        }
        let relevance = twoWeeks.isEmpty ? (soon.isEmpty ? 0.5 : 0.7)
            : (twoWeeks.contains { context.days(until: $0.details!.due!) <= 3 } ? 1.3 : 1.0)
        let line: String
        if let next = soon.first(where: { context.days(until: $0.details!.due!) >= 0 }) {
            line = "Next: " + (payee(next.details?.vendor) ?? next.title)
                + (next.details?.amount.map { ", " + $0 } ?? "")
                + ", due " + context.when(next.details!.due!) + "."
        } else {
            line = plural(recurring.count, "bill comes", "bills come")
                + " back regularly; how each compares with the last is inside."
        }
        let upcoming = soon.filter { context.days(until: $0.details!.due!) >= 0 }
        let total = upcoming.compactMap { $0.details?.value }.reduce(0, +)
        let code = Set(upcoming.compactMap { $0.details?.currency }).first ?? ""
        let insight = Insight(kind: .bills, relevance: relevance,
                              figure: "\(twoWeeks.count)",
                              figureLabel: twoWeeks.count == 1 ? "bill due in the next two weeks"
                                                                : "bills due in the next two weeks",
                              line: line, months: [], monthUnit: .count, sections: sections,
                              files: soon.map(\.url) + recurring.values.flatMap { $0.map(\.url) },
                              minis: [])
        return with(insight, [(money(total, code), "due in the next 30 days"),
                              ("\(recurring.count)", recurring.count == 1 ? "bill comes back" : "bills come back")])
    }

    /// Papers that run out: visas, insurances, warranties — and where the ID
    /// papers sit. Evidence: expiring(Context) -> Insight? 0x10046fe88 (8732
    /// bytes). The first loop (0x100470224-0x100470798) runs over context.files
    /// itself ([x20] at 0x1004701cc, no Context.of): a file needs details
    /// (getEnumTagSinglePayload 0x1004702e8, nil takes the next file) and an
    /// expiry (0x100470320-0x1004703a8: details.expires copied, nil skips at
    /// 0x1004703d0-0x1004703e8), and context.days(until: details!.expires!)
    /// must exceed −31 (startOfDay 0x100470564/0x10047057c, dateComponents
    /// 0x100470598, `cmn x20, #0x1f; b.le` 0x1004705f4); the survivors are
    /// sorted by expiry, soonest first (closure #2: details!.expires! <
    /// details!.expires!, Date.< 0x100469520). Context.of is called exactly
    /// once in this function, with the static array 0x100737580 = [5] =
    /// .idDocument (0x1004707dc-0x1004707f0); the guard is `!soon.isEmpty ||
    /// ids.count >= 2` (0x1004707f4-0x10047080c). The papers that run out this
    /// year are the soon files whose days(until: details!.expires!) <= 365
    /// (0x100470a34-0x100470a3c), each a row titled by InsightFile.title,
    /// detailed "Runs out " + when(date) (0x100470f54-0x100470fbc), valued
    /// day(date) (0x100470fd8), fraction nil, urgent when days < 61 (cset lt
    /// 0x100471020), files [url] — Section("Runs out", "soonest first")
    /// (0x100471174-0x1004711a0). The ID papers are sorted by title (closure
    /// #6: title < title, String.< at 0x100469b00/0x100469d58) and become rows
    /// titled by title, detailed by the folder or, when that is empty, the
    /// parent folder's name (url.deletingLastPathComponent().lastPathComponent
    /// 0x100471284-0x1004712b0), valued "", fraction nil, date nil, urgent
    /// false: Section("Your ID papers", "where each one is") (0x100471474-
    /// 0x1004714c4). relevance 0.9 when a paper runs out within two months (days
    /// < 61 at 0x100470cf8), else 0.6 when any runs out this year, else 0.35
    /// (0x100471bd4-0x100471c64). The line is "Next to run out: " + title +
    /// ", " + when(date) + "." for the first of the year's papers
    /// (0x1004717dc-0x1004718cc), else plural(ids.count, "ID paper", "ID
    /// papers") + " in your folders, each a click away." (0x100471724-
    /// 0x10047177c); figure and label are the year's count with "paper runs out
    /// within a year" / "papers run out within a year" (0x100471c50-
    /// 0x100471ce0), or the ID count with "ID papers" (0x100471c70-
    /// 0x100471cc0); months [], monthUnit .count, files the ID papers then the
    /// year's (append(contentsOf:) 0x100471cf8); the minis come through
    /// with(_:_:) as (the count within two months, "within two months") and
    /// (ids.count, "ID paper"/"ID papers") (0x100471e3c-0x100471f28).
    static func expiring(_ context: Context) -> Insight? {
        let soon = context.files.filter { file in
            guard let details = file.details, let expires = details.expires else { return false }
            return context.days(until: expires) > -31
        }.sorted { $0.details!.expires! < $1.details!.expires! }
        let ids = context.of(.idDocument).sorted { $0.title < $1.title }
        guard !soon.isEmpty || ids.count >= 2 else { return nil }
        let year = soon.filter { context.days(until: $0.details!.expires!) <= 365 }
        let runsOut = year.map { file -> Insight.Row in
            let date = file.details!.expires!
            let days = context.days(until: date)
            return Insight.Row(title: file.title,
                               detail: "Runs out " + context.when(date),
                               value: day(date), fraction: nil, date: date,
                               urgent: days < 61, files: [file.url])
        }
        let twoMonths = year.filter { context.days(until: $0.details!.expires!) < 61 }
        var sections = [Insight.Section(title: "Runs out", note: "soonest first", rows: runsOut)]
        if !ids.isEmpty {
            let rows = ids.map { file in
                Insight.Row(title: file.title,
                            detail: file.folder.isEmpty
                                ? file.url.deletingLastPathComponent().lastPathComponent
                                : file.folder,
                            value: "", fraction: nil, date: nil, urgent: false,
                            files: [file.url])
            }
            sections.append(Insight.Section(title: "Your ID papers", note: "where each one is", rows: rows))
        }
        let relevance = twoMonths.isEmpty ? (year.isEmpty ? 0.35 : 0.6) : 0.9
        let line: String
        let figure: String
        let label: String
        if let next = year.first {
            let date = next.details!.expires!
            line = "Next to run out: " + next.title + ", " + context.when(date) + "."
            figure = "\(year.count)"
            label = year.count == 1 ? "paper runs out within a year" : "papers run out within a year"
        } else {
            line = plural(ids.count, "ID paper", "ID papers") + " in your folders, each a click away."
            figure = "\(ids.count)"
            label = ids.count == 1 ? "ID paper" : "ID papers"
        }
        let insight = Insight(kind: .expiring, relevance: relevance, figure: figure,
                              figureLabel: label, line: line, months: [], monthUnit: .count,
                              sections: sections, files: ids.map(\.url) + year.map(\.url),
                              minis: [])
        return with(insight, [("\(twoMonths.count)", "within two months"),
                              ("\(ids.count)", ids.count == 1 ? "ID paper" : "ID papers")])
    }

    /// Where the money went, by month and by who was paid. Evidence:
    /// spending(Context) -> Insight? 0x1004720a4 (5976 bytes). The papers are
    /// context.of(.receipt, .invoice) (the static array 0x100737558 = [1, 0] at
    /// 0x1004722b8) kept when details is some, its value some (the nil byte at
    /// +0x38 is not 1, 0x100472364) and its currency some (+0x48 nonzero,
    /// 0x100472370); fewer than three (cmp #2; b.ls 0x100472424) answers nil.
    /// Dictionary(grouping:) by details!.currency! (0x10046d414, closure #3's
    /// nil paths both trap) and max(by:) { $0.value.count < $1.value.count }
    /// (0x10044db74, cmp at 0x10044dc38) name the currency code; the kept papers
    /// are those whose currency equals it (_stringCompareWithSmolCheck
    /// 0x100472524). context.months(kept, date:, value:) (0x1004580dc, closures
    /// #4 details?.date ?? date and #5 details?.value ?? 0 -- fcsel d9 at
    /// 0x100458944) charts the twelve months; total is their sum (0x10047271c-
    /// 0x1004727a4) and this the last month's value (0x100473664, 0 when there
    /// are no months). The papers with a payee (payee(details?.vendor) non-nil,
    /// 0x1004727b8-0x100472918) are grouped by payee(details!.vendor)! (0x10046d6dc,
    /// closure #6), each group summed over details?.value (compactMap's nil test
    /// 0x100472ac0, the reduce 0x100472b78-0x100472c20), and max(by:) { $0.value
    /// < $1.value || ($0.value == $1.value && $1.key < $0.key) } (0x10044dd38:
    /// fcmp/b.mi 0x10044de14, the tie going to the alphabetically first key via
    /// _stringCompareWithSmolCheck expecting .less 0x10044de3c) names the one
    /// paid most. relevance is 0.7 when a kept paper's details?.date ?? date is
    /// within the last thirty days (startOfDay 0x100472ec4/0x100472edc,
    /// dateComponents([.day]) 0x100472ef8, cmn #0x1f; b.gt 0x100472f68), else
    /// 0.5 (0x100472f84), plus min(Double(kept.count) / 200, 0.2) (ucvtf
    /// 0x10047349c, fdiv by 200.0, fcsel against 0.2 at 0x1004734c0, fadd
    /// 0x1004734e4). The line is money(total, code) + " across " + plural(the
    /// kept papers dated on or after months.first?.start ?? .distantPast,
    /// "payment", "payments") (0x100473008-0x10047335c, distantPast 0x1004731d8,
    /// >= 0x100473240) + " in the past year" (0x100473378) + ("; most to " +
    /// payee + "." when there is one, else ".": 0x100473390-0x100473404). The
    /// figure is money(this == 0 ? total : this, code) (fcsel d0, d8, d10, eq
    /// 0x1004734e0) labelled "spent in the past 12 months" or "spent this month"
    /// (0x1006d29f0 / 0x1006d29d0, csel 0x1004734f4); months, monthUnit
    /// .money(code), no sections, files the kept papers' urls (0x100473518-
    /// 0x1004735e0). The minis (with(_:_:) 0x100473744) are (money(last month's
    /// value, code), "last month") -- months.dropLast().last?.value ?? 0 at
    /// 0x10047340c-0x100473494 -- and this == 0 ? (money(this, code), "this
    /// month") : (money(total, code), "past 12 months") (fcmp/fcsel 0x100473670,
    /// the small strings built at 0x100473654-0x1004736ac).
    static func spending(_ context: Context) -> Insight? {
        let papers = context.of(.receipt, .invoice).filter { file in
            guard let details = file.details else { return false }
            return details.value != nil && details.currency != nil
        }
        guard papers.count > 2 else { return nil }
        let byCurrency = Dictionary(grouping: papers) { $0.details!.currency! }
        let code = byCurrency.max { $0.value.count < $1.value.count }?.key ?? ""
        let kept = papers.filter { $0.details!.currency! == code }
        let months = context.months(kept, date: { $0.details?.date ?? $0.date },
                                    value: { $0.details?.value ?? 0 })
        let total = months.map(\.value).reduce(0, +)
        let this = months.last?.value ?? 0
        let named = kept.filter { payee($0.details?.vendor) != nil }
        let byPayee = Dictionary(grouping: named) { payee($0.details!.vendor)! }
        let sums = byPayee.mapValues { files in
            files.compactMap { $0.details?.value }.reduce(0, +)
        }
        let top = sums.max { $0.value < $1.value || ($0.value == $1.value && $1.key < $0.key) }
        var relevance = kept.contains { context.days(until: $0.details?.date ?? $0.date) > -31 }
            ? 0.7 : 0.5
        relevance += min(Double(kept.count) / 200.0, 0.2)
        let since = months.first?.start ?? .distantPast
        let recent = kept.filter { ($0.details?.date ?? $0.date) >= since }
        var line = money(total, code) + " across " + plural(recent.count, "payment", "payments")
            + " in the past year"
        line += top.map { "; most to " + $0.key + "." } ?? "."
        let insight = Insight(kind: .spending, relevance: relevance,
                              figure: money(this == 0 ? total : this, code),
                              figureLabel: this == 0 ? "spent in the past 12 months" : "spent this month",
                              line: line, months: months, monthUnit: .money(code),
                              sections: [], files: kept.map(\.url), minis: [])
        let lastMonth = months.dropLast().last?.value ?? 0
        return with(insight, [(money(lastMonth, code), "last month"),
                              this == 0 ? (money(this, code), "this month")
                                         : (money(total, code), "past 12 months")])
    }

    /// Trips, from tickets and boarding passes. Evidence: trips(Context) ->
    /// Insight? 0x1004737fc (10 780 bytes). The tickets are context.of(.ticket)
    /// (the static array 0x100737530 = [6], 0x100473e5c), each dated
    /// details?.date ?? date (KeyDetails +0x24, InsightFile +0x18; the tag test
    /// on the fallback is the ??'s residue, 0x100473f14-0x100473fdc). The ones
    /// not yet past keep day >= 0 through days(until:) (nil day kept: cmp #1 /
    /// b.eq 0x100474134, tbz #63 0x10047413c) and sort by date < (sort thunk
    /// 0x10044d0e8 hands Date.< 0x100751c28 to the merged stable sort
    /// 0x10045d27c); the rest keep day < 0 (0x10047451c-0x100474528) and sort by
    /// date > (thunk 0x10044d180, Date.> 0x100751c20). Nothing coming up and
    /// under two tickets answers nil (0x10047462c-0x100474638). The past year
    /// starts a year before now (Calendar.date(byAdding: .year, value: -1, to:)
    /// 0x1004746a0, the .year tag from 0x100751ea8; a nil answer falls back to
    /// now, getEnumTag 0x1004746c8 / initializeWithCopy of context.now
    /// 0x1004746d4) and the past tickets dated on or after it are the recent
    /// ones (Comparable.>= with Date's witness 0x1005f93bc at 0x1004748dc, tbnz
    /// 0x1004748f4). Section "Coming up" / "soonest first"
    /// (0x100475124, 0x100617c20) is added only when something is coming up
    /// (0x1004749d4) with one row per ticket: title, detail when(date) with its
    /// first letter uppercased (prefix(1) 0x100474ba0, uppercased 0x100474bd0,
    /// dropFirst 0x100474bf8, append(contentsOf:) 0x100474c3c), value day(date)
    /// (0x100474d70), fraction nil, date, urgent when days(until:) < 3 (cmp #3
    /// cset lt 0x100474f9c), files [url]. Section "Journeys taken" / "newest
    /// first" (0x1004756b8, 0x100617c30) is added when any ticket is past and
    /// lists the first 60 of the past tickets (csel 0x100475168): title, empty
    /// detail (xzr / 0xE0 at 0x1004755c8), value day(date) inlined
    /// (0x10047531c-0x100475408), fraction nil, date, never urgent (strb wzr
    /// 0x1004755ec), files [url]. relevance is 0.9 when a coming ticket is within
    /// 30 days (cmp #0x1f, b.lt 0x100475d1c, 0x3feccccccccccccd at 0x100475a8c)
    /// and 0.7 otherwise (0x3fe6666666666666 at 0x100475d3c), or with
    /// nothing coming up min(Double(tickets.count) / 50, 0.3) + 0.3 (fdiv by 50
    /// 0x100475d60, fcsel 0x100475d74, fadd 0x100475d84). The line is "Next: " +
    /// title + ", " + when(date) + "." for the first coming ticket (0x100475738-
    /// 0x1004759f4), else plural(recent.count, "journey", "journeys") + " in the
    /// past year; the latest was " + (past.first?.title ?? "") + "." (0x1004757d0-
    /// 0x100475a64, the 35-byte literal at 0x1006d2980). figure is the coming
    /// count with "trip coming up" / "trips coming up" (0x100475e24-0x100475e6c)
    /// or the recent count with "journey in the past year" / "journeys in the
    /// past year" (0x1006d2960 / 0x1006d2940, csel 0x100475de4). months comes
    /// from Context.months(tickets, date: details?.date ?? date, value: 1) (the
    /// specialization 0x100458d70: the 1.0 at 0x100459290), monthUnit .count;
    /// files are the tickets' urls (0x100475e9c-0x100475f50). The minis
    /// (with(_:_:) 0x1004760bc) are (coming.count, "coming up") and
    /// (recent.count, "in the past year" 0x1006d2920).
    static func trips(_ context: Context) -> Insight? {
        let tickets = context.of(.ticket)
        let upcoming = tickets.filter { context.days(until: $0.details?.date ?? $0.date) >= 0 }
            .sorted { ($0.details?.date ?? $0.date) < ($1.details?.date ?? $1.date) }
        let past = tickets.filter { context.days(until: $0.details?.date ?? $0.date) < 0 }
            .sorted { ($0.details?.date ?? $0.date) > ($1.details?.date ?? $1.date) }
        guard !upcoming.isEmpty || tickets.count >= 2 else { return nil }
        let since = context.calendar.date(byAdding: .year, value: -1, to: context.now) ?? context.now
        let recent = past.filter { ($0.details?.date ?? $0.date) >= since }
        var sections: [Insight.Section] = []
        if !upcoming.isEmpty {
            sections.append(Insight.Section(title: "Coming up", note: "soonest first",
                rows: upcoming.map { file in
                    let date = file.details?.date ?? file.date
                    let when = context.when(date)
                    return Insight.Row(title: file.title,
                                       detail: when.prefix(1).uppercased() + when.dropFirst(),
                                       value: day(date), fraction: nil, date: date,
                                       urgent: context.days(until: date) < 3, files: [file.url])
                }))
        }
        if !past.isEmpty {
            sections.append(Insight.Section(title: "Journeys taken", note: "newest first",
                rows: past.prefix(60).map { file in
                    let date = file.details?.date ?? file.date
                    return Insight.Row(title: file.title, detail: "", value: day(date),
                                       fraction: nil, date: date, urgent: false, files: [file.url])
                }))
        }
        let relevance: Double, figure: String, figureLabel: String
        if upcoming.isEmpty {
            relevance = min(Double(tickets.count) / 50, 0.3) + 0.3
            figure = "\(recent.count)"
            figureLabel = recent.count == 1 ? "journey in the past year" : "journeys in the past year"
        } else {
            relevance = upcoming.contains { context.days(until: $0.details?.date ?? $0.date) < 31 }
                ? 0.9 : 0.7
            figure = "\(upcoming.count)"
            figureLabel = upcoming.count == 1 ? "trip coming up" : "trips coming up"
        }
        let line: String
        if let next = upcoming.first {
            line = "Next: " + next.title + ", " + context.when(next.details?.date ?? next.date) + "."
        } else {
            line = plural(recent.count, "journey", "journeys") + " in the past year; the latest was "
                + (past.first?.title ?? "") + "."
        }
        let insight = Insight(kind: .trips, relevance: relevance, figure: figure,
                              figureLabel: figureLabel, line: line,
                              months: context.months(tickets, date: { $0.details?.date ?? $0.date },
                                                     value: { _ in 1 }),
                              monthUnit: .count, sections: sections,
                              files: tickets.map(\.url), minis: [])
        return with(insight, [("\(upcoming.count)", "coming up"),
                              ("\(recent.count)", "in the past year")])
    }

    /// Tax papers gathered by the year their names print.
    /// Evidence: tax(Context) -> Insight? 0x10045364c (6380 bytes). The papers
    /// are context.of(.taxDocument) (the static array 0x100737400 = [3],
    /// 0x100453858-0x100453864); fewer than two answers nil (cmp #2; b.lo
    /// 0x100453874). `explicit` is papers.contains { taxYear(of: $0, calendar:
    /// context.calendar, indian: false).hasPrefix("FY") } (the loop
    /// 0x10045388c-0x10045390c calls the 0x100476218 specialization with w2 = 0,
    /// then hasPrefix "FY" 0x5946 at 0x1004538e0; tbnz leaves it at 0x100453900).
    /// groups = Dictionary(grouping: papers) { taxYear(of: $0, calendar:
    /// context.calendar, indian: explicit) } (0x100453938; the partial apply
    /// 0x10047f1e8 carries the context and the flag). keys = groups.keys
    /// sorted with the comparator inlined in the sort piece 0x10045d5cc:
    /// year(lhs) == year(rhs) ? lhs.hasPrefix("FY") : year(lhs) > year(rhs)
    /// (0x10045d65c-0x10045d6dc), where year(key) = Int(key.split {
    /// !$0.isNumber }.first ?? "") ?? 0 (closure 0x10045c17c: split
    /// 0x10044cb98, _parseInteger radix 10, nil -> 0 at 0x10045c27c). Each key
    /// is a Section titled by the key and noted plural(count, "paper",
    /// "papers") (0x100453aa4-0x100453b0c), its files sorted by title (the
    /// sort thunk 0x10044d218 hands the merged stable-sort pieces
    /// 0x100465ebc/0x100460f14 whose inlined comparison is title < title,
    /// _stringCompareWithSmolCheck expecting 1 at 0x100466074) as Row(title:
    /// file.title, detail: "", value: day(file.date), fraction: nil, date:
    /// file.date, urgent: false, files: [file.url]) (0x100453be4-0x100453e1c;
    /// fraction's nil is the byte 1 at +0x38 and the date is copied with tag
    /// 0 at 0x100453d28). The line joins the top key's sorted titles: fewer
    /// than four -> joined(", ") + "." (cmp #4 at 0x10045402c), else
    /// prefix(2).joined(", ") + " and " + "\(count - 2)" + " more." (" and "
    /// 0x100454168, " more." 0x1004541bc, the ArraySlice (0, 5) constant
    /// 0x100617bf0). When the top key prints "FY" (0x1004542ec) and one of its
    /// lowercased titles is "form 16" or starts with "form 16 "
    /// (0x100454320-0x100454398), the known papers 0x1007374c8 -- ("Form 16",
    /// ["form 16 "]), ("Form 26AS", ["form 26as"]), ("ITR acknowledgement",
    /// ["itr acknowledgement", "itr v"]) -- that no title matches ((title +
    /// " ").contains(alias), StringProtocol.contains 0x1005f9ec0 at
    /// 0x100454a54) are listed: line += " Not here yet: " +
    /// names.joined(separator: ", ") + "." (0x100454bf8-0x100454cc4) and a
    /// Section(title: "Not here yet", note: keys[0], rows: names as Row(title:
    /// name, detail: "Usually filed with Form 16" (0x1006d2a80), value: "",
    /// fraction: nil, date: nil, urgent: false, files: [])) is inserted at
    /// index 0 (replaceSubrange 0..<0 with one element, 0x100454ed0). season
    /// is (6...7).contains(calendar.component(.month, from: now)) ((month &
    /// ~1) == 6 at 0x100454470) and flag = keys[0].hasPrefix("FY") && season
    /// (0x1004545b0). relevance = min(Double(papers.count) / 100, 0.1) +
    /// (flag ? 0.8 : 0.45) (0x1004544c8-0x10045476c); figure is
    /// "\(groups[keys[0]]!.count)" and figureLabel plural(count, "paper",
    /// "papers") + " for " + keys[0] (0x10045450c-0x1004545a0); kind byte 4,
    /// months [], monthUnit .count, files = papers.map(\.url) (0x1004545f0-
    /// 0x100454688); the minis are (groups.count, groups.count == 1 ? "year" :
    /// "years") and (papers.count, "papers in all") (0x100454718-0x100454830).
    static func tax(_ context: Context) -> Insight? {
        let papers = context.of(.taxDocument)
        guard papers.count >= 2 else { return nil }
        let explicit = papers.contains {
            taxYear(of: $0, calendar: context.calendar, indian: false).hasPrefix("FY")
        }
        let groups = Dictionary(grouping: papers) {
            taxYear(of: $0, calendar: context.calendar, indian: explicit)
        }
        func year(_ key: String) -> Int {
            Int(key.split { !$0.isNumber }.first ?? "") ?? 0
        }
        let keys = groups.keys.sorted { lhs, rhs in
            let lhsYear = year(lhs), rhsYear = year(rhs)
            return lhsYear == rhsYear ? lhs.hasPrefix("FY") : lhsYear > rhsYear
        }
        var sections = keys.map { key -> Insight.Section in
            let files = groups[key]!.sorted { $0.title < $1.title }
            return Insight.Section(title: key, note: plural(files.count, "paper", "papers"),
                                   rows: files.map { file in
                Insight.Row(title: file.title, detail: "", value: day(file.date), fraction: nil,
                            date: file.date, urgent: false, files: [file.url])
            })
        }
        let top = groups[keys[0]]!
        let titles = top.map(\.title).sorted()
        var line = titles.count < 4
            ? titles.joined(separator: ", ") + "."
            : titles.prefix(2).joined(separator: ", ") + " and \(titles.count - 2) more."
        let lowercased = top.map { $0.title.lowercased() }
        if keys[0].hasPrefix("FY"),
           lowercased.contains(where: { $0 == "form 16" || $0.hasPrefix("form 16 ") }) {
            let known: [(String, [String])] = [
                ("Form 16", ["form 16 "]),
                ("Form 26AS", ["form 26as"]),
                ("ITR acknowledgement", ["itr acknowledgement", "itr v"]),
            ]
            let missing = known.filter { entry in
                !lowercased.contains { title in
                    entry.1.contains { alias in (title + " ").contains(alias) }
                }
            }
            if !missing.isEmpty {
                let names = missing.map { $0.0 }
                line += " Not here yet: " + names.joined(separator: ", ") + "."
                sections.insert(Insight.Section(title: "Not here yet", note: keys[0],
                                                rows: names.map { name in
                    Insight.Row(title: name, detail: "Usually filed with Form 16", value: "",
                                fraction: nil, date: nil, urgent: false, files: [])
                }), at: 0)
            }
        }
        let season = (6...7).contains(context.calendar.component(.month, from: context.now))
        let flag = keys[0].hasPrefix("FY") && season
        let relevance = min(Double(papers.count) / 100, 0.1) + (flag ? 0.8 : 0.45)
        let insight = Insight(kind: .tax, relevance: relevance,
                              figure: "\(top.count)",
                              figureLabel: plural(top.count, "paper", "papers") + " for " + keys[0],
                              line: line, months: [], monthUnit: .count, sections: sections,
                              files: papers.map(\.url), minis: [])
        return with(insight, [("\(groups.count)", groups.count == 1 ? "year" : "years"),
                              ("\(papers.count)", "papers in all")])
    }

    /// The tax year a paper's name prints: "FY 2025-26" for a name printing
    /// "FY 2025-26" or "AY 2026-27"; with no printed year, Indian papers get
    /// the April-to-March year of their date and other papers the bare year.
    /// Evidence: taxYear(of:calendar:indian:) 0x100476218 (3296 B), a String.
    /// The name is url.lastPathComponent (InsightFile field 0, 0x1004762e8)
    /// as NSString.deletingPathExtension (0x100476320). The FY pattern
    /// 0x1006d28c0 `(?i)\bFY\s?(\d{4})\s?-\s?(\d{2,4})` is searched with
    /// .regularExpression (range(of:options:locale:) 0x1005f9ea8 at
    /// 0x1004763cc, options 0x400); a match's first digit run -- split {
    /// !$0.isNumber } (0x1005f9380), first, String.init(Substring) 0x1005f9e18,
    /// _parseInteger radix 10 (0x1004766fc) -- is the year and the label is
    /// "FY " + year + "-" + String(format: "%02d", (year + 1) % 100) ("FY "
    /// 0x5946/0x20 at 0x100476840, '-' 0x100476884, adds #1 at 0x1004768bc,
    /// the /100 magic 0x70a3…a3d7 and msub at 0x1004768f4, "%02d" 0x100476df8).
    /// A nil parse or no match tries the AY pattern 0x1006d28f0 (0x10047677c);
    /// its year labels "FY " + (year - 1) + "-" + String(format: "%02d", year
    /// % 100) (0x100476d38-0x100476de4). Otherwise the calendar's year of
    /// file.date (InsightFile field 2, 0x100476bd4; component(_:from:) at
    /// 0x100476be8) answers "\(year)" when `indian` is clear (tbz at
    /// 0x100476c04 -> 0x100476d18), else month > 3 keeps the year and earlier
    /// months take the year before (cmp #3 at 0x100476c40) in "FY " + start +
    /// "-" + String(format: "%02d", (start + 1) % 100) (0x100476c50-0x100476e04).
    static func taxYear(of file: InsightFile, calendar: Calendar, indian: Bool) -> String {
        let name = (file.url.lastPathComponent as NSString).deletingPathExtension
        let fy = name.range(of: #"(?i)\bFY\s?(\d{4})\s?-\s?(\d{2,4})"#, options: .regularExpression)
        if let printed = fy, let year = Int(name[printed].split { !$0.isNumber }.first ?? "") {
            return "FY \(year)-\(String(format: "%02d", (year + 1) % 100))"
        }
        let ay = name.range(of: #"(?i)\bAY\s?(\d{4})\s?-\s?(\d{2,4})"#, options: .regularExpression)
        if let printed = ay, let year = Int(name[printed].split { !$0.isNumber }.first ?? "") {
            return "FY \(year - 1)-\(String(format: "%02d", year % 100))"
        }
        let year = calendar.component(.year, from: file.date)
        guard indian else { return "\(year)" }
        let month = calendar.component(.month, from: file.date)
        let start = month > 3 ? year : year - 1
        return "FY \(start)-\(String(format: "%02d", (start + 1) % 100))"
    }

    /// Study material by subject, with what is due soon.
    /// Evidence: studies(Context) -> Insight? 0x100476ef8 (7168 bytes). The
    /// files are context.of(.studyMaterial) (the static array 0x1007373d8 =
    /// [8], 0x100477288-0x100477294); fewer than four answers nil (cmp #4;
    /// b.lo 0x1004772a0). groups = Dictionary(grouping: files) { subject(of:
    /// $0.title) ?? "Other" } (0x1004772bc; the key closure 0x10046e8ac calls
    /// subject(of:) 0x10046d9c8 and falls back to "Other" at 0x10046e970).
    /// byCount = Array(groups) sorted (thunk 0x10044d654, the comparator
    /// inlined in the insertion-sort piece 0x100466a68: value.count
    /// descending, equal counts by key ascending, _stringCompareWithSmolCheck
    /// expecting 1 at 0x100466b20). The fraction denominator is
    /// Double(byCount.first?.value.count ?? 1) (0x100477384-0x1004773a0).
    /// recent = the files whose details and details.date exist and whose
    /// details.date is 0...30 days before now (dateComponents([.day], from:
    /// startOfDay(details.date), to: startOfDay(now)).day, cmp #0x1e; b.hi at
    /// 0x1004775e4), sorted by details?.date ?? date ascending (thunk
    /// 0x10044d050, the trips upcoming pieces 0x100466108/0x100461778). When
    /// recent is not empty the first section is Section(title: "Due soon",
    /// note: "the next 30 days" (0x1006d2800), rows: recent.map { Row(title:
    /// file.title, detail: "Due " + when(date), value: day(date), fraction:
    /// nil, date: date, urgent: days(until: date) < 4 (cmp #4; cset lt
    /// 0x10047790c), files: [url]) }) (0x1004776e4-0x100477ab8). Then
    /// Section(title: "By subject", note: plural(byCount.count, "subject",
    /// "subjects") (0x100477ac0-0x100477af4), rows: byCount.map { key, group
    /// in Row(title: key, detail: "latest " + day(latest), value:
    /// "\(group.count)", fraction: Double(group.count) / busiest, date:
    /// latest, urgent: false, files: group.sorted { $0.date > $1.date
    /// }.map(\.url)) }) where latest = group.map(\.date).max() ?? context.now
    /// (the map 0x100477b78-0x100477c0c, Comparable.< 0x1005f93b0 in the max
    /// loop 0x1004780d8-0x100478150, the context.now copy on the nil path
    /// 0x100477cdc, "latest " 0x100477d4c; the sort thunk 0x10044d2b0 with
    /// Date.>; fdiv 0x100478038). The line is "Most notes: " + byCount[0].key
    /// + " (" + "\(byCount[0].value.count)" + ")." (0x1004783dc-0x100478494),
    /// plus " Next due: " + recent[0].title + ", " +
    /// when(recent[0].details!.date!) + "." when recent is not empty
    /// (0x10047849c-0x100478644). relevance = (files.contains {
    /// dateComponents([.day], from: startOfDay(file.date), to:
    /// startOfDay(now)).day ?? 0 >= -30 } ? 0.7 : 0.4) + (recent.isEmpty ? 0 :
    /// 0.2) (0x100478204-0x1004783c4: cmn #0x1e; b.ge 0x1004783ac, 0.7 =
    /// 0x3fe6666666666666 at 0x100478398, 0.4 = 0x3fd999999999999a at
    /// 0x100478204, 0.2 = 0x3fc999999999999a at 0x100478660, fadd 0x100478790).
    /// figure is "\(recent.count)" and figureLabel is recent.count == 1 ?
    /// "subject" : "subjects" (0x100478798-0x1004787c0); kind byte 5; months =
    /// context.months(files) with both defaults (0x1004786c0); monthUnit
    /// .count; files = files.map(\.url); the minis are (files.count, "notes
    /// and assignments" (0x1006d2820)) and (recent.count, "due in the next 30
    /// days" (0x1006d2840)) (0x1004788c0-0x100478920).
    static func studies(_ context: Context) -> Insight? {
        let files = context.of(.studyMaterial)
        guard files.count >= 4 else { return nil }
        let groups = Dictionary(grouping: files) { subject(of: $0.title) ?? "Other" }
        let byCount = groups.sorted { lhs, rhs in
            if lhs.value.count != rhs.value.count { return lhs.value.count > rhs.value.count }
            return lhs.key < rhs.key
        }
        let busiest = Double(byCount.first?.value.count ?? 1)
        let recent = files.filter { file in
            guard let details = file.details, let date = details.date else { return false }
            let days = context.calendar.dateComponents([.day],
                                                       from: context.calendar.startOfDay(for: date),
                                                       to: context.calendar.startOfDay(for: context.now)).day ?? 0
            return (0...30).contains(days)
        }.sorted { ($0.details?.date ?? $0.date) < ($1.details?.date ?? $1.date) }
        var sections: [Insight.Section] = []
        if !recent.isEmpty {
            sections.append(Insight.Section(title: "Due soon", note: "the next 30 days",
                                            rows: recent.map { file in
                let date = file.details!.date!
                return Insight.Row(title: file.title, detail: "Due " + context.when(date),
                                   value: day(date), fraction: nil, date: date,
                                   urgent: context.days(until: date) < 4, files: [file.url])
            }))
        }
        sections.append(Insight.Section(title: "By subject",
                                        note: plural(byCount.count, "subject", "subjects"),
                                        rows: byCount.map { key, group in
            let latest = group.map(\.date).max() ?? context.now
            return Insight.Row(title: key, detail: "latest " + day(latest),
                               value: "\(group.count)", fraction: Double(group.count) / busiest,
                               date: latest, urgent: false,
                               files: group.sorted { $0.date > $1.date }.map(\.url))
        }))
        var line = "Most notes: " + byCount[0].key + " (" + "\(byCount[0].value.count)" + ")."
        if let next = recent.first {
            line += " Next due: " + next.title + ", " + context.when(next.details!.date!) + "."
        }
        let active = files.contains { file in
            let days = context.calendar.dateComponents([.day],
                                                       from: context.calendar.startOfDay(for: file.date),
                                                       to: context.calendar.startOfDay(for: context.now)).day ?? 0
            return days >= -30
        }
        let relevance = (active ? 0.7 : 0.4) + (recent.isEmpty ? 0 : 0.2)
        let insight = Insight(kind: .studies, relevance: relevance,
                              figure: "\(recent.count)",
                              figureLabel: recent.count == 1 ? "subject" : "subjects",
                              line: line, months: context.months(files), monthUnit: .count,
                              sections: sections, files: files.map(\.url), minis: [])
        return with(insight, [("\(files.count)", "notes and assignments"),
                              ("\(recent.count)", "due in the next 30 days")])
    }

    /// Photos of people, places and days worth remembering.
    /// Evidence: memories(Context) -> Insight? 0x100454f28 (7000 bytes).
    /// context.of(.photo) (0x1004551e0) with fewer than 20 files answers nil
    /// (cmp #0x14 / b.lo 0x1004551ec-0x1004551f0). The photos whose folder has the
    /// prefix "Events/" (hasPrefix 0x100455278) are grouped by folder (closure #1
    /// (InsightFile) -> String, grouping 0x100455360) and the groups with an empty
    /// key are dropped (closure #3 { !$0.key.isEmpty }, _NativeDictionary.filter
    /// 0x100455384): the occasions. Every photo is paired with the first theme whose
    /// folderName its folder has as suffix (Theme.allCases, 11 raw values at
    /// 0x1007373a8, hasSuffix 0x1004555e4, the pairing skipped when none matches at
    /// 0x1004555f8-0x100455600); the pairs are grouped by theme (closure #1
    /// (Theme, InsightFile) -> Theme, grouping 0x1004556a4) and the groups sorted
    /// by size, ties by the theme's rawValue (closure #4 0x10045c44c): byTheme.
    /// context.months(photos, date: \.date, value: { _ in 1 }) (0x100455998, the
    /// value 1.0 is the fmov d8, #1.0 at 0x100459e38) is the chart, and its total
    /// (reduce at 0x100455a80-0x100455ae8, fcvtzs 0x100456170) the number of photos
    /// taken in the past year. When byTheme is not empty (0x100455c28) each group
    /// becomes a row titled by the theme's folderName (jump table 0x10061c115),
    /// detailed by Double(count) / Double(photos.count) formatted
    /// .percent.precision(.fractionLength(0)) (0x100455e24-0x100455ef0) + " of
    /// photos" (append 0x100455f30), valued "\(count)" (description 0x100455f5c),
    /// fraction Double(count) / Double(first.count) (fdiv 0x100456058), date nil,
    /// urgent false, files the group's urls: Section("What you photograph", "by
    /// subject") (0x10045612c-0x100456168). When the occasions are not empty
    /// (0x100455b48) each becomes a row titled by the folder, detailed plural(count,
    /// "photo or video", "photos and videos") (closure #5 0x10045c50c), valued "",
    /// fraction nil, date the newest file's date (max 0x10045c67c), urgent false,
    /// files the group's urls, sorted newest first ((date ?? .distantPast) >,
    /// 0x10045eefc-0x10045f01c): Section("Occasions", plural(occasions.count,
    /// "occasion", "occasions")) (0x100455b5c-0x100455c04). A photo taken within the
    /// last sixty days among the occasions makes the insight recent (days(until:)
    /// >= -60, 0x100456330-0x1004563c0). The line is "Most photographed: " + the
    /// leading theme's folderName lowercased, then "." when there are no occasions
    /// (0x1004565e4) else "; " + plural(occasions.count, "occasion", "occasions") +
    /// " gathered." (0x1004564bc-0x10045652c); with no theme at all it is
    /// plural(photos.count, "photo", "photos") + " in your folders." (0x100456550-
    /// 0x1004565d0). relevance 0.35 + min(Double(count) / 1e12, 0.25) + (recent ?
    /// 0.1 : 0) (0x100456714-0x100456828); figure "\(photos.count)", figureLabel
    /// "photo in the past year" when exactly one was taken this year else "photos
    /// in the past year" (0x100456790-0x10045679c); months the chart, monthUnit
    /// .count, files every photo; the minis come through with(_:_:) as
    /// (occasions.count, "occasion"/"occasions") and (photos.count, "photos in
    /// all") (0x1004567c0-0x100456918).
    static func memories(_ context: Context) -> Insight? {
        let photos = context.of(.photo)
        guard photos.count >= 20 else { return nil }
        let occasions = Dictionary(grouping: photos.filter { $0.folder.hasPrefix("Events/") },
                                   by: \.folder).filter { !$0.key.isEmpty }
        let themed = photos.compactMap { file -> (Theme, InsightFile)? in
            guard let theme = Theme.allCases.first(where: { file.folder.hasSuffix($0.folderName) }) else { return nil }
            return (theme, file)
        }
        // The pairs grouped by theme (0x1004556a4), each group reduced to its files
        // (mapValues: _DictionaryStorage.copy 0x1004556d4, the per-bucket [InsightFile]
        // built at 0x100455738-0x1004558f8), sorted by size then by rawValue (0x100455974).
        let byTheme = Dictionary(grouping: themed, by: \.0)
            .mapValues { $0.map(\.1) }
            .sorted { lhs, rhs in
                if lhs.value.count != rhs.value.count { return rhs.value.count < lhs.value.count }
                return lhs.key.rawValue < rhs.key.rawValue
            }
        let months = context.months(photos, date: \.date, value: { _ in 1 })
        let thisYear = Int(months.reduce(0) { $0 + $1.value })
        var sections: [Insight.Section] = []
        if let first = byTheme.first {
            let share = Double(first.value.count)
            let rows = byTheme.map { entry in
                Insight.Row(title: entry.key.folderName,
                            detail: (Double(entry.value.count) / Double(photos.count))
                                .formatted(.percent.precision(.fractionLength(0))) + " of photos",
                            value: "\(entry.value.count)",
                            fraction: Double(entry.value.count) / share, date: nil, urgent: false,
                            files: entry.value.map(\.url))
            }
            sections.append(Insight.Section(title: "What you photograph", note: "by subject", rows: rows))
        }
        if !occasions.isEmpty {
            let rows = occasions.map { folder, files in
                Insight.Row(title: folder,
                            detail: plural(files.count, "photo or video", "photos and videos"),
                            value: "", fraction: nil, date: files.map(\.date).max(),
                            urgent: false, files: files.map(\.url))
            }.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
            sections.append(Insight.Section(title: "Occasions",
                                            note: plural(occasions.count, "occasion", "occasions"),
                                            rows: rows))
        }
        let recent = occasions.values.joined().contains { context.days(until: $0.date) >= -60 }
        var line = ""
        if let top = byTheme.first {
            line = "Most photographed: " + top.key.folderName.lowercased()
            if occasions.isEmpty {
                line += "."
            } else {
                line += "; " + plural(occasions.count, "occasion", "occasions") + " gathered."
            }
        } else {
            line = plural(photos.count, "photo", "photos") + " in your folders."
        }
        let insight = Insight(kind: .memories,
                              relevance: 0.35 + min(Double(photos.count) / 1_000_000_000_000, 0.25)
                                  + (recent ? 0.1 : 0),
                              figure: "\(photos.count)",
                              figureLabel: thisYear == 1 ? "photo in the past year" : "photos in the past year",
                              line: line, months: months, monthUnit: .count, sections: sections,
                              files: photos.map(\.url), minis: [])
        return with(insight, [("\(occasions.count)", occasions.count == 1 ? "occasion" : "occasions"),
                              ("\(photos.count)", "photos in all")])
    }

    /// Screenshots taken and never looked at again. Evidence: screenshots(Context)
    /// -> Insight? 0x100478a94 (7 308 bytes). Fewer than ten screenshots answer
    /// nil (cmp #0xa, b.lo 0x100478e1c). They are grouped by the app their title
    /// starts with — closure #1 0x10045c7a0 walks ScreenApps.apps (30 pairs, 32
    /// bytes apart) and answers the first name that title.lowercased() hasPrefix
    /// name.lowercased(), else "Other" (0x10045c854) — and the groups sort by
    /// count (sort thunk 0x10044d654 / comparator 0x100463e90: cset lo on the two
    /// counts at 0x100464138, ties keep their order). The largest count (max of
    /// the counts 0x1004792b0, 1 when there is none) divides each row's share.
    /// Section "By app" / "from their names" (0x100479710, 0x1006d25f0) has one
    /// row per group: title the key, detail ByteCountFormatter.string(
    /// fromByteCount:countStyle: .file) of the group's sizes (0x1004794ac), value
    /// the count, fraction count / largest (0x100479640), date nil, never urgent,
    /// files the group's urls newest first (sort thunk 0x10044d2b0 hands Date.>
    /// 0x100751c20). The screenshots whose days(until: date) are at most -91
    /// (cmn #0x5b, b.gt 0x1004790f8) are the old ones; their total size is the
    /// note of section "Older than three months" (0x1006d2610; the formatter
    /// 0x100479840, the store 0x100479be8), whose rows are the first 60 of them
    /// oldest first (sort thunk 0x10044d348 hands Date.< 0x100751c28; cmp #0x3c
    /// 0x100479890): title, empty detail, day(date), fraction nil, date, never
    /// urgent, files [url]. The screenshots dated on or after the start of the
    /// current month (calendar.dateInterval(of: .month, for: now)?.start ?? now,
    /// 0x100479c9c-0x100479d30) are this month's. The line is "Most from " + key
    /// + " (" + count + ")." for the first group not named "Other" (0x100479e84-
    /// 0x100479f74), else plural(count, "screenshot", "screenshots") + " in your
    /// folders." (0x100479f88-0x10047a004) + "" / " One is older than three
    /// months." (0x1006d26d0) / " " + old.count + " are older than three months."
    /// (0x10047a068-0x10047a0bc). relevance is min(Double(count) / 400, 0.2) + 0.3
    /// (fdiv 0x10047a1f0, fcsel 0x10047a208, fadd 0x10047a310); figure is this
    /// month's count with "screenshot this month" / "screenshots this month"
    /// (0x1006d26b0 / 0x1006d2670, csel 0x10047a23c); months come from
    /// Context.months(shots, date: \.date, value: 1) (the specialization 0x100459960
    /// shared with videos), monthUnit .count; files the urls. The minis are
    /// (count, "in all") and (the old total's size string, "older than three
    /// months" 0x1006d2690).
    static func screenshots(_ context: Context) -> Insight? {
        let shots = context.of(.screenshot)
        guard shots.count >= 10 else { return nil }
        let byApp = Dictionary(grouping: shots) { file in
            ScreenApps.apps.first { file.title.lowercased().hasPrefix($0.name.lowercased()) }?.name ?? "Other"
        }.sorted { $0.value.count > $1.value.count }
        let busiest = Double(byApp.map { $0.value.count }.max() ?? 1)
        let old = shots.filter { context.days(until: $0.date) <= -91 }
        var sections = [Insight.Section(title: "By app", note: "from their names",
            rows: byApp.map { key, files in
                let bytes = files.reduce(0) { $0 + $1.size }
                return Insight.Row(title: key,
                                   detail: ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file),
                                   value: "\(files.count)", fraction: Double(files.count) / busiest,
                                   date: nil, urgent: false, files: files.sorted { $0.date > $1.date }.map(\.url))
            })]
        let oldBytes = old.reduce(0) { $0 + $1.size }
        let oldSize = ByteCountFormatter.string(fromByteCount: Int64(oldBytes), countStyle: .file)
        sections.append(Insight.Section(title: "Older than three months", note: oldSize,
            rows: old.sorted { $0.date < $1.date }.prefix(60).map { file in
                Insight.Row(title: file.title, detail: "", value: day(file.date), fraction: nil,
                            date: file.date, urgent: false, files: [file.url])
            }))
        let monthStart = context.calendar.dateInterval(of: .month, for: context.now)?.start ?? context.now
        let thisMonth = shots.filter { $0.date >= monthStart }
        var line: String
        if let top = byApp.first(where: { $0.key != "Other" }) {
            line = "Most from " + top.key + " (" + "\(top.value.count)" + ")."
        } else {
            line = plural(shots.count, "screenshot", "screenshots") + " in your folders."
            if old.count == 1 {
                line += " One is older than three months."
            } else if old.count > 1 {
                line += " \(old.count) are older than three months."
            }
        }
        let insight = Insight(kind: .screenshots, relevance: min(Double(shots.count) / 400, 0.2) + 0.3,
                              figure: "\(thisMonth.count)",
                              figureLabel: thisMonth.count == 1 ? "screenshot this month" : "screenshots this month",
                              line: line, months: context.months(shots, date: \.date, value: { _ in 1 }),
                              monthUnit: .count, sections: sections,
                              files: shots.map(\.url), minis: [])
        return with(insight, [("\(shots.count)", "in all"), (oldSize, "older than three months")])
    }

    /// Videos and where they live.
    /// Evidence: videos(Context) -> Insight?
    /// Videos by the sort of video, then the biggest ones. Evidence: videos(Context)
    /// 0x100456a80 — context.of(.video) (0x100456ca0) with fewer than 5 files answers
    /// nil (0x100456ca8); the folder names of VideoKind.allCases (static array 0x100748ae0,
    /// nine raw values) through the switch at 0x100456dc0-0x100456e8c give the names
    /// "Camera clips", "Screen recordings", "Meetings & talks", "Reels & clips", "Music
    /// videos", "Films & shows", "Tutorials & how-tos" (0x1006d2590) and "Gameplay" (the
    /// ninth has none); Dictionary(grouping:) keyed by the first name the file's folder
    /// contains, else "Other videos" (grouping specialization 0x10046ee2c, contains
    /// 0x10046ef54, the fallback built at 0x10046ef70); the groups sorted by their
    /// total size, ties by key (closure #3 0x10045c88c); up to 10 groups (min at
    /// 0x100457054-0x100457060) each sorted by size (closure #5) become rows titled by
    /// the key, "1 video" / "N videos" (0x100457124-0x1004571b0),
    /// ByteCountFormatter.string(fromByteCount:countStyle: .file) of the group
    /// (0x1004571c8), the group's share of the total bytes (0x1004572fc, 1 when nothing),
    /// date nil, urgent false; the first group's files, up to 10, become rows titled by
    /// InsightFile.title, the date as .dateTime.day(.defaultDigits).month(.abbreviated)
    /// .year(.defaultDigits) (0x100457518-0x100457608), the file's size, fraction nil;
    /// sections [Section("By sort", "by space", group rows), Section("Biggest", nil,
    /// file rows)] (0x1004573e4-0x100457440, 0x1004577c8-0x1004577e4); the line is
    /// plural(count, "video", "videos") + "; " + firstKey.lowercased() + " take the most
    /// space" + "." (0x1004577e8-0x100457908); relevance 0.3 + min(Double(total) /
    /// 1e12, 0.2) (0x100457a18-0x100457ae8); figure = the total bytes, figureLabel "of
    /// videos", months [], files = every video; the minis come through with(_:_:) as
    /// (count, "videos") and (the biggest file's bytes, "the biggest")
    /// (0x100457a58-0x100457be8).
    static func videos(_ context: Context) -> Insight? {
        let films = context.of(.video)
        guard films.count >= 5 else { return nil }
        let total = films.reduce(0) { $0 + $1.size }
        let names = ["Camera clips", "Screen recordings", "Meetings & talks", "Reels & clips",
                     "Music videos", "Films & shows", "Tutorials & how-tos", "Gameplay"]
        let groups = Dictionary(grouping: films) { file in
            names.first { file.folder.contains($0) } ?? "Other videos"
        }.sorted { lhs, rhs in
            let left = lhs.value.reduce(0) { $0 + $1.size }
            let right = rhs.value.reduce(0) { $0 + $1.size }
            return left == right ? lhs.key < rhs.key : left > right
        }
        let rows = groups.prefix(10).map { group -> Insight.Row in
            let ordered = group.value.sorted { $0.size > $1.size }
            let bytes = ordered.reduce(0) { $0 + $1.size }
            return Insight.Row(title: group.key,
                               detail: plural(ordered.count, "video", "videos"),
                               value: ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file),
                               fraction: total > 0 ? Double(bytes) / Double(total) : 1,
                               date: nil, urgent: false, files: ordered.map(\.url))
        }
        let biggest = (groups.first?.value ?? []).sorted { $0.size > $1.size }.prefix(10)
        let fileRows = biggest.map { file in
            Insight.Row(title: file.title,
                         detail: file.date.formatted(.dateTime.day(.defaultDigits).month(.abbreviated).year(.defaultDigits)),
                         value: ByteCountFormatter.string(fromByteCount: file.size, countStyle: .file),
                         fraction: nil, date: nil, urgent: false, files: [file.url])
        }
        var line = plural(films.count, "video", "videos") + "; "
        if let first = groups.first {
            line += first.key.lowercased() + " take the most space"
        }
        line += "."
        let insight = Insight(kind: .videos, relevance: 0.3 + min(Double(total) / 1_000_000_000_000, 0.2),
                              figure: ByteCountFormatter.string(fromByteCount: total, countStyle: .file),
                              figureLabel: "of videos",
                              line: line,
                              months: [], monthUnit: .count,
                              sections: [Insight.Section(title: "By sort", note: "by space", rows: rows),
                                         Insight.Section(title: "Biggest", note: nil, rows: fileRows)],
                              files: films.map(\.url), minis: [])
        let largest = biggest.first?.size ?? 0
        return with(insight, [("\(films.count)", "videos"),
                              (ByteCountFormatter.string(fromByteCount: largest, countStyle: .file), "the biggest")])
    }

    /// A copy of an insight whose minis are value-label pairs. Evidence: static
    /// with(_: Insight, [(String, String)]) -> Insight, specialization 0x10046fa60 —
    /// the insight copied (0x10046fabc), a [Mini] of the pairs' count (0x10046fadc),
    /// each pair stored as (value, label) (0x10046fb20-0x10046fb24).
    static func with(_ insight: Insight, _ minis: [(String, String)]) -> Insight {
        var copy = insight
        copy.minis = minis.map { Insight.Mini(value: $0.0, label: $0.1) }
        return copy
    }

    /// Big files you may have forgotten, biggest first. Evidence: storage(Context)
    /// -> Insight? 0x10047a508 (4 408 bytes). Fewer than thirty files answer nil
    /// (cmp #0x1e, b.lo 0x10047a690) as does an empty total size (cmp #0, b.le
    /// 0x10047a7b8). The files are grouped by category ?? .other (grouping
    /// specialization 0x10046f40c: ldrb of the category, cmp #0x16 / csel #0x15 at
    /// 0x10046f4c4), each group mapped to (category, bytes, files) by closure #2
    /// 0x10045ca8c and sorted by bytes (sort thunk 0x10044d76c). Section "By kind"
    /// / "by space" (0x10047aea4, 0x100617c10) takes the first twelve groups
    /// (cmp #0xc 0x10047a890) as rows: title category.plural (the inlined switch
    /// 0x10047a958-0x10047ab9c: label + "s" for the regular cases, "Tickets and
    /// bookings" 0x1006c9420, "Study material", "Audio", "Code", "Other" as they
    /// are), detail plural(count, "file", "files") (0x10047abf0-0x10047ac54),
    /// value ByteCountFormatter.string(fromByteCount:countStyle: .file) of the
    /// group (0x10047ac6c), fraction bytes / total (0x10047add4), date nil,
    /// never urgent, files the group's urls largest first (sort thunk 0x10044d3e0)
    /// up to 200 (cmp #0xc8 0x10047acd4). The line is top.plural + " take the
    /// most: " (0x1006d2530) + the top group's size string + "." (0x10047af3c-
    /// 0x10047afd4; the plural's switch inlined again at 0x10047af0c-0x10047b5d8).
    /// relevance is the constant 0.3 (0x3fc3333333333333 at 0x10047b364); figure
    /// is the total's size string with "in your folders" (0x10047b370); months
    /// come from Context.months(files, date: \.date, value: Double(size))
    /// (specialization 0x10045a424: ldrsw +0x1c / scvtf 0x10045ac50), monthUnit
    /// .bytes; files the urls. The minis are (count, "files") and (the size of
    /// this month's arrivals — those dated on or after the start of the current
    /// month, 0x10047b0e8-0x10047b1f8 — "arrived this month" 0x1006d2550).
    static func storage(_ context: Context) -> Insight? {
        let files = context.files
        guard files.count >= 30 else { return nil }
        let total = files.reduce(0) { $0 + $1.size }
        guard total > 0 else { return nil }
        let groups = Dictionary(grouping: files) { $0.category ?? .other }
            .map { key, files -> (FileCategory, Int64, [InsightFile]) in
                (key, files.reduce(0) { $0 + $1.size }, files)
            }
            .sorted { $0.1 > $1.1 }
        let sections = [Insight.Section(title: "By kind", note: "by space",
            rows: groups.prefix(12).map { category, bytes, files in
                Insight.Row(title: category.plural, detail: plural(files.count, "file", "files"),
                            value: ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file),
                            fraction: Double(bytes) / Double(total), date: nil, urgent: false,
                            files: files.sorted { $0.size > $1.size }.prefix(200).map(\.url))
            })]
        let monthStart = context.calendar.dateInterval(of: .month, for: context.now)?.start ?? context.now
        let arrived = files.filter { $0.date >= monthStart }
        let arrivedBytes = arrived.reduce(0) { $0 + $1.size }
        let insight = Insight(kind: .storage, relevance: 0.3,
                              figure: ByteCountFormatter.string(fromByteCount: total, countStyle: .file),
                              figureLabel: "in your folders",
                              line: (groups.first?.0 ?? .other).plural + " take the most: "
                                  + ByteCountFormatter.string(fromByteCount: groups.first?.1 ?? 0, countStyle: .file) + ".",
                              months: context.months(files, date: \.date, value: { Double($0.size) }),
                              monthUnit: .bytes, sections: sections,
                              files: files.map(\.url), minis: [])
        return with(insight, [("\(files.count)", "files"),
                              (ByteCountFormatter.string(fromByteCount: arrivedBytes, countStyle: .file), "arrived this month")])
    }
}
