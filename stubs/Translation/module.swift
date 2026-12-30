// stub module Translation (local harness only)
// Shapes as linked by the original binary (ff_fn stub resolution):
//   LanguageAvailability.__allocating_init() -> LanguageAvailability
//   LanguageAvailability.status(from: Locale.Language, to: Locale.Language?) async -> Status
//   LanguageAvailability.Status.installed / .supported
//   TranslationSession.__allocating_init(installedSource: Locale.Language, target: Locale.Language?) -> TranslationSession
//   TranslationSession.translate(String) async throws -> Response
//   TranslationSession.Response.targetText : String
import Foundation

public final class LanguageAvailability {
    public enum Status { case installed, supported, unsupported }
    public init() {}
    public func status(from: Locale.Language, to: Locale.Language?) async -> Status { .installed }
}

public final class TranslationSession {
    public struct Response {
        public var sourceText: String { "" }
        public var targetText: String { "" }
    }
    public init(installedSource: Locale.Language, target: Locale.Language?) {}
    public func translate(_ text: String) async throws -> Response { Response() }
}
