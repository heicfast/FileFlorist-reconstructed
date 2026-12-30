import CoreML
import Foundation

// TidyCore/Confidence.swift — how much to trust an answer, from the bundled
// ConfidenceRules model (one-hot category features) and simple signals.
// Evidence: demangled symbols (static isOn, signals(Inputs) -> [String: Double],
// chance(_:rulesOnly:) -> Double?, private load(String) -> MLModel?, lock/model
// statics) + __swift5_fieldmd (Inputs: 14 fields ending nameDoubt).

/// How much to trust an answer: the signals that went in, and the chance that
/// comes out.
enum Confidence {

    /// Everything one answer depends on, as the confidence model sees it.
    struct Inputs: Sendable {
        var facts: FileFacts
        var content: FileContent
        var category: FileCategory
        var reading: (category: FileCategory, certainty: Classifier.Certainty)
        var judged: Judgement?
        var known: Bool
        var headed: Bool
        var formatKind: Bool
        var pickedRules: Bool
        var description: FileDescription?
        var newName: String
        var evidenceDoubt: Bool
        var nameDoubt: Bool

        init(facts: FileFacts, content: FileContent, category: FileCategory,
                    reading: (category: FileCategory, certainty: Classifier.Certainty),
                    judged: Judgement?, known: Bool, headed: Bool, formatKind: Bool,
                    pickedRules: Bool, description: FileDescription?, newName: String,
                    evidenceDoubt: Bool, nameDoubt: Bool) {
            self.facts = facts
            self.content = content
            self.category = category
            self.reading = reading
            self.judged = judged
            self.known = known
            self.headed = headed
            self.formatKind = formatKind
            self.pickedRules = pickedRules
            self.description = description
            self.newName = newName
            self.evidenceDoubt = evidenceDoubt
            self.nameDoubt = nameDoubt
        }
    }

    /// The one-hot categories the rules model was trained on.
    static let ruleCategories: [String] = [
        "audio", "bankStatement", "contract", "document", "graphic", "idDocument",
        "invoice", "photo", "presentation", "receipt", "resume", "screenshot",
        "spreadsheet", "studyMaterial", "taxDocument", "ticket", "video"
    ]

    /// Whether the confidence models are taking part at all.
    static var isOn = true

    /// The chance below which a sure answer waits for a person, and its twin
    /// for rules-only runs (when the rules model was loaded). Either can be
    /// overridden through the environment. Evidence: one-time initialization
    /// function for cut 0x1003b62c8 (268 B) / rulesCut 0x1003b63d4 (280 B):
    /// `ProcessInfo.processInfo.environment` (objc_msgSend processInfo /
    /// environment 0x1003b62e8/0x1003b62f8, bridged `[String: String]`
    /// 0x1003b6328), the dictionary `find` for the literal key ("FLORIST_CONFIDENCE_CUT"
    /// 0x1006d1150 / "FLORIST_CONFIDENCE_RULES_CUT" 0x1006d1130) — not found →
    /// the default without any parse (0x1003b63ac/0x1003b64b8: no `Double.init` on
    /// an empty string, so not `?? ""`); found → `Double.init<String>` (0x1003b6390,
    /// specialization 0x1005a7048); nil → default `fmov d0, #0.75` (0x1003b63b4)
    /// / 0x3feccccccccccd = 0.9 (0x1003b64c0-0x1003b64cc); stored to 0x100775e78
    /// / 0x100775e70.
    static let cut = ProcessInfo.processInfo.environment["FLORIST_CONFIDENCE_CUT"].flatMap { Double($0) } ?? 0.75
    static let rulesCut = ProcessInfo.processInfo.environment["FLORIST_CONFIDENCE_RULES_CUT"].flatMap { Double($0) } ?? 0.9

    /// The loaded confidence model, and the rules-only twin. The binary keeps
    /// both behind private discriminators and initialises each once with
    /// `load` (one-time initialisers 0x1003b6754 / 0x1003b6788 call the private
    /// `load` with "Confidence" and "ConfidenceRules" — small strings, 9 and 14 bytes).
    static var model: MLModel?
    // (the binary's symbol carries a private discriminator, yet Tidier.build reads the
    // static directly from another unit — so at least internal here)
    static var rulesModel: MLModel? = load("ConfidenceRules")
    static let lock = NSLock()

    /// Load a model by name from the app bundle, once.
    static func load(_ name: String) -> MLModel? {
        lock.lock()
        defer { lock.unlock() }
        if let model { return model }
        guard let url = Bundle.main.url(forResource: name, withExtension: "mlmodelc") else { return nil }
        let configuration = MLModelConfiguration()
        guard let loaded = try? MLModel(contentsOf: url, configuration: configuration) else { return nil }
        model = loaded
        return loaded
    }

    /// The signals one set of inputs gives off, named for the rules model.
    static func signals(_ inputs: Inputs) -> [String: Double] {
        var signals: [String: Double] = [:]
        for kind in ruleCategories {
            signals["cat_\(kind)"] = inputs.category.rawValue == kind ? 1 : 0
        }
        if inputs.judged != nil { signals["judged"] = 1 }
        if inputs.known { signals["known"] = 1 }
        if inputs.headed { signals["headed"] = 1 }
        if inputs.formatKind { signals["formatKind"] = 1 }
        if inputs.pickedRules { signals["pickedRules"] = 1 }
        if inputs.evidenceDoubt { signals["evidenceDoubt"] = 1 }
        if inputs.nameDoubt { signals["nameDoubt"] = 1 }
        switch inputs.reading.certainty {
        case .weak: signals["reading"] = 0.33
        case .likely: signals["reading"] = 0.66
        case .certain: signals["reading"] = 1
        }
        return signals
    }

    /// The chance an answer is right, from the rules model (or a plain guess).
    static func chance(_ signals: [String: Double], rulesOnly: Bool) -> Double? {
        guard isOn, let model = load("ConfidenceRules") else { return nil }
        guard let features = try? MLDictionaryFeatureProvider(dictionary: signals as [String: Any]),
              let prediction = try? model.prediction(from: features),
              let chance = prediction.featureValue(for: "rightProbability")?.doubleValue else {
            return nil
        }
        return rulesOnly ? chance : min(chance, 0.99)
    }

    /// Human string for the confidence gauge.
    static func label(_ probability: Double) -> String {
        probability > 0.8 ? "very sure" : probability > 0.6 ? "fairly sure" : "unsure"
    }
}
