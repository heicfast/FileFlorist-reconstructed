// TidyCore/Eyes.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public enum Eyes {
    /// Face rectangles and counts from Vision.
    public static func faces(at: CGImage) async -> [String] { [] }
    /// What the pictures in a file look like.
    public static func pictures(of: Any) async -> [String] { [] }
    /// Words Vision reads off images.
    public static func words(on: Any) async -> [String] { [] }
    public struct Reading: Equatable, Sendable { public var id: String = "" } /* members from spec */ }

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


public final class PhotoLooks: Codable, Equatable, Sendable {
    public static let shared = PhotoLooks()
    
    public let store: String
    public let entries: String
    public let loaded: Bool
    public let saving: String
    public let made: Int
    public let reused: Int
    public init(store: String, entries: String, loaded: Bool, saving: String, made: Int, reused: Int) {
        self.store = store
        self.entries = entries
        self.loaded = loaded
        self.saving = saving
        self.made = made
        self.reused = reused
    }
}





/// Vision wrapper used by readers: what the frameworks saw, or nil.
public enum Vision {
    static func labels(in: CGImage, close: Bool) async -> [String]? { [] }
    static func faces(in: CGImage) async -> [String]? { [] }
    static func lines(in: CGImage) async -> [String]? { nil }
}
