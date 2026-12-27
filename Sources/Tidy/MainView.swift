import SwiftUI
import AppKit
import TidyCore

// Tidy/MainView.swift — the shop window: split view, canvas, drag-drop.
// Evidence: the 3160-char _symbolic type + closures U0-U25 of body.getter
// (0x1001c93d0) + witness tables + GOT stub resolution:
//   NavigationSplitView { Sidebar().navigationSplitViewColumnWidth(min:ideal:max:) }
//   detail: ZStack { StudioCanvas(); page.environment(\.textSize,...).id(...).zIndex(1)
//                      .transition(.opacity) }
//     .animation(Studio.x, value: <page key>) .onChange(of:, initial:) {}
//     .toolbar { ToolbarSpacer...; SettingsLink; conditional PageSwitch/TextSize;
//                conditional DottedRing glass pill }
//   .searchable(text:prompt:"Find a file by what it is")
//   .sheet(item: splitOffer/importOffer/proOffer/explaining)
//   .task { ... } .dropDestination(for: URL.self) { ... } isTargeted: { ... }
//   .overlay { if dropping { drag hint (RoundedRectangle 18/.continuous
//     strokeBorder accent.opacity(0.8) lineWidth 2.5 / background fill
//     accent.opacity(0.06) / padding 10) + pill (HStack(Bloom, VStack
//     {Text("Drop to sort") custom HiraginoSans-W6 14*scale ink; Text("Files are
//     named and filed where they are. A folder is added to your folders.")
//     system 11.5*scale serif muted}) .padding(18) .frame(height: 60)
//     .background(Capsule fill card) .overlay(Capsule strokeBorder cardBorder
//     lineWidth 1) .shadow(shadow.opacity(2), r: 20, x: 0, y: 8))}
//     .allowsHitTesting(false) .transition(.scale(0.32?, .center).combined(.opacity)) }
// Private helpers in this file (discriminator 6164D24B…): dropping @State,
// page, locked, searching, PageSwitch, WhySheet.
// File also owns (per FF_FILE_MAP): Sidebar, AutoSortSwitch, PageArrival,
// SidebarIcon, StatusPill, CountPill, Bloom, PlumPetal.

struct MainView: View {
    @Environment(AppModel.self) private var _model
    @State private var dropping = false

