import Foundation
import SQLite3

// TidyCore/IndexStore.swift — reconstructed from binary reflection metadata
// Evidence: TidyCore.IndexStore.init?(url:) 0x10044b954 (568 B), load() 0x10044bbf0 (1016 B),
// write(_:removing:) 0x10044bfe8 (1380 B), fieldmd (database: OpaquePointer?),
// `static (transient in _99F417ADC6FE25B4B507B454470FA5E6)` and its initializer 0x10044b944
// (`mov x8, #-1; str`).

/// The SQLite table behind a search index: one row per file.
final class IndexStore {
    private var database: OpaquePointer?

    /// SQLITE_TRANSIENT: the destructor sentinel that makes sqlite copy bound text.
    private static let transient = unsafeBitCast(-1, to: (@convention(c) (UnsafeMutableRawPointer?) -> ()).self)

    init?(url: URL) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: nil)
        guard sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            sqlite3_close(database)
            return nil
        }
        sqlite3_exec(database, "PRAGMA journal_mode = WAL", nil, nil, nil)
        sqlite3_exec(database, "PRAGMA synchronous = NORMAL", nil, nil, nil)
        sqlite3_exec(database, "CREATE TABLE IF NOT EXISTS items (path TEXT PRIMARY KEY, item BLOB NOT NULL, vector BLOB)", nil, nil, nil)
    }

    deinit {
        sqlite3_close(database)
    }

    /// Forgets every row. (Internal; every caller inlines it — SearchIndex.clear()
    /// carries the sqlite3_exec of "DELETE FROM items", 0x1005895dc.)
    func clear() {
        sqlite3_exec(database, "DELETE FROM items", nil, nil, nil)
    }

    /// Every stored item, each a binary plist with its embedding beside it.
    func load() -> [SearchItem] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, "SELECT item, vector FROM items", -1, &statement, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(statement) }
        let decoder = PropertyListDecoder()
        var items: [SearchItem] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            guard let blob = sqlite3_column_blob(statement, 0) else { continue }
            let size = Int(sqlite3_column_bytes(statement, 0))
            guard var item = try? decoder.decode(SearchItem.self, from: Data(bytes: blob, count: size)) else { continue }
            let bytes = Int(sqlite3_column_bytes(statement, 1))
            if bytes >= 4, let raw = sqlite3_column_blob(statement, 1) {
                item.vector = Array(UnsafeBufferPointer(start: raw.assumingMemoryBound(to: Float.self), count: bytes / 4))
            } else {
                item.vector = []
            }
            items.append(item)
        }
        return items
    }

    /// Stores the items and forgets the paths, in one transaction.
    func write(_ items: [SearchItem], removing: [String]) {
        if items.isEmpty && removing.isEmpty { return }
        sqlite3_exec(database, "BEGIN", nil, nil, nil)
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(database, "INSERT OR REPLACE INTO items (path, item, vector) VALUES (?, ?, ?)", -1, &statement, nil) == SQLITE_OK, let statement {
            for item in items {
                guard let data = try? encoder.encode(item) else { continue }
                sqlite3_reset(statement)
                sqlite3_bind_text(statement, 1, item.id.path, -1, Self.transient)
                _ = data.withUnsafeBytes { buffer in
                    sqlite3_bind_blob(statement, 2, buffer.baseAddress, Int32(buffer.count), Self.transient)
                }
                if let vector = item.vector, !vector.isEmpty {
                    _ = vector.withUnsafeBufferPointer { buffer in
                        sqlite3_bind_blob(statement, 3, buffer.baseAddress, Int32(buffer.count * 4), Self.transient)
                    }
                } else {
                    sqlite3_bind_null(statement, 3)
                }
                sqlite3_step(statement)
            }
            sqlite3_finalize(statement)
        }
        var remove: OpaquePointer?
        if sqlite3_prepare_v2(database, "DELETE FROM items WHERE path = ?", -1, &remove, nil) == SQLITE_OK, let remove {
            for path in removing {
                sqlite3_reset(remove)
                sqlite3_bind_text(remove, 1, path, -1, Self.transient)
                sqlite3_step(remove)
            }
            sqlite3_finalize(remove)
        }
        sqlite3_exec(database, "COMMIT", nil, nil, nil)
    }
}
