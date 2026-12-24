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



