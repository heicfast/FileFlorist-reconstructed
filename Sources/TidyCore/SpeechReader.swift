// TidyCore/SpeechReader.swift — hearing what an audio file says, through the Speech transcriber
import Foundation
import AVFoundation
import Speech

/// One stretch of speech: when it begins, and the words said in it.
public struct SpokenPiece: Hashable, Codable, Sendable {
    public let start: Double
    public let text: String

    public init(start: Double, text: String) {
        self.start = start
        self.text = text
    }
}

public enum SpeechReader {

    /// How much audio the quick pass reads to pick a name: the first ten seconds.
    public static let forNaming: Double = 10

    /// Below this average transcription confidence, the recording counts as unclear.
    public static let leastSureness: Double = 0.35

    /// The locales worth trying, strongest first: the ones you type in.
    static func candidates() async -> [Locale] {
        var seen: Set<String> = []
        var list: [Locale] = []
        for identifier in Locale.preferredLanguages {
            let locale = Locale(identifier: identifier)
            if seen.insert(locale.identifier).inserted { list.append(locale) }
        }
        return Array(list.prefix(4))
    }

    /// The locale that hears this recording best, or nil when none can.
    public static func bestLocale(for url: URL) async -> Locale? {
        guard let file = try? AVAudioFile(forReadingURL: url) else { return nil }
        for locale in await candidates() {
            if await sureness(of: file, locale: locale, seconds: forNaming) != nil { return locale }
        }
        return nil
    }

    /// Transcribe an audio file into spoken pieces, or nil when nothing could be heard.
    public static func segments(of url: URL, longest: Double, firstSeconds: Double?) async -> (segments: [SpokenPiece], duration: Double, whole: Bool)? {
        guard let file = try? AVAudioFile(forReadingURL: url) else { return nil }
        let length = duration(of: file)
        guard length > 0 else { return nil }
        let head = min(firstSeconds ?? longest, length, longest)
        guard head > 0 else { return nil }
        guard let locale = await bestLocale(for: url) else { return nil }
        guard let heard = await hear(file, locale: locale, seconds: head), !heard.isEmpty else { return nil }
        let pieces = heard.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !pieces.isEmpty else { return nil }
        return (pieces, length, head >= length)
    }

    /// How confident the transcriber is about this file in this locale, or nil when it fails.
    public static func sureness(of file: AVAudioFile, locale: Locale, seconds: Double) async -> Double? {
        guard let confidences = try? await confidences(of: file, locale: locale, seconds: seconds) else { return nil }
        guard !confidences.isEmpty else { return 0 }
        return confidences.reduce(0, +) / Double(confidences.count)
    }

    /// Whether a recording's speech couldn't be made out well enough to use.
    public static func unclear(_ url: URL, firstSeconds: Double) async -> Bool {
        guard let file = try? AVAudioFile(forReadingURL: url) else { return true }
        for locale in await candidates() {
            if let sure = await sureness(of: file, locale: locale, seconds: firstSeconds) {
                return sure < leastSureness
            }
        }
        return true
    }

    /// Which stretches of a recording to hear: the whole thing when it's short enough.
    static func stretches(of length: Double, hearing: Double) -> [(start: Double, length: Double)]? {
        guard length > 0, hearing > 0 else { return nil }
        if length <= hearing { return [(0, length)] }
        var parts: [(start: Double, length: Double)] = []
        var start = 0.0
        while start < length {
            let chunk = min(hearing, length - start)
            parts.append((start, chunk))
            start += chunk
        }
        return parts
    }

    /// The length of an audio file in seconds, by its own processing format.
    static func duration(of file: AVAudioFile) -> Double {
        guard file.processingFormat.sampleRate > 0 else { return 0 }
        return Double(file.length) / file.processingFormat.sampleRate
    }

    /// Bring a transcriber up in a locale, waiting for its assets to be ready.
    static func prepare(_ locale: Locale, _ transcriber: SpeechTranscriber) async -> Bool {
        guard await SpeechTranscriber.supportedLocale(equivalentTo: locale) != nil else { return false }
        while await SpeechTranscriber.installedLocales.contains(where: { $0.identifier == locale.identifier }) == false {
            guard let request = try? await AssetInventory.assetInstallationRequest(supporting: [transcriber]) else { return false }
            do { try await request.downloadAndInstall() } catch { return false }
        }
        return true
    }

    /// Feed an audio file's first seconds (or named stretches) to a transcriber.
    static func feed(_ file: AVAudioFile, to transcriber: SpeechTranscriber, seconds: Double?, stretches: [(start: Double, length: Double)]?) async -> Bool {
        let length = duration(of: file)
        guard let spans = stretches ?? stretches(of: length, hearing: seconds ?? length) else { return false }
        for span in spans {
            let buffers = converted(from: file, starting: span.start, length: min(span.length, seconds ?? span.length))
            guard !buffers.isEmpty else { return false }
        }
        return true
    }

    /// The pieces heard in one file's head, in the locale that understood it.
    static func hear(_ file: AVAudioFile, locale: Locale, seconds: Double) async -> [SpokenPiece]? {
        guard let transcriber = try? await SpeechTranscriber(locale: locale) else { return nil }
        guard await prepare(locale, transcriber) else { return nil }
        guard await feed(file, to: transcriber, seconds: seconds, stretches: nil) else { return nil }
        do {
            let transcription = try await transcriber.transcribe(audioFileURL: file.url)
            return transcription.segments.map { SpokenPiece(start: $0.start, text: $0.text) }
        } catch {
            return nil
        }
    }

    /// Per-segment confidences for the head of a file, transcribed in a locale.
    static func confidences(of file: AVAudioFile, locale: Locale, seconds: Double) async throws -> [Double] {
        guard let transcriber = try? await SpeechTranscriber(locale: locale) else { return [] }
        guard await prepare(locale, transcriber) else { return [] }
        let transcription = try await transcriber.transcribe(audioFileURL: file.url)
        return transcription.segments.map(\.confidence)
    }

    /// PCM buffers covering one span of a file, converted to the format Speech wants.
    static func converted(from file: AVAudioFile, starting start: Double, length: Double) -> [AVAudioPCMBuffer] {
        let head = AVAudioFramePosition(start * file.processingFormat.sampleRate)
        let frames = AVAudioFrameCount(length * file.processingFormat.sampleRate)
        guard frames > 0 else { return [] }
        file.framePosition = head
        var out: [AVAudioPCMBuffer] = []
        while file.framePosition - head < AVAudioFramePosition(frames) {
            guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frames) else { break }
            do { try file.read(into: buffer) } catch { break }
            guard buffer.frameLength > 0 else { break }
            out.append(buffer)
        }
        return out
    }
}


public enum SpeechLanguages {
    public static let supported: [String] = ["en-US", "ja-JP", "hi-IN", "es-ES", "de-DE"]
}

