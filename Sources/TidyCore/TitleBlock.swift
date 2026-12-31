import Foundation

// TidyCore/TitleBlock.swift — the title of a document: its heading, made whole

/// Reading the block of lines at the top of a document, where its title lives.
enum TitleBlock {

    // MARK: - Words that shape a title

    /// The kinds of plain paper a document can be: a manual, a menu, a guide.
    /// Evidence: the static string array at 0x10074a5f0 (10 entries), the
    /// one-time initializer 0x1005cf414.
    static let paperKinds: Set<String> = [
        "manual", "menu", "guide", "brochure", "handbook", "newsletter", "prospectus",
        "warranty", "card", "syllabus"
    ]

    /// Endings that mark a line as an organisation's name. Evidence: the
    /// static string array at 0x10074a300 (19 entries), the one-time
    /// initializer 0x1005cf714.
    static let organisations: Set<String> = [
        "college", "school", "university", "academy", "institute", "ltd", "limited",
        "inc", "llc", "llp", "bank", "hospital", "clinic", "society", "club",
        "association", "foundation", "trust", "council"
    ]

    /// The subjects a document's title can name. Evidence: the static string
    /// array at 0x10074a6b0 (45 entries), the one-time initializer 0x1005cf594.
    static let kinds: Set<String> = [
        "pitch", "deck", "review", "launch", "plan", "report", "proposal", "update", "roadmap",
        "strategy", "overview", "results", "timetable", "schedule", "list", "register", "budget",
        "tracker", "examination", "exam", "quiz", "payroll", "inventory", "agenda", "minutes",
        "summary", "forecast", "kickoff", "onboarding", "workshop", "retrospective", "recap",
        "statement", "quotation", "catalogue", "catalog", "itinerary", "planner", "seed",
        "fundraising", "wedding", "birthday", "anniversary", "project", "syllabus"
    ]

    /// Words for the paper itself, which say nothing about what it holds.
    /// Evidence: the static string array at 0x10074aa60 (6 entries), the
    /// one-time initializer 0x1005cf294.
    static let papers: Set<String> = ["pdf", "docx", "doc", "pages", "odt", "rtf"]

    /// The formats a file can be, which don't belong in a name. Evidence: the
    /// static string array at 0x10074a9a0 (10 entries), the one-time
    /// initializer 0x1005cf114.
    static let formats: Set<String> = ["pptx", "ppt", "key", "odp", "xlsx", "xls", "numbers", "ods", "csv", "tsv"]

    /// The months as a name spells them, full and short. Evidence: the static
    /// string array at 0x10074a450 (20 entries), read by the periodPattern
    /// initializer (0x1005cf8bc).
    static let months: [String] = [
        "january", "february", "march", "april", "may", "june", "july", "august",
        "september", "october", "november", "december", "jan", "feb", "mar", "apr",
        "jun", "jul", "aug", "sep"
    ]

    /// The pattern a period prints in: "March 2026", "Mar. 2026", "FY26",
    /// "Q1 2026", "2026/03". Evidence: the one-time initializer 0x1005cf894 —
    /// the literal "(?<!\\d\\s)(?<!\\d)\\b(?:(?:" (0x1006d9ea0), `months` joined
    /// by "|" (0x1005cf8f4, separator 0x7c), then the 108-byte literal at
    /// 0x1006d9ec0 (the count 0x18 + 0x54 at 0x1005cf934).
    static let periodPattern: String = {
        var pattern = "(?<!\\d\\s)(?<!\\d)\\b(?:(?:"
        pattern += months.joined(separator: "|")
        pattern += ")\\.?\\s+(?:19|20)\\d{2}|fy\\s?\\d{2}(?:[-/]\\d{2})?|q[1-4]\\s+(?:19|20)\\d{2}|(?:19|20)\\d{2}[-/]\\d{2}(?![-/.]\\d))\\b"
        return pattern
    }()

    // MARK: - Reading the block

    /// The words of a title, lowercased, without its punctuation.
    static func words(_ title: String) -> [String] {
        title.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map { $0.lowercased() }
    }

    /// "Written by …" and everything after a comma: the parts of a subtitle
    /// that say who wrote it rather than what it says. Evidence: the 15-byte
    /// small string built at 0x1005cfb70-0x1005cfb8c, subtitle's first
    /// `replacingOccurrences` (0x1005cfbcc, options 0x401).
    static let bylinePattern = "\\s+by\\s.*$|,.*$"

    /// The smaller line under a title: what it says, without its byline, its
    /// "our/your/my", or a year standing at its end. Evidence: subtitle
    /// 0x1005cfa98 (548 B): the text before the first " · " (`components(separatedBy:)`
    /// 0x1005cfb38, element 0 at 0x1005cfb44), `bylinePattern` → "" and
    /// "^(?:our|your|my)\\s+" (0x1006d9e60) → "" with 0x401 (0x1005cfbcc,
    /// 0x1005cfc3c), then "\\s+(?:19|20)\\d{2}$" (0x1006d9e80) → "" with 0x400
    /// (0x1005cfca0); its letters (`filter(\\.isLetter)` 0x1005cfd14) more than
    /// three and the text equal to its `uppercased()` (0x1005cfd64-0x1005cfdac)
    /// make it a shout: with no number in it (the `isNumber` walk 0x1005cfdc4-
    /// 0x1005cfde0) it is lowered whole (0x1005cfe74); with a number, an
    /// uppercase first character (0x1005cfe04) and a letter after it (0x1005d024c)
    /// only that character is lowered (0x1005d026c) and the rest appended
    /// unchanged (0x1005d0294-0x1005d02d4); otherwise it is returned as it is.
    static func subtitle(_ line: String) -> String {
        let cleaned = (line.components(separatedBy: " · ").first ?? "")
            .replacingOccurrences(of: bylinePattern, with: "", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "^(?:our|your|my)\\s+", with: "", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "\\s+(?:19|20)\\d{2}$", with: "", options: .regularExpression)
        let letters = cleaned.filter(\.isLetter)
        guard letters.count > 3, cleaned == cleaned.uppercased() else { return cleaned }
        if cleaned.contains(where: \.isNumber), let first = cleaned.first, first.isUppercase,
           cleaned.dropFirst().first?.isLetter == true {
            return first.lowercased() + cleaned.dropFirst()
        }
        return cleaned.lowercased()
    }

    /// A title made whole: the heading, plus the period or the organisation it
    /// needs to be told apart from its brothers.
    static func completed(_ title: String, _ facts: FileFacts, _ content: FileContent, category: FileCategory) -> String {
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
