import SwiftUI
import TidyCore

// Tidy/FlightDeck.swift — reconstructed from demangled symbol evidence
// Evidence: launch(URL, to: String), flyHome([(url, group, slot)]),
// reset(files: [URL], sortedSoFar: [String: Int]), tally(for: String) -> CardTally
// Tidy/Pond.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

/// The flight deck: cards that fly files to their folders.
struct FlightDeck: View {
    @State private var flights: [(url: URL, group: String, slot: Int)] = []
    @State private var sortedSoFar: [String: Int] = [:]
    @State private var files: [URL] = []
    @State private var home = false

    var body: some View {
        HStack(spacing: 10) {
            ForEach(Array(sortedSoFar.keys.sorted().prefix(6)), id: \.self) { group in
                VStack(spacing: 4) {
                    Text(group).font(.caption)
                    Text("\(tally(for: group).count)")
                        .font(.title2.monospacedDigit())
                    Text(tally(for: group).last ?? "")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 10).fill(.regularMaterial))
            }
        }
        .opacity(home ? 1 : 0.6)
        .animation(.spring(response: 0.5), value: home)
    }

    /// Fly one file to its group.
    func launch(_ url: URL, to group: String) {
        let slot = (sortedSoFar[group] ?? 0)
        flights.append((url, group, slot))
        sortedSoFar[group] = slot + 1
    }

    /// Return all cards home.
    func flyHome(_ cards: [(url: URL, group: String, slot: Int)]) {
        flights = cards
        home = true
    }

    /// Reset the deck for a new folder run.
    func reset(files: [URL], sortedSoFar: [String: Int]) {
        self.files = files
        self.sortedSoFar = sortedSoFar
        flights = []
        home = false
    }

    /// The tally card for one folder group.
    func tally(for group: String) -> CardTally {
        CardTally(count: sortedSoFar[group] ?? 0, last: files.last?.lastPathComponent ?? "")
    }
}

struct FlightView: View {
    var flying: String
    init(flying: String) {
        flying = flying
    }
    var body: some View {
        VStack { }
    }
}

/// One folder's running count, as shown on the deck.
struct CardTally: Equatable {
    var count: Int
    var last: String
}

struct FlightLayer: View {
    let deck: ntationAD0G0VvgTW
    init(deck: ntationAD0G0VvgTW) {
        deck = deck
    }
    var body: some View {
        VStack { }
    }
}
