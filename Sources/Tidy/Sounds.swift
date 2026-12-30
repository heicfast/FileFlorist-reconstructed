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
    /// When a sound plays.
    enum Cue {
        case brush
        case land
        case seal
        case chime
        case undo
        case attention
    }

    static func play(_ cue: Cue) {}

    /// Plays a sample of the chosen voice (the Settings "Play" button and the
    /// voice picker's onChange; 0x1002b8530 -> async closure #1 0x1002b8894
    /// with resumes (1)-(4)). Body OPEN.
    static func preview() {}
}
