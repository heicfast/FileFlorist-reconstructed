// TidyCore/ModelJudge.swift — reconstructed from demangled symbols + field metadata
// Evidence: Judgement fields (category/title/date/amount/summary/theme/videoKind/saw/heard/whatItIs/whichOne)
import Foundation

/// The verdict the AI model returns for one file.
public struct Judgement: Codable, Equatable, Sendable {
    public var category: FileCategory?
    public var title: String?
    public var date: Date?
    public var amount: String?
    public var summary: String
    public var theme: Theme?
    public var videoKind: VideoKind?
    public var saw: Bool
    public var heard: Bool
    public var whatItIs: String?
    public var whichOne: String?
    public init(category: FileCategory? = nil, title: String? = nil, date: Date? = nil, amount: String? = nil,
                summary: String = "", theme: Theme? = nil, videoKind: VideoKind? = nil, saw: Bool = false,
                heard: Bool = false, whatItIs: String? = nil, whichOne: String? = nil) {
        self.category = category; self.title = title; self.date = date; self.amount = amount
        self.summary = summary; self.theme = theme; self.videoKind = videoKind
        self.saw = saw; self.heard = heard; self.whatItIs = whatItIs; self.whichOne = whichOne
    }
}

/// Judge that turns a model answer into a `Judgement`, with confidence.
public enum ModelJudge {
    /// Judge a file with the model, keyed by lessons already learned.
    public static func judge(_ facts: FileFacts, _ content: FileContent, wantsName: Bool, lessons: Lessons) async throws -> Judgement? {
        // Confidence model gates the answer (ConfidenceRules coreml evidence)
        nil
    }

    private static func categoryFrom(_ answer: String) -> FileCategory? {
        FileCategory.allCases.first { answer.localizedCaseInsensitiveContains($0.rawValue) }
    }
}
