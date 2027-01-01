import Foundation

// TidyCore/KeyDetails.swift — reconstructed from the binary's reflection
// metadata and disassembly. DetailReader lives here too: both `try!`
// failure paths in its pattern initialisers name this file
// (_swift_unexpectedError "TidyCore/KeyDetails.swift" — amountPattern on
// line 62, numberPattern on line 136).

// Evidence: the FieldRecords in __swift5_fieldmd carry flags 0x2 (isVar) on
// all eight stored properties, the conformance descriptors in __swift5_proto
// name Codable (Decodable + Encodable with synthesized CodingKeys) and
// Equatable, and read(_:name:) builds the value then assigns into it.
public struct KeyDetails: Codable, Equatable, Sendable {
    public var vendor: String?
    public var number: String?
    public var amount: String?
    public var value: Double?
    public var currency: String?
    public var date: Foundation.Date?
    public var due: Foundation.Date?
    public var expires: Foundation.Date?

    /// Nothing was read: no vendor, number, amount, due or expiry (the value,
    /// currency and date that go with them don't count).
    /// Evidence: TidyCore.KeyDetails.isEmpty.getter 0x100491f7c — the three
    /// String? nil words (+8, +0x18, +0x28) each branch to false, then fields 6
    /// and 7 (due, expires; field offset vector +0x28/+0x2c) are compared with
    /// a `Date?.none` built by storeEnumTagSinglePayload(…, 1, …) through
    /// Equatable.== with the Date witness (0x100492228/0x1004923ec) — the
    /// template's value, currency and date are self's own, so their comparisons
    /// folded away; `vendor == nil && … && due == nil` compiles to bare tag
    /// checks instead (probe).
    public var isEmpty: Bool {
        self == KeyDetails(vendor: nil, number: nil, amount: nil, value: value, currency: currency, date: date, due: nil, expires: nil)
    }

    public init(vendor: String?, number: String?, amount: String?, value: Double?, currency: String?, date: Foundation.Date?, due: Foundation.Date?, expires: Foundation.Date?) {
        self.vendor = vendor
        self.number = number
        self.amount = amount
        self.value = value
        self.currency = currency
        self.date = date
        self.due = due
        self.expires = expires
    }
}

/// Reads the vendor, number, amount and dates a bill, receipt or ticket
/// prints about itself.
public enum DetailReader {
    /// Every currency the amount reader knows, as (symbol, code).
    static let currencies: [(String, String)] = [
        ("₹", "INR"), ("Rs.", "INR"), ("Rs", "INR"), ("INR", "INR"),
        ("US$", "USD"), ("$", "USD"), ("USD", "USD"),
        ("€", "EUR"), ("EUR", "EUR"), ("Euro", "EUR"),
        ("£", "GBP"), ("GBP", "GBP"), ("¥", "JPY"), ("JPY", "JPY"),
    ]

    /// A sum written either way round: `₹1,234.50` or `1,234.50 USD`.
    /// Evidence: closure #1 at 0x100493d1c (the initializer is an
    /// immediately-invoked closure) — the 14 currency symbols escaped with
    /// NSRegularExpression.escapedPattern(for:) and joined by "|"; the 68-byte
    /// number literal at 0x1006d2d80; the pattern is built by appending
    /// "(?:(\(", symbols, ")\s?(", number, "))|(?:(\(", number, ")\s?(", symbols, ")\b)".
    static let amountPattern: NSRegularExpression = try! {
        let symbols = currencies.map { NSRegularExpression.escapedPattern(for: $0.0) }.joined(separator: "|")
        let number = "\\d{1,3}(?:[,.\\x{00A0} ]\\d{2,3})+(?:[.,]\\d{1,2})?|\\d+(?:[.,]\\d{1,2})?"
        // Run 53055993184 (CI 409): the rebuilt trapped here (EXC_BREAKPOINT
        // through swift_unexpectedError, AppModel.details(for:) → amount(in:)).
        // The cause was the literal, not the runner: it read
        // "(?:(\(symbols))\\s?(\(number))|(?:(\(number))…" — the interpolation's own
        // bracket is not a pattern bracket, so the first alternative closed
        // only the number's group and left its (?: open (6 opens, 5 closes;
        // the rebuilt binary's piece after the number was ")|(?:(", six
        // characters, where the original's is "))|(?:(\(", seven). The binary's
        // pieces are kept verbatim below; a rejection is still logged before
        // the binary's trap (try!) so a future runner difference shows.
        let pattern = "(?:(\(symbols))\\s?(\(number)))|(?:(\(number))\\s?(\(symbols))\\b)"
        do {
            return try NSRegularExpression(pattern: pattern)
        } catch {
            SortLog.note("amountPattern rejected: \(error.localizedDescription) | symbols=\(symbols) | \(pattern)")
            throw error
        }
    }()

