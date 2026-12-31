import AVFoundation
import Foundation
import CoreGraphics
import Translation
import Vision

// TidyCore/Translator.swift — translating files between your languages.
// Also holds FramePicker (per the string-pool file map): the frames worth a
// closer look, and whether two videos say the same words.
// Evidence: Translator.translate(_:from:to:) async -> Outcome, Outcome
// translated/needsLanguage/unsupported(String); FramePicker.Sample
// time/brightness/contrast/detail/small:[UInt8], FramePicker.sameWords.

public enum Translator {

    /// How one translation ended.
    public enum Outcome: Equatable, Sendable {
        case translated(String)
        case needsLanguage(String)
        case unsupported(String)
    }

    /// Translate a phrase between two languages, one line at a time.
    public static func translate(_ text: String, from source: Locale.Language, to target: Locale.Language) async -> Outcome {
        let languageName = Locale.current.localizedString(forLanguageCode: Locale.current.language.languageCode?.identifier ?? "") ?? "this language"
        let availability = LanguageAvailability()
        let status = await availability.status(from: source, to: target)
        switch status {
        case .installed:
            let session = TranslationSession(installedSource: source, target: target)
            var parts: [String] = []
            for piece in text.components(separatedBy: "\n") {
                let trimmed = piece.trimmingCharacters(in: .whitespaces)
                guard trimmed.contains(where: \.isLetter) else {
                    parts.append(piece)
                    continue
                }
                do {
                    let response = try await session.translate(trimmed)
                    parts.append(response.targetText)
                } catch {
                    parts.append(trimmed)
                }
            }
            return .translated(parts.joined(separator: "\n"))
        case .supported:
            return .needsLanguage("Add " + languageName + " in System Settings › General › Language & Region › Translation Languages, then try again. It translates on this Mac.")
        default:
            return .unsupported("This Mac can't translate " + languageName + " yet.")
        }
    }
}

/// Which frames of a video are worth a closer look, and what they carry.
enum FramePicker {

    /// One sampled frame's own numbers, for picking the steadiest and clearest
    /// (__swift5_fieldmd: time, brightness, contrast, detail, small: [UInt8]).
    struct Sample: Equatable, Sendable {
        let time: Double
        let brightness: Double
        let contrast: Double
        let detail: Double
        let small: [UInt8]

        init(time: Double, brightness: Double, contrast: Double, detail: Double, small: [UInt8]) {
            self.time = time
            self.brightness = brightness
            self.contrast = contrast
            self.detail = detail
            self.small = small
        }
    }

    /// One frame's numbers from its 32 × 24 gray thumbnail (sample(pixels:at:)
    /// 0x1005e6330, 2872 B, vectorised): brightness is the mean of the pixels
    /// (sum 0x1005e6400-0x1005e6950, / Double(count) 0x1005e6950), contrast
    /// the population spread (sum of squared deviations 0x1005e6994-0x1005e6d30,
    /// sqrt(sum / count) 0x1005e6e18-0x1005e6e1c), detail the mean absolute
    /// difference of each pixel with its right neighbour (columns 0-30,
    /// 0x1005d6d70-0x1005d6dbc) and the pixel below (rows 0-22, the row-23
    /// flag 0x1005e6de4-0x1005e6df0) over twice the pixel count (lsl #1,
    /// 0x1005e6e20-0x1005e6e2c); `small` keeps the pixels themselves (stored
    /// 0x1005e6e34). An empty thumbnail traps (0x1005e6d34).
    static func sample(pixels: [UInt8], at time: Double) -> Sample {
        let total = Double(pixels.count)
        let sum: Double = pixels.reduce(0.0) { $0 + Double($1) }
        let brightness = sum / total
        let squares: Double = pixels.reduce(0.0) { (partial: Double, pixel: UInt8) -> Double in
            let gap = Double(pixel) - brightness
            return partial + gap * gap
        }
        let contrast = (squares / total).squareRoot()
        var detail = 0.0
        for row in 0..<24 {
            for column in 0..<32 {
                let index = row * 32 + column
                if column < 31 { detail += abs(Double(pixels[index]) - Double(pixels[index + 1])) }
                if row < 23 { detail += abs(Double(pixels[index]) - Double(pixels[index + 32])) }
            }
        }
        return Sample(time: time, brightness: brightness, contrast: contrast,
                      detail: detail / (2 * total), small: pixels)
    }

