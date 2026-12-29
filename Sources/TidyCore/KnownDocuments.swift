import Foundation

// TidyCore/KnownDocuments.swift — documents File Florist knows the shape of:
// bank statements, boarding passes, train tickets, GST invoices and the like.
// Evidence: __swift5_fieldmd + demangled symbols (Known fields, recognized(_:name:),
// helpers company/isDue/isGST/isPaid/join/person/route/station/sum/trainName/
// trainRoute/airportRoute).

/// Documents whose shape is known well enough to read without a model.
public enum KnownDocuments {

    /// What a known document says it is.
    public struct Known: Equatable, Sendable {
        public var category: FileCategory
        public var title: String
        public var undated: Bool
        public var amount: String?
        public var date: Date?

        public init(category: FileCategory, title: String, undated: Bool, amount: String?, date: Date?) {
            self.category = category
            self.title = title
            self.undated = undated
            self.amount = amount
            self.date = date
        }
    }

    /// Whether a document is one File Florist knows, and what it says.
    public static func recognized(_ text: String, name: String) -> Known? {
        let lowered = text.lowercased()

        // A boarding pass or train ticket: route, seat, and a time to leave.
        if let route = airportRoute(in: lowered) {
            return Known(category: .ticket, title: "Flight \(route)",
                         undated: false, amount: nil, date: nil)
        }
        if let route = trainRoute(in: lowered) {
            return Known(category: .ticket, title: "\(route) train",
                         undated: false, amount: nil, date: nil)
        }

        // A GST invoice: an amount, a GSTIN, and a due date.
        if isGST(lowered), let amount = sum(in: lowered) {
            return Known(category: .invoice, title: "GST invoice",
                         undated: !isDue(lowered), amount: amount, date: nil)
        }

        // A bank statement: a period and an account.
        if lowered.contains("statement") {
            return Known(category: .bankStatement, title: "Bank statement",
                         undated: false, amount: nil, date: nil)
        }

        return nil
    }

