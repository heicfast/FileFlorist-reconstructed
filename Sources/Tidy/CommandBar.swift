import SwiftUI

// Tidy/CommandBar.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct CommandBar: View {
    var body: some View {
        VStack { }
    }
}

struct Command: Equatable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let keys: String
    let run: String
    init(id: String, title: String, detail: String, symbol: String, keys: String, run: String) {
        self.id = id
        self.title = title
        self.detail = detail
        self.symbol = symbol
        self.keys = keys
        self.run = run
    }
}

struct CommandCard: View {
    let command: String
    let hits: String
    init(command: String, hits: String) {
        self.command = command
        self.hits = hits
    }
    var body: some View {
        VStack { }
    }
}

struct SuggestedRules: Equatable {
}
