// Tidy/AppModel.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct AppModel: Equatable {
    var chosenSettings: Set<String>
    var batchCache: String
    var fileMapCache: String
    var nudgeCache: String
    var detailCache: String
    var kindCache: String
    var meaning: String
    var indexTask: String
    var searchTask: String
    var hoveredFile: String
    var decks: String
    var closerLooks: String
    var lookingNow: Int
    var closerDone: String
    var closerFlush: String
    var profile: String
    var lookAgain: String
    var changedFiles: String
    var changedEverything: String
    var watcher: String
    var memoryWatch: String
    var indexWaitsForPower: Bool
    var keptTogether: String
}

struct FolderState: Equatable {
    let proposals: String
    let scanning: Bool
    let done: Int
    let total: Int
    let alreadyTidy: Int
    let pending: String
    let sphere: String
    let waitingBeyond: Int
    let listedCount: Int
    let sorted: String
    let sorting: Bool
    let lastBatch: String
    let duplicates: Int
    let groups: String
    let seen: String
    let error: String?
    let celebrating: String
    let closerLeft: Int
    let edited: String
}

struct HoverRow: View {
    let content: xSbc
    init(content: xSbc) {
        content = content
    }
    var body: some View {
        VStack { }
    }
}

struct DashColumns: Equatable {
    let wide: Bool
    let trailingWidth: String
    let leading: String
    let trailing: q_
    init(wide: Bool, trailingWidth: String, leading: String, trailing: q_) {
        wide = wide
        trailingWidth = trailingWidth
        leading = leading
        trailing = trailing
    }
}

struct DashHeader: Equatable {
    let eyebrow: String
    let before: String
    let accent: String
    let line: String
    let trailing: String
    init(eyebrow: String, before: String, accent: String, line: String, trailing: String) {
        eyebrow = eyebrow
        before = before
        accent = accent
        line = line
        trailing = trailing
    }
}
