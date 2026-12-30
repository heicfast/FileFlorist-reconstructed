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

    /// Plays a sample of the chosen voice (the Settings "Play" button and the
    /// voice picker's onChange; 0x1002b8530 -> async closure #1 0x1002b8894
    /// with resumes (1)-(4)). Body OPEN.
    static func preview() {}
}
