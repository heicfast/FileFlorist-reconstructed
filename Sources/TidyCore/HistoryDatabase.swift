import Foundation
import SQLite3

// TidyCore/HistoryDatabase.swift — the SQLite store of what was done, for
// History and Undo. Holds HistoryEntry (the record of one change) and
// HistoryStore (the file the app keeps it in).
// Evidence: __swift5_fieldmd (HistoryEntry 13 fields; HistoryStore fileURL +
// database; HistoryDatabase database var / queue let / written var), the
// nlist (public: init?(url:), isEmpty, newest, batch, write, flush, clear;
// private: select, store, transient, the three fields) and every body decoded
// off the binary (addresses in the comments).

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

    /// The database is the history file with its extension swapped for
    /// "sqlite" (init(fileURL:) 0x10052c388: deletingPathExtension() then
    /// appendingPathExtension("sqlite") before HistoryDatabase(url:)).
    public init(fileURL: URL) {
        self.fileURL = fileURL
        self.database = HistoryDatabase(url: fileURL.deletingPathExtension().appendingPathExtension("sqlite"))
    }

    /// The store every launch opens (standard 0x10052c4a4): the first
    /// Application Support URL of the user domain, joined with
    /// "Tidy/history.json" in one appendingPathComponent call.
    public static var standard: HistoryStore {
        HistoryStore(fileURL: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Tidy/history.json"))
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
    /// newest 5000 entries are written as JSON instead, atomically
    /// (Data.write(to:options:) with 0x1 at 0x10052cd00).
    public func save(_ entries: [HistoryEntry]) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        if let database {
            database.write(entries, alsoTo: nil, wait: false)
        } else {
            let kept = entries.count > 5000 ? Array(entries.suffix(5000)) : entries
            try JSONEncoder().encode(kept).write(to: fileURL, options: .atomic)
        }
    }

    /// The entries of one sorting run, in the order they were made.
    public func entries(inBatch batch: UUID) -> [HistoryEntry] {
        database?.batch(batch) ?? []
    }

    /// Forget everything ever recorded (clear() 0x10052ce60): the database's
    /// clear, then the history file itself removed with try?.
    public mutating func clear() {
        database?.clear()
        try? FileManager.default.removeItem(at: fileURL)
    }

    /// Make sure everything written has reached the disk.
    public mutating func flush() {
        database?.flush()
    }
}

/// Every change File Florist made, kept in SQLite so History and Undo survive restarts.
public final class HistoryDatabase: @unchecked Sendable {

    /// The SQLite handle, opened straight into this field.
    private var database: OpaquePointer?

    /// Serial queue: label "file-florist.history", qos .utility, attributes
    /// [], autoreleaseFrequency .inherit, target nil (0x10035d4f8, inlined in
    /// init 0x10044936c-0x100449450).
    private let queue = DispatchQueue(label: "file-florist.history", qos: .utility, attributes: [], autoreleaseFrequency: .inherit, target: nil)

    /// SQLITE_TRANSIENT as a real C function pointer, so bound blobs are copied by SQLite
    /// (one-time init 0x100449208 stores -1).
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    /// Entries this process has seen come back from or go into the database.
    private var written: [UUID: HistoryEntry] = [:]

