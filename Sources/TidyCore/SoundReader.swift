import Foundation
import SoundAnalysis

// TidyCore/SoundReader.swift — what a sound file sounds like: speech, music, quiet and
// the other named sounds SoundAnalysis hears in it.
// Evidence: `listen(to:duration:)` 0x1005d8314 + resumes (0x1005d840c…), private
// `hear(_:stretches:)`, `stretches(of:each:) -> [(start: Double, length: Double)]`
// (0x1005dfd8c), nested `Hearing` (0x10075e6b0: lock: NSLock, windows: Int,
// totals: [String: Int], stopAt: Double, stop: @Sendable () -> (), stopped: Bool,
// private `scape` getter, `request(_:didProduce:)` — an SNResultsObserving
// NSObject; the binary's protocol refs are __OBJC_PROTOCOL_$_SNResultsObserving).
// The bodies are not decoded yet; the file exists so ContentReader's
// audio branch has the real shape.

/// Listening to a sound file through SoundAnalysis.
public enum SoundReader {

    /// The sounds in a sound file, or nil when nothing could be heard.
    public static func listen(to url: URL, duration: Double?) async -> Soundscape? { nil }

    /// The stretches of a recording worth a window each, across `of` seconds.
    static func stretches(of seconds: Double, each length: Double) -> [(start: Double, length: Double)] { [] }

    /// One listening session: the sound classifier's results, counted as they arrive.
    /// (The binary's ObjC protocol references are `__OBJC_PROTOCOL_$_SNResultsObserving`
    /// and its method lists — macOS run 52731590275 failed on the invented
    /// "SNResultsStreamObserving" spelling; the SDK's protocol is SNResultsObserving.)
    private final class Hearing: NSObject, SNResultsObserving {
        let lock = NSLock()
        var windows = 0
        var totals: [String: Int] = [:]
        var stopAt: Double = 0
        var stop: @Sendable () -> () = {}
        var stopped = false

        var scape: Soundscape? { nil }

        func request(_ request: SNRequest, didProduce result: SNResult) {}

        private static func hear(_ url: URL, stretches: [(start: Double, length: Double)]) async -> Soundscape? { nil }
    }
}
