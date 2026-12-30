import Foundation

// TidyCore/ContentCache.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (file-content disk cache)

public final class ContentCache: @unchecked Sendable {
    /// Cached content for a URL, when the bytes haven't changed.
    public func content(for url: URL) async -> FileContent? { nil }
    public static let shared = ContentCache()

    var store: URL?
    var entries: [String: Date]
    var loaded: Bool
    var saving: Bool

    /// Keep one file's content, keyed by URL, for next time.
    public func keep(_ content: FileContent, for url: URL) async {
        entries[url.path] = Date()
    }

    init(store: URL? = nil, entries: [String: Date] = [:], loaded: Bool = false, saving: Bool = false) {
        self.store = store
        self.entries = entries
        self.loaded = loaded
        self.saving = saving
    }
}

struct Entry: Codable, Equatable, Sendable {
    var size: Int = 0
    var modified: String = ""
    var content: String = ""
    var taken: String = ""
    var print: String = ""
    var score: Float = 0
    var utility: Bool = false
    var bytes: Int = 0
    var name: String = ""
    var method: String = ""
    var compressedSize: Int = 0
    var localOffset: Int = 0
    init() { }
}

struct Saved: Codable, Equatable, Sendable {
    let engine: Int
    let entries: String
    let answers: String
    let version: Int
    let system: String
    init(engine: Int, entries: String, answers: String, version: Int, system: String) {
        self.engine = engine
        self.entries = entries
        self.answers = answers
        self.version = version
        self.system = system
    }
}
