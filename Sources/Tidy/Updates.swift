import SwiftUI
import Observation

// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/Updates.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct Updates: Equatable {
    var controller: String
    var rehearsal: RehearsalFeed
    init(controller: String, rehearsal: RehearsalFeed) {
        self.controller = controller
        self.rehearsal = rehearsal
    }
}

struct RehearsalFeed: Equatable {
    var url: String
    init(url: String) {
        self.url = url
    }
}

struct CheckForUpdatesButton: View {
    var body: some View {
        VStack { }
    }
}


// MARK: - Flight deck (cards that fly files to their folders)
// Evidence: __swift5_fieldmd — FlightDeck class (17 fields), Flight struct (12 fields),
// CardKind enum {row, grid}; CardTally class (airborne/landings).

struct CardTally: Equatable {
    var airborne = 0
    var landings = 0
}

@Observable
final class FlightDeck {

    struct Flight: Identifiable {
        let id = UUID()
        var url: URL
        var group: String
        var start = Date()
        var from: CGPoint
        var to: CGPoint
        var fromSize: CGFloat
        var toSize: CGFloat
        var fromTilt: Double
        var duration: Double
        var returning = false
    }

    enum CardKind: String {
        case row
        case grid
    }

    // Observable state
    var flights: [Flight] = []
    var tallies: [String: CardTally] = [:]
    var sphereFiles: [URL] = []
    var departed: Set<URL> = []
    var unread: Set<URL> = []
    var sphereEpoch = Date.distantPast
    var cardFrames: [String: CGRect] = [:]
    var cardKinds: [String: CardKind] = [:]
    var sphereFrame = CGRect.zero
    var flightTime = 0.0

    // Plain state (no `_` storage in fieldmd)
    var locate: ((URL) -> (point: CGPoint, size: CGFloat, tilt: Double)?)?
    var reserved: [String: Int] = [:]
    var waiting: [(url: URL, group: String, slot: Int)] = []
    var publishing = false
    var landingClock: Task<(), Never>?

    init() {}

    /// Fly one file to its group.
    func launch(_ url: URL, to group: String) {
        let slot = reserved[group] ?? 0
        reserved[group] = slot + 1
        waiting.append((url, group, slot))
    }

    /// Send every airborne card home (undo).
    func flyHome(_ cards: [(url: URL, group: String, slot: Int)]) {
        waiting.append(contentsOf: cards)
    }

    /// New file list from the model.
    func reset(files: [URL], sortedSoFar: [String: Int]) {
        sphereFiles = files
        reserved = sortedSoFar
    }

    /// The running count for one stack.
    func tally(for group: String) -> CardTally {
        tallies[group] ?? CardTally()
    }
}
