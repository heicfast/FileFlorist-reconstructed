// TidyCore/NameDetails.swift — filling a draft name out with the file's own details

import Foundation

/// The details a draft name can be filled out with.
enum NameDetails {

    /// Everyday settings that don't say where a photo was.
    static let notPlaces: Set<String> = [
        "welcome", "back", "return", "gateway", "door", "way", "guide", "introduction", "journey",
        "ready", "time", "up", "down", "home", "add", "go", "how", "subject", "reply", "sent",
        "paid", "transfer", "from", "valid"
    ]

    /// The draft, filled out with what the file itself says.
    static func completed(_ draft: String, _ facts: FileFacts, _ content: FileContent,
                                 category: FileCategory) -> String {
        // A picture that reads like a write-up is named after the draft: the
        // declared type conforms to .image (getEnumTag on facts.type then
        // conforms(to:) 0x10051ab38-0x10051ab94), the text says "min read"
        // (0x10051ac28, options 0x400), the draft says article/post/blog/story/
        // news (0x10051acd8, searched in the draft), and the plain draft, once
        // trimmed, is heard in the plain text (plain 0x10051ad1c,
        // trimmingCharacters 0x10051ad44, has 0x10051ad90) — then plain(draft) +
        // " article" is returned (append 0x10051dbd0).
        if let type = facts.type, type.conforms(to: .image),
           content.text.range(of: "(?i)\\bmin read\\b", options: .regularExpression) != nil,
           draft.range(of: "(?i)\\b(article|post|blog|story|news)\\b", options: .regularExpression) != nil,
           Classifier.has(Classifier.plain(draft).trimmingCharacters(in: .whitespaces), in: Classifier.plain(content.text)) {
            return Classifier.plain(draft) + " article"
        }
        // everything the file said, on one line for the patterns
        let said = ([content.text] + content.headings + content.imageLabels).joined(separator: " ")
        var name = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            name = logName([content.documentTitle ?? ""] + content.headings) ?? ""
        }
        // post: who it's from (or to) belongs in the name
        let post = category.carriesAmount || category == .document || category == .contract
        if post, !name.isEmpty {
            let who = content.sender ?? addressee(content)
            // none of who's own words may already be in the name, or it will say it twice
            let whoWords: [String] = (who ?? "")
                .lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
                .filter { $0.count >= 3 && !["the", "and", "for"].contains($0) }
            if let who, !who.isEmpty, !whoWords.contains(where: { name.localizedCaseInsensitiveContains($0) }) {
                name = "\(who) \(name)"
            }
        }
        // No where-word: the binary never composes "<name> at <label>" — no
        // " at " or "at " immediate pair exists anywhere in __text (a scan of
        // every mov/movk pair, January 2027), and the original's demo photo
        // is "Photo of coyote wolf.jpg" (runs 53099083810-53110483522), not
        // "Photo of coyote wolf at animal.jpg" as the rebuilt wrote until
        // it dropped this block.
        // say what it is when the name doesn't
        name = NamePatterns.apply(name, category: category, text: said)
        // a kind word reads better in the small: "Gas Bill" becomes "Gas bill"
        for kind in (NamePatterns.kindsSaid[category] ?? []).sorted(by: { $0.count > $1.count }) {
            if let range = name.range(of: kind, options: [.caseInsensitive, .diacriticInsensitive]),
               range.lowerBound != name.startIndex {
                name.replaceSubrange(range, with: lowerFirst(String(name[range])))
                break
            }
        }
        return sentenceCase(name)
    }

    /// Who a letter is addressed to, when it names a role rather than a person
    /// (addressee 0x100519300). Only a letter gets this far: a line beginning
    /// dear/to/subject/sub/respected somewhere in the text, else nothing. Of
    /// the first 8 lines (trimmed), skipping any that starts "dear", the first
    /// that opens with a role — To / The / Branch Manager … Customer Service —
    /// contributes what follows the role (group 1); when nothing follows, the
    /// next line stands in. Its first comma-free part, trimmed of whitespace
    /// and full stops, is the addressee when it reads as a name: at most four
    /// words, no digit, every word capitalised or "of"/"&", and not itself a
    /// salutation (subject/sub/dear/sir/madam/re).
    static func addressee(_ content: FileContent) -> String? {
        guard content.text.range(of: "(?im)^\\s*(dear|to|subject|sub|respected)\\b", options: .regularExpression) != nil else { return nil }
        let lines = content.text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.prefix(8)
        for (index, line) in lines.enumerated() {
            if line.lowercased().hasPrefix("dear") { continue }
            guard let roles = try? NSRegularExpression(pattern: "(?i)^(?:to,?\\s+)?(?:the\\s+)?(?:branch manager|hiring manager|hr manager|general manager|manager|principal|registrar|director|head of admissions|admissions office|customer care|customer service)\\s*,?\\s*(.*)$"),
                  let match = roles.firstMatch(in: line, options: [], range: NSRange(line.startIndex..., in: line)),
                  let range = Range(match.range(at: 1), in: line) else { continue }
            let who = String(line[range]).trimmingCharacters(in: .whitespaces.union(.punctuationCharacters))
            let named = who.isEmpty && index + 1 < lines.count ? lines[index + 1] : who
            let first = String(named.split(separator: ",").first ?? "").trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: ".")))
            let words = first.split(separator: " ")
            guard words.count <= 4, !first.contains(where: \.isNumber),
                  words.allSatisfy({ $0 == "of" || $0 == "&" || $0.first?.isUppercase == true }) else { return nil }
            if first.range(of: "(?i)^(subject|sub|dear|sir|madam|re)\\b", options: .regularExpression) != nil { return nil }
            return first
        }
        return nil
    }

    /// The name of a log file from its own lines (logName 0x100517a00): the
    /// messages of the first 20 lines stamped as log entries (a date-time,
    /// then a level, INFO … FATAL, bracketed or not, then the message); with
    /// fewer than three it is not a log. The service is the first thing that
    /// looks like one — word characters with a - _ . inside, or a d-suffixed
    /// daemon like syslogd — in the first 15 characters of any message after
    /// the first; "System log" when none.
    static func logName(_ lines: [String]) -> String? {
        let stamp = /^\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}(?::\d{2})?\S*\s+(?:\[?(?:INFO|WARN|WARNING|ERROR|DEBUG|TRACE|FATAL)\]?)\s+(.+)/
        let messages = lines.prefix(20).compactMap { $0.wholeMatch(of: stamp)?.output.1 }.map(String.init)
        guard messages.count > 2 else { return nil }
        let service = /^([A-Za-z][\w.-]*[-_.][\w.-]+|[a-z]+d)\b/
        for (index, message) in messages.enumerated() {
            if let stem = message.prefix(15).firstMatch(of: service)?.output.1, index > 0 {
                return "\(stem) log"
            }
        }
        return "System log"
    }

    /// The first character down when it heads a plain word before another plain
    /// word (lowerFirst 0x10051a084): two space-separated parts, the first
    /// word's first character up and the rest lowercase, the next word
    /// starting lowercase — "Gas bill" becomes "gas bill", "NASA budget" stays.
    static func lowerFirst(_ word: String) -> String {
        let parts = word.split(separator: " ")
        guard parts.count >= 2, let first = word.first, first.isUppercase,
              parts[0].dropFirst().allSatisfy({ $0.isLowercase }),
              let second = parts[1].first, second.isLowercase else { return word }
        return first.lowercased() + word.dropFirst()
    }

    /// Only a shouting line is touched (sentenceCase 0x100518e08): one that
    /// equals its uppercased form with more than four letters. Its long words
    /// (over three) and its small words are lowercased, short acronyms stay,
    /// and the first character goes up — "THE NASA BUDGET" → "The NASA budget".
    static func sentenceCase(_ line: String) -> String {
        guard line == line.uppercased() else { return line }
        guard line.filter(\.isLetter).count > 4 else { return line }
        let small: Set<String> = ["and", "of", "the", "for", "to", "in", "on", "by", "with", "a", "an"]
        let calmed = line.split(separator: " ").map { word in
            word.count > 3 || small.contains(word.lowercased()) ? word.lowercased() : String(word)
        }.joined(separator: " ")
        return calmed.prefix(1).uppercased() + calmed.dropFirst()
    }

    /// A diary page's plain kind (plainKind 0x10051838c). Its trimmed,
    /// non-empty lines: when any of the first three opens with "dear diary"
    /// it is one entry, "Diary entry"/"diary" (the test on line one at
    /// 0x100518710, line two at 0x1005188e0, line three at 0x100518978: a
    /// match — the range's tag byte not 1, `b.ne` to 0x100518990, where
    /// "Diary entry" and "diary" are built); otherwise a log, named by
    /// logName (kind "log", 0x100518720). When no log name comes of it, a
    /// first line of 4–40 characters, 1–5 words, opening uppercase without
    /// digits that mentions a list/notes/plan/to-do/shopping/packing/
    /// groceries/checklist, followed by three or more unbulleted lines each
    /// opening lowercase with 4–10 words, no ":" ending and no digit, makes
    /// it a poem. (The Optional's tag byte is 0 for a found range and 1 for
    /// none — a local compile of `range(of:) != nil` emits `cmp $1` with
    /// equal meaning nil — so the rebuilt's earlier `guard … allSatisfy` had
    /// the two outcomes swapped.)
    static func plainKind(_ content: FileContent) -> (name: String, kind: String)? {
        let lines = content.text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if lines.prefix(3).contains(where: { $0.range(of: "(?i)^dear diary\\b", options: .regularExpression) != nil }) {
            return ("Diary entry", "diary")
        }
        if let name = logName(lines) { return (name, "log") }
        guard let line = lines.first, (4..<41).contains(line.count), (1..<6).contains(line.split(separator: " ").count),
              let first = line.first, first.isUppercase, !line.contains(where: \.isNumber) else { return nil }
        let prose = lines.dropFirst().filter { !$0.hasPrefix("•") }
        guard line.range(of: "(?i)\\b(list|notes|plan|to-?do|shopping|packing|groceries|checklist)\\b", options: .regularExpression) != nil,
              prose.count >= 3,
              prose.allSatisfy({ $0.first?.isLowercase == true && (4..<11).contains($0.split(separator: " ").count) && !$0.hasSuffix(":") && !$0.contains(where: \.isNumber) }) else { return nil }
        return (line + " poem", "poem")
    }
}
