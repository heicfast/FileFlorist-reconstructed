import Foundation

// Probe 6 for KnownDocuments: the whole unit as reconstructed — above all the
// 15.6 KB recognized(_:name:) 0x100498e58 with its nested `leads`
// (0x10049da30) and closure #13 — compiled with the original toolchain class
// so its call sequence can be diffed against the original
// (scripts/codegen_diff.py <asm> 'KnownDocumentsO10recognized_4name' 0x100498e58).
// The helpers are the unit's own (join, value(in:after:), company, person,
// match, station, trainName, trainRoute, route, airportRoute, sum, isPaid,
// isDue, isGST, labelledDate) plus Classifier.has/plain/joinsWords verbatim;
// TextClues.dates is an opaque stub (its real body lives in TextClues.swift).

public enum FileCategory: Equatable, Sendable {
    case invoice, receipt, bankStatement, taxDocument, contract, idDocument, ticket, resume, studyMaterial
    case document, screenshot, photo, graphic, spreadsheet, presentation, ebook, installer, archive, audio, video, code, other
    public var carriesAmount: Bool { true }
}

enum TextClues {
    @_optimize(none)
    public static func dates(in text: String, now: Date, first: Bool) -> [Date] { [now.addingTimeInterval(first ? 1 : 2)] }
}

enum Classifier {
    static func has(_ needle: String, in haystack: String) -> Bool {
        haystack.range(of: needle, options: .caseInsensitive) != nil
    }

    static func plain(_ s: String) -> String {
        let flattened = s.lowercased().map { ($0.isLetter || $0.isNumber) ? String($0) : " " }.joined()
        return flattened.split(separator: " ").joined(separator: " ")
    }

    static func joinsWords(_ name: String) -> Bool {
        let pattern = try? NSRegularExpression(pattern: "([a-z])([A-Z])")
        let range = NSRange(name.startIndex..., in: name)
        if pattern?.firstMatch(in: name, range: range) != nil { return true }
        return name.contains("_") || name.contains("-")
    }

}

/// Documents whose shape is known well enough to read without a model.
enum KnownDocuments {

    /// What a known document says it is.
    struct Known: Equatable, Sendable {
        var category: FileCategory
        var title: String
        var undated: Bool
        var amount: String?
        var date: Date?

        init(category: FileCategory, title: String, undated: Bool, amount: String?, date: Date?) {
            self.category = category
            self.title = title
            self.undated = undated
            self.amount = amount
            self.date = date
        }
    }

    /// What a known document says, with the amount and the printed date filled
    /// in when the category carries one. Evidence: recognize(_:name:) 0x100498be4
    /// (an external nlist symbol, unlike `recognized`, which is local):
    /// `recognized(_:name:)` 0x100498cd8, a nil result stores `.none` and
    /// returns (0x100498cf0-0x100498d28); `String(text.prefix(3000))`
    /// (0x100498d40: 0xBB8, `Collection.prefix`, `String._fromSubstring`
    /// 0x100498d78); `ldrb` on the category with `cmp w8, #1; b.hi` 0x100498d8c
    /// — invoice (0) or receipt (1); `known.amount = sum(in:)` (0x100498da0, the
    /// old value released 0x100498dac, stored at +0x20) and
    /// `known.date = labelledDate(in:labels:)` with the three-word outlined
    /// object at 0x100738188 ("bill date", "invoice date", "date of issue";
    /// destroyed 0x100498de4, count 3) through the field-offset vector
    /// (0x100498df0, `outlined assign with take of Date?` 0x100498dfc); the
    /// mutated `var` is copied out (outlined init with copy 0x100498e14).
    static func recognize(_ text: String, name: String) -> Known? {
        guard var known = recognized(text, name: name) else { return nil }
        let head = String(text.prefix(3000))
        if known.category.carriesAmount {
            known.amount = sum(in: head)
            known.date = labelledDate(in: head, labels: ["bill date", "invoice date", "date of issue"])
        }
        return known
    }

