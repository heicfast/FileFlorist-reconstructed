import SwiftUI

// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/OverviewView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct OverviewView: View {
    var body: some View {
        VStack { }
    }
}

struct Nudge: Equatable {
    let id: String
    let kind: Kind
    let symbol: String
    let title: String
    let detail: String
    let action: String
    let urgent: Bool
    init(id: String, kind: Kind, symbol: String, title: String, detail: String, action: String, urgent: Bool) {
        self.id = id
        self.kind = kind
        self.symbol = symbol
        self.title = title
        self.detail = detail
        self.action = action
        self.urgent = urgent
    }
}