    /// How far two thumbnails are apart: the mean absolute difference of their
    /// pixels (the zip-map specialisation 0x1005dfe50 inlined into stillness,
    /// pick and sameFrames): 0 when both are empty (0x1005dff9c), 255 when
    /// their lengths differ (0x1005dff80), else the sum of |a - b| over
    /// Double(count) (0x1005e04b0-0x1005e04e8).
    static func gap(_ one: [UInt8], _ two: [UInt8]) -> Double {
        guard one.count == two.count else { return 255 }
        guard !one.isEmpty else { return 0 }
        return zip(one, two).reduce(0.0) { $0 + abs(Double($1.0) - Double($1.1)) } / Double(one.count)
    }

    /// How still a video is, from the thumbnails of its frames (stillness(_:)
    /// 0x1005e6e68): fewer than two samples answer 1 (0x1005e6f98); otherwise
    /// the mean gap between neighbouring samples (0x1005e6eb8-0x1005e6f68) over
    /// 30 is taken from 1 (0x1005e6f6c-0x1005e6f78) and the answer never drops
    /// below 0 (fcsel 0x1005e6f80).
    static func stillness(_ samples: [Sample]) -> Double {
        guard samples.count >= 2 else { return 1 }
        let gaps = zip(samples, samples.dropFirst()).map { gap($0.small, $1.small) }
        return max(1 - gaps.reduce(0, +) / Double(gaps.count) / 30, 0)
    }

    /// The frames worth a closer look, spread over the video (pick(_:count:)
    /// 0x1005e6f9c): the usable samples keep brightness >= 14 and (brightness
    /// <= 225 ? contrast >= 6 : contrast >= 2.5) (0x1005e703c-0x1005e7064);
    /// no usable sample, no sample or count <= 0 answers [] (0x1005e7104-
    /// 0x1005e7124). span = max(last.time - first.time, 0.001) (0x1005e7134-
    /// 0x1005e7160). For each slot in 0..<count the window runs from first +
    /// span * slot / count (0x1005e71bc-0x1005e71d0) up to, but not including,
    /// first + span * (slot + 1) / count — the last slot including its end
    /// (ccmp 0x1005e7238) — and its best sample is the one with the greatest
    /// contrast * detail (0x1005e731c-0x1005e739c); a best whose thumbnail is
    /// within 4 of an already-picked one's (same length, not empty, mean
    /// difference < 4, 0x1005e73d8-0x1005e7428) is passed over; the answer is
    /// sorted by time (closure #4 0x1005d584c).
    static func pick(_ samples: [Sample], count: Int) -> [Sample] {
        let usable = samples.filter { $0.brightness >= 14 && ($0.brightness <= 225 ? $0.contrast >= 6 : $0.contrast >= 2.5) }
        guard !usable.isEmpty, !samples.isEmpty, count > 0 else { return [] }
        let first = samples[0].time
        let span = max(samples[samples.count - 1].time - first, 0.001)
        var picked: [Sample] = []
        for slot in 0..<count {
            let from = first + span * Double(slot) / Double(count)
            let until = first + span * Double(slot + 1) / Double(count)
            let window = usable.filter { $0.time >= from && ($0.time < until || slot == count - 1) }
            guard let best = window.max(by: { $0.contrast * $0.detail < $1.contrast * $1.detail }) else { continue }
            if picked.contains(where: { other in
                other.small.count == best.small.count && !other.small.isEmpty && gap(other.small, best.small) < 4
            }) { continue }
            picked.append(best)
        }
        return picked.sorted { $0.time < $1.time }
    }

    /// Whether two videos show the same frames (sameFrames(_:_:) 0x1005e25ec):
    /// fewer than three prints, or different counts, answer false (0x1005e2618-
    /// 0x1005e2628); otherwise every pair of thumbnails must be within 12
    /// (0x1005e2930-0x1005e2938).
    static func sameFrames(_ one: [[UInt8]], _ two: [[UInt8]]) -> Bool {
        guard one.count >= 3, one.count == two.count else { return false }
        return zip(one, two).allSatisfy { gap($0, $1) <= 12 }
    }

