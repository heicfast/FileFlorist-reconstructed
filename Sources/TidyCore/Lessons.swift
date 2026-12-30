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
public     var repeated: [Taught] {
        taught.filter { ($0.times ?? 0) >= 3 }
    }

    /// The names you chose for a kind, lowercased — plainly, and again with a
    /// leading or trailing date or date range cut — so a fresh answer can be
    /// checked for merely echoing one of them (`Tidier.sharpened`).
    /// Evidence: TidyCore.Lessons.exampleTitles(for:) 0x1004a8d2c (992 B,
    /// `<Arg[1] = Exploded>` — only the `renamed` storage is read, x1): the
    /// 40-byte `Renamed` elements whose category matches are copied into a new
    /// array (0x1004a8d88-0x1004a8e5c, `ContiguousArray._createNewBuffer` of
    /// `Renamed`); per lesson 0x1004a8ebc-0x1004a90ac: `chosen.lowercased()`
    /// 0x1004a8ef8, and on that `replacingOccurrences(of:with:options:range:)`
    /// 0x1005f9e84 twice — options 0x400 (`.regularExpression`), `with: ""`,
    /// `range: nil` — with the two 67-character patterns (0x1006d3960 and
    /// 0x1006d39b0), then `lowercased()` 0x1004a8ff0; the two strings go in as
    /// one two-element array (`swift_initStackObject` 0x1004a8ee0, count 2 and
    /// capacity 4<<1, `_arrayInitWithCopy` 0x1004a9088, count + 2 0x1004a9094);
    /// `Set.init(_:)` 0x1004a90c8 on the array — or on the empty array when
    /// nothing matched (0x1004a90b4).
    func exampleTitles(for category: FileCategory) -> Set<String> {
        var titles: [String] = []
        for lesson in renamed.filter({ $0.category == category }) {
            let plain = lesson.chosen.lowercased()
            titles += [plain,
                       plain.replacingOccurrences(of: #"^(\d{4}-\d{2}(?:-\d{2})?)(?: to (?:\d{4}-\d{2}-\d{2}|\d{2}))?[ _-]+"#,
                                                 with: "", options: .regularExpression)
                           .replacingOccurrences(of: #"[ _-]+(\d{4}-\d{2}(?:-\d{2})?)(?: to (?:\d{4}-\d{2}-\d{2}|\d{2}))?$"#,
                                                 with: "", options: .regularExpression)
                           .lowercased()]
        }
        return Set(titles)
    }

    /// The newest three renamings of a kind, phrased for the model.
    /// Evidence: `Lessons.styleExamples(for:)` 0x1004a8a70 (700 B, `<Arg[1] =
    /// Exploded>`): `renamed` count 0 → the empty array (0x1004a8b98/0x1004a8cf8);
    /// the loop 0x1004a8ab0-0x1004a8b08 walks the 40-byte `Renamed` elements
    /// from the last (index −1, pointer −0x28) and copies those whose category
    /// byte (`ldurb w19, [x20, #-0x10]`) equals the argument into a new
    /// `[Renamed]`; `n = min(count, 3)` 0x1004a8b9c; per element, `StringGuts.grow`
    /// (0x1a) then `append` of "Not “" (small string, 0x1004a8c18), `suggested`
    /// (0x1004a8c40), "” but “" (0x1004a8c44-0x1004a8c5c), `chosen`
    /// (0x1004a8c6c) and "”." (0x1004a8c74).
    func styleExamples(for category: FileCategory) -> [String] {
        var matches: [Renamed] = []
        for lesson in renamed.reversed() where lesson.category == category {
            matches.append(lesson)
        }
        return matches.prefix(3).map { "Not “\($0.suggested)” but “\($0.chosen)”." }
    }

    // Month names, so "March" in a name can be told from a word you taught.
    static let months: Set<String> = [
        "january", "february", "march", "april", "may", "june", "july",
        "august", "september", "october", "november", "december"
    ]

    /// You moved a proposal yourself: remember that its kind lives in that folder.
    /// What a document calls itself: its first two lines, its sender, and the
    /// letterhead's sender, flattened. Evidence: static TidyCore.Lessons.identity(_:)
    /// 0x1004a705c (524 B): `content.text.split(omittingEmptySubsequences: true,
    /// whereSeparator: \.isNewline)` (0x1004a709c, key path 0x1004a3134),
    /// `.prefix(2).joined(separator: " ")` (0x1004a70a8-0x1004a7120), `+ " "`
    /// (0x1004a714c), `+ (content.sender ?? "")` (the 14th field, 0x1004a7164-
    /// 0x1004a7184, append 0x1004a71a8), `+ " "` (0x1004a71d8), `+ (Letterhead.sender(
    /// content) ?? "")` (0x1004a71ec-0x1004a71fc), `Classifier.plain` 0x1004a7234.
    static func identity(_ content: FileContent) -> String {
        Classifier.plain(content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)
            .prefix(2).joined(separator: " ")
            + " " + (content.sender ?? "") + " " + (Letterhead.sender(content) ?? ""))
    }

    /// Whether a taught word is said in a text — the "paid"-probe shape of
    /// KnownDocuments.isPaid (inlined twice into `kind(for:_:)`, so it lives in
    /// this file: unspaced scripts are searched bare, other words with spaces
    /// around them, Arabic words with the article dropped). Evidence: 0x1004a86ac-
    /// 0x1004a8878 (SIMD ranges from 0x100617b20/b30), `sub w8, w0, #0x620; cmp
    /// w8, #0x2a; b.hi` 0x1004a878c, `hasPrefix("ال")` 0x1004a87ac (prefix in
    /// x0/x1), the two `append`s 0x1004a8724/0x1004a8734 and 0x1004a882c/0x1004a883c.
    private static func said(_ word: String, in text: String) -> Bool {
        if let first = word.unicodeScalars.first,
           ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
           || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
           || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
            if text.contains(word) { return true }
        } else {
            var surrounded = " "
            surrounded += word
            surrounded += " "
            if text.contains(surrounded) { return true }
            if let first = word.unicodeScalars.first, case 0x620..<0x64B = first.value,
               !word.hasPrefix("ال") {
                var arabic = " ال"
                arabic += word
                arabic += " "
                if text.contains(arabic) { return true }
            }
        }
        return false
    }

    /// The kind a past lesson gives a file: the newest taught word said in its
    /// name (with its origins' site names) or in its identity. Evidence:
    /// TidyCore.Lessons.kind(for:_:) 0x1004a8438 (1592 B, `<Arg[2] = Exploded>`):
    /// `taught` count 0 → nil (0x1004a8458-0x1004a8460); `Classifier.plain(facts.baseName
    /// + " " + facts.origins.map(SiteNames.name(ofHost:)).joined(separator: " "))`
    /// (0x1004a8470-0x1004a85e4); `identity(content)` 0x1004a85f8; the loop
    /// 0x1004a8608-0x1004a8688 steps index and pointer −40 from the last `Taught`;
    /// the probe against `name` then `identity` returns `(entry.category, word)`
    /// (0x1004a8a10-0x1004a8a4c), exhausted → nil 0x1004a8a2c.
    func kind(for facts: FileFacts, _ content: FileContent) -> (category: FileCategory, because: String)? {
        guard !taught.isEmpty else { return nil }
        let name = Classifier.plain(facts.baseName + " "
            + facts.origins.map(SiteNames.name(ofHost:)).joined(separator: " "))
        let identity = Lessons.identity(content)
        for i in stride(from: taught.count - 1, through: 0, by: -1) {
            let entry = taught[i]
            let word = entry.word
            if Lessons.said(word, in: name) || Lessons.said(word, in: identity) {
                return (entry.category, word)
            }
        }
        return nil
    }

    /// The folder a past placement gives a file of this kind: the newest placed
    /// entry of the category whose word is said in its name or identity.
    /// Evidence: TidyCore.Lessons.place(for:_:category:) 0x1004a7268 (860 B,
    /// `<Arg[3] = Exploded>`): `placed` count 0 → nil (0x1004a7288-0x1004a7290); the
    /// same `name`/`identity` (0x1004a72ac-0x1004a7440); loop 0x1004a7444-0x1004a7484
    /// (last entry first, 40-byte stride); `entry.category == category` (0x1004a74bc),
    /// `Classifier.has(entry.word, in: name)` (0x1004a74dc) `|| Classifier.has(entry.word,
    /// in: identity)` (0x1004a74f4) → the entry copied out (0x1004a7568), else nil
    /// (0x1004a759c).
    func place(for facts: FileFacts, _ content: FileContent, category: FileCategory) -> Placed? {
        guard !placed.isEmpty else { return nil }
        let name = Classifier.plain(facts.baseName + " "
            + facts.origins.map(SiteNames.name(ofHost:)).joined(separator: " "))
        let identity = Lessons.identity(content)
        for i in stride(from: placed.count - 1, through: 0, by: -1) {
            let entry = placed[i]
            if entry.category == category,
               Classifier.has(entry.word, in: name) || Classifier.has(entry.word, in: identity) {
                return entry
            }
        }
        return nil
    }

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
    /// chosen and old through (x as NSString).deletingPathExtension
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
        guard (chosen as NSString).deletingPathExtension != (old as NSString).deletingPathExtension else { return }
        guard (chosen as NSString).deletingPathExtension != (suggested as NSString).deletingPathExtension else { return }
        guard !(chosen as NSString).deletingPathExtension.isEmpty else { return }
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

