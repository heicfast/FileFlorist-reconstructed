import SwiftUI
import Observation
import TidyCore
import UniformTypeIdentifiers

// Tidy/Browser.swift — the Files page: the Browser model (L23-224), the
// `AppModel.reveal` extension (L224), DiskFacts, FileViewer, BrowserView
// (L243-383) and its five private views (L457-565).
// Every line number below comes from the executor checks (scripts/lines.py).

@MainActor
@Observable
final class Browser {
    var location: URL
    var items: [BrowserItem] = []
    var leftOut = 0
    var loading = false
    var selection: Set<URL> = []
    var filter = ""
    var style: Style = .grid {
        didSet { defaults.set(style.rawValue, forKey: "browserStyle") }
    }
    var order: Order = .name {
        didSet { defaults.set(order.rawValue, forKey: "browserOrder") }
    }
    let defaults: UserDefaults
    fileprivate var back: [URL] = []
    fileprivate var ahead: [URL] = []
    /// The vnode source watching the folder (`__C.OS_dispatch_source_vnode?`,
    /// field type `qqýÿ_pSg`), not a FolderWatcher.
    fileprivate var watcher: DispatchSourceFileSystemObject?
    private var reading: Task<(), Never>?

    enum Style: String { case grid, list }
    enum Order: String, CaseIterable {
        case name = "Name", modified = "Date Modified", kind = "Kind", size = "Size"
    }

    init(location: URL, defaults: UserDefaults) {
        self.location = location
        self.defaults = defaults
        style = Style(rawValue: defaults.string(forKey: "browserStyle") ?? "") ?? .grid
        order = Order(rawValue: defaults.string(forKey: "browserOrder") ?? "") ?? .name
    }

    /// L23: the deinit runs its executor check, so it is isolated (Swift 6.1
    /// `isolated deinit`); the binary shows no call in it beyond releases.
    isolated deinit { }

    func go(to url: URL, selecting: [URL] = [], remember: Bool = true) {
        let target = url.standardizedFileURL
        if remember, target != location {
            back.append(location)
            ahead = []
        }
        location = target
        filter = ""
        selection = Set(selecting.map { $0.standardizedFileURL })
        reload()
        watch()
    }

    /// Both history buttons share this body (merged symbol 0x1000a1528).
    func goBack() {
        guard let last = back.popLast() else { return }
        ahead.append(location)
        go(to: last, selecting: [], remember: false)
    }

    func goUp() {
        guard location.path != "/" else { return }
        go(to: location.deletingLastPathComponent(), selecting: [location], remember: true)
    }

