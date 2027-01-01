import Foundation

// TidyCore/SortLog.swift — our own diagnostic, not the original's: one line per
// decision when FLORIST_SORTLOG names a file. The original has no such hook;
// the drive sets the variable for the rebuilt only (launchctl setenv before
// `open -n`, unset after) and keeps the file with its stage artifacts, so the
// two apps' practice trees can be compared decision by decision (run
// 52848335089 left the scanned lease at the practice root as "contract 2026
// 2026-12-30.pdf" where the original files it in Documents under its title —
// the tree alone cannot say which step lost the folder).

/// What the rebuilt decided, one line at a time.
public enum SortLog {
    /// The file the lines go to, when the environment asks for them.
    static let path: String? = ProcessInfo.processInfo.environment["FLORIST_SORTLOG"]
    static let lock = NSLock()

    /// The log's zero: every line carries seconds since the process started.
    static let started = Date.now

    /// Add a line. Without FLORIST_SORTLOG this does nothing at all. Each line
    /// is prefixed with the seconds since launch (to 10 ms) so the pace of the
    /// arrival runs and the reads can be read off the log (run 414 could only
    /// be ordered, not timed).
    public static func note(_ line: String) {
        let elapsed = String(format: "%8.2f ", Date.now.timeIntervalSince(started))
        guard let path, let data = (elapsed + line + "\n").data(using: .utf8) else { return }
        lock.lock()
        defer { lock.unlock() }
        let url = URL(fileURLWithPath: path)
        if FileManager.default.fileExists(atPath: path),
           let handle = try? FileHandle(forWritingTo: url) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: url)
        }
    }

    /// A reading's lines, cut for the log.
    static func brief(_ text: String, to limit: Int = 160) -> String {
        let flat = text.split(whereSeparator: \.isNewline).joined(separator: " / ")
        return String(flat.prefix(limit))
    }
}
