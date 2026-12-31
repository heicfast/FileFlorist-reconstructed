import Accelerate
import Foundation
import NaturalLanguage

// TidyCore/MeaningSearch.swift — search that ranks by what files mean, not just
// what they say.
// Evidence: __swift5_fieldmd + demangled symbols (SearchItem fields + CodingKeys,
// SearchHit item/score/reasons/moment + Hashable, MeaningSearch class with
// embedding/vectors/prepared:[URL: Prepared]/lock, nested Field and Prepared,
// meaning/prepare/prepared/classic/rank/vector API; the static helpers stem,
// unit, passes, signature(of:), description(of:), tokens, fields(of:), find and
// Field.has are the specializations 0x1004be4f8-0x1004c0e74).

/// One file, flattened into everything search needs to know about it.
public struct SearchItem: Codable, Equatable, Hashable, Sendable {
    public var id: URL
    public var summary: String
    public var category: FileCategory?
    public var date: Date
    public var folder: String
    public var labels: [String]
    public var faces: Int
    public var largestFace: Double
    public var text: String
    public var tags: [String]
    public var modified: Date
    public var size: Int64
    public var vector: [Float]?
    public var spoken: [SpokenPiece]?
    public var upcoming: String
    /// The file's name without its extension. Evidence: TidyCore.SearchItem.name.getter
    /// 0x1004b78d8 — URL.deletingPathExtension() then lastPathComponent.
    public var name: String { id.deletingPathExtension().lastPathComponent }

    /// The binary's signature (SearchItem.init 0x1004b7740): thirteen
    /// parameters, `url:` first — the property is `id` — and no vector or
    /// spoken parameters (SearchIndex.read sets `spoken` afterwards, the
    /// vectors come from the store).
    public init(url: URL, summary: String, category: FileCategory?, date: Date,
                folder: String, labels: [String], faces: Int, largestFace: Double,
                text: String, tags: [String], modified: Date, size: Int64,
                upcoming: String = "") {
        self.id = url
        self.summary = summary
        self.category = category
        self.date = date
        self.folder = folder
        self.labels = labels
        self.faces = faces
        self.largestFace = largestFace
        self.text = text
        self.tags = tags
        self.modified = modified
        self.size = size
        self.vector = nil
        self.spoken = nil
        self.upcoming = upcoming
    }
}

/// One file a search matched, and how well.
public struct SearchHit: Equatable, Hashable, Identifiable, Sendable {
    public var item: SearchItem
    public var score: Double
    public var reasons: [String]
    public var moment: Double?

    init(item: SearchItem, score: Double, reasons: [String], moment: Double? = nil) {
        self.item = item
        self.score = score
        self.reasons = reasons
        self.moment = moment
    }

    public var id: URL { item.id }
}

/// Ranking by meaning: word vectors, field weights, and the classic word matches.
public final class MeaningSearch: @unchecked Sendable {
    let embedding: NLEmbedding?
    var vectors: [String: [Double]]
    var prepared: [URL: Prepared]
    let lock = NSLock()

    /// Evidence: init 0x1004b8f18 — NLEmbedding.sentenceEmbedding(for: .english),
    /// two empty dictionary literals and NSLock() (the lock's default initializer,
    /// stored before the body runs).
    public init() {
        self.embedding = NLEmbedding.sentenceEmbedding(for: .english)
        self.vectors = [:]
        self.prepared = [:]
    }

    /// One field of an item that can be searched, with its weight and words.
    struct Field {
        let name: String
        let weight: Double
        let words: Set<String>
        let ordered: [String]

