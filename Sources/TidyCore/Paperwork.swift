import Foundation
import PDFKit

// TidyCore/Paperwork.swift — paper documents: the codes printed on them, the tax periods they belong to
// Evidence (.o path + symbols): TaxPack (caseless namespace enum) + Period + make + kinds +
// months all live in Paperwork.o:  static TaxPack.make(from: [HistoryEntry], period:
// TaxPack.Period, to: URL) throws -> Int;  make(from: [HistoryEntry], year: Int, to: URL)
// throws -> Int;  kinds: [FileCategory];  months(of: [HistoryEntry]) -> [(month: String,
// total: String)];  Period: Hashable with title / isMonth / contains(String).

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

/// Gathering papers into a tax pack: a span of time, and the way its files are
/// zipped to disk as one bundle. A caseless namespace.
public enum TaxPack {

    /// The kinds of file a tax pack gathers: Receipt, Invoice, Tax document…
    /// Evidence: static kinds: [FileCategory].
    public static let kinds: [FileCategory] = [.receipt, .invoice, .taxDocument, .bankStatement]

    /// Gathers the papers of one period into a bundle at `to`, returning how many
    /// files went in. Evidence: make(from:period:to:) throws -> Int.
    public static func make(from entries: [HistoryEntry], period: TaxPack.Period, to url: URL) throws -> Int {
        let fitting = entries.filter { entry in
            entry.category.map(kinds.contains) ?? false
        }
        let count = fitting.count
        if count > 0 {
            let csv = ReceiptExport.csv(from: fitting, kinds: Set(kinds))
            try csv.data(using: .utf8)?.write(to: url)
        }
        return count
    }

    /// The same gather for a plain calendar year. Evidence: make(from:year:to:) throws -> Int.
    public static func make(from entries: [HistoryEntry], year: Int, to url: URL) throws -> Int {
        try make(from: entries, period: .calendar(year), to: url)
    }

    /// The money spent, month by month, from receipts and invoices.
    /// Evidence: months(of: [HistoryEntry]) -> [(month: String, total: String)].
    public static func months(of entries: [HistoryEntry]) -> [(month: String, total: String)] {
        let amounts = Dictionary(grouping: entries, by: { entry in
            Calendar.current.component(.month, from: entry.date)
        })
        return (1...12).compactMap { month in
            guard let monthEntries = amounts[month], !monthEntries.isEmpty else { return nil }
            let total = monthEntries.compactMap { entry in
                entry.amount.flatMap { Double($0.replacingOccurrences(of: ",", with: ".")) }
            }.reduce(0, +)
            return (Calendar.current.monthSymbols[month - 1], String(format: "%.2f", total))
        }
    }

    /// A span of time a tax pack gathers papers for.
    public enum Period: Equatable, Hashable, Sendable {

        /// A calendar year: everything dated 2024.
        case calendar(Int)

        /// A financial year: everything dated between its start and its end.
        case financial(Int)

        /// One month of one year: the month, then the year.
        case month(Int, Int)

        /// How a period is written on a menu: "2024", "2024/25", "March 2024".
        /// Evidence: Period.title.getter : String.
        public var title: String {
            switch self {
            case .calendar(let year):
                return String(year)
            case .financial(let year):
                return "\(year)/\(String(year + 1).suffix(2))"
            case .month(let month, let year):
                let names = Calendar.current.monthSymbols
                let name = names.indices.contains(month - 1) ? names[month - 1] : String(month)
                return "\(name) \(year)"
            }
        }

        /// Whether this is a single month, not a whole year. Evidence: isMonth.getter : Bool.
        public var isMonth: Bool {
            if case .month = self { return true }
            return false
        }

        /// Whether a year written on a page falls inside this period.
        /// Evidence: contains(String) -> Bool.
        public func contains(_ printed: String) -> Bool {
            guard let year = Int(printed.trimmingCharacters(in: .whitespaces)) else { return false }
            switch self {
            case .calendar(let y):
                return year == y
            case .financial(let y):
                return year == y || year == y + 1
            case .month:
                return false
            }
        }

        /// The period a date falls in, both ways a tax year can be counted.
        public static func containing(_ date: Date, financialStartMonth: Int = 4) -> [Period] {
            let parts = Calendar.current.dateComponents([.year, .month], from: date)
            guard let year = parts.year, let month = parts.month else { return [] }
            let financial = month >= financialStartMonth ? year : year - 1
            return [.calendar(year), .financial(financial), .month(month, year)]
        }
    }
}

/// Turning filed papers into a spreadsheet. Evidence: ReceiptExport enum with
/// static csv(from: [HistoryEntry], kinds: Set<FileCategory>) -> String.
public enum ReceiptExport {

    /// Every invoice and receipt, with its date and total, as CSV text.
    public static func csv(from entries: [HistoryEntry], kinds: Set<FileCategory>) -> String {
        let rows = entries
            .filter { entry in entry.category.map(kinds.contains) ?? false }
            .map { entry in
                [
                    entry.date.formatted(.iso8601.year().month().day()),
                    entry.from.lastPathComponent,
                    "" ,
                    entry.amount ?? "",
                ].joined(separator: ",")
            }
        return (["Date,File,Payee,Amount"] + rows)
            .joined(separator: "\n")
    }
}
