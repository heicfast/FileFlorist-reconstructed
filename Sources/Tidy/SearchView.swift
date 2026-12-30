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
        // Session 35: every page sets its OWN window title (navigationTitle
        // call sites: FolderView 0x100112398, HistoryView 0x100179b54 + the
        // subtitle 0x100179be8, FileMapView 0x1000fc3a4 "File Map", InsightsView
        // 0x10018d478 "Insights", OverviewView 0x1001f63f8 "Today", BrowserView
        // 0x1000a3c00 FileManager.displayName(atPath: location.path), KeyPage
        // 0x100244b30 "File Florist", SpendingView 0x1002bf7e8 "Spending",
        // InsightDetailView 0x10019e0f8 insight.title; each preceded by
        // toolbarBackgroundVisibility(.hidden, for: .windowToolbar) [0x100179a38
        // etc., Visibility 2] then toolbar(removing: .title) [0x100179ab8 etc.]).
        // MainView sets no title itself (navscan over all 147k symbols).
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)   // 0x10025308c
        .toolbar(removing: .title)                                     // 0x100253108
    }
}

/// The context menu shared by the sorted row, the proposal row and the search
/// row. Evidence: fieldmd 0x1006bdaac — url: URL, among: [URL] (indirect),
/// _model (Environment<AppModel>); only conformance SwiftUI.View (0x100610338,
/// no Equatable); body 0x10025bc1c with four Button<Text>s (LocalizedStringKey
/// stringLiteral 0x10025be48/be…): "Open Here" (9), "Open in its App" (15),
/// "Show in Finder" (14); then `url.pathExtension.lowercased() == "pdf"`
/// (0x10025bffc-0x10025c058, "pdf" = 0x66_6470) gates a Divider and "Look for
/// Separate Documents…" (30 chars, 0x1006cb390). Actions (executor lines 256-
/// 259): model.preview(url, among: among, at: nil) 0x10025c3a0 → 0x10025c44c;
/// NSWorkspace.shared.open(url) 0x10025c46c → 0x10025c50c; NSWorkspace.shared.
/// activateFileViewerSelectingURLs([url]) 0x10025c5xx → 0x10025c654;
/// model.lookForDocuments(in: url) 0x10025c684 → 0x10025c718.
struct FileMenu: View {
    let url: URL
    var among: [URL] = []
    @Environment(AppModel.self) private var model

    var body: some View {
        Button("Open Here") { model.preview(url, among: among, at: nil) }
        Button("Open in its App") { NSWorkspace.shared.open(url) }
        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelectingURLs([url]) }
        if url.pathExtension.lowercased() == "pdf" {
            Divider()
            Button("Look for Separate Documents…") { model.lookForDocuments(in: url) }
        }
    }
}





