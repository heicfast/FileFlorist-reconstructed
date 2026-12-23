// Tidy/Intents.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct FindFilesIntent: Equatable {
}


struct SortDownloadsIntent: AppIntent {
    static var title: LocalizedStringResource = "Sort Downloads"
    func perform() async throws -> some IntentResult { .result() }
}
struct TidyShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] { [] }
}

