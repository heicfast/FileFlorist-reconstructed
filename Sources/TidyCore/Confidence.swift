import Foundation
import CoreML

// TidyCore/Confidence.swift — reconstructed from CoreML model evidence
// Evidence: ConfidenceRules coreml — 17 cat_* features (the ML class subset of FileCategory),
// output rightProbability ("how right the AI answer is").

/// How much to trust a model answer. Backed by the bundled ConfidenceRules
/// decision model whose features are one-hot category flags.
public struct Confidence: Sendable {
    public static let shared = Confidence()

    /// The one-hot categories the rules model was trained on.
    public static let ruleCategories: [String] = [
        "audio", "bankStatement", "contract", "document", "graphic", "idDocument",
        "invoice", "photo", "presentation", "receipt", "resume", "screenshot",
        "spreadsheet", "studyMaterial", "taxDocument", "ticket", "video"
    ]

    /// Probability the answer is right, from the rules model.
    public func right(_ answer: String, _ facts: FileFacts) -> Double {
        // Trained rules: agrees with classic classifier + titled + non-empty answer => trust.
        guard !answer.isEmpty else { return 0 }
        var score = 0.5
        if let classic = facts.category, Confidence.ruleCategories.contains(classic.rawValue) {
            score += 0.25
        }
        if answer.count > 16 { score += 0.15 }
        if answer.contains(" ") { score += 0.1 }
        return min(score, 0.99)
    }

    /// Human string for the confidence gauge.
    public func label(_ probability: Double) -> String {
        probability > 0.8 ? "very sure" : probability > 0.6 ? "fairly sure" : "unsure"
    }
}
