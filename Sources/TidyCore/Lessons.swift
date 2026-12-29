import Foundation

// TidyCore/Lessons.swift — what the florist has learned from you

/// What File Florist has learned: where you put kinds, and names you changed.
public struct Lessons: Codable, Equatable, Sendable {

    public struct Placed: Codable, Equatable, Sendable {
        public let word: String
        public let category: FileCategory
        public let folder: String

        public init(word: String, category: FileCategory, folder: String) {
            self.word = word
            self.category = category
            self.folder = folder
        }
    }

    public struct Renamed: Codable, Equatable, Sendable {
        public let category: FileCategory
        public let suggested: String
        public let chosen: String

        public init(category: FileCategory, suggested: String, chosen: String) {
            self.category = category
            self.suggested = suggested
            self.chosen = chosen
        }
    }

    public struct Taught: Codable, Equatable, Sendable {
        public let word: String
        public let category: FileCategory
        public var times: Int?

        public init(word: String, category: FileCategory, times: Int? = nil) {
            self.word = word
            self.category = category
            self.times = times
        }
    }

    public var renamed: [Renamed] = []
    public var taught: [Taught] = []
    public var placed: [Placed] = []

    public init() {}

    /// What you keep calling a word's kind, when it comes back.
    var repeated: [Taught] {
        taught.filter { ($0.times ?? 0) >= 3 }
    }

    // Month names, so "March" in a name can be told from a word you taught.
    static let months: Set<String> = [
        "january", "february", "march", "april", "may", "june", "july",
        "august", "september", "october", "november", "december"
    ]

    /// You moved a proposal yourself: remember that its kind lives in that folder.
    public mutating func noteKind(of proposal: Proposal, is category: FileCategory) {
        let words = proposal.newName
            .lowercased()
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map(String.init)
        for word in words where !Self.months.contains(word) {
            taught.removeAll { $0.word == word }
        }
        for word in words where !Self.months.contains(word) {
            taught.append(Taught(word: word, category: category, times: nil))
        }
    }

    /// You put a file in a folder yourself: remember where that kind goes.
    public mutating func notePlace(of url: URL, category: FileCategory, folder: String) {
        let word = url.lastPathComponent.lowercased()
        let wordOnly = word.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation }).first.map(String.init) ?? word
        placed.removeAll { $0.word == wordOnly && $0.category == category }
        placed.append(Placed(word: wordOnly, category: category, folder: folder))
    }

    /// You changed the suggested name: note what you prefer for that kind.
    /// Evidence: noteRename 0x1004a4c78 — the comparison strips extensions:
    /// chosen and old through (x as NSString).stringByDeletingPathExtension
    /// (0x1004a4cb8-0x1004a4d1c) and equal → return (fast word compare then
    /// _stringCompareWithSmolCheck, 0x1004a4d30-0x1004a4d98); chosen against
    /// suggested likewise (0x1004a4dbc-0x1004a4e74); an empty bare chosen →
    /// return (count at 0x1004a4ec0-0x1004a4ed0). Then the matching Renamed
    /// entries (raw suggested == suggested and same category byte, 40-byte
    /// elements, the compaction loops 0x1004a4ef8-0x1004a50ec and the
    /// replaceSubrange specialization at 0x1004a4fcc) are dropped, a new one
    /// appended (0x1004a5078-0x1004a5084), and when the count before the
    /// append exceeded 199 the oldest count − 199 go (subs 0xc7 at
    /// 0x1004a5088, removeFirst at 0x1004a50b0) — a rolling 200.
    public mutating func noteRename(category: FileCategory, suggested: String, chosen: String, old: String) {
        guard (chosen as NSString).stringByDeletingPathExtension != (old as NSString).stringByDeletingPathExtension else { return }
        guard (chosen as NSString).stringByDeletingPathExtension != (suggested as NSString).stringByDeletingPathExtension else { return }
        guard !(chosen as NSString).stringByDeletingPathExtension.isEmpty else { return }
        renamed.removeAll { $0.suggested == suggested && $0.category == category }
        renamed.append(Renamed(category: category, suggested: suggested, chosen: chosen))
        if renamed.count > 199 {
            renamed.removeFirst(renamed.count - 199)
        }
    }

    public mutating func forgetKind(_ word: String) {
        taught.removeAll { $0.word == word.lowercased() }
    }

    public mutating func forgetPlace(_ word: String, folder: String) {
        placed.removeAll { $0.word == word.lowercased() && $0.folder == folder }
    }

    public mutating func forgetAll() {
        renamed = []
        taught = []
        placed = []
    }
}

