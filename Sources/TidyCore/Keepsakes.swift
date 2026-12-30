import Foundation
import CoreGraphics
import AVFoundation
import ImageIO
import UniformTypeIdentifiers
import CoreText
/// CoreText's attribute names are CFStrings on the SDK and NSAttributedString.Keys
/// in the harness (which rewrites the two helpers); one spelling for both.
private func ctKey(_ name: CFString) -> NSAttributedString.Key { NSAttributedString.Key(name as String) }
/// CVPixelBuffer's attribute names, spelled as the SDK's String keys.
private func pixelKey(_ name: CFString) -> String { name as String }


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

    /// One line of text centred on `point.x` with its baseline at `point.y`, in a
    /// system font by PostScript name, through Core Text.
    /// Evidence: inlined into every caller (HighlightReel.draw 0x10048be00,
    /// Journal.cover 0x10048e218, drawRoute 0x10048d87c, dayPage 0x10048fde4,
    /// TaxPack.summaryPDF 0x1003a289c) and never emitted on its own:
    /// `CTFontCreateWithName(name, size, nil)`, an attributed string of
    /// kCTFontAttributeName + kCTForegroundColorAttributeName (a third
    /// kCTKernAttributeName on the brand label), `CTLineCreateWithAttributedString`,
    /// `CTLineGetTypographicBounds(line, nil, nil, nil)`, save, the identity
    /// text matrix, `textPosition = (x - width / 2, y)`, `CTLineDraw`, restore.
    static func text(_ string: String, font: String, size: CGFloat, at point: CGPoint, color: CGColor,
                     kern: CGFloat? = nil, in context: CGContext) {
        let font = CTFontCreateWithName(font as CFString, size, nil)
        var attributes: [NSAttributedString.Key: Any] = [ctKey(kCTFontAttributeName): font, ctKey(kCTForegroundColorAttributeName): color]
        if let kern {
            attributes[ctKey(kCTKernAttributeName)] = kern
        }
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attributes))
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        context.saveGState()
        context.textMatrix = .identity
        context.textPosition = CGPoint(x: point.x - width / 2, y: point.y)
        CTLineDraw(line, context)
        context.restoreGState()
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

    /// Cuts a reel of about `seconds` from a folder: the ten best-scored stills
    /// (at most) in their original order, each shown for a slice of the time with
    /// a slow zoom and a drift, cross-faded over 0.7 s, after an opening card
    /// (2.6 s, the title and subtitle) and before a closing card (1.8 s, the
    /// flower, the title and the brand label). Written as H.264 1280x720 at
    /// 30 fps and 6 Mbit/s over `to`, which is removed first. Nothing to show,
    /// a writer that will not start or finish, or a cancelled task all raise
    /// `TidyError.timedOut`.
    /// Evidence: entry 0x100480510 (urls 0x2d8, title 0x2e8/0x2f0, subtitle
    /// 0x2f8/0x300, to 0x308, seconds 0x310) → `Stills.load(from, maxPixels:
    /// 1600, scoring: true)` (0x1004806dc-0x1004806e4, 0x10061c708) → resume (2)
    /// 0x10048077c: empty → the error 0x100480898; `enumerated()` 0x1004807cc
    /// sorted by closure #1 (`element.score >`, the `fcmp`/`b.pl` 0x10047f6a4)
    /// 0x1004807dc, `prefix(10)` (count ≤ 10 keeps the array 0x1004807f4, else
    /// the slice copy 0x10048081c), sorted by closure #2 (`offset <`, 0x10047f8a0)
    /// 0x100480840 and mapped to the stills 0x100480a78-; `each = max((seconds
    /// - 2.6 - 0.2) / Double(count), 2.2)` (0x10048103c-0x100481080), `total =
    /// each * Double(count) + 2.6 + 1.8` (0x100481084-0x1004810c8);
    /// `FileManager.default.removeItem(at:)` 0x100480d80 (thrown as is);
    /// `AVAssetWriter(outputURL:fileType: .mp4)` 0x100480b5d8; the input 0x100480cbc-
    /// 0x100480e9c with `[AVVideoCodecKey: .h264, AVVideoWidthKey: 1280,
    /// AVVideoHeightKey: 720, AVVideoCompressionPropertiesKey:
    /// [AVVideoAverageBitRateKey: 6_000_000, AVVideoExpectedSourceFrameRateKey:
    /// fps]]` (the inner literal `[String: Int32]` 0x1003ab06c); `expectsMediaData
    /// InRealTime = false`; the adaptor 0x100480f10 with `[kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA,
    /// kCVPixelBufferWidthKey: 1280, kCVPixelBufferHeightKey: 720]`; `add`,
    /// `startWriting` (false → `writer.error ?? .timedOut` 0x100481404),
    /// `startSession(atSourceTime: .zero)` 0x1004810dc; `frames = Int(total *
    /// Double(fps))` 0x1004810e0; the loop 0x1004811a0-0x1004813f8: `Task.isCancelled`
    /// → `cancelWriting` + the error 0x1004815fc, `pixelBufferPool` (nil → the
    /// finish 0x1004814c0), `CVPixelBufferPoolCreatePixelBuffer` (a status → the
    /// next frame 0x100481228), lock, `CGContext(data:width:height:bitsPerComponent:
    /// 8, bytesPerRow:, space: CGColorSpace(name: CGColorSpace.sRGB), bitmapInfo:
    /// premultipliedFirst | byteOrder32Little = 0x2002)` 0x1004812b4-0x1004812dc,
    /// `draw(at: Double(frame) / 30, …, titleLength: 2.6, fade: 0.7, total:)`
    /// 0x1004812f0-0x100481340, unlock, `while !input.isReadyForMoreMediaData {
    /// try await Task.sleep(for: .milliseconds(2)) }` (0x100481360, 0x71afd498d0000
    /// as, resumes (3)-(5)), `append(_, withPresentationTime: CMTime(value: Int64(
    /// frame), timescale: 30))` 0x1004813xx; then `markAsFinished`, `await
    /// withCheckedContinuation { writer.finishWriting { $0.resume() } }` (the
    /// block 0x1004823a0, resumes (6)/(7)), `status != .completed` → `writer.error
    /// ?? .timedOut` (0x100482248) and `to` returned.
    public static func make(from urls: [URL], title: String, subtitle: String, to url: URL, seconds: Double) async throws -> URL {
        let stills = await Stills.load(urls, maxPixels: 1600, scoring: true)
        guard !stills.isEmpty else { throw TidyError.timedOut }
        let slides = stills.enumerated().sorted { $0.element.score > $1.element.score }
            .prefix(10).sorted { $0.offset < $1.offset }.map(\.element)
        let each = max((seconds - 2.6 - 0.2) / Double(slides.count), 2.2)
        let total = each * Double(slides.count) + 2.6 + 1.8
        try FileManager.default.removeItem(at: url)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 6_000_000, AVVideoExpectedSourceFrameRateKey: fps],
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            pixelKey(kCVPixelBufferPixelFormatTypeKey): kCVPixelFormatType_32BGRA,
            pixelKey(kCVPixelBufferWidthKey): width, pixelKey(kCVPixelBufferHeightKey): height,
        ])
        writer.add(input)
        if !writer.startWriting() { throw writer.error ?? TidyError.timedOut }
        writer.startSession(atSourceTime: .zero)
        let frames = Int(total * Double(fps))
        for frame in 0 ..< frames {
            if Task.isCancelled {
                writer.cancelWriting()
                throw TidyError.timedOut
            }
            guard let pool = adaptor.pixelBufferPool else { break }
            var buffer: CVPixelBuffer?
            guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == noErr, let buffer else { continue }
            _ = CVPixelBufferLockBaseAddress(buffer, [])
            if let base = CVPixelBufferGetBaseAddress(buffer), let space = CGColorSpace(name: CGColorSpace.sRGB),
               let context = CGContext(data: base, width: width, height: height, bitsPerComponent: 8,
                                       bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: space,
                                       bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) {
                draw(at: Double(frame) / Double(fps), slides: slides, each: each, titleLength: 2.6, fade: 0.7, total: total,
                     title: title, subtitle: subtitle, in: context)
            }
            _ = CVPixelBufferUnlockBaseAddress(buffer, [])
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(2)) }
            _ = adaptor.append(buffer, withPresentationTime: CMTime(value: Int64(frame), timescale: fps))
        }
        input.markAsFinished()
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in writer.finishWriting { done.resume() } }
        if writer.status != .completed { throw writer.error ?? TidyError.timedOut }
        return url
    }

    /// The frame at `at`: the paper, then every slide whose span `[titleLength -
    /// fade + index × each, … + each + fade]` holds `at`, each fading in over
    /// `fade` (the last one also fading out), zooming 1 → 1.08 and drifting
    /// across its overflow (even indices left to right, odd right to left; a
    /// third of them also down by 0.4 of the overflow, the rest by 0.08), clipped
    /// to the frame; then the two cards, each on its own paper rectangle: the
    /// opening one (title in HiraMinProN-W6 54 sumi and subtitle in W3 24 muted,
    /// rising 8 pt over the first 0.8 s) until `titleLength - fade`, fading out
    /// over `fade`; the closing one (flower, title in W3 26 rose, "FILE FLORIST"
    /// in HiraginoSans-W5 11 plum with kern 2.4 at y = 40) fading in from
    /// `total - 0.2` over 0.8 s. The subtitle is not drawn on the closing card
    /// and the title card does not use `title`… (the `title` parameter is drawn
    /// on both cards, the `subtitle` only on the opening one.)
    /// Evidence: draw 0x10048b708 — paper fill 0x10048b7d0-0x10048b804; the slide
    /// loop 0x10048bb28-0x10048baf8 with `start = titleLength - fade + Double(
    /// index) * each` (0x10048bb5c-0x10048bb6c), `end = start + each`, shown
    /// while `start <= at <= end + fade` (0x10048bb74-0x10048bb7c), `p = (at -
    /// start) / (each + fade)`, alpha `smooth((at - start) / fade)` and, for the
    /// last slide only, `× (1 - smooth((at - end) / fade))` (0x10048bb80-
    /// 0x10048bbe0), `smooth(t) = t² (3 - 2t)` on `min(max(t, 0), 1)`; `drift =
    /// index % 2 == 0 ? 0.6 * p - 0.6 : 0.6 - 0.6 * p` (0x10048b92c-0x10048b944),
    /// `lift = index % 3 == 0 ? 0.4 : 0.08` (the divisible-by-3 test
    /// 0x10048b948-0x10048b968), `zoom = 1 + 0.08 * p` (0x10048b97c-0x10048b984),
    /// aspect fit × zoom (0x10048b9a0-0x10048b9e8), the drawn size 0x10048b9ec-
    /// 0x10048ba08, half the overflow 0x10048ba1c-0x10048ba44, clip + `.high`
    /// 0x10048ba48-0x10048ba70, `x = midX - width / 2 + drift × across`, `y =
    /// midY - height / 2 + lift × down` 0x10048ba84-0x10048bac0, `draw(_:in:)`
    /// 0x10048badc; the cards array of (Double, Bool) at x29-0xb8: `(1 - smooth((at
    /// - (titleLength - fade)) / fade), true)` 0x10048bbec-0x10048bc1c and
    /// `(smooth((at - (total - 0.2)) / 0.8), false)` 0x10048bc20-0x10048bc6c, the
    /// rise `smooth(at / 0.8) × 8` 0x10048bcc8-0x10048bd28, the loop 0x10048c2a4
    /// (alpha > 0 → save, alpha, paper fill; true → the opening texts 0x10048c300-
    /// 0x10048c788; false → blossom at (midX, midY + 20) r 26 0x10048bd50-0x10048bd90,
    /// title W3 26 rose at (midX, midY - 40) 0x10048bde0-0x10048c008, label
    /// 0x10048c020-0x10048c270).
    static func draw(at: Double, slides: [Still], each: Double, titleLength: Double, fade: Double, total: Double,
                     title: String, subtitle: String, in context: CGContext) {
        let frame = CGRect(x: 0, y: 0, width: Double(width), height: Double(height))
        context.setFillColor(Ink.paper)
        context.fill(frame)
        for (index, still) in slides.enumerated() {
            let start = titleLength - fade + Double(index) * each
            let end = start + each
            guard start <= at, at <= end + fade else { continue }
            let p = (at - start) / (each + fade)
            var alpha = smooth((at - start) / fade)
            if index == slides.count - 1 {
                alpha *= 1 - smooth((at - end) / fade)
            }
            context.saveGState()
            context.setAlpha(alpha)
            let drift = index % 2 == 0 ? 0.6 * p - 0.6 : 0.6 - 0.6 * p
            let lift = index % 3 == 0 ? 0.4 : 0.08
            let fit = min(frame.width / Double(still.image.width), frame.height / Double(still.image.height)) * (1 + 0.08 * p)
            let width = fit * Double(still.image.width), height = fit * Double(still.image.height)
            let across = (width - frame.width) * 0.5, down = (height - frame.height) * 0.5
            context.saveGState()
            context.clip(to: frame)
            context.interpolationQuality = .high
            context.draw(still.image, in: CGRect(x: frame.midX - width * 0.5 + drift * across,
                                                 y: frame.midY - height * 0.5 + lift * down, width: width, height: height))
            context.restoreGState()
            context.restoreGState()
        }
        let rise = smooth(at / 0.8) * 8
        let cards: [(alpha: Double, opening: Bool)] = [(1 - smooth((at - (titleLength - fade)) / fade), true),
                                                       (smooth((at - (total - 0.2)) / 0.8), false)]
        for card in cards where card.alpha > 0 {
            context.saveGState()
            context.setAlpha(card.alpha)
            context.setFillColor(Ink.paper)
            context.fill(frame)
            if card.opening {
                Ink.text(title, font: "HiraMinProN-W6", size: 54, at: CGPoint(x: frame.midX, y: frame.midY + 6 + rise), color: Ink.sumi, in: context)
                Ink.text(subtitle, font: "HiraMinProN-W3", size: 24, at: CGPoint(x: frame.midX, y: frame.midY - 40 + rise), color: Ink.muted, in: context)
            } else {
                Ink.blossom(at: CGPoint(x: frame.midX, y: frame.midY + 20), radius: 26, in: context)
                Ink.text(title, font: "HiraMinProN-W3", size: 26, at: CGPoint(x: frame.midX, y: frame.midY - 40), color: Ink.rose, in: context)
                Ink.text("FILE FLORIST", font: "HiraginoSans-W5", size: 11, at: CGPoint(x: frame.midX, y: 40), color: Ink.plum, kern: 2.4, in: context)
            }
            context.restoreGState()
        }
    }

    /// `t` eased into place: `t² (3 - 2t)` after clamping to 0...1.
    /// Evidence: folded into every fade above (0x10048bb80, 0x10048bbec,
    /// 0x10048bcc8) and never emitted alone.
    private static func smooth(_ t: Double) -> Double {
        let t = min(max(t, 0), 1)
        return t * t * (3 - 2 * t)
    }
}

