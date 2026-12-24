import Foundation

// TidyCore/TitleBlock.swift — the title of a document: its heading, made whole

/// Reading the block of lines at the top of a document, where its title lives.
public enum TitleBlock {

    // MARK: - Words that shape a title

    /// The kinds a paper can call itself in its title block.
    public static let paperKinds: Set<String> = [
        "invoice", "receipt", "statement", "bill", "quote", "quotation", "order",
        "contract", "agreement", "policy", "report", "certificate", "notice",
        "reminder", "ticket", "booking", "pass", "licence", "license", "permit",
        "return", "form", "application", "assessment"
    ]

    /// Endings that mark a line as an organisation's name.
    public static let organisations: Set<String> = [
        "ltd", "limited", "llc", "llp", "inc", "gmbh", "plc", "ag", "bv", "sa",
        "oy", "ab", "pvt", "corp", "corporation", "company", "trust", "association",
        "authority", "council", "university", "institute", "college", "school",
        "bank", "insurance", "hospital", "clinic", "foundation", "society", "board"
    ]

    /// The kinds a document's title can be about, paper or not.
    public static let kinds: Set<String> = [
        "invoice", "receipt", "statement", "contract", "resume", "cv", "letter",
        "memo", "report", "manual", "guide", "handbook", "certificate", "form",
        "application", "notes", "plan", "proposal", "summary", "review"
    ]

    /// Words for the paper itself, which say nothing about what it holds.
    public static let papers: Set<String> = [
        "paper", "sheet", "page", "scan", "copy", "printout", "document", "doc",
        "file", "print", "letter"
    ]

    /// The formats a page can be, which don't belong in a name.
    public static let formats: Set<String> = [
        "a4", "a5", "a3", "letter", "legal", "landscape", "portrait", "pdf",
        "us-letter", "us-legal"
    ]

    /// The pattern a period prints in: "Q1 2026", "2025/26", "March 2026".
    public static let periodPattern = #"(Q[1-4]|FY ?)? ?(20[0-9]{2})(/[0-9]{2})?|([0-9]{1,2} )?(January|February|March|April|May|June|July|August|September|October|November|December) 20[0-9]{2}"#

    // MARK: - Reading the block

    /// The words of a title, lowercased, without its punctuation.
    public static func words(_ title: String) -> [String] {
        title.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map { $0.lowercased() }
    }

    /// The smaller line under a title: what it says, with the words for the
    /// paper itself taken off the end.
    public static func subtitle(_ line: String) -> String {
        var kept = line.split(whereSeparator: \.isWhitespace).map(String.init)
        while let last = kept.last, papers.contains(last.lowercased()) {
            kept.removeLast()
        }
        return kept.prefix(8).joined(separator: " ")
    }

    /// A title made whole: the heading, plus the period or the organisation it
    /// needs to be told apart from its brothers.
    public static func completed(_ title: String, _ facts: FileFacts, _ content: FileContent, category: FileCategory) -> String {
        var line = title.trimmingCharacters(in: .whitespaces)
        if line.isEmpty { line = facts.baseName }
        let printed = content.documentTitle.map { "\($0)\n" } ?? ""
        let body = printed + content.text
        // A title that already says when it's from doesn't need a period added.
        if !line.contains(where: \.isNumber),
           let spot = body.range(of: periodPattern, options: .regularExpression) {
            let period = body[spot].trimmingCharacters(in: .whitespaces)
            if !period.isEmpty, !line.lowercased().contains(period.lowercased()) {
                line += " " + period
            }
        }
        // Finance papers are told apart by who sent them.
        if category.carriesAmount, let who = content.sender, !who.isEmpty {
            let senderWords = Set(words(who))
            if !senderWords.isEmpty, senderWords.isDisjoint(with: Set(words(line))) {
                line = who + " " + line
            }
        }
        // A bare kind ("Invoice") needs the organisation that printed it.
        if paperKinds.contains(line.lowercased()) {
            for head in content.headings.prefix(6) {
                let ending = words(head).last ?? ""
                if organisations.contains(ending) {
                    let name = head.trimmingCharacters(in: .whitespaces)
                    line = "\(name) \(line)"
                    break
                }
            }
        }
        // Page formats never belong in a name.
        line = line.split(separator: " ")
            .filter { !formats.contains($0.lowercased()) }
            .joined(separator: " ")
        return line.isEmpty ? title : line
    }
}
