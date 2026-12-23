import Foundation

// TidyCore/ReadingGuard.swift — never read a file while it is being written:
// files that were open when a run ended are suspects until proven safe.
// Evidence: __swift5_fieldmd (log/lock/open/handle/suspects) + demangled
// symbols (init(log:remembered:), isSuspect(_:), reading(_:_), shared,
// unfinished(in:), private note(_:_:)).

/// Watches what is being read, and holds back files that look mid-write.
public final class ReadingGuard: @unchecked Sendable {
    /// The log of opens and closes, kept so a crash's files stay suspects.
    let log: URL
    /// One look at the log at a time.
    let lock = NSLock()
    /// How many reads are running per path right now.
    var open: [String: Int] = [:]
    /// The log's own handle, while it is held.
    var handle: FileHandle?
    /// Files that must not be read until they change.
    var suspects: Set<String>

    /// The one guard the app uses, when it has a log to write.
    public static var shared: ReadingGuard?

    /// Start a guard with a log to append to and suspects already known.
    public init(log: URL, remembered: Set<String>) {
        self.log = log
        self.suspects = remembered
        if !FileManager.default.fileExists(atPath: log.path) {
            FileManager.default.createFile(atPath: log.path, contents: nil)
        }
        self.handle = FileHandle(forWritingAtPath: log.path)
    }

    /// Whether a file is on the suspect list: mid-write last time we looked.
    public func isSuspect(_ url: URL) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return suspects.contains(url.path)
    }

    /// Read a file under the guard: counted open, then counted closed.
    public func reading<A>(_ url: URL, _ work: () async throws -> A) async throws -> A {
        lock.lock()
        open[url.path, default: 0] += 1
        lock.unlock()
        note("open", url.path)
        defer {
            lock.lock()
            open[url.path, default: 0] -= 1
            if open[url.path] ?? 0 <= 0 { open[url.path] = nil }
            lock.unlock()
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
            if parts[0] == "open" { counts[parts[1], default: 0] += 1 }
            if parts[0] == "close" { counts[parts[1], default: 0] -= 1 }
        }
        return Set(counts.filter { $0.value > 0 }.keys)
    }

    /// One line in the log, so a crash can be told from a clean run.
    func note(_ what: String, _ path: String) {
        lock.lock()
        defer { lock.unlock() }
        guard let handle else { return }
        try? handle.write(contentsOf: Data("\(what) \(path)\n".utf8))
        try? handle.synchronize()
    }
}
