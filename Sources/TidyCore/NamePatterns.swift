// TidyCore/NamePatterns.swift — the words that say what a file is, per kind

import Foundation

/// How a name comes to say what the file is.
public enum NamePatterns {

    /// The words each kind answers to, in names and in what was read.
    public static let kindsSaid: [FileCategory: Set<String>] = [
        .invoice: ["invoice", "bill", "vat"],
        .receipt: ["receipt", "till"],
        .bankStatement: ["statement", "bank"],
        .taxDocument: ["tax", "return", "self-assessment"],
        .contract: ["contract", "agreement", "terms"],
        .idDocument: ["passport", "licence", "license", "id"],
        .ticket: ["ticket", "boarding", "pass"],
        .resume: ["cv", "resume", "résumé"],
        .studyMaterial: ["notes", "revision", "study", "exam"],
        .document: ["letter", "memo", "report"],
        .screenshot: ["screenshot", "capture"],
        .photo: ["photo", "picture"],
        .graphic: ["logo", "poster", "artwork", "illustration"],
        .spreadsheet: ["spreadsheet", "sheet", "budget"],
        .presentation: ["slides", "deck", "presentation"],
        .ebook: ["book", "novel"],
        .installer: ["installer", "setup"],
        .archive: ["archive", "backup", "zip"],
        .audio: ["podcast", "track", "song", "recording"],
        .video: ["video", "clip", "footage", "film"],
        .code: ["source", "script", "patch"]
    ]

    /// The name, with a kind word added when it lacks one.
    static func apply(_ name: String, category: FileCategory, text: String) -> String {
        // what the kind answers to, together with the basic namer's plain words
        let own = kindsSaid[category] ?? []
        let plain = BasicNamer.kindWords[category].map { [$0.noun] + $0.synonyms } ?? []
        return withKind(name, words: own.union(plain), category: category, text: text)
    }

    /// The name, with the first kind word the text says added when it lacks one.
    static func withKind(_ name: String, words: Set<String>, category: FileCategory, text: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !words.isEmpty else { return trimmed }
        // already says what it is: leave it be
        let lowered = trimmed.lowercased()
        if words.contains(where: lowered.contains) { return trimmed }
        // otherwise the kind word the text says, longest first so full phrases win
        let said = text.lowercased()
        let kind = words.filter { said.contains($0) }.max(by: { $0.count < $1.count })
            ?? BasicNamer.kindWords[category]?.noun ?? ""
        guard !kind.isEmpty else { return trimmed }
        return trimmed.isEmpty ? kind : "\(trimmed) \(kind)"
    }
}
