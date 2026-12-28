import Foundation

// TidyCore/ReadingGuard.swift — never read a file while it is being written:
// files that were open when a run ended stay suspects until proven safe.
// Evidence: fieldmd (log/lock/open/handle/suspects) + demangled symbols:
//   init(log:remembered:), reading<A>(URL, () async throws -> A) async throws
//   -> A, isSuspect(_:), static unfinished(in:), private note(_:_:), and a
//   computed static shared (getter + setter + modify accessor).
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
    /// Files that must not be read until they change.
    var suspects: Set<String> = []

    /// Where this Mac keeps the app's own working files.
    static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        let folder = base.appendingPathComponent("File Florist", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// The one guard the app uses, when it has a log to write.
    public static var shared: ReadingGuard? {
        get {
            let log = folder.appendingPathComponent("reading.log", isDirectory: false)
            guard FileManager.default.fileExists(atPath: log.path) else { return nil }
            return ReadingGuard(log: log, remembered: unfinished(in: log))
        }
        set {
            if let guard_ = newValue {
                guard_.note("flush", "")
            } else {
                try? FileManager.default.removeItem(at: folder.appendingPathComponent("reading.log", isDirectory: false))
            }
        }
    }

    /// Start a guard with a log to append to and suspects already known.
    init(log: URL, remembered: Set<String>) {
        self.log = log
        self.suspects = remembered
        if !FileManager.default.fileExists(atPath: log.path) {
            _ = FileManager.default.createFile(atPath: log.path, contents: nil)
        }
        handle = FileHandle(forWritingAtPath: log.path)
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
