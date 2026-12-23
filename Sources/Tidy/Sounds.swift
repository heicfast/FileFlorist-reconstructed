// Tidy/Sounds.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

enum SoundVoice: String, CaseIterable {
    case mallet
    case glass
    case water
}

struct Soundscape: Equatable {
    let speech: Double
    let music: Double
    let quiet: Double
    let others: String
    init(speech: Double, music: Double, quiet: Double, others: String) {
        speech = speech
        music = music
        quiet = quiet
        others = others
    }
}


enum Sounds {
    static func play(_ cue: Cue) {}
}

