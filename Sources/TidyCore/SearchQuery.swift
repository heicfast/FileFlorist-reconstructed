// TidyCore/SearchQuery.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct SearchQuery: Codable, Equatable, Sendable {
    public let text: String
    public let words: [String]
    public let kinds: Swift.Set<TidyCore.FileCategory>
    public let looseKinds: Swift.Set<TidyCore.FileCategory>
    public let looseWords: [String]
    public let narrowing: [String]
    public let themes: Swift.Set<TidyCore.Theme>
    public let askedKinds: Swift.Set<TidyCore.FileCategory>
    public let wordsCanAnswer: Bool
    public let extensions: Set<String>
    public let dates: Foundation.DateInterval?
    public let understood: [String]
    public init(text: String, words: [String], kinds: Swift.Set<TidyCore.FileCategory>, looseKinds: Swift.Set<TidyCore.FileCategory>, looseWords: [String], narrowing: [String], themes: Swift.Set<TidyCore.Theme>, askedKinds: Swift.Set<TidyCore.FileCategory>, wordsCanAnswer: Bool, extensions: Set<String>, dates: Foundation.DateInterval?, understood: [String]) {
        self.text = text
        self.words = words
        self.kinds = kinds
        self.looseKinds = looseKinds
        self.looseWords = looseWords
        self.narrowing = narrowing
        self.themes = themes
        self.askedKinds = askedKinds
        self.wordsCanAnswer = wordsCanAnswer
        self.extensions = extensions
        self.dates = dates
        self.understood = understood
    }
}

public struct SearchQuery: Codable, Equatable, Sendable {
    public let text: String
    public let words: [String]
    public let kinds: Swift.Set<TidyCore.FileCategory>
    public let looseKinds: Swift.Set<TidyCore.FileCategory>
    public let looseWords: [String]
    public let narrowing: [String]
    public let themes: Swift.Set<TidyCore.Theme>
    public let askedKinds: Swift.Set<TidyCore.FileCategory>
    public let wordsCanAnswer: Bool
    public let extensions: Set<String>
    public let dates: Foundation.DateInterval?
    public let understood: [String]
    public init(text: String, words: [String], kinds: Swift.Set<TidyCore.FileCategory>, looseKinds: Swift.Set<TidyCore.FileCategory>, looseWords: [String], narrowing: [String], themes: Swift.Set<TidyCore.Theme>, askedKinds: Swift.Set<TidyCore.FileCategory>, wordsCanAnswer: Bool, extensions: Set<String>, dates: Foundation.DateInterval?, understood: [String]) {
        self.text = text
        self.words = words
        self.kinds = kinds
        self.looseKinds = looseKinds
        self.looseWords = looseWords
        self.narrowing = narrowing
        self.themes = themes
        self.askedKinds = askedKinds
        self.wordsCanAnswer = wordsCanAnswer
        self.extensions = extensions
        self.dates = dates
        self.understood = understood
    }
}