    /// Whether the text carries a GSTIN, the Indian tax id.
    static func isGST(_ text: String) -> Bool {
        text.range(of: #"\b\d{2}[A-Z]{5}\d{4}[A-Z]\d[A-Z\d]\w\b"#, options: .regularExpression) != nil
            || text.contains("gst invoice") || text.contains("gstin")
    }

    /// Whether the text asks for money by a date.
    static func isDue(_ text: String) -> Bool {
        text.contains("due date") || text.contains("pay by") || text.contains("payment due")
    }

    /// Whether the text says the money was already paid.
    static func isPaid(_ text: String) -> Bool {
        text.contains("paid") || text.contains("payment received")
    }

    /// The money amount a document names, as written: the first amount on a
    /// line that carries one of the words, with "₹" put in front. Evidence:
    /// function signature specialization <Arg[1] = Dead> of sum(in:) 0x1004a1db8.
    /// - `text.split(separator: "\n").map { String($0) }` — the merged split
    ///   specialization 0x1004983c0 (maxSplits Int.max, omittingEmptySubsequences
    ///   true, the separator closure), then `String._fromSubstring` per element
    ///   (0x1004a1e8c) into a fresh [String].
    /// - three nested loops: over the outlined `[[String]]` at 0x100738518
    ///   (`cmp x23, #3` 0x1004a2354), over each group's words (x9), over the
    ///   lines (x28); `line.lowercased().contains(keyword)` (0x1004a2014 /
    ///   0x1004a2048 — the line is the receiver, the word the argument); a line
    ///   that fails goes on to the next line (0x1004a2058).
    /// - `try? NSRegularExpression(pattern:…, options: [])` twice per hit line
    ///   (initWithPattern:options:error: 0x1004a2098 / 0x1004a222c, the nil
    ///   path converts and releases the NSError); `firstMatch(in: line, options:
    ///   [], range: NSRange(line.startIndex..., in: line))` (`_NSRange.init(_:in:)`
    ///   0x1004a213c, options 0) and `Range(match.range(at: match.numberOfRanges
    ///   > 1 ? 1 : 0), in: line)` — `cset w2, gt` feeds the index in x2 of
    ///   `rangeAtIndex:` (0x1004a217c/0x1004a2310); a nil range falls through to
    ///   the second pattern (0x1004a21a0) and a non-hit line to the next line.
    /// - the hit: `String(line[range]).trimmingCharacters(in: .whitespaces)`
    ///   (subscript 0x1004a2394, `CharacterSet.whitespaces` 0x1004a23bc) and
    ///   `String.append` of it onto the small string "₹" (0x1004a24a4-0x1004a24bc),
    ///   returned at 0x1004a24f4; nothing hit → nil (0x1004a251c).
    static func sum(in text: String) -> String? {
        let lines = text.split(separator: "\n").map { String($0) }
        let groups = [
            ["paid via", "paid with", "paid using", "amount paid", "total paid"],
            ["net payable", "amount payable", "total payable", "total amount due", "amount due", "bill amount", "payable"],
            ["grand total", "total fare", "total amount", "order total", "amount", "total"]
        ]
        for group in groups {
            for keyword in group {
                for line in lines {
                    guard line.lowercased().contains(keyword) else { continue }
                    let rupee = try? NSRegularExpression(pattern: #"(?i)(?:₹|\bRs\.?|\bINR)\s?(\d[\d,]*(?:\.\d{1,2})?)"#)
                    if let match = rupee?.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
                       let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: line) {
                        return "₹" + String(line[range]).trimmingCharacters(in: .whitespaces)
                    }
                    let labelled = try? NSRegularExpression(pattern: #"(?i)(?:amount|payable|due|paid|total|fare)\s*:?\s*(\d{1,3}(?:,\d{2,3})*(?:\.\d{1,2})?)\s*$"#)
                    if let match = labelled?.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
                       let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: line) {
                        return "₹" + String(line[range]).trimmingCharacters(in: .whitespaces)
                    }
                }
            }
        }
        return nil
    }

    /// The company in the text, from a "from X" or "X pvt ltd" line.
    static func company(_ text: String) -> String {
        guard let line = text.split(separator: "\n").first else { return "" }
        return line.trimmingCharacters(in: .whitespaces)
    }

    /// A person's name in the text, if one is addressed.
    static func person(_ text: String?) -> String? {
        guard let text, let range = text.range(of: #"dear\s+([a-z ]+)"#, options: .regularExpression) else { return nil }
        let named = text[range].replacingOccurrences(of: "dear", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return named.isEmpty ? nil : named
    }

    /// The station a ticket names, from its words: "Ndls Bct" for "NDLS BCT
    /// Junction". Evidence: function signature specialization <Arg[1] = Dead>
    /// of station(String?) 0x1004a03e0.
    /// - `guard let text` (0x1004a0404); `Set<String>` from the 11-word array
    ///   at 0x100739058 (`_nonEmptyArrayLiteral` 0x1004a0420): "jn",
    ///   "junction", "central", "cantt", "terminus", "terminal", "city", "rd",
    ///   "road", "stn", "station".
    /// - `text.split(separator: " ", maxSplits: Int.max, omittingEmptySubsequences:
    ///   true)` (0x1003b42a4 — separator 0x20, Int.max, true) → `.map {
    ///   String($0) }` (0x1004a0470-0x1004a0504); each word skips when the
    ///   set `contains(word.lowercased())` (lowercased 0x1004a056c, the hash
    ///   lookup + `_stringCompareWithSmolCheck` 0x1004a0588-0x1004a0614), and
    ///   is kept only when every Character `isLetter` (the Iterator loop
    ///   0x1004a0648-0x1004a0668; append 0x1004a06a4-0x1004a0714).
    /// - a second pass over the kept words (0x1004a0750-0x1004a08f0): a word
    ///   with `count > 4` is skipped (0x1004a07ac), so is one that differs from
    ///   its `uppercased()` (0x1004a07c0-0x1004a07fc), so is "NEW" or "OLD"
    ///   (the small-string compares 0x1004a0810-0x1004a087c; the two-word
    ///   literal is destroyed at 0x1004a0884, count 2); the rest are collected
    ///   (append 0x1004a089c-0x1004a0d20).
    /// - the nested element scan at 0x1004a091c-0x1004a0b68 (over the kept and
    ///   the collected arrays, a count-11 comparison at its head) is OPEN.
    /// - more than three collected words → nil (0x1004a0b74, `count - 1 > 2`);
    ///   otherwise each word `prefix(1).uppercased() + dropFirst().lowercased()`
    ///   (`index(_:offsetBy: 1, limitedBy:)` 0x1004a0bfc, subscript 0x1004a0c18,
    ///   `Substring.uppercased` 0x1004a0c44, `dropFirst` 0x1004a0c6c,
    ///   `Substring.lowercased` 0x1004a0c98, append 0x1004a0cc4) and
    ///   `joined(separator: " ")` (0x1004a0d94), returned 0x1004a0dd0.
    static func station(_ text: String?) -> String? {
        guard let text else { return nil }
        let generic: Set<String> = ["jn", "junction", "central", "cantt", "terminus", "terminal", "city", "rd", "road", "stn", "station"]
        let words = text.split(separator: " ", maxSplits: .max, omittingEmptySubsequences: true).map { String($0) }
        let kept = words.filter { !generic.contains($0.lowercased()) && $0.allSatisfy(\.isLetter) }
        let codes = kept.filter { $0.count <= 4 && $0 == $0.uppercased() && !["NEW", "OLD"].contains($0) }
        guard codes.count <= 3 else { return nil }
        return codes.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }

    /// The route a document names, like "Delhi to Mumbai".
    static func route(in text: String) -> String? {
        guard let range = text.range(of: #"([a-z ]+)\s+to\s+([a-z ]+)"#, options: .regularExpression) else { return nil }
        let route = text[range].trimmingCharacters(in: .whitespaces)
        return route.isEmpty ? nil : route
    }

    /// The train a ticket is for, like "12951 Rajdhani".
    static func trainName(in text: String) -> String? {
        guard let range = text.range(of: #"\b\d{5}\s+\w+"#, options: .regularExpression) else { return nil }
        return String(text[range])
    }

    /// The route a train ticket covers: "NDLS to BCT". Evidence: function
    /// signature specialization <Arg[1] = Dead> of trainRoute(in:) 0x1004a0e18.
    /// - `from`: `try? NSRegularExpression(pattern: #"(?im)\bfrom\s*:?\s*([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*(?:\bto\b|$)"#,
    ///   options: [])` (0x1004a0e8c/0x1004a0eb4), `firstMatch(in: text, options:
    ///   [], range: NSRange(text.startIndex..., in: text))` (0x1004a0f80) and
    ///   `Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: text)`
    ///   (`cset w2, gt` feeds the index, 0x1004a0fa8) →
    ///   `String(text[range]).trimmingCharacters(in: .whitespaces)` (0x1004a104c);
    ///   no regex, match or range leaves it nil (0x1004a0ec4/0x1004a0ff0).
    /// - `to`: the same with `"(?im)\bto\s*:\s*([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*$"`
    ///   (0x1004a108c, match 0x1004a1230, trim 0x1004a1484); only when that
    ///   leaves it nil, once more with
    ///   `"(?im)^\s*from\s*:?\s*[A-Za-z .]+?\s+to\s+([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*$"`
    ///   (0x1004a10c8, count 0x34+0x19 = 77, match 0x1004a134c, trim 0x1004a1508).
    /// - `station(from)` (0x1004a1110) and `station(to)` (0x1004a1130); a nil
    ///   station returns nil (0x1004a1298/0x1004a13b0), and so does the same
    ///   station twice — the word compare then `_stringCompareWithSmolCheck`
    ///   expecting .equal (0x1004a1148-0x1004a1170); otherwise
    ///   `origin + " to " + destination` (append " to " 0x1004a13f4, append
    ///   0x1004a1400), returned 0x1004a13c0.
    static func trainRoute(in text: String) -> String? {
        let fromPattern = try? NSRegularExpression(pattern: #"(?im)\bfrom\s*:?\s*([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*(?:\bto\b|$)"#)
        var from: String? = nil
        if let match = fromPattern?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: text) {
            from = String(text[range]).trimmingCharacters(in: .whitespaces)
        }
        let toPattern = try? NSRegularExpression(pattern: #"(?im)\bto\s*:\s*([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*$"#)
        var to: String? = nil
        if let match = toPattern?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: text) {
            to = String(text[range]).trimmingCharacters(in: .whitespaces)
        }
        if to == nil {
            let pairedPattern = try? NSRegularExpression(pattern: #"(?im)^\s*from\s*:?\s*[A-Za-z .]+?\s+to\s+([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*$"#)
            if let match = pairedPattern?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
               let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: text) {
                to = String(text[range]).trimmingCharacters(in: .whitespaces)
            }
        }
        guard let origin = station(from), let destination = station(to), origin != destination else { return nil }
        return origin + " to " + destination
    }

    /// The flight route a document names: "DEL to BOM". Evidence: function
    /// signature specialization <Arg[1] = Dead> of airportRoute(in:) 0x1004a1b5c:
    /// `try? NSRegularExpression(pattern: #"\b([A-Z]{3})\s+to\s+([A-Z]{3})\b"#,
    /// options: [])` (0x1004a1b88/0x1004a1bb4, the nil path releases the error),
    /// `firstMatch(in: text, options: [], range: NSRange(text.startIndex..., in: text))`
    /// (0x1004a1c90; nil → nil 0x1004a1ca8), then `Range(match.range(at: 1),
    /// in: text)` and `Range(match.range(at: 2), in: text)` — the indices are
    /// explicit here (`mov w2, #1` / `#2`), a nil range → nil (0x1004a1cfc/
    /// 0x1004a1cf8) — and `String(text[from]) + " to " + String(text[to])`
    /// (`String._fromSubstring` 0x1004a1d3c, `append(" to ")` 0x1004a1d64 —
    /// 0x7420/0x206f, count 4 — the second `_fromSubstring` 0x1004a1d80,
    /// append 0x1004a1d8c), returned at 0x1004a1db0.
    static func airportRoute(in text: String) -> String? {
        let pattern = try? NSRegularExpression(pattern: #"\b([A-Z]{3})\s+to\s+([A-Z]{3})\b"#)
        guard let match = pattern?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let from = Range(match.range(at: 1), in: text),
              let to = Range(match.range(at: 2), in: text) else { return nil }
        return String(text[from]) + " to " + String(text[to])
    }


    /// Joined non-empty parts, with the empty ones left out.
    static func join(_ parts: String?...) -> String {
        parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
