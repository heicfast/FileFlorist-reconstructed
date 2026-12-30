// Speech stub (local typecheck harness only — never shipped).
// Signatures from the original binary's GOT imports (macOS 26 Speech API).
import Foundation
import AVFoundation

public protocol SpeechModule: Sendable {}

public struct SpeechTranscriber: SpeechModule {
    public init(locale: Locale, preset: Preset) { fatalError() }
    public init(locale: Locale, transcriptionOptions: Set<TranscriptionOption>,
                reportingOptions: Set<ReportingOption>,
                attributeOptions: Set<ResultAttributeOption>) { fatalError() }
    public struct Preset: Sendable {
        public init() {}
        public static let transcription = Preset()
    }
    public struct TranscriptionOption: Sendable, Hashable { public init() {} }
    public struct ReportingOption: Sendable, Hashable { public init() {} }
    public struct ResultAttributeOption: Sendable, Hashable {
        public static let transcriptionConfidence = ResultAttributeOption()
    }
    public struct Result: Sendable {
        public var text: AttributedString
        public var range: CMTimeRange
    }
    public struct ResultsSequence: AsyncSequence, Sendable {
        public typealias Element = Result
        public struct Iterator: AsyncIteratorProtocol {
            public mutating func next() async throws -> Result? { nil }
        }
        public func makeAsyncIterator() -> Iterator { Iterator() }
    }
    public var results: ResultsSequence { fatalError() }
    public static var isAvailable: Bool { fatalError() }
    public static var installedLocales: [Locale] { get async { fatalError() } }  // async getter on macOS 26 (symbol evidence)
    public static var supportedLocales: [Locale] { get async { fatalError() } }  // async getter on macOS 26 (symbol evidence)
    public static func supportedLocale(equivalentTo locale: Locale) async -> Locale? { fatalError() }
}

public struct SpeechAnalyzer: Sendable {
    public struct Options: Sendable { public init() {} }
    public init(modules: [SpeechModule], options: Options?) { fatalError() }
    public func start<Inputs>(inputSequence: Inputs) async throws
        where Inputs: Sendable, Inputs: AsyncSequence, Inputs.Element == AnalyzerInput { fatalError() }
    @discardableResult
    public func analyzeSequence(from file: AVAudioFile) async throws -> CMTime? { fatalError() }
    public func finalizeAndFinish(through time: CMTime) async throws { fatalError() }
    public func finalizeAndFinishThroughEndOfInput() async throws { fatalError() }
    public func cancelAndFinishNow() async { fatalError() }
    public static func bestAvailableAudioFormat(compatibleWith modules: [SpeechModule]) async -> AVAudioFormat? { fatalError() }
}

public struct AnalyzerInput: Sendable {
    public init(buffer: AVAudioPCMBuffer, bufferStartTime: CMTime?) { fatalError() }
}

public struct AssetInstallationRequest: Sendable {
    public func downloadAndInstall() async throws { fatalError() }
    public var progress: Progress { fatalError() }
}

public struct AssetInventory {
    public struct Status: Equatable, Sendable {
        public static let installed = Status()
        public static let notInstalled = Status()
    }
    public static func assetInstallationRequest(supporting modules: [SpeechModule]) async throws -> AssetInstallationRequest? { fatalError() }
    @discardableResult public static func reserve(locale: Locale) async throws -> Bool { fatalError() }
    public static func status(forModules modules: [SpeechModule]) async -> Status { fatalError() }
}

// The confidence attribute on transcribed runs (AttributeScopes.SpeechAttributes).
// Real SDK name: AttributeScopes.SpeechAttributes.ConfidenceAttribute.
extension AttributeScopes {
    public struct SpeechAttributes: AttributeScope {
        public let confidence: ConfidenceAttribute
        public struct ConfidenceAttribute: AttributedStringKey {
            public typealias Value = Double
            public static var name: String { "confidence" }
        }
    }
    public var speech: SpeechAttributes.Type { SpeechAttributes.self }
}
