import Foundation
import CoreGraphics
import AVFoundation
import ImageIO
import UniformTypeIdentifiers

// TidyCore/Keepsakes.swift — the two keepsakes (a highlight reel and a printed
// journal) and what they share: the ink palette, the stills they are made of.
// Evidence: __swift5_fieldmd + demangled symbols; the stabs file every function
// below names this file.

/// The palette of the keepsakes: a warm paper, an ink, and four accents.
/// Evidence: one-time initializers 0x10047ff9c (paper), 0x10047fff8 (sumi),
/// 0x100480054 (plum), 0x1004800b0 (rose), 0x10048010c (muted), 0x100480168
/// (vermilion) — each `CGColorCreateSRGB(r, g, b, 1)` with the doubles below,
/// stored at 0x100775f38 / f40 / f50 / f58 / f48 / f60.
enum Ink {
    static let paper = CGColor(red: 0.965, green: 0.949, blue: 0.918, alpha: 1)
    static let sumi = CGColor(red: 0.165, green: 0.153, blue: 0.137, alpha: 1)
    static let plum = CGColor(red: 0.58, green: 0.376, blue: 0.165, alpha: 1)
    static let rose = CGColor(red: 0.663, green: 0.412, blue: 0.18, alpha: 1)
    static let muted = CGColor(red: 0.431, green: 0.404, blue: 0.353, alpha: 1)
    static let vermilion = CGColor(red: 0.784, green: 0.2, blue: 0.165, alpha: 1)

    /// The flower mark: five petals of diameter `radius` around `point` at
    /// 0.6 of the radius, each a 72° step from the top, and a heart of 0.44 of
    /// the radius. Petals (0.97, 0.78, 0.86), heart (0.78, 0.26, 0.42).
    /// Evidence: Ink.blossom(at:radius:in:) 0x100487f34 — five unrolled
    /// CGColorCreateSRGB + CGContextSetFillColorWithColor + CGContextFillEllipseInRect
    /// groups with cos/sin of 90°, 162°, 234°, 306°, 18° (the folded
    /// cos(π/2) = 6.1e-17 at 0x100487f6c), offsets radius × 0.6 and rects of
    /// (x − radius / 2, y − radius / 2, radius, radius), then the heart's
    /// radius × 0.22 and 0.44 (0x1004882b4-0x1004882ec). Called from
    /// HighlightReel.draw 0x10048b708 and Journal.cover 0x10048dba0.
    static func blossom(at point: CGPoint, radius: CGFloat, in context: CGContext) {
        for petal in 0..<5 {
            let angle = Double(petal) * 2 * .pi / 5 + .pi / 2
            let x = point.x + radius * cos(angle) * 0.6
            let y = point.y + radius * sin(angle) * 0.6
            context.setFillColor(CGColor(red: 0.97, green: 0.78, blue: 0.86, alpha: 1))
            context.fillEllipse(in: CGRect(x: x - radius / 2, y: y - radius / 2, width: radius, height: radius))
        }
        context.setFillColor(CGColor(red: 0.78, green: 0.26, blue: 0.42, alpha: 1))
        context.fillEllipse(in: CGRect(x: point.x - radius * 0.22, y: point.y - radius * 0.22,
                                       width: radius * 0.44, height: radius * 0.44))
    }
}

/// One picture or video frame as the keepsakes use it: the file, a thumbnail no
/// larger than the asked size, when and where it was taken, and how good it is.
/// Evidence: field descriptor 0x1006c02a0 (url, image, taken, latitude,
/// longitude, score; the last a Float).
struct Still {
    let url: URL
    let image: CGImage
    let taken: Date?
    let latitude: Double?
    let longitude: Double?
    let score: Float
}

enum Stills {
    /// The movie files a still is taken from (one-time init 0x1004801c0: a
    /// Set built from the small strings "mov", "mp4", "m4v" at 0x1007378f8).
    static let videoTypes: Set<String> = ["mov", "mp4", "m4v"]

