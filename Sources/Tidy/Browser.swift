import SwiftUI
import Observation
import TidyCore

// Tidy/Browser.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

@Observable
final class Browser {
    var location: URL
    var items: [BrowserItem] = []
    var leftOut = 0
    var loading = false
    var selection: Set<URL> = []
    var filter = ""
    var style: Style = .list
    var order: Order = .name
    let defaults: UserDefaults
    private var back: [URL] = []
    private var ahead: [URL] = []
    var watcher: FolderWatcher

    init(location: URL, defaults: UserDefaults, watcher: FolderWatcher) {
        self.location = location
        self.defaults = defaults
        self.watcher = watcher
    }

    enum Style: String, CaseIterable { case icon, list }
    enum Order: String, CaseIterable { case name, modified, kind, size }

    // MARK: - Actions (from demangled symbol table)
    func go(to url: URL, selecting: String?, remember: Bool) {
        location = url
        reload()
        if remember {
            back.append(url)
            ahead.removeAll()
        }
    }
    func goUp() {
        go(to: location.deletingLastPathComponent(), selecting: nil, remember: true)
    }
    func reload() {
        loading = true
        Task { @MainActor in
            items = list()
            loading = false
        }
    }

    /// The listing of the current location.
    private func list() -> [BrowserItem] {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: location, includingPropertiesForKeys: [
                .contentModificationDateKey, .fileSizeKey, .typeIdentifierKey,
            ])) ?? []
        return urls.map { url in
            let values = try? url.resourceValues(forKeys: [
                .contentModificationDateKey, .fileSizeKey, .isDirectoryKey,
            ])
            return BrowserItem(
                url: url,
                isFolder: values?.isDirectory ?? false,
                modified: values?.contentModificationDate ?? .distantPast,
                size: Int64(values?.fileSize ?? 0),
                kind: url.pathExtension.isEmpty ? "Folder" : url.pathExtension)
        }
        .filter { item in
            filter.isEmpty || item.url.lastPathComponent.localizedCaseInsensitiveContains(filter)
        }
        .sorted { a, b in
            switch order {
            case .name: return a.url.lastPathComponent < b.url.lastPathComponent
            case .modified: return a.modified > b.modified
            case .kind: return a.kind < b.kind
            case .size: return a.size < b.size
            }
        }
    }
}

struct BrowserItem: Equatable, Identifiable {
    let url: URL
    let isFolder: Bool
    let modified: Date
    let size: Int64
    let kind: String
    var id: URL { url }
}

// MARK: - the page

/// The All Files browser page.
/// Evidence (body mangle 0x1000a3d00 + the header/places/footer closures):
///   TupleView<(header, places)> where
///   • header = HStack<(Button<Image> .help .keyboardShortcut .disabled
///     .buttonStyle(.borderless) .font, Button<Image>×2, Spacer, TextField
///     .textFieldStyle(.plain) inside .defaultScrollAnchor(.top) ScrollView
///     with ForEach<(offset, URL)> pills, Menu<Picker<Order> .segmented
///     .labelsHidden .fixedSize>) .foregroundStyle(.color)> — the back/up
///     buttons, the filter field, and the order picker.
///   • places = HStack<ForEach<[URL], Button<contentShape .overlay
///     .background .frame .font TupleView<(Image, Text.lineLimit(1)>>
///     .foregroundStyle(.color).clipShape(Capsule .strokeBorder)>
///     .buttonStyle(.plain)> .padding — the folder chips row.
///   • footer(shown:) = Optional<TupleView<(Text, ForEach<BrowserItem,
///     Text.help>)>> — the status line.
///   • The body's own tail: the places' HStack carries a Group<
///     ConditionalContent<DottedRing | Text>> loading swap (the fieldmd's
///     style .icon/.list drive the chips' conditional).
///   The header closure 0x1000a6394: the leading buttons are Image buttons
///   (chevron.left / chevron.up small-strings, the back stack + goUp), each
///   .disabled when the stack is empty; the TextField is the filter
///   (fieldmd _focused: FocusState<Bool> with .focusable +
///   .focusEffectDisabled + onKeyPress(.escape){.enabled(false)}).
struct BrowserView: View {
    @Environment(AppModel.self) private var _model
    @FocusState private var focused: Bool

    private var browser: Browser? { nil }

    var body: some View {
        VStack(spacing: 0) {
            header
            places
        }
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
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar(removing: .title)
        // 0x1000a3aa4 NSFileManager.defaultManager, then displayNameAtPath:
        // with Browser.location.path (0x1000a3b40 URL.path, bridged to NSString).
        .navigationTitle(FileManager.default.displayName(atPath: browser?.location.path ?? ""))
    }

    // MARK: header — the toolbar of the browser

