import AppIntents
import Foundation
import SwiftUI
import TidyCore

// Tidy/Intents.swift — reconstructed from AppIntents metadata + symbols.
// Evidence: Resources/Metadata.appintents/extract.actionsdata (exact titles,
// descriptions, parameter names + resolvable types, openAppWhenRun flags) and
// the demangled perform() signatures. Fieldmd: FindFilesIntent._question:
// IntentParameter<String>; SortFolderIntent._folder:
// IntentParameter<AppIntents.IntentFile> — folder is an IntentFile, not URL.
// SortDownloadsIntent.perform lives in the HistoryView .o (FF_FILE_SYMBOLS) —
// the three intents are compiled as one group, but the actionsdata names this
// provider "4Tidy0A9ShortcutsV" (Tidy.AppShortcuts).

/// Opens File Florist and looks for files by what's in them, like “the lease from March”.
struct FindFilesIntent: AppIntent {
    static var title: LocalizedStringResource = "Find Files by What They Are"
    static var description = IntentDescription("Opens File Florist and looks for files by what's in them, like “the lease from March”.")
    static var openAppWhenRun = true

    @Parameter(title: "Looking for")
    var question: String

    func perform() async throws -> some IntentResult {
        // Evidence: openAppWhenRun=true; the question lands in the search field.
        await MainActor.run {
            AppModel.shared.searchText = question
        }
        return .result()
    }
}

/// Names and sorts every file in a folder, the way File Florist would. Each change can be undone from File Florist's History.
struct SortFolderIntent: AppIntent {
    static var title: LocalizedStringResource = "Sort Folder"
    static var description = IntentDescription("Names and sorts every file in a folder, the way File Florist would. Each change can be undone from File Florist's History.")

    @Parameter(title: "Folder")
    var folder: IntentFile

    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        guard let url = folder.fileURL else {
            return .result(value: IntentFile(url: URL(fileURLWithPath: "/")))
        }
        _ = await AppModel.shared.sortNow(url)
        return .result(value: IntentFile(url: url))
    }
}

/// Names and sorts every file in your Downloads folder.
struct SortDownloadsIntent: AppIntent {
    static var title: LocalizedStringResource = "Sort Downloads"
    static var description = IntentDescription("Names and sorts every file in your Downloads folder.")

    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        let downloads = DiskFacts.downloads
        _ = await AppModel.shared.sortNow(downloads)
        return .result(value: IntentFile(url: downloads))
    }
}

/// Siri phrases: "Sort my Downloads with ${applicationName}" / "Arrange my Downloads…"
/// Evidence: autoShortcutProviderMangledName "4Tidy0A9ShortcutsV".
struct AppShortcuts: AppShortcutsProvider {
    @AppShortcutsBuilder
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: SortDownloadsIntent(),
                    phrases: ["Sort my Downloads with \(.applicationName)",
                              "Arrange my Downloads with \(.applicationName)"],
                    shortTitle: "Sort Downloads",
                    systemImageName: "arrow.down.circle")
        AppShortcut(intent: FindFilesIntent(),
                    phrases: ["Find a file with \(.applicationName)"],
                    shortTitle: "Find Files",
                    systemImageName: "magnifyingglass")
    }
}
