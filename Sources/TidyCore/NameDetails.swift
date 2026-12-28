// TidyCore/NameDetails.swift — filling a draft name out with the file's own details

import Foundation

/// The details a draft name can be filled out with.
public enum NameDetails {

    /// Everyday settings that don't say where a photo was.
    public static let notPlaces: Set<String> = [
        "home", "house", "work", "school", "office", "gym", "car",
        "room", "table", "indoors", "outdoors"
    ]

    /// The draft, filled out with what the file itself says.
    public static func completed(_ draft: String, _ facts: FileFacts, _ content: FileContent,
                                 category: FileCategory) -> String {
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
        // photos: a where-word when the name has none of its own
        if category == .photo, !facts.isScreenshot, !name.isEmpty {
            let somewhere = content.imageLabels.first(where: { !notPlaces.contains($0.lowercased()) })
            if let somewhere, !name.localizedCaseInsensitiveContains(somewhere) {
                name = "\(name) at \(somewhere)"
            }
        }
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

    /// Who a letter is addressed to, if it says.
    static func addressee(_ content: FileContent) -> String? {
        // "Dear Sarah," or "To Sarah," near the top of the page
        let lines = content.text.split(whereSeparator: \.isNewline).prefix(20)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            for opener in ["Dear ", "To "] where trimmed.hasPrefix(opener) {
                let rest = trimmed.dropFirst(opener.count)
                let named = rest.prefix(while: { !$0.isPunctuation && !$0.isWhitespace })
                if !named.isEmpty { return String(named) }
            }
        }
        return nil
    }

    /// The first line that says anything.
    static func logName(_ lines: [String]) -> String? {
        lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    /// The first character down, the rest left alone.
    static func lowerFirst(_ word: String) -> String {
        guard let first = word.first else { return word }
        return first.lowercased() + String(word.dropFirst())
    }

    /// The first character up, and shouting in the rest calmed.
    static func sentenceCase(_ line: String) -> String {
        // word by word: an all-caps word is shouting, a mixed word is a name
        let words = line.split(separator: " ").map { word -> String in
            let letters = word.filter(\.isLetter)
            let shouty = letters.count >= 3 && letters.allSatisfy(\.isUppercase)
            return shouty ? word.lowercased() : String(word)
        }
        guard let head = words.first else { return "" }
        let cased = head.first.map { String($0).uppercased() + String(head.dropFirst()) } ?? head
        let rest = words.dropFirst().joined(separator: " ")
        return rest.isEmpty ? cased : cased + " " + rest
    }

    /// The file's plain kind, from its own words alone.
    static func plainKind(_ content: FileContent) -> (name: String, kind: String)? {
        // the clearest line it printed: its title, or its first heading
        guard let line = logName([content.documentTitle ?? ""] + content.headings) else { return nil }
        // the kind words across every kind, longest first
        let every = NamePatterns.kindsSaid.values.flatMap { $0 }.sorted { $0.count > $1.count }
        let lowered = line.lowercased()
        guard let kind = every.first(where: lowered.contains) else { return nil }
        return (name: line, kind: kind)
    }
}
