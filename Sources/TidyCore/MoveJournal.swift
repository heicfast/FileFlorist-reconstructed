import Foundation

// TidyCore/MoveJournal.swift — the journal that keeps every move and undo
// the app has made but not yet written into History, so a crash loses nothing.
//
// Evidence (demangled symbols + fieldmd):
//   final class MoveJournal { let url: URL; private let lock = NSLock();
//     static var current: MoveJournal? (0x100776038); struct Line: Codable
//     { made: HistoryEntry?, undone: UUID? } (CodingKeys made/undone);
//     init(url:) 0x10050f6a4; noteMove(HistoryEntry) 0x10050fe1c;
//     noteUndo(UUID) 0x100510074; private write(Line) 0x10050ff14;
//     clear() 0x100510540; forget(savedIn:) 0x1005106a8;
//     unsaved(knownTo:) 0x10051115c → (moves: [HistoryEntry],
//     undone: Set<UUID>) }. Lines are JSONEncoder output, one per line
//     (the 0x0a appended at 0x10050fff4), appended under the lock.

/// Every move and undo since the last History save, one JSON line each.
public final class MoveJournal: @unchecked Sendable {
    /// The file the lines go to (AppModel hands over moves-journal.jsonl).
    public let url: URL
    /// Only one writer at a time.
    private let lock = NSLock()
    /// The journal the app is keeping right now (set by AppModel.init).
    public static var current: MoveJournal?

    public init(url: URL) {
        self.url = url
        self.lock = NSLock()
    }

    /// One journal line: either a move that was made, or an id that was undone.
    public struct Line: Codable {
        public var made: HistoryEntry?
        public var undone: UUID?

        public init(made: HistoryEntry? = nil, undone: UUID? = nil) {
            self.made = made
            self.undone = undone
        }
    }

    /// A file was moved: note it (0x10050fe1c → write(Line(made: entry))).
    public func noteMove(_ entry: HistoryEntry) {
        write(Line(made: entry, undone: nil))
    }

    /// A move was undone: note it (0x100510074 → write(Line(undone: id))).
    public func noteUndo(_ id: UUID) {
        write(Line(made: nil, undone: id))
    }

    /// Encode the line, add the newline, append it under the lock (0x10050ff14).
    private func write(_ line: Line) {
        guard let data = try? JSONEncoder().encode(line) else { return }
        var bytes = data
        bytes.append(contentsOf: [0x0a])
        lock.lock()
        defer { lock.unlock() }
        // 0x100510164: make sure the file exists, then append to it.
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            _ = FileManager.default.createFile(atPath: url.path, contents: nil)
        }
        guard let handle = try? FileHandle(forWritingTo: url) else { return }
        defer { try? handle.close() }
        _ = try? handle.seekToEnd()
        try? handle.write(contentsOf: bytes)
    }

    /// Forget everything (0x100510540): the file goes away under the lock.
    public func clear() {
        lock.lock()
        defer { lock.unlock() }
        try? FileManager.default.removeItem(at: url)
    }

    /// Drop the lines History already knows about (0x1005106a8): a `made`
    /// line whose entry is saved, and an `undone` line whose saved entry is
    /// no longer marked undone. What is left is rewritten.
    public func forget(savedIn saved: [HistoryEntry]) {
        let known = Dictionary(saved.map { ($0.id, $0.undone) }, uniquingKeysWith: { a, _ in a })
        lock.lock()
        defer { lock.unlock() }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return }
        let kept = text.split(separator: "\n").filter { line in
            guard let line = try? JSONDecoder().decode(Line.self, from: Data(line.utf8)) else { return true }
            if let made = line.made { return known[made.id] == nil }
            if let id = line.undone { return known[id] ?? true }
            return true
        }
        try? (kept.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    /// What History does not know yet (0x10051115c): the moves whose entry is
    /// not saved as-is, and the ids that were undone since.
    public func unsaved(knownTo known: [HistoryEntry]) -> (moves: [HistoryEntry], undone: Set<UUID>) {
        let saved = Dictionary(known.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        lock.lock()
        let text = try? String(contentsOf: url, encoding: .utf8)
        lock.unlock()
        var moves: [HistoryEntry] = []
        var undone: Set<UUID> = []
        guard let text else { return (moves, undone) }
        for line in text.split(separator: "\n") {
            guard let line = try? JSONDecoder().decode(Line.self, from: Data(line.utf8)) else { continue }
            if let made = line.made, saved[made.id] != made { moves.append(made) }
            if let id = line.undone { undone.insert(id) }
        }
        return (moves, undone)
    }
}
