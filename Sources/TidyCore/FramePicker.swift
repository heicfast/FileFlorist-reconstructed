import Foundation
import AVFoundation
import CoreGraphics

// TidyCore/FramePicker.swift — which frames of a video are worth a close look,
// and whether two videos show the same things.
// Evidence: demangled symbols (FramePicker.sample(pixels:at:), stillness,
// pick(_:count:), fingerprint(of:seconds:), sameFrames, sameWords, nested
// Sample: Equatable {time, brightness, contrast, detail, small}) and the
// addresses cited per function below. The type lives in the string-pool file
// map next to VideoReader (Translator.swift's header note).

enum FramePicker {

    /// One frame, shrunk: when it is, how bright, how contrasty, how busy, and
    /// its 32×24 gray thumbnail. Evidence: the value witness table's
    /// initializeWithCopy (0x1005e9770) copies two 16-byte pairs and one bridge
    /// object at +0x20 — four Doubles and a [UInt8]; the look(at:) loop stores
    /// time/brightness/contrast/detail from 0x1005e6330's result and the pixel
    /// buffer at +0x20 (0x1005da198–0x1005da1f8).
    struct Sample: Equatable {
        var time: Double
        var brightness: Double
        var contrast: Double
        var detail: Double
        var small: [UInt8]
    }

    /// A frame reduced to `width`×`height` shades of gray, the way the binary
    /// draws one: an 8-bit device-gray bitmap context over a zeroed pixel array
    /// (CGBitmapContextCreate 0x1005da11c / 0x1005e23ac, bzero 0x1005da118 /
    /// 0x1005e2384), interpolation quality 4 (0x1005da160 / 0x1005e23cc) and the
    /// image drawn into (0, 0, width, height) (CGContextRef.draw(_:in:byTiling:)
    /// 0x1005da180 / 0x1005e23f0). A context that cannot be made yields nil.
    static func gray(_ image: CGImage, width: Int, height: Int) -> [UInt8]? {
        var pixels = [UInt8](repeating: 0, count: width * height)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height,
                                          bitsPerComponent: 8, bytesPerRow: width,
                                          space: CGColorSpaceCreateDeviceGray(),
                                          bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return drawn ? pixels : nil
    }

    /// What a 32×24 gray frame is like. Evidence: sample(pixels:at:)
    /// 0x1005e6330 — brightness = the mean pixel (sum / count, 0x1005e6950),
    /// contrast = sqrt(sum((p − mean)²) / count) (fsqrt 0x1005e6e1c), detail =
    /// the mean absolute difference between every pixel and its right and lower
    /// neighbours (fabd 0x1005e6d8c / 0x1005e6dbc, 32 columns 0x1005d5d68,
    /// 24 rows 0x1005d5de4) divided by count × 2 (lsl #1 0x1005e6e20).
    static func sample(pixels: [UInt8], at time: Double) -> Sample {
        let count = Double(pixels.count)
        let mean = pixels.reduce(0.0) { $0 + Double($1) } / count
        let contrast = (pixels.reduce(0.0) { $0 + (Double($1) - mean) * (Double($1) - mean) } / count).squareRoot()
        var detail = 0.0
        for row in 0..<24 {
            for column in 0..<32 {
                let index = row * 32 + column
                let here = Double(pixels[index])
                if column < 31 { detail += abs(here - Double(pixels[index + 1])) }
                if row < 23 { detail += abs(here - Double(pixels[index + 32])) }
            }
        }
        return Sample(time: time, brightness: mean, contrast: contrast,
                      detail: detail / (count * 2), small: pixels)
    }

    /// How far apart two thumbnails are: the mean absolute pixel difference,
    /// or 255 when they cannot be compared. Evidence: the closure inlined in
    /// stillness (0x1005dfe50) — counts must match and be non-zero
    /// (0x1005dff74; an empty pair takes the same path — the difference loop at
    /// 0x1005e04c4 is a do-while), otherwise 0x406fe00000000000 = 255.0
    /// (0x1005dff80);
    /// otherwise the fabd sum over zip(a, b) divided by the count (0x1005e04e4).
    static func difference(_ a: [UInt8], _ b: [UInt8]) -> Double {
        guard a.count == b.count, !a.isEmpty else { return 255 }
        return zip(a, b).reduce(0.0) { $0 + abs(Double($1.0) - Double($1.1)) } / Double(a.count)
    }

