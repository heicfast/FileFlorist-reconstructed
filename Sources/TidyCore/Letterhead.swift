import Foundation

// TidyCore/Letterhead.swift — who sent a paper, and what to call it because of them

/// Finding the sender on a letterhead: the company at the top, the name in the
/// from line, and the heading that says what kind of paper this is.
enum Letterhead {

    // MARK: - Words that tell

    /// Endings that mark a line as a company's name.
    static let companyEnds: Set<String> = [
        "ltd", "ltd.", "limited", "llc", "llp", "inc", "inc.", "incorporated",
        "plc", "gmbh", "ag", "sa", "sas", "sarl", "bv", "nv", "oy", "ab",
        "pvt", "pte", "corp", "corp.", "corporation", "company", "co", "co.",
        "holdings", "group", "partners", "trust", "ventures"
    ]

    /// Kinds whose names are built from who sent them.
    static let namedBySender: Set<FileCategory> = [
        .invoice, .receipt, .bankStatement, .taxDocument, .ticket
    ]

    /// Words that make a line a sentence rather than a name.
    static let sentenceWords: Set<String> = [
        "the", "a", "an", "and", "or", "of", "for", "to", "from", "with", "by",
        "is", "are", "was", "were", "be", "been", "this", "that", "these", "those",
        "we", "you", "your", "our", "their", "it", "its", "at", "on", "in", "as",
        "if", "will", "can", "may", "shall", "not", "no", "all", "any", "per",
        "please", "dear", "thank", "thanks", "hello", "regards"
    ]

    /// Headings that say which world of paper this is: an invoice's, a bill's,
    /// a statement's.
    static let worldHeadings: Set<String> = [
        "invoice", "receipt", "statement", "bill", "billing", "quotation", "quote",
        "order", "confirmation", "reminder", "notice", "summary", "account",
        "subscription", "membership", "policy", "certificate", "contract",
        "assessment", "returns", "payslip", "payslips"
    ]

    /// Words that qualify a kind, worth keeping when they tell two papers apart.
    static let kindQualifiers: Set<String> = [
        "tax", "vat", "gst", "proforma", "final", "revised", "credit", "debit",
        "purchase", "sales", "monthly", "annual", "yearly", "quarterly", "duplicate",
        "original", "copy", "amended", "supplementary"
    ]

    /// The nouns a paper can be called by.
    static let kindNouns: Set<String> = [
        "invoice", "receipt", "statement", "bill", "quote", "quotation", "order",
        "notice", "reminder", "certificate", "policy", "contract", "agreement",
        "report", "return", "ticket", "booking", "reservation", "pass", "licence",
        "license", "permit", "registration", "assessment", "payslip"
    ]

    // MARK: - Finding the sender

    /// The company that sent a paper, taken from the letterhead around its words.
    static func sender(_ content: FileContent) -> String? {
        var best: (name: String, points: Int)?
        let lines = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map(String.init)
        for (place, line) in lines.prefix(12).enumerated() {
            // Headings are printed large, and large print is letterhead.
            let large = content.headings.contains { $0 == line || $0.contains(line) }
            guard let points = score(line, first: place == 0, large: large), points > 0 else { continue }
            let name = clean(line)
            guard !name.isEmpty else { continue }
            if points > (best?.points ?? 0) { best = (name, points) }
        }
        guard let best else { return nil }
        // The name as they spell it, if the paper spells it somewhere.
        return spelledAsPrinted(best.name, content.text)
    }

    /// Who the paper was sent to, from the "billed to" corner.
    static func billedTo(_ content: FileContent) -> String? {
        let heads = ["billed to", "invoice to", "sold to", "charge to", "ship to", "customer"]
        for line in content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map(String.init) {
            let lowered = line.lowercased()
            guard let head = heads.first(where: { lowered.hasPrefix($0) }) else { continue }
            let name = clean(String(line.dropFirst(head.count)))
            if name.count >= 2 { return name }
        }
        return nil
    }

    /// The heading that names what kind of paper this is, when there is one.
    static func kindHeading(_ content: FileContent) -> String? {
        for line in content.headings {
            let words = line.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
                .map { $0.lowercased() }
            guard !words.isEmpty, words.count <= 4 else { continue }
            if words.contains(where: { worldHeadings.contains($0) }) { return line }
            if words.contains(where: { kindNouns.contains($0) }) { return line }
        }
        return nil
    }

    // MARK: - Judging lines

