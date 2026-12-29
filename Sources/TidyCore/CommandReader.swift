import Foundation

// TidyCore/CommandReader.swift — reading "Move all 2025 receipts to Taxes 2025"

/// Reads a sentence typed in the command bar and turns it into a filing
/// command: which files, into which folder.
public enum CommandReader {

    /// The shape of a command: "move all <files> to <folder>", either way a
    /// move can be said. Evidence: the one-time initialisation of the static
    /// (0x1003b06f4) hands Regex.init(_regexString:version: 1) the 246-byte
    /// literal at 0x1006d1030 — a regex literal, three captures.
    private static let pattern = #/(?i)^\s*(?:please\s+)?(?:move|put|file|send|sort)\s+(?:all\s+(?:of\s+)?(?:the\s+|my\s+)?|every\s+|the\s+|my\s+)?(.+?)\s+(?:in)?to\s+(?:a\s+folder\s+(?:called\s+|named\s+)?|the\s+folder\s+|folder\s+)?["“]?(.+?)["”]?\s*(?:folder)?\s*[.!]?\s*$"/#

    /// One command read from a sentence, or nil when the sentence isn't one.
    /// Evidence: read(_:) 0x1003b0780 — pattern.wholeMatch(in: text[...]) with
    /// try? (0x1003b0920; no match or an error → nil); the two captures become
    /// Strings trimmed of whitespace (0x1003b0a1c-0x1003b0b58); the folder is
    /// split on "/" (maxSplits Int.max, omitting 1, 0x1003b0b9c), every part made
    /// a String then through NameBuilder.sanitize (0x1003b0be8-0x1003b0bf0), "." and ".." dropped
    /// (0x1003b0c90-0x1003b0d20), joined back with "/" (0x1003b0e3c); the
    /// files phrase and that path must be non-empty (0x1003b0e58-0x1003b0e80);
    /// QueryReader.read(files, now: Date.now, calendar: Calendar.current)
    /// (0x1003b0fa4; Date.now on macOS 12+, else Date()) must not be empty
    /// (0x1003b0fd4-0x1003b1004); then FileCommand(files:path:).
    public static func read(_ text: String) -> FileCommand? {
        guard let held = try? pattern.wholeMatch(in: text[...]) else { return nil }
        let files = String(held.1).trimmingCharacters(in: .whitespaces)
        let folder = String(held.2).trimmingCharacters(in: .whitespaces)
        let path = folder.split(separator: "/", omittingEmptySubsequences: true)
            .map { NameBuilder.sanitize(String($0)) }
            .filter { $0 != "." && $0 != ".." }
            .joined(separator: "/")
        guard !files.isEmpty, !path.isEmpty else { return nil }
        let query = QueryReader.read(files, now: Date.now, calendar: Calendar.current)
        guard !query.isEmpty else { return nil }
        return FileCommand(files: files, folder: path)
    }
}
