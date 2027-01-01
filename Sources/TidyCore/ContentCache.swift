import Foundation

// TidyCore/ContentCache.swift — what a file said last time, kept by file identity so a
// sort does not read the same bytes twice.
// Evidence: descriptor 0x100628878 (actor: $defaultActor, store: URL?, entries:
// [String: Entry], loaded: Bool, saving: Task<(), Never>?), 0x100628974 Entry {size:
// Int64, modified: Date, content: FileContent}, 0x100628958 Saved {engine: Int,
// entries: [String: Entry]}; methods use 0x1003bf964, identity 0x1003bfa54,
// content(for:) 0x1003bff50, keep 0x1003c046c, count 0x1003c0c2c, scheduleSave
// 0x1003c0c70 + closure 0x1003c1138, save 0x1003c1328; `shared` once 0x1003beea0
// (swift_defaultActor_initialize).

/// Remembers every file's words between runs, keyed by where the file lives.
public actor ContentCache {

    /// One file's content as it was last read.
    struct Entry: Codable {
        var size: Int64
        var modified: Date
        var content: FileContent
    }

    /// The whole cache as written to disk.
    struct Saved: Codable {
        var engine: Int
        var entries: [String: Entry]
    }

    /// Where the cache lives; nothing is kept between runs while this is nil.
    private var store: URL?
    private var entries: [String: Entry] = [:]
    private var loaded = false
    private var saving: Task<(), Never>?

    /// The one cache the app uses.
    public static let shared = ContentCache()

    init() {}

    /// Point the cache at a file (or nowhere). Evidence: use 0x1003bf964 — the
    /// store is assigned (0x1003bf9a0), the loaded byte cleared (0x1003bf9b4)
    /// and the entries replaced by an empty dictionary (0x1003bf9c0-0x1003bf9e8).
    /// The rebuilt keeps what it read before this ran: its watcher can read a
    /// file before the startup task points the cache at its file (run
    /// 53123587981: the receipt photo read at 6.45 s and cached at 6.92 s was
    /// read again, empty, at 19.90 s once its sorted copy came back as an
    /// arrival), and a fresh read of a moved picture meets the resting words
    /// gate and answers nothing. Entries already in memory win over the
    /// file's.
    public func use(_ url: URL?) {
        let kept = entries
        store = url
        loaded = false
        entries = [:]
        load()
        for (key, entry) in kept { entries[key] = entry }
        SortLog.note("content cache pointed at \(url?.lastPathComponent ?? "nothing"): \(entries.count) entries")
    }

    /// How many files are remembered.
    public var count: Int { entries.count }

    /// A file's identity that survives renames: its number on its volume.
    /// Evidence 0x1003bfa54: the keys are looked up as NSFileSystemFileNumber (0x1007521b8,
    /// x22), NSFileSystemNumber (0x1007521c0, x23) and NSFileSize, and the string is built
    /// as x23.longLongValue, ':', x22.longLongValue (0x1003bfea4-0x100598bff08) — the
    /// volume's number comes first.
    static func identity(of url: URL) -> (key: String, size: Int64, modified: Date)? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let number = attributes[.systemFileNumber] as? NSNumber,
              let volume = attributes[.systemNumber] as? NSNumber,
              let size = attributes[.size] as? NSNumber else { return nil }
        let modified = (attributes[.modificationDate] as? Date) ?? .distantPast
        return (key: "\(volume.int64Value):\(number.int64Value)", size: size.int64Value, modified: modified)
    }

    /// What a file said last time, when its modification date has not moved.
    public func content(for url: URL) -> FileContent? {
        load()
        guard let identity = Self.identity(of: url), let entry = entries[identity.key] else { return nil }
        guard abs(entry.modified.timeIntervalSince(identity.modified)) < 0.001 else { return nil }
        return entry.content
    }

    /// Remember what a file said, dropping the stalest entries past forty thousand.
    public func keep(_ content: FileContent, for url: URL) {
        load()
        guard let identity = Self.identity(of: url) else { return }
        entries[identity.key] = Entry(size: identity.size, modified: identity.modified, content: content)
        if entries.count > 40000 {
            let stale = entries.sorted { $0.value.modified < $1.value.modified }.prefix(entries.count - 40000)
            for (key, _) in stale { entries[key] = nil }
        }
        scheduleSave()
    }

    /// Read the saved cache once; only a cache written by this engine version counts.
    private func load() {
        guard !loaded else { return }
        loaded = true
        guard let store, let data = try? Data(contentsOf: store),
              let saved = try? PropertyListDecoder().decode(Saved.self, from: data),
              saved.engine == Engine.reading else { return }
        entries = saved.entries
    }

    /// Write the cache to disk after a quiet spell, replacing any save already waiting.
    private func scheduleSave() {
        guard store != nil else { return }
        saving?.cancel()
        saving = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            save()
        }
    }

    /// Write the cache out as a binary property list.
    public func save() {
        guard let store else { return }
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        guard let data = try? encoder.encode(Saved(engine: Engine.reading, entries: entries)) else { return }
        try? FileManager.default.createDirectory(at: store.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: store, options: .atomic)
    }
}
