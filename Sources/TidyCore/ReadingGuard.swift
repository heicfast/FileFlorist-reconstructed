import Foundation

// TidyCore/ReadingGuard.swift — never read a file while it is being written:
// files that were open when a run ended stay suspects until proven safe.
// Evidence: fieldmd (log/lock/open/handle/suspects) + demangled symbols:
//   init(log:remembered:), reading<A>(URL, () async throws -> A) async throws
//   -> A, isSuspect(_:), static unfinished(in:), private note(_:_:), and a
//   stored static shared (bare accessors + modify accessor).
// unfinished carries two implicit () -> Int autoclosures (the two `?? 0`
// paths) and one (key: String, value: Int) -> Bool filter closure; note and
// the lock work in reading are wrapped in synchronous closures (the lock is
// only ever touched from synchronous contexts).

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
        self.lock = NSLock()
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

    /// Read a file under the guard: counted open, then counted closed.
    public func reading<A>(_ url: URL, _ work: () async throws -> A) async throws -> A {
        // Counted open (the lock is only touched from this synchronous closure).
        let _: Void = { () -> () in
            lock.lock()
            open[url.path, default: 0] += 1
            lock.unlock()
        }()
        note("open", url.path)
        defer {
            // Counted closed again, and off the list once nothing is reading it.
            let _: Void = { () -> () in
                lock.lock()
                open[url.path, default: 0] -= 1
                if open[url.path] ?? 0 <= 0 { open[url.path] = nil }
                suspects.remove(url.path)
                lock.unlock()
            }()
            note("close", url.path)
        }
        return try await work()
    }

    /// The paths a log says were left open, by runs that never closed them.
    public static func unfinished(in log: URL) -> Set<String> {
        guard let text = try? String(contentsOf: log, encoding: .utf8) else { return [] }
        var counts: [String: Int] = [:]
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: " ", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            if parts[0] == "open" { counts[parts[1]] = (counts[parts[1]] ?? 0) + 1 }
            if parts[0] == "close" { counts[parts[1]] = (counts[parts[1]] ?? 0) - 1 }
        }
        return Set(counts.filter { (key: String, value: Int) in value > 0 }.keys)
    }

    /// One line in the log, so a crash can be told from a clean run.
    private func note(_ what: String, _ path: String) {
        let _: Void = { () -> () in
            guard let handle else { return }
            try? handle.write(contentsOf: Data("\(what) \(path)\n".utf8))
            try? handle.synchronize()
        }()
    }
}