    /// How much a line looks like a company's name; nil when it can't be one.
    /// First lines count for more, and so does large print.
    static func score(_ line: String, first: Bool, large: Bool) -> Int? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 2, trimmed.count < 60 else { return nil }
        let words = trimmed.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return nil }
        // A sentence is not a name, whatever else it has going for it.
        let opensSentence: (String) -> Bool = { word in sentenceWords.contains(word.lowercased()) }
        if words.prefix(3).filter(opensSentence).count >= 2 { return nil }
        // Addresses and web lines never name anyone.
        if trimmed.contains("@") || loweredContains(trimmed, "www.") || loweredContains(trimmed, "http") {
            return nil
        }
        var points = 0
        if first { points += 3 }
        if large { points += 2 }
        if words.count <= 4 { points += 2 }
        if trimmed == trimmed.uppercased() && trimmed.contains(where: \.isLetter) { points += 1 }
        if words.contains(where: { companyEnds.contains($0.lowercased()) }) { points += 4 }
        if words.contains(where: { $0.contains(where: \.isNumber) }) { points -= 1 }
        return points
    }

    /// A name spelled the way the paper spells it, not the way we guessed it.
    static func spelledAsPrinted(_ name: String, _ text: String) -> String {
        let printedThere: (String) -> Bool = { line in
            line.range(of: name, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
        for line in text.split(separator: "\n").map(String.init) where printedThere(line) {
            if let spot = line.range(of: name, options: [.caseInsensitive, .diacriticInsensitive]) {
                return String(line[spot])
            }
        }
        return name
    }

    /// A line turned into a name: trimmed, squashed together, and titled.
    static func clean(_ line: String) -> String {
        let squashed = line.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let titled = squashed.lowercased().split(separator: " ").map { word in
            word.prefix(1).uppercased() + word.dropFirst()
        }.joined(separator: " ")
        return titled
    }

    /// An address written in Korean or Japanese: a Korean city/province word
    /// (특별시, 광역시), a hangul word ending in 시/구/군/동/로/길, or a Japanese
    /// prefecture/city/ward/town/village/province/road/number sign.
    /// Evidence: the literal at 0x1006d3a90, loaded by isForeignAddress at
    /// 0x1004acca4-0x1004accb0 (109 bytes, flags 0x1000 — not all ASCII).
    static let asianAddressPattern = "(특별시|광역시|[가-힣]+(시|구|군|동|로|길)(\\s|$))|(都|道|府|県|市|区|町|村|省|路|号)"

    /// A street word from the languages that write it their own way: German,
    /// French, Spanish, Italian, Portuguese, Dutch, Russian, Turkish and Arabic.
    /// Evidence: the literal at 0x1006d3b00, loaded at 0x1004acd4c-0x1004acd5c.
    static let westernStreetPattern = "(?i)(straße|strasse|\\bstr\\.|\\bplatz\\b|\\bweg\\b|\\brue\\b|\\bavenue\\b|\\bboulevard\\b|\\bcalle\\b|\\bavenida\\b|\\bavda\\b|\\bvia\\b|\\bpiazza\\b|\\bcorso\\b|\\brua\\b|\\bpraça\\b|straat\\b|\\blaan\\b|\\bplein\\b|\\bул\\.|\\bпр\\.|улица|проспект|\\bcad\\.|\\bsok\\.|\\bmah\\.|caddesi|sokak|\\bjl\\.|\\bjalan\\b|شارع)"

    /// Whether a block is an address in a script the reader can't read yet.
    /// Evidence: isForeignAddress 0x1004acc34 (432 B): the Asian shape is
    /// asked first (`range(of:options:locale:)` 0x1004acd14, options 0x400 =
    /// .regularExpression, the `Locale?` passed as nil through the alloca at
    /// 0x1004acc90); a nil answer (tag 1, `cmp w20, #1; b.eq 0x1004acd4c`) goes
    /// straight to the Western street words (0x1004acda8); a match goes on to the
    /// scalars (`UnicodeScalarView.contains(where:)` 0x1004aa22c, whose closure
    /// keeps 0x3040 ≤ c < 0xA000 — `(c - 0x3040) >> 6 < 0x1bf` — and
    /// 0xAC00 ≤ c < 0xD7B0 — `(c - 0xAC00) >> 4 ≤ 0x2ba`), and answers true for
    /// one (0x1004acd44); otherwise the Western words decide (0x1004acdc0).
    static func isForeignAddress(_ block: String) -> Bool {
        if block.range(of: asianAddressPattern, options: .regularExpression, locale: nil) != nil,
           block.unicodeScalars.contains(where: { (0x3040..<0xA000).contains($0.value) || (0xAC00..<0xD7B0).contains($0.value) }) {
            return true
        }
        return block.range(of: westernStreetPattern, options: .regularExpression, locale: nil) != nil
    }

    /// How far two names sit from each other, letter by letter.
    static func distance(_ a: String, _ b: String) -> Int {
        let left = Array(a.lowercased())
        let right = Array(b.lowercased())
        guard !left.isEmpty else { return right.count }
        guard !right.isEmpty else { return left.count }
        var row = Array(0...right.count)
        for (i, x) in left.enumerated() {
            var next = [i + 1]
            for (j, y) in right.enumerated() {
                let cost = x == y ? 0 : 1
                next.append(min(next[j] + 1, row[j + 1] + 1, row[j] + cost))
            }
            row = next
        }
        return row.last ?? max(left.count, right.count)
    }

    // MARK: - Names from senders

    /// The name a paper gets from its sender and its kind: "Acme Invoice".
    static func title(sender: String, kind: String) -> String {
        let who = sender.trimmingCharacters(in: .whitespaces)
        let what = kind.trimmingCharacters(in: .whitespaces)
        if who.isEmpty { return what }
        if what.isEmpty { return who }
        return "\(who) \(what)"
    }

    /// A name with its sender put in front, for the kinds that are named by who
    /// sent them.
    static func withSender(_ name: String, _ content: FileContent, category: FileCategory) -> String {
        guard namedBySender.contains(category) else { return name }
        guard let who = sender(content) else { return name }
        let cleanWho = clean(who)
        guard cleanWho.count >= 2 else { return name }
        guard !name.lowercased().contains(cleanWho.lowercased()) else { return name }
        return "\(cleanWho) \(name)"
    }

    /// The words between a company and whoever else it shares a name with.
    /// Evidence: the literal at 0x1006d3a00, appended to the escaped candidate
    /// at 0x1004b2e8c-0x1004b2e9c (34 bytes, flags 0x1000 — the dashes are not ASCII).
    static let sharedWithPattern = "\\s+(?:to|and|for|-|–|—|x|&)\\s+"

    /// A name with the "billed to" company taken out, when the recipient would
    /// otherwise claim a name the sender owns.
    /// Evidence: withoutRecipient 0x1004b2960: `billedTo(content)` (0x1004b2a2c,
    /// nil → the name unchanged 0x1004b2fac); its words by `split(separator: " ",
    /// omittingEmptySubsequences: true)` (0x1004b2a9c, mapped through
    /// `String.init` 0x1004b2ae4) join a list that starts with the whole billed
    /// line (the stack array seeded at 0x1004b2a78); while the words are two or
    /// more (0x1004b2b78) and the last one, lowered and trimmed of punctuation
    /// (0x1004b2bc4, 0x1004b2c00), is a `companyEnds` word (the Set probe
    /// 0x1004b2c38-0x1004b2cc4), the words without it are joined by a space
    /// (`removeLast` 0x1004b2cf4, `joined(separator: " ")` 0x1004b2d48) and the
    /// joined name joins the list (0x1004b2d6c); then each listed name is asked
    /// of `name` as `NSRegularExpression.escapedPattern(for:)` (0x1004b2e4c) +
    /// `sharedWithPattern` + "\\.?(?=\\s|$)" with options 0x401
    /// (.regularExpression | .caseInsensitive, 0x1004b2f24, locale nil); a match
    /// (tag ≠ 1, 0x1004b2f68) is cut out (`replacingCharacters(in:with: "")`
    /// 0x1004b301c), trimmed of whitespace (0x1004b304c) and kept when it still
    /// has more than two characters (0x1004b30a0), else the name stands.
    static func withoutRecipient(_ name: String, _ content: FileContent) -> String {
        guard let billed = billedTo(content) else { return name }
        var candidates = [billed]
        var words = billed.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        while words.count >= 2 {
            let last = words[words.count - 1].lowercased().trimmingCharacters(in: .punctuationCharacters)
            guard companyEnds.contains(last) else { break }
            words.removeLast()
            candidates.append(words.joined(separator: " "))
        }
        for candidate in candidates {
            let pattern = NSRegularExpression.escapedPattern(for: candidate) + sharedWithPattern + "\\.?(?=\\s|$)"
            guard let shared = name.range(of: pattern, options: [.regularExpression, .caseInsensitive], locale: nil) else { continue }
            let trimmed = name.replacingCharacters(in: shared, with: "").trimmingCharacters(in: .whitespaces)
            return trimmed.count > 2 ? trimmed : name
        }
        return name
    }

    // MARK: - Inside

    /// Whether one string holds another, both lowered, for the checks above.
    static func loweredContains(_ line: String, _ mark: String) -> Bool {
        line.lowercased().contains(mark)
    }
}
