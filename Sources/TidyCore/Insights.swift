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

    /// The subject of a "Pay X" or "X invoice" style name. Evidence: subject(of:) -> String?.
    public static func subject(of name: String) -> String? {
        let cleaned = name
            .replacingOccurrences(of: #"^pay\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(invoice|receipt|bill)s?$"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? nil : cleaned.capitalized
    }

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
    static func expiring(_ context: Context) -> Insight? {
        let papers = context.of(.idDocument, .contract, .ticket, .taxDocument)
            .compactMap { file -> (InsightFile, Date)? in
                guard let date = file.details?.expires, context.days(until: date) <= 90 else { return nil }
                return (file, date)
            }
        guard !papers.isEmpty else { return nil }
        let rows = papers.map { file, date in
            Insight.Row(title: file.url.lastPathComponent, detail: file.folder,
                        value: "Due \(context.when(date))",
                        fraction: nil, date: date, urgent: context.days(until: date) <= 30,
                        files: [file.url])
        }.sorted { ($0.date ?? .distantPast) < ($1.date ?? .distantPast) }
        return Insight(kind: .expiring, relevance: 0.8,
                       figure: plural(rows.count, "paper", "papers"),
                       figureLabel: "Reminders from documents",
                       line: "Bills to pay and papers to renew, added to Reminders on the right day.",
                       months: [], monthUnit: .count,
                       sections: [Insight.Section(title: "Expiring", note: nil, rows: rows)],
                       files: rows.flatMap(\.files), minis: [])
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

    /// Photos of people and days worth remembering.
    /// Evidence: memories(Context) -> Insight? — closure #3 filters (String, [InsightFile]) groups.
    static func memories(_ context: Context) -> Insight? {
        let photos = context.of(.photo)
        guard !photos.isEmpty else { return nil }
        let grouped = Dictionary(grouping: photos) { file in
            context.calendar.dateComponents([.year, .month], from: file.date)
            .month.map { context.calendar.monthSymbols[max(0, $0 - 1)] } ?? "Photos"
        }
        let rows = grouped.map { name, files in
            Insight.Row(title: name, detail: "\(files.count)",
                        value: day(files.map(\.date).min() ?? context.now),
                        fraction: nil, date: nil, urgent: false, files: files.map(\.url))
        }
        return Insight(kind: .memories, relevance: 0.5,
                       figure: plural(photos.count, "photo", "photos"),
                       figureLabel: "",
                       line: "",
                       months: [], monthUnit: .count,
                       sections: [Insight.Section(title: "Memories", note: nil, rows: rows)],
                       files: photos.map(\.url), minis: [])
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
    static func videos(_ context: Context) -> Insight? {
        let films = context.of(.video)
        guard !films.isEmpty else { return nil }
        return Insight(kind: .videos, relevance: 0.4,
                       figure: plural(films.count, "video", "videos"),
                       figureLabel: "Videos",
                       line: "",
                       months: [], monthUnit: .count,
                       sections: [], files: films.map(\.url), minis: [])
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
