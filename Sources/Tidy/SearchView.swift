import CoreServices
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
        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        if url.pathExtension.lowercased() == "pdf" {
            Divider()
            Button("Look for Separate Documents…") { model.lookForDocuments(in: url) }
        }
    }
}







// Tidy/SearchView.swift — Spotlight's own index of what files say.
// Evidence: demangled symbols — static Tidy.SpotlightSearch.files(containing: [Swift.String],
// in: [Foundation.URL]) async -> Set<URL>: specialization <Arg[2] = Dead> 0x10026188c (entry),
// resume (1) 0x1002618f8 (1,776 B), await resumes (2) 0x100261fe8 / (3) 0x10026203c; closure #4
// (CheckedContinuation<Set<URL>, Never>) -> () 0x10025e680 (1,412 B); closure #1 @Sendable
// 0x10025ec04 (564 B); closure #2's partial apply forwarder 0x100262160; the nested class
// SpotlightSearch.Once (fieldmd 0x1006bd994: continuation var, lock let NSLock) with
// give<A> 0x10025ee38 and deinit 0x10025efd0. Caller: AppModel's find(_:show:) resume (6)
// 0x1000475d8 awaits it (0x100047844 -> 0x10026188c).

enum SpotlightSearch {

    /// Hands a continuation its one answer, whatever arrives first.
    final class Once<Value> {
        var continuation: CheckedContinuation<Value, Never>?
        let lock = NSLock()

        /// Evidence: give 0x10025ee38 — lock.lock (0x10025eecc), the continuation copied out
        /// and set to nil (0x10025eefc-0x10025ef50), unlock (0x10025ef60), resume(returning:)
        /// (0x10025ef98); nothing happens once it is nil.
        func give(_ value: Value) {
            lock.lock()
            let held = continuation
            continuation = nil
            lock.unlock()
            held?.resume(returning: value)
        }
    }

    /// The files whose Spotlight text or name holds every word, asked of Spotlight's own
    /// index and answered within three seconds.
    /// Evidence: resume (1) 0x1002618f8 — each word keeps its letters, numbers and "-"
    /// (isLetter 0x1002619a4, isNumber 0x1002619b4, "-" 0x1002619bc-0x1002619e4) and empty
    /// results are skipped (0x100261ac8); the clause is "(kMDItemTextContent == \"*" + word +
    /// "\"cd || kMDItemDisplayName == \"*" + word + "\"cd)" (literals at 0x1006caf40 /
    /// 0x1006caf60, `"cd)` built at 0x100261c50), the clauses joined by " && "
    /// (0x100261d48); MDQueryCreate(kCFAllocatorDefault, query, nil, nil) (0x100261da0), no sort descriptors or value-list attributes
    /// answers early (0x100261db4), MDQuerySetSearchScope(query, folders.map(\.path), 0)
    /// (URL.path 0x100261e10, NSArray bridge 0x100261e94, 0x100261eb0) and
    /// MDQuerySetMaxCount(query, 5000) (0x1388, 0x100261ec4); then
    /// withCheckedContinuation (0x100261f58, "files(containing:in:)" 0x100261f38) running
    /// closure #4: the continuation goes into a fresh Once (assign 0x10025e870);
    /// DispatchQueue.global(qos: .userInitiated).async (0x10025e8b8-0x10025ea14) runs
    /// closure #1: MDQueryExecute(query, kMDQuerySynchronous) (0x10025ecb0, the constant sent as CFOptionFlags; false gives the
    /// empty set 0x10025edf4), MDQueryGetResultCount (0x10025ecc8), MDQueryGetResultAtIndex
    /// per result (0x10025ed1c), MDItemCopyAttribute(item, kMDItemPath) cast to String
    /// (0x10025ed30-0x10025ed54), URL(fileURLWithPath:).standardizedFileURL
    /// (0x10025ed68 / 0x10025ed80) into a Set (insert 0x10025edb0), once.give (0x10025ee08);
    /// DispatchQueue.global().asyncAfter(deadline: .now() + 3) (0x10025eab0-0x10025eb98)
    /// runs closure #2: MDQueryStop(query) (0x100262170) and once.give([]) (0x10026217c).
    static func files(containing words: [String], in folders: [URL]) async -> Set<URL> {
        let clauses = words
            .map { String($0.filter { $0.isLetter || $0.isNumber || $0 == "-" }) }
            .filter { !$0.isEmpty }
            .map { "(kMDItemTextContent == \"*\($0)*\"cd || kMDItemDisplayName == \"*\($0)*\"cd)" }
        guard !clauses.isEmpty, !folders.isEmpty, let query = MDQueryCreate(kCFAllocatorDefault, clauses.joined(separator: " && ") as NSString, nil, nil) else {
            return []
        }
        MDQuerySetSearchScope(query, folders.map(\.path) as NSArray, 0)
        MDQuerySetMaxCount(query, 5000)
        return await withCheckedContinuation { continuation in
            let once = Once<Set<URL>>()
            once.continuation = continuation
            DispatchQueue.global(qos: .userInitiated).async {
                var found = Set<URL>()
                if MDQueryExecute(query, CFOptionFlags(kMDQuerySynchronous.rawValue)) {
                    let count = MDQueryGetResultCount(query)
                    for index in 0..<count {
                        guard let raw = MDQueryGetResultAtIndex(query, index) else { continue }
                        // SDK shapes: the result is an UnsafeRawPointer that the caller wraps as
                        // the MDItem class reference it is (Unmanaged<MDItem>.fromOpaque), and
                        // MDItemCopyAttribute answers a managed CFTypeRef? bridged to String
                        // (CI 53044380429 / 53045209360) -- the binary wraps the pointer
                        // (0x10025ed1c-0x10025ed2c) and bridges the path (0x10025ed30-0x10025ed54).
                        let item = Unmanaged<MDItem>.fromOpaque(raw).takeUnretainedValue()
                        guard let path = MDItemCopyAttribute(item, kMDItemPath) as? String else { continue }
                        found.insert(URL(fileURLWithPath: path).standardizedFileURL)
                    }
                }
                once.give(found)
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
                MDQueryStop(query)
                once.give([])
            }
        }
    }
}
