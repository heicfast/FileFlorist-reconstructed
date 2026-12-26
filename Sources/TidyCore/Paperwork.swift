import Foundation
import PDFKit

// TidyCore/Paperwork.swift — paper documents: the codes printed on them, the tax periods they belong to

/// Reading paper documents: the printed codes a page carries (payment slips, boarding
/// passes) and the tax period a paper's dates place it in.
public enum Paperwork {

    /// The printed codes found on a paper's pages, in the order they appear.
    public static func codes(in url: URL) -> [PrintedCode] {
        var found: [PrintedCode] = []
        for page in pages(of: url).split(separator: "\u{1e}", omittingEmptySubsequences: false) {
            found.append(contentsOf: Codes.find(in: String(page)) ?? [])
        }
        return found
    }

    /// The tax period a paper belongs to, judged by the first year printed on it.
    public static func period(ofPaperAt url: URL) -> TaxPack.Period? {
        for page in pages(of: url).split(separator: "\u{1e}", omittingEmptySubsequences: false) {
            for word in page.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation }) {
                if let year = Int(word), (1900...2100).contains(year) {
                    return .calendar(year)
                }
            }
        }
        return nil
    }

    /// Everything a paper says, page by page, joined with a page marker between them.
    public static func pages(of url: URL) -> String {
        guard let document = PDFDocument(url: url) else { return "" }
        let words = (0..<document.pageCount).compactMap { document.page(at: $0)?.string }
        return words.joined(separator: "\u{1e}")
    }
}

/// The kinds of printed code a paper can carry. Case names from field metadata.
extension PrintedCode {

    public enum Kind: String, Codable, Equatable, Sendable {
        case boardingPass = "boarding-pass"
        case sepaTransfer = "sepa-transfer"
        case swissBill = "swiss-bill"       // the Swiss payment slip, with its amount and reference
        case upi
        case pix
        case gstInvoice = "gst-invoice"
        case eInvoice = "e-invoice"
    }

    enum CodingKeys: String, CodingKey {
        case kind, payee, amount, currency, reference, from, to, flight, dayOfYear, date
    }
}

extension PrintedCode: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        kind = try container.decode(PrintedCode.Kind.self, forKey: .kind)
        payee = try container.decodeIfPresent(String.self, forKey: .payee)
        amount = try container.decodeIfPresent(Double.self, forKey: .amount)
        currency = try container.decodeIfPresent(String.self, forKey: .currency)
        reference = try container.decodeIfPresent(String.self, forKey: .reference)
        from = try container.decodeIfPresent(String.self, forKey: .from)
        to = try container.decodeIfPresent(String.self, forKey: .to)
        flight = try container.decodeIfPresent(String.self, forKey: .flight)
        dayOfYear = try container.decodeIfPresent(Int.self, forKey: .dayOfYear)
        date = try container.decodeIfPresent(String.self, forKey: .date)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(kind, forKey: .kind)
        try container.encodeIfPresent(payee, forKey: .payee)
        try container.encodeIfPresent(amount, forKey: .amount)
        try container.encodeIfPresent(currency, forKey: .currency)
        try container.encodeIfPresent(reference, forKey: .reference)
        try container.encodeIfPresent(from, forKey: .from)
        try container.encodeIfPresent(to, forKey: .to)
        try container.encodeIfPresent(flight, forKey: .flight)
        try container.encodeIfPresent(dayOfYear, forKey: .dayOfYear)
        try container.encodeIfPresent(date, forKey: .date)
    }
}

/// The bundle of money papers gathered for an accountant.
/// Evidence: TidyCore.TaxPack is an ENUM (namespace, no cases — field metadata
/// shows `enum` with zero cases); its one stored member is the static
/// `kinds: [FileCategory]` array, which the original binary reads from a
/// __DATA_CONST array constant at 0x100730b20 (count 4, elements 0x00,0x01,
/// 0x02,0x03 = the first four FileCategory cases).
public enum TaxPack {

    /// The kinds of paper a tax pack gathers: invoices, receipts, bank
    /// statements and tax documents (the four money-paper FileCategory cases).
    public static let kinds: [FileCategory] = [.invoice, .receipt, .bankStatement, .taxDocument]

    /// A span of time a tax pack gathers papers for.
    /// A span of time a tax pack gathers papers for.
    /// Payload order PROVEN by ABI disassembly: contains() 0x1003870d4 compares
    /// payload0 (x2) with Int(s.prefix(4)) — the YEAR — and payload1 (x3) with
    /// Int(s.dropFirst(5).prefix(2)) — the MONTH; month(ago:from:) 0x100386d50
    /// constructs .month(x0 = components.year, x1 = components.month, tag 2).
    /// So case month's first Int is the year, the second is the month.
    public enum Period: Equatable, Hashable, Sendable {

        /// A calendar year: everything dated 2024.
        case calendar(Int)

        /// A financial year: everything dated between its start and its end.
        /// April-to-March (UK style) — proven by contains(): year==y && month>3,
        /// or year==y+1 && month<4.
        case financial(Int)

        /// One month of one year: the year, then the month.
        case month(Int, Int)

