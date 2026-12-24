import AppIntents
import Foundation
import SwiftUI
import TidyCore

// Tidy/Intents.swift — reconstructed from AppIntents metadata (Metadata.appintents)
// Evidence: ff_appintents_full.json — 3 intents w/ exact descriptions & params:
//   FindFilesIntent(question), SortDownloadsIntent, SortFolderIntent(folder)

/// Opens File Florist and looks for files by what's in them, like “the lease from March”.
struct FindFilesIntent: AppIntent {
    static var title: LocalizedStringResource = "Find Files"
    static var description = IntentDescription("Opens File Florist and looks for files by what's in them, like “the lease from March”.")

    @Parameter(title: "Question")
    var question: String

    func perform() async throws -> some IntentResult {
        .result()
    }
}

/// Names and sorts every file in a folder, the way File Florist would. Each change can be undone.
struct SortFolderIntent: AppIntent {
    static var title: LocalizedStringResource = "Sort Folder"
    static var description = IntentDescription("Names and sorts every file in a folder, the way File Florist would. Each change can be und")

    @Parameter(title: "Folder")
    var folder: URL

    func perform() async throws -> some IntentResult {
        .result()
    }
}

/// Names and sorts every file in your Downloads folder.
struct SortDownloadsIntent: AppIntent {
    static var title: LocalizedStringResource = "Sort Downloads"
    static var description = IntentDescription("Names and sorts every file in your Downloads folder.")

    func perform() async throws -> some IntentResult {
        .result()
    }
}

/// Siri phrases: "Sort my Downloads with ${applicationName}" / "Arrange my Downloads…"
struct TidyShortcuts: AppShortcutsProvider {
    @AppShortcutsBuilder
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: SortDownloadsIntent(),
                    phrases: ["Sort my Downloads with \(.applicationName)",
                              "Arrange my Downloads with \(.applicationName)"],
                    shortTitle: "Sort Downloads",
                    systemImageName: "arrow.down.circle")
    }
}
