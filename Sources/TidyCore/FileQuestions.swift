// TidyCore/FileQuestions.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct Answer: Codable, Equatable, Sendable {
    public let unasked: String
    public let asking: String
    public let allowed: String
    public let some: String
    public let refused: String
    public let unavailable: String
    public let valid: Bool
    public let text: String
    public let sources: [Foundation.URL]
    public let id: Int
    public let lines: [String]?
    public let heights: [Double]?
    public let tops: [Double]?
    public let lefts: [Double]?
    public let rights: [Double]?
    public let confidence: Double?
    public let error: String?
    public init() { }
}

public struct Answer: Codable, Equatable, Sendable {
    public let unasked: String
    public let asking: String
    public let allowed: String
    public let some: String
    public let refused: String
    public let unavailable: String
    public let valid: Bool
    public let text: String
    public let sources: [Foundation.URL]
    public let id: Int
    public let lines: [String]?
    public let heights: [Double]?
    public let tops: [Double]?
    public let lefts: [Double]?
    public let rights: [Double]?
    public let confidence: Double?
    public let error: String?
    public init() { }
}

public enum FileQuestions { /* members from spec */ }

public enum Source: String, Codable, CaseIterable, Sendable {
    case url
    case text
    case appleIntelligence
    case basicRules
    case unchanged
}
