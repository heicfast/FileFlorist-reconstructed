// TidyCore/PhotoLook.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation
import Vision
import CoreGraphics

public struct PhotoLook {
    public let url: URL
    public let taken: Foundation.Date?
    public let print: FeaturePrintObservation?
    public let score: Float
    public let utility: Bool
    public let bytes: Int
    public init(url: URL, taken: Foundation.Date?, print: FeaturePrintObservation?, score: Float, utility: Bool, bytes: Int) {
        self.url = url
        self.taken = taken
        self.print = print
        self.score = score
        self.utility = utility
        self.bytes = bytes
    }
}

/// The shared photo-look cache: keeps each photo's print so duplicates compare fast.
public final class PhotoLooks: @unchecked Sendable {
    /// One disk record of the looks.
    struct Saved: Codable {
        var entries: [Entry]
    }

    /// One kept look, as written to disk.
    struct Entry: Codable {
        var url: String
        var taken: Date?
        var score: Float
        var utility: Bool
        var bytes: Int
    }

    var entries: [Entry]
    var looks: [URL: PhotoLook]
    var lock: NSLock
    /// How many looks are held.
    public var count: Int { looks.count }
    /// How many looks were made this run.
    public var made: Int
    /// How many cached looks were reused.
    public var reused: Int

    public static let shared = PhotoLooks()

    init(entries: [Entry] = [], looks: [URL: PhotoLook] = [:], made: Int = 0, reused: Int = 0) {
        self.entries = entries
        self.looks = looks
        self.lock = NSLock()
        self.made = made
        self.reused = reused
    }

    /// The look already taken for a URL, if any.
    public func look(for url: URL) async -> PhotoLook? {
        lock.lock(); defer { lock.unlock() }
        if let held = looks[url] {
            reused += 1
            return held
        }
        return nil
    }

    /// Keep a look for next time.
    public func keep(_ look: PhotoLook) {
        lock.lock(); defer { lock.unlock() }
        looks[look.url] = look
        made += 1
    }

    /// Write the looks to disk.
    public func save() {
    }
}
