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
// The three performs are @MainActor (task_switch at the shared continuation
// 0x100059474); the app NEVER constructs an IntentFile (no IntentFile.init in
// the GOT — only fileURL.getter), so the returns are counts, not files:
// the symbolic witness `IntentResultContainer<Int, Never, IntentDialog>
// & ReturnsValue` (0x10071ce) proves .result(value:dialog:) with an Int.
// Dialog strings (cstring cluster 0x6c87b0-0x6c8840):
//   "What are you looking for?" — the question parameter's request dialog
//   "Your Downloads are already in order." / " files in Downloads."
//   "Which folder should File Florist sort?"

/// Opens File Florist and looks for files by what's in them, like “the lease from March”.
struct FindFilesIntent: AppIntent {
    static var title: LocalizedStringResource = "Find Files by What They Are"
    static var description = IntentDescription("Opens File Florist and looks for files by what's in them, like “the lease from March”.")
    static var openAppWhenRun = true

    @Parameter(title: "Looking for", requestValueDialog: "What are you looking for?")
    var question: String

    func perform() async throws -> some IntentResult {
        // Evidence (perform TY0 @ 0x1001a4bdc): showWindow(_:) then the
        // Observable searchText setter (the compare + registrar at
        // 0x1001a4c74-0x1001a4c9c), then .result().
        AppModel.shared.showWindow(nil)
        AppModel.shared.searchText = question
        return .result()
    }
}

/// Names and sorts every file in a folder, the way File Florist would. Each change can be undone from File Florist's History.
struct SortFolderIntent: AppIntent {
    static var title: LocalizedStringResource = "Sort Folder"
    static var description = IntentDescription("Names and sorts every file in a folder, the way File Florist would. Each change can be undone from File Florist's History.")

    @Parameter(title: "Folder")
    var folder: IntentFile

    func perform() async throws -> some ReturnsValue<Int> {
        // Evidence: the nil path (0x1001001a3fc8 block) builds the 38-char
        // dialog "Which folder should File Florist sort?" (cstring 0x6c8840)
        // and hands off through the shared continuation — the idiomatic API
        // for that is the parameter's needsValue dialog.
        guard let url = folder.fileURL else {
            throw $folder.needsValueError(IntentDialog("Which folder should File Florist sort?"))
        }
        let count = await AppModel.shared.sortNow(url)
        return .result(value: count, dialog: "Named and put away \(count) of the sorted files")
    }
}

/// Names and sorts every file in your Downloads folder.
struct SortDownloadsIntent: AppIntent {
    static var title: LocalizedStringResource = "Sort Downloads"
    static var description = IntentDescription("Names and sorts every file in your Downloads folder.")

    func perform() async throws -> some ReturnsValue<Int> {
        // Evidence (perform TY0 @ 0x1001a45e8): FileManager.default.urls(for:
        // .downloadsDirectory, in: .userDomainMask) — the raw query (w2=0xf),
        // NOT DiskFacts.downloads (home+"Downloads") — with the brk trap of
        // an unchecked first element.
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
        let count = await AppModel.shared.sortNow(downloads)
        if count == 0 {
            return .result(value: count, dialog: "Your Downloads are already in order.")
        }
        return .result(value: count, dialog: "\(count) files in Downloads.")
    }
}

/// Siri phrases: "Sort my Downloads with ${applicationName}" / "Arrange my Downloads…"
/// Evidence: the phrase literals (cstring 0x6c8750/0x6c8770/0x6c8790, with
/// trailing spaces for \(.applicationName)) + autoShortcutProviderMangledName
/// "4Tidy0A9ShortcutsV" (Tidy.AppShortcuts).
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
