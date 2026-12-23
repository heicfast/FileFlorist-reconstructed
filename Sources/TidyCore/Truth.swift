// TidyCore/Truth.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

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
