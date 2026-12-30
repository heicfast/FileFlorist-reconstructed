// FoundationModels stub (local typecheck harness only — never shipped).
// API surface taken from the original binary's GOT imports + macOS 26 SDK shapes.
import Foundation

/// The real protocol is `@Generable`-backed; the macro synthesises the nested
/// `PartiallyGenerated` type, which typecheck.sh synthesizes beside every
/// `@Generable` struct (id + optional properties).
public protocol Generable {
    associatedtype PartiallyGenerated: Sendable
}

public struct SystemLanguageModel: Sendable {
    public static let `default` = SystemLanguageModel()
    public init() {}
    public init(useCase: UseCase, guardrails: Guardrails) {}
    public var capabilities: LanguageModelCapabilities { LanguageModelCapabilities() }
    public var availability: Availability { .available }
    public enum UseCase: Sendable { case general }
    public struct Guardrails: Sendable { public static let permissiveContentTransformations = Guardrails() }
    public enum Availability: Sendable, Equatable {
        case available
        case unavailable(UnavailabilityReason)
    }
    public enum UnavailabilityReason: Sendable {
        case appleIntelligenceNotEnabled
        case modelNotReady
        case deviceNotEligible
    }
}

public struct LanguageModelCapabilities: Sendable {
    public struct Capability: Sendable, Hashable {
        public static var vision: Capability { Capability() }
        public static var textGeneration: Capability { Capability() }
        private init() {}
    }
    public func contains(_ capability: Capability) -> Bool { false }
}

public struct GenerationOptions: Sendable {
    public init(samplingMode: SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil) {}
    public enum SamplingMode: Sendable { case greedy }
}

public struct Response<Content>: Sendable where Content: Sendable {
    public let content: Content
}

public struct Snapshot<Content: Generable> where Content.PartiallyGenerated: Sendable {
    public var content: Content.PartiallyGenerated { fatalError("stub") }
}

public struct ResponseStream<Content>: AsyncSequence where Content: Generable, Content.PartiallyGenerated: Sendable {
    public struct AsyncIterator: AsyncIteratorProtocol {
        // `next()` satisfies both the Swift 6.0 requirement and the 6.2 one
        // (`next(isolation:)`, SE-0421 keeps `next()` as a valid witness).
        public mutating func next() async throws -> Snapshot<Content>? { nil }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
}

public struct LanguageModelSession: Sendable {
    public init(model: SystemLanguageModel = .default, tools: [Any] = [], instructions: String) {}
    public init(model: SystemLanguageModel = .default) {}
    public func respond<Content: Sendable>(to prompt: String, generating type: Content.Type) async throws -> Response<Content> {
        fatalError("stub")
    }
    public func streamResponse<Content: Generable>(to prompt: String, generating type: Content.Type, includeSchemaInPrompt: Bool, options: GenerationOptions) -> ResponseStream<Content> where Content.PartiallyGenerated: Sendable {
        ResponseStream()
    }
}
