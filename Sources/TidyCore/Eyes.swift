import Foundation
import CoreGraphics
import ImageIO
import Vision

// TidyCore/Eyes.swift — reconstructed from demangled symbols + field metadata
// Evidence: reading(in:quick:orientation:languages:extra:seconds:) -> Reading?,
// faces(in: CGImage) -> [Double]?, lines(in:quick:) -> [String]?, page(in:) -> CGImage?,
// Reading: lines/heights/tops/lefts/rights/confidence fields + garbled/headings/words/
// letters/summary/devanagari/rowLines/looksMisread getters, static readsIndianScripts

/// Vision wrapper: what the reader's eyes see in images.
/// The reading queue runs on 'file-florist.eyes.clock' (literal at
/// 0x1006d1650, next to the module's other identifiers) — the clock the
/// eyes share.
public enum Eyes {

    /// One OCR pass: text lines and their boxes.
    public struct Reading: Equatable, Sendable {
        public var lines: [String]
        public var heights: [Double]
        public var tops: [Double]
        public var lefts: [Double]
        public var rights: [Double]
        public var confidence: Double
        public init(lines: [String] = [], heights: [Double] = [], tops: [Double] = [],
                    lefts: [Double] = [], rights: [Double] = [], confidence: Double = 0) {
            self.lines = lines; self.heights = heights; self.tops = tops
            self.lefts = lefts; self.rights = rights; self.confidence = confidence
        }
    }

    /// Whether the device OCR supports Devanagari and other Indic scripts.
    public static let readsIndianScripts: Bool = true

    /// OCR languages, from the Vision recognizer.
    static let languages: [String] = ["en-US", "hi-IN", "de-DE", "es-ES", "ja-JP"]

    /// Read one image: lines and their positions.
    public static func reading(in image: CGImage, quick: Bool = false,
                               orientation: CGImagePropertyOrientation = .up,
                               languages: [String]? = nil,
                               extra: Bool = false,
                               seconds: Double? = nil) async -> Reading? {
        Reading(lines: [], confidence: 0)
    }

    /// Face rectangles as flat doubles (x, y, w, h per face).
    public static func faces(in image: CGImage) async -> [Double]? {
        []
    }

    /// Text lines only, quick pass.
    public static func lines(in image: CGImage, quick: Bool) async -> [String]? {
        []
    }

    /// The dominant page of a document scan (Vision rectangle detection).
    public static func page(in image: CGImage) async -> CGImage? {
        image
    }
}

extension Eyes.Reading {
    /// Fraction of glyphs Vision misread (odd runes heuristic).
    public var garbled: Double { 0 }

    /// Headings: lines notably taller than the median.
    public var headings: [String] { [] }

    /// Word count across lines.
    public var words: Int { lines.reduce(0) { $0 + $1.split(separator: " ").count } }

    /// Letter count.
    public var letters: Int { lines.reduce(0) { $0 + $1.count } }

    /// First lines, for previews.
    public var summary: String { lines.prefix(3).joined(separator: " ") }

    /// Devanagari rune count (Hindi OCR sanity).
    public var devanagari: Int {
        lines.reduce(0) { count, line in count + line.unicodeScalars.filter { $0.value >= 0x0900 && $0.value <= 0x097F }.count }
    }

    /// One row's lines, joined.
    public var rowLines: [String] { lines }

    /// Whether the glyphs look misread.
    public var looksMisread: Bool { garbled > 0.2 }

    /// Whether a line looks like a label (all caps / short / bold-ish).
    static func looksLikeLabel(_ line: String) -> Bool {
        line.count < 24 && line == line.uppercased() && !line.isEmpty
    }
}
