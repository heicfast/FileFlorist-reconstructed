// TidyCore/NamePatterns.swift — the words that say what a file is, per kind

import Foundation

/// How a name comes to say what the file is.
enum NamePatterns {

    /// The words that make a name a contract's. Evidence: the 19-element
    /// literal at 0x10073e0c8 (header count 0x13), made a Set at 0x10051fbe8
    /// and asked `isDisjoint(with:)` of the name's words (0x10051fc18).
    static let contractWords: Set<String> = [
        "agreement", "contract", "lease", "mou", "nda", "memorandum", "deed", "license", "licence", "terms",
        "letter", "bond", "undertaking", "affidavit", "addendum", "amendment", "policy", "offer", "appointment"
    ]

    /// The kinds whose name gets a kind word when it has none: NamePatterns.
    /// withKind is asked of the first three kinds and of a ticket (the switch
    /// at 0x10051fb44-0x10051fb68: tags below 3, tag 6).
    static let kindsSaid: [FileCategory: Set<String>] = [
        .invoice: ["invoice", "bill", "vat"],
        .receipt: ["receipt", "till"],
        .bankStatement: ["statement", "bank"],
        .ticket: ["ticket", "boarding", "pass"]
    ]

    /// The name, with a kind word added when it lacks one. Evidence: apply
    /// 0x10051f99c (1196 B) — the name lowercased (0x10051f9cc) and split on
    /// " " into a Set (0x10051f9e4, the array literal 0x10051fab0), the text
    /// cut to its first 2000 characters (0x10051fad0 `mov w0, #0x7d0`) and
    /// flattened by Classifier.plain (0x10051fb28); then by kind
    /// (0x10051fb44-0x10051fb68): an invoice, a receipt, a bank statement or a
    /// ticket goes through withKind(_:words:category:text:) (0x10051f4fc);
    /// a contract whose words share nothing with `contractWords` (0x10051fc18
    /// isDisjoint, 0x10051fc30) is "MoU " + the name when the text says
    /// "memorandum of understanding" (27 characters at 0x1006d05c0,
    /// Classifier.has 0x10051fc54, the prefix built at 0x10051fc64-0x10051fcd4),
    /// "NDA " + the name when it says "non disclosure" (built at 0x10051fc8c-
    /// 0x10051fca8, 0x10051fcb4, the prefix at 0x10051fcc8), else the name +
    /// " agreement" (0x10051fd88-0x10051fdb0); a resume whose words hold
    /// neither "resume" (0x10051fb74-0x10051fb88) nor "cv" (0x10051fb90) nor
    /// "résumé" (0x10051fce8-0x10051fd00) is "Resume " + KnownDocuments.person
    /// (of the text's first whitespace-cut piece, 0x10051fd2c-0x10051fe04),
    /// or "Resume " + the name when no person is found (0x10051fe40); every
    /// other kind, a document included, comes back as it came (0x10051fc70).
    /// The rebuilt used to add a kind word from an invented table to every
    /// kind ("Hex Description Hex Description letter", run 53123587981).
    static func apply(_ name: String, category: FileCategory, text: String) -> String {
        let words = Set(name.lowercased().split(separator: " ", omittingEmptySubsequences: true).map(String.init))
        let said = Classifier.plain(String(text.prefix(2000)))
        switch category {
        case .invoice, .receipt, .bankStatement, .ticket:
            return withKind(name, words: kindsSaid[category] ?? [], category: category, text: said)
        case .contract:
            if !contractWords.isDisjoint(with: words) { return name }
            if Classifier.has("memorandum of understanding", in: said) { return "MoU " + name }
            if Classifier.has("non disclosure", in: said) { return "NDA " + name }
            return name + " agreement"
        case .resume:
            if words.contains("resume") || words.contains("cv") || words.contains("résumé") { return name }
            let first = text.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? ""
            if let person = KnownDocuments.person(first) { return "Resume " + person }
            return "Resume " + name
        default:
            return name
        }
    }

    /// The name, with the kind word the text says added when it lacks one.
    /// Evidence: withKind 0x10051f4fc — the kind's words (the dictionary at
    /// 0x100776088, found by category at 0x10051f5a4) and the ten words at
    /// 0x10073e218 (unioned with the Set at 0x100775f98, 0x10051f564) must
    /// both be disjoint from the name's words (0x10051f5c0, 0x10051f5dc)
    /// before a word is added; the word is the kind's own noun ("bill",
    /// "receipt", "statement", 0x10051f61c-0x10051f694) or, for a ticket,
    /// the first of five words at 0x10073e2f8 whose first letter is not a
    /// capital (0x10051f6ec-0x10051f7c8), the name's first letter kept.
    static func withKind(_ name: String, words: Set<String>, category: FileCategory, text: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !words.isEmpty else { return trimmed }
        // already says what it is: leave it be
        let lowered = trimmed.lowercased()
        if words.contains(where: lowered.contains) { return trimmed }
        // otherwise the kind word the text says, longest first so full phrases win
        let said = text.lowercased()
        let kind = words.filter { said.contains($0) }.max(by: { $0.count < $1.count })
            ?? BasicNamer.kindWords[category]?.noun ?? ""
        guard !kind.isEmpty else { return trimmed }
        return trimmed.isEmpty ? kind : "\(trimmed) \(kind)"
    }
}