    /// Evidence: the header closure's HStack — three Image buttons
    /// (borderless, help tooltips, disabled with the stacks), the filter
    /// TextField (.plain), the order Menu with a segmented Picker.
    private var header: some View {
        HStack(spacing: 12) {
            Button {
                goBack()
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.borderless)
            .help("Back")
            .disabled(true)
            Button {
                goUp()
            } label: {
                Image(systemName: "chevron.up")
            }
            .buttonStyle(.borderless)
            .help("Enclosing folder")
            .disabled(true)
            Button {
                reload()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("Read the folder again")
            Spacer()
            TextField("Find a file or folder" as LocalizedStringKey, text: .constant(""))
                .textFieldStyle(.plain)
                .focused($focused)
                .frame(width: 190)
            Menu {
                Picker("Order", selection: .constant(Browser.Order.name)) {
                    ForEach(Browser.Order.allCases, id: \.self) { order in
                        Text(order.rawValue.capitalized).tag(order)
                    }
                }
                .pickerStyle(.segmented)
            } label: {
                Image(systemName: "arrow.up.arrow.down")
            }
            .fixedSize()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: header actions

    private func goBack() { }
    private func goUp() { }
    private func reload() { }

    // MARK: places — the folder chips

    /// The row of folder chips. Evidence: places closure —
    /// ForEach<[URL]> of Buttons, each contentShape+overlay capsule chip
    /// with Image + Text.lineLimit(1), plain button style.
    private var places: some View {
        HStack(spacing: 8) {
            ForEach(_model.folders, id: \.self) { folder in
                Button {
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: Sidebar.icon(for: folder))
                        Text(folder.lastPathComponent)
                            .lineLimit(1)
                    }
                    .font(.system(size: 11.5))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Studio.slot))
                    .overlay(Capsule().strokeBorder(Studio.cardBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }
}

/// Places on the disk everyone shares, with the names users know them by.
/// Evidence: Tidy/Browser.swift in the original (debug map: static Tidy.DiskFacts.* —
/// displayName(_:) 0x1000b41b0 specialized with Arg[1] dead, freeSpace(at:), statics home/
/// pictures/documents/downloads, cached `names: [URL: String]` and
/// `free: [URL: (bytes: Int64?, at: Date)]` maps
/// (module-cache discriminators _7A7FCEE484EA5A8C6DAF27FC2EBE4E70).
enum DiskFacts {
    /// The names users know the standard places by, cached after first ask.
    private static var names: [URL: String] = [:]
    /// Free-space samples, so the number settles instead of flickering.
    private static var free: [URL: (bytes: Int64?, at: Date)] = [:]

    /// The home folder of whoever is running the app.
    static var home: URL { FileManager.default.homeDirectoryForCurrentUser }

    /// The Desktop.
    static var desktop: URL { home.appendingPathComponent("Desktop") }

    /// The Documents folder.
    static var documents: URL { home.appendingPathComponent("Documents") }

    /// The Pictures folder.
    static var pictures: URL { home.appendingPathComponent("Pictures") }

    /// The Downloads folder.
    static var downloads: URL { home.appendingPathComponent("Downloads") }

    /// The name a folder shows in the Finder, localized when the Mac is.
    static func displayName(_ url: URL) -> String {
        if let cached = names[url] { return cached }
        let name = FileManager.default.displayName(atPath: url.path)
        names[url] = name
        return name
    }

    /// Bytes free on the volume that holds the URL, or nil when unknown.
    /// Cached for a minute at a time so the figure settles.
    static func freeSpace(at url: URL) -> Int64? {
        let now = Date()
        if let sample = free[url], now.timeIntervalSince(sample.at) < 60 {
            return sample.bytes
        }
        let values = (try? url.resourceValues(forKeys: [.volumeAvailableCapacityKey]))?.volumeAvailableCapacity
        let bytes = values.map(Int64.init)
        free[url] = (bytes, now)
        return bytes
    }
}

/// Whether File Florist answers "Show in Finder" -- the NSFileViewer global.
/// Evidence (unit Browser): `static identifier = Bundle.main.bundleIdentifier
/// ?? "com.fileflorist.app"` (one-time init 0x1000b2998: NSBundle.mainBundle →
/// bundleIdentifier → `_unconditionallyBridgeFromObjectiveC`, fallback literal
/// "com.fileflorist.app" at 0x1006c5da0); `isFileFlorist` (0x1000b6610):
/// `UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?[
/// "NSFileViewer"] as? String == identifier` (`__RawDictionaryStorage.find`
/// for "NSFileViewer", dynamicCast to String, `_stringCompareWithSmolCheck`
/// against the static).
enum FileViewer {
    static let identifier = Bundle.main.bundleIdentifier ?? "com.fileflorist.app"

    static var isFileFlorist: Bool {
        guard let domain = UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain),
              let viewer = domain["NSFileViewer"] as? String else {
            return false
        }
        return viewer == identifier
    }
}
