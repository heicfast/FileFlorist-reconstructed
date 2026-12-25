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
    public enum Period: Equatable, Hashable, Sendable {

        /// A calendar year: everything dated 2024.
        case calendar(Int)

        /// A financial year: everything dated between its start and its end.
        case financial(Int)

        /// One month of one year: the month, then the year.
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
            case .month(let month, let year):
                var components = DateComponents()
                components.month = month
                components.year = year
                let date = Calendar.current.date(from: components) ?? .now
                return date.formatted(.dateTime.month(.wide).year())
            }
        }
    }
}