    /// L67-68: the items that pass the filter.
    var shown: [BrowserItem] {
        let query = filter.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return items }
        return items.filter { $0.url.lastPathComponent.localizedCaseInsensitiveContains(query) }
    }

    /// L90: home-relative chain of the current location, oldest first.
    var path: [URL] {
        var parts: [URL] = []
        var url = location
        while true {
            parts.insert(url, at: 0)
            if url.path == "/" { break }
            url = url.deletingLastPathComponent()
        }
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL
        if let i = parts.firstIndex(where: { $0.path == home.path }) {
            parts.removeFirst(i)
        }
        return parts
    }

    func reload() {
        reading?.cancel()
        let url = location
        loading = items.isEmpty
        reading = Task { [weak self] in
            let (listed, total) = await Task.detached(priority: .userInitiated) {
                Self.list(url)
            }.value
            guard !Task.isCancelled, let self, url == self.location else { return }
            self.items = listed
            self.leftOut = total - listed.count
            self.loading = false
        }
    }

    /// L148-149: a vnode watch on the folder itself.
    fileprivate func watch() {
        watcher?.cancel()
        let fd = open(location.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd, eventMask: [.write, .rename, .delete], queue: .main)
        source.setEventHandler {
            MainActor.assumeIsolated { [weak self] in self?.reload() }
        }
        source.setCancelHandler { close(fd) }
        source.resume()
        watcher = source
    }

    /// Called only from the detached task in `reload`, so it carries no actor.
    nonisolated static func list(_ url: URL) -> (items: [BrowserItem], total: Int) {
        var folders: [BrowserItem] = []
        var files: [BrowserItem] = []
        var total = 0
        var kinds: [String: (name: String, package: Bool)] = [:]
        let folder = url.standardizedFileURL
        guard let dir = opendir(url.path) else { return ([], 0) }
        defer { closedir(dir) }
        while let entry = readdir(dir) {
            let name = withUnsafeBytes(of: entry.pointee.d_name) {
                String(decoding: $0.prefix(Int(entry.pointee.d_namlen)), as: UTF8.self)
            }
            if name.hasPrefix(".") { continue }
            var info = stat()
            guard stat(url.path + "/" + name, &info) == 0 else { continue }
            if info.st_flags & UInt32(UF_HIDDEN) != 0 { continue }
            let ext = (name as NSString).pathExtension.lowercased()
            let kind: (name: String, package: Bool)
            if let known = kinds[ext] {
                kind = known
            } else {
                let type = UTType(filenameExtension: ext, conformingTo: .data)
                kind = (type?.localizedDescription ?? "",
                        (type?.conforms(to: .package) ?? false) || (type?.conforms(to: .bundle) ?? false))
                kinds[ext] = kind
            }
            let isDirectory = info.st_mode & S_IFMT == S_IFDIR
            let isFolder = isDirectory && !(kind.package && !ext.isEmpty)
            let item = BrowserItem(
                url: folder.appendingPathComponent(name, isDirectory: isFolder),
                isFolder: isFolder,
                modified: Date(timeIntervalSince1970: Double(info.st_mtimespec.tv_sec)),
                size: isDirectory ? 0 : info.st_size,
                kind: isFolder ? "Folder" : kind.name)
            total += 1
            if isFolder {
                folders.append(item)
            } else {
                files.append(item)
                if files.count > 40_000 {
                    files.sort { $0.modified > $1.modified }
                    files.removeLast(files.count - 20_000)
                }
            }
        }
        let room = folders.count > 40_000 ? 0 : 20_000 - folders.count
        if room < files.count {
            files.sort { $0.modified > $1.modified }
            files.removeLast(files.count - room)
        }
        var items = Array(folders.prefix(20_000))
        items.append(contentsOf: files)
        return (items, total)
    }

    /// L213-215: the places every Mac has, then the user's own folders.
    static func places(watched: [URL]) -> [URL] {
        let manager = FileManager.default
        var places = [manager.homeDirectoryForCurrentUser]
        [FileManager.SearchPathDirectory.desktopDirectory, .documentDirectory, .downloadsDirectory,
         .picturesDirectory].forEach { directory in
            if let url = manager.urls(for: directory, in: .userDomainMask).first {
                places.append(url)
            }
        }
        places.append(contentsOf: watched)
        var seen: Set<String> = []
        return places.filter { seen.insert($0.standardizedFileURL.path).inserted }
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

extension AppModel {
    /// L224: double-click in Finder's "Open With" sense -- a folder is
    /// entered, files are selected in their folder; the window comes up.
    /// (The original AppModel is @MainActor; the check inside `reveal`
    /// at L224 is its inherited isolation. The reconstructed class is not
    /// marked yet, so the attribute is put on the method.)
    @MainActor func reveal(_ urls: [URL]) {
        guard let url = urls.first else { return }
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        if values?.isDirectory == true, urls.count == 1, values?.isPackage != true {
            browser.go(to: url, selecting: [], remember: true)
        } else {
            browser.go(to: url.deletingLastPathComponent(), selecting: urls, remember: true)
        }
        showWindow(nil)
    }
}

/// Places on the disk everyone shares, with the names users know them by.
/// Evidence: static Tidy.DiskFacts.* (one-time initialisers 0x1000abb74 home,
/// 0x1000abc58 desktop, 0x1000abd7c documents, 0x1000abea0 downloads,
/// 0x1000abfc4 pictures, 0x1000ac0e8 names, 0x1000ac0fc free).
enum DiskFacts {
    private static var names: [URL: String] = [:]
    private static var free: [URL: (bytes: Int64?, at: Date)] = [:]

    static var home: URL {
        FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL
    }
    static var desktop: URL {
        FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first!.standardizedFileURL
    }
    static var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!.standardizedFileURL
    }
    static var downloads: URL {
        FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!.standardizedFileURL
    }
    static var pictures: URL {
        FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first!.standardizedFileURL
    }

    /// The name a folder shows in the Finder, cached after first ask.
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
/// ?? "com.fileflorist.app"` (one-time init 0x1000b2998); `isFileFlorist`
/// (0x1000b6610): `UserDefaults.standard.persistentDomain(forName:
/// UserDefaults.globalDomain)?["NSFileViewer"] as? String == identifier`.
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

// MARK: - the page

/// The Files browser. Body closure 0x1000a3d00 returns
/// TupleView<(header, places, empty-or-list, footer)>; the 71 executor checks
/// place header at L294-345, the empty state at L246, the key handlers at
/// L267-273, the task at L286, places at L356-361, footer at L381-383.
struct BrowserView: View {
    @Environment(AppModel.self) private var model
    @FocusState private var focused: Bool

    @MainActor var body: some View {
        let browser = model.browser
        let shown = browser.shown
        VStack(alignment: .leading, spacing: 14) {
            header(browser)
            places(browser)
                .onKeyPress(.space) {
                    let among = shown.map(\.url)
                    guard let picked = shown.first(where: { browser.selection.contains($0.url) }) else { return .ignored }
                    model.preview(picked.url, among: among, at: nil)
                    return .handled
                }
                .onKeyPress(.return) {
                    guard let picked = shown.first(where: { browser.selection.contains($0.url) }) else { return .ignored }
                    if picked.isFolder {
                        browser.go(to: picked.url, selecting: [], remember: true)
                    } else {
                        NSWorkspace.shared.open(picked.url)
                    }
                    return .handled
                }
                .focusEffectDisabled()
                .focused($focused)
                .focusable()
            Group {
                if browser.loading {
                    DottedRing(dots: 10, size: 22, spinning: true)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if shown.isEmpty {
                    Text(browser.filter.isEmpty ? "This folder is empty." : "Nothing here is called “\(browser.filter)”")
                        .font(.system(size: 13 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if browser.style == .grid {
                    BrowserGrid(items: shown)
                } else {
                    BrowserList(items: shown)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .background(RoundedRectangle(cornerRadius: 16).fill(Studio.card))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Studio.cardBorder, lineWidth: 1))
            footer(browser, shown: shown)
        }
        .padding(.horizontal, 40)
        .padding(.top, 26)
        .padding(.bottom, 20)
        .background(StudioCanvas())
        .task {
            if browser.watcher == nil {
                browser.reload()
                browser.watch()
            }
            focused = true
        }
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar(removing: .title)
        .navigationTitle(FileManager.default.displayName(atPath: browser.location.path))
    }

    // MARK: header (L294-345)

    @MainActor private func header(_ browser: Browser) -> some View {
        HStack(alignment: .center, spacing: 6) {
            HStack(spacing: 2) {
                Button {
                    browser.goBack()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.borderless)
                .disabled(browser.back.isEmpty)
                .keyboardShortcut("[", modifiers: .command)
                .help("Back")
                Button {
                    browser.goBack()
                } label: {
                    Image(systemName: "chevron.right")
                }
                .buttonStyle(.borderless)
                .disabled(browser.ahead.isEmpty)
                .keyboardShortcut("]", modifiers: .command)
                .help("Forward")
                Button {
                    browser.goUp()
                } label: {
                    Image(systemName: "chevron.up")
                }
                .buttonStyle(.borderless)
                .disabled(browser.location.path == "/")
                .keyboardShortcut(.upArrow, modifiers: .command)
                .help("Enclosing folder")
            }
            .buttonStyle(.borderless)
            .font(.system(size: 13 * Studio.textScale, weight: .semibold))
            .foregroundStyle(Studio.ink)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(Array(browser.path.enumerated()), id: \.element) { offset, place in
                        if offset > 0 {
                            Image(systemName: "chevron.compact.right")
                                .font(.system(size: 11 * Studio.textScale))
                                .foregroundStyle(Studio.muted)
                        }
                        let here = offset == browser.path.count - 1
                        Button {
                            browser.go(to: place, selecting: [], remember: true)
                        } label: {
                            Text(FileManager.default.displayName(atPath: place.path))
                        }
                        .buttonStyle(.plain)
                        .font(.custom(here ? "HiraginoSans-W6" : "HiraginoSans-W5",
                                     size: (here ? 14 : 13) * Studio.textScale))
                        .foregroundStyle(here ? Studio.ink : Studio.muted)
                    }
                }
            }
            .defaultScrollAnchor(.trailing)
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Studio.muted)
                TextField("Filter", text: Bindable(browser).filter)
                    .textFieldStyle(.plain)
            }
            .padding(.horizontal, 10)
            .frame(width: 180, height: 28)
            .studioCard(radius: 8)
            Menu {
                Picker("Sort By", selection: Bindable(browser).order.animation(Studio.snap)) {
                    ForEach(Browser.Order.allCases, id: \.self) { order in
                        Text(order.rawValue).tag(order)
                    }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
            }
            .menuStyle(.borderlessButton)
            .help("Sort by")
            Picker("View", selection: Bindable(browser).style.animation(Studio.snap)) {
                Image(systemName: "square.grid.2x2").tag(Browser.Style.grid)
                Image(systemName: "list.bullet").tag(Browser.Style.list)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
    }

    // MARK: places (L356-361)

    @MainActor private func places(_ browser: Browser) -> some View {
        HStack(spacing: 6) {
            ForEach(Browser.places(watched: model.folders), id: \.self) { place in
                let here = place.standardizedFileURL == browser.location
                Button {
                    browser.go(to: place, selecting: [], remember: true)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: Self.symbol(for: place))
                            .font(.system(size: 11 * Studio.textScale, weight: .semibold))
                        Text(place.standardizedFileURL == DiskFacts.home ? "Home".localized : DiskFacts.displayName(place))
                            .lineLimit(1)
                    }
                    .font(.system(size: 12 * Studio.textScale, weight: .medium))
                    .padding(.horizontal, 11)
                    .frame(height: 26)
                    .foregroundStyle(here ? Studio.onInk : Studio.ink)
                    .background(Capsule().fill(AnyShapeStyle(here ? Studio.ink : Studio.card)))
                    .overlay(Capsule().strokeBorder(here ? Color.clear : Studio.cardBorder, lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: footer (L381-383)

    @MainActor private func footer(_ browser: Browser, shown: [BrowserItem]) -> some View {
        let picked = shown.filter { browser.selection.contains($0.url) }
        let free = DiskFacts.freeSpace(at: browser.location)
        return HStack(alignment: .center) {
            Text(picked.isEmpty
                 ? "\(shown.count) item\(shown.count == 1 ? "" : "s")"
                 : "\(picked.count) of \(shown.count) item\(shown.count == 1 ? "" : "s")")
            if browser.leftOut >= 1 {
                Text("·")
                Text("the newest of \((browser.items.count + browser.leftOut).formatted()); search to find the rest")
                    .help("A folder this big shows its folders and its newest files. Everything is still there, and search finds any of it.")
            }
            if let free {
                Text("·")
                Text("\(ByteCountFormatter.string(fromByteCount: free, countStyle: .file)) available")
            }
            Spacer()
            Text("Space looks · Return opens · ⌘↑ goes up")
        }
        .font(.system(size: 11.5 * Studio.textScale))
        .foregroundStyle(Studio.muted)
    }

    /// Specialisation 0x1000b624c: the home house, the four standard places
    /// and a plain folder for everything else.
    static func symbol(for url: URL) -> String {
        let url = url.standardizedFileURL
        if url == DiskFacts.home { return "house" }
        if url == DiskFacts.desktop { return "menubar.dock.rectangle" }
        if url == DiskFacts.documents { return "doc" }
        if url == DiskFacts.downloads { return "arrow.down.circle" }
        if url == DiskFacts.pictures { return "photo" }
        return "folder"
    }
}

// MARK: - the grid (L521-526)
// Column constants, paddings and the frame sizes of the cells are OPEN:
// the 0x1000afc40 closure builds GridItem(.adaptive(minimum:), spacing:)
// and pads the grid with EdgeInsets(.all, n).

private struct BrowserGrid: View {
    let items: [BrowserItem]
    @Environment(AppModel.self) private var model

    @MainActor var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 12)], spacing: 12) {
                    ForEach(items, id: \.url) { item in
                        VStack {
                            BrowserIcon(item: item, size: 64)
                            Text(item.url.lastPathComponent)
                                .font(.system(size: 12 * Studio.textScale, weight: .semibold))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .truncationMode(.middle)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 2)
                                .background(RoundedRectangle(cornerRadius: 6).fill(Studio.slot))
                        }
                        .padding(.all, 8)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.clear))
                        .modifier(Pickable(item: item, all: items))
                    }
                }
                .padding(.all, 12)
            }
            .onChange(of: model.lookingInside) { _, url in
                guard let url else { return }
                proxy.scrollTo(url, anchor: .center)
            }
        }
    }
}

