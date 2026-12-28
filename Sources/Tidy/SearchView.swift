import SwiftUI
import TidyCore

// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/SearchView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

enum SearchStyle: String, CaseIterable {
    case smart
    case classic
}

struct SplitSheet: View {
    let offer: SplitOffer
    init(offer: SplitOffer) {
        self.offer = offer
    }
    var body: some View {
        VStack { }
    }
}

struct SearchView: View {
    var body: some View {
        VStack { }
    }
}

struct FileMenu: Equatable {
    let url: URL
    let among: String
    init(url: URL, among: String) {
        self.url = url
        self.among = among
    }
}





