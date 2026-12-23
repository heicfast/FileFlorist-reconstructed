// TidyCore/Scoreboard.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct Golden {
    public let file: String
    public let name: String
    public let folder: String
    public let category: String
    public let kind: String?
    public let sure: Bool
    public let summary: String
    public let why: [String]?
    public let model: String
    public let seconds: Double?
    public let signals: String
    public init(file: String, name: String, folder: String, category: String, kind: String?, sure: Bool, summary: String, why: [String]?, model: eV16FoundationModels9GenerableAA18PartiallyGeneratedAdEP_AD015ConvertibleFromH7ContentPWT, seconds: Double?, signals: [String: Double]?) {
        self.file = file
        self.name = name
        self.folder = folder
        self.category = category
        self.kind = kind
        self.sure = sure
        self.summary = summary
        self.why = why
        self.model = model
        self.seconds = seconds
        self.signals = signals
    }
}



public enum Scoreboard { /* members from spec */ }

public struct Truth {
    public let file: String
    public let group: String
    public let category: String?
    public let videoKind: String?
    public let theme: String?
    public let nameHas: [String]?
    public let nameAlsoHas: [String]?
    public let nameAvoids: [String]?
    public let amount: String?
    public let copyOf: String?
    public let datesInPaper: [String]?
    public let sumsInPaper: [String]?
    public init(file: String, group: String, category: String?, videoKind: String?, theme: String?, nameHas: [String]?, nameAlsoHas: [String]?, nameAvoids: [String]?, amount: String?, copyOf: String?, datesInPaper: [String]?, sumsInPaper: [String]?) {
        self.file = file
        self.group = group
        self.category = category
        self.videoKind = videoKind
        self.theme = theme
        self.nameHas = nameHas
        self.nameAlsoHas = nameAlsoHas
        self.nameAvoids = nameAvoids
        self.amount = amount
        self.copyOf = copyOf
        self.datesInPaper = datesInPaper
        self.sumsInPaper = sumsInPaper
    }
}
