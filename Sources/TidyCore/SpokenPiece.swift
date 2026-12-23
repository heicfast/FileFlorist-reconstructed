// TidyCore/SpokenPiece.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct SpokenPiece: Codable, Equatable, Sendable {
    public let start: Double
    public let text: String
    public init(start: Double, text: String) {
        self.start = start
        self.text = text
    }
}
