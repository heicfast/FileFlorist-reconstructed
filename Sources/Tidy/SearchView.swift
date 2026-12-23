import SwiftUI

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
        offer = offer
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
        url = url
        among = among
    }
}

struct AIAnswer: Equatable {
    let answer: String
    let files: String
    init(answer: String, files: String) {
        answer = answer
        files = files
    }
}

struct SearchItem: Equatable {
    let id: URL
    let summary: String
    let category: String
    let date: Date
    let folder: String
    let labels: String
    let faces: Int
    let largestFace: Double
    let text: String
    let tags: String
    let modified: Date
    let size: X9b
    let vector: SaySfGSg
    let spoken: String
    let upcoming: String
}

struct SearchHit: Equatable {
    let item: SearchItem
    let score: Double
    let reasons: String
    let moment: Double?
    init(item: SearchItem, score: Double, reasons: String, moment: Double?) {
        item = item
        score = score
        reasons = reasons
        moment = moment
    }
}

struct PictureAnswer: Equatable {
    let summary: String
    let title: String
    let kind: AIPictureKind
    let theme: AITheme
    let whatItIs: String
    let whichOne: String
    init(summary: String, title: String, kind: AIPictureKind, theme: AITheme, whatItIs: String, whichOne: String) {
        summary = summary
        title = title
        kind = kind
        theme = theme
        whatItIs = whatItIs
        whichOne = whichOne
    }
}

struct AnswerBook: Equatable {
    var store: String
    var answers: String
    var waiting: String
    var loaded: Bool
    var saving: String
    var reused: Int
    init(store: String, answers: String, waiting: String, loaded: Bool, saving: String, reused: Int) {
        store = store
        answers = answers
        waiting = waiting
        loaded = loaded
        saving = saving
        reused = reused
    }
}