// MARK: - the list (L560-565)
// Column widths, fonts and the row height are OPEN (closure 0x1000b1788).

private struct BrowserList: View {
    let items: [BrowserItem]
    @Environment(AppModel.self) private var model

    @MainActor var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(alignment: .center, spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.url) { _, item in
                        HStack(alignment: .center, spacing: 10) {
                            BrowserIcon(item: item, size: 28)
                            Text(item.url.lastPathComponent)
                                .font(.system(size: 12 * Studio.textScale, weight: .medium))
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            Text(item.modified.formatted(date: .abbreviated, time: .shortened))
                                .font(.system(size: 11 * Studio.textScale))
                                .frame(width: 130, alignment: .trailing)
                            Text(item.isFolder ? "" : ByteCountFormatter.string(fromByteCount: item.size, countStyle: .file))
                                .font(.system(size: 11 * Studio.textScale))
                                .frame(width: 80, alignment: .trailing)
                            Text(item.kind)
                                .font(.system(size: 11 * Studio.textScale))
                                .lineLimit(1)
                                .frame(width: 100, alignment: .leading)
                        }
                        .foregroundStyle(Studio.ink)
                        .padding(.horizontal, 10)
                        .frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.clear))
                        .modifier(Pickable(item: item, all: items))
                    }
                }
                .padding(.vertical, 8)
            }
            .onChange(of: model.lookingInside) { _, url in
                guard let url else { return }
                proxy.scrollTo(url, anchor: .center)
            }
        }
    }
}