/// A printed journal: an A4 PDF with a cover, one page per dozen stills of each
/// day, and the route drawn on the cover when the stills trace 5 km or more.
public enum Journal {
    /// Writes the journal for `from` to `to` and returns it.
    /// Evidence: entry 0x1004823e4 (urls 0x98, title 0xa8, to 0xb8, calendar
    /// 0xc0) → `Stills.load(from, maxPixels: 1100, scoring: false)` (0x1004806e0
    /// pattern, `w1 = 0x44c`, the pointer 0x10061c730) → resume (2) 0x1004825fc:
    /// no still → `TidyError.timedOut` 0x100482834; `CGPDFContextCreateWithURL(to,
    /// nil, [kCGPDFContextTitle: title, kCGPDFContextCreator: "File Florist"])`
    /// (the literal 0x100482618-0x100482700, the call 0x1004827xx) → nil → the
    /// same error 0x1004828f0; `Dictionary(grouping: stills) { calendar.startOfDay(
    /// for: $0.taken ?? .distantFuture) }` (closure #1 0x100483268, grouping
    /// 0x10047fca4) sorted by closure #2 (`$0.key < $1.key`, 0x10047f96c) into an
    /// array 0x100482984; `cover(title:stills:days: calendar: in:)` 0x100482dxx
    /// with `days` = the sorted days' count; per day (`enumerated()` 0x100482a84-
    /// 0x100482abc) the stills in pages of twelve (`stride(from: 0, to: count, by:
    /// 12)` counted 0x100482b18-0x100482b40, each `Array(day.value[$0 ..< min($0 +
    /// 12, count)])` 0x100482b80-0x100482e8c) and `dayPage(number: index + 1, of:
    /// days.count, date: day.key == .distantFuture ? nil : day.key, part: part,
    /// stills: page, title: title, calendar: calendar, in: context)` (the call
    /// 0x100482d9c: number = [sp+0x68] = index + 1 set at 0x100482d14, part = x27
    /// 0-based, the `distantFuture` test 0x100482dec-0x100482df8);
    /// `CGPDFContextClose` 0x1004831xx and `to`.
    public static func make(from urls: [URL], title: String, to url: URL, calendar: Calendar) async throws -> URL {
        let stills = await Stills.load(urls, maxPixels: 1100, scoring: false)
        guard !stills.isEmpty else { throw TidyError.timedOut }
        guard let context = CGContext(url as CFURL, mediaBox: nil, [
            kCGPDFContextTitle: title, kCGPDFContextCreator: "File Florist",
        ] as CFDictionary) else { throw TidyError.timedOut }
        let days = Dictionary(grouping: stills) { calendar.startOfDay(for: $0.taken ?? .distantFuture) }
            .sorted { $0.key < $1.key }
        cover(title: title, stills: stills, days: days.count, calendar: calendar, in: context)
        for (index, day) in days.enumerated() {
            let pages = stride(from: 0, to: day.value.count, by: 12).map { Array(day.value[$0 ..< min($0 + 12, day.value.count)]) }
            for (part, page) in pages.enumerated() {
                dayPage(number: index + 1, of: days.count, date: day.key == .distantFuture ? nil : day.key,
                        part: part, stills: page, title: title, calendar: calendar, in: context)
            }
        }
        context.closePDF()
        return url
    }