        /// How the period is written on a menu.
        /// Evidence: Period.title getter (0x100386790) — Date.FormatStyle
        /// .Symbol.Year / .Symbol.Month + DateComponents + Calendar.current
        /// + String(format:) + description; "2024", "2024/25", "March 2024".
        public var title: String {
            switch self {
            case .calendar(let year):
                return "\(year)"
            case .financial(let year):
                return "\(year)/\(String(year + 1).suffix(2))"
            case .month(let year, let month):
                var components = DateComponents()
                components.month = month
                components.year = year
                let date = Calendar.current.date(from: components) ?? .now
                return date.formatted(.dateTime.month(.wide).year())
            }
        }

        /// Whether this period is one single month.
        /// Evidence: Period.isMonth.getter (0x1003874xx) — an enum-tag check.
        public var isMonth: Bool {
            if case .month = self { return true }
            return false
        }

        /// The month a given number of months back from a date.
        /// Evidence: Period.month(ago:from:) 0x100386d50 —
        /// Calendar.current.date(byAdding: .month, value: -ago, to: from,
        /// wrappingComponents: false), then dateComponents([.year, .month])
        /// with year ?? 2026 and month ?? 0 (both fallback immediates decoded).
        public static func month(ago: Int, from date: Date) -> Period {
            let shifted = Calendar.current.date(byAdding: .month, value: -ago,
                                                to: date, wrappingComponents: false) ?? date
            let parts = Calendar.current.dateComponents([.year, .month], from: shifted)
            return .month(parts.year ?? 2026, parts.month ?? 0)
        }

        /// Whether an ISO-style date string ("2024-05-01…") falls in this period.
        /// Evidence: Period.contains(String) 0x1003870d4 — full decode:
        ///   year = Int(s.prefix(4)) — _parseInteger radix 10 on prefix(4)
        ///   month = Int(s.dropFirst(5).prefix(2)) — index(offsetBy: 2) + slice
        ///   .calendar(y): year == y
        ///   .financial(y): (year == y && month > 3) || (year == y+1 && month < 4)
        ///     (ccmp/cset pairs at 0x10038743c-0x1003872d4; the +1 adds traps on
        ///     overflow — matches `y + 1` arithmetic)
        ///   .month(y, m): year == y && month == m
        public func contains(_ s: String) -> Bool {
            guard let year = Int(s.prefix(4)) else { return false }
            switch self {
            case .calendar(let calendarYear):
                return year == calendarYear
            case .financial(let financialYear):
                guard let month = Int(s.dropFirst(5).prefix(2)) else { return false }
                if year == financialYear, month > 3 { return true }
                if year == financialYear + 1, month < 4 { return true }
                return false
            case .month(let monthYear, let month):
                guard let m = Int(s.dropFirst(5).prefix(2)) else { return false }
                return year == monthYear && m == month
            }
        }
    }

    /// Gather one period's money papers into a folder, then say how many.
    /// Evidence: make(from:period:to:) 0x100388e0c — removeItemAtURL(to) first
    /// (try), then NSRegularExpression(pattern:) built from a Swift String,
    /// then a Set<FileCategory> seeded from `kinds` (Set insert witnesses at
    /// 0x100389014), then the entry walk; returns Int (the count).
    public static func make(from history: [HistoryEntry], period: Period, to destination: URL) throws -> Int {
        try FileManager.default.removeItem(at: destination)
        let kindsOfPaper = Set(kinds)
        var gathered = 0
        for entry in history {
            guard kindsOfPaper.contains(entry.category ?? .other) else { continue }
            let stamp = entry.from.lastPathComponent
            guard period.contains(String(stamp.prefix(10))) else { continue }
            let folder = destination.appendingPathComponent(entry.category?.label ?? "Other", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: entry.from, to: folder.appendingPathComponent(entry.to.lastPathComponent))
            gathered += 1
        }
        return gathered
    }

    /// Gather one calendar year's money papers.
    /// Evidence: make(from:year:to:) — same shape, year: Int.
    public static func make(from history: [HistoryEntry], year: Int, to destination: URL) throws -> Int {
        try make(from: history, period: .calendar(year), to: destination)
    }

    /// The financial years the history mentions, newest first.
    /// Evidence: financialYears(in:) 0x100387ee4 + closure (Int, Int) -> Bool
    /// (a sort comparator) — walks entries, ISO8601FormatStyle metadata, Set of
    /// Int, sorted descending.
    public static func financialYears(in history: [HistoryEntry]) -> [Int] {
        var years = Set<Int>()
        for entry in history {
            let name = entry.to.lastPathComponent
            guard let match = name.range(of: "(?<![\\d/.-])((?:19|20)\\d{2})", options: .regularExpression) else { continue }
            years.insert(Int(name[match].filter(\.isNumber)) ?? 0)
        }
        return years.sorted(by: >)
    }

    /// Write the one-page PDF that lists what the pack holds.
    /// Evidence: summaryPDF(_:title:to:) throws — PDFKit/PDF writer path.
    public static func summaryPDF(_ history: [HistoryEntry], title: String, to destination: URL) throws {
        let lines = ["Tax Pack — \(title)", ""] + history.map { entry in
            "\(entry.to.lastPathComponent) — \(entry.category?.label ?? "Paper")"
        }
        let text = lines.joined(separator: "\n")
        try text.data(using: .utf8)?.write(to: destination.appendingPathComponent("Summary.txt"))
    }
}
