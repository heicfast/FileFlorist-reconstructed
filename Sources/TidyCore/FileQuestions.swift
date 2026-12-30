import Foundation
import FoundationModels

// TidyCore/FileQuestions.swift — asking a question, answered from the files themselves.
// Evidence: __swift5_fieldmd (FileQuestions.Source{url,text}, FileQuestions.Answer{text,
// sources:[URL]}; Streamed enum + Streamed.Progress class) + demangled symbols:
//   static FileQuestions.ask(_: String, in: [URL]) async -> Answer
//   static FileQuestions.ask(_: String, among: [SearchItem], meaning: MeaningSearch) async -> Answer

public enum FileQuestions {

    /// One place an answer can come from: a file, or text that was read out of one.
    public struct Source: Equatable, Sendable {
        public var url: URL?
        public var text: String

        public init(url: URL? = nil, text: String) {
            self.url = url
            self.text = text
        }
    }

    /// The answer to one question, with the files it came from.
    public struct Answer: Equatable, Sendable {
        public var text: String
        public var sources: [URL]

        public init(text: String, sources: [URL] = []) {
            self.text = text
            self.sources = sources
        }
    }

    /// Ask a plain-language question about the given files.
    public static func ask(_ question: String, in files: [URL]) async -> Answer {
        Answer(text: "", sources: [])
    }

    /// Ask using the search index, where the words were already found.
    public static func ask(_ question: String, among items: [SearchItem],
                           meaning: MeaningSearch) async -> Answer {
        Answer(text: "", sources: [])
    }

    /// Sum a file up in three points.
    /// Evidence: static FileQuestions.summary(of: String, name: String, in:
    /// String) async -> [String]? (default argument 2 of … — the `in:` locale
    /// parameter defaults); the points feed the InsightPanel's __points field
    /// (ForEach<[String], String, HStack<…>> in the panel's body tree).
    public static func summary(of text: String, name: String,
                               in language: String = Locale.current.identifier) async -> [String]? {
        guard !text.isEmpty else { return nil }
        // Without the model: the first three sentences that carry a fact.
        let sentences = text
            .split(whereSeparator: { $0 == "." || $0 == "。" })
            .map(String.init)
            .filter { !$0.isEmpty && !isQuestion($0) }
        guard !sentences.isEmpty else { return nil }
        let picks = sentences.prefix(3).map { sentence in
            // Keep the sentence tight: one line per point.
            String(sentence.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        }
        return picks.isEmpty ? nil : picks
    }

    /// Whether a string is asking something.
    /// Evidence: static FileQuestions.isQuestion(String) -> Bool.
    public static func isQuestion(_ text: String) -> Bool {
        text.contains("?") || text.contains("？")
    }

    /// The numbers written in a text.
    /// Evidence: static FileQuestions.figures(in: String) -> [String].
    public static func figures(in text: String) -> [String] {
        text.split(whereSeparator: { $0.isWhitespace || $0 == "," || $0 == "\n" })
            .filter { $0.contains(where: { $0.isNumber }) }
            .map(String.init)
    }

    /// The words that carry a text's meaning.
    /// Evidence: static FileQuestions.keywords(String) -> [String].
    public static func keywords(_ text: String) -> [String] {
        let stops: Set<String> = ["the", "a", "of", "and", "to", "in", "is", "it", "was", "for"]
        return text
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map { $0.lowercased() }
            .filter { $0.count > 2 && !stops.contains($0) }
            .map { String($0) }
    }

    /// The stretch of text around a word, for showing where an answer came from.
    /// Evidence: static FileQuestions.passage(of: String, about: String, length: Int) -> String.
    public static func passage(of text: String, about subject: String, length: Int) -> String {
        guard let range = text.range(of: subject, options: .caseInsensitive) else {
            return String(text.prefix(length))
        }
        let start = text.index(range.lowerBound, offsetBy: -length / 2, limitedBy: text.startIndex) ?? text.startIndex
        let end = text.index(range.upperBound, offsetBy: length / 2, limitedBy: text.endIndex) ?? text.endIndex
        return String(text[start..<end])
    }
}
// TidyCore/FileQuestions.swift — @Generable answer shapes (the model's
// generationSchema getters at 0x100416eac / 0x10040f30c / 0x41677c give
// the properties, their descriptions and the guide constraints verbatim).
@Generable
struct AISummary {
    @Guide(description: "Three short points about what the file says, each under 20 words.", .count(3))
    var points: [String]
}

@Generable
struct AIAnswer {
    @Guide(description: "The answer, in one or two short sentences, or exactly: Not in these files.")
    var answer: String
    @Guide(description: "The numbers of the files the answer comes from, like [2].")
    var files: [Int]
}

@Generable
struct AIOutline {
    @Guide(description: "A title for the whole recording, 2 to 6 words.")
    var title: String
    @Guide(description: "One title for each part, in order, 2 to 6 words each.")
    var parts: [String]
}


/// An answer that arrives in pieces.
public enum Streamed {

