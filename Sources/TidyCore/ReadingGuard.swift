import Foundation

// TidyCore/ReadingGuard.swift — never read a file while it is being written:
// files that were open when a run ended stay suspects until proven safe.
// Evidence: fieldmd (log/lock/open/handle/suspects) + demangled symbols:
//   init(log:remembered:), reading<A>(URL, () async throws -> A) async throws
//   -> A, isSuspect(_:), static unfinished(in:), private note(_:_:), and a
//   stored static shared (bare accessors + modify accessor).
// reading 0x10055984c (+resumes): lock, note(url.path, "+ "), unlock, work,
// then lock, note(url.path, "- "), unlock on both exits — no suspects change.
// note's body (closure #1, 0x10055a034): open[path, default: 0] += mark ==
// "+ " ? 1 : -1, remove at zero, then truncate(atOffset: 0) when nothing is
// open or write mark + path + "\n"; unfinished 0x10055af84: dropFirst(2),
// starts(with: "+ " / "- "), filter value > 0. ContentReader.readFresh
// (0x1003c87f0) inlines the same lock/note/unlock pairs around open(facts).

/// Watches what is being read, and holds back files that look mid-write.
public final class ReadingGuard: @unchecked Sendable {
    /// The log of opens and closes, kept so a crash's files stay suspects.
    private let log: URL
    /// One look at the log at a time.
    private let lock = NSLock()
    /// How many reads are running per path right now.
    private var open: [String: Int] = [:]
    /// The log's own handle, while it is held.
    private var handle: FileHandle?
    /// Files that must not be read until they change (getter 0x100559ce8;
    /// AppModel.init compares it with the defaults' "filesThatCrashed").
    public var suspects: Set<String> = []

    /// The one guard the app uses: AppModel.init sets it (0x1000148f4) with
    /// the log next to the search index ("reading-now.log") and the paths the
    /// defaults remember under "filesThatCrashed". A plain stored static
    /// (0x100776160; getter 0x100559c14 / setter 0x100559c58 are bare
    /// beginAccess + load/store).
    public static var shared: ReadingGuard?

    /// Start a guard with a fresh log and the suspects already known
    /// (init(log:remembered:) 0x100559d78): the remembered paths are joined
    /// by whatever the old log left open (unfinished(in:), 0x100559e60), then
    /// the old log is removed and a new one created.
    public init(log: URL, remembered: Set<String>) {
        self.log = log
        self.open = [:]
        self.handle = nil
        self.suspects = remembered
        self.suspects.formUnion(ReadingGuard.unfinished(in: log))
        try? FileManager.default.removeItem(at: log)
        _ = FileManager.default.createFile(atPath: log.path, contents: nil, attributes: nil)
        self.handle = try? FileHandle(forWritingTo: log)
    }

    /// Whether a file is on the suspect list: mid-write last time we looked.
    public func isSuspect(_ url: URL) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return suspects.contains(url.path)
    }

    /// Counted open, under the lock, for one path.
    @inline(__always) func opened(_ path: String) {
        lock.lock()
        note(path, "+ ")
        lock.unlock()
    }

    /// Counted close, under the lock, for one path.
    @inline(__always) func closed(_ path: String) {
        lock.lock()
        note(path, "- ")
        lock.unlock()
    }

    /// Read a file under the guard: counted open, then counted closed.
    public func reading<A>(_ url: URL, _ work: () async throws -> A) async throws -> A {
        opened(url.path)
        defer { closed(url.path) }
        return try await work()
    }

    /// The paths a log says were left open, by runs that never closed them.
    /// Each line is "+ <path>" or "- <path>"; what stays counted is unfinished.
    static func unfinished(in log: URL) -> Set<String> {
        guard let text = try? String(contentsOf: log, encoding: .utf8) else { return [] }
        var counts: [String: Int] = [:]
        for line in text.split(separator: "\n") {
            let path = String(line.dropFirst(2))
            if line.starts(with: "+ ") { counts[path, default: 0] += 1 }
            else if line.starts(with: "- ") { counts[path, default: 0] -= 1 }
        }
        return Set(counts.filter { (key: String, value: Int) in value > 0 }.keys)
    }

    /// One counted open ("+ ") or close ("- ") in the log: the count per path is
    /// kept, and the log itself is emptied once nothing is being read.
    private func note(_ path: String, _ mark: String) {
        let _: Void = { () -> () in
            open[path, default: 0] += mark == "+ " ? 1 : -1
            if open[path] == 0 { open[path] = nil }
            guard let handle else { return }
            if open.isEmpty {
                try? handle.truncate(atOffset: 0)
            } else {
                try? handle.write(contentsOf: Data((mark + path + "\n").utf8))
            }
        }()
    }
}