        /// Whether a word is in a field: exactly, or as the start of a longer word
        /// once it has four letters.
        /// Evidence: Field.has 0x1004c0d60 — Set.contains (0x1004c0d84); count >= 4
        /// (0x1004c0da0); a binary search for the first ordered word that is not
        /// below the word (0x1004c0dcc-0x1004c0e04, (low + high) / 2 with overflow
        /// traps, `_stringCompareWithSmolCheck` expecting less); hasPrefix at the
        /// found place (0x1004c0e4c), false at the end.
        func has(_ word: String) -> Bool {
            if words.contains(word) { return true }
            guard word.count >= 4 else { return false }
            var low = 0
            var high = ordered.count
            while low < high {
                let mid = (low + high) / 2
                if ordered[mid] < word { low = mid + 1 } else { high = mid }
            }
            return low < ordered.count && ordered[low].hasPrefix(word)
        }
    }

    /// An item's searchable parts, gathered for ranking.
    struct Prepared {
        let signature: Int
        let fields: [Field]
        let unit: [Float]?
    }

    // MARK: - Vectors

    /// The vector of what an item means, from its own words.
    /// Evidence: meaning(of:) 0x1004b8f90 — description(of: item) through
    /// vector(for:remember: false), each Double narrowed to Float (fcvt s0, d8).
    public func meaning(of item: SearchItem) -> [Float]? {
        vector(for: Self.description(of: item), remember: false)?.map { Float($0) }
    }

    /// Gather every item's parts, once, before ranking.
    /// Evidence: prepare 0x1004b90a0 — prepared(item) for every element, result dropped.
    public func prepare(_ items: [SearchItem]) {
        for item in items {
            _ = prepared(item)
        }
    }

    /// One item's gathered parts, kept while its signature holds.
    /// Evidence: prepared 0x1004b6714 — signature(of:) first; lock.lock(), the
    /// dictionary find (0x1004b6770), a held entry returned when its signature
    /// word equals this one (0x1004b67c0), lock.unlock(); otherwise the stored
    /// vector (field offset entry 12, 0x1004b67e0) or meaning(of:) goes through
    /// unit (0x1004b681c), fields(of:) is built, and under a second lock the
    /// entry is stored (dictionary setValue 0x1004b6894).
    func prepared(_ item: SearchItem) -> Prepared {
        let signature = Self.signature(of: item)
        lock.lock()
        if let held = prepared[item.id], held.signature == signature {
            lock.unlock()
            return held
        }
        lock.unlock()
        let own: [Float]? = item.vector ?? meaning(of: item)
        let made = Prepared(signature: signature, fields: Self.fields(of: item),
                            unit: own.map(Self.unit))
        lock.lock()
        prepared[item.id] = made
        lock.unlock()
        return made
    }

    /// The classic pass: word matches only, no vectors.
    /// Evidence: classic 0x1004bb978 — text.lowercased() split on " " (0x1004bba14,
    /// maxSplits Int.max, omitting empty) into Strings; per item, lastPathComponent
    /// lowercased (0x1004bbc74-0x1004bbc7c) and `contains` against every asked word
    /// (StringProtocol.contains 0x1004bbcc0): a hit is score 2 with reasons
    /// ["Name matches"] (0x1004bbcdc-0x1004bbd3c); otherwise contentMatches.contains
    /// (0x1004bbdd4) gives score 1 with ["In the text"] (0x1004bbde8); moment nil;
    /// sorted by score (closure #3, 0x1004b623c) and prefix(limit).
    public func classic(_ items: [SearchItem], for text: String,
                        contentMatches: Set<URL>, limit: Int) -> [SearchHit] {
        let asked = text.lowercased()
            .split(separator: " ", maxSplits: .max, omittingEmptySubsequences: true)
            .map(String.init)
            .filter { !$0.isEmpty }
        var hits: [SearchHit] = []
        for item in items {
            let name = item.id.lastPathComponent.lowercased()
            if asked.contains(where: { name.contains($0) }) {
                hits.append(SearchHit(item: item, score: 2, reasons: ["Name matches"]))
            } else if contentMatches.contains(item.id) {
                hits.append(SearchHit(item: item, score: 1, reasons: ["In the text"]))
            }
        }
        return Array(hits.sorted { $0.score > $1.score }.prefix(limit))
    }

