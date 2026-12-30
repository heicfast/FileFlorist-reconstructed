import Foundation
import AVFoundation
import Speech

// TidyCore/SpeechReader.swift — hearing what an audio file says, through the
// SpeechAnalyzer that streams results while the sound plays.
// Evidence (demangled): bestLocale(for:), candidates() (private),
// transcribe(_:locale:seconds:stretches:) (private) -> ([SpokenPiece], Double?)?
// with closure #1 () async throws -> ([SpokenPiece], Double?),
// feed(_:to:seconds:stretches:) (private) -> Bool, prepare(_:_:) (private) -> Bool,
// unclear(_:firstSeconds:), segments(of:longest:firstSeconds:),
// sureness(of:locale:seconds:) with closure #1 () async throws -> [Double],
// stretches(of:hearing:), statics forNaming + leastSureness.
// Speech API used (from the binary's imports): SpeechTranscriber(locale:preset:)
// with Preset.transcription, SpeechTranscriber(locale:transcriptionOptions:
// reportingOptions:attributeOptions:) with .transcriptionConfidence,
// SpeechAnalyzer(modules:options:), analyzer.start(inputSequence:)/
// analyzeSequence(from:), finalizeAndFinish(through:)/
// finalizeAndFinishThroughEndOfInput()/cancelAndFinishNow(), transcriber.results
// (Result.text / Result.range), AssetInventory.assetInstallationRequest.

/// Reading the spoken words out of sound files.
public enum SpeechReader {

    /// How much audio the quick pass reads to pick a name: the first ten seconds.
    public static var forNaming: Double = 10

