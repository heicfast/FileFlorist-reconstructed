import SwiftUI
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
                .navigationSplitViewColumnWidth(min: 190, ideal: 220, max: 280)
        } detail: {
            detail
            .toolbar {
                chrome
            }
        }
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
        .task {
            await _model.searchableItems()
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
                    .transition(.opacity)
                    .zIndex(20)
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
        .overlay {
            // Evidence (full body mangle, overlay tail): the overlay is a
            // TupleView of four independent conditional branches, in order:
            //   1. tour veil  — Color.shadow.ignoresSafeArea + CommandBar
            //      (.padding), gated on a Bool (the tour state);
            //   2. WelcomeView — .padding(24) when not yet welcomed;
            //   3. ViewerOverlay — Quick Look veil, Optional-gated;
            //   4. the drag pill — glassEffect HStack(DottedRing, Text)
            //      plus the drop-hint ZStack, gated on `dropping` (the
            //      _EnvironmentKeyWritingModifier<Bool> wrappers).
            if _model.tour != nil {
                TourOverlay()
            }
            if !_model.welcomed {
                WelcomeView()
                    .padding(24)
            }
            if let preview = _model.previewing {
                ViewerOverlay(shown: preview)
            }
            if dropping {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Studio.accent.opacity(0.8), style: StrokeStyle(lineWidth: 2.5))
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Studio.accent.opacity(0.06)))
                        .padding(10)
                    HStack {
                        Bloom(size: 22, open: true)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Drop to sort")
                                .font(.custom("HiraginoSans-W6", fixedSize: 14 * Studio.textScale))
                                .foregroundStyle(Studio.ink)
                            Text("Files are named and filed where they are. A folder is added to your folders.")
                                .font(.system(size: 11.5 * Studio.textScale, design: .serif))
                                .foregroundStyle(Studio.muted)
                        }
                    }
                    .padding(18)
                    .frame(height: 60)
                    .background(Capsule().fill(Studio.card))
                    .overlay(Capsule().strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
                    .shadow(color: Studio.shadow.opacity(2), radius: 20, x: 0, y: 8)
                }
                .allowsHitTesting(false)
                .transition(.scale(scale: 0.9, anchor: .center).combined(with: .opacity))
            }
        }
    }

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
                PageSwitch()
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
    private var detail: some View {
        ZStack {
            StudioCanvas()
            page
                .environment(\.textSize, _model.textSize)
                .id(pageKey)
                .zIndex(1)
                .transition(.opacity)
        }
        .animation(Studio.gentle, value: pageKey)
        .onChange(of: pageKey, initial: true) { }
    }

    /// The current page (private computed view, mangled AC4page33_6164D24B…).
    /// Evidence: getter 0x1001cbe9c — `locked` checked BEFORE `searching`
    /// (0x1001cc1c0 / 0x1001cc210); branch order from the _symbolic tree:
    /// KeyPage, SearchView, FolderView, HistoryView, FileMapView, BrowserView,
    /// InsightsView, OverviewView, CleanupView.
    @ViewBuilder
    private var page: some View {
        if locked {
            KeyPage()
        } else if searching {
            SearchView()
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
struct WhySheet: View {
    let why: AppModel.Explanation

    var body: some View {
        Text("Why", tableName: nil, bundle: nil, comment: nil)
    }
}

/// The page switcher the toolbar shows while searching.
struct PageSwitch: View {
    var body: some View {
        EmptyView()
    }
}

// MARK: - file-mates (per FF_FILE_MAP: Sidebar, AutoSortSwitch, PageArrival,
// SidebarIcon, StatusPill, CountPill, Bloom, PlumPetal)

/// The folders and pages column.
/// Evidence (FF_FILE_MAP file-mates: AutoSortSwitch, SidebarIcon, StatusPill,
/// CountPill, Bloom): the sidebar leads with a bloom-titled house header.
struct Sidebar: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        List(selection: Binding(get: { _model.sidebar }, set: { _model.sidebar = $0 })) {
            Section {
                ForEach(_model.folders, id: \.self) { folder in
                    Label(folder.lastPathComponent, systemImage: "folder")
                        .tag(SidebarItem.folder(folder))
                }
            }
            Section {
                Label("Overview", systemImage: "square.grid.2x2").tag(SidebarItem.overview)
                Label("Insights", systemImage: "chart.bar").tag(SidebarItem.insights)
                Label("History", systemImage: "clock").tag(SidebarItem.history)
                Label("File Map", systemImage: "map").tag(SidebarItem.fileMap)
                Label("Cleanup", systemImage: "trash").tag(SidebarItem.cleanup)
            }
        }
    }
}

/// When a card lands, a little marker floats up (kept from reflection).
struct PageArrival: View {
    let shown: Double
    @Environment(\.accessibilityReduceMotion) private var _reduceMotion
    @Environment(\.animationsOff) private var _animationsOff

    var body: some View {
        Circle()
            .fill(Studio.serif.opacity(0.3))
            .frame(width: 6, height: 6)
            .opacity(_reduceMotion || _animationsOff ? 1 : shown)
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
