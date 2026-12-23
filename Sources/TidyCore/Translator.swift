import AVFoundation
import Foundation
import CoreGraphics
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

    /// Translate a phrase between two languages.
    public static func translate(_ text: String, from source: Locale.Language, to target: Locale.Language) async -> Outcome {
        .unsupported("Translation isn't available right now.")
    }
}

/// Which frames of a video are worth a closer look, and what they carry.
public enum FramePicker {

    /// One sampled frame's own numbers, for picking the steadiest and clearest.
    public struct Sample: Equatable, Sendable {
        public let time: Double
        public let brightness: Double
        public let contrast: Double
        public let detail: Double
        public let small: [UInt8]

        public init(time: Double, brightness: Double, contrast: Double, detail: Double, small: [UInt8]) {
            self.time = time
            self.brightness = brightness
            self.contrast = contrast
            self.detail = detail
            self.small = small
        }
    }

    /// The moments worth sampling in a video of a given length.
    public static func pick(from length: Double, every: Double) -> [Double] {
        guard length > 0, every > 0 else { return [] }
        return stride(from: 0.0, to: length, by: every).map { $0 }
    }

    /// Whether two videos show the same words, by reading a frame of each.
    public static func sameWords(_ first: URL, _ second: URL, seconds: Double) async -> Bool {
        let one = await words(of: first, at: seconds)
        let two = await words(of: second, at: seconds)
        return one == two
    }

    /// The words visible in one frame of a video.
    static func words(of url: URL, at seconds: Double) async -> Set<String> {
        let asset = AVURLAsset(url: url)
        guard let track = try? await asset.loadTracks(withMediaType: .video).first else { return [] }
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        guard let shot = try? generator.copyCGImage(at: CMTime(seconds: seconds, preferredTimescale: 600), actualTime: nil) else { return [] }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .quick
        let handler = VNImageRequestHandler(cgImage: shot, options: [:])
        try? handler.perform([request])
        let words = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        return Set(words.map { $0.lowercased() })
    }
}
