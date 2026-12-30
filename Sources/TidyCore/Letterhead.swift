import Foundation

// TidyCore/Letterhead.swift — who sent a paper, and what to call it because of them

/// Finding the sender on a letterhead: the company at the top, the name in the
/// from line, and the heading that says what kind of paper this is.
public enum Letterhead {

    // MARK: - Words that tell

    /// Endings that mark a line as a company's name.
    public static let companyEnds: Set<String> = [
        "ltd", "ltd.", "limited", "llc", "llp", "inc", "inc.", "incorporated",
        "plc", "gmbh", "ag", "sa", "sas", "sarl", "bv", "nv", "oy", "ab",
        "pvt", "pte", "corp", "corp.", "corporation", "company", "co", "co.",
        "holdings", "group", "partners", "trust", "ventures"
    ]

    /// Kinds whose names are built from who sent them.
    public static let namedBySender: Set<FileCategory> = [
        .invoice, .receipt, .bankStatement, .taxDocument, .ticket
    ]

    /// Words that make a line a sentence rather than a name.
    public static let sentenceWords: Set<String> = [
        "the", "a", "an", "and", "or", "of", "for", "to", "from", "with", "by",
        "is", "are", "was", "were", "be", "been", "this", "that", "these", "those",
        "we", "you", "your", "our", "their", "it", "its", "at", "on", "in", "as",
        "if", "will", "can", "may", "shall", "not", "no", "all", "any", "per",
        "please", "dear", "thank", "thanks", "hello", "regards"
    ]

    /// Headings that say which world of paper this is: an invoice's, a bill's,
    /// a statement's.
    public static let worldHeadings: Set<String> = [
        "invoice", "receipt", "statement", "bill", "billing", "quotation", "quote",
        "order", "confirmation", "reminder", "notice", "summary", "account",
        "subscription", "membership", "policy", "certificate", "contract",
        "assessment", "returns", "payslip", "payslips"
    ]

    /// Words that qualify a kind, worth keeping when they tell two papers apart.
    public static let kindQualifiers: Set<String> = [
        "tax", "vat", "gst", "proforma", "final", "revised", "credit", "debit",
        "purchase", "sales", "monthly", "annual", "yearly", "quarterly", "duplicate",
        "original", "copy", "amended", "supplementary"
    ]

    /// The nouns a paper can be called by.
    public static let kindNouns: Set<String> = [
        "invoice", "receipt", "statement", "bill", "quote", "quotation", "order",
        "notice", "reminder", "certificate", "policy", "contract", "agreement",
        "report", "return", "ticket", "booking", "reservation", "pass", "licence",
        "license", "permit", "registration", "assessment", "payslip"
    ]

    // MARK: - Finding the sender

    /// The company that sent a paper, taken from the letterhead around its words.
    public static func sender(_ content: FileContent) -> String? {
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
    public static func billedTo(_ content: FileContent) -> String? {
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
    public static func kindHeading(_ content: FileContent) -> String? {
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
    public static func score(_ line: String, first: Bool, large: Bool) -> Int? {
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
    public static func spelledAsPrinted(_ name: String, _ text: String) -> String {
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
    public static func clean(_ line: String) -> String {
        let squashed = line.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let titled = squashed.lowercased().split(separator: " ").map { word in
            word.prefix(1).uppercased() + word.dropFirst()
        }.joined(separator: " ")
        return titled
    }

    /// Whether a block is an address in a script the reader can't read yet.
    public static func isForeignAddress(_ block: String) -> Bool {
        block.unicodeScalars.contains { scalar in
            scalar.value > 0x24FF && !scalar.properties.isWhitespace
        }
    }

    /// How far two names sit from each other, letter by letter.
    public static func distance(_ a: String, _ b: String) -> Int {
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
    public static func title(sender: String, kind: String) -> String {
        let who = sender.trimmingCharacters(in: .whitespaces)
        let what = kind.trimmingCharacters(in: .whitespaces)
        if who.isEmpty { return what }
        if what.isEmpty { return who }
        return "\(who) \(what)"
    }

    /// A name with its sender put in front, for the kinds that are named by who
    /// sent them.
    public static func withSender(_ name: String, _ content: FileContent, category: FileCategory) -> String {
        guard namedBySender.contains(category) else { return name }
        guard let who = sender(content) else { return name }
        let cleanWho = clean(who)
        guard cleanWho.count >= 2 else { return name }
        guard !name.lowercased().contains(cleanWho.lowercased()) else { return name }
        return "\(cleanWho) \(name)"
    }

    /// A name with the "billed to" company taken out, when the recipient would
    /// otherwise claim a name the sender owns.
    public static func withoutRecipient(_ name: String, _ content: FileContent) -> String {
        guard let recipient = billedTo(content)?.lowercased(), recipient.count >= 2 else { return name }
        let kept = name.split(separator: " ").filter { word in
            !recipient.contains(word.lowercased())
        }
        let trimmed = kept.joined(separator: " ").trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? name : trimmed
    }

    // MARK: - Inside

    /// Whether one string holds another, both lowered, for the checks above.
    static func loweredContains(_ line: String, _ mark: String) -> Bool {
        line.lowercased().contains(mark)
    }
}
