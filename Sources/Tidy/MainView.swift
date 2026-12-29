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
        // The NavigationSplitView and each overlay were extracted into their
        // own computed properties: one 15+-modifier chain on a single
        // expression blew Xcode's type-checker budget (run 52225345049,
        // "unable to type-check this expression in reasonable time" at the
        // detail: slot). Semantics unchanged — the same modifiers in the
        // same order.
        windowFurniture
            .overlay { welcomeOverlay }
            .overlay { tourOverlay }
            .overlay { viewerOverlay }
            .overlay { commandBarOverlay }
            .overlay { dropHintOverlay }
    }

    /// The split view plus the window-level furniture (search, sheets, drag),
    /// extracted from the body chain so the real SDK's type-checker stays
    /// in budget (runs 52225345049/52231764957 both blew it on a 17-modifier
    /// chain; the Linux stubs typecheck the same source fine).
    private var windowFurniture: some View {
        splitView
            .searchable(text: Binding(get: { _model.searchText }, set: { _model.searchText = $0 }),
                        placement: .sidebar,
                        prompt: "Find a file by what it is")
            // The search page shows while the field carries text. Evidence: the
            // page conditional's `searching` gate (MainView body getter 0x1001cbe9c:
            // locked → KeyPage, else searching → SearchView) against the stored
            // AppModel.searching Bool (getter 0x10000d5a8 `ldrb [x0]`) — the
            // field's own onChange is what flips it (the searchable text setter's
            // Task at 0x10000d0b4 runs the search itself).
            .onChange(of: _model.searchText) { _, text in
                _model.searching = !text.isEmpty
            }
            // The window fronts when asked (Help › Open File Florist, the pond's
            // row, the intents). Evidence: showWindow ticks windowRequest (the
            // LazyState +1 at 0x1000463f4) after NSApp.setActivationPolicy(.regular);
            // the count is what the view sees.
            .onChange(of: _model.windowRequest) { _, _ in
                NSApp.activate(ignoringOtherApps: true)
            }
            // The welcome screens cover the window (VLM-verified: no sidebar is
            // visible until the welcome flow finishes). NOTE: the original
            // has NO navigationSplitViewVisibility call — its NavigationSplitView
            // is the plain sidebar:detail: init (ffmain 19607) and the welcome
            // is a full-window overlay at zIndex 20 (closure fU18 @ 0x1001cf750),
            // so the sidebar is hidden by COVERAGE, not by column visibility.
            // (CI 52269328446: the modifier doesn't exist on the macOS 26 SDK.)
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
            .dropDestination(for: URL.self) { (urls: [URL], _: CGPoint?) -> Bool in
                _model.draggingInside = .now
                _model.receive(urls.filter(\.isFileURL))
                return true
            } isTargeted: { (entering: Bool) in
                dropping = entering
            }
    }

    /// The split itself — sidebar + detail, with the chrome and the title.
    private var splitView: some View {
        NavigationSplitView {
            Sidebar()
                .navigationSplitViewColumnWidth(min: 210, ideal: 236, max: 320)
        } detail: {
            detail

                .toolbar {
                    chrome

                }
                // The window wears the page's name, but the title item itself
                // is removed from the toolbar. Evidence: the binary's
                // .navigationTitle + .toolbar(removing: .title) modifier pair
                // (ToolbarDefaultItemKind mangles); the driven run — the
                // original's window is TITLED "Downloads" in AX yet draws NO
                // title strip in the toolbar area.
                // The title ALWAYS follows the sidebar — the welcome
                // stages 01-07 show "History – Every change File Florist
                // made. Undo puts files back where they were." (AX ground
                // truth; the sidebar default is .history), NOT "File
                // Florist".
                .navigationTitle(pageTitle)
                .toolbar(removing: .title)
        }
    }

    // The four overlays, extracted (checker-budget fix). Evidence per block
    // unchanged from the single-chain version.

    /// Evidence (session 15, closure fU18_ @ 0x1001cf750; re-disassembled in
    /// session 34): the welcome is an overlay gated on !welcomed (field offset
    /// 0x888, tbz → nil), the content wrapped .transition(.opacity).zIndex(20):
    ///   zIndex(Sd){ transition<A>(Opacity){ WelcomeView } }
    /// The instantiated body type (0x1001cf8f4) is exactly
    ///   ModifiedContent<ModifiedContent<WelcomeView, _TraitWritingModifier<
    ///     TransitionTraitKey>>, _TraitWritingModifier<ZIndexTraitKey>>
    /// and the zIndex double is 0x4034000000000000 = 20 (0x1001cfae8) — NO
    /// padding anywhere in the chain. (Our earlier .padding(24) inset was what
    /// made the rebuilt welcome a floating panel with the sidebar's edge
    /// and the History page showing around it; the original's welcome covers
    /// the whole window — the StudioCanvas inside ignores the safe area.)
    @ViewBuilder private var welcomeOverlay: some View {
        if !_model.welcomed {
            WelcomeView()
                .transition(.opacity)
                .zIndex(20)
        }
    }

    /// The lesson, over the main window once it's welcomed. Evidence:
    /// MainView's overlay tree (session 11 decode of the body mangle) has
    /// the TourOverlay branch alongside the welcome/viewer branches; the
    /// AX tree at the main window shows the lesson card OVER the split
    /// view (stage-08 elements dump).
    @ViewBuilder private var tourOverlay: some View {
        if _model.welcomed, _model.tour != nil {
            TourOverlay()
                .transition(.opacity)
                .zIndex(15)
        }
    }

    /// Evidence (closure fU19_ @ 0x1001cfb30): the viewer overlay is gated
    /// on the optional `previewing` (Previewing? at 0x1000…, if-let binding),
    /// .transition(.opacity).zIndex(10).
    @ViewBuilder private var viewerOverlay: some View {
        if let previewing = _model.previewing {
            ViewerOverlay(shown: previewing)
                .transition(.opacity)
                .zIndex(10)
        }
    }

    /// Evidence (closure fU15_ @ 0x1001e3d20): the command bar is gated on
    /// commandBarShown (offset 0x8c8) and is a ZStack of a tap-away scrim
    /// (Color.ignoresSafeArea.onTapGesture) and the padded bar:
    ///   transition{ ZStack{ ( onTapGesture{ignoresSafeArea{Color}},
    ///     transition(AnyTransition){ padding(Edge.Set?, CGFloat?){ CommandBar } } ) } } .transition(.opacity)
    @ViewBuilder private var commandBarOverlay: some View {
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

    /// Evidence (closure fU23_ @ 0x1001d1ba0): the drag hint is its own
    /// overlay gated on `dropping` (@State from isTargeted), wrapped
    /// .transition(.scale(0.9?, .center).combined(.opacity)) with
    /// .allowsHitTesting(false) — ZStack{ (border rect padded 10,
    /// shadow{overlay{…pill…}}) } per the fU23_ mangling.
    @ViewBuilder private var dropHintOverlay: some View {
        if dropping {
            DropHint()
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
    /// Evidence (session 22 + session 23 re-decode of the raw body-mangle
    /// segment at 0x10066c2ec): the toolbar tuple is
    ///   TupleToolbarContent<(ToolbarSpacer,
    ///     ToolbarItem<(), ModifiedContent<SettingsLink<Label<Text,Image>>,
    ///       help(LocalizedStringKey)>>,        // 0x10066e4fa symbolic
    ///     ToolbarItem<(), _ConditionalContent<PageSwitch…, Picker<TextSize>?>?>,
    ///     conditional DottedRing glass pill)>
    /// ToolbarSpacer(SpacerSizing.flexible, placement: .automatic) at
    /// 0x1001d3010; SettingsLink ToolbarItem at .primaryAction (0x1001d3018
    /// + 0x1001d30ac); ONE .principal ToolbarItem whose content is the
    /// _ConditionalContent<PageSwitch, Optional<Optional<Picker>>> form
    /// ('GSgSg' + 'GQo_GA70_ySSGGA24_8AppModelC8TextSizeOG_Qo_' — the picker
    /// lives INSIDE the principal item, not in its own item); busy glass
    /// pill item from the body tree. The driven run's AX dumps prove the
    /// principal slot renders EMPTY when not searching and no viewer is up
    /// (3 toolbar buttons at every stage 08-23).
    @ToolbarContentBuilder
    private var chrome: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            SettingsLink {
                Label("Settings", systemImage: "gearshape")
            }
            .help("Settings")
        }
        // Pixel-verified ground truth (52178267407 stage-08, y40-75 scan):
        // the ORIGINAL's toolbar row = [sidebar-toggle 211-229] [gear 263-279
        // + refresh 299-312 IN ONE GLASS PILL] — both at the LEADING edge
        // (macOS 26 Liquid Glass groups adjacent leading items) — and NO
        // window-title text in the toolbar (the title area is empty; the
        // brand lockup lives in the page content below). Our old leading
        // ToolbarSpacer pushed the gear to the far trailing edge (x≈990) —
        // the spacer belongs AFTER the leading group, pushing the principal
        // to the center. The (ToolbarSpacer, ToolbarItem) pair in the body
        // mangle reads as these two adjacent elements in either fold order.
        ToolbarSpacer(.flexible, placement: .automatic)
        // The .principal item is a single conditional: the page switch while
        // searching, ELSE the TextSize picker while a file is open in the
        // viewer — and NOTHING at all otherwise. Evidence (raw mangle
        // 'GQo_GA70_ySSGGA24_8AppModelC8TextSizeOG_Qo_'): the picker rides
        // INSIDE the same ToolbarItem's _ConditionalContent as PageSwitch,
        // wrapped in Optionals ('GSgSg'). Driven-run AX ground truth: at
        // stages 08-23 (not searching, no viewer open) the original's
        // toolbar holds exactly three buttons — sidebar toggle + gear + the
        // folder page's own item — so the principal slot renders EMPTY there.
        ToolbarItem(placement: .principal) {
            if _model.searching {
                PageSwitch(first: ("Files", .browse), second: ("Answers", .insights))
            } else if _model.previewing != nil {
                Picker("Text size", selection: Binding(
                    get: { _model.textSize },
                    set: { _model.textSize = $0 }
                )) {
                    ForEach(AppModel.TextSize.allCases, id: \.self) { size in
                        Text(size.title).tag(size)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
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
        switch _model.selection {
        // Evidence: the driven run's window titles — "Downloads" on a folder
        // page, "History – Every change File Florist made. Undo puts files
        // back where they were." on the history page (the subtitle literal is
        // 0x1006c7f40; "History" rides along as the page's own small string),
        // and the browser page is "All Files Browser" (0x1006cb490).
        case .overview: return "Today"
        case .browse: return "All Files Browser"
        case .insights: return "Insights"
        case .history: return "History – Every change File Florist made. Undo puts files back where they were."
        case .fileMap: return "File Map"
        case .cleanup: return "Clean Up"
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
            switch _model.selection {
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
        switch _model.selection {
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
                        placement: .toolbar,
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
                    MixedTitle(before: "Should ", accent: "this file", after: " go here?", size: 24,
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
                .transition(.blurReplace(.downUp))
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
/// `_model.selection == <item> ? 1 : 0` (Environment<AppModel>.wrappedValue
/// → field at +0x9e8 → __derived_enum_equals(SidebarItem,SidebarItem) →
/// and #1); closure #2 @Sendable (Int) -> () sets the sidebar item back.
/// i.e. a two-segment Picker over the model's sidebar selection.
struct PageSwitch: View {
    @Environment(AppModel.self) private var _model
    let first: (title: LocalizedStringKey, item: SidebarItem)
    let second: (title: LocalizedStringKey, item: SidebarItem)

    var body: some View {
        Picker("", selection: Binding(
            get: { _model.selection == second.item ? 1 : 0 },
            set: { _model.selection = $0 == 1 ? second.item : first.item }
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
/// Evidence (session 15): body closure 0x1001d9a40 — the List content is a
/// TupleView of a Section(Text("Folders")) over ForEach(folders) whose rows
/// are HStack<(Label<Text, SidebarIcon>, Spacer, _ConditionalContent<
/// transition{DottedRing}, CountPill>)> with .contextMenu and
/// .tag(item, includeOptional: true); then the pages. The bottom inset
/// (0x1001dd928) is frame(9-param){ padding{ VStack<( Button<Label>.
/// buttonStyle(.borderless), tourStop(...){ AutoSortSwitch },
/// _ConditionalContent<DemoPill, help(String){ StatusPill
/// .buttonStyle(.plain) }?> )> } }. Strings: "Folders" (de 315), "Browse"
/// (317, "All Files"), "Auto-sort" (323), "Sort new files as they arrive"
/// (324), "Stop Sorting This Folder" (context menu), "Free trial · %lld days
/// left" (DemoPill).
struct Sidebar: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        List(selection: Binding(get: { _model.selection }, set: { _model.selection = $0 })) {
            // Section 1 of 3 — the folders File Florist watches.
            // Evidence (closure #3 of the body, 0x1001d9a40): Section<Text,
            // ForEach<[URL], URL, contextMenu…>, EmptyView>; the header is the
            // small-string "Folders" (mov/movk at 0x1001d9d7c, 0xE7 count);
            // the context menu holds TWO buttons (closure #2 → TupleView<
            // (Button<Text>, Button<Text>)>): "Stop Sorting This Folder"
            // (0x1006c8bf0) and the small-string "Show in Finder"
            // (mov/movk at 0x1001db2cc, 0xEE count 14).
            Section("Folders") {
                ForEach(_model.folders, id: \.self) { folder in
                    HStack {
                        Label {
                            Text(folder.lastPathComponent)
                        } icon: {
                            SidebarIcon(symbol: Sidebar.icon(for: folder),
                                        selected: _model.selection == .folder(folder),
                                        tint: Studio.accent)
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
                        Button("Stop Sorting This Folder") {
                            _model.stopSorting(folder)
                        }
                        Button("Show in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([folder])
                        }
                    }
                    .tag(SidebarItem.folder(folder), includeOptional: true)
                }
            }
            // Section 2 of 3 — the browser. Evidence: Section<Text, tag…,
            // EmptyView> with ONE row; the icon is the small-string
            // "square.grid.2x2" (mov/movk at 0x1001e82c8, 0xEF count 15).
            Section("Browse") {
                Label {
                    Text("All Files")
                } icon: {
                    SidebarIcon(symbol: "square.grid.2x2",
                                selected: _model.selection == .browse,
                                tint: Studio.accent)
                }
                .tag(SidebarItem.browse, includeOptional: true)
            }
            // Section 3 of 3 — the activity pages. Three rows, no more: the
            // Activity section's type is
            // Section<Text, TupleView<(tagged, tagged, tagged)>> (closure #3
            // 0x1001d9f48 → 0x1001dba78) and the small strings decode to
            // "Today" (0x1001dc884, sun.horizon), "History" (0x1001dcc90,
            // clock.arrow.circlepath) and "Clean Up" (0x1001dd458, sparkles).
            // Session 31's "Insights" first row was read from run
            // 52371315601's stage-08/23 stills — v1.1.0 (Sparkle had replaced
            // the original); 1.0.0 reaches the insights page through the
            // search-time PageSwitch ("Answers") and the tour, not the sidebar.
            // Each Activity row is TupleView<(Label<Text, SidebarIcon>, Spacer,
            // CountPill?)> (closures 0x1001dc5d0 / 0x1001dd050 / the inline
            // third) — a label, a spacer, and an optional count pill. Only the
            // Today row reads a count (AppModel.nudgeCount.getter at
            // 0x1001dc794); History and Clean Up carry none.
            Section("Activity") {
                HStack {
                    Label {
                        Text("Today")
                    } icon: {
                        SidebarIcon(symbol: "sun.horizon",
                                    selected: _model.selection == .overview,
                                    tint: Studio.accent)
                    }
                    Spacer()
                    CountPill(count: _model.nudgeCount)
                }
                .tag(SidebarItem.overview, includeOptional: true)
                HStack {
                    Label {
                        Text("History")
                    } icon: {
                        SidebarIcon(symbol: "clock.arrow.circlepath",
                                    selected: _model.selection == .history,
                                    tint: Studio.accent)
                    }
                    Spacer()
                }
                .tag(SidebarItem.history, includeOptional: true)
                HStack {
                    Label {
                        Text("Clean Up")
                    } icon: {
                        SidebarIcon(symbol: "sparkles",
                                    selected: _model.selection == .cleanup,
                                    tint: Studio.accent)
                    }
                    Spacer()
                }
                .tag(SidebarItem.cleanup, includeOptional: true)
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

    /// The sidebar's foot. Evidence (0x1001dd928): frame(min…max…alignment){
    /// padding { VStack<( Button<Label>.borderless, tourStop(.autoSort){
    /// AutoSortSwitch }, _ConditionalContent<DemoPill, help{StatusPill
    /// .plain}?> )> } } — the first element is the "Add Folder…" button
    /// (Label "Add Folder…" + systemImage "plus", both small strings:
    /// mov/movk at 0x1001de750 "Add Folder…" 0xAD count 13 and "plus" at
    /// 0x1001de780), then the auto-sort switch wrapped in tourStop, then
    /// the trial pill or the naming-state pill.
    private var sidebarFoot: some View {
        // The foot's rows LEAD: the VLM diff on the stage-08 crops shows the
        // original's "Add Folder…" left-aligned with the rows above (not
        // centered), and the mangled frame(minWidth:idealWidth:maxWidth:
        // alignment:) wrapper carries the leading alignment for the stack.
        VStack(alignment: .leading, spacing: 8) {
            Button {
                _model.addFolder()
            } label: {
                Label("Add Folder…", systemImage: "plus")
                    .foregroundStyle(Studio.accent)
            }
            .buttonStyle(.borderless)
            // Driven-run zoom: Add Folder hugs the leading edge (plus x≈25).
            .frame(maxWidth: .infinity, alignment: .leading)
            // The auto-sort row rides on its own card, inset from the
            // sidebar's material. Colour re-measured this session on the
            // UNDIMMED stage-13 still (the old #C2BBB5 sample came from the
            // veiled stage-08 frame, i.e. × 0.82): the card measures
            // (237,228,221) against the sidebar's (244,242,240) — that is
            // Studio.slot (EDE6D7 / 2D2924), the "slot a card has just left"
            // palette entry decoded from the one-time initialiser at
            // 0x1002d45ec.
            AutoSortSwitch()
                .tourStop(.autoSort, arrow: .trailing)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Studio.slot)
                )
            if _model.access == .unlicensed {
                DemoPill()
            } else if let status = _model.statusPill {
                Button {
                    // Evidence: the pill's action calls AppModel.
                    // showSettings(at: "naming") — the small-string "naming"
                    // (mov/movk at 0x1001de89c) feeds bl 0x10004d768 =
                    // Tidy.AppModel.showSettings(at: String?).
                    _model.showSettings(at: "naming")
                } label: {
                    // Evidence (0x1001dec4c-dec74): the symbol is the SHARED
                    // 18-char cstring 'apple.intelligence' (0x1006c7210, the
                    // same literal as the defaults key — count word 0x12,
                    // pointer 0x1006c7210-0x20 immortal per the shared-string
                    // encoding; the same -0x20/+count pattern decodes
                    // 'Naming with Apple Intelligence' = 0x1E for the text).
                    // VLM: the original shows a small gray flower-gear glyph —
                    // the apple.intelligence SF Symbol — on a PLAIN row (no
                    // pill capsule, no border). The tint is CONDITIONAL: the
                    // construction's csel at 0x1001dec2c-0x1001deca0 picks a
                    // colour (bl 0x1005f8b28 = the accent) when the model's
                    // ready byte is 1, 0 (nil) otherwise — gray on this
                    // runner (aiStatus .notSupported), accent once AI is on.
                    StatusPill(symbol: "apple.intelligence", text: status,
                               tint: _model.aiStatus == .ready ? Color(Studio.accent) : nil)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .leading)
                .help(_model.namingStatusHelp)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
    }

    /// The per-folder symbol names. Evidence: static Sidebar.icon(for: URL)
    /// 0x1001e84cc — URLsForDirectory(0xF = Downloads) ⇒ "arrow.down.
    /// circle.fill" (0x1006c8c30), URLsForDirectory(0xC = Desktop) ⇒
    /// "menubar.dock.rectangle" (0x1006c5ef0), a "screenshot" string compare
    /// (small string 0x1001e86a0) ⇒ "camera.viewfinder" (0x1006c8c10),
    /// otherwise "folder.fill" (small string 0x1001e8718).
    static func icon(for url: URL) -> String {
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
        if url == downloads { return "arrow.down.circle.fill" }
        let desktop = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
        if url == desktop { return "menubar.dock.rectangle" }
        if url.lastPathComponent == "screenshot" { return "camera.viewfinder" }
        return "folder.fill"
    }
}

/// One row's icon in the sidebar.
/// Evidence (fieldmd): symbol: String, selected: Bool, tint: Color,
/// @LazyState __chosen: Int. The body (0x1001d4918) reads `selected` (byte at
/// +0x10) and, when set, walks the LazyState get/increment(+1, trapping on
/// overflow)/set dance at 0x1001d49cc-0x1001d49e8 — the icon bounces once
/// every time its row becomes selected. (LazyState was replaced with @State:
/// the CI toolchain does not ship the attribute.)
struct SidebarIcon: View {
    let symbol: String
    let selected: Bool
    let tint: Color
    @State private var __chosen = 0
    @Environment(AppModel.self) private var _model

    var body: some View {
        Image(systemName: symbol)
            .symbolEffect(.bounce.byLayer, options: .nonRepeating, value: __chosen)
            .foregroundStyle(tint)
            .onChange(of: selected) { _, on in
                if on { __chosen += 1 }
            }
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
/// Driven-run VLM zoom (52178267407 stage-08/23): the original's naming row
/// is PLAIN — no slot capsule (ours had a beige pill the original lacks) —
/// and its glyph is the shop's flower mark (VLM: "scalloped flower/rosette,
/// gear with petal-like teeth"; no flower SF symbol exists in the binary's
/// cstrings, but the Bloom is the app's mark). Rendered as Bloom + gray text.
struct StatusPill: View {
    let symbol: String
    let text: String
    let tint: Color?

    /// Body evidence (0x1001e05f0 closure): TupleView<(
    /// foregroundStyle{ Image }, Text)> — a plain icon + caption row with
    /// NO capsule background, NO padding, NO border (the sidebar renders it
    /// as bare grey text on the material; VLM stage-08 confirmed the
    /// original's foot shows "⚙ Naming by rules" as plain text — our old
    /// capsule was the VLM-flagged pill). One font on the whole row:
    /// Font.system(size: 12 × textScale) (ldr 1.0 @0x10076b828, fmul 12.0
    /// at 0x1001e03b8); the .help tooltip and .buttonStyle(.plain) come
    /// from the caller (foot closure mangle: help{StatusPill}.plain).
    var body: some View {

        // A PLAIN row, not a capsule: the VLM diff on the stage-08 foot crop
        // shows the original's status as a small gray flower-gear icon + gray
        // text sitting directly on the sidebar material (no pill background,
        // no border), left-aligned with the other foot rows. One font on the
        // whole row (12 × textScale); the .buttonStyle(.plain) comes from the
        // foot's caller (help{StatusPill}.plain mangle).
        HStack(spacing: 5) {
            Image(systemName: symbol)
            Text(text)
                .lineLimit(1)
        }
        .font(.system(size: 12 * Studio.textScale))
        .foregroundStyle(tint ?? Studio.muted)
    }
}

/// The single-color five-petal flower mark the naming row wears — the same
/// plum-blossom silhouette as the Bloom, monochrome (driven-run zoom: the
/// original's glyph is dark gray, no gradient).
private struct StatusFlower: View {
    let tint: Color?

    var body: some View {
        ZStack {
            ForEach(0..<5) { index in
                PlumPetal(index: index)
                    .fill(tint ?? Studio.muted)
            }
        }
        .frame(width: 11, height: 11)
    }
}

/// The auto-sort toggle in the sidebar foot.
/// Evidence — closure #1 of the body (demangled): TupleView<(
///   frame(width:height:alignment:){ Image .symbolEffect(BounceSymbolEffect,
///     value: Bool).foregroundStyle(Color).font(Font).contentTransition(
///     ContentTransition) },                       ← the bolt, framed
///   VStack<TupleView<(Text, contentTransition(Text)>>, ← "Auto-sort" + "On"/"Off"
///   Spacer(),
///   Toggle<…>.labelsHidden().controlSize().toggleStyle(SwitchToggleStyle)
/// )>. Decodes this session: the symbol is "bolt" when off / "bolt.fill"
/// when on (csel at 0x1001df5e4-0x1001df60c: mov/movk "bolt"/"bolt.fill",
/// counts 0xE4/0xE9); the subtitle is "On"/"Off" (csel at 0x1001dffac,
/// 0x664f 0x66→"Off", 0x6e4f→"On"); the label font is Font.system(size:
/// 12 × textScale) (ldr 1.0 @0x10076b828 fmul 12.0 at 0x1001df620); the
/// tooltips are "On, even with the window closed. Files already in a
/// folder wait for you to press Sort." (0x1006c8d40) and "Off. New files
/// wait in their folder until you sort them." (0x1006c8d00).
struct AutoSortSwitch: View {
    @Environment(AppModel.self) private var _model

    private var isOn: Bool { _model.automaticSince != nil }

    var body: some View {
        HStack {
            Image(systemName: isOn ? "bolt.fill" : "bolt")
                .font(.system(size: 12 * Studio.textScale))
                .foregroundStyle(Studio.accent)
                .symbolEffect(.bounce, value: isOn)
                // CI fix (run 52066509112): ContentTransition.symbolEffect
                // requires a ContentTransitionSymbolEffect; .bounce is a
                // BounceSymbolEffect and does not conform on the macOS 26
                // SDK. .replace is the conforming symbol effect.
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 20, height: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text("Auto-sort")
                    .font(.system(size: 12 * Studio.textScale, weight: .semibold))
                    .foregroundStyle(Studio.ink)
                Text(isOn ? "On" : "Off")
                    .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                    .foregroundStyle(Studio.muted)
                    .contentTransition(.numericText())
            }
            Spacer()
            Toggle(isOn: Binding(get: { isOn },
                                 set: { _model.setAutoSort($0) })) {
                Text("Auto-sort")
            }
            .labelsHidden()
            .controlSize(.mini)
            .toggleStyle(.switch)
        }
        // (The tan inset card is applied by the sidebar foot's call site —
        // not here, to avoid doubling it.)
        .help(isOn
              ? "On, even with the window closed. Files already in a folder wait for you to press Sort."
              : "Off. New files wait in their folder until you sort them.")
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


/// A chip shown when the florist isn't sure where a file goes.
struct NotSureChip: View {
    var body: some View { EmptyView() }
}