    /// Twelve 64 × 48 gray thumbnails of a video, one at the middle of each
    /// twelfth (fingerprint(of:seconds:) 0x1005e2168 + resumes 0x1005e2184-
    /// 0x1005e2520): AVAssetImageGenerator(asset:) with
    /// appliesPreferredTrackTransform = true (0x1005e2204), maximumSize 320 ×
    /// 320 (0x1005e2208) and zero tolerance before and after (kCMTimeZero,
    /// 0x1005e2220-0x1005e225c); for index in 0..<12 (bound 0x1005e2540) the
    /// moment is (Double(index) + 0.5) * seconds / 12 (0x1005e226c-0x1005e2280,
    /// 0x1005e2468-0x1005e2480); a frame that throws is skipped (resume (2)
    /// 0x1005e2318), otherwise 3072 zeroed bytes (0x1005e2368) back a 64 × 48
    /// gray context (CGBitmapContextCreate 0x1005e23ac: 64 × 48, 8 bits, 64 a
    /// row), quality 4 (0x1005e23cc), the frame drawn into (0, 0, 64, 48)
    /// (0x1005e23f0), the pixels appended (0x1005e2400-0x1005e241c).
    static func fingerprint(of url: URL, seconds: Double) async -> [[UInt8]] {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 320, height: 320)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        var prints: [[UInt8]] = []
        for index in 0..<12 {
            let moment = (Double(index) + 0.5) * seconds / 12
            guard let shot = try? await generator.image(at: CMTime(seconds: moment, preferredTimescale: 600)).image else {
                continue
            }
            var small = [UInt8](repeating: 0, count: 64 * 48)
            let space = CGColorSpaceCreateDeviceGray()
            guard let context = CGContext(data: &small, width: 64, height: 48, bitsPerComponent: 8, bytesPerRow: 64,
                                          space: space, bitmapInfo: 0) else { continue }
            context.interpolationQuality = .high
            context.draw(shot, in: CGRect(x: 0, y: 0, width: 64, height: 48), byTiling: false)
            prints.append(small)
        }
        return prints
    }

    /// Whether two videos show the same words (sameWords(_:_:seconds:)
    /// 0x1005e2994 + resumes 0x1005e29b0-0x1005e30a0): two async lets hold the
    /// fingerprints; same frames answer true. Otherwise, for each share in
    /// [0.2, 0.5, 0.8] (static array 0x10074b680), VideoReader.frames(of:at:
    /// longestSide:) takes the frame at seconds * share from both (1280,
    /// 0x1005e2a4c-0x1005e2a74, 0x1005e3040-0x1005e30a0) and lines(_:) reads
    /// each; with fewer than two words on either side, or none on one, the
    /// share is passed over (0x1005e2f18-0x1005e2f30), otherwise the words
    /// they share must be at least 0.6 of the smaller count (0x1005e2f8c-
    /// 0x1005e2fa8) — a smaller share answers false at once (0x1005e2fac),
    /// three shares that pass answer true (0x1005e2fb4-0x1005e2fc4).
    static func sameWords(_ first: URL, _ second: URL, seconds: Double) async -> Bool {
        async let one = fingerprint(of: first, seconds: seconds)
        async let two = fingerprint(of: second, seconds: seconds)
        if sameFrames(await one, await two) { return true }
        for share in [0.2, 0.5, 0.8] {
            let marks = [seconds * share]
            let shotsOne = await VideoReader.frames(of: first, at: marks, longestSide: 1280)
            let shotsTwo = await VideoReader.frames(of: second, at: marks, longestSide: 1280)
            guard let a = shotsOne.first, let b = shotsTwo.first else { continue }
            let wordsOne = await lines(a)
            let wordsTwo = await lines(b)
            let most = max(wordsOne.count, wordsTwo.count)
            let least = min(wordsOne.count, wordsTwo.count)
            guard most >= 2, least > 0 else { continue }
            if Double(wordsOne.intersection(wordsTwo).count) / Double(least) < 0.6 { return false }
        }
        return true
    }

    /// The plain words of one frame, six letters or more (lines #1 0x1005dc5bc
    /// + resume (2) 0x1005dc65c): Eyes.lines(in:quick: false) (0x1005dc608),
    /// each line through Classifier.plain (0x1005dc6c0), the words longer than
    /// five letters kept (0x1005dc77c), the rest into a Set (0x1005dc844).
    private static func lines(_ image: CGImage) async -> Set<String> {
        let read = await Eyes.lines(in: image, quick: false) ?? []
        return Set(read.map { Classifier.plain($0) }.filter { $0.count > 5 })
    }
}