    /// A bill number after a keyword. Evidence: one-time initialisation
    /// 0x100493fc8 — a 158-byte literal at 0x1006d2cc0.
    static let numberPattern = try! NSRegularExpression(
        pattern: "(?i)\\b(?:invoice|order|booking|reservation|receipt|bill|consumer|policy|account|ticket|pnr)\\b\\s*(?:no\\.?|number|num|#|id)?\\s*[:#]?\\s*([A-Z0-9][A-Z0-9\\-/]{3,})"
    )

    private static let symbols = currencies.map { NSRegularExpression.escapedPattern(for: $0.0) }.joined(separator: "|")

    /// Words that name a kind of paper rather than who sent it. Evidence:
    /// the static array at 0x100737a28 (15 strings) folded into the Set by
    /// the one-time initialisation at 0x100494050.
    static let generic: Set<String> = [
        "invoice", "tax invoice", "receipt", "rent receipt", "bill", "electricity bill",
        "statement", "account statement", "booking confirmation", "e-ticket", "boarding pass",
        "order confirmation", "payment receipt", "quotation", "estimate"
    ]

    /// What each date before a label means: 0 a due date, 1 an expiry, 2 the paper's own date.
    /// Evidence: the 18-entry read-only object at 0x100737b38 (stride 24: String + Int).
    static let labels: [(String, Int)] = [
        ("due", 0), ("pay by", 0), ("payable by", 0), ("return by", 0), ("submit by", 0), ("before", 0),
        ("expir", 1), ("valid until", 1), ("valid till", 1), ("valid thru", 1), ("valid through", 1), ("renew", 1),
        ("invoice date", 2), ("order date", 2), ("bill date", 2), ("date of issue", 2), ("issued", 2), ("dated", 2),
    ]

    /// Everything one paper says about itself. Evidence: read(_:name:) 0x100492d08 —
    /// the KeyDetails temp (x26) has amount/value/currency zeroed (nil String?,
    /// Double? tag 1) at 0x100492ec0-0x100492ed0 and the three Date? fields
    /// assigned first from nil temps, then amount(in:) (0x100492f08) is taken
    /// apart and stored straight into the temp when non-nil (0x100492f20),
    /// dates(in:) (0x100492f50) copies its three Dates in, number(in:)
    /// (0x100492f80) and vendor(in:name:) (0x100492f94) are stored last;
    /// the temp is copied to the caller and destroyed. The evaluation order
    /// amount, dates, number, vendor rules out a single trailing init call.
public     static func read(_ text: String, name: String) -> KeyDetails {
        var details = KeyDetails(vendor: nil, number: nil, amount: nil, value: nil,
                                currency: nil, date: nil, due: nil, expires: nil)
        if let (printed, value, currency) = amount(in: text) {
            details.amount = printed
            details.value = value
            details.currency = currency
        }
        let (document, due, expires) = dates(in: text)
        details.date = document
        details.due = due
        details.expires = expires
        details.number = number(in: text)
        details.vendor = vendor(in: text, name: name)
        return details
    }

    /// The printed sum, its value and its currency, best candidate wins.
    /// Evidence: amount(in:) 0x100495680 — amountPattern over the whole string; the
    /// symbol is group 1 or else group 4 and the number group 2 or else group 3
    /// (rangeAtIndex 1/4 and 2/3 around NSNotFound, 0x100495814-0x10049588c);
    /// value(of:) must be positive; the symbol is looked up in currencies
    /// (0x1004958fc-0x100495928); the 28 characters before the match, lowercased,
    /// go to rank(_:); the trimmed match, value, code and rank are collected and
    /// the one with the highest rank (ties: the highest value) is returned
    /// (0x100495c44-0x100495c58).
    static func amount(in text: String) -> (String, Double, String)? {
        let whole = text as NSString
        var found: [(printed: String, value: Double, currency: String, rank: Int)] = []
        for match in amountPattern.matches(in: text, range: NSRange(location: 0, length: whole.length)) {
            let symbol = whole.substring(with: match.range(at: match.range(at: 1).location == NSNotFound ? 4 : 1))
            let printed = whole.substring(with: match.range(at: match.range(at: 2).location == NSNotFound ? 3 : 2))
            guard let value = value(of: printed), value > 0,
                  let currency = currencies.first(where: { $0.0 == symbol })?.1 else { continue }
            let before = whole.substring(with: NSRange(location: max(match.range.location - 28, 0),
                                                       length: min(match.range.location, 28))).lowercased()
            found.append((whole.substring(with: match.range).trimmingCharacters(in: .whitespaces),
                          value, currency, rank(before)))
        }
        return found.max { $0.rank == $1.rank ? $0.value < $1.value : $0.rank < $1.rank }
            .map { ($0.printed, $0.value, $0.currency) }
    }

