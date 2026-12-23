import Foundation
import NaturalLanguage

// TidyCore/MeaningSearch.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata
// TidyCore/SearchHit.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

// SearchItem: fields from field metadata
public struct SearchItem: Equatable, Sendable {
    public var id: URL
    public var summary: String
    public var category: String
    public var date: Date
    public var folder: String
    public var labels: String
    public var faces: Int
    public var largestFace: Double
    public var text: String
    public var tags: String
    public var modified: Date
    public var size: Int
    public var vector: [Float]?
    public var spoken: String
    public var upcoming: String
}

public struct SearchHit: Codable, Equatable, Sendable {
    public let item: SearchItem
    public let score: Double
    public let reasons: [String]
    public let moment: Double?
    public init(item: SearchItem, score: Double, reasons: [String], moment: Double?) {
        self.item = item
        self.score = score
        self.reasons = reasons
        self.moment = moment
    }
}

public final class MeaningSearch: @unchecked Sendable {
    public var embedding: NLEmbedding?
    public var vectors: [String: [Double]]
    public var prepared: String
    public var lock: NSLock
    public init(embedding: NLEmbedding?, vectors: [String: [Double]], prepared: String, lock: NSLock) {
        self.embedding = embedding
        self.vectors = vectors
        self.prepared = prepared
        self.lock = lock
    }
}
