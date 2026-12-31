import AVFoundation
import Foundation
import CoreGraphics
import Translation
import Vision

// TidyCore/Translator.swift — translating files between your languages.
// FramePicker lives in FramePicker.swift: the frames worth a closer look, and
// whether two videos show the same frames and words.
// Evidence: Translator.translate(_:from:to:) async -> Outcome, Outcome
// translated/needsLanguage/unsupported(String).

public enum Translator {

    /// How one translation ended.
    public enum Outcome: Equatable, Sendable {
        case translated(String)
        case needsLanguage(String)
        case unsupported(String)
    }

    /// Translate a phrase between two languages, one line at a time.
    public static func translate(_ text: String, from source: Locale.Language, to target: Locale.Language) async -> Outcome {
        let languageName = Locale.current.localizedString(forLanguageCode: Locale.current.language.languageCode?.identifier ?? "") ?? "this language"
        let availability = LanguageAvailability()
        let status = await availability.status(from: source, to: target)
        switch status {
        case .installed:
            let session = TranslationSession(installedSource: source, target: target)
            var parts: [String] = []
            for piece in text.components(separatedBy: "\n") {
                let trimmed = piece.trimmingCharacters(in: .whitespaces)
                guard trimmed.contains(where: \.isLetter) else {
                    parts.append(piece)
                    continue
                }
                do {
                    let response = try await session.translate(trimmed)
                    parts.append(response.targetText)
                } catch {
                    parts.append(trimmed)
                }
            }
            return .translated(parts.joined(separator: "\n"))
        case .supported:
            return .needsLanguage("Add " + languageName + " in System Settings › General › Language & Region › Translation Languages, then try again. It translates on this Mac.")
        default:
            return .unsupported("This Mac can't translate " + languageName + " yet.")
        }
    }
}
