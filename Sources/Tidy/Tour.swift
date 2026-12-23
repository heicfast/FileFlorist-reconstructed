// Tidy/Tour.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct NumberedSteps: Equatable {
    let steps: String
    init(steps: String) {
        steps = steps
    }
}

struct TourCard: View {
    let stop: TourStop
    let done: Bool
    init(stop: TourStop, done: Bool) {
        stop = stop
        done = done
    }
    var body: some View {
        VStack { }
    }
}

struct TourOverlay: Equatable {
}

enum TourStop: String, CaseIterable {
    case start
    case pond
    case card
    case sort
    case undo
    case search
    case autoSort
    case insights
    case intelligence
    case finder
    case finish
}
