import Foundation
import CoreGraphics

// TidyCore/Codes.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd descriptors + demangled symbols
// TidyCore/KeyDetails.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata

/// PrintedCode: reconstructed from field metadata.
public struct PrintedCode: Equatable, Sendable {
    public var kind: Kind = .boardingPass
    /// The amount as printed, when the code states one: the currency sign (or its code and a
    /// space) before two decimal places, grouped the Indian way only for INR.
    /// Evidence (session 42): getter 0x1003a6fe8 (848 B) — nil tag / `<= 0` on `amount`, the
    /// static dictionary at 0x100730fa8 (EUR→€, INR→₹, USD→$), the key `currency ?? ""`, the
    /// `+ " "` only when `currency` is non-nil, NSNumberFormatter (.decimal, 2…2) with locale
    /// "en_IN" / "en_US", the `String(format: "%.2f")` fallback.
    public var writtenAmount: String? {
        guard let amount, amount > 0 else { return nil }
        let signs = ["EUR": "€", "INR": "₹", "USD": "$"]
        let sign = signs[currency ?? ""] ?? (currency.map { $0 + " " } ?? "")
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.locale = Locale(identifier: currency == "INR" ? "en_IN" : "en_US")
        let printed = formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.2f", amount)
        return sign + printed
    }
    public var payee: String? = nil
    public var amount: Double? = nil
    public var currency: String? = nil
    public var reference: String? = nil
    public var from: String? = nil
    public var to: String? = nil
    public var flight: String? = nil
    public var dayOfYear: Int? = nil
    public var date: String? = nil
    public init() { }

    /// What kind of file a printed code of this sort settles into.
    /// Evidence: TidyCore.PrintedCode.settles.getter 0x1003a6868 — the byte
    /// table 0x00160016000006 indexed by Kind: only Kind 0 (boardingPass)
    /// yields a tag, 6 (.ticket); every other kind is nil.
    public var settles: FileCategory? {
        switch kind {
        case .boardingPass: .ticket
        default: nil
        }
    }

    /// The amount as it would be printed: two decimals with thousands separated, the sign in front.
    /// Evidence: TidyCore.PrintedCode.writtenAmount.getter 0x1003a6fe8 — nil unless amount is
    /// positive (tag at +0x20, value +0x18, fcmp/b.le); the key is currency ?? "" and the
    /// six-sign literal at 0x100730fa8 (EUR €, INR ₹, USD $, GBP £, BRL R$, CHF "CHF "), a
    /// miss leaving "" for no currency or "<code> " otherwise (append " " 0x1003a713c);
    /// NumberFormatter with numberStyle 1 (.decimal), min/max fraction digits 2, locale
    /// en_IN for INR and en_US for every other currency, set only when a currency exists
    /// (0x1003a7184-0x1003a7218); string(from: NSNumber(double)) falling back to
    /// String(format: "%.2f") (0x1003a727c-0x1003a72d0); sign + number.
    public var writtenAmount: String? {
        guard let amount = amount, amount > 0 else { return nil }
        let signs = ["EUR": "€", "INR": "₹", "USD": "$", "GBP": "£", "BRL": "R$", "CHF": "CHF "]
        let code = currency ?? ""
        let sign = signs[code] ?? (currency == nil ? "" : code + " ")
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        if currency != nil {
            formatter.locale = Locale(identifier: code == "INR" ? "en_IN" : "en_US")
        }
        let number = formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.2f", amount)
        return sign + number
    }
}

/// Codes found in text (barcodes, product codes) — reconstructed.
enum Codes {
    static func find(in text: String) -> [PrintedCode]? { nil }

    /// Barcodes on a page's image, each turned into the printed code it carries.
    /// Evidence (session 39): `Codes.read(in:)` 0x1003aec5c + resume 0x1003aee58 (2,784 B) runs a barcode
    /// request through `Eyes.pictures` with an 8-second budget and routes every payload to
    /// gstInvoice / boardingPass / sepa ("BC" prefix) / swiss ("SP") / pix / upi; the readers themselves
    /// are not decoded yet, so no code is reported.
    static func read(in image: CGImage) async -> [PrintedCode] { [] }

    /// The e-invoice embedded in a PDF (Factur-X / ZUGFeRD / XRechnung): the XML attachment's
    /// seller, total, currency, number and date.
    static func eInvoice(in url: URL) -> PrintedCode? {
        guard let document = CGPDFDocument(url as CFURL) else { return nil }
        // the Swift overlay property: its getter is emitted into the client, which
        // is why the binary binds CGPDFDocumentGetCatalog (0x1003a8784, the
        // nil check at 0x1003a8788); the C name itself is uncallable in Swift 6
        // (macOS run 52723595404: "replaced by property 'CGPDFDocument.catalog'").
        guard let catalog = document.catalog else { return nil }
        var names: CGPDFDictionaryRef?
        guard CGPDFDictionaryGetDictionary(catalog, "Names", &names), let names else { return nil }
        var files: CGPDFDictionaryRef?
        guard CGPDFDictionaryGetDictionary(names, "EmbeddedFiles", &files), let files else { return nil }
        for xml in embeddedXML(in: files, depth: 0) {
            if let code = eInvoice(xml: xml) { return code }
        }
        return nil
    }

