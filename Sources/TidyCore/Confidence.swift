import CoreML
import Foundation

// TidyCore/Confidence.swift — how much to trust an answer, from the bundled
// ConfidenceRules model (one-hot category features) and simple signals.
// Evidence: demangled symbols (static isOn, signals(Inputs) -> [String: Double],
// chance(_:rulesOnly:) -> Double?, private load(String) -> MLModel?, lock/model
// statics) + __swift5_fieldmd (Inputs: 14 fields ending nameDoubt).

/// How much to trust an answer: the signals that went in, and the chance that
/// comes out.
public enum Confidence {

    /// Everything one answer depends on, as the confidence model sees it.
    public struct Inputs: Sendable {
        public let facts: FileFacts
        public let content: FileContent
        public let category: FileCategory
        public let reading: (category: FileCategory, certainty: Classifier.Certainty)
        public let judged: Judgement?
        public let known: Bool
        public let headed: Bool
        public let formatKind: Bool
        public let pickedRules: Bool
        public let description: FileDescription?
        public let newName: String
        public let evidenceDoubt: Bool
        public let nameDoubt: Bool

        public init(facts: FileFacts, content: FileContent, category: FileCategory,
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
    public static let ruleCategories: [String] = [
        "audio", "bankStatement", "contract", "document", "graphic", "idDocument",
        "invoice", "photo", "presentation", "receipt", "resume", "screenshot",
        "spreadsheet", "studyMaterial", "taxDocument", "ticket", "video"
    ]

    /// Whether the confidence models are taking part at all.
    static var isOn = true

    /// The loaded ConfidenceRules model, once found.
    static var model: MLModel?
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
    public static func signals(_ inputs: Inputs) -> [String: Double] {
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
    public static func chance(_ signals: [String: Double], rulesOnly: Bool) -> Double? {
        guard isOn, let model = load("ConfidenceRules") else { return nil }
        guard let features = try? MLDictionaryFeatureProvider(dictionary: signals as [String: Any]),
              let prediction = try? model.prediction(from: features),
              let chance = prediction.featureValue(for: "rightProbability")?.doubleValue else {
            return nil
        }
        return rulesOnly ? chance : min(chance, 0.99)
    }

    /// Human string for the confidence gauge.
    public static func label(_ probability: Double) -> String {
        probability > 0.8 ? "very sure" : probability > 0.6 ? "fairly sure" : "unsure"
    }
}