    /// OPEN: cover 0x10048dba0 (6824 B). Decoded so far: `CGPDFContextBeginPage
    /// (context, nil)` 0x10048df60; the page `CGRect(x: 0, y: 0, width: 595,
    /// height: 842)` filled with paper 0x10048df8c-0x10048dfc8; the baseline
    /// `page.maxY - 46` = 796 (0x10048dfdc-0x10048dfe8, kept in d13 and spilled
    /// at 0xb8); "FILE FLORIST · JOURNAL" in HiraginoSans-W5 8.5, plum, kern
    /// 1.8, left at (46, 796 - 8) 0x10048dfec-0x10048e2a4 (the x is computed as
    /// `page.width * -0.0 + 46`, 0x10048e270-0x10048e284); the title in
    /// HiraMinProN-W6 34, sumi, left at (46, 796 - 56) 0x10048e2c8-0x10048e4cc;
    /// the parts line in HiraMinProN-W3 13, rose, left at (46, 796 - 84)
    /// 0x10048ee10-0x10048f00c, built as a `[String]` joined by " · " (0x10048ede0-
    /// 0x10048ee04): the dates = the stills' `taken` (two `_consumeAndCreateNew`
    /// 0x10048e5e4/0x10048e608) with `min()` 0x1004833b8 and `max()` 0x1003846dc;
    /// `calendar.isDate(first, inSameDayAs: last)` 0x10048e7ac → one
    /// `formatted(date: .long, time: .omitted)` 0x10048e7e4 else first + " – " +
    /// last (0x10048e828-0x10048e874); `days >= 2` → "\(days) days"
    /// (0x10048e8f8-0x10048e93c); `stills.count == 1 ? "1 picture" : "\(count)
    /// pictures"` (0x10048e984-0x10048e9e8); the located stills as
    /// `[(Double, Double)]` (0x10048ea34-0x10048ec00) with the haversine length
    /// `12742 * atan2(sqrt(h), sqrt(1 - h))`, h = sin(dLat / 2)² + cos(lat₁) cos
    /// (lat₂) sin(dLon / 2)² in radians (0.017453292519943295, 0x10048eb5c-
    /// 0x10048ecd4), `km >= 5` → "\(Int(km)) km" (0x10048ed04-0x10048ed98); a
    /// rule `CGRect(x: 46, y: 796 - 100, width: page.width - 92, height: 0.8)`
    /// filled with a 0.55 copy of an ink (0x10048f028-0x10048f0c0); then when
    /// `points.count >= 3 && km >= 5` `drawRoute(points, stills:, calendar:, in:,
    /// context:)` 0x10048f104-0x10048f154, else `stills.last` (0x10048f168-
    /// 0x10048f210) drawn aspect-fit into a rect inset 0.1 of its height
    /// (0x10048f258-0x10048f400); the flower at `(page.maxX - 46 - 8, 56)`
    /// radius 9 (0x10048f418-0x10048f460); `CGPDFContextEndPage` 0x10048f468.
    /// The panel rects (the 86.0 at 0x10048f128, the 132 / 134 at 0x10048f0dc /
    /// 0x10048f0e8 and the 0.1 inset) are still to be traced. Body still a stub.
        static func cover(title: String, stills: [Still], days: Int, calendar: Calendar, in context: CGContext) {
        fatalError("Journal.cover is not yet reconstructed")
    }

