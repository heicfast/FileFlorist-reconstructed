import SwiftUI

// Tidy/Sounds.swift — the app's own sounds: mallet, glass and water voices.
// (Soundscape itself lives in TidyCore/Models.swift, per the .o evidence.)
// Evidence: Tidy.SoundVoice mallet/glass/water; Tidy.Sounds.Cue
// brush/land/seal/chime/undo/attention.

enum SoundVoice: String, CaseIterable {
    case mallet
    case glass
    case water
}

enum Sounds {
    /// When a sound plays. Evidence: Tidy.Sounds.Cue in __swift5_fieldmd —
    /// eight cases in this order, with `allCases` and `init(rawValue: String)`
    /// exported (String raw values, CaseIterable).
    enum Cue: String, CaseIterable {
        case brush
        case land
        case seal
        case chime
        case undo
        case attention
        case open
        case close
    }

    /// Evidence: static Tidy.Sounds.play(_: Tidy.Sounds.Cue, note: Swift.Int)
    /// — every one of the 18 call sites passes a note index (sort: .brush with
    /// 0 at 0x10002c404, .attention with 0 at 0x10002eeb0, .chime with 0 at
    /// 0x100032eb8 / 0x100032f18). Body OPEN.
    static func play(_ cue: Cue, note: Int) {}

    /// A note index from a name: a 31-based rolling hash of its scalars, kept to
    /// 16 bits — h = ((h << 5) &- h &+ scalar) & 0xffff. Evidence: the signature
    /// specialization <Arg[1] = [Closure Propagated : closure #1 (Int, Unicode.Scalar)
    /// -> Int]> of static Tidy.Sounds.note(for: String) -> Int 0x1003329e4 — the loop
    /// 0x100332a3c-0x100332a58 (`sub w8, w27, w22; add w8, w8, w22, lsl #5; and x22, x8,
    /// #0xffff`), the scalar decode for 1–4 byte forms 0x100332b04-0x100332b6c, the
    /// accumulator returned in x0 at 0x100332ba0. CheckSheet.answer passes a kind's
    /// rawValue here (0x100150bdc).
    static func note(for name: String) -> Int {
        name.unicodeScalars.reduce(0) { hash, scalar in
            ((hash << 5) &- hash &+ Int(scalar.value)) & 0xffff
        }
    }

    /// Plays the chosen voice's sample when the Voice picker or Play button
    /// is touched (GeneralPane closures 0x100272234 / 0x10027222c call this).
    /// Evidence: 0x1002b8530 — Task { for each SoundBank.previewSteps offset:
    /// ContinuousClock.sleep(for: .seconds(offset)); play(.land, note: 1);
    /// last[cue] = Date.now } (resume parts 0x1002b895c / 0x1002b8a60 /
    /// 0x1002b8b44: Dictionary<Cue, Date> subscript writes + play(_:note:)).
    static func preview() {
        Task {
            for step in SoundBank.previewSteps {
                try? await Task.sleep(for: .seconds(step))
                play(.land, note: 1)
            }
        }
    }
}

/// The synthesized sound bank the cues are rendered from.
/// Evidence (symbols): SoundBank has private statics cache/header/lock/
/// notes/render/room and data(_:); `previewSteps` is the three-entry literal
/// at 0x100729ce8 (0.0 / 0.56 / 0.82 s — 24-byte steps). Render path OPEN.
enum SoundBank {
    static let previewSteps: [Double] = [0, 0.56, 0.82]
}

/// The trackpad taps that accompany the sounds.
/// Evidence: static Haptics.seal() 0x1001ef0f4 and Haptics.land() 0x1001ef2d8
/// (both `Tf4d_n` clones), the one-time initializer of `last` 0x1001ee18c
/// (Date.distantPast), AppModel.shared at 0x100775b30.
enum Haptics {
    private static var last = Date.distantPast

    /// A tap when a card lands; at most one per 0.1 s.
    /// Evidence: 0x1001ef2d8 — guard trackpadTaps (key path 0x10060d058, byte
    /// +0x7d == 1), guard motion != .off (key path 0x10060d080, byte +0x54 == 2
    /// → return), `Date.now.timeIntervalSince(last) > 0.1` (0x3fb999999999999a,
    /// fcmp/b.le 0x1001ef494), `last = .now` (assignWithTake 0x1001ef4b8),
    /// then defaultPerformer.performFeedbackPattern(1, performanceTime: 1).
    static func land() {
        let model = AppModel.shared
        guard model.trackpadTaps, model.motion != .off else { return }
        let now = Date.now
        guard now.timeIntervalSince(last) > 0.1 else { return }
        last = now
        NSHapticFeedbackManager.defaultPerformer.performFeedbackPattern(.alignment, performanceTime: .now)
    }

    /// The heavier tap when a card is stamped done.
    /// Evidence: 0x1001ef0f4 — the same two guards, `last = .now`
    /// (assignWithTake 0x1001ef250, no interval check), then
    /// performFeedbackPattern(2, performanceTime: 1).
    static func seal() {
        let model = AppModel.shared
        guard model.trackpadTaps, model.motion != .off else { return }
        last = Date.now
        NSHapticFeedbackManager.defaultPerformer.performFeedbackPattern(.levelChange, performanceTime: .now)
    }
}
