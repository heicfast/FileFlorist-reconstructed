// FoundationModels stub (local typecheck harness only — never shipped).
// API surface taken from the original binary's GOT imports + macOS 26 SDK shapes.
import Foundation

public protocol Generable {}

public struct SystemLanguageModel: Sendable {
    public static let `default` = SystemLanguageModel()
    public var capabilities: LanguageModelCapabilities { LanguageModelCapabilities() }
    public var availability: Availability { .available }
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

public struct Response<Content>: Sendable where Content: Sendable {
    public let content: Content
}

public struct LanguageModelSession: Sendable {
    public init(model: SystemLanguageModel = .default, tools: [Any] = [], instructions: String) {}
    public init(model: SystemLanguageModel = .default) {}
    public func respond<Content: Sendable>(to prompt: String, generating type: Content.Type) async throws -> Response<Content> {
        fatalError("stub")
    }
}