// MARK: - the icon (0x1000b25d0)
// A folder is "folder.fill" at size * 0.66 under a petalTip -> accent
// gradient from top to bottom in a size x size frame; a file is a FileTile.

private struct BrowserIcon: View {
    let item: BrowserItem
    let size: CGFloat

    @MainActor var body: some View {
        if item.isFolder {
            Image(systemName: "folder.fill")
                .font(.system(size: size * 0.66))
                .foregroundStyle(LinearGradient(colors: [Studio.petalTip, Studio.accent],
                                                startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size, alignment: .center)
        } else {
            FileTile(url: item.url, size: size)
        }
    }
}

// MARK: - the context menu (L457-471)

private struct Pickable: ViewModifier {
    let item: BrowserItem
    let all: [BrowserItem]
    @Environment(AppModel.self) private var model

    @MainActor func body(content: Content) -> some View {
        content
            .onTapGesture(count: 2) {
                if item.isFolder {
                    model.browser.go(to: item.url, selecting: [], remember: true)
                } else {
                    model.preview(item.url, among: all.filter { !$0.isFolder }.map(\.url), at: nil)
                }
            }
            // L460: the lazily evaluated payload first settles the selection
            // the drag carries (⌘ toggles the item, ⇙ adds it, plain selects
            // only it), then hands over the item (0x1000ac9c4).  The exact
            // spelling of the expression is OPEN; the effect is this one.
            .onDrag {
                if let flags = NSApp.currentEvent?.modifierFlags {
                    if flags.contains(.command) {
                        if model.browser.selection.contains(item.url) {
                            model.browser.selection.remove(item.url)
                        } else {
                            model.browser.selection.insert(item.url)
                        }
                    } else if flags.contains(.shift) {
                        model.browser.selection.insert(item.url)
                    } else {
                        model.browser.selection = [item.url]
                    }
                }
                return NSItemProvider(contentsOf: item.url) ?? NSItemProvider()
            }
            .contextMenu {
                BrowserMenu(item: item, all: all)
            }
    }
}

// MARK: - the menu (Tidy.(BrowserMenu in 7A7FCEE…).body.getter 0x1000ad0a0)
// Order of the eight entries (the Button inits at 0x1000adecc, 0x1000adf90, 0x1000ae114,
// 0x1000ae24c, 0x1000ae580, 0x1000ae7ac, 0x1000ae82c, 0x1000ae978 with Dividers at
// 0x1000adfd4, 0x1000ae708, 0x1000ae838): "Open" (closure #3 0x1000aedac: a folder is
// browsed to with Browser.go(to:selecting:remember:) 0x1000aee50, a file is handed to
// NSWorkspace.openURL:), "Look Here" (closure #4 0x1000aeec8: AppModel.preview(item.url,
// among: the non-folder items' urls, at: nil) 0x1000af1dc), a Divider, "Smart Rename…" /
// "Smart Rename N" (small strings 0x1000adfec / 0x1000ae058; closure #5 0x1000af218 =
// SmartRename.open 0x1002a658c), "Sort with File Florist" for a folder / "Sort N Files with
// File Florist" for a file (0x1006c5fb0 / 0x1006c5f70 + %lld; closure #6 0x1000af2bc =
// AppModel.receive([item.url]) 0x10005c9c8), "Already Sorting This Folder" / "Sort This
// Folder" (0x1006c5f90 / 0x1006c59c0; closure #7 0x1000af37c = receive of the files' urls),
// a Divider, "Open in Finder" (small string 0x1000ae70c-0x1000ae728; closure #8 0x1000af4b4:
// NSWorkspace.open([parent], withApplicationAt: the Finder bundle
// "/System/Library/CoreServices/Finder.app" 0x1006c5fb0+0x20, configuration: OpenConfiguration)
// 0x1000af668), "Copy Path" (0x1000ae7b0; closure #9 0x1000af6c0: generalPasteboard,
// clearContents, setString), a Divider, and "Move to Trash" / "Move N Items to Trash" with the
// destructive role (0x1000ae864 / 0x1000ae8e0; closure #10 0x1000af908: recycleURLs:).
// N is the browser selection's size when the item is in it (Set.contains 0x1000ad6cc),
// otherwise one.

private struct BrowserMenu: View {
    let item: BrowserItem
    let all: [BrowserItem]
    @Environment(AppModel.self) private var model

