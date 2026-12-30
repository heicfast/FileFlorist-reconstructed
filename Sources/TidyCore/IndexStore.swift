import Foundation
import SQLite3

// TidyCore/IndexStore.swift — the search index's SQLite store.
// Evidence (unit IndexStore): fields `private var database: OpaquePointer?`
// (direct field offset symbol `IndexStore.(database in _99F417AD…)`);
// `init?(url: URL)` 0x10044b954: FileManager.default.createDirectory(at:
// url.deletingLastPathComponent(), withIntermediateDirectories: true,
// attributes: nil) (try? …), `sqlite3_open_v2(url.path, &database, …)`, on a
// non-zero result `sqlite3_close` and nil, else `sqlite3_exec` of "PRAGMA
// journal_mode = WAL", "PRAGMA synchronous = NORMAL" and "CREATE TABLE IF NOT
// EXISTS items (path TEXT PRIMARY KEY, item BLOB NOT NULL, vector BLOB)";
// `load() -> [SearchItem]` 0x10044bbf0: "SELECT item, vector FROM items";
// `write(_ items: [SearchItem], removing: [String])` 0x10044bfe8: "BEGIN",
// "INSERT OR REPLACE INTO items (path, item, vector) VALUES (?, ?, ?)",
// "DELETE FROM items WHERE path = ?", "COMMIT"; `__allocating_deinit` and
// the `@convention(c) (UnsafeMutableRawPointer?) -> ()` transient
// (`IndexStore.(transient in _99F417AD…)`, the sqlite3 blob's destructor).
// The bodies below are OPEN (the statement preparation/stepping and the
// JSON encoding of `item` are not yet decoded).

/// The search index on disk: one SQLite row per file.
final class IndexStore {
    private var database: OpaquePointer?

    init?(url: URL) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true,
                                                 attributes: nil)
        var pointer: OpaquePointer?
        guard sqlite3_open_v2(url.path, &pointer, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK, let opened = pointer else {
            if pointer != nil { sqlite3_close(pointer) }
            return nil
        }
        database = opened
        sqlite3_exec(opened, "PRAGMA journal_mode = WAL", nil, nil, nil)
        sqlite3_exec(opened, "PRAGMA synchronous = NORMAL", nil, nil, nil)
        sqlite3_exec(opened, "CREATE TABLE IF NOT EXISTS items (path TEXT PRIMARY KEY, item BLOB NOT NULL, vector BLOB)", nil, nil, nil)
    }

    deinit {
        if let database { sqlite3_close(database) }
    }

    /// Every stored item, in path order.
    func load() -> [SearchItem] {
        []
    }

    /// Stores `items` and drops `removing`, in one transaction.
    func write(_ items: [SearchItem], removing: [String]) {
    }
}
