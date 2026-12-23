import Foundation

// TidyCore/Models.swift — data structures reconstructed from field metadata
// TidyCore/Rules.swift — your own filing rules, in your own words

// FileCommand: fields from field metadata
public struct FileCommand: Codable, Equatable, Sendable {
    public var files: String
    public var folder: String
}

/// A rule File Florist offers you, with why it thought of it.
public struct RuleSuggestion: Identifiable, Equatable {
    public let rule: Rule
    public let because: String

    public var id: String { rule.id.uuidString }

    public init(rule: Rule, because: String) {
        self.rule = rule
        self.because = because
    }
}
