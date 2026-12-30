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
    public var rule: Rule
    public var because: String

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

// TidyCore/CommandReader.swift — reading "Move all 2025 receipts to Taxes 2025"

/// Reads a sentence typed in the command bar and turns it into a filing
/// command: which files, into which folder.
public enum CommandReader {

    /// The shape of a command: "move all <files> to <folder>", either way a
    /// move can be said. Evidence: the one-time initialisation of the static
    /// (0x1003b06f4) hands Regex.init(_regexString:version: 1) the 246-byte
    /// literal at 0x1006d1030 — a regex literal, three captures.
    private static let pattern = /(?i)^\s*(?:please\s+)?(?:move|put|file|send|sort)\s+(?:all\s+(?:of\s+)?(?:the\s+|my\s+)?|every\s+|the\s+|my\s+)?(.+?)\s+(?:in)?to\s+(?:a\s+folder\s+(?:called\s+|named\s+)?|the\s+folder\s+|folder\s+)?["“]?(.+?)["”]?\s*(?:folder)?\s*[.!]?\s*$"/

    /// One command read from a sentence, or nil when the sentence isn't one.
    /// Evidence: read(_:) 0x1003b0780 — pattern.wholeMatch(in: text[...]) with
    /// try? (0x1003b0920; no match or an error → nil); the two captures become
    /// Strings trimmed of whitespace (0x1003b0a1c-0x1003b0b58); the folder is
    /// split on "/" (maxSplits Int.max, omitting 1, 0x1003b0b9c), every part made
    /// a String then through NameBuilder.sanitize (0x1003b0be8-0x1003b0bf0), "." and ".." dropped
    /// (0x1003b0c90-0x1003b0d20), joined back with "/" (0x1003b0e3c); the
    /// files phrase and that path must be non-empty (0x1003b0e58-0x1003b0e80);
    /// QueryReader.read(files, now: Date.now, calendar: Calendar.current)
    /// (0x1003b0fa4; Date.now on macOS 12+, else Date()) must not be empty
    /// (0x1003b0fd4-0x1003b1004); then FileCommand(files:path:).
    public static func read(_ text: String) -> FileCommand? {
        guard let held = try? pattern.wholeMatch(in: text[...]) else { return nil }
        let files = String(held.1).trimmingCharacters(in: .whitespaces)
        let folder = String(held.2).trimmingCharacters(in: .whitespaces)
        let path = folder.split(separator: "/", omittingEmptySubsequences: true)
            .map { NameBuilder.sanitize(String($0)) }
            .filter { $0 != "." && $0 != ".." }
            .joined(separator: "/")
        guard !files.isEmpty, !path.isEmpty else { return nil }
        let query = QueryReader.read(files, now: Date.now, calendar: Calendar.current)
        guard !query.isEmpty else { return nil }
        return FileCommand(files: files, folder: path)
    }
}
