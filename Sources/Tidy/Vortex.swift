import SwiftUI
import TidyCore

// Tidy/Vortex.swift — the flight-deck visuals (see Updates.swift for FlightDeck itself).
// Evidence: __swift5_fieldmd + demangled symbols.

/// The flying-card view: one layer per airborne file.
struct FlightView: View {
    var body: some View {
        VStack { }
    }
}

/// Cards overlaid on the folder view, flying to their stacks.
struct FlightLayer: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack { }
    }
}
