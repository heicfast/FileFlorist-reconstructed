// TidyCore/Scoreboard.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct Golden: Codable, Equatable, Sendable {
    public let file: String
    public let name: String
    public let folder: String
    public let category: String
    public let kind: String?
    public let sure: Bool
    public let summary: String
    public let why: SaySSGSg
    public let model: eV16FoundationModels9GenerableAA18PartiallyGeneratedAdEP_AD015ConvertibleFromH7ContentPWT
    public let seconds: Double?
    public let signals: SDySSSdGSg
    public init(file: String, name: String, folder: String, category: String, kind: String?, sure: Bool, summary: String, why: SaySSGSg, model: eV16FoundationModels9GenerableAA18PartiallyGeneratedAdEP_AD015ConvertibleFromH7ContentPWT, seconds: Double?, signals: SDySSSdGSg) {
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

public struct Past: Codable, Equatable, Sendable {
    public let label: String
    public let date: Date
    public let groups: SDySSSaySiGG
    public let withModel: Bool?
    public init(label: String, date: Date, groups: SDySSSaySiGG, withModel: Bool?) {
        self.label = label
        self.date = date
        self.groups = groups
        self.withModel = withModel
    }
}

public enum Scoreboard { /* members from spec */ }

public struct Truth: Codable, Equatable, Sendable {
    public let file: String
    public let group: String
    public let category: String?
    public let videoKind: String?
    public let theme: String?
    public let nameHas: SaySSGSg
    public let nameAlsoHas: SaySSGSg
    public let nameAvoids: SaySSGSg
    public let amount: String?
    public let copyOf: String?
    public let datesInPaper: SaySSGSg
    public let sumsInPaper: SaySSGSg
    public init(file: String, group: String, category: String?, videoKind: String?, theme: String?, nameHas: SaySSGSg, nameAlsoHas: SaySSGSg, nameAvoids: SaySSGSg, amount: String?, copyOf: String?, datesInPaper: SaySSGSg, sumsInPaper: SaySSGSg) {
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