    /// Rank items for a query: the filters first, then loose words, then every
    /// asked word, the vectors and the file's age.
    /// Evidence: rank 0x1004b911c (10,084 bytes) —
    /// - SearchQuery.isEmpty (0x1004b9320) answers [] (0x1004bb4e8);
    /// - the query's unit vector: query.words joined by " " (0x1004b93ac) through
    ///   vector(for:remember: true) (0x1004b93c0), nil when words is empty or the
    ///   embedding has nothing; closure #1 (0x1004bb880) narrows to Float and
    ///   calls unit;
    /// - `for i in items.indices`: passes(item, query) 0x1004b95a4; nil goes to
    ///   0x1004b973c: only query.wordsCanAnswer (byte at query+0x48) continues,
    ///   every asked word must be found by find(_:in:) in the item's fields
    ///   (0x1004b97c4) or the item must be in contentMatches (0x1004b97dc), and
    ///   passes runs again on a copy with themes = [] and kinds = askedKinds
    ///   (0x1004ba9dc-0x1004baa4c);
    /// - score starts at 1 (fmov d15, #1.0 at 0x1004b980c and 0x1004b98c4); with
    ///   looseKinds non-empty the loose words are matched by find (0x1004b9664)
    ///   into (word, field) pairs; the first pair's field names the reason
    ///   ("name" 0x1004b9948 → score 3 and, when query.narrowing holds the word
    ///   (0x1004b99f8), the item goes into a set; "upcoming" 0x1004ba5cc; "text"
    ///   0x1004ba664; "picture" 0x1004ba6f8 → "Shows “word”"; "folder" 0x1004ba77c
    ///   → "In <folder>" or "Tagged “word”" when the folder is empty), every
    ///   loose reason adds 1.2 (0x1004b9aa0); with no loose match the category's
    ///   label is the reason when looseKinds holds it (0x1004b9884), else the
    ///   item is skipped (0x1004baa7c);
    /// - every asked word: found in a field → stem(word) (0x1004b9b74) is looked
    ///   for in each spoken piece's tokens through Field.has (0x1004ba3f8): a
    ///   piece gives "Says “word” at <clock(start)>" (0x1004ba50c, the first
    ///   piece's start kept as the moment 0x1004ba518-0x1004ba544), none gives
    ///   "“word” in what File Florist wrote" (0x1004ba498); not found but in
    ///   contentMatches (0x1004b9d44-0x1004ba03c) gives "“word” in the text";
    ///   each adds 1.2, an unanswered word counts (0x1004b9d44);
    /// - an unanswered word needs the vectors: vDSP_dotpr of the two units
    ///   (0x1004ba98c) at 0.72 or more (fcmp d14) adds the product and the reason
    ///   "Close in meaning" (0x1004bac98), otherwise the item is skipped;
    /// - max(0, 1 - timeIntervalSince(now) / 31,536,000) (d9 = -31,536,000) times
    ///   0.3 (d12) is added; a folder whose "/" pieces hold "Duplicated" or
    ///   "Old files" (0x1004bae44, 0x1004bae74) costs 1.5;
    /// - the reasons are deduplicated in order (0x1004baeec-0x1004bb00c) and the
    ///   hit appended (0x1004bb0c0);
    /// - afterwards, when the narrowing set is not empty (0x1004bb1bc), hits keep
    ///   only the items in it (removeAll, 0x1004bb238-0x1004bb818); then
    ///   sort by score (closure #8, 0x1004bb408) and prefix(limit).
    public func rank(_ items: [SearchItem], for query: SearchQuery,
                     contentMatches: Set<URL>, limit: Int) -> [SearchHit] {
        guard !query.isEmpty else { return [] }
        let queryUnit: [Float]? = query.words.isEmpty
            ? nil
            : vector(for: query.words.joined(separator: " "), remember: true).map { Self.unit($0.map { Float($0) }) }
        var hits: [SearchHit] = []
        var narrowed = Set<URL>()
        for item in items {
            var reasons: [String]
            if let passed = Self.passes(item, query) {
                reasons = passed
            } else {
                guard query.wordsCanAnswer else { continue }
                let held = prepared(item)
                if query.words.contains(where: { Self.find($0, in: held.fields) == nil && !contentMatches.contains(item.id) }) {
                    continue
                }
                var relaxed = query
                relaxed.themes = []
                relaxed.kinds = query.askedKinds
                guard let passed = Self.passes(item, relaxed) else { continue }
                reasons = passed
            }
            let ready = prepared(item)
            var score = 1.0
            if !query.looseKinds.isEmpty {
                let matched = query.looseWords.compactMap { word -> (String, String)? in
                    Self.find(word, in: ready.fields).map { (word, $0.0) }
                }
                if let first = matched.first {
                    switch first.1 {
                    case "name":
                        reasons.append("“\(first.0)” in its new name")
                        score = 3
                        if query.narrowing.contains(first.0) { narrowed.insert(item.id) }
                    case "upcoming":
                        reasons.append("“\(first.0)” in what File Florist wrote")
                    case "text":
                        reasons.append("“\(first.0)” in the text")
                    case "picture":
                        reasons.append("Shows “\(first.0)”")
                    case "folder":
                        reasons.append(item.folder.isEmpty ? "Tagged “\(first.0)}”" : "In \(item.folder)")
                    default:
                        reasons.append("“\(first.0)” in what File Florist wrote")
                    }
                    if first.1 != "name" { score += 1.2 }
                } else if let category = item.category, query.looseKinds.contains(category) {
                    reasons.append(category.label)
                } else {
                    continue
                }
            }
            var unanswered = 0
            var moment: Double?
            for word in query.words {
                if Self.find(word, in: ready.fields) != nil {
                    let stemmed = Self.stem(word)
                    var said: Double?
                    for piece in item.spoken ?? [] {
                        let words = Self.tokens(piece.text.lowercased())
                        if Field(name: word, weight: 1, words: words, ordered: words.sorted()).has(stemmed) {
                            said = piece.start
                            break
                        }
                    }
                    if let start = said {
                        if moment == nil { moment = start }
                        reasons.append("Says “\(word)” at \(Self.clock(start))")
                    } else {
                        reasons.append("“\(word)” in what File Florist wrote")
                    }
                } else if contentMatches.contains(item.id) {
                    reasons.append("“\(word)” in the text")
                } else {
                    unanswered += 1
                    continue
                }
                score += 1.2
            }
            if unanswered > 0 {
                if let queryUnit, let own = ready.unit, Double(vDSP.dot(queryUnit, own)) >= 0.72 {
                    reasons.append("Close in meaning")
                    score += Double(vDSP.dot(queryUnit, own))
                } else {
                    continue
                }
            }
            let recency = max(0, 1 - item.date.timeIntervalSince(.now) / 31_536_000)
            let pieces = item.folder.split(separator: "/").map(String.init)
            if pieces.contains("Duplicated") || pieces.contains("Old files") { score -= 1.5 }
            score += recency * 0.3
            var unique: [String] = []
            var seen = Set<String>()
            for reason in reasons where seen.insert(reason).inserted {
                unique.append(reason)
            }
            hits.append(SearchHit(item: item, score: score, reasons: unique, moment: moment))
        }
        if !narrowed.isEmpty {
            hits.removeAll { !narrowed.contains($0.item.id) }
        }
        hits.sort { $0.score > $1.score }
        return Array(hits.prefix(limit))
    }

