import SwiftUI
import AppKit
import TidyCore

/// The page-swap key published into the environment (getter 0x1001cd9ec in
/// MainView.o; default "" — witness 0x1001d3d30). No reader in the binary.
extension EnvironmentValues {
    @Entry var pageKey: String = ""
}

// Tidy/MainView.swift — the shop window: split view, canvas, drag-drop.
// Evidence (session 35 re-decode: the 147k-symbol table, the body.getter call
// sequence 0x1001c93d0–0x1001cb384, the witness caches at 0x100766b88–0x100766cd0
// and the body's closures):
//   NavigationSplitView { Sidebar().navigationSplitViewColumnWidth(min:ideal:max:) }
//     detail: { ZStack { StudioCanvas(); page.environment(\.canvasDrawnBehind, true)
//                .id(pageKey).zIndex(1).transition(…) }
//              .animation(Studio.pageIn, value: pageKey)
//              .onChange(of: pageKey) { history/fileMap → Island.markSeen() }
//              .toolbar { ToolbarItem(placement: .principal) { page switch } } }
//     .environment(\.pageKey, pageKey) .id(_model.textSize)
//   .searchable(text:prompt:"Find a file by what it is")
//   .sheet(item: splitOffer/importOffer/proOffer/explaining) .task { … }
//   .dropDestination(for: URL.self) { … } isTargeted: { … }
//   overlays: command bar, tour, welcome, viewer, busy pill (bottom), drop hint
//   .toolbar { ToolbarSpacer(.flexible); SettingsLink gear (help "Settings") }
//   — the chrome toolbar is the OUTERMOST modifier (called last, 0x1001cb32c).
// Each PAGE sets its own .navigationTitle / .toolbar(removing: .title)
// (FolderView 0x100112398/0x100112500, HistoryView 0x100179b54 + subtitle
// 0x100179be8, FileMapView 0x1000fc3a4 "File Map", InsightsView 0x10018d478
// "Insights", OverviewView 0x1001f63f8 "Today", BrowserView 0x1000a3c00 String,
// KeyPage 0x100244b30 "File Florist", SpendingView 0x1002bf7e8 "Spending");
// MainView itself sets no title.
// Private helpers in this file (discriminator 6164D24B…): dropping @State,
// page, locked, searching, PageSwitch, WhySheet, EnvironmentValues.pageKey.
// File also owns (per FF_FILE_MAP): Sidebar, AutoSortSwitch, PageArrival,
// SidebarIcon, StatusPill, CountPill, Bloom, PlumPetal.

struct MainView: View {
    @Environment(AppModel.self) private var model
    @State private var dropping = false

    var body: some View {
        // The NavigationSplitView and each overlay were extracted into their
        // own computed properties: one 15+-modifier chain on a single
        // expression blew Xcode's type-checker budget (run 52225345049,
        // "unable to type-check this expression in reasonable time" at the
        // detail: slot). Semantics unchanged — the same modifiers in the
        // same order.
        windowFurniture
            // #20 / #21 (g29 stage 03 showed these two missing after the
            // 2a69910 reorder — the key page and the sidebar were visible at
            // launch): the welcome covers everything until welcomed (zIndex
            // 20, 0x1001cfae8), the viewer sits above the pages (zIndex 10,
            // 0x1001cfec4), both .transition(.opacity) and both after the task.
            .overlay { welcomeOverlay }
            .overlay { viewerOverlay }
            .overlay(alignment: .bottom) { busyOverlay }
            .dropDestination(for: URL.self) { (urls: [URL], _: CGPoint?) -> Bool in
                // closure #23 (0x1001d1440-0x1001d17d0): `fromCard` is read
                // BEFORE the key is cleared; isFileURL is checked first and the
                // waiting filter only applies while a card drag is live
                // (0x1005f635c isFileURL, then 0x100037d30 isWaiting); the
                // result is receive(kept) only when kept is non-empty, and
                // the Bool returned is `!kept.isEmpty` (cset ne at 0x1001d17a0).
                let fromCard = if let until = model.draggingInside, until > .now { true } else { false }
                model.draggingInside = nil
                let kept = urls.filter { $0.isFileURL && !(fromCard && model.isWaiting($0)) }
                if !kept.isEmpty { model.receive(kept) }
                return !kept.isEmpty
            } isTargeted: { (entering: Bool) in
                // closure #24 (0x1001d17d8): the same `fromCard` flag, then
                // withAnimation(Studio.snap) { dropping = entering && !fromCard }
                // (inner closure 0x1001d1abc: `bic w20, w25, w24` = a & ~b,
                // LazyState.wrappedValue.setter on MainView+0x14).
                let fromCard = if let until = model.draggingInside, until > .now { true } else { false }
                withAnimation(Studio.snap) {
                    dropping = entering && !fromCard
                }
            }
            .overlay { dropHintOverlay }
            // The window toolbar (closure #26 0x1001d2e00, a ToolbarContentBuilder
            // closure directly in body.getter, called LAST at 0x1001cb32c — it is
            // the outermost modifier of the body chain). TupleToolbarContent<
            // (ToolbarSpacer, ToolbarItem<(), help<SettingsLink<Label<Text,
            // Image>>>>)> is the ONLY TupleToolbarContent witness in the binary
            // (0x100766cd0): two items, nothing else.
            .toolbar { chrome }
    }

