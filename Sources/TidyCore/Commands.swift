import Foundation

// TidyCore/Models.swift — data structures reconstructed from field metadata
// TidyCore/Rules.swift — your own filing rules, in your own words

// FileCommand: fields from field metadata
public struct FileCommand: Codable, Equatable, Sendable {
    public var files: String
    public var folder: String
}

/// A rule File Florist offers you, with why it thought of it.
public struct RuleSuggestion: Identifiable, Equatable {
    public let rule: Rule
    public let because: String

    public var id: String { rule.id.uuidString }

    public init(rule: Rule, because: String) {
        self.rule = rule
        self.because = because
    }
}

/// Reading your habits back to you as rules: words you keep teaching the same kind,
/// places you keep putting things yourself, senders whose papers keep coming back,
/// and kinds whose names you mostly leave alone.
public enum Habits {

    /// The rules your history suggests, strongest habits first.
    public static func suggestions(history: [HistoryEntry], keptNames: [FileCategory: Int],
                                   details: [URL: KeyDetails], rules: [Rule],
                                   dismissed: Set<String>, lessons: Lessons,
                                   folderFor: (FileCategory) -> String?) -> [RuleSuggestion] {
        var found: [RuleSuggestion] = []
        var power: [String: Int] = [:]
        let existing = Set(rules.map(\.text))

        func offer(_ rule: Rule, because: String, strength: Int) {
            guard !dismissed.contains(rule.text), !existing.contains(rule.text),
                  !power.keys.contains(rule.text) else { return }
            power[rule.text] = strength
            found.append(RuleSuggestion(rule: rule, because: because))
        }

        // Where each kind went, and what kind each file was, from the record of moves.
        var kindOfFile: [URL: FileCategory] = [:]
        var movesPerKind: [FileCategory: Int] = [:]
        for entry in history {
            guard let category = entry.category else { continue }
            kindOfFile[entry.from] = category
            movesPerKind[category, default: 0] += 1
        }

        // Words you have taught the same kind three times or more.
        for taught in lessons.repeated {
            guard let folder = folderFor(taught.category) ?? taught.category.folderName else { continue }
            let word = short(taught.word)
            let times = taught.times ?? 3
            offer(Rule(text: "Move files with “\(word)” to \(folder)",
                       kinds: [taught.category], words: [taught.word],
                       extensions: [], places: [], action: .moveTo, folder: folder),
                  because: "You have called files with “\(word)” \(taught.category.plural.lowercased()) \(times) times",
                  strength: times)
        }

        // Places you put things yourself, without being asked.
        for placed in lessons.placed {
            let word = short(placed.word)
            let times = movesPerKind[placed.category] ?? 1
            offer(Rule(text: "Move \(placed.category.plural.lowercased()) with “\(word)” to \(placed.folder)",
                       kinds: [placed.category], words: [placed.word],
                       extensions: [], places: [], action: .moveTo, folder: placed.folder),
                  because: "You put a file called “\(word)” in \(placed.folder) yourself",
                  strength: times)
        }

        // Senders whose papers keep coming back, each carrying an amount.
        var filesOfSender: [String: [URL]] = [:]
        for (url, detail) in details {
            guard let sender = detail.vendor, sender.count >= 3 else { continue }
            filesOfSender[sender, default: []].append(url)
        }
        for (sender, urls) in filesOfSender where urls.count >= 3 {
            let kinds = Set(urls.compactMap { kindOfFile[$0] })
            let money = !kinds.isEmpty && kinds.allSatisfy(\.carriesAmount)
            guard money, let folder = folderFor(.invoice) else { continue }
            offer(Rule(text: "Move files from \(sender) to \(folder)",
                       kinds: kinds.isEmpty ? [.invoice] : kinds, words: [sender],
                       extensions: [], places: [], action: .moveTo, folder: folder),
                  because: "\(sender) has sent you \(urls.count) papers with amounts in them",
                  strength: urls.count)
        }

        // Kinds whose names you mostly keep as they came: offer to stop renaming them.
        for (category, kept) in keptNames where kept >= 5 {
            offer(Rule(text: "Keep the names of \(category.plural.lowercased())",
                       kinds: [category], words: [], extensions: [], places: [],
                       action: .keepName, folder: ""),
                  because: "You kept \(kept) of their names exactly as they were",
                  strength: kept)
        }

        // Strongest habits first; ties broken alphabetically, so the list sits still.
        return found.sorted { left, right in
            let one = power[left.rule.text] ?? 0
            let two = power[right.rule.text] ?? 0
            if one != two { return one > two }
            return left.rule.text < right.rule.text
        }
    }

    /// A word as a rule's text shows it: the one word, trimmed and kept short.
    public static func short(_ word: String) -> String {
        var plain = word.trimmingCharacters(in: .whitespacesAndNewlines)
        if let first = plain.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation }).first {
            plain = String(first)
        }
        let letters = plain.filter { $0.isLetter }
        if !letters.isEmpty { plain = String(letters) }
        return String(plain.prefix(16))
    }
}