    /// The vector for a phrase, remembered for next time.
    /// Evidence: vector(for:remember:) 0x1004b68e8 — lock.lock(), the dictionary
    /// find (0x1004b6948) with the lock released on a hit; otherwise
    /// embedding?.vector(for:) (0x1004b6984), stored under a second lock only
    /// when remember (tbz w25 0x1004b6990).
    func vector(for phrase: String, remember: Bool) -> [Double]? {
        lock.lock()
        if let held = vectors[phrase] {
            lock.unlock()
            return held
        }
        lock.unlock()
        guard let embedding, let vector = embedding.vector(for: phrase) else { return nil }
        if remember {
            lock.lock()
            vectors[phrase] = vector
            lock.unlock()
        }
        return vector
    }

    /// A duration said shortly: m:ss, or h:mm:ss once past an hour. Evidence:
    /// static TidyCore.MeaningSearch.clock(Double) -> String 0x1004bb974 ->
    /// specialization 0x1004c0e74: Int(seconds) (fcvtzs with the range checks,
    /// negative taken as 0), 3600 (0xe10) split, /3600 and /60 by umulh magic
    /// constants, "%d:%02d:%02d" (12-char small string) vs "%d:%02d" (7),
    /// String(format:_:) with Int CVarArg boxes.
    public static func clock(_ seconds: Double) -> String {
        let whole = max(Int(seconds), 0)
        if whole >= 3600 {
            return String(format: "%d:%02d:%02d", whole / 3600, whole / 60 % 60, whole % 60)
        }
        return String(format: "%d:%02d", whole / 60, whole % 60)
    }