    @MainActor var body: some View {
        let files = all.filter { !$0.isFolder }
        let selected: [URL] = model.browser.selection.contains(item.url) ? Array(model.browser.selection) : [item.url]
        let count = selected.count
        Button("Open") {
            if item.isFolder {
                model.browser.go(to: item.url, selecting: [], remember: true)
            } else {
                NSWorkspace.shared.open(item.url)
            }
        }
        Button("Look Here") {
            model.preview(item.url, among: files.map(\.url), at: nil)
        }
        Divider()
        // the body tuple in the binary holds the rename/sort entries and the finder/copy
        // pair as nested TupleViews (0x1000ad0a0's full type: Button?, Divider,
        // TupleView<(Button?, Button?)>?, ModifiedContent<Button, Transform<Bool>>?, …),
        // and eleven flat entries would exceed a ViewBuilder's ten.
        Group {
            if count == 1 {
                Button("Smart Rename…") { SmartRename.shared.open([item.url]) }
            } else {
                Button("Smart Rename \(count)") { SmartRename.shared.open(selected) }
            }
            Button(item.isFolder ? "Sort with File Florist" : "Sort \(files.count) Files with File Florist") {
                model.receive([item.url])
            }
            if model.state(for: item.url.deletingLastPathComponent()).sorting {
                Button("Already Sorting This Folder") { model.receive(files.map(\.url)) }
                    .disabled(true)
            } else {
                Button("Sort This Folder") { model.receive(files.map(\.url)) }
            }
        }
        Divider()
        Group {
            Button("Open in Finder") {
                let configuration = NSWorkspace.OpenConfiguration()
                NSWorkspace.shared.open([item.url.deletingLastPathComponent()],
                                        withApplicationAt: URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app"),
                                        configuration: configuration, completionHandler: nil)
            }
            Button("Copy Path") {
                let board = NSPasteboard.general
                board.clearContents()
                _ = board.setString(item.url.path, forType: .string)
            }
        }
        Divider()
        Button(count == 1 ? "Move to Trash" : "Move \(count) Items to Trash", role: .destructive) {
            NSWorkspace.shared.recycle(selected)
        }
    }
}
