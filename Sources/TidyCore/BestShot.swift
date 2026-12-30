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
    public let best: URL
    public let others: [URL]

    public init(best: URL, others: [URL]) {
        self.best = best
        self.others = others
    }

    /// Every photo in the burst, the best shot first (getter 0x1003665c0:
    /// a fresh array from `best` + `others`).
    public var all: [URL] { [best] + others }

    /// The burst stands for its best shot.
    /// Evidence: TidyCore.SimilarPhotos.id.getter 0x100367874 — a plain copy of
    /// the URL at offset 0, which is `best`.
    public var id: URL { best }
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

    /// The types that make a loose file a photo, for picture judging.
    static let photoTypes: [UTType] = [.jpeg, .png, .heic, .tiff, .rawImage, .webP]

    /// Whether a loose file is a photo by type.
    public static func isPhoto(_ url: URL) -> Bool {
        let plain = url.pathExtension.lowercased()
        if ["jpg", "jpeg", "png", "heic", "tif", "tiff", "raw", "webp"].contains(plain) { return true }
        guard let type = UTType(filenameExtension: plain) else { return false }
        return photoTypes.contains { type.conforms(to: $0) }
    }

    /// Everything one photo's bytes say: when it was taken, how sharp, how pleasing.
    public static func look(at url: URL) async -> PhotoLook {
        if let cached = await PhotoLooks.shared.look(for: url) { return cached }
        return await fresh(url)
    }

    /// Compute a look from scratch, through Vision, and remember it.
    static func fresh(_ url: URL) async -> PhotoLook {
        var score: Float = 0
        var utility = false
        var print: FeaturePrintObservation? = nil
        do {
            let request = CalculateImageAestheticsScoresRequest()
            let observation = try await request.perform(on: url, orientation: nil)
            score = observation.overallScore
            utility = observation.isUtility
        } catch {
            score = 0
            utility = false
        }
        if let held = try? await GenerateImageFeaturePrintRequest().perform(on: url, orientation: nil) {
            print = held
        }
        var taken: Date? = nil
        var bytes: Int = 0
        if let attributes = try? FileManager.default.attributesOfItem(atPath: url.path) {
            taken = (attributes[.creationDate] as? Date)
            bytes = (attributes[.size] as? Int) ?? 0
        }
        let look = PhotoLook(url: url, taken: taken, print: print, score: score, utility: utility, bytes: bytes)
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
        return Array(sets(from: looks).prefix(limit))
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
        return (try? pa.distance(to: pb)).map { $0 < 0.05 } ?? true
    }
}

/// A short video cut from a folder's stills (session 40, continued 19). The
/// three sizes are `public static let`: the export trie has the variables, their
/// getters and the descriptors; the getters 0x1004804f8 / 0x100480500 / 0x100480508
/// return 0x500, 0x2d0 and 0x1e.
public enum HighlightReel {
    public static let width = 1280
    public static let height = 720
    public static let fps: Int32 = 30

    /// 0x100480510 (+ await resumes 0x100480700/77c, suspend resumes 0x1004817e4/
    /// 8d8, await resumes 0x100481f9c/20d8/2144; async function pointer 0x10061c700).
    /// Called by AppModel.make's detached task with the occasion folder's files
    /// minus any " highlights.mp4", the EventCover note as the subtitle and
    /// 30 seconds. Body not yet decoded (REMAINING.md).
    public static func make(from files: [URL], title: String, subtitle: String, to destination: URL,
                            seconds: Double) async throws -> URL { destination }
}

/// The PDF keepsake of an occasion (fieldmd-less enum; AppModel.Keepsake.journal).
public enum Journal {
    /// 0x1004823e4 (+ await resumes 0x100482580/5fc; closure #1 (Still) -> Date
    /// at 0x100483268 sorts the stills; async function pointer 0x10061c730).
    /// Body not yet decoded (REMAINING.md).
    public static func make(from files: [URL], title: String, to destination: URL,
                           calendar: Calendar) async throws -> URL { destination }
}