    // MARK: - Static helpers

    /// A vector scaled to length one; the unchanged vector when it has no length.
    /// Evidence: unit 0x1004be7f4 — vDSP_svesq over the storage (0x1004be834),
    /// fcmp s0, #0 / b.le 0x1004be880 keeps the input (retained), otherwise
    /// 1 / fsqrt (0x1004be844-0x1004be84c) and vDSP_vsmul into a new array.
    static func unit(_ vector: [Float]) -> [Float] {
        let energy = vDSP.sumOfSquares(vector)
        guard energy > 0 else { return vector }
        return vDSP.multiply(1 / sqrt(energy), vector)
    }

    /// The plain form of a word: "ies" → "y", "es" after s/x/z/ch/sh, and a
    /// trailing "s".
    /// Evidence: stem 0x1004be4f8 — count >= 5 and hasSuffix("ies") (0x1004be540)
    /// → dropLast(3) + "y"; count > 4 and hasSuffix("es") (0x1004be5ec) with the
    /// five endings ["s", "x", "z", "ch", "sh"] (static array 0x10073afc0) tried as
    /// root.reversed().starts(with: ending.reversed()) on root = word.dropLast(2)
    /// (0x1004be6a4) → dropLast(2); count >= 4, hasSuffix("s") and not
    /// hasSuffix("ss") (0x1004beec4-0x1004bf004) → dropLast(1); else the word.
    static func stem(_ word: String) -> String {
        if word.count >= 5, word.hasSuffix("ies") {
            return String(word.dropLast(3)) + "y"
        }
        if word.count > 4, word.hasSuffix("es") {
            let root = word.dropLast(2)
            if ["s", "x", "z", "ch", "sh"].contains(where: { root.reversed().starts(with: $0.reversed()) }) {
                return String(root)
            }
        }
        if word.count >= 4, word.hasSuffix("s"), !word.hasSuffix("ss") {
            return String(word.dropLast())
        }
        return word
    }