    /// How still a video is, 0…1. Evidence: stillness([Sample]) 0x1005e6e68 —
    /// fewer than two samples give 1 (0x1005e6e70), otherwise the mean change
    /// from each frame to the next (zip, 0x1005dfe50), and max(0, mean / −30 + 1)
    /// (fdiv by −30 0x1005e6f70, fadd 1 0x1005e6f78, fcsel ge 0x1005e6f80).
    static func stillness(_ samples: [Sample]) -> Double {
        guard samples.count >= 2 else { return 1 }
        let changes = zip(samples, samples.dropFirst()).map { difference($0.small, $1.small) }
        let mean = changes.reduce(0.0, +) / Double(changes.count)
        return max(0, mean / -30 + 1)
    }

    /// A frame worth a close look: neither black nor blown out, and with
    /// something in it. Evidence: the filter at the top of pick (0x1005e7008) and
    /// again in the look(at:) task loop (0x1005dbb4c) — brightness ≥ 14
    /// (0x1005e704c), and contrast ≥ 6 when brightness ≤ 225 (0x406c2… = 225.0,
    /// 0x1005e7058–
    /// 0x1005e7064), ≥ 2.5 when it is brighter.
    static func usable(_ sample: Sample) -> Bool {
        sample.brightness >= 14 && sample.contrast >= (sample.brightness > 225 ? 2.5 : 6)
    }

    /// The `count` frames spread most evenly through the usable ones, in time
    /// order. Evidence: pick(_:count:) 0x1005e6f9c — the usable filter first;
    /// the span is max(last.time − first.time, 0.001) (0x1005e7148–0x1005e7160)
    /// and slot k's edges are start + span · k / count, the product before the
    /// quotient (fmul then fdiv, 0x1005e71bc–0x1005e71e0); slot k takes the usable
    /// frames with time ≥ its lower edge and (time < its upper edge or
    /// k == count − 1) (0x1005e7230–
    /// 0x1005e7248); the sharpest of the window wins (max by contrast × detail,
    /// 0x1005e731c–0x1005e739c); a frame within 4 of one already picked is
    /// skipped (0x1005e7420–0x1005e7428); the result is sorted by time
    /// (0x1005d584c).
    static func pick(_ samples: [Sample], count: Int) -> [Sample] {
        let usable = samples.filter { FramePicker.usable($0) }
        guard !usable.isEmpty, count >= 1 else { return [] }
        let start = usable[0].time
        let span = max(usable[usable.count - 1].time - start, 0.001)
        var picked: [Sample] = []
        for slot in 0..<count {
            let lower = start + span * Double(slot) / Double(count)
            let upper = start + span * Double(slot + 1) / Double(count)
            let window = usable.filter { $0.time >= lower && ($0.time < upper || slot == count - 1) }
            guard let best = window.max(by: { $0.contrast * $0.detail < $1.contrast * $1.detail }) else { continue }
            if picked.contains(where: { difference($0.small, best.small) < 4 }) { continue }
            picked.append(best)
        }
        return picked.sorted { $0.time < $1.time }
    }

