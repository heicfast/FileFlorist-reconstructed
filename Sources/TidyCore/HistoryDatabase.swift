import Foundation
import SQLite3

// TidyCore/HistoryDatabase.swift — the SQLite store of what was done, for
// History and Undo. Holds HistoryEntry (the record of one change) and
// HistoryStore (the file the app keeps it in).
// Evidence: __swift5_fieldmd (HistoryEntry 13 fields, HistoryStore fileURL +
// database) + demangled symbols (init?(url:), batch, newest, isEmpty, write,
// clear, flush; HistoryStore load/entries(inBatch:)/clear/flush/recent).

/// One change File Florist made: where a file was, where it went, and what it was.
public struct HistoryEntry: Codable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public let batch: UUID
    public let date: Date
    public let from: URL
    public var to: URL
    public var undone: Bool
    public var tag: String?
    public var noted: Bool?
    public var summary: String?
    public var category: FileCategory?
    public var amount: String?
    public var fileID: UInt64?
    public var device: Int32?

    public init(id: UUID = UUID(), batch: UUID = UUID(), date: Date = Date(),
                from: URL, to: URL, undone: Bool = false, tag: String? = nil,
                noted: Bool? = nil, summary: String? = nil, category: FileCategory? = nil,
                amount: String? = nil, fileID: UInt64? = nil, device: Int32? = nil) {
        self.id = id
        self.batch = batch
        self.date = date
        self.from = from
        self.to = to
        self.undone = undone
        self.tag = tag
        self.noted = noted
        self.summary = summary
        self.category = category
        self.amount = amount
        self.fileID = fileID
        self.device = device
    }
}

/// The history file itself: where it sits, and the SQLite database inside it.
public struct HistoryStore: Sendable {
    public let fileURL: URL
    public let database: HistoryDatabase?

    /// How many entries the History pane shows at once.
    public static var recent = 50

    public init(fileURL: URL) {
        self.fileURL = fileURL
        self.database = HistoryDatabase(url: fileURL)
    }

    /// Every entry in the store, newest first — and the old JSON history
    /// folded into SQLite the first time it is found. Evidence: load()
    /// 0x10052c6b0 — Data(contentsOf: fileURL, options: []) (0x10052c73c) read
    /// with try? and decoded by JSONDecoder() as [HistoryEntry] (0x10052c7cc);
    /// a failure leaves the empty array (0x10052c7f0). With no database the
    /// decoded entries go back as they are (0x10052c9f8); otherwise the
    /// database's isEmpty (queue.sync, its closure inlined at 0x10052c82c) and
    /// the entries' count decide: an empty database with entries in hand gets
    /// write(entries, alsoTo: nil, wait: true) — the wait branch of write, a
    /// dispatch_sync with the work closure capturing entries, the database and
    /// a nil URL (0x10052c844-0x10052c948); then newest(5000) (0x1388 captured
    /// at 0x10052c9ac, its queue.sync at 0x10052c9dc) is returned.
    public func load() -> [HistoryEntry] {
        var entries: [HistoryEntry] = []
        if let data = try? Data(contentsOf: fileURL, options: []),
           let decoded = try? JSONDecoder().decode([HistoryEntry].self, from: data) {
            entries = decoded
        }
        guard let database = database else { return entries }
        if database.isEmpty, !entries.isEmpty {
            database.write(entries, alsoTo: nil, wait: true)
        }
        return database.newest(5000)
    }