    /// Every `.xml` file attached under a PDF name tree, walking its Kids to five levels.
    private static func embeddedXML(in dictionary: CGPDFDictionaryRef, depth: Int) -> [String] {
        guard depth <= 5 else { return [] }
        var found: [String] = []
        var names: CGPDFArrayRef?
        if CGPDFDictionaryGetArray(dictionary, "Names", &names), let names, CGPDFArrayGetCount(names) >= 2 {
            var index = 1
            while index < CGPDFArrayGetCount(names) {
                var entry: CGPDFDictionaryRef?
                if CGPDFArrayGetDictionary(names, index, &entry), let entry, let text = embeddedText(entry) {
                    found.append(text)
                }
                index += 2
            }
        }
        var kids: CGPDFArrayRef?
        if CGPDFDictionaryGetArray(dictionary, "Kids", &kids), let kids {
            for position in 0..<CGPDFArrayGetCount(kids) {
                var kid: CGPDFDictionaryRef?
                if CGPDFArrayGetDictionary(kids, position, &kid), let kid {
                    found.append(contentsOf: embeddedXML(in: kid, depth: depth + 1))
                }
            }
        }
        return found
    }

    /// The text of one attached file, when it is an XML under five megabytes.
    private static func embeddedText(_ spec: CGPDFDictionaryRef) -> String? {
        var name: CGPDFStringRef?
        guard CGPDFDictionaryGetString(spec, "UF", &name) || CGPDFDictionaryGetString(spec, "F", &name),
              let name, let filename = CGPDFStringCopyTextString(name) as String? else { return nil }
        guard filename.lowercased().hasSuffix(".xml") else { return nil }
        var ef: CGPDFDictionaryRef?
        guard CGPDFDictionaryGetDictionary(spec, "EF", &ef), let ef else { return nil }
        var stream: CGPDFStreamRef?
        guard CGPDFDictionaryGetStream(ef, "F", &stream) || CGPDFDictionaryGetStream(ef, "UF", &stream),
              let stream else { return nil }
        var format = CGPDFDataFormat.raw
        guard let data = CGPDFStreamCopyData(stream, &format) as Data?, data.count < 5_000_000 else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// The fields of an e-invoice XML: UN/CEFACT (CrossIndustryInvoice) or UBL syntax.
    static func eInvoice(xml: String) -> PrintedCode? {
        guard xml.contains("CrossIndustryInvoice") || xml.contains("urn:oasis:names:specification:ubl") else { return nil }
        let first = { (pattern: String) -> String? in
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .dotMatchesLineSeparators) else { return nil }
            guard let match = regex.firstMatch(in: xml, options: [], range: NSRange(xml.startIndex..., in: xml)),
                  match.numberOfRanges > 1, let range = Range(match.range(at: 1), in: xml) else { return nil }
            var text = String(xml[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            text = text.replacingOccurrences(of: "&lt;", with: "<")
            text = text.replacingOccurrences(of: "&gt;", with: ">")
            text = text.replacingOccurrences(of: "&quot;", with: "\"")
            text = text.replacingOccurrences(of: "&apos;", with: "'")
            text = text.replacingOccurrences(of: "&amp;", with: "&")
            return text
        }
        let seller: String?
        let amount: Double?
        let currency: String?
        let number: String?
        let date: String?
        if xml.contains("CrossIndustryInvoice") {
            seller = first("<(?:\\w+:)?SellerTradeParty>.*?<(?:\\w+:)?Name>([^<]+)</")
            amount = first("<(?:\\w+:)?GrandTotalAmount[^>]*>([^<]+)</").flatMap { Double($0) }
            currency = first("<(?:\\w+:)?InvoiceCurrencyCode>([^<]+)</")
                ?? first("GrandTotalAmount[^>]*currencyID=\"([A-Z]{3})\"")
            number = first("<(?:\\w+:)?ExchangedDocument>.*?<(?:\\w+:)?ID>([^<]+)</")
            if let stamp = first("<(?:\\w+:)?IssueDateTime>.*?<(?:\\w+:)?DateTimeString[^>]*>(\\d{8})</") {
                date = String(stamp.prefix(4)) + "-" + String(stamp.dropFirst(4).prefix(2)) + "-" + String(stamp.suffix(2))
            } else {
                date = nil
            }
        } else {
            seller = first("<cac:AccountingSupplierParty>.*?<cbc:(?:RegistrationName|Name)>([^<]+)</")
            amount = first("<cbc:PayableAmount[^>]*>([^<]+)</").flatMap { Double($0) }
            currency = first("<cbc:DocumentCurrencyCode[^>]*>([^<]+)</")
                ?? first("PayableAmount[^>]*currencyID=\"([A-Z]{3})\"")
            number = first("<cbc:ID>([^<]+)</cbc:ID>")
            date = first("<cbc:IssueDate>(\\d{4}-\\d{2}-\\d{2})</")
        }
        var code = PrintedCode()
        code.kind = .eInvoice
        code.payee = seller
        code.amount = amount
        code.currency = currency
        code.reference = number
        code.date = date
        return code
    }
}

// TidyCore/Paperwork.swift — paper documents: the codes printed on them, the tax periods they belong to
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

    private enum CodingKeys: String, CodingKey {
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