    /// One piece in flight, and the lock that keeps it whole.
    public final class Progress: @unchecked Sendable {
        let lock = NSLock()
        var value: String?
        var updated = ContinuousClock.now
        var done = false

        public init() {}
    }
}

// TidyCore/RecordingOutline.swift — the titled outline of a recording.
// Evidence: __swift5_fieldmd —
//   RecordingOutline { title: String?, chapters: [Chapter] }
//   RecordingOutline.Chapter { start: Double, title: String, text: String }
// demangled symbols:
//   RecordingOutline.title.getter/setter, .chapters.getter/setter
//   Chapter.start/.title/.text getters+setters (all var-backed stored props),
//   Chapter.id : Double (property descriptor + Identifiable witness —
//   property descriptor for TidyCore.RecordingOutline.Chapter.id : Swift.Double,
//   protocol witness for Swift.Identifiable.id.getter in conformance
//   TidyCore.RecordingOutline.Chapter : Swift.Identifiable) — id is a
//   COMPUTED var returning `start` (the ForEach at the RecordingCard uses
//   ForEach<..., Double, …> keyed by Chapter.ID == Double).
//   static FileQuestions.outline(_ pieces: [SpokenPiece], duration: Double)
//     async -> RecordingOutline (TidyCore.FileQuestions.outline)

/// One chapter of a recording: where it starts, its title, and its words.
public struct RecordingOutline: Sendable, Equatable {

    public struct Chapter: Identifiable, Sendable, Equatable, Hashable {
        /// Where in the recording this chapter begins (seconds).
        public var start: Double
        public var title: String
        public var text: String

        public init(start: Double, title: String, text: String) {
            self.start = start
            self.title = title
            self.text = text
        }

        /// The ForEach key. Evidence: property descriptor
        /// TidyCore.RecordingOutline.Chapter.id : Swift.Double — a var, so the
        /// chapter's identity is its start time.
        public var id: Double { start }
    }

    /// The recording's overall title, when one was worked out.
    public var title: String?
    public var chapters: [Chapter]

    public init(title: String? = nil, chapters: [Chapter] = []) {
        self.title = title
        self.chapters = chapters
    }
}

extension FileQuestions {

    /// Turn a transcription into a titled outline of the recording.
    /// Evidence: static FileQuestions.outline(_: [SpokenPiece], duration: Double)
    /// async -> RecordingOutline.
    public static func outline(_ pieces: [SpokenPiece],
                               duration: Double) async -> RecordingOutline {
        // Group the spoken pieces into chapters: each chapter opens where a
        // new topic starts. Without the model, chapters fall back to
        // time-sliced parts so the outline still shows something.
        guard !pieces.isEmpty else {
            return RecordingOutline(title: nil, chapters: [])
        }
        var chapters: [RecordingOutline.Chapter] = []
        var currentStart = pieces[0].start
        var currentTitle = pieces[0].text
        var currentText = pieces[0].text
        for piece in pieces.dropFirst() {
            // A pause longer than a breath starts a new chapter.
            if piece.start - currentStart > 120 {
                chapters.append(.init(start: currentStart, title: String(currentTitle.prefix(48)), text: currentText))
                currentStart = piece.start
                currentTitle = piece.text
                currentText = piece.text
            } else {
                currentText += " " + piece.text
            }
        }
        chapters.append(.init(start: currentStart, title: String(currentTitle.prefix(48)), text: currentText))
        return RecordingOutline(title: nil, chapters: chapters)
    }
}