    var body: some View {
        NavigationSplitView {
            Sidebar()
                .navigationSplitViewColumnWidth(min: 210, ideal: 236, max: 320)
        } detail: {
            detail
            .toolbar {
                chrome
            }
            // The window wears the page's name. Evidence: the driven run's
            // AX dump — the window is titled "Downloads" on the folder page,
            // and the pages carry .navigationTitle per the decoded modifier
            // chains (title removed from the toolbar; .toolbar(removing: .title)
            // not needed with the principal item customisation).
            .navigationTitle(pageTitle)
        }
        // Evidence: the body mangle — searchable(text:placement:prompt:) with
        // SearchFieldPlacement applied to the NavigationSplitView (default
        // .automatic = the sidebar's top on macOS; the driven run's sidebar
        // screenshot shows the field at the very top of the sidebar, not in
        // the toolbar).
        .searchable(text: Binding(get: { _model.searchText }, set: { _model.searchText = $0 }),
                    prompt: "Find a file by what it is")
        .sheet(item: Binding(get: { _model.splitOffer }, set: { _model.splitOffer = $0 })) { offer in
            SplitSheet(offer: offer)
        }
        .sheet(item: Binding(get: { _model.importOffer2 }, set: { _model.importOffer2 = $0 })) { offer in
            ImportSheet(offer: offer)
        }
        .sheet(item: Binding(get: { _model.proOffer }, set: { _model.proOffer = $0 })) { offer in
            ProSheet(offer: offer)
        }
        .sheet(item: Binding(get: { _model.explaining }, set: { _model.explaining = $0 })) { why in
            WhySheet(why: why)
        }
        .task {
            _ = await _model.searchableItems()
        }
        .dropDestination(for: URL.self) { urls, _ in
            _model.draggingInside = .now
            _model.receive(urls.filter(\.isFileURL))
            return true
        } isTargeted: { entering in
            dropping = entering
        }
        // Evidence (session 15, closure fU18_ @ 0x1001cf750): the welcome is
        // an overlay gated on !welcomed (field offset 0x888, tbz → nil), the
        // content wrapped .transition(.opacity).zIndex(20):
        //   zIndex(Sd){ transition<A>(Opacity){ WelcomeView } }
        .overlay {
            if !_model.welcomed {
                WelcomeView()
                    .padding(24)
                    .transition(.opacity)
                    .zIndex(20)
            }
        }
        // The lesson, over the main window once it's welcomed. Evidence:
        // MainView's overlay tree (session 11 decode of the body mangle) has
        // the TourOverlay branch alongside the welcome/viewer branches; the
        // AX tree at the main window shows the lesson card OVER the split
        // view (stage-08 elements dump).
        .overlay {
            if _model.welcomed, _model.tour != nil {
                TourOverlay()
                    .transition(.opacity)
                    .zIndex(15)
            }
        }
        // Evidence (closure fU19_ @ 0x1001cfb30): the viewer overlay is gated
        // on the optional `previewing` (Previewing? at 0x1000…, if-let binding),
        // .transition(.opacity).zIndex(10).
        .overlay {
            if let previewing = _model.previewing {
                ViewerOverlay(shown: previewing)
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
        // Evidence (closure fU15_ @ 0x1001e3d20): the command bar is gated on
        // commandBarShown (offset 0x8c8) and is a ZStack of a tap-away scrim
        // (Color.ignoresSafeArea.onTapGesture) and the padded bar:
        //   transition{ ZStack{ ( onTapGesture{ignoresSafeArea{Color}},
        //     transition(AnyTransition){ padding(Edge.Set?, CGFloat?){ CommandBar } } ) } } .transition(.opacity)
        .overlay {
            if _model.commandBarShown {
                ZStack {
                    Color.clear
                        .ignoresSafeArea()
                        .onTapGesture {
                            _model.commandBarShown = false
                        }
                    CommandBar()
                        .padding(.vertical, 8)
                        .transition(.opacity)
                }
                .transition(.opacity)
            }
        }
        // Evidence (closure fU23_ @ 0x1001d1ba0): the drag hint is its own
        // overlay gated on `dropping` (@State from isTargeted), wrapped
        // .transition(.scale(0.9?, .center).combined(.opacity)) with
        // .allowsHitTesting(false) — ZStack{ (border rect padded 10,
        // shadow{overlay{…pill…}}) } per the fU23_ mangling.
        .overlay {
            if dropping {
                DropHint()
            }
        }
    }
}

/// The border-and-pill drag hint.
/// Evidence (closure fU23_ @ 0x1001d1ba0): ZStack{ (border rect padded 10,
/// shadow{overlay{…pill…}}) } wrapped .allowsHitTesting(false) and
/// .transition(.scale(0.9?, .center).combined(.opacity)).
private struct DropHint: View {
    var body: some View {
        ZStack {
            dropBorder
            pill
        }
        .allowsHitTesting(false)
        .transition(.scale(scale: 0.9, anchor: .center).combined(with: .opacity))
    }

    private var dropBorder: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(Studio.accent.opacity(0.8), style: StrokeStyle(lineWidth: 2.5))
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Studio.accent.opacity(0.06))
            )
            .padding(10)
    }

    private var pill: some View {
        HStack {
            Bloom(size: 22, open: true)
            VStack(alignment: .leading, spacing: 1) {
                Text("Drop to sort")
                    .font(.custom("HiraginoSans-W6", fixedSize: 14.0 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Text("Files are named and filed where they are. A folder is added to your folders.")
                    .font(.system(size: 11.5 * Studio.textScale as CGFloat, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
        }
        .padding(18)
        .frame(height: 60)
        .background(Capsule().fill(Studio.card))
        .overlay(Capsule().strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
        .shadow(color: Studio.shadow.opacity(2), radius: 20, x: 0, y: 8)
    }
}

extension MainView {
    // MARK: private helpers (all file-private in the original, hash 6164D24B…)

    /// The toolbar's items, extracted so the body type-checks in time.
    /// Evidence: ToolbarSpacer(SpacerSizing.flexible, placement: .automatic)
    /// at 0x1001d3010; SettingsLink ToolbarItem at .primaryAction (0x1001d3018
    /// + 0x1001d30ac); PageSwitch ToolbarItem at .principal with an if-let
    /// conditional (0x1001cd0f8/0x1001cd138); busy glass pill item from the
    /// body tree.
    @ToolbarContentBuilder
    private var chrome: some ToolbarContent {
        ToolbarSpacer(.flexible, placement: .automatic)
        ToolbarItem(placement: .primaryAction) {
            SettingsLink {
                Label("Settings", systemImage: "gearshape")
            }
            .help("Settings")
        }
        ToolbarItem(placement: .principal) {
            if _model.searching {
                PageSwitch(first: ("Files", .browse), second: ("Answers", .insights))
            }
        }
        if let busy = busyText {
            ToolbarItem {
                HStack {
                    DottedRing(dots: 8, size: 12, spinning: true)
                    Text(busy)
                }
                .padding(.horizontal, 10)
                .glassEffect(.regular.interactive(), in: Capsule())
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    /// The detail column: canvas plus the current page.
    /// Evidence: the ZStack's second child chains (outermost first, from the
    /// 0x1001cb49c mangling) transition → zIndex → id → environment → page,
    /// so the source order is environment, id, zIndex, transition.
    /// The window's title. Driven-run AX evidence: stages 01–07 (fresh launch,
    /// locked, welcome overlay up) the window is titled "History – Every
    /// change File Florist made. Undo puts files back where they were." — so
    /// (a) the sidebar's DEFAULT selection is .history, (b) the title follows
    /// the sidebar, not the visible page (KeyPage was showing underneath).
    /// Stage 08+ with the Downloads folder selected: the window is "Downloads"
    /// (folder.lastPathComponent). The " – " composition is runtime-built (no
    /// composed cstring exists; the History subtitle is the 69-char cstring at
    /// 0x1006c7f40, referenced by HistoryView.body @0x100179b80; count 0x45
    /// decoded from the 0xD000-literal form at 0x100179b8c).
    private var pageTitle: String {
        switch _model.sidebar {
        case .overview: return "Overview"
        case .browse: return "Browse"
        case .insights: return "Insights"
        case .history: return "History – Every change File Florist made. Undo puts files back where they were."
        case .fileMap: return "File Map"
        case .cleanup: return "Cleanup"
        case .folder(let url): return url.lastPathComponent
        }
    }

    private var detail: some View {
        ZStack {
            StudioCanvas()
            page
                .environment(\.textSize, _model.textSize)
                .id(pageKey)
                .zIndex(1)
                // Evidence (body disasm 0x1001cbd30–0x1001cbe00): the page
                // transition is asymmetric — insertion .modifier(active:
                // PageArrival(), identity: …), removal .opacity.animation(
                // .easeOut(duration: 0.24)); stored via the transition slot
                // at +0x24, then zIndex/id/environment applied source-side.
                .transition(.asymmetric(
                    insertion: .modifier(active: PageArrival(shown: 0), identity: PageArrival(shown: 1)),
                    removal: .opacity.animation(.easeOut(duration: 0.24))))
        }
        .animation(Studio.gentle, value: pageKey)
        .onChange(of: pageKey, initial: true) { }
    }

    /// The current page (private computed view, mangled AC4page33_6164D24B…).
    /// Evidence (session 22, full _symbolic tree decode):
    ///   _ConditionalContent<_ConditionalContent<KeyPage, SearchView>,
    ///     _ConditionalContent<_ConditionalContent<_ConditionalContent<FolderView, HistoryView>,
    ///       _ConditionalContent<FileMapView, BrowserView>>,
    ///     _ConditionalContent<_ConditionalContent<InsightsView, OverviewView>, CleanupView>>>
    /// — the KeyPage/SearchView pair sits INSIDE the outer `.first` branch, so
    /// the source gates both behind one `if locked || searching`. The getter
    /// (0x1001cbe9c) confirms: locked → inner disc 0 (KeyPage) straight away,
    /// else searching → inner disc 1 (SearchView), else the switch — and the
    /// 7-case switch's balanced buildEither tree fixes the source order as
    /// folder, history, fileMap, browse, insights, overview, cleanup.
    @ViewBuilder
    private var page: some View {
        if locked || searching {
            if locked {
                KeyPage()
            } else {
                SearchView()
            }
        } else {
            switch _model.sidebar {
            case .folder(let folder): FolderView(folder: folder)
            case .history: HistoryView()
            case .fileMap: FileMapView()
            case .browse: BrowserView()
            case .insights: InsightsView()
            case .overview: OverviewView()
            case .cleanup: CleanupView()
            }
        }
    }

    /// The key the detail area swaps on. Evidence: the .id(String) on the
    /// page; "key"/"search" from the small-string decode, the sidebar cases
    /// spelled out (the original SidebarItem has payloads, so no rawValue).
    private var pageKey: String {
        if locked { return "key" }
        if searching { return "search" }
        switch _model.sidebar {
        case .folder(let url): return "folder-\(url.absoluteString)"
        case .browse: return "browse"
        case .insights: return "insights"
        case .overview: return "overview"
        case .history: return "history"
        case .fileMap: return "fileMap"
        case .cleanup: return "cleanup"
        }
    }

    /// Whether the florist still needs a licence (Access.unlicensed == case 1
    /// in the binary’s locked getter at 0x1001d36c0).
    private var locked: Bool {
        _model.access == .unlicensed
    }

    private var searching: Bool {
        _model.searching
    }

    private var importOffer: ImportOffer? {
        guard let volume = _model.folders.first else { return nil }
        return _model.importing != nil ? ImportOffer(volume: volume, files: []) : nil
    }

    /// What the glass pill in the toolbar says while work happens.
    private var busyText: String? {
        if let folder = _model.lookingInside {
            return "Looking inside “\(folder.lastPathComponent)”"
        }
        if _model.importing != nil {
            return "Sorting what was imported…"
        }
        return nil
    }
}

// MARK: - the shop front's own sheets and switches (private to this file)

/// The search field and the four sheets hanging off the shop window.
private struct ShopChrome: ViewModifier {
    @Environment(AppModel.self) private var _model

    func body(content: Content) -> some View {
        content
            .searchable(text: Binding(get: { _model.searchText }, set: { _model.searchText = $0 }),
                        prompt: "Find a file by what it is")
            .sheet(item: Binding(get: { _model.splitOffer }, set: { _model.splitOffer = $0 })) { offer in
                SplitSheet(offer: offer)
            }
            .sheet(item: Binding(get: { _model.importOffer2 }, set: { _model.importOffer2 = $0 })) { offer in
                ImportSheet(offer: offer)
            }
            .sheet(item: Binding(get: { _model.proOffer }, set: { _model.proOffer = $0 })) { offer in
                ProSheet(offer: offer)
            }
            .sheet(item: Binding(get: { _model.explaining }, set: { _model.explaining = $0 })) { why in
                WhySheet(why: why)
            }
    }
}

/// The question sheet shown when a file could go two ways.
/// Evidence: (WhySheet in _6164D24B…) closure #1 tree —
/// HStack{(FileTile, VStack{(MixedTitle, truncationMode.0, (truncationMode.0)?)})},
/// _ConditionalContent{(transition.0), HStack{(DottedRing, Text)}},
/// HStack{(buttonStyle.0, Spacer, keyboardShortcut.0)}.
struct WhySheet: View {
    let why: AppModel.Explanation

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 10) {
                FileTile(url: why.url, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    MixedTitle(before: "Should ", accent: "this file", after: " go here?", size: 15,
                               localizesAccent: true, translated: true)
                    Text(why.url.lastPathComponent)
                        .truncationMode(.middle)
                    if let proposal = why.proposal {
                        Text(proposal.newName)
                            .truncationMode(.middle)
                    }
                }
            }
            if let entry = why.entry {
                HStack(spacing: 8) {
                    DottedRing(dots: 8, size: 12, spinning: false)
                    Text(entry.to.lastPathComponent)
                }
                .transition(.blurReplace)
            }
            HStack {
                Button {
                } label: {
                    Text("Keep it here")
                }
                .buttonStyle(PillButtonStyle())
                Spacer()
                Button {
                } label: {
                    Text("Put it away")
                }
                .buttonStyle(PillButtonStyle(prominent: true))
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .studioCard(radius: 16, highlighted: false)
    }
}

/// The two-page switch the toolbar shows while searching.
/// Evidence: Tidy.(PageSwitch in _6164D24B…) — fields _model:
/// Environment<AppModel>, first/second: (title: LocalizedStringKey,
/// item: SidebarItem). body closure #3 = TupleView<(tag.0, tag.0)> —
/// two tagged children; closure #1 @Sendable () -> Int computes
/// `_model.sidebar == <item> ? 1 : 0` (Environment<AppModel>.wrappedValue
/// → field at +0x9e8 → __derived_enum_equals(SidebarItem,SidebarItem) →
/// and #1); closure #2 @Sendable (Int) -> () sets the sidebar item back.
/// i.e. a two-segment Picker over the model's sidebar selection.
struct PageSwitch: View {
    @Environment(AppModel.self) private var _model
    let first: (title: LocalizedStringKey, item: SidebarItem)
    let second: (title: LocalizedStringKey, item: SidebarItem)

    var body: some View {
        Picker("", selection: Binding(
            get: { _model.sidebar == second.item ? 1 : 0 },
            set: { _model.sidebar = $0 == 1 ? second.item : first.item }
        )) {
            Text(first.title).tag(0)
            Text(second.title).tag(1)
        }
        .pickerStyle(.segmented)
        .fixedSize()
    }
}

// MARK: - file-mates (per FF_FILE_MAP: Sidebar, AutoSortSwitch, PageArrival,
// SidebarIcon, StatusPill, CountPill, Bloom, PlumPetal)

/// The folders and pages column.
/// Evidence (session 22, full disassembly of the list closure 0x1001d9a40):
/// the List content is a TupleView of THREE Sections —
///   Section("Folders") { ForEach(folders) { HStack<(Label<Text, SidebarIcon>,
///     Spacer, _ConditionalContent<transition{DottedRing}, CountPill>)>
///     .contextMenu{ Button, Button }.tag(.folder(url)) } }
///   Section("Browse") { Label("All Files", systemImage: "square.grid.2x2").tag(.browse) }
///   Section("Activity") { TupleView<(Label("Today", "sun.horizon").tag,
///     Label("History", "clock.arrow.circlepath").tag,
///     Label("Clean Up", "sparkles").tag …tourStop-wrapped)>) }
/// with the strings byte-decoded from the small-string immediates:
/// "Folders" @0x1001d9ce4, "Browse" @0x1001d9df8, "Activity" @0x1001d9f14,
/// "All Files" @0x1001dba58 (icon "square.grid.2x2" @0x1001e82c8, line 387),
/// "Today" @0x1001dc840 (icon "sun.horizon" @0x1001dcba8), "History"
/// @0x1001dcc48 (icon cstring 'clock.arrow.circlepath' @0x1006c6360 via
/// adrp+add at 0x1001dcfac), "Clean Up" @0x1001dd40c (icon "sparkles"
/// @0x1001e827c, line 413), "Show in Finder" context item @0x1001db2d0,
/// "Stop Sorting This Folder" @0x1006c8dd0. The foot (0x1001dd928 +
/// 0x1001de750): Button<Label>("Add Folder…", systemImage: "plus")
/// .buttonStyle(.borderless), AutoSortSwitch .tourStop(.autoSort, arrow:),
/// DemoPill | help{ StatusPill }.plain }.
struct Sidebar: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        List(selection: Binding(get: { _model.sidebar }, set: { _model.sidebar = $0 })) {
            Section("Folders") {
                ForEach(_model.folders, id: \.self) { folder in
                    HStack {
                        Label {
                            Text(folder.lastPathComponent)
                        } icon: {
                            SidebarIcon(folder: folder)
                        }
                        Spacer()
                        if _model.state(for: folder).scanning {
                            DottedRing(dots: 8, size: 10, spinning: true)
                                .transition(.opacity)
                        } else {
                            CountPill(count: _model.state(for: folder).pending.count)
                        }
                    }
                    .contextMenu {
                        Button("Show in Finder") {
                            NSWorkspace.shared.open(folder)
                        }
                        Button("Stop Sorting This Folder") {
                            _model.stopSorting(folder)
                        }
                    }
                    .tag(SidebarItem.folder(folder), includeOptional: true)
                }
            }
            Section("Browse") {
                Label("All Files", systemImage: "square.grid.2x2")
                    .tag(SidebarItem.browse)
            }
            Section("Activity") {
                Label("Today", systemImage: "sun.horizon")
                    .tag(SidebarItem.overview)
                Label("History", systemImage: "clock.arrow.circlepath")
                    .tag(SidebarItem.history)
                Label("Clean Up", systemImage: "sparkles")
                    .tag(SidebarItem.cleanup)
            }
        }
        // The translucent sidebar: the system's material shows through the
        // list. Evidence: the driven run's screenshots — the original's
        // sidebar renders the grey system material (196,193,191) over the
        // desktop, while a plain list renders opaque; `.sidebar` is the
        // style that restores the material.
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom) {
            sidebarFoot
        }
    }

    /// The sidebar's foot: the add-folder button, the auto-sort switch and
    /// the state pill. Evidence: 0x1001dd928 — frame(minWidth:idealWidth:
    /// maxWidth:…) { padding { VStack<(Button<Label>.borderless,
    /// tourStop{AutoSortSwitch}, DemoPill | help{StatusPill .plain}?)> } }.
    private var sidebarFoot: some View {
        VStack(spacing: 8) {
            Button {
                _model.addFolder()
            } label: {
                Label("Add Folder…", systemImage: "plus")
            }
            .buttonStyle(.borderless)
            AutoSortSwitch()
                .tourStop(.autoSort, arrow: .trailing)
            if _model.access == .unlicensed {
                DemoPill()
            } else if let status = _model.statusPill {
                Button {
                    _model.sidebar = .overview
                } label: {
                    StatusPill(symbol: "eye", text: status, tint: nil)
                }
                .buttonStyle(.plain)
                .help(status)
            } else {
                // The naming-mode pill: which brain names the files.
                // Evidence: "Naming by rules" / "Naming with Apple
                // Intelligence" (strings @0x1001de9b0 / 0x1006c8d90), the
                // help text "Apple Intelligence is off in Settings." +
                // " Click to choose how files are named." (@0x1006c8cd0/d30).
                Button {
                    _model.sidebar = .overview
                } label: {
                    StatusPill(symbol: _model.aiStatus == .ready ? "brain" : "gearshape",
                               text: _model.aiStatus == .ready
                                   ? "Naming with Apple Intelligence"
                                   : "Naming by rules",
                               tint: nil)
                }
                .buttonStyle(.plain)
                .help(_model.aiStatus == .ready
                      ? "Naming with Apple Intelligence"
                      : "Apple Intelligence is off in Settings. Click to choose how files are named.")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
    }
}

/// One folder's icon in the sidebar.
/// Evidence: SidebarIcon body 0x1001d45bc — Image(systemName: String) with
/// BounceSymbolEffect(.down, byLayer) options .nonRepeating (Symbols
/// framework), activated when the folder's state changes.
struct SidebarIcon: View {
    let folder: URL
    @Environment(AppModel.self) private var _model

    var body: some View {
        Image(systemName: iconName)
            .symbolEffect(.bounce.down.byLayer, options: .nonRepeating,
                           value: _model.state(for: folder).pending.count)
    }

    private var iconName: String {
        _model.state(for: folder).scanning ? "folder.fill.badge.gearshape" : "folder.fill"
    }
}

/// The count of files waiting in a folder, as a small pill.
/// Evidence: CountPill body 0x1001d3d48 — Text with a string interpolation
/// (localized), Font.system(size:…, weight: .semibold, design: …).
struct CountPill: View {
    let count: Int

    var body: some View {
        if count > 0 {
            Text("\(count)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Studio.muted)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(Studio.slot))
        }
    }
}

/// The florist's current one-line state, as a pill in the sidebar foot.
/// Evidence: StatusPill (file-mate of Sidebar) — plain-button pill with a
/// help tooltip (0x1001dd928 tail).
/// Evidence: StatusPill (MainView.swift's file-private hash) — fields
/// symbol: String, text: String, tint: Color?; rendered as a
/// .buttonStyle(.plain) pill with .help(String) in the sidebar foot.
struct StatusPill: View {
    let symbol: String
    let text: String
    let tint: Color?

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 9 * Studio.textScale))
            Text(text)
                .font(.custom("HiraginoSans-W6", fixedSize: 10.5 * Studio.textScale))
                .lineLimit(1)
        }
        .foregroundStyle(tint ?? Studio.muted)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(Studio.slot))
        .overlay(Capsule().strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
        .buttonStyle(.plain)
    }
}

/// The auto-sort toggle in the sidebar foot.
/// Evidence: AutoSortSwitch (file-mate; 0x1001dd928 wraps it in
/// tourStop(_:arrow:when:)) — strings "Auto-sort" + "Sort new files as they
/// arrive" / "New files, as they arrive".
struct AutoSortSwitch: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        Toggle(isOn: Binding(get: { _model.automaticSince != nil },
                             set: { _model.setAutoSort($0) })) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Auto-sort")
                    .font(.custom("HiraginoSans-W6", fixedSize: 12 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Text(_model.automaticSince != nil
                     ? "Sort new files as they arrive"
                     : "New files, as they arrive")
                    .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
    }
}

/// The page-arrival transition modifier (fully decoded this session).
/// Evidence: body(content:) getter 0x1001d3a90 — a ViewModifier + Animatable
/// (witnesses at 0x1001d3c00/_makeView, 0x1001d3ce8 animatableData = single
/// Double round-trip of `shown`). Body math (0x1001d3b7c-0x1001d3bc0):
///   progress = 1 - shown (fmov 1.0; fsub)
///   offset CGSize = (0, progress * 10)  [str xzr, str d1 pair]
///   opacity      = progress * 5         [str d8 + flag byte]
/// with the reduceMotion || animationsOff path (w24, tbz at 0x1001d3b64)
/// forcing both to zero. `.modifier(active: PageArrival(shown: 0),
/// identity: PageArrival(shown: 1))` per the MainView construction at
/// 0x1001cbcd2 (identity = 1.0 literal 0x3ff0000000000000).
struct PageArrival: ViewModifier, Animatable {
    var shown: Double
    @Environment(\.accessibilityReduceMotion) private var _reduceMotion
    @Environment(\.animationsOff) private var _animationsOff

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    func body(content: Content) -> some View {
        let progress: Double = (_reduceMotion || _animationsOff) ? 0 : 1 - shown
        return content
            .offset(y: progress * 10)
            .opacity(progress * 5)
    }
}

/// A plum blossom, drawn petal by petal.
/// Evidence: ForEach over PlumPetal with RadialGradient(petalBase→petalTip),
/// rotation/scale/opacity/blendMode, optional PlumStamens center;
/// fields: size: CGFloat, open: Bool, @Environment(\.reduceMotion/_animationsOff/
/// \.colorScheme). Sizes scale against the dynamic-type mark.
struct Bloom: View {
    let size: CGFloat
    let open: Bool
    @Environment(\.accessibilityReduceMotion) private var _reduceMotion
    @Environment(\.animationsOff) private var _animationsOff
    @Environment(\.colorScheme) private var _colorScheme

    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { index in
                PlumPetal(index: index)
                    .frame(width: size, height: size)
            }
            if size >= 18 {
                PlumStamens()
                    .frame(width: size * 0.3, height: size * 0.3)
            }
        }
        .scaleEffect(open ? 1 : 0.4)
        .opacity(open ? 1 : 0.6)
        .blendMode(.multiply)
    }
}

/// One petal of the plum blossom.
/// Evidence: RadialGradient from petalBase to petalTip, rotated by index.
struct PlumPetal: View {
    let index: Int

    var body: some View {
        PetalShape()
            .fill(RadialGradient(colors: [Studio.petalTip, Studio.petalBase],
                                 center: .center,
                                 startRadius: 0,
                                 endRadius: 12))
            .rotationEffect(.degrees(Double(index) * 72))
    }
}

/// The petal's silhouette.
struct PetalShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                          control: CGPoint(x: rect.maxX, y: rect.midY))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                          control: CGPoint(x: rect.minX, y: rect.midY))
        return path
    }
}

/// A chip shown when the florist isn't sure where a file goes.
struct NotSureChip: View {
    var body: some View { EmptyView() }
}
