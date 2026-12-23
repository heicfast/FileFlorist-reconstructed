import Foundation
import Vision

// TidyCore/PhotoLooks.swift — the shared photo-look cache: keeps each photo's
// print so duplicate sets compare fast.
// Evidence: __swift5_fieldmd (actor: store/entries/loaded/saving/made/reused;
// Entry size/modified/taken/print/score/utility/bytes; Saved version/system/
// entries) + demangled symbols (count, look(for:), keep, save, load,
// scheduleSave, shared).

/// The shared photo-look cache: keeps each photo's print so duplicates compare fast.
public actor PhotoLooks {
    /// Where the looks live on disk, when they have a place.
    var store: URL?
    /// The looks kept from earlier runs, by path.
    var entries: [String: Entry]
    /// Whether the disk record has been read.
    var loaded = false
    /// The save that is in flight, if any.
    var saving: Task<(), Never>?
    /// How many looks were made this run.
    public var made = 0
    /// How many cached looks were reused.
    public var reused = 0

    /// One disk record of the looks.
    struct Saved: Codable {
        var version: Int
        var system: String
        var entries: [String: Entry]
    }

    /// One kept look, as written to disk.
    struct Entry: Codable {
        var size: Int64
        var modified: Date
        var taken: Date?
        var print: FeaturePrintObservation
        var score: Float
        var utility: Bool
        var bytes: Int
    }

    /// How many looks are held.
    public var count: Int { entries.count }

    /// The one cache the app uses.
    public static let shared = PhotoLooks()

    public init(store: URL? = nil) {
        self.store = store
        self.entries = [:]
    }

    /// The look already taken for a URL, if any that is still fresh.
    public func look(for url: URL) -> PhotoLook? {
        load()
        guard let entry = entries[url.path] else { return nil }
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attributes[.size] as? Int64, size == entry.size else { return nil }
        reused += 1
        return PhotoLook(url: url, taken: entry.taken, print: entry.print,
                         score: entry.score, utility: entry.utility, bytes: entry.bytes)
    }

    /// Keep a look for next time.
    public func keep(_ look: PhotoLook) {
        load()
        guard let print = look.print else {
            made += 1
            return
        }
        let attributes = try? FileManager.default.attributesOfItem(atPath: look.url.path)
        let modified = (attributes?[.modificationDate] as? Date) ?? Date()
        let size = (attributes?[.size] as? Int64) ?? Int64(look.bytes)
        entries[look.url.path] = Entry(size: size, modified: modified, taken: look.taken,
                                       print: print, score: look.score, utility: look.utility,
                                       bytes: look.bytes)
        made += 1
        scheduleSave()
    }

    /// Read the looks from disk, once.
    func load() {
        guard !loaded, let store, let data = try? Data(contentsOf: store) else {
            loaded = true
            return
        }
        loaded = true
        if let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            entries = saved.entries
        }
    }

    /// Write the looks to disk, eventually.
    func scheduleSave() {
        if saving != nil { return }
        saving = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            await self?.save()
        }
    }

    /// Write the looks to disk now.
    public func save() {
        saving = nil
        guard let store else { return }
        let saved = Saved(version: 1, system: ProcessInfo.processInfo.operatingSystemVersionString, entries: entries)
        if let data = try? JSONEncoder().encode(saved) {
            try? data.write(to: store, options: .atomic)
        }
    }
}
