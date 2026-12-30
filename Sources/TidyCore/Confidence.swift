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

    /// The confidence model and the rules-only twin, each read once.
    /// Evidence: the one-time initialisers 0x1003b6754 / 0x1003b6788 call the private `load`
    /// with "Confidence" and "ConfidenceRules" and store to the two statics (0x100770510 /
    /// 0x1007704f8); `chance` reads them directly (0x1003ba1f8 / 0x1003ba218), so both are
    /// internal here.
    static let model: MLModel? = load("Confidence")
    static let rulesModel: MLModel? = load("ConfidenceRules")
    static let lock = NSLock()

    /// Reads a model by name: from the bundle, then from "Resources/<name>.mlmodelc" beside
    /// the working directory, then up to six levels above the executable (both
    /// "Resources/<name>.mlmodelc" and "<name>.mlmodelc"), the first file that loads — on the
    /// CPU alone.
    /// Evidence: Confidence.load 0x1003b9864 (2040 B) — `Bundle.main.url(forResource:withExtension:)`
    /// with "mlmodelc" (0x1003b9a50-0x1003b9aa0); `FileManager.default.currentDirectoryPath`
    /// (0x1003b9b64) → `URL(fileURLWithPath:)` → "Resources/" + name + ".mlmodelc"
    /// (0x1003b9bd4-0x1003b9c0c); `CommandLine.arguments.first` (0x1003b9c78) →
    /// `resolvingSymlinksInPath().deletingLastPathComponent()` (0x1003b9cd8 / 0x1003b9cf4), the
    /// six passes (w28 = 6, 0x1003b9d08-0x1003b9e30) each adding "Resources/<name>.mlmodelc"
    /// and "<name>.mlmodelc" and stepping up with `deleteLastPathComponent` (0x1003b9e2c);
    /// `fileExists(atPath:)` (0x1003b9ec0); `MLModelConfiguration()` with `computeUnits = 0`
    /// (`setComputeUnits:` with x2 = 0, 0x1003b9f44 → .cpuOnly) and `try? MLModel(contentsOf:
    /// configuration:)` (0x1003b9f84, the error released 0x1003ba004). No lock is taken here.
    static func load(_ name: String) -> MLModel? {
        var candidates: [URL] = []
        if let bundled = Bundle.main.url(forResource: name, withExtension: "mlmodelc") {
            candidates.append(bundled)
        }
        let working = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        candidates.append(working.appendingPathComponent("Resources/\(name).mlmodelc"))
        if let first = CommandLine.arguments.first {
            var folder = URL(fileURLWithPath: first).resolvingSymlinksInPath().deletingLastPathComponent()
            for _ in 0..<6 {
                candidates.append(folder.appendingPathComponent("Resources/\(name).mlmodelc"))
                candidates.append(folder.appendingPathComponent("\(name).mlmodelc"))
                folder.deleteLastPathComponent()
            }
        }
        for candidate in candidates where FileManager.default.fileExists(atPath: candidate.path) {
            let configuration = MLModelConfiguration()
            configuration.computeUnits = .cpuOnly
            if let model = try? MLModel(contentsOf: candidate, configuration: configuration) {
                return model
            }
        }
        return nil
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

    /// The chance an answer is right, from whichever model is there: the rules-only twin when
    /// asked (falling back to the main model), otherwise the main model.
    /// Evidence: Confidence.chance 0x1003ba1ac (1608 B) — `rulesOnly` (w1) selects `rulesModel`
    /// (0x1003ba1e4-0x1003ba200), a nil falls through to `model` (0x1003ba204-0x1003ba21c),
    /// nil again → nil (0x1003ba698); the signals become `MLFeatureValue(double:)` pairs
    /// (0x1003ba2a4) in a dictionary (capacity 0x36, 0x1003ba248-0x1003ba354) for
    /// `MLDictionaryFeatureProvider(dictionary:)` (0x1003ba37c, a throw → nil 0x1003ba694);
    /// `prediction(from:)` under `lock` (0x1003ba3c0-0x1003ba3f4, a throw → nil); every
    /// `featureNames` entry's `featureValue(for:)` with `type == 6` (.dictionary, 0x1003ba4f8)
    /// has its `dictionaryValue` (0x1003ba508) asked for the key "yes" (0x1003ba55c) and then
    /// the key `NSNumber(value: 1)` (0x1003ba5a8-0x1003ba5b8); the first hit's `doubleValue`
    /// (0x1003ba700 / 0x1003ba764) is returned as is — no cap, no `isOn` test.
    static func chance(_ signals: [String: Double], rulesOnly: Bool) -> Double? {
        let chosen = (rulesOnly ? rulesModel : nil) ?? model
        guard let model = chosen else { return nil }
        let features = Dictionary(uniqueKeysWithValues: signals.map { ($0.key, MLFeatureValue(double: $0.value)) })
        guard let provider = try? MLDictionaryFeatureProvider(dictionary: features) else { return nil }
        lock.lock()
        defer { lock.unlock() }
        guard let prediction = try? model.prediction(from: provider) else { return nil }
        for name in prediction.featureNames {
            guard let value = prediction.featureValue(for: name), value.type == .dictionary else { continue }
            let probabilities = value.dictionaryValue
            // dictionaryValue is [AnyHashable: NSNumber] on the SDK and
            // [AnyHashable: Any] on corelibs: through `as Any` so neither warns.
            if let yes = probabilities["yes"].map({ $0 as Any }) as? NSNumber { return yes.doubleValue }
            if let one = probabilities[1].map({ $0 as Any }) as? NSNumber { return one.doubleValue }
        }
        return nil
    }

    /// Human string for the confidence gauge.
    static func label(_ probability: Double) -> String {
        probability > 0.8 ? "very sure" : probability > 0.6 ? "fairly sure" : "unsure"
    }
}