    /// Opens the database next to the history file. Evidence (0x100449250):
    /// the folder is made with try? (createDirectoryAtURL:withIntermediateDirectories:
    /// true, 0x1004494c8); sqlite3_open_v2(url.path, &database, 0x10006
    /// = READWRITE | CREATE | FULLMUTEX, nil) (0x100449568) — anything but
    /// SQLITE_OK closes the handle and returns nil; then four sqlite3_exec
    /// calls whose results are dropped (0x1004495b0-0x100449608).
    public init?(url: URL) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            sqlite3_close(database)
            return nil
        }
        _ = sqlite3_exec(database, "PRAGMA journal_mode = WAL", nil, nil, nil)
        _ = sqlite3_exec(database, "PRAGMA synchronous = NORMAL", nil, nil, nil)
        _ = sqlite3_exec(database, "CREATE TABLE IF NOT EXISTS entries (id TEXT PRIMARY KEY, batch TEXT NOT NULL, entry BLOB NOT NULL)", nil, nil, nil)
        _ = sqlite3_exec(database, "CREATE INDEX IF NOT EXISTS entries_batch ON entries (batch)", nil, nil, nil)
    }

    deinit {
        sqlite3_close(database)
    }

    // MARK: - Reading

    /// Whether anything has been written at all (isEmpty 0x1004496f4, closure
    /// 0x100449744): COUNT(*) on the queue; a prepare or step failure counts
    /// as empty, the statement is finalized only on the way past the guard.
    public var isEmpty: Bool {
        queue.sync {
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(database, "SELECT COUNT(*) FROM entries", -1, &statement, nil) == SQLITE_OK else { return true }
            defer { sqlite3_finalize(statement) }
            guard sqlite3_step(statement) == SQLITE_ROW else { return true }
            return sqlite3_column_int64(statement, 0) == 0
        }
    }

    /// The newest entries across all runs, newest last (newest 0x100449820,
    /// closure 0x100449888): the newest `count` rows re-read oldest first by
    /// the inner rowid sort, then each one cached in `written` (the
    /// subscript setter's find at 0x10044997c: found assigns (0x1004499dc
    /// → 0x1004498e8), absent inserts (0x1004499e0-0x100449a48)).
    public func newest(_ count: Int) -> [HistoryEntry] {
        queue.sync {
            let entries = select("SELECT entry FROM (SELECT rowid, entry FROM entries ORDER BY rowid DESC LIMIT ?) ORDER BY rowid ASC") {
                sqlite3_bind_int64($0, 1, Int64(count))
            }
            for entry in entries {
                written[entry.id] = entry
            }
            return entries
        }
    }

    /// Run a SELECT, bind what it needs, and turn the rows back into entries
    /// (select 0x100449e40): only the `entry` BLOB is read, as a property
    /// list (PropertyListDecoder, 0x100449f58); rows that do not decode are
    /// skipped (0x100449f84).
    private func select(_ sql: String, bind: (OpaquePointer?) -> Void) -> [HistoryEntry] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(statement) }
        bind(statement)
        let decoder = PropertyListDecoder()
        var entries: [HistoryEntry] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            guard let blob = sqlite3_column_blob(statement, 0) else { continue }
            let data = Data(bytes: blob, count: Int(sqlite3_column_bytes(statement, 0)))
            if let entry = try? decoder.decode(HistoryEntry.self, from: data) { entries.append(entry) }
        }
        return entries
    }

    /// The entries of one sorting run, in the order they were made (batch
    /// 0x10044a1c8): WHERE batch = ? ORDER BY rowid ASC, the UUID bound as
    /// its uuidString (closure 0x10044a238).
    public func batch(_ batch: UUID) -> [HistoryEntry] {
        queue.sync {
            select("SELECT entry FROM entries WHERE batch = ? ORDER BY rowid ASC") {
                sqlite3_bind_text($0, 1, batch.uuidString, -1, Self.transient)
            }
        }
    }

    // MARK: - Writing

    /// The entries still worth writing (write 0x10044a2d4, closure
    /// 0x10044a658): those not already cached unchanged in `written` (the
    /// Optional == against the cached entry, 0x10044a780-0x10044a9dc), which
    /// are stored when there are any; then, with a mirror URL, the newest 5000
    /// of the whole batch as JSON written atomically (0x10044aacc-0x10044abe0).
    /// The same closure goes to queue.sync when `wait`, else queue.async.
    public func write(_ entries: [HistoryEntry], alsoTo mirror: URL?, wait: Bool) {
        let work = {
            var fresh: [HistoryEntry] = []
            for entry in entries where self.written[entry.id] != entry {
                fresh.append(entry)
            }
            if !fresh.isEmpty {
                self.store(fresh)
            }
            if let mirror {
                let kept = entries.count > 5000 ? Array(entries.suffix(5000)) : entries
                try? JSONEncoder().encode(kept).write(to: mirror, options: .atomic)
            }
        }
        if wait {
            queue.sync(execute: work)
        } else {
            queue.async(execute: work)
        }
    }

    /// Insert entries in one transaction (store 0x10044ac40): each entry
    /// encoded as a binary property list (PropertyListEncoder, outputFormat
    /// .binary, 0x10044acc-0x10044acd8); id and batch bound as text, the
    /// blob through withUnsafeBytes; SQLITE_DONE caches the entry in
    /// `written`; every row ends in sqlite3_reset.
    private func store(_ entries: [HistoryEntry]) {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, "INSERT INTO entries (id, batch, entry) VALUES (?, ?, ?) ON CONFLICT(id) DO UPDATE SET entry = excluded.entry", -1, &statement, nil) == SQLITE_OK else { return }
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        _ = sqlite3_exec(database, "BEGIN", nil, nil, nil)
        for entry in entries {
            guard let data = try? encoder.encode(entry) else { continue }
            sqlite3_bind_text(statement, 1, entry.id.uuidString, -1, Self.transient)
            sqlite3_bind_text(statement, 2, entry.batch.uuidString, -1, Self.transient)
            _ = data.withUnsafeBytes { bytes in
                sqlite3_bind_blob(statement, 3, bytes.baseAddress, Int32(bytes.count), Self.transient)
            }
            if sqlite3_step(statement) == SQLITE_DONE {
                written[entry.id] = entry
            }
            sqlite3_reset(statement)
        }
        _ = sqlite3_exec(database, "COMMIT", nil, nil, nil)
        sqlite3_finalize(statement)
    }

    /// Make sure everything written has reached the disk: an empty sync on the queue (flush 0x10044b21c).
    public func flush() {
        queue.sync {}
    }

    /// Forget everything: the table is emptied and the cache dropped (clear 0x10044b2c8, closure 0x10044b3d0).
    public func clear() {
        queue.sync {
            _ = sqlite3_exec(database, "DELETE FROM entries", nil, nil, nil)
            written = [:]
        }
    }
}