    /// Loads every picture and movie in `urls`, in order of taking (a still
    /// without a date last, then by file name), skipping anything else.
    /// Pictures come through ImageIO as thumbnails of at most `maxPixels` on a
    /// side (always made from the full image, turned the right way up); movies
    /// contribute their frame at one second through AVAssetImageGenerator at the
    /// same size. The place and time come from Capture (`photo` for pictures,
    /// `video` for movies) and a missing date from the file's name; the score is
    /// BestShot's when `scoring`, else 0.
    /// Evidence: entry 0x100488318 (urls 0xb8, maxPixels 0xc0, scoring 0x21c),
    /// resume (1) 0x1004884ac: `Task.isCancelled` 0x100488568 → the sort and
    /// return 0x100488cb0; `pathExtension.lowercased()` in `videoTypes`
    /// (0x10048858c-0x100488724); `UTType(filenameExtension:conformingTo: .data)`
    /// 0x1004884f50 against `BestShot.photoTypes` (0x10048864c-0x10048867c);
    /// `CGImageSourceCreateWithURL` 0x10048879c; the options literal
    /// `[kCGImageSourceCreateThumbnailFromImageAlways: true,
    /// kCGImageSourceCreateThumbnailWithTransform: true,
    /// kCGImageSourceThumbnailMaxPixelSize: maxPixels]` (0x1004887b0-0x100488834)
    /// bridged 0x1004888a8; `CGImageSourceCreateThumbnailAtIndex(…, 0, …)`
    /// 0x1004888c4; `Capture.photo` 0x100488938; `taken ?? Capture.inName(url.
    /// deletingPathExtension().lastPathComponent)` 0x1004889b0-0x100488a20 and
    /// `score` 0 when not scoring (0x100488aa4), else `PhotoLooks.shared.look
    /// (for:)` 0x10053d020 → resume (3) 0x100488e38: a cached look's score
    /// (0x100488f38) or `BestShot.fresh` 0x100367fa8 → resume (6) 0x100489878,
    /// `PhotoLooks.keep` 0x100489854 and its score; movies: `AVURLAsset(url:
    /// options: nil)` 0x100488bac, `AVAssetImageGenerator(asset:)`,
    /// `appliesPreferredTrackTransform = true`, `maximumSize` both
    /// `Double(maxPixels)` (0x100488508-0x100488510, 0x100488bf0), `image(at:
    /// CMTime(seconds: 1, preferredTimescale: 600))` 0x100488bfc-0x100488c5c
    /// (errors released 0x10048a1a4), `Capture.video` 0x1003e7b1c → resume (9)
    /// 0x10048a280; the sort by closure #1 0x100480340 (`(taken ??
    /// .distantFuture, url.lastPathComponent) < (…)`, the tuple `<` 0x10047f2e8)
    /// at 0x100488c70, in place.
    static func load(_ urls: [URL], maxPixels: Int, scoring: Bool) async -> [Still] {
        var stills: [Still] = []
        for url in urls {
            if Task.isCancelled { break }
            if videoTypes.contains(url.pathExtension.lowercased()) {
                let asset = AVURLAsset(url: url, options: nil)
                let generator = AVAssetImageGenerator(asset: asset)
                generator.appliesPreferredTrackTransform = true
                generator.maximumSize = CGSize(width: Double(maxPixels), height: Double(maxPixels))
                guard let image = try? await generator.image(at: CMTime(seconds: 1, preferredTimescale: 600)).image else { continue }
                let video = await Capture.video(asset)
                let score = scoring ? await BestShot.look(at: url).score : 0
                stills.append(Still(url: url, image: image,
                                    taken: video.taken ?? Capture.inName(url.deletingPathExtension().lastPathComponent),
                                    latitude: video.latitude, longitude: video.longitude, score: score))
            } else if let type = UTType(filenameExtension: url.pathExtension, conformingTo: .data),
                      BestShot.photoTypes.contains(where: { type.conforms(to: $0) }),
                      let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                      let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: maxPixels,
                      ] as CFDictionary) {
                let photo = Capture.photo(url)
                let score = scoring ? await BestShot.look(at: url).score : 0
                stills.append(Still(url: url, image: image,
                                    taken: photo.taken ?? Capture.inName(url.deletingPathExtension().lastPathComponent),
                                    latitude: photo.latitude, longitude: photo.longitude, score: score))
            }
        }
        stills.sort { ($0.taken ?? .distantFuture, $0.url.lastPathComponent) < ($1.taken ?? .distantFuture, $1.url.lastPathComponent) }
        return stills
    }
}

/// A short video cut from a folder's stills (session 40, continued 19). The
/// three sizes are `public static let`: the export trie has the variables, their
/// getters and the descriptors; the getters 0x1004804f8 / 0x100480500 / 0x100480508
/// return 0x500, 0x2d0 and 0x1e.
/// (The stabs file names Keepsakes.swift for its getters 0x1004804f8 /
/// 0x100480500 / 0x100480508 and its make/draw.)
public enum HighlightReel {
    public static let width = 1280
    public static let height = 720
    public static let fps: Int32 = 30
}