    /// A printed sum as a number. Evidence: value(of:) 0x100494b80 — NBSP and
    /// space are replaced away, then the last "," or "." is found by the backward
    /// scan at 0x100494c80; none means Double(clean); three or more characters
    /// after it mean a thousands separator, so every digit; else the digits
    /// before it, a "." and the rest.
    static func value(of printed: String) -> Double? {
        let clean = printed.replacingOccurrences(of: "\u{00A0}", with: "").replacingOccurrences(of: " ", with: "")
        guard let spot = clean.lastIndex(where: { $0 == "," || $0 == "." }) else { return Double(clean) }
        let after = clean.index(after: spot)
        guard clean.distance(from: after, to: clean.endIndex) >= 3 else {
            return Double(clean[..<spot].filter(\.isNumber) + "." + clean[after...])
        }
        return Double(clean.filter(\.isNumber))
    }

    /// How much the words before a sum say it is THE sum. Evidence: rank(_:)
    /// 0x100495064 — String(context.prefix(22)); "subtotal", "sub-total" or
    /// "item total" rank 0; then the groups in order 5, 4, 3, 2 (the static
    /// word arrays at 0x100737ee8 / 0x100737f58 / 0x100737ff8 / 0x100738028
    /// and the (words, rank) table at 0x100738078); anything else ranks 1.
    static func rank(_ context: String) -> Int {
        let head = String(context.prefix(22))
        if head.contains("subtotal") || head.contains("sub-total") || head.contains("item total") { return 0 }
        let groups: [(Int, [String])] = [
            (5, ["amount due", "balance due", "total due", "amount payable", "net payable"]),
            (4, ["grand total", "order total", "total amount", "total paid", "amount paid", "paid via", "paid with", "paid using"]),
            (3, ["total"]),
            (2, ["sum of", "paid", "received"]),
        ]
        return groups.first { $0.1.contains { head.contains($0) } }?.0 ?? 1
    }

    /// The paper's own number, digits only. Evidence: number(in:) 0x100495d28 —
    /// numberPattern's first capture, its numeric characters (count > 2) or nil.
    static func number(in text: String) -> String? {
        let whole = text as NSString
        for match in numberPattern.matches(in: text, range: NSRange(location: 0, length: whole.length)) {
            let digits = whole.substring(with: match.range(at: 1)).filter(\.isNumber)
            guard digits.count > 2 else { continue }
            return digits
        }
        return nil
    }

    /// A line trimmed of punctuation (but "." and "&"), spaces and newlines; too short is nothing.
    /// Evidence: clean(_:) 0x100496034 — CharacterSet(charactersIn: ".&") taken out of
    /// punctuationCharacters, unioned with whitespacesAndNewlines, trimmed, count >= 2.
    static func clean(_ text: String) -> String? {
        let set = CharacterSet.punctuationCharacters.subtracting(CharacterSet(charactersIn: ".&")).union(.whitespacesAndNewlines)
        let trimmed = text.trimmingCharacters(in: set)
        return trimmed.count >= 2 ? trimmed : nil
    }

