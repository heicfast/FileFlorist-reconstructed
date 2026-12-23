// TidyCore/Eyes.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public enum Eyes { /* members from spec */ }

public struct Reading: Codable, Equatable, Sendable {
    public let lines: [String]
    public let heights: [Double]
    public let tops: [Double]
    public let lefts: [Double]
    public let rights: [Double]
    public let confidence: Double
    public init(lines: [String], heights: [Double], tops: [Double], lefts: [Double], rights: [Double], confidence: Double) {
        self.lines = lines
        self.heights = heights
        self.tops = tops
        self.lefts = lefts
        self.rights = rights
        self.confidence = confidence
    }
}
