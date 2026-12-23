// TidyCore/SearchHit.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct SearchHit: Codable, Equatable, Sendable {
    public let item: SearchItem
    public let score: Double
    public let reasons: [String]
    public let moment: Double?
    public init(item: SearchItem, score: Double, reasons: [String], moment: Double?) {
        self.item = item
        self.score = score
        self.reasons = reasons
        self.moment = moment
    }
}
