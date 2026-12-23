// TidyCore/ContentCache.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (file-content disk cache)
import Foundation

public final class ContentCache: @unchecked Sendable {
    public var store: URL?
    public var entries: [String: Date]
    public var loaded: Bool
    public var saving: Bool

    public init(store: URL? = nil, entries: [String: Date] = [:], loaded: Bool = false, saving: Bool = false) {
        self.store = store
        self.entries = entries
        self.loaded = loaded
        self.saving = saving
    }
}


public struct Entry: Codable, Equatable, Sendable {
    public let size: X9b
    public let modified: String
    public let content: AIPictureV16FoundationModels9GenerableAaD29ConvertibleToGeneratedContentPWb
    public let taken: String
    public let print: String
    public let score: Float
    public let utility: Bool
    public let bytes: Int
    public let name: String
    public let method: String
    public let compressedSize: Int
    public let localOffset: Int
    public init() { }
}


public struct Saved: Codable, Equatable, Sendable {
    public let engine: Int
    public let entries: String
    public let answers: String
    public let version: Int
    public let system: String
    public init(engine: Int, entries: String, answers: String, version: Int, system: String) {
        self.engine = engine
        self.entries = entries
        self.answers = answers
        self.version = version
        self.system = system
    }
}
