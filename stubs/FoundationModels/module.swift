// FoundationModels stub (local typecheck harness only — never shipped).
// API surface taken from the original binary's GOT imports + macOS 26 SDK shapes.
import Foundation
import CoreGraphics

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
    // macOS 26 SDK label (the binary's 0x1004e286c call: `init(sampling:temperature:maximumResponseTokens:)`)
    public init(sampling: SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil) {}
    public enum SamplingMode: Sendable {
        case greedy
        // `random(top:seed:)` (binary 0x1004e27f4: top 30, a UInt64 seed)
        public static func random(top: Int, seed: UInt64?) -> SamplingMode { .greedy }
    }
}

/// macOS 26 SDK shape of the model's errors; the three 26.4 cases the binary
/// knows (0x100753410-0x100753428) only exist for the newer toolchains.
public enum GenerationError: Error, Sendable, Equatable {
    public struct Context: Sendable, Equatable {
        public var debugDescription: String { "" }
        public init(debugDescription: String) {}
    }
    public struct Refusal: Sendable, Equatable {
        public var debugDescription: String { "" }
    }
    case exceededContextWindowSize(context: Context)
    case refusal(context: Context)
    case invalidPrompt(context: Context)
    case decodingFailure(context: Context)
    case assetsNotReady(context: Context)
    #if compiler(>=6.4)
    case unsupportedLanguageOrLocale(context: Context)
    case unsupportedGuide(context: Context)
    case guardrailViolation(context: Context)
    #endif
}

public struct Response<Content>: Sendable where Content: Sendable {
    public let content: Content
}

// macOS 26.4 SDK shapes: images travel as attachments inside a `@PromptBuilder`
// prompt. A result builder cannot be *used* as an attribute from the module it is
// declared in (or from a .swiftmodule on this toolchain), so the sources spell the
// builder's `buildBlock` out — the same call the original's builder closure makes
// (0x1004e4600).
public struct ImageAttachmentContent: Sendable {}
public struct Attachment<Content>: Sendable {
    public init(image: CGImage, orientation: CGImagePropertyOrientation? = nil) {}
}
public struct Prompt: Sendable {
    public init(_ text: String) {}
    public init(_ attachments: [Attachment<ImageAttachmentContent>]) {}
}
public enum PromptBuilder {
    public static func buildBlock(_ text: String) -> Prompt { Prompt(text) }
    public static func buildBlock(_ text: String, _ attachments: [Attachment<ImageAttachmentContent>]) -> Prompt { Prompt(text) }
    public static func buildBlock(_ attachments: [Attachment<ImageAttachmentContent>]) -> Prompt { Prompt(attachments) }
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
    // macOS 26 SDK: includeSchemaInPrompt defaults to true; binary 0x1004e2c00 passes 1.
    public func respond<Content: Sendable>(to prompt: String, generating type: Content.Type, includeSchemaInPrompt: Bool, options: GenerationOptions?) async throws -> Response<Content> {
        fatalError("stub")
    }
    // macOS 26.4 SDK: the @PromptBuilder form with attachments (binary 0x1004e2b54).
    public func respond<Content: Sendable>(generating type: Content.Type, includeSchemaInPrompt: Bool, options: GenerationOptions?, prompt: @Sendable () -> Prompt) async throws -> Response<Content> {
        fatalError("stub")
    }
    public func streamResponse<Content: Generable>(to prompt: String, generating type: Content.Type, includeSchemaInPrompt: Bool, options: GenerationOptions) -> ResponseStream<Content> where Content.PartiallyGenerated: Sendable {
        ResponseStream()
    }
}
