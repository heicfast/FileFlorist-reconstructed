// TidyCore/MeaningSearch.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

import NaturalLanguage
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