    /// Twelve 64×48 gray frames of a video, one every twelfth of its length.
    /// Evidence: fingerprint(of:seconds:) 0x1005e2168 and its resumes —
    /// AVURLAsset(url:) + AVAssetImageGenerator(asset:) with
    /// appliesPreferredTrackTransform, maximumSize 320×320 (0x4074… at
    /// 0x1005e2208) and both requested-time tolerances at kCMTimeZero (the
    /// _kCMTimeZero bind at 0x1007530b8); index 0..<12 (0x1005e2438), time =
    /// (index + 0.5) · seconds / 12 at scale 600 (0x1005e2470–0x1005e2484);
    /// image(at:) failures skip the slot (swift_errorRelease 0x1005e2318); the
    /// pixels come from the 64×48 context (0x1005e2368–0x1005e23f8).
    static func fingerprint(of url: URL, seconds: Double) async -> [[UInt8]] {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 320, height: 320)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        var prints: [[UInt8]] = []
        for index in 0..<12 {
            let time = CMTime(seconds: (Double(index) + 0.5) * seconds / 12, preferredTimescale: 600)
            guard let image = try? await generator.image(at: time).image else { continue }
            prints.append(gray(image, width: 64, height: 48) ?? [UInt8](repeating: 0, count: 64 * 48))
        }
        return prints
    }

    /// Whether two fingerprints show the same frames: at least three prints
    /// each (0x1005e2618), and for every pair the mean of its worst tenth — at
    /// least one pixel (0x1005e27cc–0x1005e27e0) — at most 12 shades apart
    /// (fcmp 12.0 0x1005e2934). Evidence: sameFrames([[UInt8]], [[UInt8]])
    /// 0x1005e25ec.
    static func sameFrames(_ a: [[UInt8]], _ b: [[UInt8]]) -> Bool {
        guard a.count >= 3, a.count == b.count else { return false }
        for (pa, pb) in zip(a, b) {
            let differences = zip(pa, pb).map { abs(Double($0) - Double($1)) }.sorted()
            let worst = differences.count >= 20 ? differences.count / 10 : 1
            let tail = differences.suffix(worst)
            if tail.reduce(0.0, +) / Double(tail.count) > 12 { return false }
        }
        return true
    }

    /// The words a frame shows, the way Classifier.plain sees them: only lines
    /// longer than five characters, as a set. Evidence: closure #1 of sameWords
    /// (0x1005dc5bc + resume 0x1005dc65c) — Eyes.lines(in:quick: false) or [],
    /// Classifier.plain over every line (0x10037c220), a count > 5 filter
    /// (0x1005dc77c) and a Set literal.
    static func words(in image: CGImage) async -> Set<String> {
        let read = await Eyes.lines(in: image, quick: false) ?? []
        return Set(read.map(Classifier.plain).filter { $0.count > 5 })
    }

    /// Whether two videos of the same length show the same words. Evidence:
    /// sameWords(_:seconds:) 0x1005e2994 and resumes — two generators with
    /// maximumSize 1280×1280 (0x4094… = 1280.0 at 0x1005e2a4c); frames at 0.2, 0.5 and 0.8 of the
    /// length (0x10074b680); a frame that either video fails to produce is
    /// skipped (0x1005e2cc4); when either word set has two words and both have
    /// one (0x1005e2f28), the shared share must reach 0.85
    /// (0x3feb333333333333 at 0x1005e2f98) or the answer is no.
    static func sameWords(_ a: URL, _ b: URL, seconds: Double) async -> Bool {
        let first = AVAssetImageGenerator(asset: AVURLAsset(url: a))
        first.appliesPreferredTrackTransform = true
        first.maximumSize = CGSize(width: 1280, height: 1280)
        let second = AVAssetImageGenerator(asset: AVURLAsset(url: b))
        second.appliesPreferredTrackTransform = true
        second.maximumSize = CGSize(width: 1280, height: 1280)
        for share in [0.2, 0.5, 0.8] {
            let time = CMTime(seconds: seconds * share, preferredTimescale: 600)
            guard let image = try? await first.image(at: time).image,
                  let other = try? await second.image(at: time).image else { continue }
            let mine = await FramePicker.words(in: image)
            let theirs = await FramePicker.words(in: other)
            if max(mine.count, theirs.count) >= 2, min(mine.count, theirs.count) > 0,
               Double(mine.intersection(theirs).count) / Double(min(mine.count, theirs.count)) < 0.85 {
                return false
            }
        }
        return true
    }
}
