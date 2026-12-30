import Foundation
import PDFKit

// TidyCore/SearchIndex.swift — reconstructed from binary reflection metadata
// Evidence: the actor's fieldmd ($defaultActor, store: IndexStore?, meaning: MeaningSearch?,
// items: [String: SearchItem], changed/gone: Set<String>), init 0x10058a99c (1396 B specialization),
// all 0x100587ce8, count 0x100587da0, clear 0x100589520, update 0x100587dd4 (+ resume partials
// 0x100587f04, 0x1005889d8-0x100589384), save 0x1005895f0, files(in:) 0x100589ae4,
// canBeHeard 0x10058a32c, read 0x100585950 (+ partials 0x100585be0-0x100587bdc),
// mostFiles 0x100587bec, lanes' initializer 0x100587bf4, hasInsides' literal 0x1007456d0,
// clear() 0x100589520 — the three ledgers emptied, then IndexStore.clear() inlined (its
// sqlite3_exec of "DELETE FROM items" at 0x1005895dc reads the private `database` field of
// IndexStore directly; the handle is private, so the call went through a small IndexStore
// method that every caller inlined, leaving no symbol). Listed is nested (TidyCore.
// SearchIndex.Listed); store/meaning/items/changed/gone/save carry private discriminators.

/// One file the index covers, before anything is read from it.
struct Listed {
    let url: URL
    let root: URL
    let modified: Date
    let size: Int64
}

