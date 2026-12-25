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

/// A span of time a tax pack gathers papers for.
extension TaxPack {

    public enum Period: Equatable, Hashable, Sendable {

        /// A calendar year: everything dated 2024.
        case calendar(Int)

        /// A financial year: everything dated between its start and its end.
        case financial(Int)

        /// One month of one year: the month, then the year.
        case month(Int, Int)

        /// How a period is written on a menu: "2024", "2024/25", "March 2024".
        public var label: String {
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

        /// The period's menu title. Evidence: Period.title.getter : String
        /// (a separate member from label — the title carries the word "Tax Pack").
        public var title: String {
            "Tax Pack"
        }

        /// Whether this period is a single month. Evidence: Period.isMonth.getter : Bool.
        public var isMonth: Bool {
            if case .month = self { return true }
            return false
        }

        /// Whether a formatted date string ("Day (2026-10-14)" / "Month (2026-10)")
        /// falls inside this period. Evidence: Period.contains(String) -> Bool.
        public func contains(_ formatted: String) -> Bool {
            let digits = formatted.filter(\.isNumber)
            switch self {
            case .calendar(let year):
                return formatted.contains(String(year)) && !formatted.contains("Day")
            case .financial(let year):
                return digits.hasPrefix(String(year)) || digits.hasPrefix(String(year + 1))
            case .month(let month, let year):
                let mm = String(format: "%02d", month)
                return formatted.contains("\(year)-\(mm)")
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
