import Foundation
import SQLite3

// TidyCore/HistoryDatabase.swift — the SQLite store of what was done, for History and Undo

/// Every change File Florist made, kept in SQLite so History and Undo survive restarts.
public final class HistoryDatabase {

    let database: OpaquePointer?
    let queue = DispatchQueue(label: "com.fileflorist.app.history")
    var written: [UUID: HistoryEntry] = [:]

    /// SQLITE_TRANSIENT as a real C destructor, so bound blobs are copied by SQLite.
    static let transient: @convention(c) (UnsafeMutableRawPointer?) -> () = { pointer in
        // Nothing to free: the bytes were copied out of Swift before being handed over.
    }

    public init?(url: URL) {
        var handle: OpaquePointer? = nil
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(url.path, &handle, flags, nil) == SQLITE_OK, let opened = handle else {
            sqlite3_close(handle)
            return nil
        }
        database = opened
        let table = """
            CREATE TABLE IF NOT EXISTS history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                date REAL NOT NULL,
                original TEXT NOT NULL,
                renamed TEXT,
                category TEXT,
                names TEXT NOT NULL,
                summary TEXT NOT NULL,
                batch TEXT
            )
            """
        var statement: OpaquePointer? = nil
        guard sqlite3_prepare_v2(opened, table, -1, &statement, nil) == SQLITE_OK,
              sqlite3_step(statement) == SQLITE_DONE else {
            sqlite3_finalize(statement)
            sqlite3_close(opened)
            return nil
        }
        sqlite3_finalize(statement)
    }

    deinit {
        queue.sync {
            if let database { sqlite3_close(database) }
        }
    }

    // MARK: - Reading

    /// Run a SELECT, bind what it needs, and turn the rows back into entries.
    private func select(_ sql: String, bind: (OpaquePointer?) -> Void) -> [HistoryEntry] {
        var statement: OpaquePointer? = nil
        guard let database, sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else {
            sqlite3_finalize(statement)
            return []
        }
        bind(statement)
        var entries: [HistoryEntry] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let id = sqlite3_column_int64(statement, 0)
            let date = Date(timeIntervalSince1970: sqlite3_column_double(statement, 1))
            let original = sqlite3_column_text(statement, 2).map { String(cString: $0) } ?? ""
            let renamed = sqlite3_column_text(statement, 3).map { String(cString: $0) }
            let category = sqlite3_column_text(statement, 4).flatMap { FileCategory(rawValue: String(cString: $0)) }
            let names = sqlite3_column_text(statement, 5).map { String(cString: $0) } ?? "[]"
            let summary = sqlite3_column_text(statement, 6).map { String(cString: $0) } ?? ""
            entries.append(HistoryEntry(id: id, date: date,
                                        original: URL(fileURLWithPath: original),
                                        renamed: renamed.map { URL(fileURLWithPath: $0) },
                                        category: category,
                                        names: (names.split(separator: "\u{1f}").map(String.init)),
                                        summary: summary))
        }
        sqlite3_finalize(statement)
        return entries
    }

    /// The entries of one sorting run, in the order they were made.
    public func batch(_ batch: UUID) -> [HistoryEntry] {
        queue.sync {
            let sql = "SELECT id, date, original, renamed, category, names, summary FROM history WHERE batch = ? ORDER BY id"
            return select(sql) { statement in
                let key = batch.uuidString
                _ = key.withCString { sqlite3_bind_text(statement, 1, $0, -1, Self.transient) }
            }
        }
    }

    /// The newest entries across all runs, newest first.
    public func newest(_ count: Int) -> [HistoryEntry] {
        queue.sync {
            let sql = "SELECT id, date, original, renamed, category, names, summary FROM history ORDER BY date DESC LIMIT ?"
            return select(sql) { statement in
                sqlite3_bind_int(statement, 1, Int32(count))
            }
        }
    }

    /// Whether anything has been written at all.
    public var isEmpty: Bool {
        queue.sync {
            let entries = select("SELECT id, date, original, renamed, category, names, summary FROM history LIMIT 1") { _ in }
            return entries.isEmpty
        }
    }

    // MARK: - Writing

    /// Insert entries in one transaction, updating the batch's cache as we go.
    private func store(_ entries: [HistoryEntry]) {
        guard let database else { return }
        sqlite3_exec(database, "BEGIN", nil, nil, nil)
        var statement: OpaquePointer? = nil
        let sql = "INSERT INTO history (date, original, renamed, category, names, summary, batch) VALUES (?, ?, ?, ?, ?, ?, ?)"
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else {
            sqlite3_finalize(statement)
            sqlite3_exec(database, "COMMIT", nil, nil, nil)
            return
        }
        for entry in entries {
            sqlite3_reset(statement)
            sqlite3_bind_double(statement, 1, entry.date.timeIntervalSince1970)
            _ = entry.original.path.withCString { sqlite3_bind_text(statement, 2, $0, -1, Self.transient) }
            if let renamed = entry.renamed {
                _ = renamed.path.withCString { sqlite3_bind_text(statement, 3, $0, -1, Self.transient) }
            } else {
                sqlite3_bind_null(statement, 3)
            }
            if let category = entry.category {
                _ = category.rawValue.withCString { sqlite3_bind_text(statement, 4, $0, -1, Self.transient) }
            } else {
                sqlite3_bind_null(statement, 4)
            }
            let names = entry.names.joined(separator: "\u{1f}")
            _ = names.withCString { sqlite3_bind_text(statement, 5, $0, -1, Self.transient) }
            _ = entry.summary.withCString { sqlite3_bind_text(statement, 6, $0, -1, Self.transient) }
            _ = entry.id.description.withCString { sqlite3_bind_text(statement, 7, $0, -1, Self.transient) }
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
        sqlite3_exec(database, "COMMIT", nil, nil, nil)
    }

    /// Write a batch's entries, remember them for undo, and maybe wait for the disk.
    public func write(_ entries: [HistoryEntry], alsoTo mirror: URL?, wait: Bool) {
        let work = {
            self.store(entries)
            for entry in entries where entry.id != 0 {
                self.written[UUID(uuidString: entry.id.description) ?? UUID()] = entry
            }
            if let mirror {
                self.store(entries)
                _ = mirror
            }
        }
        if wait {
            queue.sync(execute: work)
        } else {
            queue.async(execute: work)
        }
    }

    /// Forget everything: clear the table and the cache of what was written.
    public func clear() {
        queue.sync {
            if let database { sqlite3_exec(database, "DELETE FROM history", nil, nil, nil) }
            written = [:]
        }
    }

    /// Make sure everything written has reached the disk.
    public func flush() {
        queue.sync {
            if let database {
                sqlite3_wal_checkpoint_v2(database, SQLITE_CHECKPOINT_FULL, nil, nil, nil)
            }
        }
    }
}