/// What every file is, flattened into text so a plain question finds it.
public actor SearchIndex {
    private let store: IndexStore?
    private let meaning: MeaningSearch?
    private var items: [String: SearchItem] = [:]
    private var changed: Set<String> = []
    private var gone: Set<String> = []

    /// The most files one index is asked to describe.
    public static let mostFiles = 20000

    /// How many files are read at once: half the processors, at least four, two on a small machine.
    static let lanes = ProcessInfo.processInfo.activeProcessorCount > 3
        ? max(ProcessInfo.processInfo.activeProcessorCount / 2, 4)
        : 2

    /// Evidence: 0x10058a99c — IndexStore(url:) (failable, no try), the "<store>.json"
    /// PropertyList/JSON snapshot migrated into the store and deleted, then
    /// `Dictionary(_, uniquingKeysWith:)` (0x10058a5c8: merge specialization whose duplicate
    /// branch destroys the slot and moves the incoming value in — the newer wins).
    public init(store: URL, meaning: MeaningSearch?) {
        self.store = IndexStore(url: store)
        self.meaning = meaning
        let json = store.deletingPathExtension().appendingPathExtension("json")
        var loaded = self.store?.load() ?? []
        if let data = try? Data(contentsOf: json), let decoded = try? JSONDecoder().decode([SearchItem].self, from: data) {
            loaded = decoded
            self.store?.write(decoded, removing: [])
            try? FileManager.default.removeItem(at: json)
        }
        self.items = Dictionary(loaded.map { ($0.id.path, $0) }, uniquingKeysWith: { _, newer in newer })
    }

    public var all: [SearchItem] { Array(items.values) }

    public var count: Int { items.count }

    /// Forgets everything, in memory and on disk.
    public func clear() {
        items = [:]
        changed = []
        gone = []
        store?.clear()
    }

    /// Brings the index up to date with the folders, reading only what changed.
    public func update(folders: [URL], insides: Bool, progress: @Sendable @escaping (Int, Int) async -> ()) async {
        let listed = SearchIndex.files(in: folders)
        let present = Set(listed.map(\.url.path))
        for path in items.keys where !present.contains(path) {
            items.removeValue(forKey: path)
            gone.insert(path)
        }
        var toRead: [Listed] = []
        for listed in listed {
            if let existing = items[listed.url.path],
               existing.modified == listed.modified, existing.size == listed.size {
                var stale = false
                if insides, existing.labels.isEmpty, existing.text.isEmpty,
                   SearchIndex.hasInsides(listed.url), !FileSafety.isPlaceholder(listed.url) {
                    stale = true
                } else if meaning != nil, existing.vector == nil {
                    stale = true
                } else if insides, existing.spoken == nil,
                          let type = try? listed.url.resourceValues(forKeys: [.contentTypeKey]).contentType,
                          type.conforms(to: .movie) || type.conforms(to: .audio),
                          !FileSafety.isPlaceholder(listed.url) {
                    stale = true
                }
                if !stale { continue }
            }
            toRead.append(listed)
        }
        var cursor = 0
        await withTaskGroup(of: SearchItem.self) { group in
            @discardableResult func next() -> Bool {
                guard cursor < toRead.count else { return false }
                let listed = toRead[cursor]
                cursor += 1
                group.addTask { await SearchIndex.read(listed.url, root: listed.root, insides: insides) }
                return cursor != toRead.count
            }
            for _ in 0..<SearchIndex.lanes { next() }
            var done = 0
            for await item in group {
                items[item.id.path] = item
                changed.insert(item.id.path)
                done += 1
                if done.isMultiple(of: 25) { await progress(done, toRead.count) }
                if done.isMultiple(of: 200) { save() }
                if Task.isCancelled { group.cancelAll() } else { next() }
            }
        }
    }

    /// Writes what changed since the last save and forgets the ledger.
    private func save() {
        if let store = store {
            store.write(changed.compactMap { items[$0] }, removing: Array(gone))
        }
        changed = []
        gone = []
    }

    /// Every regular file under the folders (except projects and code bundles), four levels deep at most.
    static func files(in folders: [URL]) -> [Listed] {
        var listed: [Listed] = []
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isDirectoryKey, .contentModificationDateKey, .fileSizeKey]
        for folder in folders where !FileSafety.isProject(folder) {
            guard let enumerator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: Array(keys), options: [], errorHandler: nil) else { continue }
            for case let url as URL in enumerator {
                if enumerator.level >= 4 { enumerator.skipDescendants(); continue }
                guard let values = try? url.resourceValues(forKeys: keys) else { continue }
                if values.isDirectory == true {
                    if FileSafety.isCode(url) { enumerator.skipDescendants() }
                    continue
                }
                guard values.isRegularFile == true else { continue }
                listed.append(Listed(url: url.standardizedFileURL, root: folder.standardizedFileURL,
                                     modified: values.contentModificationDate ?? .distantPast,
                                     size: Int64(values.fileSize ?? 0)))
                if listed.count >= 625 { return listed }
            }
        }
        return listed
    }

    /// A sound or a film: something speech can be pulled out of.
    static func canBeHeard(_ url: URL) -> Bool {
        guard let type = try? url.resourceValues(forKeys: [.contentTypeKey]).contentType else { return false }
        return type.conforms(to: .movie) || type.conforms(to: .audio)
    }

    /// Pictures that carry more than their looks: live photos, depth, hidden text.
    static func hasInsides(_ url: URL) -> Bool {
        ["jpg", "jpeg", "heic", "heif", "png"].contains(url.pathExtension.lowercased())
    }

    /// Describes one file: what it is, when, where, and enough of its insides to be found by.
    static func read(_ url: URL, root: URL, insides: Bool) async -> SearchItem {
        let facts = FileInspector.facts(for: url)
        let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey, .addedToDirectoryDateKey, .creationDateKey, .tagNamesKey])
        let folder = url.deletingLastPathComponent().path.dropFirst(root.path.count)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let summary = FinderMarks.comment(of: root) ?? ""
        let date = NameBuilder.dateInName(facts.name) ?? values?.addedToDirectoryDate ?? values?.creationDate ?? facts.modified
        var content = FileContent()
        if insides, let type = facts.type, !FileSafety.isPlaceholder(url) {
            if let cached = await ContentCache.shared.content(for: url) {
                content = cached
            } else if type.conforms(to: .image) || type.conforms(to: .movie) || type.conforms(to: .audio) {
                content = await ContentReader.read(facts)
            } else if type.conforms(to: .pdf), let document = PDFDocument(url: url) {
                content.text = (0..<min(document.pageCount, 2)).compactMap { document.page(at: $0)?.string }.joined(separator: "\n")
            } else if type.conforms(to: .plainText) {
                content.text = (try? ContentReader.readPrefix(of: url)) ?? ""
            }
        }
        var item = SearchItem(url: url, summary: summary, category: nil, date: date, folder: folder,
                              labels: content.imageLabels, faces: content.faceCount, largestFace: content.largestFace,
                              text: "", tags: values?.tagNames ?? [],
                              modified: values?.contentModificationDate ?? .distantPast, size: Int64(values?.fileSize ?? 0))
        item.text = String(ContentReader.tidy(content.text + "\n" + content.subtitles + "\n" + content.chapters.joined(separator: "\n")).prefix(1200))
        if insides, SearchIndex.canBeHeard(url), !FileSafety.isPlaceholder(url) {
            if content.heardAll {
                item.spoken = content.spoken
            } else if let sounds = content.sounds, !sounds.others.isEmpty, sounds.speech < 0.03 {
                item.spoken = []
            } else {
                item.spoken = (await SpeechReader.segments(of: url, longest: 7170, firstSeconds: nil))?.segments ?? content.spoken
            }
        }
        var category = Classifier.fixedCategory(facts)
        if category == nil {
            category = (!ContentReader.canRead(facts.type) && content.isEmpty)
                ? Classifier.fallbackCategory(facts, content)
                : Classifier.judge(facts, content).category
        }
        item.category = category
        return item
    }
}
