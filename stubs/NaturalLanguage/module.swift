// NaturalLanguage stub (local typecheck harness only — never shipped).
import Foundation

public struct NLLanguage: Hashable, Sendable, RawRepresentable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let english = NLLanguage(rawValue: "en")
    public static let japanese = NLLanguage(rawValue: "ja")
    public static let hindi = NLLanguage(rawValue: "hi")
    public static let spanish = NLLanguage(rawValue: "es")
    public static let german = NLLanguage(rawValue: "de")
    public static let french = NLLanguage(rawValue: "fr")
    public static let simplifiedChinese = NLLanguage(rawValue: "zh-Hans")
    public static let undetermined = NLLanguage(rawValue: "und")
    public static let italian = NLLanguage(rawValue: "it")
    public static let portuguese = NLLanguage(rawValue: "pt")
    public static let dutch = NLLanguage(rawValue: "nl")
    public static let traditionalChinese = NLLanguage(rawValue: "zh-Hant")
    public static let korean = NLLanguage(rawValue: "ko")
    public static let russian = NLLanguage(rawValue: "ru")
    public static let arabic = NLLanguage(rawValue: "ar")
    public static let turkish = NLLanguage(rawValue: "tr")
    public static let indonesian = NLLanguage(rawValue: "id")
}

public class NLEmbedding {
    public static func sentenceEmbedding(for language: NLLanguage) -> NLEmbedding? { nil }
    public static func wordEmbedding(for language: NLLanguage) -> NLEmbedding? { nil }
    public static func sentenceEmbeddingValue(for string: String, language: NLLanguage) -> [Double]? { nil }
    public func vector(for string: String) -> [Double]? { nil }
    public func distance(between firstString: String, and secondString: String) -> Double { 0 }
    public func neighbors(for string: String, maximumCount: Int) -> [(String, Double)] { [] }
    public var dimension: Int { 0 }
}

public struct NLTagScheme: Hashable, Sendable, RawRepresentable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let lexicalClass = NLTagScheme(rawValue: "LexicalClass")
    public static let nameType = NLTagScheme(rawValue: "NameType")
    public static let nameTypeOrLexicalClass = NLTagScheme(rawValue: "NameTypeOrLexicalClass")
    public static let lemma = NLTagScheme(rawValue: "Lemma")
    public static let language = NLTagScheme(rawValue: "Language")
    public static let script = NLTagScheme(rawValue: "Script")
    public static let tokenType = NLTagScheme(rawValue: "TokenType")
}
public struct NLTag: Hashable, Sendable, RawRepresentable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let noun = NLTag(rawValue: "Noun")
    public static let verb = NLTag(rawValue: "Verb")
    public static let adjective = NLTag(rawValue: "Adjective")
    public static let personalName = NLTag(rawValue: "PersonalName")
    public static let placeName = NLTag(rawValue: "PlaceName")
    public static let organizationName = NLTag(rawValue: "OrganizationName")
    public static let punctuation = NLTag(rawValue: "Punctuation")
    public static let whitespace = NLTag(rawValue: "Whitespace")
    public static let word = NLTag(rawValue: "Word")
    public static let sentenceTerminator = NLTag(rawValue: "SentenceTerminator")
    public static let other = NLTag(rawValue: "Other")
}
public struct NLTokenUnit: Sendable {
    public static let word = NLTokenUnit()
    public static let sentence = NLTokenUnit()
    public static let paragraph = NLTokenUnit()
    public static let document = NLTokenUnit()
}
public class NLTagger {
    public init(tagSchemes: [NLTagScheme]) { fatalError() }
    public var string: String? { get { fatalError() } set { fatalError() } }
    public func tag(at index: String.Index, unit: NLTokenUnit, scheme: NLTagScheme) -> (NLTag?, Range<String.Index>) { fatalError() }
    public func tags(in range: Range<String.Index>, unit: NLTokenUnit, scheme: NLTagScheme, options: NLTagger.Options) -> [(NLTag?, Range<String.Index>)] { fatalError() }
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let omitPunctuation = Options(rawValue: 1 << 0)
        public static let omitWhitespace = Options(rawValue: 1 << 1)
        public static let omitOther = Options(rawValue: 1 << 2)
        public static let joinNames = Options(rawValue: 1 << 3)
    }
}
public class NLLanguageRecognizer {
    public init() {}
    public var dominantLanguage: NLLanguage? { fatalError() }
    public func processString(_ string: String) {}
    public func languageHypotheses(withMaximum maxHypotheses: Int) -> [NLLanguage: Double] { [:] }
    public func reset() {}
}
public class NLModel {
    public init(mlModel: AnyObject) { fatalError() }
    public init(contentsOf url: URL) throws {}
    public func predictedLabelHypotheses(for string: String, maximumCount: Int) -> [String: Double] { [:] }
}
