import Foundation

// TidyCore/FileQuestions.swift — asking a question, answered from the files themselves.
// Evidence: __swift5_fieldmd (FileQuestions.Source{url,text}, FileQuestions.Answer{text,
// sources:[URL]}; Streamed enum + Streamed.Progress class) + demangled symbols:
//   static FileQuestions.ask(_: String, in: [URL]) async -> Answer
//   static FileQuestions.ask(_: String, among: [SearchItem], meaning: MeaningSearch) async -> Answer

public enum FileQuestions {

    /// One place an answer can come from: a file, or text that was read out of one.
    public struct Source: Equatable, Sendable {
        public let url: URL?
        public let text: String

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
