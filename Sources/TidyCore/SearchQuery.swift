import Foundation

// TidyCore/SearchQuery.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct SearchQuery: Codable, Equatable, Sendable {
    public var text: String
    public var words: [String]
    public var kinds: Swift.Set<TidyCore.FileCategory>
    public var looseKinds: Swift.Set<TidyCore.FileCategory>
    public var looseWords: [String]
    public var narrowing: [String]
    public var themes: Swift.Set<TidyCore.Theme>
    public var askedKinds: Swift.Set<TidyCore.FileCategory>
    public var wordsCanAnswer: Bool
    public var extensions: Set<String>
    public var dates: Foundation.DateInterval?
    public var understood: [String]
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