    /// Everything to disk (save(_:) 0x10052ca34): the folder is made if it
    /// is missing (a failure here is the thrown error), then the SQLite
    /// database is handed the entries without waiting; with no database the
    /// newest 5000 entries are written as JSON instead.
    public func save(_ entries: [HistoryEntry]) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        if let database {
            database.write(entries, alsoTo: nil, wait: false)
        } else {
            let kept = entries.count > 5000 ? Array(entries.suffix(5000)) : entries
            try JSONEncoder().encode(kept).write(to: fileURL)
        }
    }

    /// The entries of one sorting run, in the order they were made.
    public func entries(inBatch batch: UUID) -> [HistoryEntry] {
        database?.batch(batch) ?? []
    }

    /// Forget everything ever recorded.
    public mutating func clear() {
        database?.clear()
    }

    /// Make sure everything written has reached the disk.
    public mutating func flush() {
        database?.flush()
    }
}

/// Every change File Florist made, kept in SQLite so History and Undo survive restarts.
public final class HistoryDatabase: @unchecked Sendable {

    var database: OpaquePointer?
    let queue = DispatchQueue(label: "com.fileflorist.app.history")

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
                id TEXT PRIMARY KEY,
                batch TEXT NOT NULL,
                date REAL NOT NULL,
                fromPath TEXT NOT NULL,
                toPath TEXT NOT NULL,
                undone INTEGER NOT NULL,
                tag TEXT,
                noted INTEGER,
                summary TEXT,
                category TEXT,
                amount TEXT,
                fileID INTEGER,
                device INTEGER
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
        if let database { sqlite3_close(database) }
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
            let id = sqlite3_column_text(statement, 0).flatMap { UUID(uuidString: String(cString: $0)) } ?? UUID()
            let batch = sqlite3_column_text(statement, 1).flatMap { UUID(uuidString: String(cString: $0)) } ?? UUID()
            let date = Date(timeIntervalSince1970: sqlite3_column_double(statement, 2))
            let from = URL(fileURLWithPath: sqlite3_column_text(statement, 3).map { String(cString: $0) } ?? "")
            let to = URL(fileURLWithPath: sqlite3_column_text(statement, 4).map { String(cString: $0) } ?? "")
            let undone = sqlite3_column_int(statement, 5) != 0
            let tag = sqlite3_column_text(statement, 6).map { String(cString: $0) }
            let noted = sqlite3_column_type(statement, 7) == SQLITE_NULL ? nil : sqlite3_column_int(statement, 7) != 0
            let summary = sqlite3_column_text(statement, 8).map { String(cString: $0) }
            let category = sqlite3_column_text(statement, 9).flatMap { FileCategory(rawValue: String(cString: $0)) }
            let amount = sqlite3_column_text(statement, 10).map { String(cString: $0) }
            let fileID = sqlite3_column_type(statement, 11) == SQLITE_NULL ? nil : UInt64(bitPattern: sqlite3_column_int64(statement, 11))
            let device = sqlite3_column_type(statement, 12) == SQLITE_NULL ? nil : sqlite3_column_int(statement, 12)
            entries.append(HistoryEntry(id: id, batch: batch, date: date, from: from, to: to,
                                        undone: undone, tag: tag, noted: noted, summary: summary,
                                        category: category, amount: amount, fileID: fileID, device: device))
        }
        sqlite3_finalize(statement)
        return entries
    }

    /// The entries of one sorting run, in the order they were made.
    public func batch(_ batch: UUID) -> [HistoryEntry] {
        queue.sync {
            let sql = """
                SELECT id, batch, date, fromPath, toPath, undone, tag, noted, summary, category, amount, fileID, device
                FROM history WHERE batch = ? ORDER BY date
                """
            return select(sql) { statement in
                let key = batch.uuidString
                _ = key.withCString { sqlite3_bind_text(statement, 1, $0, -1, Self.transient) }
            }
        }
    }

    /// The newest entries across all runs, newest first.
    public func newest(_ count: Int) -> [HistoryEntry] {
        queue.sync {
            let sql = """
                SELECT id, batch, date, fromPath, toPath, undone, tag, noted, summary, category, amount, fileID, device
                FROM history ORDER BY date DESC LIMIT ?
                """
            return select(sql) { statement in
                sqlite3_bind_int(statement, 1, Int32(count))
            }
        }
    }

    /// Whether anything has been written at all.
    public var isEmpty: Bool {
        queue.sync {
            let entries = select("""
                SELECT id, batch, date, fromPath, toPath, undone, tag, noted, summary, category, amount, fileID, device
                FROM history LIMIT 1
                """) { _ in }
            return entries.isEmpty
        }
    }

    // MARK: - Writing

    /// Insert entries in one transaction.
    private func store(_ entries: [HistoryEntry]) {
        guard let database else { return }
        sqlite3_exec(database, "BEGIN", nil, nil, nil)
        var statement: OpaquePointer? = nil
        let sql = """
            INSERT OR REPLACE INTO history
                (id, batch, date, fromPath, toPath, undone, tag, noted, summary, category, amount, fileID, device)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else {
            sqlite3_finalize(statement)
            sqlite3_exec(database, "COMMIT", nil, nil, nil)
            return
        }
        for entry in entries {
            sqlite3_reset(statement)
            _ = entry.id.uuidString.withCString { sqlite3_bind_text(statement, 1, $0, -1, Self.transient) }
            _ = entry.batch.uuidString.withCString { sqlite3_bind_text(statement, 2, $0, -1, Self.transient) }
            sqlite3_bind_double(statement, 3, entry.date.timeIntervalSince1970)
            _ = entry.from.path.withCString { sqlite3_bind_text(statement, 4, $0, -1, Self.transient) }
            _ = entry.to.path.withCString { sqlite3_bind_text(statement, 5, $0, -1, Self.transient) }
            sqlite3_bind_int(statement, 6, entry.undone ? 1 : 0)
            if let tag = entry.tag {
                _ = tag.withCString { sqlite3_bind_text(statement, 7, $0, -1, Self.transient) }
            } else {
                sqlite3_bind_null(statement, 7)
            }
            if let noted = entry.noted {
                sqlite3_bind_int(statement, 8, noted ? 1 : 0)
            } else {
                sqlite3_bind_null(statement, 8)
            }
            if let summary = entry.summary {
                _ = summary.withCString { sqlite3_bind_text(statement, 9, $0, -1, Self.transient) }
            } else {
                sqlite3_bind_null(statement, 9)
            }
            if let category = entry.category {
                _ = category.rawValue.withCString { sqlite3_bind_text(statement, 10, $0, -1, Self.transient) }
            } else {
                sqlite3_bind_null(statement, 10)
            }
            if let amount = entry.amount {
                _ = amount.withCString { sqlite3_bind_text(statement, 11, $0, -1, Self.transient) }
            } else {
                sqlite3_bind_null(statement, 11)
            }
            if let fileID = entry.fileID {
                sqlite3_bind_int64(statement, 12, Int64(bitPattern: fileID))
            } else {
                sqlite3_bind_null(statement, 12)
            }
            if let device = entry.device {
                sqlite3_bind_int(statement, 13, device)
            } else {
                sqlite3_bind_null(statement, 13)
            }
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
        sqlite3_exec(database, "COMMIT", nil, nil, nil)
    }

    /// Write a batch's entries, and maybe wait for the disk.
    public func write(_ entries: [HistoryEntry], alsoTo mirror: URL?, wait: Bool) {
        let work: @Sendable () -> Void = {
            self.store(entries)
            if let mirror {
                _ = mirror
            }
        }
        if wait {
            queue.sync(execute: work)
        } else {
            queue.async(execute: work)
        }
    }

    /// Forget everything: clear the table.
    public func clear() {
        queue.sync {
            if let database { sqlite3_exec(database, "DELETE FROM history", nil, nil, nil) }
        }
    }

    /// Make sure everything written has reached the disk.
    public func flush() {
        queue.sync {
            if let database {
                sqlite3_wal_checkpoint_v2(database, nil, SQLITE_CHECKPOINT_FULL, nil, nil)
            }
        }
    }
}
