import Foundation

// TidyCore/SearchIndex.swift — the search index the Find box reads.
// Evidence (unit SearchIndex): `actor SearchIndex` (synthesized
// `unownedExecutor` 0x100589a28) with fields `$defaultActor`, `store:
// IndexStore?`, `meaning: MeaningSearch?`, `items: [String: SearchItem]`,
// `changed: Set<String>`, `gone: Set<String>`; `static var mostFiles: Int`
// (0x100587bec); `init(store: URL, meaning: MeaningSearch?)` 0x100587c60
// (`IndexStore(url:)`, `load()`); `var all: [SearchItem]` 0x100587ce8; `var
// count: Int` 0x100587da0; `func update(folders: [URL], insides: Bool,
// progress: @Sendable (Int, Int) async -> ()) async` 0x100587dd4 (a
// TaskGroup<SearchItem> over the folders, `static read(_: URL, root: URL,
// insides: Bool) async -> SearchItem` 0x100585950, `save()`); `func clear()`
// 0x100589520; `private func save()` 0x1005895f0 (`store.write(_:removing:)`).
// Bodies are OPEN; the actor's shape, signatures and call graph are the
// binary's.

/// What the index knows about every file in the watched folders.
public actor SearchIndex {
    static var mostFiles: Int { 0 }

    var store: IndexStore?
    var meaning: MeaningSearch?
    var items: [String: SearchItem] = [:]
    var changed: Set<String> = []
    var gone: Set<String> = []

    public init(store: URL, meaning: MeaningSearch?) {
        self.meaning = meaning
        self.store = IndexStore(url: store)
    }

    public var all: [SearchItem] {
        Array(items.values)
    }

    public var count: Int {
        items.count
    }

    /// Reads the folders again, reporting (done, total) as it goes.
    public func update(folders: [URL], insides: Bool, progress: @Sendable (Int, Int) async -> ()) async {
    }

    public func clear() {
        items.removeAll()
        changed.removeAll()
        gone = Set(items.keys)
        save()
    }

    /// Reads one file's SearchItem, through the content readers and the
    /// meaning search.
    static func read(_ url: URL, root: URL, insides: Bool) async -> SearchItem {
        SearchItem(id: url, summary: "", category: nil, date: Date(), folder: "",
                   labels: [], faces: 0, largestFace: 0, text: "", tags: [],
                   modified: Date(), size: 0, vector: nil, spoken: nil, upcoming: "")
    }

    private func save() {
        store?.write(Array(items.values), removing: Array(gone))
        changed.removeAll()
        gone.removeAll()
    }
}
