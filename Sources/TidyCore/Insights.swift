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
        func months(_ files: [InsightFile], date: (InsightFile) -> Date,
                    value: (InsightFile) -> Double) -> [Insight.Month] {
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

        /// A date said the short way: "12 Feb".
        /// Evidence: Context.when(Date) -> String
        func `when`(_ date: Date) -> String {
            date.formatted(.dateTime.day().month(.wide))
        }
    }

    /// A day said shortly, for rows and figures. Evidence: day(Date) -> String.
    static func day(_ date: Date) -> String {
        date.formatted(.dateTime.day().month())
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
    public static func found(in files: [InsightFile], mine: Set<String>,
                             now: Date, calendar: Calendar) -> [Insight] {
        let context = Context(files: files, now: now, calendar: calendar)
        let all: [Insight?] = [
            bills(context), expiring(context), spending(context), trips(context),
            tax(context), studies(context), memories(context), screenshots(context),
            videos(context), storage(context),
        ]
        return all.compactMap { $0 }.filter { insight in
            !mine.contains(insight.kind.rawValue)
        }.sorted { $0.relevance > $1.relevance }
    }

    /// Turn files into insights, best first.
    static func make(_ context: Context) -> [Insight] {
        found(in: context.files, mine: [], now: context.now, calendar: context.calendar)
    }

    /// Bills to pay and papers to renew, added to Reminders on the right day.
    /// Evidence: bills(Context) -> Insight? — closure #8 builds rows grouped by payee.
    static func bills(_ context: Context) -> Insight? {
        let due = context.of(.invoice, .receipt)
            .compactMap { file -> (InsightFile, Date)? in
                guard let date = file.details?.due else { return nil }
                return (file, date)
            }
            .filter { context.days(until: $0.1) >= -30 }
        guard !due.isEmpty else { return nil }
        let grouped = Dictionary(grouping: due, by: { payee($0.0.details?.vendor ?? $0.0.suggestedName) ?? "Unknown" })
        let rows = grouped.map { payeeName, files -> Insight.Row in
            let soonest = files.map(\.1).min() ?? context.now
            let days = context.days(until: soonest)
            return Insight.Row(title: payeeName, detail: "",
                               value: context.when(soonest),
                               fraction: nil, date: soonest,
                               urgent: days <= 7, files: files.map(\.0.url))
        }.sorted { ($0.date ?? .distantPast) < ($1.date ?? .distantPast) }
        return Insight(kind: .bills, relevance: 0.9,
                       figure: plural(rows.count, "bill", "bills"),
                       figureLabel: "Bills to pay and papers to renew, added to Reminders on the right day.",
                       line: rows.first.map { "Due \($0.value)" } ?? "",
                       months: [], monthUnit: .count,
                       sections: [Insight.Section(title: "Bills", note: nil, rows: rows)],
                       files: rows.flatMap(\.files), minis: [])
    }

    /// Papers that run out: visas, insurances, warranties.
    /// Evidence: expiring(Context) -> Insight?
    /// Papers that run out: contracts by their expiry, ID papers by where they sit.
    /// Evidence: expiring(Context) -> Insight? 0x10046fe88 (8732 bytes).
    /// context.of(.idDocument) (static array 0x100737380 = [11]) filtered at
    /// 0x100470224-0x100470798: a file needs details, an expiry taken as
    /// details.expires ?? details.due (the chain 0x100470320-0x10047040c; the
    /// brk-paths 0x100472064/0x100472068 are the re-derived unwraps of the taken
    /// side), expires must differ from due when both exist (Date == 0x100470664,
    /// equal answers the next file at 0x1004706dc), and the expiry must not be more
    /// than thirty days past (days(until:) <= -31 skipped at 0x1004705f4); the
    /// papers are sorted soonest first (closure #2, Date < at 0x10045fa50).
    /// context.of(.contract) (0x100737580 = [5]) with none answers nil
    /// (0x1004707f8-0x10047080c); every contract's expiry is details!.expires!
    /// (0x1004708b4/0x1004708e4 trap otherwise) kept while days(until:) <= 365
    /// (0x100470a34-0x100470a3c): the papers that run out this year, each a row
    /// titled by InsightFile.title, detailed "Runs out " + when(date) (0x100470f54-
    /// 0x100470fbc), valued day(date) (0x100470fd8), fraction nil, urgent when
    /// days < 61 (cset 0x100471020), files [url] -- Section("Runs out", "soonest
    /// first") (0x100471174-0x1004711a0). The ID papers become rows titled by
    /// title, detailed by the folder or, when that is empty, the parent folder's
    /// name (url.deletingLastPathComponent().lastPathComponent 0x100471284-
    /// 0x1004712b0), valued "", fraction nil, date nil, urgent false:
    /// Section("Your ID papers", "where each one is") (0x100471474-0x1004714c4).
    /// relevance 0.9 when a paper runs out within two months (days < 61 at
    /// 0x100470cf8), else 0.6 when any runs out this year, else 0.35 (0x100471bd4-
    /// 0x100471c64). The line is "Next to run out: " + title + ", " + when(date) +
    /// "." for the first of the year's papers (0x1004717dc-0x1004718cc), else
    /// plural(ids.count, "ID paper", "ID papers") + " in your folders, each a
    /// click away." (0x100471724-0x10047177c); figure and label are the year's
    /// count with "paper runs out within a year" / "papers run out within a year"
    /// (0x100471c50-0x100471ce0), or the ID count with "ID papers"
    /// (0x100471c70-0x100471cc0); months [], monthUnit .count, files the ID papers
    /// then the year's (append(contentsOf:) 0x100471cf8); the minis come through
    /// with(_:_:) as (the count within two months, "within two months") and
    /// (ids.count, "ID paper"/"ID papers") (0x100471e3c-0x100471f28).
    static func expiring(_ context: Context) -> Insight? {
        let ids = context.of(.idDocument).filter { file in
            guard let details = file.details, let date = details.expires ?? details.due,
                  details.expires != details.due else { return false }
            return context.days(until: date) > -31
        }.sorted {
            ($0.details?.expires ?? $0.details?.due ?? .distantFuture)
                < ($1.details?.expires ?? $1.details?.due ?? .distantFuture)
        }
        let contracts = context.of(.contract)
        guard !contracts.isEmpty || ids.count >= 2 else { return nil }
        let year = contracts.filter { file in
            context.days(until: file.details!.expires!) <= 365
        }
        let runsOut = year.map { file -> Insight.Row in
            let date = file.details!.expires!
            let days = context.days(until: date)
            return Insight.Row(title: file.title,
                               detail: "Runs out " + context.when(date),
                               value: day(date), fraction: nil, date: date,
                               urgent: days < 61, files: [file.url])
        }
        let soon = year.filter { context.days(until: $0.details!.expires!) < 61 }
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
        let relevance = soon.isEmpty ? (year.isEmpty ? 0.35 : 0.6) : 0.9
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
        return with(insight, [("\(soon.count)", "within two months"),
                              ("\(ids.count)", ids.count == 1 ? "ID paper" : "ID papers")])
    }

    /// Where the money went, by month and by who was paid.
    /// Evidence: spending(Context) -> Insight? — months charted in money.
    static func spending(_ context: Context) -> Insight? {
        let papers = context.of(.invoice, .receipt, .bankStatement)
        guard !papers.isEmpty else { return nil }
        let byMonth = Dictionary(grouping: papers) { file in
            context.calendar.dateComponents([.year, .month], from: file.date)
        }
        let months = byMonth.compactMap { parts, files -> Insight.Month? in
            guard let year = parts.year, let month = parts.month else { return nil }
            let comps = DateComponents(year: year, month: month, day: 1)
            guard let start = context.calendar.date(from: comps) else { return nil }
            let total = files.compactMap { $0.details?.value }.reduce(0, +)
            return Insight.Month(start: start, value: total)
        }.sorted { $0.start < $1.start }
        let total = months.map(\.value).reduce(0, +)
        // The currency most papers were in: Dictionary(grouping:by:) over the papers by
        // currency (closure propagated into 0x10044db74), the largest group taken with
        // max(by:) (closure #3: ((key: String, value: [InsightFile]), (key: String,
        // value: [InsightFile])) -> Bool); its key feeds money(total, code) four times.
        let byCurrency = Dictionary(grouping: papers) { $0.details?.currency ?? "" }
        let code = byCurrency.max { $0.value.count < $1.value.count }?.key ?? ""
        return Insight(kind: .spending, relevance: 0.7,
                       figure: money(total, code),
                       figureLabel: "Where the money went, by month and by who was paid.",
                       line: "",
                       months: months, monthUnit: .money(code),
                       sections: [], files: papers.map(\.url), minis: [])
    }

    /// Trips, from tickets and boarding passes.
    /// Evidence: trips(Context) -> Insight? — returns Optional of Optional
    /// (a found trip can itself be empty).
    static func trips(_ context: Context) -> Insight? {
        let tickets = context.of(.ticket)
        guard !tickets.isEmpty else { return nil }
        let rows = tickets.map { file in
            Insight.Row(title: [file.details?.vendor, file.details?.number]
                            .compactMap { $0 }.joined(separator: " "),
                        detail: file.folder, value: day(file.date),
                        fraction: nil, date: file.date, urgent: false,
                        files: [file.url])
        }
        return Insight(kind: .trips, relevance: 0.6,
                       figure: plural(rows.count, "trip", "trips"),
                       figureLabel: "",
                       line: "",
                       months: [], monthUnit: .count,
                       sections: [Insight.Section(title: "Trips", note: nil, rows: rows)],
                       files: tickets.map(\.url), minis: [])
    }

    /// Tax documents gathered for the year's pack.
    /// Evidence: tax(Context) -> Insight? — closure #3 tests a (String, String) pair.
    static func tax(_ context: Context) -> Insight? {
        let papers = context.of(.taxDocument, .receipt, .invoice)
            .filter { file in
                let year = context.calendar.component(.year, from: file.date)
                return year == context.calendar.component(.year, from: context.now)
            }
        guard !papers.isEmpty else { return nil }
        return Insight(kind: .tax, relevance: 0.5,
                       figure: plural(papers.count, "paper", "papers"),
                       figureLabel: "",
                       line: "",
                       months: [], monthUnit: .count,
                       sections: [Insight.Section(title: "Tax", note: nil, rows: papers.map { file in
                           Insight.Row(title: file.url.lastPathComponent, detail: file.folder,
                                        value: day(file.date), fraction: nil,
                                        date: file.date, urgent: false, files: [file.url])
                       })],
                       files: papers.map(\.url), minis: [])
    }

    /// The tax year a paper's name prints — "FY 2026-27" — or, for Indian papers
    /// with none, the April-to-March year its date falls in.
    /// Evidence: taxYear(of:calendar:indian:) 0x100476218 (3296 B): the name is
    /// url.lastPathComponent (InsightFile field 0, 0x1004762e8); the FY pattern
    /// 0x1006d28c0 `(?i)\bFY\s?(\d{4})\s?-\s?(\d{2,4})` and then the AY pattern
    /// 0x1006d28f0 are searched with .regularExpression (0x1004763cc/0x10047677c),
    /// the match's digit runs read with Character.isNumber and Int(_:radix: 10)
    /// (0x1004766fc, 0x100476b8c); the label is "FY " + year + "-" +
    /// String(format: "%02d", end % 100) (w8 = "FY " 0x5946/0x20 at
    /// 0x100476840, '-' 0x100476884, the /100 magic 0x70a3…a3d7 and msub at
    /// 0x1004768f4, "%02d" 0x100476df8); with no match and `indian` set, the
    /// calendar's month and year of file.date (InsightFile field 2, 0x100476bd4;
    /// component(_:from:) 0x100476be8/0x100476c2c) pick the start — month > 3
    /// keeps the year, else the year before (cmp x20,#3 at 0x100476c40).
    static func taxYear(of file: InsightFile, calendar: Calendar, indian: Bool) -> String? {
        let name = file.url.lastPathComponent
        let patterns = [
            #"(?i)\bFY\s?(\d{4})\s?-\s?(\d{2,4})"#,
            #"(?i)\bAY\s?(\d{4})\s?-\s?(\d{2,4})"#,
        ]
        for pattern in patterns {
            guard let printed = name.range(of: pattern, options: .regularExpression) else { continue }
            let numbers = name[printed].split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
            guard numbers.count >= 2 else { continue }
            return "FY \(numbers[0])-\(String(format: "%02d", numbers[1] % 100))"
        }
        guard indian else { return nil }
        let month = calendar.component(.month, from: file.date)
        let year = calendar.component(.year, from: file.date)
        let start = month > 3 ? year : year - 1
        return "FY \(start)-\(String(format: "%02d", (start + 1) % 100))"
    }

    /// Study material that piles up quietly.
    /// Evidence: studies(Context) -> Insight?
    static func studies(_ context: Context) -> Insight? {
        let study = context.of(.studyMaterial)
        guard !study.isEmpty else { return nil }
        return Insight(kind: .studies, relevance: 0.4,
                       figure: plural(study.count, "paper", "papers"),
                       figureLabel: "Study material",
                       line: "",
                       months: [], monthUnit: .count,
                       sections: [Insight.Section(title: "Studies", note: nil, rows: study.map { file in
                           Insight.Row(title: file.suggestedName ?? file.url.lastPathComponent,
                                        detail: file.folder, value: day(file.date),
                                        fraction: nil, date: file.date, urgent: false,
                                        files: [file.url])
                       })],
                       files: study.map(\.url), minis: [])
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

    /// Screenshots taken and never looked at again.
    /// Evidence: screenshots(Context) -> Insight? — closure #1 maps InsightFile -> String (folder).
    static func screenshots(_ context: Context) -> Insight? {
        let shots = context.of(.screenshot)
        guard !shots.isEmpty else { return nil }
        let byFolder = Dictionary(grouping: shots, by: \.folder)
        return Insight(kind: .screenshots, relevance: 0.4,
                       figure: plural(shots.count, "screenshot", "screenshots"),
                       figureLabel: "",
                       line: "",
                       months: [], monthUnit: .count,
                       sections: [Insight.Section(title: "Screenshots", note: nil,
                                                  rows: byFolder.map { folder, files in
                           Insight.Row(title: folder, detail: "",
                                        value: plural(files.count, "file", "files"),
                                        fraction: nil, date: nil, urgent: false,
                                        files: files.map(\.url))
                       })],
                       files: shots.map(\.url), minis: [])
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

    /// Big files you may have forgotten, biggest first.
    /// Evidence: storage(Context) -> Insight? — closure #2 maps
    /// (FileCategory, [InsightFile]) -> (FileCategory, Int64, [InsightFile]).
    static func storage(_ context: Context) -> Insight? {
        let big = context.files.sorted { $0.size > $1.size }.prefix(10)
        guard !big.isEmpty else { return nil }
        let grouped = Dictionary(grouping: big) { $0.category ?? .other }
        let rows = grouped.map { category, files -> Insight.Row in
            let bytes = files.map(\.size).reduce(0, +)
            return Insight.Row(title: "\(category)", detail: "",
                               value: ByteCountFormatter().string(fromByteCount: bytes),
                               fraction: Double(bytes) / Double(context.files.map(\.size).reduce(0, +)),
                               date: nil, urgent: false, files: files.map(\.url))
        }.sorted { $0.value > $1.value }
        return Insight(kind: .storage, relevance: 0.3,
                       figure: ByteCountFormatter().string(fromByteCount: context.files.map(\.size).reduce(0, +)),
                       figureLabel: "Big files you may have forgotten, biggest first.",
                       line: "",
                       months: [], monthUnit: .bytes,
                       sections: [Insight.Section(title: "Storage", note: nil, rows: rows)],
                       files: big.map(\.url), minis: [])
    }
}
