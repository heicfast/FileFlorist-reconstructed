import Foundation
import AVFoundation
import CoreImage
import CoreLocation
import FoundationModels
import ImageIO
import UniformTypeIdentifiers
import Vision

// TidyCore/AppleIntelligence.swift — the on-device model: is it there, and what it's asked
// TidyCore/FileQuestions.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/VideoReader.swift — what a video shows, says, and where it was taken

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

public enum Source: String, Codable, CaseIterable, Sendable {
    case url
    case text
    case appleIntelligence
    case basicRules
    case unchanged
}

struct AIOutline {
    @Guide(description: "A title for the whole set of points")
    let title: String
    @Guide(description: "The points, each one line, in order")
    let parts: [String]
}

struct AISummary {
    @Guide(description: "The points worth saying, each one line")
    let points: [String]
}

struct AIAnswer {
    @Guide(description: "The answer, in plain words, a sentence or two")
    let answer: String
    @Guide(description: "The numbers of the files, in the order they were listed, that the answer comes from")
    let files: [Int]
}

public enum FileQuestions { /* members from spec */ }

public struct Streamed {
    public var start: Double
    public var text: String
}
