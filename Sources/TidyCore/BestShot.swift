import Foundation
import CoreGraphics
import UniformTypeIdentifiers
import Vision

// TidyCore/BestShot.swift — which photo of a burst is the one to keep
// TidyCore/Models.swift — data structures reconstructed from field metadata
// TidyCore/PhotoLook.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

// SimilarPhotos: fields from field metadata
public struct SimilarPhotos: Codable, Equatable, Sendable {
    public var best: URL
    public var others: String
}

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

public enum BestShot {

    /// The extensions that make a file a photo for picture judging.
    public static let photoExtensions: [String] = ["jpg", "jpeg", "png", "heic", "tif", "tiff", "raw", "webp"]

    /// Whether a loose file is a photo by type.
    public static func isPhoto(_ url: URL) -> Bool {
        photoTypes.contains { url.pathExtension.lowercased() == $0.preferredFilenameExtension?.lowercased() }
    }

    /// Everything one photo's bytes say: when it was taken, how sharp, how pleasing.
    public static func look(at url: URL) async -> PhotoLook {
        if let cached = await PhotoLooks.shared.look(for: url) { return cached }
        return await fresh(url)
    }

    /// Compute a look from scratch, through Vision, and remember it.
    static func fresh(_ url: URL) async -> PhotoLook {
        let request = VNGenerateImageAestheticsScoresRequest()
        let handler = VNImageRequestHandler(url: url, options: [:])
        var score: Float = 0
        var taken: Date? = nil
        var bytes: Int = 0
        try? handler.perform([request])
        if let observation = request.results?.first {
            score = Float(observation.overallScore)
            taken = observation.metadata.creationDate.map { Date(timeIntervalSince1970: $0.timeIntervalSince1970) }
        }
        if let attributes = try? FileManager.default.attributesOfItem(atPath: url.path) {
            taken = taken ?? (attributes[.creationDate] as? Date)
            bytes = (attributes[.size] as? Int) ?? 0
        }
        let look = PhotoLook(url: url, taken: taken, print: nil, score: score, utility: false, bytes: bytes)
        await PhotoLooks.shared.keep(look)
        return look
    }

    /// The best frame of a burst, by score then sharpness, or nil when they can't be told apart.
    public static func best(of urls: [URL]) async -> URL? {
        guard urls.count > 1 else { return urls.first }
        var looks: [PhotoLook] = []
        for url in urls { looks.append(await look(at: url)) }
        guard let winner = looks.max(by: { $0.score != $1.score ? $0.score < $1.score : $0.bytes < $1.bytes }) else { return nil }
        let close = looks.filter { abs($0.score - winner.score) < 0.05 }
        return close.count > 1 && close.map(\.bytes).max() == winner.bytes && close.count == looks.count ? nil : winner.url
    }

    /// Group photo bursts: runs of frames taken moments apart that look near-identical.
    public static func sets(among urls: [URL], limit: Int) async -> [SimilarPhotos] {
        var looks: [PhotoLook] = []
        for url in urls where isPhoto(url) { looks.append(await look(at: url)) }
        return sets(from: looks).prefix(limit)
    }

    /// Gather matching looks into sets, each keeping its best frame as `best`.
    public static func sets(from looks: [PhotoLook]) -> [SimilarPhotos] {
        let sorted = looks.sorted { ($0.taken ?? .distantPast) < ($1.taken ?? .distantPast) }
        var groups: [[PhotoLook]] = []
        for look in sorted {
            if var last = groups.last, let gap = look.taken?.timeIntervalSince(last[0].taken ?? .distantPast), gap < 10,
               similar(last[0], look) {
                last.append(look); groups[groups.count - 1] = last
            } else {
                groups.append([look])
            }
        }
        return groups.filter { $0.count > 1 }.map { group in
            let best = group.max { $0.score != $1.score ? $0.score < $1.score : $0.bytes < $1.bytes }!
            return SimilarPhotos(best: best.url, others: group.map(\.url).filter { $0 != best.url })
        }
    }

    /// Whether two frames are near-identical, by feature print distance.
    static func similar(_ a: PhotoLook, _ b: PhotoLook) -> Bool {
        guard let pa = a.print, let pb = b.print else { return true }
        return pa.distance(to: pb) < 0.05
    }
}

enum HighlightReel {
    static func best(frames: [Double]) async -> [Double] { [] }
}
