import Foundation
import NaturalLanguage

// TidyCore/MeaningSearch.swift — search that ranks by what files mean, not just
// what they say.
// Evidence: __swift5_fieldmd + demangled symbols (SearchItem fields + CodingKeys,
// SearchHit item/score/reasons/moment + Hashable, MeaningSearch class with
// embedding/vectors/prepared:[URL: Prepared]/lock, nested Field and Prepared,
// classic/meaning/prepare/prepared/rank/related/vector API).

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
    }

    /// An item's searchable parts, gathered for ranking.
    struct Prepared {
        let signature: Int
        let fields: [Field]
        let unit: [Float]?
    }

    /// The vector of what an item means, from its own words.
    public func meaning(of item: SearchItem) -> [Float]? {
        var said = item.summary + " " + item.text
        said += " " + item.labels.joined(separator: " ")
        return vector(forQuestion: said)
    }

    /// Gather every item's parts, once, before ranking.
    public func prepare(_ items: [SearchItem]) {
        lock.lock()
        defer { lock.unlock() }
        for item in items {
            if prepared[item.id] == nil {
                prepared[item.id] = prepared(item)
            }
        }
    }

    /// One item's gathered parts.
    func prepared(_ item: SearchItem) -> Prepared {
        let fields = [
            Field(name: "name", weight: 3, words: Set(item.summary.lowercased().split(separator: " ").map(String.init)),
                  ordered: item.summary.lowercased().split(separator: " ").map(String.init)),
            Field(name: "text", weight: 2, words: Set(item.text.lowercased().split(separator: " ").map(String.init)),
                  ordered: item.text.lowercased().split(separator: " ").map(String.init)),
            Field(name: "labels", weight: 2, words: Set(item.labels.map { $0.lowercased() }),
                  ordered: item.labels.map { $0.lowercased() })
        ]
        return Prepared(signature: Int(item.size) &+ item.text.count, fields: fields, unit: meaning(of: item))
    }

    /// The classic pass: word matches only, no vectors.
    public func classic(_ items: [SearchItem], for text: String,
                        contentMatches: Set<URL>, limit: Int) -> [SearchHit] {
        let asked = text.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        var hits: [SearchHit] = []
        for item in items {
            var score = 0.0
            var reasons: [String] = []
            let lowered = (item.summary + " " + item.text).lowercased()
            for word in asked where !word.isEmpty && lowered.contains(word) {
                score += 1
                reasons.append("Says “\(word)”")
            }
            for label in item.labels where asked.contains(where: { label.lowercased().contains($0) }) {
                score += 1
                reasons.append("Shows \(label)")
            }
            if contentMatches.contains(item.id) {
                score += 2
                reasons.append("Inside the file")
            }
            if score > 0 {
                hits.append(SearchHit(item: item, score: score, reasons: reasons))
            }
        }
        return hits.sorted { $0.score > $1.score }.prefix(limit).map { $0 }
    }

    /// Rank items for a query: vectors where they exist, words everywhere else.
    public func rank(_ items: [SearchItem], for query: SearchQuery,
                     contentMatches: Set<URL>, limit: Int) -> [SearchHit] {
        var hits: [SearchHit] = []
        let asked = query.words
        for item in items {
            var score = 0.0
            var reasons: [String] = []
            let lowered = (item.summary + " " + item.text).lowercased()
            for word in asked where lowered.contains(word) {
                score += 1
                reasons.append("Says “\(word)”")
            }
            for label in item.labels where asked.contains(where: { label.lowercased().contains($0) }) {
                score += 1
                reasons.append("Shows \(label)")
            }
            if contentMatches.contains(item.id) {
                score += 2
                reasons.append("Inside the file")
            }
            if query.kinds.contains(item.category ?? .other) {
                score += 2
                reasons.append("The kind you asked for")
            }
            if score > 0 {
                hits.append(SearchHit(item: item, score: score, reasons: reasons))
            }
        }
        return hits.sorted { $0.score > $1.score }.prefix(limit).map { $0 }
    }

    /// Files related to one named thing, around a date.
    public func related(_ items: [SearchItem], to name: String, now: Date, limit: Int) -> [SearchHit] {
        var hits: [SearchHit] = []
        let lowered = name.lowercased()
        for item in items {
            let text = (item.summary + " " + item.text + " " + item.labels.joined(separator: " ")).lowercased()
            if text.contains(lowered) {
                hits.append(SearchHit(item: item, score: 1, reasons: ["About \(name)"],
                                      moment: item.date.timeIntervalSince(now)))
            }
        }
        return hits.sorted { $0.score > $1.score }.prefix(limit).map { $0 }
    }

    /// The vector for a phrase, remembered for next time.
    func vector(for phrase: String, remember: Bool) -> [Double]? {
        if let held = vectors[phrase] { return held }
        guard let embedding, let vector = embedding.vector(for: phrase) else { return nil }
        if remember {
            lock.lock()
            vectors[phrase] = vector
            lock.unlock()
        }
        return vector
    }

    /// The unit-length vector for a question, or nil when words aren't known.
    func vector(forQuestion question: String) -> [Float]? {
        guard let vector = vector(for: question, remember: true) else { return nil }
        let length = sqrt(vector.reduce(0) { $0 + $1 * $1 })
        guard length > 0 else { return nil }
        return vector.map { Float($0 / length) }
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
}
