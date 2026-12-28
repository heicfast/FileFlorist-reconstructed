import Foundation

// TidyCore/CommandReader.swift — reading "Move all 2025 receipts to Taxes 2025"

/// Reads a sentence typed in the command bar and turns it into a filing
/// command: which files, into which folder.
public enum CommandReader {

    /// The shape of a command: "move all <files> to <folder>", either way a
    /// move can be said. Two captures: the files, then the folder.
    private static let pattern: Regex<(Substring, Substring, Substring)> = try! Regex(
        #"(?i)^\s*(?:please\s+)?(?:move|put|sort|file|tidy)\s+(?:all\s+(?:of\s+)?|the\s+|my\s+)?(.+?)\s+(?:in)?to\s+(?:the\s+|my\s+|folder\s+)?(.+?)\s*$"#,
        as: (Substring, Substring, Substring).self)

    /// One command read from a sentence, or nil when the sentence isn't one.
    public static func read(_ text: String) -> FileCommand? {
        guard let held = text.firstMatch(of: pattern) else { return nil }
        let files = held.output.1.trimmingCharacters(in: .whitespaces)
        let folder = held.output.2.trimmingCharacters(in: .whitespaces)
        guard !files.isEmpty, !folder.isEmpty else { return nil }
        return FileCommand(files: files, folder: folder)
    }
}
