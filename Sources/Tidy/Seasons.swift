import SwiftUI

// Tidy/Seasons.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

enum Season: String, CaseIterable {
    case automatic
    case spring
    case summer
    case autumn
    case winter
}

struct SeasonVignette: Equatable {
    let width: String
    init(width: String) {
        self.width = width
    }
}

struct PlumStamens: View {
    var body: some View { VStack { } }
}

/// The season the interface is dressed for, flowing through the environment.
extension EnvironmentValues {
    @Entry var season: Season = .automatic
}
