import Foundation

// TidyCore/ContentCache.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (file-content disk cache)

public final class ContentCache: @unchecked Sendable {
    /// Cached content for a URL, when the bytes haven't changed.
    public func content(for url: URL) async -> FileContent? { nil }
    public static let shared = ContentCache()

    public var store: URL?
    public var entries: [String: Date]
    public var loaded: Bool
    public var saving: Bool

    /// Keep one file's content, keyed by URL, for next time.
    public func keep(_ content: FileContent, for url: URL) async {
        entries[url.path] = Date()
    }

    public init(store: URL? = nil, entries: [String: Date] = [:], loaded: Bool = false, saving: Bool = false) {
        self.store = store
        self.entries = entries
        self.loaded = loaded
        self.saving = saving
    }
}

public struct Entry: Codable, Equatable, Sendable {
    public var size: Int = 0
    public var modified: String = ""
    public var content: String = ""
    public var taken: String = ""
    public var print: String = ""
    public var score: Float = 0
    public var utility: Bool = false
    public var bytes: Int = 0
    public var name: String = ""
    public var method: String = ""
    public var compressedSize: Int = 0
    public var localOffset: Int = 0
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
