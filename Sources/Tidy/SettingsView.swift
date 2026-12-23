import SwiftUI

// Tidy/SettingsView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

enum Pane: String, CaseIterable {
    case general
    case naming
    case sorting
    case folders
    case rules
    case search
    case browser
    case notifications
    case pro
    case about
    case privacy
}

struct SettingsView: View {
    var body: some View {
        VStack { }
    }
}

struct TidySettings: Equatable {
    let renameFiles: Bool
    let tagsFiles: Bool
    let notesForSpotlight: Bool
    let folderNames: String
    let unsortedFolders: Set<String>
    let rules: String
    let gathersEvents: Bool
    let coversEvents: Bool
    let namesFromCalendar: Bool
    let dateStyle: DateStyle
    let datePosition: DatePosition
    let separator: Separator
    let includeAmount: Bool
    let sortIntoFolders: Bool
    let onlyUnclearNames: Bool
    let useAppleIntelligence: Bool
    let automatic: Bool
    let timing: Timing
    let sortByTheme: Bool
    let gatherDuplicates: Bool
}
