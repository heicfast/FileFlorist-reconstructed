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

// TidyCore/SpeechReader.swift — the languages speech can be heard in, downloaded on request
// Evidence: SpeechLanguages.all() 0x1005978ac (+ resume partials 0x100597a98, 0x100597b00,
// 0x100597b50-0x10059850c) — supported then installed locales awaited, `home` from
// Locale.current.region?.identifier, a loop over supported whose English entries whose region
// is not home are kept only when no supported English locale has the home region (the inner
// contains scan 0x100597fe4-0x1005982c4, LanguageCode == 0x100598174, string compare
// 0x100598288), names from Locale.current.localizedString(forIdentifier:) falling back to
// locale.identifier, `installed` by Array.contains with the Locale Equatable witness
// (0x1005983cc); the result sorted by closure #2, inlined into the merge helper 0x100599a58:
// `$0.installed && !$1.installed` (eor/and at 0x100599b90) then String.< on name.
// Language: fieldmd (locale: Locale, name: String, installed: Bool), derived ==, Identifiable
// with id = locale.identifier. download(_:progress:) 0x100598610 (+ partials 0x100598694-
// 0x100598bd8): SpeechTranscriber(locale:preset: .transcription) first (0x1005986f0), then
// AssetInventory.reserve(locale:) (tail call 0x100598748, result never tested), then
// assetInstallationRequest(supporting: [transcriber]) (0x100598860), `guard let request else
// { return }` (partial 4's cbz x20), request.progress.observe(\.fractionCompleted, options: [])
// (x1 = 0 at 0x100598960) with closure 0x10059e220 (objc_msgSend$fractionCompleted),
// observation.invalidate() (0x100598a8c / 0x100598b8c) and downloadAndInstall().

/// The languages speech can be heard in.
public enum SpeechLanguages {

    /// One language as the settings list shows it.
    public struct Language: Equatable, Identifiable, Sendable {
        public let locale: Locale
        public let name: String
        public let installed: Bool

        public var id: String { locale.identifier }
    }

    /// Every language the transcriber offers, the ones already on this Mac first, then by name.
    /// English comes in many regional spellings; the one matching this Mac's region stands in
    /// for all of them, and only when none matches do the others get listed.
    public static func all() async -> [Language] {
        let supported = await SpeechTranscriber.supportedLocales
        let installed = await SpeechTranscriber.installedLocales
        let home = Locale.current.region?.identifier
        return supported.compactMap { locale -> Language? in
            if locale.language.languageCode == "en", locale.region?.identifier != home,
               supported.contains(where: { $0.language.languageCode == "en" && $0.region?.identifier == home }) {
                return nil
            }
            return Language(locale: locale,
                            name: Locale.current.localizedString(forIdentifier: locale.identifier) ?? locale.identifier,
                            installed: installed.contains(locale))
        }
        .sorted { $0.installed && !$1.installed || $0.installed == $1.installed && $0.name < $1.name }
    }

    /// Downloads the assets a locale needs, reporting how far along it is.
    public static func download(_ locale: Locale, progress: @Sendable @escaping (Double) -> ()) async throws {
        let transcriber = SpeechTranscriber(locale: locale, preset: .transcription)
        try await AssetInventory.reserve(locale: locale)
        guard let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) else { return }
        let observation = request.progress.observe(\.fractionCompleted, options: []) { observed, _ in
            progress(observed.fractionCompleted)
        }
        defer { observation.invalidate() }
        try await request.downloadAndInstall()
    }
}