    /// Who sent the paper. Evidence: vendor(in:name:) 0x1004961f8 (specialized
    /// <Arg[2] = Dead> — the dead Arg[2] is the self slot, params are Arg[0..1]).
    /// Two Regex literals (102 bytes at 0x1006d2be0, 64 at 0x1006d2c50) go
    /// through Regex.init(_regexString:version: 1): the first scans text[...]
    /// and a hit returns clean(String(match.1)) outright (0x1004966e8 → 0x100496c94);
    /// the second scans name[...] (x2/x3 = name, 0x1004965bc) and its capture is
    /// only returned when text.localizedCaseInsensitiveContains(found) (0x10049682c).
    /// Then text.split(separator: "\n") (Character "\n", maxSplits Int.max,
    /// omitting 1 at 0x100496894) .prefix(5) (csel min(count, 5) at 0x1004968b0):
    /// each line's components(separatedBy: " · ")[0] (the 4-byte small string
    /// 0x20b7c220 at 0x100496920; a zero count traps, 0x100496cc0) is trimmed of
    /// whitespace and lowercased; it is skipped when generic contains it or
    /// "thank", "dear", "received" or "paid" hasPrefix it (the literal is the
    /// receiver, 0x100496a74-0x100496acc), when "₹$€£¥".contains any of its
    /// characters (outer Iterator over the piece, inner over the small string
    /// 0xc2ac82e224b982e2 / 0xab00a5c2a3, Character == via
    /// _stringCompareWithSmolCheck expecting equal), or when its count is 49 or
    /// more, or under 2 (0x100496c18 / 0x100496c2c). What survives is cut by
    /// every tail of the array at 0x1007379d8 whose hasSuffix(head.lowercased())
    /// holds (receiver = tail, 0x100496dac): head = String(head.dropLast(tail.count))
    /// via index(_:offsetBy:limitedBy:) ?? startIndex (0x100496d14); then
    /// clean(head) is returned. The literals are bare (`/(?i)(?:landlord|…` at
    /// 0x1006d2be0, `/(?i)\bfrom\s+…` at 0x1006d2c50 — the binary stores them
    /// with the slashes and no '#'); the package passes -enable-bare-slash-regex.
    static func vendor(in text: String, name: String) -> String? {
        let labelled = /(?i)(?:landlord|merchant|seller|sold by|billed by|vendor|supplier|issued by)\s*:?\s*([^\n·,]{2,40})/
        if let match = try? labelled.firstMatch(in: text[...]) {
            return clean(String(match.1))
        }
        let from = /(?i)\bfrom\s+(.+?)(?:\s+to\s+|\s+[₹$€£¥]|\.[a-z0-9]+$|$)/
        if let match = try? from.firstMatch(in: name[...]), let found = clean(String(match.1)),
           text.localizedCaseInsensitiveContains(found) {
            return found
        }
        for line in text.split(separator: "\n").prefix(5) {
            let piece = line.components(separatedBy: " · ")[0].trimmingCharacters(in: .whitespaces)
            let lower = piece.lowercased()
            if generic.contains(lower) || "thank".hasPrefix(lower) || "dear".hasPrefix(lower)
                || "received".hasPrefix(lower) || "paid".hasPrefix(lower) {
                continue
            }
            if piece.contains(where: { "₹$€£¥".contains($0) }) { continue }
            guard piece.count < 49, piece.count > 1 else { continue }
            var head = piece
            for tail in [" receipt", " invoice", " bill"] where tail.hasSuffix(head.lowercased()) {
                head = String(head.dropLast(tail.count))
            }
            return clean(head)
        }
        return nil
    }

    /// The three dates a paper prints, by the label nearest before each.
    /// Evidence: dates(in:) 0x100492ff0 — NSDataDetector(types: 8) then
    /// matchesInString:options:range: over the whole NSString (0x100493324);
    /// a match is dropped when its date is nil (0x100493410) or when the text
    /// it matched holds no Character.isNumber (0x1004934a4-0x1004934c0); the
    /// 24 characters before it, from max(location - 24, 0), are lowercased and
    /// every label is searched backwards (options 4, no range, no locale at
    /// 0x1004935e8) over the labels array in order (24-byte elements), each hit
    /// appended as (kind, lowerBound) (0x100493634-0x1004936b0); the hit with the
    /// highest position wins (0x10049374c loop, csel lo) and its kind decides
    /// — 2 document, 1 expires, anything else due (0x100493774-0x10049379c) —
    /// only if that slot is still nil (getEnumTagSinglePayload + assign with
    /// copy, 0x1004937a0-0x1004937ec).
    static func dates(in text: String) -> (document: Date?, due: Date?, expires: Date?) {
        var document: Date?, due: Date?, expires: Date?
        // NSDataDetector(types:) takes NSTextCheckingTypes (UInt64) on macOS —
        // `NSTextCheckingResult.CheckingType.date.rawValue`; `.date` alone only
        // compiles against swift-corelibs-foundation (CI 52471375090 / 52473807907).
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        else { return (nil, nil, nil) }
        let whole = text as NSString
        for match in detector.matches(in: text, options: [], range: NSRange(location: 0, length: whole.length)) {
            guard let date = match.date else { continue }
            guard whole.substring(with: match.range).contains(where: \.isNumber) else { continue }
            let before = whole.substring(with: NSRange(location: max(match.range.location - 24, 0),
                                                        length: min(match.range.location, 24))).lowercased()
            let hits = labels.compactMap { entry -> (Int, String.Index)? in
                before.range(of: entry.0, options: .backwards, range: nil, locale: nil).map { (entry.1, $0.lowerBound) }
            }
            guard let best = hits.max(by: { $0.1 < $1.1 }) else { continue }
            switch best.0 {
            case 2: document = document ?? date
            case 1: expires = expires ?? date
            default: due = due ?? date
            }
        }
        return (document, due, expires)
    }
}