    /// The busy pill along the window's bottom edge (closure #22 0x1001cff0c,
    /// overlay(alignment: .bottom) — Alignment.bottom at 0x1001cb0ac). It is
    /// an OVERLAY, not a toolbar item. Two branches, identical chrome:
    ///   HStack(alignment: .center, spacing: 8) { … }
    ///     .padding(.horizontal, 14)            (Edge.Set.horizontal, 14.0)
    ///     .padding(.vertical, 8)               (Edge.Set.vertical, 8.0)
    ///     .glassEffect(.regular, in: DefaultGlassEffectShape())  — Glass.regular
    ///       + the DEFAULT shape argument (DefaultGlassEffectShape.init() stub
    ///       0x1005f827c is called at the site: a default argument, so the
    ///       source says `.glassEffect(.regular)`), NOT Capsule and NOT
    ///       .interactive()
    ///     .padding(.bottom, 18)
    ///     .transition(.move(edge: .bottom).combined(with: .opacity))
    ///       (MoveTransition.init(edge: 2) + OpacityTransition + Transition.combined)
    ///   importing (x0x778 tag ≠ nil, 0x1001d02c4) → DottedRing(dots: 8,
    ///     size: 13, spinning: true) + Text(...).contentTransition(.numericText
    ///     (countsDown: false)).font(.system(size: 12.5 * Studio.textScale));
    ///     the key: if done < total (0x1001d0bc4) "Copying from the card,
    ///     \(done) of \(total)…" (literalCapacity 30, two %lld) else "Sorting
    ///     what was imported…" (0x1006c8ad0).
    ///   else if lookingInside != nil → ProgressView().controlSize(.small)
    ///     + Text("Looking inside “\(url.lastPathComponent)”…" + the same font.
    @ViewBuilder private var busyOverlay: some View {
        if let importing = model.importing {
            HStack(alignment: .center, spacing: 8) {
                DottedRing(dots: 8, size: 13, spinning: true)
                Text(importing.done < importing.total
                     ? "Copying from the card, \(importing.done) of \(importing.total)…"
                     : "Sorting what was imported…")
                    .contentTransition(.numericText(countsDown: false))
                    .font(.system(size: 12.5 * Studio.textScale))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .glassEffect(.regular)
            .padding(.bottom, 18)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else if let folder = model.lookingInside {
            HStack(alignment: .center, spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Looking inside “\(folder.lastPathComponent)”…")
                    .font(.system(size: 12.5 * Studio.textScale))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .glassEffect(.regular)
            .padding(.bottom, 18)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    /// The split view plus the window-level furniture (search, sheets, drag),
    /// extracted from the body chain so the real SDK's type-checker stays
    /// in budget (runs 52225345049/52231764957 both blew it on a 17-modifier
    /// chain; the Linux stubs typecheck the same source fine).
    private var windowFurniture: some View {
        splitView
            .searchable(text: Binding(get: { model.searchText }, set: { model.searchText = $0 }),
                        placement: .sidebar,
                        prompt: "Find a file by what it is")
            // No onChange lives in this chain: the body getter's own closures
            // are exactly #1-#26 (sidebar, detail, the searchable get/set pair,
            // the four sheets' get/set/content, the command-bar overlay, the
            // task, the welcome/viewer/busy overlays, the drop action and its
            // isTargeted, the drop hint, the toolbar) — nothing observes
            // searchText or windowRequest from the view (the windowRequest key
            // path buffer 0x100601798 has no user outside its own accessors,
            // and showWindow 0x1000462c0 activates NSApp itself).
            // The welcome screens cover the window (VLM-verified: no sidebar is
            // visible until the welcome flow finishes). NOTE: the original
            // has NO navigationSplitViewVisibility call — its NavigationSplitView
            // is the plain sidebar:detail: init (ffmain 19607) and the welcome
            // is a full-window overlay at zIndex 20 (closure fU18 @ 0x1001cf750),
            // so the sidebar is hidden by COVERAGE, not by column visibility.
            // (CI 52269328446: the modifier doesn't exist on the macOS 26 SDK.)
            .sheet(item: Binding(get: { model.splitOffer }, set: { model.splitOffer = $0 })) { offer in
                SplitSheet(offer: offer)
            }
            .sheet(item: Binding(get: { model.importOffer2 }, set: { model.importOffer2 = $0 })) { offer in
                ImportSheet(offer: offer)
            }
            .sheet(item: Binding(get: { model.proOffer }, set: { model.proOffer = $0 })) { offer in
                ProSheet(offer: offer)
            }
            .sheet(item: Binding(get: { model.explaining }, set: { model.explaining = $0 })) { why in
                WhySheet(why: why)
            }
            .overlay { commandBarOverlay }
            .overlay { tourOverlay }
            // _TaskModifier2 (0x1001cac48-0x1001cae00) with priority
            // .userInitiated — the modifier's own default, so the source is
            // the plain `.task { }` (closure #19 0x1001cf698).
            // The body's task resumes an interrupted lesson — closure #19
            // (0x1001cf698) hops to the main actor (0x1001cf700 task_switch)
            // and its resume (0x1001cf704) calls AppModel.resumeTour()
            // (0x1003090c0); searchableItems() is not awaited here.
            .task { model.resumeTour() }
            // The window never runs past the screen. The scene asks for
            // 1320 × 840 (defaultSize, TidyApp 0x1002ef114) but the original's
            // window on the 1024 × 768 runner is the visible frame — every
            // element dump from 01 on reads [0,31,1024,674]; ours came up at
            // [-148,31,1320,674] (runs 52846085752 and earlier), clipped on both
            // sides — the sidebar cut off, no traffic lights, the content 8–14%
            // of pixels off per stage. Fit the window to its screen once shown.
            .onAppear { Self.fitWindowToScreen(attempts: 6) }
    }

    /// Narrows the main window to its screen's visible frame when the scene's
    /// default size is wider than the screen (a 1024-wide runner); nothing to
    /// do on a screen that holds the full 1320 × 840.
    private static func fitWindowToScreen(attempts: Int) {
        // The window is ordered front after onAppear runs (run 52852661411: the
        // first look found nothing visible and the window stayed 1320 wide), so
        // keep looking for half a second.
        var candidates = NSApp.windows.filter { $0.contentView != nil }
        let named = candidates.first { $0.identifier?.rawValue == "main" }
        let widest = candidates.max { $0.frame.width < $1.frame.width }
        let window = named ?? NSApp.keyWindow ?? widest
        if let window, let screen = window.screen ?? NSScreen.main {
            let visible = screen.visibleFrame
            let tooWide = window.frame.width > visible.width + 0.5
            let tooTall = window.frame.height > visible.height + 0.5
            let offScreen = window.frame.minX < visible.minX - 0.5
            if tooWide || tooTall || offScreen {
                let smallest = NSSize(width: min(window.minSize.width, visible.width),
                                      height: min(window.minSize.height, visible.height))
                window.minSize = smallest
                let smallestContent = NSSize(width: min(window.contentMinSize.width, visible.width),
                                             height: min(window.contentMinSize.height, visible.height))
                window.contentMinSize = smallestContent
                let fitted = CGRect(x: visible.minX, y: visible.minY,
                                    width: min(window.frame.width, visible.width),
                                    height: min(window.frame.height, visible.height))
                window.setFrame(fitted, display: true)
                candidates = []
                return
            }
        }
        if attempts > 1 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { fitWindowToScreen(attempts: attempts - 1) }
        }
    }

    /// The split itself — sidebar + detail, with the chrome and the title.
    private var splitView: some View {
        NavigationSplitView {
            Sidebar()
                .navigationSplitViewColumnWidth(min: 210, ideal: 236, max: 320)
        } detail: {
            detail
        }
        // Evidence (session 35, body.getter 0x1001c97b4–0x1001c9900 + the
        // IDView<ModifiedContent<NavigationSplitView<…>, _EnvironmentKeyWriting
        // Modifier<String>>, AppModel.TextSize> witness at 0x100766b88): the
        // split view carries exactly two modifiers — .environment(\.pageKey,
        // pageKey) (the WritableKeyPath buffer 0x10060bd58, root Environment
        // / String, referenced at 0x1001c97bc) and .id(_model.textSize) (the
        // IDView is keyed by TextSize; there is NO textSize environment key
        // in the binary — the seven Tidy keys are animationsOff,
        // canvasDrawnBehind, pageKey, pondSize, quickAnimations, quietNumbers
        // and season). Every page reads its size from the model directly; the
        // whole split view is rebuilt when the setting changes.
        .environment(\.pageKey, pageKey)
        .id(model.textSize)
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
        if !model.welcomed {
            WelcomeView()
                .transition(.opacity)
                .zIndex(20)
        }
    }

    /// The lesson, over the main window — plain: the getter builds
    /// `TourOverlay()` unconditionally inside this overlay (metadata
    /// 0x1001ca8dc, its @Environment(AppModel.self) 0x1001ca930; no
    /// `welcomed`/`tour` read, no transition and no zIndex constant in
    /// 0x1001ca868–0x1001cac48). The gate and the transitions live in
    /// TourOverlay.body (`if let stop = model.tour`), which is why the
    /// overlay body inlined into the getter leaves no closure symbol.
    /// Lexically between the command-bar overlay (#17) and the task (#19).
    private var tourOverlay: some View {
        TourOverlay()
    }

    /// Evidence (closure fU19_ @ 0x1001cfb30): the viewer overlay is gated
    /// on the optional `previewing` (Previewing? at 0x1000…, if-let binding),
    /// .transition(.opacity).zIndex(10).
    @ViewBuilder private var viewerOverlay: some View {
        if let previewing = model.previewing {
            ViewerOverlay(shown: previewing)
                .transition(.opacity)
                .zIndex(10)
        }
    }

    /// Evidence (closure #17 0x1001cecdc + its TupleView closure #1
    /// 0x1001cef48): gated on commandBarShown (field offset 0x8c8), a
    /// ZStack(alignment: .top) { onTapGesture{ ignoresSafeArea{
    /// Color.black.opacity(0.12) } }, transition{ padding(Edge.Set.top,
    /// 90.0){ CommandBar() } } } .transition(.opacity) — the scrim is
    /// Color.black.opacity(0.12) (0x3fbe51eb851eb851eb at 0x1001cf118), the
    /// tap-away runs withAnimation(Studio.snap) { commandBarShown = false }
    /// (0x1001cf4e0-0x1001cf504, closure 0x1001cf53c stores 0), the bar sits
    /// 90 below the top (Edge.Set.top + 0x4056… at 0x1001cf2bc-0x1001cf2d0)
    /// and arrives with .scale(0.98, anchor: .top) (0x3fef70a3d70a3d71
    /// + UnitPoint.top at 0x1001cf310-0x1001cf33c).combined(with: .opacity).
    /// Lexically #17 — BEFORE the tour overlay and the .task (#19).
    @ViewBuilder private var commandBarOverlay: some View {
        if model.commandBarShown {
            ZStack(alignment: .top) {
                Color.black.opacity(0.12)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(Studio.snap) {
                            model.commandBarShown = false
                        }
                    }
                CommandBar()
                    .padding(.top, 90)
                    .transition(.scale(scale: 0.98, anchor: .top).combined(with: .opacity))
            }
            .transition(.opacity)
        }
    }

    /// Evidence (closure #25 0x1001d1ba0): the drag hint is its own overlay
    /// gated on `dropping` (the @State the isTargeted closure writes), wrapped
    /// .transition(.scale(0.99, anchor: .center).combined(with:
    /// .opacity)) — 0x3FEFAE147AE147AE = 0.99 at 0x1001d1cac (not 0.9),
    /// UnitPoint.center, AnyTransition.scale/opacity/combined 0x1005f7754/
    /// 0x1005f776c/0x1005f7778 — and .allowsHitTesting(false). The content
    /// (closure #1 0x1001d1d70): ZStack{ (RoundedRectangle(cornerRadius: 18,
    /// style: .continuous).strokeBorder(Studio.accent.opacity(0.8), lineWidth:
    /// 2.5).background(RoundedRectangle(cornerRadius: 18, style: .continuous)
    /// .fill(Studio.accent.opacity(0.06))).padding(10)), (HStack(alignment:
    /// .center, spacing: 10){ Bloom(size: 22, open: true); VStack(alignment:
    /// .leading, spacing: 1){ … } }.padding(.horizontal, 18).frame(height: 60)
    /// .background(Capsule().fill(Studio.card)).overlay(Capsule().strokeBorder(
    /// Studio.cardBorder, lineWidth: 1)).shadow(color: Studio.shadow.opacity(2),
    /// radius: 20, x: 0, y: 8)) }.
    @ViewBuilder private var dropHintOverlay: some View {
        if dropping {
            DropHint()
        }
    }
}

/// The border-and-pill drag hint (closure #1 0x1001d1d70: TupleView<(padding,
/// shadow)>). Constants: 18/continuous corner (0x1001d1fc4), accent.opacity(0.8)
/// (0x3fe9999a… at 0x1001d1ff8), lineWidth 2.5 (0x1001d201c), fill opacity 0.06
/// (0x1001d217c), .padding(10) (Edge.Set.all at 0x1001d21e8); HStack spacing 10
/// (0x4024… at 0x1001d221c), .padding(.horizontal, 18) (Edge.Set.horizontal at
/// 0x1001d2248), frame(height: 60) (0x404d… at 0x1001d22ac), Capsule fill +
/// strokeBorder(cardBorder, 1) (0x1001d23cc-0x1001d2410), shadow(Studio.shadow
/// .opacity(2), radius 20, x 0, y 8) (0x1001d250c, 0x10060bc60 = (20, 0),
/// 0x4020… = 8). Wrapped .allowsHitTesting(false) and .transition(.scale(
/// 0.99, anchor: .center).combined(with: .opacity)).
private struct DropHint: View {
    var body: some View {
        ZStack(alignment: .center) {
            dropBorder
            pill
        }
        .allowsHitTesting(false)
        .transition(.scale(scale: 0.99, anchor: .center).combined(with: .opacity))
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
        HStack(alignment: .center, spacing: 10) {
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
        .padding(.horizontal, 18)
        .frame(height: 60)
        .background(Capsule().fill(Studio.card))
        .overlay(Capsule().strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
        .shadow(color: Studio.shadow.opacity(2), radius: 20, x: 0, y: 8)
    }
}

extension MainView {
    // MARK: private helpers (all file-private in the original, hash 6164D24B…)

    /// The window toolbar (closure #26 0x1001d2e00 in MainView.body.getter —
    /// the LAST modifier of the body chain, 0x1001cb32c). Its TupleToolbarContent
    /// witness (0x100766cd0) is `(ToolbarSpacer, ToolbarItem<(), help<SettingsLink<
    /// Label<Text, Image>>>)>` and it is the ONLY TupleToolbarContent in the
    /// binary: exactly two items. ToolbarSpacer(SpacerSizing.flexible, placement:
    /// .automatic) at 0x1001d3010 pushes the gear to the trailing edge; the
    /// SettingsLink item sits at .primaryAction (0x1001d3018/0x1001d30ac), its
    /// content closure #1 (0x1001d3188 = .help(LocalizedStringKey)) wrapping
    /// closure #1 (0x1001d3360 = Label<Text, Image>): `.help("Settings")`.
    /// Nothing else lives here — the page switch is the detail's own principal
    /// item (principalSwitch) and the busy pill is a bottom overlay (busyOverlay).
    @ToolbarContentBuilder
    private var chrome: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            SettingsLink {
                Label("Settings", systemImage: "gearshape")
            }
            .help("Settings")
        }
        // The (ToolbarSpacer, ToolbarItem) pair in the body mangle reads as
        // these two elements; the spacer AFTER the gear pushes everything to
        // the trailing edge (genuine 1.0.0 stills: gear ≈ x997 at the trailing
        // edge of the title bar when the folder page's own item is absent).
        ToolbarSpacer(.flexible, placement: .automatic)
    }

    /// The page switch in the DETAIL toolbar — one .principal ToolbarItem.
    /// Evidence (closure #1 0x1001cd17c, disassembled session 35): three
    /// observation reads — _welcomed (field 0x888, `cmp #1`), _searchText
    /// (0x838) then String.isEmpty, _selection (0x790) through
    /// storeEnumTagSinglePayload(whichCase: 3 = .overview, then 2 = .insights;
    /// 4 = .history, then 5 = .fileMap — SidebarItem's tags are its declaration
    /// indices) into __derived_enum_equals. The first optional (pattern
    /// 0x100766ed0) is stored NONE when `!welcomed` or when the search field
    /// has text, the second (0x100766ee0) when the selection matches none of
    /// the four — i.e. the nested shape below, whose ViewBuilder type is
    /// `CC<PageSwitch, PageSwitch>??` (the probe compile of `if a, b { if c ||
    /// d {A} else if e || f {B} }` gives exactly `SgSg`). The "Needs You |
    /// Insights" branch fires on .overview AND .insights (hence the radio group
    /// "View" on the Insights page, stages 19/20 of run 52452897708).
    /// Small strings: "Needs You" 0x1001cd5e8, "Insights" 0x1001cd65c,
    /// "By Day" 0x1001cd8e4, "Every File" 0x1001cd954.
    @ToolbarContentBuilder
    private var principalSwitch: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            if model.welcomed, model.searchText.isEmpty {
                if model.selection == .overview || model.selection == .insights {
                    PageSwitch(first: ("Needs You", .overview), second: ("Insights", .insights))
                } else if model.selection == .history || model.selection == .fileMap {
                    PageSwitch(first: ("By Day", .history), second: ("Every File", .fileMap))
                }
            }
        }
    }

    /// The detail column: canvas plus the current page.
    /// Evidence: the ZStack's second child chains (outermost first, from the
    /// 0x1001cb49c mangling) transition → zIndex → id → environment → page,
    /// so the source order is environment, id, zIndex, transition.
    private var detail: some View {
        // ZStack(alignment: .center) — Alignment.center getter 0x1001cb614 is
        // the default argument, so the source is the plain `ZStack { }`.
        ZStack {
            StudioCanvas()
            page
                // _EnvironmentKeyWritingModifier<Bool>(keyPath:, value:) (0x1001cbb44–0x1001cbb94:
                // the buffer 0x10060c310 whose getter thunk 0x1001e3e30 reads
                // __Key_canvasDrawnBehind, then `mov w9,#1; strb w9,[x8,#8]` — the
                // value byte is true). The SDK has no one-argument key-path
                // `environment(_:)` (only the iOS 17 `Observable` object form), so the
                // two-argument spelling is the only source that produces this modifier.
                // WhySheet writes the same key with false (0x1001d52a4).
                .environment(\.canvasDrawnBehind, true)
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
        // _AnimationModifier<String>(Studio.pageIn) — 0x1001cb640 loads the
        // static at 0x100775cd8 ("static Tidy.Studio.pageIn"), value: pageKey.
        .animation(Studio.pageIn, value: pageKey)
        // onChange(of: String, initial: false) — closure 0x1001ccd58 (the
        // `() -> ()` form, 0x1001cb920 passes initial = 0): when the page
        // key changes it re-reads _selection and, for .history (tag 4) or
        // .fileMap (tag 5), calls Island.shared.markSeen() (0x1001cd004).
        .onChange(of: pageKey) {
            if model.selection == .history || model.selection == .fileMap {
                Island.shared.markSeen()
            }
        }
        // The page switch rides in the DETAIL's own toolbar: a single
        // .principal ToolbarItem (closure #3 0x1001cd048 -> ToolbarItem<(), _
        // _ConditionalContent<PageSwitch, PageSwitch>??>, content closure #1
        // 0x1001cd17c). See principalSwitch for the exact control flow.
        .toolbar { principalSwitch }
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
            switch model.selection {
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

    /// The key the pages swap on (computed in-line at every use: 0x1001cb670,
    /// 0x1001cb798 and 0x1001c97cc — `searching` first, then the small string
    /// "search" 0x6573/0x7261/0x6863, else DefaultStringInterpolation +
    /// _print_unlocked of the 9-byte SidebarItem: `\(_model.selection)` —
    /// Swift's default enum description, e.g. "Tidy.SidebarItem.history").
    /// There is no `locked` branch in the key: the KeyPage shares the page's
    /// key. The same String feeds .id, .animation(value:), .onChange(of:) and
    /// the \.pageKey environment value.
    private var pageKey: String {
        if searching { return "search" }
        return "\(model.selection)"
    }

    /// Whether the page behind the current selection needs a licence. Evidence:
    /// MainView.(locked in _6164D24B…).getter 0x1001d36c0 (976 B) —
    /// access.getter 0x1001d379c, `cbz w24 → 0x1001d3910` (licensed → false);
    /// then _selection (field offset 0x10075e790) through its getEnumTag
    /// (6 empty cases): tag 0 (.folder) → access re-checked 0x1001d38ac, then
    /// URL.== 0x1001d38dc against PracticeFiles.folder(for: profile)
    /// 0x1001d38d0, `eor w20, w21, #1` (locked when the folder is not the
    /// practice one); tag 1 (.browse) → true (0x1001d3938); tags 4–5 (.history,
    /// .fileMap: `sub w8, w0, #4 / cmp w8, #2 / b.lo`) → false; every other tag
    /// (.insights, .overview, .cleanup) → the _folders array (0x1001d399c,
    /// count at +0x10: empty → true at 0x1001d3a58) is scanned for the
    /// practice folder (URL.== 0x1005f93e0 in the loop 0x1001d3a00-0x1001d3a28;
    /// found → false, absent → true at 0x1001d3a2c). The run's stage-01 AX
    /// dump shows the consequence: the original sits on History behind the
    /// welcome sheet ("Nothing here yet…" under the window title "History –
    /// Every change File Florist made…"), while the rebuilt showed KeyPage.
    private var locked: Bool {
        if model.access == .licensed { return false }
        let practice = PracticeFiles.folder(for: model.profile)
        switch model.selection {
        case .folder(let url):
            return url != practice
        case .browse:
            return true
        case .history, .fileMap:
            return false
        case .insights, .overview, .cleanup:
            return !model.folders.contains { $0 == practice }
        }
    }

    /// Computed, not stored: the getter (0x1001d356c) reads `_model.searchText`
    /// through the \.searchText key path (buffer 0x10060c2a8 — the same one the
    /// searchable setter writes), trims with CharacterSet.whitespacesAndNewlines
    /// (0x1005f5dd4, trimmingCharacters(in:) 0x1005f9e78) and returns
    /// `!trimmed.isEmpty` (count extraction + cset ne at 0x1001d3690-0x1001d36a4).
    /// AppModel.searching is a different, stored flag (the running search).
    private var searching: Bool {
        !model.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var importOffer: ImportOffer? {
        guard let volume = model.folders.first else { return nil }
        return model.importing != nil ? ImportOffer(volume: volume, files: []) : nil
    }

}

// MARK: - the shop front's own sheets and switches (private to this file)

/// The search field and the four sheets hanging off the shop window.
private struct ShopChrome: ViewModifier {
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content
            .searchable(text: Binding(get: { model.searchText }, set: { model.searchText = $0 }),
                        placement: .toolbar,
                        prompt: "Find a file by what it is")
            .sheet(item: Binding(get: { model.splitOffer }, set: { model.splitOffer = $0 })) { offer in
                SplitSheet(offer: offer)
            }
            .sheet(item: Binding(get: { model.importOffer2 }, set: { model.importOffer2 = $0 })) { offer in
                ImportSheet(offer: offer)
            }
            .sheet(item: Binding(get: { model.proOffer }, set: { model.proOffer = $0 })) { offer in
                ProSheet(offer: offer)
            }
            .sheet(item: Binding(get: { model.explaining }, set: { model.explaining = $0 })) { why in
                WhySheet(why: why)
            }
    }
}

/// The question sheet shown when a file could go two ways.
/// Evidence: (WhySheet in _6164D24B…) closure #1 tree —
/// HStack{(FileTile, VStack{(MixedTitle, truncationMode.0, (truncationMode.0)?)})},
/// _ConditionalContent{(transition.0), HStack{(DottedRing, Text)}},
/// HStack{(buttonStyle.0, Spacer, keyboardShortcut.0)}.
private struct WhySheet: View {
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
        // WhySheet.body's outermost modifier (0x1001d5238–0x1001d52a8: the
        // \.canvasDrawnBehind key path buffer 0x10060c310 stored at +0, then
        // `strb wzr,[x8,#8]` — value false) — the key the page chain sets to
        // true (MainView.detail); the sheet draws without the canvas behind it.
        .environment(\.canvasDrawnBehind, false)
    }
}

/// The two-page switch the detail toolbar shows (Needs You | Insights on the
/// Today and Insights pages, By Day | Every File on History and File Map).
/// Evidence: Tidy.(PageSwitch in _6164D24B…) — fields _model:
/// Environment<AppModel>, first/second: (title: LocalizedStringKey,
/// item: SidebarItem). body closure #3 = TupleView<(tag.0, tag.0)> —
/// two tagged children; closure #1 @Sendable () -> Int computes
/// `_model.selection == <item> ? 1 : 0` (Environment<AppModel>.wrappedValue
/// → field at +0x9e8 → __derived_enum_equals(SidebarItem,SidebarItem) →
/// and #1); closure #2 @Sendable (Int) -> () sets the sidebar item back.
/// i.e. a two-segment Picker over the model's sidebar selection.
private struct PageSwitch: View {
    @Environment(AppModel.self) private var model
    let first: (title: LocalizedStringKey, item: SidebarItem)
    let second: (title: LocalizedStringKey, item: SidebarItem)

    var body: some View {
        Picker("View", selection: Binding(
            get: { model.selection == second.item ? 1 : 0 },
            set: { model.selection = $0 == 1 ? second.item : first.item }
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
/// Decoded from Tidy.Sidebar.body.getter (0x1001d8d34) + its closures, with the
/// ORIGINAL LINE NUMBERS of MainView.swift (every @MainActor closure's executor
/// check carries its #line; every localized Text literal carries its line in the
/// tail call to the merged Text closure — scripts/linemap.py):
///   356 body · 357 Binding.get · 358 Binding.set / List content · 359 ForEach ·
///   360 folder row · 363 Text(DiskFacts.displayName) · 365 SidebarIcon · 378
///   contextMenu · 379 "Show in Finder" · 380 "Stop Sorting This Folder" ·
///   384 Browse row · 385 "All Files" · 392 Activity · 393 "Today" row · 394
///   "Today" · 396 its icon · 404 "History" · 406 its icon · 410 "Clean Up" row ·
///   411 "Clean Up" · 425 the foot's content closure.
/// Body chain (0x1001d9054-0x1001d93c4): List(selection:content:) →
/// .listStyle(SidebarListStyle()) → .task(priority: .userInitiated) {
/// _model.findCleanup() } (TaskPriority.userInitiated @0x1001d9188, closure #4
/// 0x1001dd7f4 → AppModel.findCleanup @0x1001dd8fc) → .safeAreaInset(edge: .bottom)
/// { closure #5 } (SafeAreaRegions.container).
struct Sidebar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List(selection: Binding(
            // closure #1 (0x1001d9434, line 357): __derived_enum_equals against
            // tag 2 (.insights) → stores tag 3 (.overview); tag 5 (.fileMap) →
            // tag 4 (.history); else the selection itself — the List highlights
            // the nearest row for the two pages that have none.
            get: {
                if model.selection == .insights { return .overview }
                if model.selection == .fileMap { return .history }
                return model.selection
            },
            set: { model.selection = $0 }
        )) {
            Section("Folders") {
                ForEach(model.folders, id: \.self) { folder in
                    HStack {
                        Label {
                            // closure #1 0x1001daca8 → static Tidy.DiskFacts.displayName(URL)
                            Text(DiskFacts.displayName(folder))
                        } icon: {
                            SidebarIcon(symbol: Sidebar.icon(for: folder),
                                        selected: model.selection == .folder(folder),
                                        tint: Studio.accent)
                        }
                        Spacer()
                        // ldrb [state + 8] @0x1001da6a4 = FolderState.scanning;
                        // DottedRing(dots: 8 (w26), size: 12.0 (x24 = 0x4028…), spinning: true)
                        // wrapped .transition(.opacity).
                        if model.state(for: folder).scanning {
                            DottedRing(dots: 8, size: 12, spinning: true)
                                .transition(.opacity)
                        } else {
                            CountPill(count: model.state(for: folder).pending.count)
                        }
                    }
                    // closure #2 (0x1001db120): Button("Show in Finder") { NSWorkspace.shared.open(folder) }
                    // then Button("Stop Sorting This Folder") { _model.removeFolder(folder) }
                    // (objc_msgSend$openURL: @0x1001db5cc; AppModel.removeFolder @0x1001db6f8).
                    .contextMenu {
                        Button("Show in Finder") {
                            NSWorkspace.shared.open(folder)
                        }
                        Button("Stop Sorting This Folder") {
                            model.removeFolder(folder)
                        }
                    }
                    .tag(SidebarItem.folder(folder), includeOptional: true)
                }
            }
            Section("Browse") {
                Label {
                    Text("All Files")
                } icon: {
                    SidebarIcon(symbol: "square.grid.2x2",
                                selected: model.selection == .browse,
                                tint: Studio.accent)
                }
                .tag(SidebarItem.browse, includeOptional: true)
            }
            // THREE rows — closure #3's type is Section<Text, TupleView<(tag, tag, tag)>,
            // EmptyView>; the driven original (52295857508 stage 08, zoomed) shows
            // Today / History / Clean Up and nothing else. Row 1 and row 3 are
            // HStack { Label, Spacer, CountPill } — row 1 wears TourMark(stop: 7
            // = .insights, marked: true) (strh 0x107 @0x1001dbbcc); row 2 is a bare
            // Label; row 3 has no TourMark (HStack → _TagTraitWritingModifier directly).
            Section("Activity") {
                HStack {
                    Label {
                        Text("Today")
                    } icon: {
                        // selected compares tags 3 (.overview) and 2 (.insights) @0x1001dca64/0x1001dcb58
                        SidebarIcon(symbol: "sun.horizon",
                                    selected: model.selection == .overview || model.selection == .insights,
                                    tint: Studio.accent)
                    }
                    Spacer()
                    CountPill(count: model.nudgeCount)
                }
                .tourStop(.insights, arrow: .trailing)
                .tag(SidebarItem.overview, includeOptional: true)
                Label {
                    Text("History")
                } icon: {
                    // tags 4 (.history) and 5 (.fileMap) @0x1001dce70/0x1001dcf64
                    SidebarIcon(symbol: "clock.arrow.circlepath",
                                selected: model.selection == .history || model.selection == .fileMap,
                                tint: Studio.accent)
                }
                .tag(SidebarItem.history, includeOptional: true)
                HStack {
                    Label {
                        Text("Clean Up")
                    } icon: {
                        SidebarIcon(symbol: "sparkles",
                                    selected: model.selection == .cleanup,
                                    tint: Studio.accent)
                    }
                    Spacer()
                    CountPill(count: model.cleanup.count)
                }
                .tag(SidebarItem.cleanup, includeOptional: true)
            }
        }
        .listStyle(.sidebar)
        .task(priority: .userInitiated) {
            model.findCleanup()
        }
        .safeAreaInset(edge: .bottom) {
            sidebarFoot
        }
    }

    /// The sidebar's foot (closure #5 0x1001dd928, line 425; content closure #1
    /// 0x1001ddb08): VStack(alignment: .leading, spacing: 10) { Button { addFolder }
    /// label: { Label("Add Folder…", systemImage: "plus") }.buttonStyle(.borderless);
    /// AutoSortSwitch().tourStop(.autoSort) (strh 0x106 = stop 6, marked);
    /// if _model.access == .unlicensed { DemoPill() } else { Button { showSettings(at:
    /// "naming") } label: { StatusPill(...).help(namingStatusHelp) }.buttonStyle(.plain) } }
    /// .padding(14).frame(maxWidth: .infinity, alignment: .leading)
    /// (x8 = 0x4024… = 10.0 @0x1001dd9e8; EdgeInsets(_all: 14) @0x1001dda20;
    /// _FlexFrameLayout(min nil, ideal nil, max ∞, minH nil, idealH nil, maxH nil,
    /// .leading) @0x1001dda64-84).
    private var sidebarFoot: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                model.addFolder()
            } label: {
                Label("Add Folder…", systemImage: "plus")
            }
            .buttonStyle(.borderless)
            AutoSortSwitch()
                .tourStop(.autoSort, arrow: .trailing)
            if model.access == .unlicensed {
                DemoPill()
            } else {
                Button {
                    // small string "naming" → AppModel.showSettings(at:) @0x1001de8ac
                    model.showSettings(at: "naming")
                } label: {
                    // closure #4 (0x1001de8dc, line 440). The gate is settings.
                    // useAppleIntelligence FIRST (observe \.settings 0x10060c6b8,
                    // ldrb [x28,#0x39] == 1 at 0x1001dea60, else the preloaded
                    // "Naming by rules" stands), then aiStatus == .ready (observe
                    // \.aiStatus 0x10060c6e0, cmp #0 at 0x1001deb10): "Naming with
                    // Apple Intelligence" (0x1006c8bd0, 30 bytes) : "Naming by
                    // rules" (15-byte small string 0x1001de9a0), .localized
                    // (0x1001deb24). tint: the same gate twice (0x1001deba4 /
                    // 0x1001dec2c) → nil when both hold (x20 = 0 @0x1001dec9c),
                    // else Color.secondary (0x1001dec3c). symbol "apple.intelligence"
                    // (18 bytes, 0x1006c7210).
                    StatusPill(symbol: "apple.intelligence",
                               text: (model.settings.useAppleIntelligence && model.aiStatus == .ready ? "Naming with Apple Intelligence" : "Naming by rules").localized,
                               tint: model.settings.useAppleIntelligence && model.aiStatus == .ready ? nil : Color.secondary)
                        .help(model.namingStatusHelp)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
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
private struct SidebarIcon: View {
    let symbol: String
    let selected: Bool
    var tint: Color
    @State private var chosen = 0
    @Environment(AppModel.self) private var model

    var body: some View {
        Image(systemName: symbol)
            .symbolEffect(.bounce.byLayer, options: .nonRepeating, value: chosen)
            .foregroundStyle(tint)
            .onChange(of: selected) { _, on in
                if on { chosen += 1 }
            }
    }
}

/// The count of files waiting, as a small pill.
/// Evidence: Tidy.(CountPill in _6164D24B…).body 0x1001d3d48 — `if count > 0`
/// (cmp #1, b.lt); count >= 1000 (cmp #0x3e8, b.lo) → "99+" (w0 0x3939 + 0x2b39);
/// else Text("\(count)") (LocalizedStringKey interpolation, %lld); .font(.system(size:
/// 10.5 × textScale, weight: .semibold)) (fmul 10.5 @0x1001d3f44); .monospacedDigit()
/// @0x1001d4024; .foregroundStyle(Studio.accentText) (static 0x100775ce0 @0x1001d4064);
/// .padding(.horizontal, 6) @0x1001d40bc; .frame(minWidth: 18, minHeight: 16, alignment:
/// .center) (0x4032…, 0x4030… @0x1001d4160/78); .background(Capsule().fill(Studio.accent.
/// opacity(0.15))) (storage 0x100775ca8, 0x3fc3… @0x1001d421c).
private struct CountPill: View {
    let count: Int

    var body: some View {
        if count > 0 {
            Text(count < 1000 ? "\(count)" : "99+")
                .font(.system(size: 10.5 * Studio.textScale, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Studio.accentText)
                .padding(.horizontal, 6)
                .frame(minWidth: 18, minHeight: 16, alignment: .center)
                .background(Capsule().fill(Studio.accent.opacity(0.15)))
        }
    }
}

/// The florist's naming state, as a plain icon + caption row in the sidebar foot.
/// Evidence: Tidy.(StatusPill in _6164D24B…) — fields symbol: String, text: String,
/// tint: Color? (fieldmd). body 0x1001e026c / closure #1 0x1001e05f0 (line 514):
/// TupleView<(_ConditionalContent<foregroundStyle<Image>, Image>, Text)>:
///   if let tint { Image(systemName:).foregroundStyle(tint) } else {
///       Image(systemName:).foregroundStyle(Studio.accentText) }      (static 0x100775ce0)
///   Text(text).foregroundStyle(.secondary)                            (HierarchicalShapeStyle.secondary)
/// .font(.system(size: 12 × textScale, weight: .medium)) (fmul 12 @0x1001e03b8, Weight.medium)
/// .contentTransition(.symbolEffect(.replace, options: .default)) (ReplaceSymbolEffect /
/// SymbolEffectOptions.default @0x1001e0488-90). HStack(alignment: .center, spacing: 6)
/// (0x4018… = 6.0 @0x1001e0390).
private struct StatusPill: View {
    let symbol: String
    let text: String
    let tint: Color?

    var body: some View {
        HStack(spacing: 6) {
            if let tint {
                Image(systemName: symbol)
                    .foregroundStyle(tint)
            } else {
                Image(systemName: symbol)
                    .foregroundStyle(Studio.accentText)
            }
            Text(text)
                .foregroundStyle(.secondary)
        }
        .font(.system(size: 12 * Studio.textScale, weight: .medium))
        .contentTransition(.symbolEffect(.replace, options: .default))
    }
}

/// The auto-sort toggle in the sidebar foot.
/// Evidence — Tidy.(AutoSortSwitch in _6164D24B…).body 0x1001decb0 + content
/// closure 0x1001df200 (line 476) + text closure 0x1001dfd6c:
///   isOn = settings.automatic (observe \.settings, ldrb [model + 0x3a] =
///   TidySettings + 0x2a, 0x1001dee80).
///   HStack(alignment: .center, spacing: 8) {        (VerticalAlignment.center + 8.0 @0x1001dee8c-0x1001dee98)
///     Image(systemName: isOn ? "bolt.fill" : "bolt") (small strings 0x1001df5e4 / 0xE400…, csel 0x1001df60c)
///       .font(.system(size: 12 × textScale, weight: .semibold, design: nil))  (0x1001df618-0x1001df668)
///       .foregroundStyle(isOn ? Studio.accent : Color.secondary)  (0x1001df698 / Color.secondary 0x1001df6c0)
///       .symbolEffect(.bounce, options: .default, isActive: isOn)   (_DiscreteSymbolEffectModifier<Bool>, options .default 0x1001df718)
///       .contentTransition(.symbolEffect(.replace))                 (ReplaceSymbolEffect 0x1001df7f4-0x1001df81c)
///       .frame(width: 16)                                          (_FrameLayout(16.0, nil, .center) 0x1001df860-0x1001df870)
///     VStack(alignment: .leading, spacing: 1) {                     (0x1001df89c-0x1001df8ac)
///       Text("Auto-sort").font(.system(size: 12.5 × textScale, weight: .semibold, design: nil))
///       Text((isOn ? "On" : "Off").localized).font(.system(size: 11 × textScale, weight: nil, design: nil))
///         .foregroundStyle(…).contentTransition(.opacity)           (ContentTransition.opacity 0x1001e0128)
///     }
///     Spacer()
///     Toggle("Sort new files as they arrive",                       (LocalizedStringKey, 26 bytes 0x1006c8da0; init 0x1001dfa80)
///            isOn: $model.settings.automatic.animation(Studio.snap)) (Bindable.dynamicMember \.settings → Binding.dynamicMember \.automatic → Binding.animation(Studio.snap) 0x1001dfa4c)
///       .toggleStyle(.switch)                                       (0x1001dfaf8)
///       .controlSize(.mini)                                         (ControlSize.mini GOT 0x1001dfb4c — the small switch)
///       .labelsHidden()                                             (0x1001dfb9c)
///   }
///   .padding(.vertical, 8)                                          (Edge.vertical + EdgeInsets._all(8) 0x1001deec4-d0)
///   .padding(.horizontal, 10)                                       (0x1001def10-0x1001def1c)
///   .background(alignment: .center) { RoundedRectangle(cornerRadius: 10, style: .continuous)
///       .fill(isOn ? Studio.accent.opacity(0.1) : Color.primary.opacity(0.04)) }
///                                                                    (0x1001defb0-0x1001df030)
///   .animation(Studio.snap, value: isOn)                             (_AnimationModifier<Bool>, snap 0x100775c88 0x1001df074-0x1001df098)
///   .help(isOn ? "On, even with the window closed. Files already in a folder wait for you to press Sort."
///              : "Off. New files wait in their folder until you sort them.")   (0x1006c8d40 / 0x1006c8d00)
///   .accessibilityElement(children: .combine)                      (0x1001df170)
private struct AutoSortSwitch: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var bindable = model
        let isOn = model.settings.automatic
        return HStack(alignment: .center, spacing: 8) {
            Image(systemName: isOn ? "bolt.fill" : "bolt")
                .font(.system(size: 12 * Studio.textScale, weight: .semibold, design: nil))
                .foregroundStyle(isOn ? Studio.accent : Color.secondary)
                .symbolEffect(.bounce, options: .default, isActive: isOn)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 16)
            VStack(alignment: .leading, spacing: 1) {
                Text("Auto-sort")
                    .font(.system(size: 12.5 * Studio.textScale, weight: .semibold, design: nil))
                    .foregroundStyle(Studio.ink)
                Text((isOn ? "On" : "Off").localized)
                    .font(.system(size: 11 * Studio.textScale, weight: nil, design: nil))
                    .foregroundStyle(Studio.muted)
                    .contentTransition(.opacity)
            }
            Spacer()
            Toggle("Sort new files as they arrive",
                   isOn: $bindable.settings.automatic.animation(Studio.snap))
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(alignment: .center) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isOn ? Studio.accent.opacity(0.1) : Color.primary.opacity(0.04))
        }
        .animation(Studio.snap, value: isOn)
        .help(isOn
              ? "On, even with the window closed. Files already in a folder wait for you to press Sort."
              : "Off. New files wait in their folder until you sort them.")
        .accessibilityElement(children: .combine)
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsOff) private var animationsOff

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    func body(content: Content) -> some View {
        let progress: Double = (reduceMotion || animationsOff) ? 0 : 1 - shown
        return content
            .offset(y: progress * 10)
            .opacity(progress * 5)
    }
}