    /// OPEN: dayPage 0x10048f648 (6300 B). Decoded so far: begin page 0x10048fa7c,
    /// paper fill 0x10048fad0; "Day " + number in HiraMinProN-W6 22 left at
    /// (46, page.maxY - 20) 0x10048fb04-0x10048fe5c; the date, when there is one,
    /// `formatted(.dateTime.weekday(.wide).day(.defaultDigits).month(.wide).year(
    /// .defaultDigits))` (0x10048fec0-0x100490008) in W3 13 left at (46, …)
    /// 0x10049004c-0x1004901ec; a HiraginoSans-W5 8.5 line right-aligned at
    /// `page.width - width` 0x100490288-0x100490424; a rule with an alpha copy
    /// 0x100490460-0x1004904e4; the grid `stills.enumerated()` (0x100490940-
    /// 0x100490958) with column `index % 3` and row `index / 3` (0x100490960),
    /// each cell filled white (`CGColorCreateGenericGray(1, 1)`) under a shadow
    /// (blur 4, y -1.5) 0x1004909b0-0x100490a18, inset 5 0x100490a3c-0x100490a58,
    /// clipped 0x100490b34, the image drawn aspect-fit 0x100490bb0, and its time
    /// `formatted(date: .omitted, time: .shortened)` 0x100490508-0x100490698 in
    /// W3 9 centred 13 under the cell 0x1004906e0-0x10049089c; a W3 9 footer at
    /// y = 28 0x100490c50-0x100490e04; end page 0x100490e38. The cell rects, the
    /// rule and the footer text are still to be traced. Body still a stub.
    static func dayPage(number: Int, of: Int, date: Date?, part: Int, stills: [Still], title: String,
                        calendar: Calendar, in context: CGContext) {
        fatalError("Journal.dayPage is not yet reconstructed")
    }

    /// OPEN: drawRoute 0x10048c84c (4948 B). Decoded so far: the latitudes and
    /// longitudes' `min()`/`max()` (0x10038496c ×2, 0x10048cb50) and a mean-
    /// latitude `cos` scale (0x10048cb60-0x10048cba0) project the points into the
    /// rect; four stroked ellipses (0x10048cd1c-0x10048d000, a 0.3 line of an
    /// alpha copy 0x10048cd00-0x10048cd4c) ring the middle; the route is
    /// `addLines(between:)` 0x10048d613 in an alpha copy with line width, cap and
    /// join set (0x10048cfa4-0x10048d00c); one filled ellipse per day
    /// (`calendar.startOfDay` 0x10048d9xx grouping the stills, 0x10048d880-
    /// 0x10048da70); a label in HiraMinProN-W3 10 at offsets -8 / 8 / -12
    /// (0x10048d658-0x10048d6d8) and a second filled ellipse 0x10048e2xx. The
    /// exact projection constants and label text are still to be traced.
    /// Body still a stub.
    static func drawRoute(_ points: [(Double, Double)], stills: [Still], calendar: Calendar, in rect: CGRect, context: CGContext) {
        fatalError("Journal.drawRoute is not yet reconstructed")
    }
}