    /// The recogniser itself: what kind of known document the text is, read
    /// without a model. Evidence: recognized(_:name:) 0x100498e58 (15 612
    /// bytes), the body recognize(_:name:) 0x100498be4 wraps. Locals carry no
    /// symbols; the names below (head, plain, flat, lines, top, ay, fy, first,
    /// paid and the tables) are chosen for their roles, which the code fixes:
    /// - `head = String(text.prefix(3000))` (0xBB8 0x100498f54, `Collection.
    ///   prefix` 0x100498f60, `_fromSubstring` 0x100498f8c); `plain =
    ///   Classifier.plain(head + " " + name)` (`String.append` " " 0x100498fb8
    ///   then `name` 0x100498fd4 with the intermediate's reload/retain/
    ///   release 0x100498fbc-0x100498fdc — a `+` chain — and `plain` 0x100498fe8);
    ///   `flat` = plain of `head.split(…\.isNewline).prefix(5).joined(" ")`
    ///   (`csel` min(count, 5) 0x10049902c, joined 0x1004990a8, plain
    ///   0x1004990c4); `lines` = the same five lines, each `Classifier.plain`,
    ///   `split(separator: " ")` 0x1004991b0, `map { String($0) }` 0x1004991ec,
    ///   `filter { $0.unicodeScalars.allSatisfy(\.isASCII) }` (predicate
    ///   0x10049879c); `top` = the five lines `joined("\n")` (0xA 0x100499488,
    ///   joined 0x100499498), not flattened — read first by the GSTR block.
    /// - nested `func leads(_:) -> Bool` (nlist `…5leadsL_ySbSSF`,
    ///   0x10049da30, capturing `lines` through x2 at all 27 call sites):
    ///   `marker.split(separator: " ").map { String($0) }` 0x10049da7c-0x10049db28;
    ///   per line `count < words.count` skips (0x10049dbb0), the first
    ///   `words.count` words compared with `_stringCompareWithSmolCheck`
    ///   0x10049dc2c (whole array when equal 0x10049dbc8, `Array(line.prefix(n))`
    ///   alloc 0x10049dd50 + copy 0x10049dd9c), then only when `count > n`
    ///   (0x10049dc44) the words after the first (`Array(line.dropFirst()
    ///   .prefix(n))`, copy from element 1 0x10049dcb0, compare 0x10049dd24);
    ///   a hit is true 0x10049ddd0, exhausted false 0x10049ddf0.
    /// - `ay`/`fy`: `try? NSRegularExpression(pattern:)` 0x1004994d4 / 0x100499778
    ///   (45- and 44-byte literals 0x1006d2e90 / 0x1006d2ec0), `firstMatch(in:
    ///   head, range: NSRange(head.startIndex..., in: head))` 0x1004995ac /
    ///   0x10049984c, `Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0),
    ///   in: head)` (`cset w2, gt` 0x1004995d4 / 0x10049987c), `String(head[range])`
    ///   `.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ",
    ///   with: "")` (0x100499688 / 0x100499708), prefixed "AY " (0x0020_5941) /
    ///   "FY " (0x2059_5946…) by `String.append` 0x100499724 / 0x1004999c0.
    /// - every `Known` stores its category tag with `strb` (invoice 0, receipt
    ///   1, taxDocument 3, idDocument 5, ticket 6, document 9), `undated` with
    ///   `strb`, `amount` with `stp xzr, xzr` and `date` with
    ///   `storeEnumTagSinglePayload(whichCase: 1)` (= nil) through the Date VWT,
    ///   except the certificate block which writes its date at +0x30.
    /// - Form 16A: `leads("form no 16a")` 0x100499a0c; `value(in: head, after:)`
    ///   with the 2-word outlined array 0x100739018 ("name and address of the
    ///   deductor", "deductor") 0x100499a68, `.map(company)` 0x100499a9c, `fy ??
    ///   ay` 0x100499b0c, `join` 0x100499b2c. Form 16: `leads("form 16a")`
    ///   0x100499a2c then "form no 16" 0x100499bf0 / "form 16" 0x10049a0c, the
    ///   4-word array 0x100738fb8 ("name and address of the employer", "name of
    ///   the employer", "name of employer", "employer") 0x100499c68, ay 0x100499cfc
    ///   → the same `join` tail 0x100499b2c. Form 26AS: "form 26as" 0x100499d2c /
    ///   "annual tax statement" 0x100499d4c, "Form 26AS" (q0 0x100617cc0),
    ///   `fy ?? ay` 0x100499dbc. ITR: "income tax return acknowledgement"
    ///   0x100499ea0 / "itr v" 0x100499ebc, "ITR acknowledgement" 0x100499f20, ay
    ///   0x100499f38. Challan: "challan no itns 280" 0x100499fe0 / "challan 280"
    ///   0x10049a010 / "itns 28" 0x10049a030, `Classifier.has("advance tax", in:
    ///   plain) ? "advance tax" : nil` (`csel` 0x10049a094), ay 0x10049a0e4. 80G:
    ///   `Classifier.has("certificate under section 80g", in: plain)` 0x10049a1b8
    ///   || `has("80g", in: plain)` 0x10049a248 && (`has("this is to certify",
    ///   in: plain)` 0x10049a26c || `has("certificate", in: flat)` 0x10049a298)
    ///   && `!has("receipt", in: flat)` 0x10049a2bc.
    /// - GSTR: `(?im)^\s*(?:form\s+)?(GSTR\s*-?\s*\d[A-Z]?)\b` (0x1006d2f60) on
    ///   `top` (bridge 0x10049a334, firstMatch 0x10049a3cc), the capture trimmed
    ///   0x10049ac38; then `(?i)month\s*:?\s*([A-Za-z]+)` (0x1006d36c0) on `head`
    ///   0x10049aec4-0x10049af7c / 0x10049b538-0x10049b5b8; `form.uppercased()`
    ///   0x10049b424 `.replacingOccurrences(of: " ", with: "", options:
    ///   .caseInsensitive)` (`w5 = 1` 0x10049b484); `join` 0x10049b4b8, Known
    ///   0x10049b504. GST registration: `leads("gst reg 06")` 0x10049a480 ||
    ///   `leads("registration certificate")` 0x10049a524 && `isGST(plain)`
    ///   0x10049a534. GST notice: `isGST(plain)` 0x10049a544, `leads("notice")`
    ///   0x10049a560 || `Classifier.has("show cause notice", in: plain)`
    ///   0x10049a588; `(?i)\b(GST\s+[A-Z]{3,5}-\d{1,2})\b` (0x1006d3670) on
    ///   `head` 0x10049ae6c, trimmed 0x10049b374, `uppercased()` 0x10049b3bc,
    ///   `join("GST notice", …)` (q0 0x100617ca0) 0x10049b20c.
    /// - PAN: `leads("permanent account number card")` 0x10049a61c / `leads("e
    ///   pan")` 0x10049a638 / `leads("e permanent account number")` 0x10049a660,
    ///   `match(#"\b([A-Z]{5}[0-9O]{4}[A-Z])\b"#, in: head)` (0x1006d3650)
    ///   0x10049a688, `String(pan.dropFirst(5).prefix(4).filter { $0.isNumber })`
    ///   (dropFirst 0x10049a6a4, `index(_:offsetBy: 4)` 0x10049a6dc, `isNumber`
    ///   0x10049ad28) `.count > 2` (0x10049a7b8), `person(value(in: head, after:
    ///   ["name"]))` (array 0x100738f88) 0x10049a828-0x10049a84c, `join("PAN
    ///   card", …)` (q0 0x100617c60), undated 1 (0x10049a8ec). PAN back:
    ///   `has("pan services unit", in: plain)` 0x10049a914 && (`has("card is
    ///   lost", in: plain)` 0x10049a940 || `has("lost card is found", in: plain)`
    ///   0x10049a96c), title "PAN card (back)" 0x10049a9cc. Aadhaar: `match(#"\b(\d{4}\s\d{4}\s\d{4})\b"#, in: head) != nil` (0x1006d3010, destroyed unread 0x10049aa24), `leads("unique identification authority of india")` 0x10049aa4c || `leads("aadhaar")` 0x10049aa70 && flag || `has("aadhaar", in: plain)` 0x10049aa8c && flag || `has("unique identification", in: flat)` 0x10049aabc || `has("government of india", in: flat)` 0x10049aae8; title `"Aadhaar " + (has("enrolment no", in: plain) ? "letter" : "card")` (`csel` 0x10049ab58, append 0x10049ab88), undated 1.
    /// - Voter: `leads("election commission of india")` 0x10049afa0, `has("epic
    ///   no", in: plain)` 0x10049afc4 || `has("elector", in: plain)` 0x10049afe8;
    ///   `slip = has("voter information slip", in: plain)` 0x10049b02c, `person(value(in: head, after: ["elector s name", "elector's name", "name"]))` (0x100738f38) 0x10049b050-0x10049b080, `csel` 0x10049b0e4, `undated: !slip` (`bic w8, w24, w20` 0x10049b194). Driving licence: `leads("driving licence")` 0x10049b268 || `leads("driving license")` 0x10049b288, `has("rto", in: plain)` 0x10049b2a4 || `has("cov", in: plain)` 0x10049b2c0 || `match(#"\b([A-Z]{2}\d{2}\s?\d{11})\b"#, in: head) != nil` (0x1006d35b0, released unread 0x10049b5f0), `join("Driving licence", person(value(in: head, after: ["name"])))` (q0 0x100617c90, array 0x100738f08, tail 0x10049a81c), undated 1. Passport: `leads("passport")` 0x10049b618, `leads("reof india")` 0x10049b63c, `match(#"\b([A-Z]\d{7})\b"#, in: head) != nil` (0x1006d3590, released unread 0x10049b688); `value(in: head, after: ["given name s", "given name(s)", "given names"])` (0x100738e88) and `after: ["surname"]` (0x100738ed8), `[given, surname].compactMap { $0 }` (loop 0x10049b740-0x10049b7e4) `.joined(separator: " ")` 0x10049ba6c, `person(…)` (nil when empty 0x10049bab0), `join("Passport", …)` (q0 0x100617c70), undated 1.
    /// - Certificates: the 13-pair table at 0x100738550 (32-byte elements), loop
    ///   0x10049b7e8-0x10049b838 calling `leads` 0x10049b818; the hit's title
    ///   parked at +0xb8/+0xb0 (0x10049b930); `name = match(#"[Cc]ertify that…"#, in: head) ?? person(value(in: head, after: ["name of the pupil", "name of the student", "name"]))` (0x10049b970-0x10049b9c4, arrays 0x1006d3380 / 0x100738710); `date = labelledDate(in: head, labels: ["date of issue", "issue date", "issued on", "date of leaving", "dated", "date"]) ?? TextClues.dates(in: head, now: .now, first: false).max()` (0x10049bb8c, tag test 0x10049bbc8, `Date.now` 0x10049bbd8, `dates` `first: 0` 0x10049bbec, `max()` 0x10049bc1c written at +0x30); `join(title, name)` 0x10049bce4; tag 9, undated 0, amount nil 0x10049bd24-0x10049bd30.
    /// - `first = Classifier.plain(head.split(…\.isNewline).prefix(2).joined(separator: " "))` (min(count, 2) 0x10049b874, joined " " 0x10049b8a8, plain 0x10049b8c4); `paid = isPaid(plain) || has("total", in: plain) || has("fare", in: plain) || has("amount", in: plain)` (0x10049b8e0-0x10049b91c, 0x10049bd64). Rides: the 9 × 40-byte table at 0x100738990, loop 0x10049bda0-0x10049c0a0 with `paid` per entry (0x10049bda4) and the word test of isPaid's shape on `first` (`joinsWords` 0x10049be60, `contains` 0x10049becc, `sub w8, w0, #0x620; cmp w8, #0x2b` 0x10049befc, `hasPrefix("ال")` 0x10049bf1c, `contains` 0x10049bf8c), then `!isDue(plain) || isPaid(plain)` 0x10049bfe8 / 0x10049bff8; the title `name`, `+= " "` 0x10049c034, `+= title` 0x10049c044 (two appends, no retain/release between); tag 1 0x10049c084. Train: `leads("irctc")` 0x10049c0c4 || `leads("electronic reservation slip")` 0x10049c0ec, `has("pnr", in: plain)` 0x10049c108 || `has("train", in: plain)` 0x10049c128, `join("IRCTC train ticket", trainName(in: head), trainRoute(in: head))` 0x10049c1ac-0x10049c1d8, tag 6. redBus: `has("redbus", in: flat)` 0x10049c26c, `match(#"(?im)^\s*([A-Za-z ]+?)\s+to\s+([A-Za-z ]+)\s*$"#, in: head) != nil ? route(in: head) : nil` (0x10049c28c-0x10049c2c8, nil branch 0x10049c354), `join("redBus ticket", …)` (q0 0x100617c80). Airlines: `has("boarding pass", in: plain)` 0x10049c304, the 6-pair table 0x100738da8 tested against `flat` (0x10049c31c-0x10049c5d8), `match(#"\b([A-Z]{3})\s+to\s+([A-Z]{3})\b"#, in: head) != nil ? airportRoute(in: head) : nil` (0x10049c628-0x10049c63c), `airline + " boarding pass"` (append 0x10049c6c4), `join` 0x10049c6e0, tag 6 0x10049c744. Electricity: the 6 × 24-byte table 0x100738c58 (aliases 0x100738b18…), loop 0x10049c7b0-0x10049c810 with `leads` 0x10049c7f0; `has("electricity", in: plain)` 0x10049c83c, `has("units", in: plain)` 0x10049c85c; `match(#"(?i)for the month of\s+([A-Z]{3})"#, in: head)?.capitalized` (0x10049c898, 0x10049c8c8); `name + " electricity bill"` (append 0x10049c938), `join` 0x10049c954, tag 0 0x10049c9b8. Carriers: the labelled 4-pair table 0x100738d08 through the specialized `first(where:)` 0x100498924 (closure #13 `(name: String, word: String)`, `leads(word)`); `has("postpaid", in: plain)` 0x10049ca38 || `has("bill", in: plain)` 0x10049ca54; the title `name`, `+= " "` 0x10049ca74, `+= has("broadband", in: plain) ? "broadband" : "postpaid"` (`csel` 0x10049cabc, append 0x10049cacc), `+= " bill"` 0x10049cae8; tag 0 0x10049cb1c. Otherwise nil (`.none` 0x10049cb60).
    /// Internal: unlike `recognize(_:name:)` it has no external nlist symbol.
    static func recognized(_ text: String, name: String) -> Known? {
        let head = String(text.prefix(3000))
        let plain = Classifier.plain(head + " " + name)
        let flat = Classifier.plain(head.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).prefix(5).joined(separator: " "))
        let lines = head.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).prefix(5).map { line in
            Classifier.plain(String(line)).split(separator: " ").map { String($0) }.filter { $0.unicodeScalars.allSatisfy(\.isASCII) }
        }
        let top = head.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).prefix(5).joined(separator: "\n")

        func leads(_ marker: String) -> Bool {
            let words = marker.split(separator: " ").map { String($0) }
            for line in lines {
                guard line.count >= words.count else { continue }
                if Array(line.prefix(words.count)) == words { return true }
                if line.count > words.count, Array(line.dropFirst().prefix(words.count)) == words { return true }
            }
            return false
        }

        var ay: String? = nil
        let ayPattern = try? NSRegularExpression(pattern: #"(?i)assessment year:?\s*(\d{4}\s*-\s*\d{2,4})"#)
        if let match = ayPattern?.firstMatch(in: head, range: NSRange(head.startIndex..., in: head)),
           let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: head) {
            ay = "AY " + String(head[range]).trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ", with: "")
        }
        var fy: String? = nil
        let fyPattern = try? NSRegularExpression(pattern: #"(?i)financial year:?\s*(\d{4}\s*-\s*\d{2,4})"#)
        if let match = fyPattern?.firstMatch(in: head, range: NSRange(head.startIndex..., in: head)),
           let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: head) {
            fy = "FY " + String(head[range]).trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ", with: "")
        }

        if leads("form no 16a") {
            return Known(category: .taxDocument,
                         title: join("Form 16A TDS certificate", value(in: head, after: ["name and address of the deductor", "deductor"]).map(company), fy ?? ay),
                         undated: false, amount: nil, date: nil)
        }
        if leads("form 16a"), leads("form no 16") || leads("form 16") {
            return Known(category: .taxDocument,
                         title: join("Form 16", value(in: head, after: ["name and address of the employer", "name of the employer", "name of employer", "employer"]).map(company), ay),
                         undated: false, amount: nil, date: nil)
        }
        if leads("form 26as") || leads("annual tax statement") {
            return Known(category: .taxDocument, title: join("Form 26AS", fy ?? ay),
                         undated: false, amount: nil, date: nil)
        }
        if leads("income tax return acknowledgement") || leads("itr v") {
            return Known(category: .taxDocument, title: join("ITR acknowledgement", ay),
                         undated: false, amount: nil, date: nil)
        }
        if leads("challan no itns 280") || leads("challan 280") || leads("itns 28") {
            return Known(category: .taxDocument,
                         title: join("Challan 280", Classifier.has("advance tax", in: plain) ? "advance tax" : nil, ay),
                         undated: false, amount: nil, date: nil)
        }
        if Classifier.has("certificate under section 80g", in: plain)
            || Classifier.has("80g", in: plain)
               && (Classifier.has("this is to certify", in: plain) || Classifier.has("certificate", in: flat))
               && !Classifier.has("receipt", in: flat) {
            return Known(category: .taxDocument, title: "80G donation certificate",
                         undated: false, amount: nil, date: nil)
        }

        let formPattern = try? NSRegularExpression(pattern: #"(?im)^\s*(?:form\s+)?(GSTR\s*-?\s*\d[A-Z]?)\b"#)
        if let match = formPattern?.firstMatch(in: top, range: NSRange(top.startIndex..., in: top)),
           let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: top) {
            let form = String(top[range]).trimmingCharacters(in: .whitespaces)
            let monthPattern = try? NSRegularExpression(pattern: #"(?i)month\s*:?\s*([A-Za-z]+)"#)
            var month: String? = nil
            if let match = monthPattern?.firstMatch(in: head, range: NSRange(head.startIndex..., in: head)),
               let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: head) {
                month = String(head[range]).trimmingCharacters(in: .whitespaces)
            }
            return Known(category: .taxDocument,
                         title: join(form.uppercased().replacingOccurrences(of: " ", with: "", options: .caseInsensitive), month),
                         undated: false, amount: nil, date: nil)
        }
        if leads("gst reg 06") || leads("registration certificate") && isGST(plain) {
            return Known(category: .taxDocument, title: "GST registration certificate",
                         undated: false, amount: nil, date: nil)
        }
        if isGST(plain), leads("notice") || Classifier.has("show cause notice", in: plain) {
            let noticePattern = try? NSRegularExpression(pattern: #"(?i)\b(GST\s+[A-Z]{3,5}-\d{1,2})\b"#)
            var number: String? = nil
            if let match = noticePattern?.firstMatch(in: head, range: NSRange(head.startIndex..., in: head)),
               let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: head) {
                number = String(head[range]).trimmingCharacters(in: .whitespaces).uppercased()
            }
            return Known(category: .taxDocument, title: join("GST notice", number),
                         undated: false, amount: nil, date: nil)
        }
        if leads("permanent account number card") || leads("e pan") || leads("e permanent account number"),
           let pan = match(#"\b([A-Z]{5}[0-9O]{4}[A-Z])\b"#, in: head),
           String(pan.dropFirst(5).prefix(4).filter { $0.isNumber }).count > 2 {
            return Known(category: .idDocument,
                         title: join("PAN card", person(value(in: head, after: ["name"]))),
                         undated: true, amount: nil, date: nil)
        }
        if Classifier.has("pan services unit", in: plain),
           Classifier.has("card is lost", in: plain) || Classifier.has("lost card is found", in: plain) {
            return Known(category: .idDocument, title: "PAN card (back)",
                         undated: true, amount: nil, date: nil)
        }
        let aadhaarNumber = match(#"\b(\d{4}\s\d{4}\s\d{4})\b"#, in: head) != nil
        if leads("unique identification authority of india")
            || leads("aadhaar") && aadhaarNumber
            || Classifier.has("aadhaar", in: plain) && aadhaarNumber
            || Classifier.has("unique identification", in: flat)
            || Classifier.has("government of india", in: flat) {
            return Known(category: .idDocument,
                         title: "Aadhaar " + (Classifier.has("enrolment no", in: plain) ? "letter" : "card"),
                         undated: true, amount: nil, date: nil)
        }
        if leads("election commission of india"),
           Classifier.has("epic no", in: plain) || Classifier.has("elector", in: plain) {
            let slip = Classifier.has("voter information slip", in: plain)
            return Known(category: .idDocument,
                         title: join(slip ? "Voter information slip" : "Voter ID card",
                                     person(value(in: head, after: ["elector s name", "elector's name", "name"]))),
                         undated: !slip, amount: nil, date: nil)
        }
        if leads("driving licence") || leads("driving license"),
           Classifier.has("rto", in: plain) || Classifier.has("cov", in: plain)
           || match(#"\b([A-Z]{2}\d{2}\s?\d{11})\b"#, in: head) != nil {
            return Known(category: .idDocument,
                         title: join("Driving licence", person(value(in: head, after: ["name"]))),
                         undated: true, amount: nil, date: nil)
        }
        if leads("passport"), leads("reof india"),
           match(#"\b([A-Z]\d{7})\b"#, in: head) != nil {
            let given = value(in: head, after: ["given name s", "given name(s)", "given names"])
            let surname = value(in: head, after: ["surname"])
            return Known(category: .idDocument,
                         title: join("Passport", person([given, surname].compactMap { $0 }.joined(separator: " "))),
                         undated: true, amount: nil, date: nil)
        }

        let certificates = [
            ("bonafide certificate", "Bonafide certificate"),
            ("leaving certificate", "Leaving certificate"),
            ("school leaving certificate", "School leaving certificate"),
            ("transfer certificate", "Transfer certificate"),
            ("certificate of internship", "Internship certificate"),
            ("internship certificate", "Internship certificate"),
            ("experience certificate", "Experience certificate"),
            ("experience letter", "Experience letter"),
            ("relieving letter", "Relieving letter"),
            ("character certificate", "Character certificate"),
            ("certificate of completion", "Completion certificate"),
            ("completion certificate", "Completion certificate"),
            ("certificate of participation", "Participation certificate"),
        ]
        for (phrase, title) in certificates where leads(phrase) {
            let name = match(#"[Cc]ertify that\s+(?:(?:Mr|Ms|Mrs|Miss|Shri|Smt)\.?\s+)?([A-Z][a-z]+(?:\s+[A-Z][a-z]+){1,2})"#, in: head)
                ?? person(value(in: head, after: ["name of the pupil", "name of the student", "name"]))
            let date = labelledDate(in: head, labels: ["date of issue", "issue date", "issued on", "date of leaving", "dated", "date"])
                ?? TextClues.dates(in: head, now: .now, first: false).max()
            return Known(category: .document, title: join(title, name),
                         undated: false, amount: nil, date: date)
        }

        let opening = Classifier.plain(head.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).prefix(2).joined(separator: " "))
        let paid = isPaid(plain) || Classifier.has("total", in: plain) || Classifier.has("fare", in: plain) || Classifier.has("amount", in: plain)
        let rides = [
            ("Ola", ["ola"], "ride receipt"), ("Uber", ["uber"], "trip receipt"),
            ("Rapido", ["rapido"], "ride receipt"), ("Swiggy", ["swiggy"], "order"),
            ("Zomato", ["zomato"], "order"), ("Zepto", ["zepto"], "order"),
            ("BigBasket", ["bigbasket"], "order"), ("Blinkit", ["blinkit"], "order"),
            ("Dunzo", ["dunzo"], "order"),
        ]
        if let ride = rides.first(where: { ride in
            paid && ride.1.contains { word in
                if Classifier.joinsWords(word) {
                    if opening.contains(word) { return true }
                } else {
                    var surrounded = " "
                    surrounded += word
                    surrounded += " "
                    if opening.contains(surrounded) { return true }
                    if let first = word.unicodeScalars.first, case 0x620..<0x64B = first.value,
                       !word.hasPrefix("ال") {
                        var arabic = " ال"
                        arabic += word
                        arabic += " "
                        if opening.contains(arabic) { return true }
                    }
                }
                return false
            }
        }), !isDue(plain) || isPaid(plain) {
            var title = ride.0
            title += " "
            title += ride.2
            return Known(category: .receipt, title: title, undated: false, amount: nil, date: nil)
        }

        if leads("irctc") || leads("electronic reservation slip"),
           Classifier.has("pnr", in: plain) || Classifier.has("train", in: plain) {
            return Known(category: .ticket, title: join("IRCTC train ticket", trainName(in: head), trainRoute(in: head)),
                         undated: false, amount: nil, date: nil)
        }
        if Classifier.has("redbus", in: flat) {
            let journey = match(#"(?im)^\s*([A-Za-z ]+?)\s+to\s+([A-Za-z ]+)\s*$"#, in: head) != nil ? route(in: head) : nil
            return Known(category: .ticket, title: join("redBus ticket", journey),
                         undated: false, amount: nil, date: nil)
        }
        let airlines = [
            ("IndiGo", "indigo"), ("Air India", "air india"), ("Vistara", "vistara"),
            ("Akasa Air", "akasa"), ("SpiceJet", "spicejet"), ("Air India Express", "air india express"),
        ]
        if Classifier.has("boarding pass", in: plain),
           let airline = airlines.first(where: { Classifier.has($0.1, in: flat) }) {
            let flight = match(#"\b([A-Z]{3})\s+to\s+([A-Z]{3})\b"#, in: head) != nil ? airportRoute(in: head) : nil
            return Known(category: .ticket, title: join(airline.0 + " boarding pass", flight),
                         undated: false, amount: nil, date: nil)
        }
        let utilities = [
            ("MSEDCL", ["msedcl", "maharashtra state electricity"]), ("Tata Power", ["tata power"]),
            ("Adani Electricity", ["adani electricity"]), ("BESCOM", ["bescom"]),
            ("BSES", ["bses"]), ("TNEB", ["tneb", "tangedco"]),
        ]
        if let utility = utilities.first(where: { $0.1.contains(where: leads) }),
           Classifier.has("electricity", in: plain), Classifier.has("units", in: plain) {
            let month = match(#"(?i)for the month of\s+([A-Z]{3})"#, in: head)?.capitalized
            return Known(category: .invoice, title: join(utility.0 + " electricity bill", month),
                         undated: false, amount: nil, date: nil)
        }
        let carriers: [(name: String, word: String)] = [
            ("Airtel", "airtel"), ("Jio", "jio"), ("Vodafone Idea", "vodafone idea"), ("BSNL", "bsnl"),
        ]
        if let carrier = carriers.first(where: { leads($0.word) }),
           Classifier.has("postpaid", in: plain) || Classifier.has("bill", in: plain) {
            var title = carrier.name
            title += " "
            title += Classifier.has("broadband", in: plain) ? "broadband" : "postpaid"
            title += " bill"
            return Known(category: .invoice, title: title, undated: false, amount: nil, date: nil)
        }
        return nil
    }

    /// The date on a line that starts with one of `labels` — "bill date",
    /// "invoice date", "date of issue" — with the year corrected when the
    /// document's other dates say otherwise. Evidence: static
    /// KnownDocuments.labelledDate(in:labels:) 0x10049cb64 (3788 bytes).
    /// - `text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }` (the
    ///   merged key-path split specialization 0x1004983c0: maxSplits Int.max,
    ///   omittingEmptySubsequences true, the `Character.isNewline` switch
    ///   0x1004983dc-0x1004984bc; `_createNewBuffer` 0x10049ce2c and
    ///   `String._fromSubstring` 0x10049ce40); an empty text goes straight to
    ///   nil (0x10049cec0). Labels outer, lines inner (the label index
    ///   0x10049cf20, the line index 0x10049cfa4).
    /// - per line `line.lowercased()` (0x10049cff8) and
    ///   `trimmingCharacters(in: .whitespaces)` (0x10049d018/0x10049d038), then
    ///   `lowered.hasPrefix(label)` (0x10049d080 — the label is the prefix
    ///   argument in x0/x1 and the lowered line `self` in x2/x3, the ABI the
    ///   original isGST and the CI-compiled candidates agree on); a miss goes
    ///   to the next line (0x10049d090).
    /// - `let now = Date.now` (0x10049d09c); `TextClues.dates(in: line, now:,
    ///   first: true)` (0x10049d0b0) — an empty result continues with the next
    ///   line (0x10049d2c4: `now` destroyed, `.none` stored and re-read at
    ///   0x10049d8e8-0x10049d914, back to 0x10049cfa4).
    /// - `hits[0]` is copied out first (0x10049d0c0-0x10049d110: the base
    ///   address as the 0x20 header rounded up to the element alignment,
    ///   initializeWithCopy then initializeWithTake) and kept for the return
    ///   paths (no enum tag anywhere: an index, not `first`).
    /// - `var found: [Date] = []` (0x10049d3b8); `for piece in line.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)` (the key-path split inlined, 0x10049d1b0-0x10049d228) with `piece.lowercased()` (0x10049d3f8), over the outlined 36-word array at 0x100747f78 (`mov w27, #0x24`, the first element loaded from 0x100747f98): "fällig am", "fällig bis", "zahlbar bis", "zahlungsziel", "échéance", "à payer avant le", "à payer avant", "date limite de paiement", "vencimiento", "pagar antes del", "fecha de vencimiento", "scadenza", "da pagare entro il", "da pagare entro", "data di scadenza", "vencimento", "pagar até", "data de vencimento", "vervaldatum", "te betalen voor", "uiterste betaaldatum", "お支払期限", "支払期限", "お支払い期限", "付款期限", "缴费期限", "到期日", "납부기한", "납부 기한", "оплатить до", "срок оплаты", "تاريخ الاستحقاق", "son ödeme tarihi", "son ödeme", "jatuh tempo", "batas pembayaran".
    /// - `guard let range = loweredPiece.range(of: word)` (0x10049d470, the
    ///   specialization of StringProtocol.range(of:options:range:locale:); a
    ///   miss is the next word 0x10049d4ac), `String(loweredPiece[range.upperBound...].prefix(40))`
    ///   (subscript 0x10049d4fc, `index(_:offsetBy:limitedBy:)` with
    ///   `mov w1, #0x28` 0x10049d534, `_fromSubstring` 0x10049d590) and
    ///   `TextClues.dates(in: head, now:, first: true)` (0x10049d5b4); an empty
    ///   result breaks out to the next piece (0x10049d5c8 → 0x10049d3c0), else
    ///   `for date in dates { found.append(date) }` (0x10049d604-0x10049d654).
    /// - `Calendar.current` once (0x10049d6ac). When `found` holds a date in
    ///   the same day as the first hit (`isDate(_:inSameDayAs:)` 0x10049d6e8:
    ///   `found[k]` the receiver, the first hit the argument) the answer is
    ///   `TextClues.dates(in: line, now:, first: false)` (0x10049d768) — the
    ///   first one with no same-day date in `found` (`isDate` 0x10049d7cc:
    ///   `found[j]` against the candidate; a match goes on to the next
    ///   candidate 0x10049d7e8, no match returns it 0x10049d85c), else the
    ///   first hit again (0x10049d80c); otherwise the first hit (0x10049d6fc).
    /// - the labels exhausted return nil (0x10049d9c8).
    static func labelledDate(in text: String, labels: [String]) -> Date? {
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }
        for label in labels {
            for line in lines {
                let lowered = line.lowercased().trimmingCharacters(in: .whitespaces)
                guard lowered.hasPrefix(label) else { continue }
                let now = Date.now
                let hits = TextClues.dates(in: line, now: now, first: true)
                guard !hits.isEmpty else { continue }
                let first = hits[0]
                var found: [Date] = []
                for piece in line.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
                    let loweredPiece = piece.lowercased()
                    for word in ["fällig am", "fällig bis", "zahlbar bis", "zahlungsziel", "échéance", "à payer avant le", "à payer avant", "date limite de paiement", "vencimiento", "pagar antes del", "fecha de vencimiento", "scadenza", "da pagare entro il", "da pagare entro", "data di scadenza", "vencimento", "pagar até", "data de vencimento", "vervaldatum", "te betalen voor", "uiterste betaaldatum", "お支払期限", "支払期限", "お支払い期限", "付款期限", "缴费期限", "到期日", "납부기한", "납부 기한", "оплатить до", "срок оплаты", "تاريخ الاستحقاق", "son ödeme tarihi", "son ödeme", "jatuh tempo", "batas pembayaran"] {
                        guard let range = loweredPiece.range(of: word) else { continue }
                        let head = String(loweredPiece[range.upperBound...].prefix(40))
                        let dates = TextClues.dates(in: head, now: now, first: true)
                        if dates.isEmpty { break }
                        for date in dates { found.append(date) }
                    }
                }
                if found.contains(where: { Calendar.current.isDate($0, inSameDayAs: first) }) {
                    return TextClues.dates(in: line, now: now, first: false)
                        .first(where: { date in !found.contains(where: { Calendar.current.isDate($0, inSameDayAs: date) }) }) ?? first
                }
                return first
            }
        }
        return nil
    }

    /// Whether the text says the money was already paid. Evidence: function
    /// signature specialization <Arg[1] = Dead> of isPaid(String) 0x10049e194
    /// (664 bytes) — the same inlined loop as isDue (0x10049e42c) and isGST
    /// (0x10049f570), each over its own word list.
    /// - the 15-word literal at 0x1007382a8 (`_swift_arrayDestroy(_, 15)`):
    ///   "paid by", "paid via", "paid with", "paid using", "amount paid",
    ///   "total paid", "payment received", "received with thanks", "thank you
    ///   for shopping", "has been delivered", "payment successful", "paid",
    ///   "card ending", "upi ref", "cash memo" (the five long ones are large
    ///   strings: bridge pointer → 32-byte immortal header, bytes at +32).
    /// - per word: `word.unicodeScalars.first` (0x10049e218); the tag byte
    ///   (bits 32–39) of `Unicode.Scalar?` is 1 for `.none`. `.none`, or a
    ///   scalar outside the spaceless scripts, takes the padded probe
    ///   `text.contains(" " + word + " ")` (" " 0xe1, append 0x10049e27c /
    ///   0x10049e28c, contains 0x10049e2b8 with `text` in the context register).
    /// - spaceless scripts — SLP-vectorized range checks over the scalar
    ///   (`dup v0.4s, w0; add v0, v0, v2; cmhi v0, v1, v0; umaxv`, constants
    ///   0x100617b20/b30): 0x3040..<0x3100 (Hiragana + Katakana), 0x3400..<0xa000
    ///   (CJK Extension A through CJK Unified), 0xac00..<0xd7b0 (Hangul
    ///   syllables), 0xf900..<0xfb00 (CJK compatibility), then the scalar
    ///   compares `& 0xffffff00 == 0x1100` (Hangul Jamo) and `& 0xffffff80 ==
    ///   0xe00` (Thai) → `text.contains(word)` (0x10049e3a4).
    /// - after a padded miss: `first.value` in 0x620...0x64a (Arabic,
    ///   `sub w8, w0, #0x620; cmp w8, #0x2b`), `!word.hasPrefix("ال")` ("ال" =
    ///   D8 A7 D9 84, 0x10049f6e0 in isGST's copy / 0x10049e304 here) and
    ///   `text.contains(" ال" + word + " ")` (0x84d9a7d820, count 5, then the
    ///   " " append 0x10049e340 — the trailing space found by the codegen diff).
    static func isPaid(_ text: String) -> Bool {
        let words = ["paid by", "paid via", "paid with", "paid using", "amount paid", "total paid",
                     "payment received", "received with thanks", "thank you for shopping",
                     "has been delivered", "payment successful", "paid", "card ending", "upi ref", "cash memo"]
        for word in words {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var surrounded = " "
                surrounded += word
                surrounded += " "
                if text.contains(surrounded) { return true }
                if let first = word.unicodeScalars.first, case 0x620..<0x64B = first.value,
                   !word.hasPrefix("ال") {
                    var arabic = " ال"
                    arabic += word
                    arabic += " "
                    if text.contains(arabic) { return true }
                }
            }
        }
        return false
    }

    /// Whether the text asks for money by a date: the inlined loop of isPaid
    /// over the 7-word literal at 0x100738218. Evidence: isDue(String)
    /// 0x10049e42c (664 bytes, the same SIMD constants 0x100617b20/b30, the
    /// same `first` / padded / Arabic-suffix shape).
    static func isDue(_ text: String) -> Bool {
        let words = ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"]
        for word in words {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var surrounded = " "
                surrounded += word
                surrounded += " "
                if text.contains(surrounded) { return true }
                if let first = word.unicodeScalars.first, case 0x620..<0x64B = first.value,
                   !word.hasPrefix("ال") {
                    var arabic = " ال"
                    arabic += word
                    arabic += " "
                    if text.contains(arabic) { return true }
                }
            }
        }
        return false
    }

    /// The value a line carries after one of `labels`, if a line starts with
    /// one of them (case-insensitively, allowing spaces, slashes and non-ASCII
    /// marks before the label). Evidence: function signature specialization
    /// <Arg[2] = Dead> of value(in:after:) 0x10049e6c4 (2396 bytes); the
    /// macOS-26 codegen of this shape (run 52699137533, codegen/kd_unit.swift)
    /// reproduces the block order, the `asciiValue` inlines and the two
    /// `csel x8, x8, x9, eq` count tests.
    /// - `text.split(whereSeparator: \.isNewline)` (merged split 0x1004983c0 —
    ///   an implicit keypath closure `<Swift.Character,Swift.Bool>` in this
    ///   function, maxSplits .max, omitting true) `.map { String($0) }`
    ///   (0x10049e7a0-0x10049e840); no lines → nil (0x10049e84c-0x10049e86c).
    /// - per line `lines[i].lowercased()` (0x10049e904), per label
    ///   `lowered.range(of: label)` (0x10049e9ec; range and locale nil, a nil
    ///   range → next label 0x10049ea1c); `before = lowered[..<range.lowerBound]`
    ///   (`Range<Index>` subscript 0x10049ea30: startIndex 0xF, the lower bound,
    ///   the lowered string); `marked = before.contains { $0.asciiValue == nil }`
    ///   (the first walk 0x10049ea5c-0x10049eb98 hands over at the first
    ///   non-ASCII character) `&& before.allSatisfy { $0.asciiValue == nil ||
    ///   $0 == " " || $0 == "/" }` (the second walk from the start
    ///   0x10049ebdc-0x10049ed74; the `Character.asciiValue` shape — the " ‑\r\n"
    ///   compare 0x10049eab0/0x10049ec90, `_isSingleScalar` 0x10049eb38,
    ///   `first` ≥ 0x80 0x10049eb60; an empty `before` leaves it false at
    ///   0x10049ea54); `cleaned = before.trimmingCharacters(in: .whitespaces)`
    ///   (0x10049edc4); `guard marked || cleaned.isEmpty else { continue }`
    ///   (0x10049ee2c-0x10049ee34).
    /// - `offset = lowered.distance(from: lowered.startIndex, to: range.upperBound)`
    ///   (0x10049ee40, the bound saved 0x10049ea4c) and
    ///   `lines[i][lines[i].index(lines[i].startIndex, offsetBy: offset)...]`
    ///   (`index(_:offsetBy:)` 0x10049ee58 on the un-lowercased line, the
    ///   `PartialRangeFrom` subscript 0x10049ee64) trimmed of
    ///   `CharacterSet(charactersIn: " :.-–")` (0x10049ee90: 20 3A 2E 2D E2 80
    ///   93) and then `.whitespaces` (0x10049eee8).
    /// - `cmp x11, #0; eor w11, w23, #1; csinc w11, w11, wzr, eq; tbnz w11`
    ///   (0x10049ef18-0x10049ef24): a non-empty value returns through the shared
    ///   count test at 0x10049e960-0x10049e970 (0x10049efbc returns it); an
    ///   empty one with `marked` falls through to `i + 1 < lines.count`
    ///   (0x10049ef38), `lines[i + 1].trimmingCharacters(in: .whitespaces)`
    ///   (0x10049ef48-0x10049ef80, the element address saved at 0x10049e944)
    ///   and the same count test — returned when non-empty, otherwise the next
    ///   label; an empty one without `marked` goes to the next label directly.
    static func value(in text: String, after labels: [String]) -> String? {
        let lines = text.split(whereSeparator: \.isNewline).map { String($0) }
        guard !lines.isEmpty else { return nil }
        for i in lines.indices {
            let lowered = lines[i].lowercased()
            for label in labels {
                guard let range = lowered.range(of: label) else { continue }
                let before = lowered[..<range.lowerBound]
                let marked = before.contains { $0.asciiValue == nil } && before.allSatisfy { $0.asciiValue == nil || $0 == " " || $0 == "/" }
                let cleaned = before.trimmingCharacters(in: .whitespaces)
                guard marked || cleaned.isEmpty else { continue }
                let offset = lowered.distance(from: lowered.startIndex, to: range.upperBound)
                let value = lines[i][lines[i].index(lines[i].startIndex, offsetBy: offset)...]
                    .trimmingCharacters(in: CharacterSet(charactersIn: " :.-–"))
                    .trimmingCharacters(in: .whitespaces)
                if marked, value.isEmpty {
                    guard i + 1 < lines.count else { continue }
                    let next = lines[i + 1].trimmingCharacters(in: .whitespaces)
                    if !next.isEmpty { return next }
                    continue
                }
                if !value.isEmpty { return value }
            }
        }
        return nil
    }

    /// The company in the text: the first comma field with its "pvt ltd"
    /// ending removed, then its first five words. Evidence: company(String)
    /// 0x10049f020 (516 bytes): `text.split(separator: ",")` (separator 0x2c,
    /// Int.max, omitting true, 0x10049f060) `.first` → `String(_fromSubstring)`
    /// 0x10049f0a0, the empty case keeps `text` (retain 0x10049f0c4 → `?? text`);
    /// `replacingOccurrences(of: "(?i)\\s+(pvt\\.?|private)?\\s*(ltd\\.?|limited|llp)$",
    /// with: "", options: .regularExpression, range: nil)` (the 48-byte pattern
    /// at 0x1006d37e0, options 0x400, 0x10049f128); `split(separator: " ")`
    /// 0x10049f15c `.prefix(5)` (`min(count, 5)` 0x10049f170, ArraySlice
    /// 0x10049f4f4) `.joined(separator: " ")` 0x10049f1e8.
    static func company(_ text: String) -> String {
        let line = text.split(separator: ",").first.map(String.init) ?? text
        let cleaned = line.replacingOccurrences(of: #"(?i)\s+(pvt\.?|private)?\s*(ltd\.?|limited|llp)$"#,
                                               with: "", options: .regularExpression)
        return cleaned.split(separator: " ").prefix(5).joined(separator: " ")
    }

    /// The non-empty trimmed parts, joined with single spaces. Evidence:
    /// join(String?...) 0x10049f224 (844 bytes): a first pass that
    /// `compactMap`s `$0?.trimmingCharacters(in: .whitespaces)`
    /// (0x10049f2f4-0x10049f30c, appended via `_consumeAndCreateNew`), a second
    /// pass that drops the empty strings (count check 0x10049f408-0x10049f418,
    /// `_createNewBuffer`), then `joined(separator: " ")` (" " = 0x20 / 0xe1,
    /// 0x10049f520-0x10049f52c).
    static func join(_ parts: String?...) -> String {
        parts.compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// Whether the text carries a GST marker. Evidence: isGST(String) 0x10049f570
    /// (664 bytes), the same loop shape as isPaid 0x10049e194 and isDue
    /// 0x10049e42c (the per-word shape is documented here once).
    /// - the 6-word array at 0x1007391c8 (elements from 0x1007391e8, `mov w26,
    ///   #6`): "gst", "cgst", "sgst", "igst", "gstin" and the 22-byte literal
    ///   "goods and services tax" (0x1006d3920); destroyed at every exit
    ///   (`_swift_arrayDestroy(_, 6)` 0x10049f7b8).
    /// - per word `word.unicodeScalars.first` (0x10049f5f4); nil goes straight
    ///   to the surrounded form (0x10049f600 `b.eq` → 0x10049f63c). The unspaced-
    ///   script set is the SIMD four-range test (0xffffcfc0/0xffffcc00/
    ///   0xffff0700/0xffff5400 against 0xc0/0x6c00/0x200/0x2bb0 =
    ///   U+3040...U+30FF, U+3400...U+9FFF, U+F900...U+FAFF, U+AC00...U+D7AF)
    ///   plus two masked compares — `and #0xffffff00; cmp #0x1100` =
    ///   U+1100...U+11FF and `and #0xffffff80; cmp #0xe00` = U+0E00...U+0E7F
    ///   (0x10049f620-0x10049f638) — and such a word matches bare through
    ///   `text.contains(word)` (0x10049f63c slow path).
    /// - every other word: `var surrounded = " "` (the small string stored to
    ///   the stack slot, 0x10049f63c), `+= word` (`String.append` 0x10049f658)
    ///   and `+= " "` (0x10049f668) — two appends on one temporary, no `String.+`
    ///   call and no retain/release between them — then
    ///   `text.contains(surrounded)` (0x10049f680).
    /// - in that branch only, a second `word.unicodeScalars.first` (0x10049f6b0)
    ///   kept by `if case 0x620..<0x64B = first.value` (the macos-26 codegen of
    ///   this spelling is the original's `sub w8, w0, #0x620; cmp w8, #0x2b; b.hs`
    ///   0x10049f6c0-0x10049f6c8; a `contains`/`switch`/`>= && <` spelling emits
    ///   `cmp #42; b.hi` or two compares — probe run 52711826961), the word skipped when it `hasPrefix("ال")`
    ///   (0x10049f6e0, the small string 0x84d9a7d8), then `var arabic = " ال"`
    ///   (0x10049f6e8, 0x84d9a7d820), `+= word` (0x10049f70c), `+= " "`
    ///   (0x10049f71c) and `text.contains(arabic)` (0x10049f740).
    /// - a hit returns true (0x10049f7c4), the exhausted loop false (0x10049f7a4).
    static func isGST(_ text: String) -> Bool {
        let words = ["gst", "cgst", "sgst", "igst", "gstin", "goods and services tax"]
        for word in words {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var surrounded = " "
                surrounded += word
                surrounded += " "
                if text.contains(surrounded) { return true }
                if let first = word.unicodeScalars.first, case 0x620..<0x64B = first.value,
                   !word.hasPrefix("ال") {
                    var arabic = " ال"
                    arabic += word
                    arabic += " "
                    if text.contains(arabic) { return true }
                }
            }
        }
        return false
    }

    /// The first capture of a regular expression in the text, trimmed.
    /// Evidence: match(_:in:) 0x10049f808 (612 bytes): `try? NSRegularExpression(pattern:
    /// options: [])` (allocWithZone 0x10049f878, init 0x10049f89c, the throw path
    /// releases the error 0x10049f8a8 → nil), `firstMatch(in: text, options: [],
    /// range: NSRange(text.startIndex..., in: text))` (`_NSRange.init(_:in:)`
    /// 0x10049f964 with the PartialRangeFrom witness, firstMatch 0x10049f97c,
    /// nil → nil 0x10049f9dc), `Range(match.range(at: match.numberOfRanges > 1 ? 1
    /// : 0), in: text)` (`numberOfRanges` 0x10049f99c, `cset w2, gt` 0x10049f9a4,
    /// `rangeAtIndex:` 0x10049f9ac), `String(text[range])` (0x10049f9f0 +
    /// `_fromSubstring`) `.trimmingCharacters(in: .whitespaces)` (0x10049fa2c).
    static func match(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: text) else { return nil }
        return String(text[range]).trimmingCharacters(in: .whitespaces)
    }

    /// A person's name in the text, if one is addressed. Evidence: function
    /// signature specialization <Arg[1] = Dead> of person(String?) 0x10049fa6c
    /// (1328 bytes): `guard let text` (0x10049fa90); `words = text.split(separator:
    /// " ").map { String($0) }` (0x10049fab8, `_fromSubstring` loop 0x10049fb00).
    /// - one word: `(2...5).contains(word.count)` (`sub x8, x0, #2; cmp x8, #3;
    ///   b.hi` 0x10049fba8), `Classifier.joinsWords(word)` (0x10049fbbc), and
    ///   every Character `isLetter` — the Iterator loop 0x10049fbe8-0x10049fc04
    ///   with only `Character.isLetter` 0x10049fbf4, no "." compare; a
    ///   non-letter falls through to the count test 0x10049fc18 → nil
    ///   (0x10049fd30); the word itself is returned as is (0x10049ff84 → the
    ///   retained (count, object) pair).
    /// - two to four words (`cmp x27, #2; b.lo`, `cmp x27, #5; b.hs`
    ///   0x10049fc18-0x10049fc24), each only letters and "." (the loop
    ///   0x10049fc5c-0x10049fd10, else nil), then `prefix(1).uppercased() +
    ///   dropFirst().lowercased()` per word (0x10049fde0-0x10049fea8) and
    ///   `joined(separator: " ")` (0x10049ff70).
    static func person(_ text: String?) -> String? {
        guard let text else { return nil }
        let words = text.split(separator: " ").map { String($0) }
        if words.count == 1 {
            let word = words[0]
            guard (2...5).contains(word.count), Classifier.joinsWords(word),
                  word.allSatisfy(\.isLetter) else { return nil }
            return word
        }
        guard (2..<5).contains(words.count),
              words.allSatisfy({ $0.allSatisfy { $0.isLetter || $0 == "." } }) else { return nil }
        return words.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }

    /// The train a ticket is for, like "Rajdhani Express": the value after the
    /// train-name labels, reduced to its letters and capitalised. Evidence:
    /// function signature specialization <Arg[1] = Dead> of trainName(in:)
    /// 0x10049ff9c (1092 bytes): `value(in: text, after: [...])` (0x1004a0008,
    /// the 4-word literal at 0x100739188: "train no./name", "train no. / name"
    /// (large, 0x1006d3900), "train name", "train no/name"; nil → nil
    /// 0x1004a0158); `split(omittingEmptySubsequences: true, whereSeparator: {
    /// !$0.isLetter && $0 != " " })` (the specialized split 0x100497fe4,
    /// closure #1: `Character.isLetter` 0x1004980c0 → false, "==" 0x1004980f0
    /// → false, else separator) `.joined(separator: " ")` (0x1004a0068);
    /// `split(separator: " ").map { String($0) }` (0x1004a0094, `_fromSubstring`
    /// 0x1004a00dc); `guard !words.isEmpty, words.count < 4` (0x1004a014c /
    /// 0x1004a0178, else nil 0x1004a0334); `prefix(1).uppercased() +
    /// dropFirst().lowercased()` per word (0x1004a0244-0x1004a02c8) and
    /// `joined(separator: " ")` (0x1004a03a4).
    static func trainName(in text: String) -> String? {
        guard let line = value(in: text, after: ["train no./name", "train no. / name", "train name", "train no/name"]) else { return nil }
        let cleaned = line.split(omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter && $0 != " " }).joined(separator: " ")
        let words = cleaned.split(separator: " ").map { String($0) }
        guard !words.isEmpty, words.count < 4 else { return nil }
        return words.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }

    /// The station a ticket names: the descriptive words, or the codes when
    /// the words are nothing but codes — "Ndls Bct" for "NDLS BCT Junction",
    /// "New Delhi Railway" for "New Delhi Railway Station". Evidence: function
    /// signature specialization <Arg[1] = Dead> of station(String?) 0x1004a03e0
    /// (2616 bytes).
    /// - `guard let text` (0x1004a0404); `Set<String>` from the 11-word array
    ///   at 0x100739058 (`_nonEmptyArrayLiteral` 0x1004a0420, the literal
    ///   destroyed with count 11 0x1004a0438): "jn", "junction", "central",
    ///   "cantt", "terminus", "terminal", "city", "rd", "road", "stn", "station".
    /// - `text.split(separator: " ", maxSplits: Int.max, omittingEmptySubsequences:
    ///   true)` (0x1003b42a4 — separator 0x20, Int.max, true) → `.map {
    ///   String($0) }` (0x1004a0470-0x1004a0504).
    /// - `kept = words.filter { !generic.contains($0.lowercased()) && $0.allSatisfy(\.isLetter) }`
    ///   (0x1004a0544-0x1004a06f8: `lowercased` 0x1004a056c, the Set hash
    ///   lookup + `_stringCompareWithSmolCheck` 0x1004a0588-0x1004a0614, the
    ///   Iterator loop 0x1004a0648-0x1004a0668 with `Character.isLetter`
    ///   0x1004a0658, append 0x1004a06a4-0x1004a0714).
    /// - `codes = kept.filter { $0.count <= 4 && $0 == $0.uppercased() && !["NEW", "OLD"].contains($0) }`
    ///   (0x1004a0750-0x1004a0918: `count > 4` skips 0x1004a07ac,
    ///   `uppercased()` 0x1004a07c0 with the compare 0x1004a07c8-0x1004a07fc,
    ///   the "NEW"/"OLD" small-string compares 0x1004a0810-0x1004a087c and the
    ///   two-word literal destroyed 0x1004a0894 with count 2; append
    ///   0x1004a089c-0x1004a0918).
    /// - `if codes.count < names.count` (0x1004a092c: `cmp codes.count, kept.count;
    ///   b.hs` skips to the count test with `kept` untouched — the all-codes
    ///   case) `names.removeAll { codes.contains($0) }` on `kept` in place: the
    ///   stdlib shape — the phase-1 walk 0x1004a0934-0x1004a095c (a code at
    ///   `kept[i]` starts phase 2; none at all → 0x1004a0ddc, a no-op
    ///   `removeSubrange(count...)`), phase 2 0x1004a0a00-0x1004a0b1c (`kept[j]`
    ///   in `codes` → next; otherwise `swapAt(i, j)` 0x1004a0ab0-0x1004a0b08,
    ///   `i += 1`), the uniqueness check before the first mutation
    ///   (0x1004a09e0/0x1004a0acc, `_consumeAndCreateNew()` 0x1004a0b28 on a
    ///   shared buffer) and `removeSubrange(i..<count)` as
    ///   `_ArrayBufferProtocol.replaceSubrange(_:with: EmptyCollection)` 0x1004a0b60
    ///   (with `_consumeAndCreateNew(bufferIsUnique:minimumCapacity:growForAppend:)`
    ///   0x1004a0b44 for the capacity).
    /// - `count > 3` → nil (0x1004a0b78, `count - 1 > 2`, the release
    ///   0x1004a0d2c); each word `prefix(1).uppercased() + dropFirst().lowercased()`
    ///   (`index(_:offsetBy: 1, limitedBy:)` 0x1004a0bfc, subscript 0x1004a0c18,
    ///   `Substring.uppercased` 0x1004a0c44, `dropFirst` 0x1004a0c6c,
    ///   `Substring.lowercased` 0x1004a0c98, append 0x1004a0cc4) and
    ///   `joined(separator: " ")` (0x1004a0d94), returned 0x1004a0db4.
    static func station(_ text: String?) -> String? {
        guard let text else { return nil }
        let generic: Set<String> = ["jn", "junction", "central", "cantt", "terminus", "terminal", "city", "rd", "road", "stn", "station"]
        let words = text.split(separator: " ", maxSplits: .max, omittingEmptySubsequences: true).map { String($0) }
        let kept = words.filter { !generic.contains($0.lowercased()) && $0.allSatisfy(\.isLetter) }
        let codes = kept.filter { $0.count <= 4 && $0 == $0.uppercased() && !["NEW", "OLD"].contains($0) }
        var names = kept
        if codes.count < names.count {
            names.removeAll { codes.contains($0) }
        }
        guard names.count <= 3 else { return nil }
        return names.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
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

    /// The route a document names, like "Mumbai to Delhi": a line with exactly
    /// one " to " in it, each side reduced to its first three plain words.
    /// Evidence: function signature specialization <Arg[1] = Dead> of route(in:)
    /// 0x1004a1544 (1560 bytes): `text.split(whereSeparator: \.isNewline)` (merged
    /// split 0x1004a15c4); per line `line.components(separatedBy: " to ")` (" to "
    /// = 0x7420 / count 4, 0x1004a1670), `guard parts.count == 2` (`cmp x8, #2;
    /// b.ne` 0x1004a167c → next line); a loop over both parts (0x1004a1684-0x1004a16b0)
    /// that splits the part on " " (the Character compare 0x1004a177c-0x1004a17b0),
    /// keeps at most three words (`cmp x19, #3; b.hs` 0x1004a191c), and keeps a
    /// word only when every Character is a letter or a space (isLetter 0x1004a1970,
    /// "==" 0x10049a1a0); the kept words are joined, trimmed
    /// (`trimmingCharacters(in: .whitespaces)` 0x1004a1a48 and 0x1004a1ac8) and
    /// joined by `origin + " to " + destination` (append " to " 0x1004a1a84,
    /// append 0x1004a1af4). The precise word-keep nesting is OPEN.
    static func route(in text: String) -> String? {
        for line in text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
            let parts = line.components(separatedBy: " to ")
            guard parts.count == 2 else { continue }
            let origin = parts[0].split(separator: " ").prefix(3)
                .filter { $0.allSatisfy { $0.isLetter || $0 == " " } }
                .map { String($0) }.joined(separator: " ").trimmingCharacters(in: .whitespaces)
            let destination = parts[1].split(separator: " ").prefix(3)
                .filter { $0.allSatisfy { $0.isLetter || $0 == " " } }
                .map { String($0) }.joined(separator: " ").trimmingCharacters(in: .whitespaces)
            return origin + " to " + destination
        }
        return nil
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

    /// The money amount a document names, as written: the first amount on a
    /// line that carries one of the words, with "₹" put in front. Evidence:
    /// function signature specialization <Arg[1] = Dead> of sum(in:) 0x1004a1db8.
    /// - `text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }` — the merged split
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
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }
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
}