    /// What an item is, in one line: the name with "_" and "-" as spaces, the
    /// summary, the first four labels and the kind, joined by ". ".
    /// Evidence: description(of:) 0x1004bf4a4 — deletingPathExtension().lastPathComponent
    /// with "[_-]" → " " as a regular expression (0x400, 0x1004bf58c), labels.prefix(4)
    /// joined by ", " (0x1004bf648), category?.label ?? "" (0x1004bf664-0x1004bf680),
    /// the four dropped when empty (0x1004bf6b4-0x1004bf6d8) and joined by ". "
    /// (0x1004bf7c8).
    static func description(of item: SearchItem) -> String {
        let name = item.id.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "[_-]", with: " ", options: .regularExpression)
        let labels = item.labels.prefix(4).joined(separator: ", ")
        let kind = item.category?.label ?? ""
        return [name, item.summary, labels, kind].filter { !$0.isEmpty }.joined(separator: ". ")
    }

    /// What changes when an item's gathered parts must be gathered again.
    /// Evidence: signature(of:) 0x1004bf2e8 — a Hasher fed, in order, with id,
    /// summary (offset entry 1), labels (5), folder (4), tags (9), upcoming (14),
    /// text (8), category?.rawValue (the 0x16 nil byte, rawValue otherwise,
    /// 0x1004bf414-0x1004bf460) and spoken?.count ?? -1 (0x1004bf464-0x1004bf480).
    static func signature(of item: SearchItem) -> Int {
        var hasher = Hasher()
        hasher.combine(item.id)
        hasher.combine(item.summary)
        hasher.combine(item.labels)
        hasher.combine(item.folder)
        hasher.combine(item.tags)
        hasher.combine(item.upcoming)
        hasher.combine(item.text)
        hasher.combine(item.category?.rawValue)
        hasher.combine(item.spoken?.count ?? -1)
        return hasher.finalize()
    }

    /// The words of a text, lowered by the caller, with dashes read as spaces
    /// and each word stemmed.
    /// Evidence: tokens (inlined at 0x1004bfd68 and 0x1004ba1f4) — words(text) +
    /// words(text.replacingOccurrences(of: "-", with: " ")) into a Set; words #1
    /// 0x1004bf808 is split(maxSplits: Int.max, omittingEmptySubsequences: true,
    /// whereSeparator: { !$0.isLetter && !$0.isNumber }) (0x1004b5ca0,
    /// isLetter 0x1004b5d7c / isNumber 0x1004b5d8c) mapped through stem.
    static func tokens(_ text: String) -> Set<String> {
        func words(_ text: String) -> [String] {
            text.split(maxSplits: .max, omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter && !$0.isNumber })
                .map { stem(String($0)) }
        }
        return Set(words(text) + words(text.replacingOccurrences(of: "-", with: " ")))
    }

    /// The seven fields an item is searched through, in order, with weights.
    /// Evidence: fields(of:) 0x1004bfca0 — a seven-element array literal: "name"
    /// weight 3 (0x1004bfed4) over the name's words; "upcoming" weight 3
    /// (0x1004c005c) over upcoming (offset entry 14); "picture" weight 2.5
    /// (0x1004c0244) over folder + " " + labels.joined(" "); "folder" weight 2
    /// (0x1004c0434) over summary (entry 1); "summary" weight 2 (0x1004c05b4)
    /// over text (entry 8); "text" weight 1.2 (0x1004c0730-0x1004c073c) over the
    /// spoken pieces' words joined by " " (entry 13); "tags" weight 0.9
    /// (0x1004c0994-0x1004c09a0) over tags.joined(" ") (entry 9); each through
    /// tokens(text.lowercased()) with ordered = tokens.sorted() (the Set iterator
    /// copied into an array, 0x1004bfe3c, then _stableSortImpl 0x1004bfec0).
    static func fields(of item: SearchItem) -> [Field] {
        func field(_ name: String, _ weight: Double, _ text: String) -> Field {
            let words = tokens(text.lowercased())
            return Field(name: name, weight: weight, words: words, ordered: words.sorted())
        }
        let spoken = (item.spoken ?? []).map(\.text).joined(separator: " ")
        return [
            field("name", 3, item.name),
            field("upcoming", 3, item.upcoming),
            field("picture", 2.5, item.folder + " " + item.labels.joined(separator: " ")),
            field("folder", 2, item.summary),
            field("summary", 2, item.text),
            field("text", 1.2, spoken),
            field("tags", 0.9, item.tags.joined(separator: " "))
        ]
    }

    /// The first field that holds a word, with its weight.
    /// Evidence: find 0x1004c09cc — stem first (0x1004c09f0), then per field
    /// Set.contains (the hasher seeded from the set 0x1004c0a40) and the same
    /// ordered-prefix search as Field.has (0x1004c0b30-0x1004c0bd0); the result
    /// is (field name, weight), nil after the last field (0x1004c0c4c).
    static func find(_ word: String, in fields: [Field]) -> (field: String, weight: Double)? {
        let key = stem(word)
        for field in fields where field.has(key) {
            return (field.name, field.weight)
        }
        return nil
    }

    /// Whether an item answers a query's filters, and the reasons that follow
    /// from them; nil when a filter rejects it.
    /// Evidence: passes 0x1004be8e8 —
    /// - kinds non-empty (0x1004b95f4's `cbz`): the folder's first "/" piece
    ///   (split 0x1004be9dc) names the categories whose label equals it
    ///   (FileCategory.allCases filtered through the inlined label switch,
    ///   0x1004bea9c-0x1004bec98); a nil category rejects (0x1004bf214), a
    ///   category outside query.kinds is kept only when query.kinds meets those
    ///   named categories (isDisjoint 0x1004becf4), otherwise nil;
    /// - extensions non-empty (0x1004bed20): pathExtension.lowercased() must be
    ///   in them (0x1004bed5c), else nil (0x1004bf210);
    /// - themes non-empty (0x1004bed6c): the first theme with
    ///   folder.localizedCaseInsensitiveContains(theme.folderName) (0x1004befc8,
    ///   folder names at 0x1004bedb0-0x1004bef88), or .people with
    ///   largestFace > 0.04 (d8 = 0x3fa47ae147ae147b) or faces > 0
    ///   (0x1004beff0-0x1004bf00c), or Theme.of(...) == theme (0x1004bf024);
    ///   none rejects (0x1004bf04c); the reason is "A face up close" when
    ///   largestFace > 0.06 (0x1004bf0b8), else theme.searchName;
    /// - with no themes, a category's label is the reason (0x1004bf060) — only
    ///   reached on the kinds path;
    /// - dates (offset entry 10, 0x1004bf148) holding item.date, else nil
    ///   (0x1004bf210); the reason is the date formatted .abbreviated with
    ///   .omitted time (0x1004bf19c-0x1004bf1b8).
    static func passes(_ item: SearchItem, _ query: SearchQuery) -> [String]? {
        var reasons: [String] = []
        var kindReason: String?
        if !query.kinds.isEmpty {
            guard let category = item.category else { return nil }
            let folder = String(item.folder.split(separator: "/").first ?? "")
            let named = Set(FileCategory.allCases.filter { $0.label == folder })
            if !query.kinds.contains(category), query.kinds.isDisjoint(with: named) { return nil }
            kindReason = category.label
        }
        if !query.extensions.isEmpty, !query.extensions.contains(item.id.pathExtension.lowercased()) {
            return nil
        }
        if !query.themes.isEmpty {
            guard let theme = query.themes.first(where: { theme in
                item.folder.localizedCaseInsensitiveContains(theme.folderName)
                    || (theme == .people && (item.largestFace > 0.04 || item.faces > 0))
                    || Theme.of(labels: item.labels, text: item.text, faces: item.faces,
                                largestFace: item.largestFace) == theme
            }) else { return nil }
            reasons.append(item.largestFace > 0.06 ? "A face up close" : theme.searchName)
        } else if let kindReason {
            reasons.append(kindReason)
        }
        if let dates = query.dates, !dates.contains(item.date) {
            return nil
        } else if let dates = query.dates {
            reasons.append(item.date.formatted(date: .abbreviated, time: .omitted))
        }
        return reasons
    }
}