    /// Below this average transcription confidence, the recording counts as unclear.
    public static var leastSureness: Double = 0.35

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
    static func bestLocale(for url: URL) async -> Locale? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        for locale in await candidates() {
            if await sureness(of: file, locale: locale, seconds: forNaming) != nil { return locale }
        }
        return nil
    }

    /// Transcribe an audio file into spoken pieces, or nil when nothing could be heard.
    public static func segments(of url: URL, longest: Double, firstSeconds: Double?) async -> (segments: [SpokenPiece], duration: Double, whole: Bool)? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let length = duration(of: file)
        guard length > 0 else { return nil }
        let head = min(firstSeconds ?? longest, length, longest)
        guard head > 0 else { return nil }
        guard let locale = await bestLocale(for: url) else { return nil }
        guard let heard = await transcribe(file, locale: locale, seconds: head, stretches: nil),
              !heard.pieces.isEmpty else { return nil }
        let pieces = heard.pieces.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !pieces.isEmpty else { return nil }
        return (pieces, length, head >= length)
    }

    /// Whether a recording's speech couldn't be made out well enough to use.
    public static func unclear(_ url: URL, firstSeconds: Double) async -> Bool {
        guard let file = try? AVAudioFile(forReading: url) else { return true }
        for locale in await candidates() {
            if let sure = await sureness(of: file, locale: locale, seconds: firstSeconds) {
                return sure < leastSureness
            }
        }
        return true
    }

    /// How confident the transcriber is about this file in this locale, or nil when it fails.
    static func sureness(of file: AVAudioFile, locale: Locale, seconds: Double) async -> Double? {
        let transcriber = SpeechTranscriber(
            locale: locale, transcriptionOptions: [], reportingOptions: [],
            attributeOptions: [.transcriptionConfidence])
        guard await prepare(locale, transcriber) else { return nil }
        let sures = try? await { () async throws -> [Double] in
            let analyzer = SpeechAnalyzer(modules: [transcriber], options: nil)
            var confidences: [Double] = []
            let collecting = Task {
                for try await result in transcriber.results {
                    for run in result.text.runs {
                        if let confidence = run[AttributeScopes.SpeechAttributes.ConfidenceAttribute.self] {
                            confidences.append(confidence)
                        }
                    }
                }
            }
            _ = try await analyzer.analyzeSequence(from: file)
            _ = try? await collecting.value
            return confidences
        }()
        guard let sures, !sures.isEmpty else { return nil }
        return sures.reduce(0, +) / Double(sures.count)
    }

    /// One pass of hearing: the pieces said, and how far the sound was followed.
    static func transcribe(_ file: AVAudioFile, locale: Locale, seconds: Double?,
                           stretches: [(start: Double, length: Double)]?) async -> (pieces: [SpokenPiece], reached: Double?)? {
        let transcriber = SpeechTranscriber(locale: locale, preset: .transcription)
        guard await prepare(locale, transcriber) else { return nil }
        guard await feed(file, to: transcriber, seconds: seconds, stretches: stretches) else { return nil }
        let spans = stretches ?? Self.stretches(of: duration(of: file), hearing: seconds ?? duration(of: file)) ?? []
        guard let heard = try? await { () async throws -> ([SpokenPiece], Double?) in
            let analyzer = SpeechAnalyzer(modules: [transcriber], options: nil)
            var pieces: [SpokenPiece] = []
            var reached: Double?
            let collecting = Task {
                for try await result in transcriber.results {
                    pieces.append(SpokenPiece(start: result.range.start.seconds,
                                              text: String(result.text.characters)))
                    reached = result.range.end.seconds
                }
            }
            var buffers: [AVAudioPCMBuffer] = []
            for span in spans {
                buffers += converted(from: file, starting: span.start, length: span.length)
            }
            let stream = AsyncStream<AnalyzerInput> { continuation in
                for buffer in buffers {
                    continuation.yield(AnalyzerInput(buffer: buffer, bufferStartTime: nil))
                }
                continuation.finish()
            }
            try await analyzer.start(inputSequence: stream)
            try await analyzer.finalizeAndFinishThroughEndOfInput()
            _ = try? await collecting.value
            return (pieces, reached)
        }() else { return nil }
        return heard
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

    /// Whether an audio file's stretches can be fed to a transcriber at all.
    static func feed(_ file: AVAudioFile, to transcriber: SpeechTranscriber, seconds: Double?,
                     stretches: [(start: Double, length: Double)]?) async -> Bool {
        let length = duration(of: file)
        guard let spans = stretches ?? Self.stretches(of: length, hearing: seconds ?? length) else { return false }
        for span in spans {
            guard !converted(from: file, starting: span.start, length: span.length).isEmpty else { return false }
        }
        return true
    }

    /// Which stretches of a recording to hear: the whole thing when it's short enough.
public     static func stretches(of length: Double, hearing: Double) -> [(start: Double, length: Double)]? {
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

    /// PCM buffers covering one span of a file, in the format Speech wants.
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

// TidyCore/SpeechReader.swift — hearing what an audio file says, through the Speech transcriber

/// One stretch of speech: when it begins, and the words said in it.
public struct SpokenPiece: Hashable, Codable, Sendable {
    public let start: Double
    public let text: String

    public init(start: Double, text: String) {
        self.start = start
        self.text = text
    }
}

/// The languages the transcriber can hear.
/// Evidence (unit SpeechReader): `struct Language { let locale: Locale; let
/// name: String; let installed: Bool }` (fieldmd order), `var id: String` =
/// `locale.identifier` (0x10059787c, Identifiable), `name`/`installed`
/// getters 0x100597820/0x10059785c; `static all() async -> [Language]`
/// 0x1005978ac (SpeechTranscriber.supportedLocales and .installedLocales,
/// a map to Language, then a sort whose key uses Locale.Language /
/// LanguageCode, Character.isLetter and lowercased -- the exact key is
/// OPEN); `static download(_: Locale, progress: @Sendable (Double) -> ())
/// async throws` 0x100598610 (`SpeechTranscriber(locale:preset:
/// .transcription)`, `AssetInventory.assetInstallationRequest(supporting:)`
/// (optional result), the request's `progress` through `Progress.observe(\.fractionCompleted, options: [.new])`
/// → `NSKeyValueObservation.invalidate()`, then the request's download and
/// install -- the exact AssetInstallationRequest calls are OPEN).
public enum SpeechLanguages {
    public struct Language: Identifiable, Hashable, Sendable {
        public let locale: Locale
        public let name: String
        public let installed: Bool

        public var id: String { locale.identifier }
    }

    /// Every language the transcriber supports, the installed ones first.
    public static func all() async -> [Language] {
        let supported = await SpeechTranscriber.supportedLocales
        let installed = await SpeechTranscriber.installedLocales
        return supported
            .map { Language(locale: $0, name: $0.identifier, installed: installed.contains($0)) }
            .sorted { $0.name.lowercased() < $1.name.lowercased() }
    }

    /// Downloads a language's assets from Apple, reporting progress 0…1.
    public static func download(_ locale: Locale, progress: @escaping @Sendable (Double) -> ()) async throws {
        let transcriber = SpeechTranscriber(locale: locale, preset: .transcription)
        guard let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) else {
            return
        }
        let observation = request.progress.observe(\.fractionCompleted, options: [.new]) { value, _ in
            progress(value.fractionCompleted)
        }
        defer { observation.invalidate() }
        try await request.downloadAndInstall()
    }
}
