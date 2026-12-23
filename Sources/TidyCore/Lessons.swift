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

    /// You kept the suggested name: note what kind of name you like for that kind.
    public mutating func noteRename(category: FileCategory, suggested: String, chosen: String, old: String) {
        guard chosen != old else { return }
        renamed.removeAll { $0.suggested == suggested && $0.category == category }
        renamed.append(Renamed(category: category, suggested: suggested, chosen: chosen))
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

public struct Renamed: Codable, Equatable {
    public var category: FileCategory
    public var suggested: String
    public var chosen: String
    public init(category: FileCategory, suggested: String, chosen: String) {
        self.category = category
        self.suggested = suggested
        self.chosen = chosen
    }
}

public struct Placed: Codable, Equatable {
    public var word: String
    public var category: FileCategory
    public var folder: String
    public init(word: String, category: FileCategory, folder: String) {
        self.word = word
        self.category = category
        self.folder = folder
    }
}

public struct Taught: Codable, Equatable {
    public var word: String
    public var category: FileCategory
    public var times: Int?
    public init(word: String, category: FileCategory, times: Int? = nil) {
        self.word = word
        self.category = category
        self.times = times
    }
}
