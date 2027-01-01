import SwiftUI
import AppKit
import TidyCore

// Tidy/FolderView.swift — the folder page and its private shop furniture.
// Evidence (this session, disassembly of the original at every cited address):
//   private types (anonymous descriptors 0x100624b00-0x100624bb4, all under
//   the FolderView.swift discriminator _3174B0A1C0656B9B453690C3136EB24F):
//   TopBar, Notice, BoardView, GroupPanel, SortedBar, SphereStage, Stillness,
//   LatelyRow, FolderCard, TilePeek, TileButton, KeepsakeButton, ProposalRow,
//   SortedRow, SectionLabel, StageLabel, StatusLine, PressableCardStyle,
//   PondWater — 19 private types; FolderView itself stores only
//   _model / folder / _scrollPosition (fieldmd).

// MARK: - Environment

extension EnvironmentValues {
    /// The pond's height for the page, published by the board's GeometryReader
    /// (closure #2 0x10011491c: the clamped height is written with
    /// `EnvironmentValues.pondSize.setter`, accessor at 0x100115ecc).
    @Entry var pondSize: CGFloat = 340
}

// MARK: - FolderView

/// One watched folder's page.
/// Evidence: body 0x1001117bc (closure #1 0x100113500 = the ZStack's seven
/// children, closure #2 0x10011491c = the board's GeometryReader, closure #3
/// 0x100115f04 = the optional glass chip, closure #4 0x1001168cc = the
/// toolbar item); fieldmd `_model`, `folder`, `_scrollPosition`.
struct FolderView: View {
    @Environment(AppModel.self) private var model
    let folder: URL
    @State private var scrollPosition = ScrollPosition()

    /// The branch's sway key: which gust is blowing (the clock ticks this).
    private var swaying: Int { 0 }

    var body: some View {
        // ZStack { StudioCanvas; branch.ignoresSafeArea; petals.ignoresSafeArea;
        //          GeometryReader{ board }.environment(…); FlightLayer;
        //          PetalShower.ignoresSafeArea; chip?.zIndex }
        // — closure #1's TupleView, 0x100113500.
        ZStack {
            StudioCanvas()
            // Closure #1 (GeometryProxy) 0x1001145b4: width = min(w·0.44, 560)
            // (0x3FDC28F5C28F5C29 = 0.44, one `fmul d0, d0, d1` at
            // 0x10011469c), height = width·130/560 (`mov x8, #0x800000000000; movk x8, #0x4081, lsl #48`
            // = 0x4081800000000000 = 560.0 at 0x1001146a0/a4 — session 36: the
            // hex was right, the decimal "540" was not — fminnm; 130 =
            // 0x4060400000000000 at 0x1001147fc, fdiv by the same 560 at
            // 0x100114808), .frame(width:height:, .center) then
            // .frame(maxWidth: .infinity, alignment: .topTrailing).
            // The ZStack tuple (FolderView closure #1) types this child as
            // `ignoresSafeArea(_:edges:) -> some` OUTERMOST — the modifier
            // wraps the GeometryReader, not the frame inside it (only the
            // board's reader is a bare `GeometryReader<environment<…>>`).
            // Session 34: with the modifier inside, the reader stays the
            // detail column's 781px and the limb spans ≈347px (rebuilt
            // stage-08: tip at x≈700); the genuine 1.0.0 still's limb reaches
            // x≈585 — a ≈451px frame = 1024·0.44, i.e. the reader ignores the
            // macOS 26 floating-sidebar safe area and spans the window.
            GeometryReader { proxy in
                let width = min(proxy.size.width * 0.44, 560)
                SakuraBranch(sway: swaying)
                    .frame(width: width, height: width * 130 / 560,
                           alignment: .center)
                    .frame(maxWidth: .infinity, alignment: .topTrailing)
            }
            .ignoresSafeArea(.all, edges: .all)
            DriftingPetals()
                .ignoresSafeArea(.all, edges: .all)
            GeometryReader { proxy in
                // 0x100114c94-0x100114cd8: pond height =
                // min(max(proxy.size.height − 300, ·0.62), 340) … 480:
                //   fmov −300.0 (0xC072C…), fadd; fmul 0.62 (0x3FE3D70A…);
                //   fmaxnm 340.0 (0x407540…); fminnm 480.0 (0x407E00…).
                let pondHeight = min(max((proxy.size.height - 300) * 0.62, 340), 480)
                // 0x100115098-0x1001150e4: board width = min(proxy.size.width,
                // 1440.0) − 80.0 — the fcmp/fcsel pair clamps to 1440
                // (0x4096800000000000) and the NEXT instruction adds the
                // −80 constant (0xC054000000000000 at 0x1001150d0, `fadd d0,
                // d8, d0` at 0x1001150e4). Session 34: the −80 was missed,
                // so a 781-wide detail area fed the board 781 (≥ 736 → the
                // wide three-column layout, 781px wide) and the fixed-width
                // HStack pushed the whole column past the ScrollView's
                // viewport — the stage-08 rebuilt still showed the notice
                // running to the window edge with its ✂ clipped. With the
                // −80 the board is 701 → the NARROW layout (stage
                // 0x10012355c: `fcmp d0, 736.0; b.ge wide`), exactly the
                // genuine 1.0.0 still (Stillness koi centred at x≈633 =
                // 244 + 40 + 701/2).
                let boardWidth = min(proxy.size.width, 1440) - 80
                // ScrollView(.vertical, showsIndicators: true) { content }
                // (ScrollView.init stub 0x1005f7568 with Axis.Set.vertical and
                // w1 = #1 at 0x100114b3c), content = closure #1 0x100114d44.
                ScrollView(.vertical, showsIndicators: true) {
                    // VStack(alignment: .leading, spacing: 28) — 0x100114ed8
                    // (HorizontalAlignment.leading) + 0x403C000000000000 = 28.
                    VStack(alignment: .leading, spacing: 28) {
                        TopBar(folder: folder, state: state, board: board)
                        notices
                        BoardView(folder: folder, state: state,
                                   deck: model.deck(for: folder),
                                   board: board, width: boardWidth)
                    }
                    // .padding(.horizontal, 40) — 0x100115338 Edge.Set.horizontal
                    // + EdgeInsets._all(40.0) (0x4044000000000000);
                    // .padding(.top, 20) — 0x100115388 Edge.Set.top + 20.0;
                    // .padding(.bottom, 44) — 0x1001153d4 Edge.Set.bottom + 44.0.
                    .padding(.horizontal, 40)
                    .padding(.top, 20)
                    .padding(.bottom, 44)
                    // .frame(maxWidth: 1440, alignment: .center) — 0x10011546c
                    // (_FlexFrameLayout init, x4 = 1440.0); then
                    // .frame(maxWidth: .infinity, alignment: .center) — 0x1001154ec
                    // (x4 = +inf).
                    .frame(maxWidth: 1440, alignment: .center)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                // .scrollEdgeEffectStyle(.soft, for: .top) — 0x100114b4c
                // (ScrollEdgeEffectStyle.soft stub 0x1005f81c8) + Edge.Set.top
                // (0x100114b74).
                .scrollEdgeEffectStyle(.soft, for: .top)
                // .scrollPosition($scrollPosition, anchor: nil) — 0x100114c50
                // (Binding<ScrollPosition> + UnitPoint? = nil, w1 = #0 / x2 = #0).
                .scrollPosition($scrollPosition, anchor: nil)
                // .environment(\.pondSize, pondHeight) — the GeometryReader's
                // result type is environment<A>(WritableKeyPath<EnvironmentValues,
                // A>, A) (closure #2's symbol); A = CGFloat (pondSize).
                .environment(\.pondSize, pondHeight)
            }
            FlightLayer(deck: model.deck(for: folder))
            // PetalShower(trigger:style:count:).ignoresSafeArea — the sixth
            // tuple child (Style.spill: "shower"/"burst"/"spill" fieldmd).
            PetalShower(trigger: model.states[folder]?.done ?? 0, style: .spill, count: 36)
                .ignoresSafeArea(.all, edges: .all)
            // The optional seventh child: the glass chip (Hanko + Text) —
            // closure #3 0x100115f04 returns an optional
            // accessibilityElement(…) view; `.zIndex` wraps an optional.
            if showsChip {
                glassChip.zIndex(2)
            }
        }
        // .coordinateSpace(.named("studio")) — 0x10011227c "studio" cstring,
        // coordinateSpace(_:NamedCoordinateSpace) stub 0x1005f8870.
        .coordinateSpace(.named("studio"))
        // .navigationTitle(String) — 0x100112398 (StringProtocol overload).
        .navigationTitle(folder.lastPathComponent)
        // .toolbarBackgroundVisibility(.hidden, for: .windowToolbar) — 0x100112468
        // with Visibility raw value 2 (hidden) at 0x10011244c and
        // ToolbarPlacement.windowToolbar (stub 0x1005f7be0).
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        // .toolbar(removing: .title) — 0x100112500 ToolbarDefaultItemKind.title.
        .toolbar(removing: .title)
        // The page's own toolbar item ("Read Again" / "Stop", closure #4
        // 0x1001168cc: ToolbarItem<(), Button<Label<Text?, Image>>> with
        // .help / .keyboardShortcut / .contentTransition, placement
        // .automatic 0x1005f8120). It is declared HERE in the original —
        // FolderView.body owns the closure, and MainView.chrome's witness is
        // the two-item (ToolbarSpacer, SettingsLink) tuple (0x100766cd0), so
        // it cannot be part of chrome. The g30 run (52510813498, after the
        // chrome rewrite) showed the button MISSING from the rebuilt toolbar
        // because nothing included readAgainItem; re-declared here as in the
        // binary, with .automatic as the binary passes.
        .toolbar { Self.readAgainItem(model: model, folder: folder) }
        // .focusable(true) — 0x1001126b8 w0 = #1; .focusEffectDisabled(true) —
        // 0x100112714 w0 = #1 (the page takes arrow keys without a ring).
        .focusable(true)
        .focusEffectDisabled(true)
        // .onKeyPress(keys: [left, right, up, down], phases:, action:) —
        // 0x1001127a0-0x1001127c8 (KeyEquivalent.leftArrow/rightArrow/upArrow/
        // downArrow → Set.init), the onKeyPress stub at 0x1001129dc; the
        // handlers are closures #6/#9 (KeyPress) -> KeyPress.Result.
        .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow], phases: .down) { press in
            handleArrow(press.key)
        }
        // .onKeyPress(.return …) 0x100112adc, (.space) 0x100122b30,
        // (.delete) 0x100112c50 → closures #7/#8/#10 (handled as ignored).
        .onKeyPress(.return) { .ignored }
        .onKeyPress(.space) { .ignored }
        .onKeyPress(.delete) { .ignored }
        // .onKeyPress(keys: [escape, …]) 0x100112dcc (KeyEquivalent.escape).
        .onKeyPress(keys: [.escape], phases: .down) { _ in .ignored }
        // Two sheets: .sheet(isPresented:onDismiss:content:) at 0x10011317c and
        // 0x1001133b0 (the review and check sheets).
        // ReviewSheet(proposals: state.proposals, apply: { _model.sort($0, in: folder) })
        // (closure #11 0x100118dc8: the apply closure 0x100119168 calls
        // AppModel.sort(_:in:) 0x10002b6f0), then .preferredColorScheme(appearance
        // switch: model.appearance's tag 0 → nil, 1 → .light, else .dark —
        // 0x100119004-0x100119094, keypath AppModel.appearance.getter 0x100606dd8)
        // and .tint(Studio.accent) (AnyShapeStyle of the accent static,
        // _EnvironmentKeyWritingModifier<AnyShapeStyle?>).
        .sheet(isPresented: Binding(get: { model.reviewing == folder },
                                    set: { if !$0 { model.reviewing = nil } })) {
            ReviewSheet(proposals: state.proposals, apply: { model.sort($0, in: folder) })
                .preferredColorScheme(model.appearance == .system ? nil : model.appearance == .light ? .light : .dark)
                .tint(Studio.accent)
        }
        .sheet(isPresented: Binding(get: { model.checking == folder },
                                    set: { if !$0 { model.checking = nil } })) {
            CheckSheet(folder: folder)
        }
        // .animation(Studio.float, value: String?) — AnimationModifier<String?>
        // with the `float` animation's one-time init (0x1002d4734).
        .animation(Studio.float, value: state.lastBatch?.uuidString)
        // .tint(...) — closures #11 0x100118dc8 and #14 0x1001191c0 (the
        // page's accent follows the folder's state).
        .tint(Studio.accent)
    }

    private var state: FolderState {
        model.states[folder] ?? FolderState()
    }

    private var board: Board {
        Board(state: state)
    }

    /// The optional glass chip over the pond (closure #3 0x100115f04):
    /// `TupleView<(Hanko, Text)>` inside
    /// accessibilityElement(children:) → glassEffect(_:in: RoundedRectangle) →
    /// allowsHitTesting(Bool) → padding(.bottom, 22) (0x10011214c Edge.bottom +
    /// 22.0). It shows the last batch's tally while a sort is fresh.
    private var showsChip: Bool {
        state.lastBatch != nil && state.done > 0 && !state.scanning
    }

    private var glassChip: some View {
        HStack(spacing: 8) {
            Hanko(text: "\(state.done)", size: 20, stamps: true)
            Text("Sorted \(state.done) files")
        }
        .accessibilityElement(children: .combine)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .allowsHitTesting(false)
        .padding(.bottom, 22)
    }

    private func handleArrow(_ key: KeyEquivalent) -> KeyPress.Result {
        .ignored
    }

    /// The page's toolbar item — "Read Again" (arrow.clockwise) while idle,
    /// "Stop" (stop.fill) while a scan runs. Evidence: closure #4 at
    /// 0x1001168cc is `ToolbarItem<(), Button<Label<Text?, Image>>` with
    /// .help, .keyboardShortcut("r", .command) and .contentTransition on the
    /// label; the binary passes ToolbarPlacement.automatic (0x1005f8120).
    /// Declared in FolderView.body's own `.toolbar { }` (binary: placement
    /// .automatic at 0x1005f8120; the genuine 1.0.0 stage-08 still shows it in
    /// the gear's leading glass pill — gear 248,31 + "Read Again" 289,31).
    /// An earlier rebuilt (52442175948) parked an .automatic item at the
    /// trailing edge when chrome still had its spacer FIRST; chrome is now
    /// the binary's (gear, flexible spacer) order — the placement this
    /// produces is what the next driven run measures.
    @ToolbarContentBuilder
    static func readAgainItem(model: AppModel, folder: URL) -> some ToolbarContent {
        let scanning = model.states[folder]?.scanning ?? false
        ToolbarItem(placement: .automatic) {
            Button {
                if scanning {
                    model.stopScanning(folder)
                } else {
                    model.scan(folder, onlyNew: false, changed: nil)
                }
            } label: {
                Label(scanning ? "Stop" : "Read Again",
                      systemImage: scanning ? "stop.fill" : "arrow.clockwise")
                    .contentTransition(.symbolEffect(.replace))
            }
            .help(scanning ? "Stop reading files" : "Read the folder again")
            .keyboardShortcut("r", modifiers: .command)
        }
    }

    /// The status lines: a Group of two independent ifs (the getter returns
    /// TupleView<(Optional<ModifiedContent<Notice, _TraitWritingModifier<
    /// TransitionTraitKey>>>, same)> — metadata 0x100763050; the two 0x60-byte
    /// optionals are copied out at 0x100115aa0-0x100115acc).
    ///
    /// if #1 (0x100115710-0x1001157d0): settings.useAppleIntelligence (observe
    /// \.settings, ldrb [x22,#0x39] == 1), aiStatus != .ready (observe \.aiStatus
    /// 0x100607280, cbz → skip), !aiNoticeDismissed (ldrb [x22,#0x51], tbz →
    /// build at 0x100115b90). text = aiStatus.explanation inlined (all five
    /// literals at 0x100115be8-0x100115c88, incl. the unreachable ready one).
    /// actionTitle = "Open Settings" (13-byte small string 0x100115cfc-d20) iff
    /// aiStatus ∈ {notEnabled, preparing} (tag|2 == 3 at 0x100115cf0), else nil
    /// (stp xzr,xzr); action = closure #1 0x1001195f0, no captures:
    /// NSWorkspace.shared.open(AppleIntelligence.settingsURL) (openURL: at
    /// 0x100119690); dismiss = withAnimation(Studio.settle) { … } (merged
    /// closure #2 0x100119774, inner closure 0x1001196bc, FolderView.swift
    /// line 174) { _model.aiNoticeDismissed = true }. tint = Studio.accent
    /// (one-time init 0x1002d43bc). .transition(.blurReplace(.downUp))
    /// (0x100115dc4-0x100115e4c).
    ///
    /// if #2 (0x1001157e4-0x1001159b4): `if let message = _model.message`
    /// (observe \.message 0x100607250, field offset 0x10075e908; nil → the
    /// optional is zeroed at 0x1001159b8): Notice(symbol: "exclamationmark.
    /// triangle.fill" (0x1006c7190, 29 bytes), tint: Color.orange (0x100115878),
    /// text: message (no localization), actionTitle: nil, action: nil, dismiss:
    /// withAnimation(Studio.settle) { _model.message = nil } (closure #3 forwarder
    /// 0x100159ecc → AppModel.message.setter 0x100011a30; inner closure,
    /// FolderView.swift line 180)), .transition(.blurReplace(.downUp))
    /// (0x1001158e0-0x100115964).
    private var notices: some View {
        Group {
            if model.settings.useAppleIntelligence, model.aiStatus != .ready, !model.aiNoticeDismissed {
                Notice(symbol: "apple.intelligence", tint: Studio.accent,
                       text: model.aiStatus.explanation,
                       actionTitle: model.aiStatus == .notEnabled || model.aiStatus == .preparing ? "Open Settings" : nil,
                       action: { NSWorkspace.shared.open(AppleIntelligence.settingsURL) },
                       dismiss: { withAnimation(Studio.settle) { model.aiNoticeDismissed = true } })
                    .transition(.blurReplace(.downUp))
            }
            if let message = model.message {
                Notice(symbol: "exclamationmark.triangle.fill", tint: .orange, text: message,
                       actionTitle: nil, action: nil,
                       dismiss: { withAnimation(Studio.settle) { model.message = nil } })
                    .transition(.blurReplace(.downUp))
            }
        }
    }
}

// MARK: - Notice

/// One line the shop wants you to read.
/// Evidence: fieldmd symbol/tint/text/actionTitle/action/dismiss; body
/// 0x1001473f4 (the HStack's content closure 0x1001466c0).
private struct Notice: View {
    let symbol: String
    let tint: Color
    let text: String
    let actionTitle: String?
    let action: (() -> Void)?
    let dismiss: (() -> Void)?

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(tint)
            // Binary: Font.system(size: 12.5 * textScale, weight: nil, design: nil)
            // and the one-time token for `ink` (0x10076b890) -- regular weight,
            // primary ink, not `muted`.
            Text(text)
                .font(.system(size: 12.5 * Studio.textScale, weight: nil, design: nil))
                .foregroundStyle(Studio.ink)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            if let title = actionTitle {
                Button(title) {
                    action?()
                }
                .buttonStyle(PillButtonStyle())
            }
            if let dismiss {
                Button {
                    dismiss()
                } label: {
                    // Binary (FolderView.swift line 1526, closure 0x100147354):
                    // a bare Image(systemName: "xmark") -- no explicit font or
                    // colour, so the borderless button supplies the default body
                    // size and the tint.
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
                // Binary (0x100146f94-0x10014702c, FolderView.swift line 115): the
                // nine-byte literal "Hide this" (0x6948 0x6564 0x7420 0x6968 0x73,
                // count byte 0xe9) is both the help and the label the original's
                // element dumps show ("AXButton |  | Hide this", runs 52838995928+);
                // ours read "Dismiss".
                .help("Hide this")
                .accessibilityLabel("Hide this")
            }
        }
        .padding(13)
        // StudioCard (a ViewModifier in the original, 0x1002d8698): background
        // RoundedRectangle(radius, .continuous).fill(Studio.card).shadow(color:
        // Studio.shadow, radius: highlighted ? 16 : 9, y: highlighted ? 6 : 3)
        // + overlay RoundedRectangle.strokeBorder(highlighted ?
        // Studio.accent.opacity(0.55) : Studio.cardBorder, lineWidth:
        // highlighted ? 1.5 : 1).background(.clear).
        .background(alignment: .center) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Studio.card)
                .shadow(color: Studio.shadow, radius: 9, x: 0, y: 3)
        }
        .overlay(alignment: .center) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Studio.cardBorder, lineWidth: 1)
                .background(.clear)
        }
    }
}

// MARK: - BoardView

/// The cards under the pond: the stage, then the two columns.
/// Evidence: body 0x1001233bc, closure #2 0x100123df4 (the stage's VStack),
/// stage getter closure 0x100124e44, column 0x100123b90; fieldmd folder/state/
/// deck/board/width.
private struct BoardView: View {
    let folder: URL
    let state: FolderState
    let deck: FlightDeck
    let board: Board
    let width: CGFloat

    /// Which cards stand on which side.
    /// Evidence: sides.getter 0x100122db0 : (left: Side, right: Side) — Side
    /// is a 24-byte struct (title: String, cards: [CardModel]), not an enum
    /// (fieldmd 0x1006bc2d4; the column reads title at +0 and cards at +0x10).
    ///   if !board.photos.isEmpty, !board.others.isEmpty →
    ///     (Side("Photos", board.photos), Side("Everything else", board.others))
    ///     (the two large strings at 0x1006c2ce8 / 0x1006c2d38);
    ///   otherwise all = board.photos + board.others is split by odd/even
    ///   offset (enumerate/filter/map at 0x100123170-0x100123260, lines
    ///   540/541) and the left title is "" when even is empty, "Photos"
    ///   when board.others is empty (0x1001232a0-0x1001232c8), else "".
    private var sides: (left: Side, right: Side) {
        if !board.photos.isEmpty, !board.others.isEmpty {
            return (Side(title: "Photos", cards: board.photos),
                    Side(title: "Everything else", cards: board.others))
        }
        let all = board.photos + board.others
        let even = all.enumerated().filter { $0.offset % 2 == 0 }.map(\.element)
        let odd = all.enumerated().filter { $0.offset % 2 == 1 }.map(\.element)
        return (Side(title: even.isEmpty ? "" : (board.others.isEmpty ? "Photos" : ""), cards: even),
                Side(title: "", cards: odd))
    }

    /// One column's heading and cards.
    struct Side {
        let title: String
        let cards: [CardModel]
    }

    var body: some View {
        // sides is evaluated once (0x10012353c) and its left/right halves
        // handed to the two columns in either layout.
        let (left, right) = sides
        // 0x100123560-0x10012356c: `fcmp d0, 736.0; b.ge wide` — 736.0 is
        // 0x4087000000000000 (2^9 × 1 + 7/16 × 512; the earlier 740/736.015
        // notes were mis-conversions). Wide (0x1001236b4-0x1001236f4):
        //   pond = min(max(width·0.296875, 304), 400)
        //     0.296875 = 0x3FD3000000000000 (19/64), 304 = 0x4073000000000000,
        //     400 = 0x4079000000000000 (fmaxnm then fminnm);
        //   side = (width − pond − 56)·0.5 — the fsub at 0x1001236e0 takes
        //     the pond off, then fadd with 0xC04C000000000000 = −56.0 (the
        //     two 28-pt HStack gaps) and fmul 0.5; so side·2 + pond + 56 =
        //     width exactly (the wide board fills its width).
        //   HStack(alignment: .top, spacing: 28) { column(left).frame(width: side)
        //   stage.frame(width: pond); column(right).frame(width: side) }
        //   — fixed _FrameLayout(width:height:nil, .center) at 0x1001237e8 /
        //   0x100123930.
        // Narrow (0x100123570-0x100123620, closure #2 0x100123df4):
        //   VStack(alignment: .center, spacing: 14) {        (stp x0, x8 at
        //     0x100123fbc: .center + 0x402C000000000000 = 14.0 — session 36
        //     re-read; the earlier "28" was the wide HStack's constant)
        //     stage.frame(maxWidth: 420, alignment: .center)   (`mov x4,
        //       #0x400000000000; movk x4, #0x407a, lsl #48` at 0x1001240c8 =
        //       0x407A400000000000 = 420.0; the earlier 416 dropped the low half)
        //     HStack(alignment: .top, spacing: 20) { column(left); column(right) }
        //   }.frame(maxWidth: .infinity, alignment: .center)
        // — the two card columns sit BELOW the pond on a narrow board (the
        // lesson's "On the right are the folders" describes the wide board).
        if width >= 736 {
            let pond = min(max(width * 0.296875, 304), 400)
            let side = (width - pond - 56) * 0.5
            HStack(alignment: .top, spacing: 28) {
                column(left)
                    .frame(width: side, alignment: .center)
                stage
                    .frame(width: pond, alignment: .center)
                column(right)
                    .frame(width: side, alignment: .center)
            }
        } else {
            VStack(alignment: .center, spacing: 14) {
                stage
                    .frame(maxWidth: 420, alignment: .center)
                HStack(alignment: .top, spacing: 20) {
                    column(left)
                    column(right)
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    /// The pond with whatever floats above or rests under it.
    /// Evidence: stage closure #1 0x100124e44 = TupleView<(SphereStage,
    /// Stillness….transition(.opacity)?, FolderCard….transition(.scale(0.95,
    /// anchor: .center).combined(with: .opacity))?)> — two independent
    /// optionals, Stillness first (0x100125120-0x100125144: nil unless
    /// board.photos.count == 0, board.others.count == 0 and !state.scanning,
    /// built at 0x1001254a4; 0x100125178: nil when board.duplicates is nil —
    /// the id's bridge-object word is 0 — else the card, kind tag 0 = .row,
    /// deck and state.sorting, 0.95 = 0x3FEE147AE147AE14 at 0x10012528c).
    /// The animation modifier is `_AnimationModifier<String?>` whose value
    /// is board.duplicates?.id (0x100123860-0x100123888: [board+0x18] tested
    /// against 0, then both id words), with Studio.settle (0x100775c90).
    var stage: some View {
        VStack(alignment: .center, spacing: 14) {
            SphereStage(state: state, deck: deck)
            if board.photos.isEmpty && board.others.isEmpty && !state.scanning {
                Stillness(state: state, folder: folder)
                    .transition(.opacity)
            }
            if let card = board.duplicates {
                FolderCard(card: card, kind: .row, deck: deck, sorting: state.sorting)
                    .transition(.scale(scale: 0.95, anchor: .center).combined(with: .opacity))
            }
        }
        .animation(Studio.settle, value: board.duplicates?.id)
    }

    /// One column of cards.
    /// Evidence: column(Side) 0x100123b90 → VStack(alignment: .leading,
    /// spacing: 12) { SectionLabel.opacity(…).accessibilityHidden(…);
    /// LazyVGrid { ForEach<[CardModel], String> { FolderCard.tourStop.transition } } }
    /// .frame(maxWidth: .infinity, alignment: .topLeading).animation(
    /// Studio.settle, value: side.cards.map(\.id)) (closure #1 0x1001244e0,
    /// ForEach closure 0x10012496c; the id array is built at
    /// 0x100123ce0-0x100123d54 — every card's first two words, stride 0x20).
    func column(_ side: Side) -> some View {
        // 0x1001246a8-0x1001246cc: an empty title reads "Folders" at opacity
        // 0 and accessibilityHidden; a title shows itself at opacity 1.
        return VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: side.title.isEmpty ? "Folders" : side.title)
                .opacity(side.title.isEmpty ? 0 : 1)
                .accessibilityHidden(side.title.isEmpty)
            // GridItem(.adaptive(minimum: 180), spacing: 12, alignment: .top)
            // — the (180, ∞) pair at 0x100606b30, 12 at 0x1001247b4;
            // LazyVGrid(alignment: .leading, spacing: 12, pinnedViews: [])
            // — 0x1001247c4, 0x100124870/874/810.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 12, alignment: .top)],
                      alignment: .leading, spacing: 12, pinnedViews: []) {
                // ForEach(side.cards) — Identifiable, line 577; each card is
                // a row card when isPhotos (0x100124b6c), else a grid card;
                // the tour ring goes to the left column's first card
                // (sides getter 0x100124ca8, string compare 0x100124d1c,
                // TourMark stop tag 2 = .card at 0x100124d48).
                ForEach(side.cards) { card in
                    FolderCard(card: card, kind: card.isPhotos ? .row : .grid,
                               deck: deck, sorting: state.sorting)
                        // `arrow` is not stored by TourMark (fieldmd 0x1006be7a8):
                        // its value is unobservable — .top is our guess.
                        .tourStop(.card, arrow: .top,
                                  when: card.id == sides.left.cards.first?.id)
                        // AnyTransition.scale(scale: 0.95, anchor: .center) —
                        // 0x3FEE147AE147AE14 at 0x100124dc8, combined with .opacity.
                        .transition(.scale(scale: 0.95, anchor: .center).combined(with: .opacity))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .animation(Studio.settle, value: side.cards.map(\.id))
    }
}

// MARK: - SphereStage

/// The pond itself: the water, the tiles, the bloom, the stillness list.
/// Evidence: body 0x1001255b8 → VStack(alignment: .center, spacing: 6) {
/// X.accessibilityElement(children:).contentTransition(…) }.frame(maxWidth:
/// .infinity, alignment: .center) (0x100125664-0x1001256e0); the content
/// closure #1 0x1001257a4 wraps the ZStack closure 0x100126010; fieldmd
/// _model/_activeState/_size/state/deck.
private struct SphereStage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.controlActiveState) private var activeState
    @Environment(\.pondSize) private var size
    let state: FolderState
    let deck: FlightDeck

    var body: some View {
        VStack(alignment: .center, spacing: 6) {
            ZStack {
                // 0x100126394-0x100126404: water width = pondSize·400/340,
                // height = width·0.56 (0x3FE1EB851EB851EB), .frame(width:height:,
                // alignment: .center), .transition(.opacity) (0x100126438).
                let waterWidth = size * 400 / 340
                PondWater()
                    .frame(width: waterWidth, height: waterWidth * 0.56,
                           alignment: .center)
                    .transition(.opacity)
                // FileSphere… .padding(-110) (Edge.Set.all + 0xC05B800000000000
                // at 0x100126f00-0x100126f14), .frame(width:height:, .center).
                FileSphere(deck: deck,
                           files: state.sphere,
                           departed: deck.departed,
                           unread: deck.unread,
                           looseness: deck.looseness,
                           epoch: deck.sphereEpoch,
                           running: state.scanning)
                    .padding(-110)
                    .frame(width: size * 400 / 340, height: size,
                           alignment: .center)
                // Bloom(size: pondSize·190/340) — 0x1001271cc-0x1001271e8
                // (0x4067C00000000000 = 190, / 340); open while the sphere is
                // empty (FlightDeck.sphereIsEmpty, 0x100125630).
                Bloom(size: size * 190 / 340, open: deck.sphereIsEmpty)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
            // children: .ignore — the behaviour is AccessibilityChildBehavior.ignore
            // (0x1005f833c, loaded right before the call), which is also why the
            // original's dumps show the pond as `AXUnknown | Nothing waiting |
            // 476,375,300,175` (no role on the element); .contain made ours an
            // AXGroup in run 53077475090 (stages 08–12).
            .accessibilityElement(children: .ignore)
            // The pond speaks for itself (closure #1 0x1001257a4: accessibilityElement
            // 0x100125b54, accessibilityLabel 0x100125d20, accessibilityHint
            // 0x100125d78): "Nothing waiting" (0x100125b94) with nothing pending,
            // else "1 file waiting" (0x100125bf4) / "%lld files waiting" (0x100125c1c),
            // with the 76-byte hint "Files waiting to be sorted. The cards beside
            // it show where each one will go."
            .accessibilityLabel(waitingLabel)
            .accessibilityHint("Files waiting to be sorted. The cards beside it show where each one will go.")
            // The caption under the pond (content closure 0x1001257a4:
            // Text(caption(empty:)) at 0x100125db0-0x100125dc4,
            // Font.custom("HiraMinProN-W3", fixedSize: 15) at 0x100125dfc,
            // .contentTransition(.opacity) at 0x100125edc). caption
            // (0x1001274e4): scanning → "reading the mess…" (0x1001275c0);
            // sphere empty with nothing waiting → "" (0x1001276f8); else
            // "1 waiting to bloom" / "%lld waiting to bloom" (0x10012762c).
            Text(caption(empty: deck.sphereIsEmpty))
                .font(.custom("HiraMinProN-W3", fixedSize: 15))
                .foregroundStyle(Studio.muted)
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var waitingLabel: String {
        let waiting = state.pending.count
        if waiting == 0 { return "Nothing waiting".localized }
        return waiting == 1 ? "1 file waiting".localized
                            : String(format: "%lld files waiting".localized, waiting)
    }

    private func caption(empty: Bool) -> String {
        if state.scanning { return "reading the mess…".localized }
        guard !empty || !state.pending.isEmpty else { return "" }
        let count = empty ? state.pending.count : state.sphere.count
        return count == 1 ? "1 waiting to bloom".localized
                          : String(format: "%lld waiting to bloom".localized, count)
    }
}

// MARK: - Stillness

/// The lately-sorted list under the pond.
/// Evidence: fieldmd state/folder/_model; body 0x100127e58 → closure #1
/// 0x100127ff4 = TupleView<(frame?, fixedSize, padding?)> wrapping
/// closure #1 0x100128b10 = TupleView<(padding, ForEach<[HistoryEntry], UUID,
/// TupleView<(LatelyRow, opacity?)>>)>; `lately` sorts entries (0x100153a50).
private struct Stillness: View {
    let state: FolderState
    let folder: URL
    @Environment(AppModel.self) private var model

    /// The last few entries for this folder, newest first.
    /// Evidence: Stillness.lately.getter : [HistoryEntry] (sort closure
    /// 0x100153a50 compares by date).
    var lately: [HistoryEntry] {
        model.history
            .filter { $0.to.deletingLastPathComponent() == folder || $0.from.deletingLastPathComponent() == folder }
            .sorted { $0.date > $1.date }
    }

    // Evidence (session 34, body 0x100127e58 + closures 0x100127ff4 /
    // 0x100128b10 / 0x100129034): VStack(alignment: .center, spacing: 10) {
    //   if state.error == nil { KoiMark(width: 58, swims: false).frame(width: 62, height: 30)
    //   }; Text(error == nil ? "New files that land here fly into the pond,
    //   and the folders they'll go into appear beside it." : "Check that File
    //   Florist is allowed to open this folder, then read it again.")
    //   .font(.system(size: 13 * scale)).foregroundStyle(muted)
    //   .multilineTextAlignment(.leading).fixedSize(horizontal: false,
    //   vertical: true); VStack(alignment: .leading, spacing: 0) {
    //   Text("Lately").textCase(.uppercase).font(.custom("HiraginoSans-W5",
    //   fixedSize: 10.5 * scale)).tracking(1.2).padding(6); ForEach(lately) {
    //   LatelyRow; if entry != lately.last { Divider().opacity(0.5) } } }
    //   .foregroundStyle(muted).padding(.horizontal, 14).padding(.vertical, 12)
    //   .frame(width: 360, alignment: .leading)
    //   .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(card))
    //   .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
    //   .strokeBorder(cardBorder, lineWidth: 0.5)).padding(.top, 12) }
    //   .frame(maxWidth: 360, alignment: .center). The whole view is
    //   optional in BoardView.stage (its gate lives there).
    var body: some View {
        VStack(alignment: .center, spacing: 10) {
            if state.error == nil {
                KoiMark(width: 58, swims: false)
                    .frame(width: 62, height: 30, alignment: .center)
            }
            Text(state.error == nil
                 ? "New files that land here fly into the pond, and the folders they'll go into appear beside it."
                 : "Check that File Florist is allowed to open this folder, then read it again.")
                .font(.system(size: 13 * Studio.textScale))
                .foregroundStyle(Studio.muted)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            // The card waits for a first sort: the original's dumps show "LATELY"
            // from the pond stop on (13-tour-pond, after the practice files
            // landed) and not at 08–12 with an empty history; ours drew the
            // empty card from the first window (run 52855225543).
            if !lately.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Lately")
                        .textCase(.uppercase)
                        .font(.custom("HiraginoSans-W5", fixedSize: 10.5 * Studio.textScale))
                        .tracking(1.2)
                        .padding(6)
                    ForEach(lately, id: \.id) { entry in
                        LatelyRow(entry: entry)
                        if entry != lately.last {
                            Divider()
                                .opacity(0.5)
                        }
                    }
                }
                .foregroundStyle(Studio.muted)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(width: 360, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Studio.card))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Studio.cardBorder, lineWidth: 0.5))
                .padding(.top, 12)
            }
        }
        .frame(maxWidth: 360, alignment: .center)
    }
}

/// One lately-sorted file.
/// Evidence: fieldmd entry / __hovering.
private struct LatelyRow: View {
    let entry: HistoryEntry
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: entry.category?.symbol ?? "doc")
                .foregroundStyle(Studio.accent)
            Text(entry.to.lastPathComponent)
                .font(.custom("HiraginoSans-W5", fixedSize: 11 * Studio.textScale))
                .foregroundStyle(Studio.muted)
                .lineLimit(1)
        }
        .onHover { hovering = $0 }
    }
}

// MARK: - Labels

/// A column's heading.
/// Evidence: fieldmd text: String.
private struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .textCase(.uppercase)
            .font(.custom("HiraginoSans-W6", fixedSize: 10.5 * Studio.textScale))
            .foregroundStyle(Studio.muted)
    }
}

/// A stage's heading, in a colour.
/// Evidence: fieldmd text: String / color: Color.
private struct StageLabel: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.custom("HiraginoSans-W6", fixedSize: 10.5 * Studio.textScale))
            .foregroundStyle(color)
    }
}

// MARK: - Sheets (internal types shared with the review flow)

/// The "Check N Not Sure" sheet: one uncertain proposal at a time — its tile, its
/// name, why File Florist doubts, and a grid of kinds to pick from — until the
/// folder has none left, then a settled page. Evidence: fieldmd CheckSheet {
/// _model: Environment<AppModel>; _dismiss: Environment<DismissAction>; folder: URL;
/// __passed: LazyState<Set<URL>>; __answered: LazyState<Int>; __began: LazyState<Int> }.
///
/// body.getter 0x10014cb4c: `let open = _model.state(for: folder).proposals.filter {
/// !$0.sure && !passed.contains($0.original) }` (the loop 0x10014cda8-0x10014d074: the sure byte
/// at Proposal +0x28, the Set<URL> lookup 0x10014cec8-0x10014cf6c, two ContiguousArray buffers),
/// then VStack(alignment: .center) { if let first = open.first { card(first)… } else {
/// finished… } } (closure #2 0x10014d3c4: `ldr x8, [x22, #0x10]; cbz` on the count) with the card
/// `.padding(26).id(first.original).transition(.asymmetric(insertion: .opacity.combined(with: …),
/// removal: .opacity.combined(with: …)))` (IDView<…, URL>, _TraitWritingModifier<TransitionTraitKey>,
/// AnyTransition.opacity ×2 + combined ×2 + asymmetric 0x10014d550-0x10014d5ac) and the finished page
/// `.padding(26)`; the whole VStack `.frame(width: 640, height: 512, alignment: .center)` (0x4084… =
/// 640, 0x4080… = 512, 0x10014d0f8-0x10014d10c), `.animation(Studio.settle, value: open.first?.
/// original)` (_AnimationModifier<URL?>, 0x10014d188-0x10014d1fc) and `.onAppear { began =
/// open.count }` (closure #3 0x10014d734: LazyState<Int>.wrappedValue.set from [ctx+0x10]).
///
/// card(_:) (closure #1 0x10014d9b0): VStack(alignment: .center) { header.padding(.bottom, 14);
/// row.padding(.bottom, 20); LazyVGrid(columns: [GridItem(.flexible(), spacing: 10)], alignment:
/// .center, spacing: 10) { ForEach(Array(kinds(for:).enumerated()), id: \.element) { … } }; footer }
/// — header (0x10014e108): HStack(alignment: .center, spacing: 0) { CapsLabel("Check \(min(answered +
/// passed.count + 1, max(began, 1))) of \(began)", color: serif); Spacer(); Button("Done") {
/// dismiss() }.buttonStyle(PillButtonStyle()).keyboardShortcut(.cancelAction) } (the three
/// LazyState reads 0x10014e3f8/0x10014e420/0x10014e454, adds/csinc/csel 0x10014e430-0x10014e468);
/// row (0x10014e7d4): HStack(alignment: .top, spacing: 0) { FileTile(url: original, size: 96)
/// .onTapGesture(count: 1) { _model.preview(original, among: [original], at: nil) } (0x10014ed30)
/// .help("Click to look at it"); VStack(alignment: .leading, spacing: 6) { name row } } where the
/// name row (0x10014edf0) is VStack(alignment: .leading, spacing: 3) { Text("What is this?").font(
/// .custom("HiraMinProN-W6", fixedSize: 24)).foregroundStyle(ink); Text(original.lastPathComponent).font(
/// .system(size: textScale * 13.5, weight: .semibold)).foregroundStyle(ink); if newName !=
/// original.lastPathComponent { Text("was \(original.lastPathComponent)").font(.system(size:
/// textScale * 11.5)).foregroundStyle(muted).lineLimit(2).truncationMode(.tail) }; if !why.isEmpty
/// { WhyLines(reasons: why, limit: 3) } } and "Why it's not sure: " heads the reasons.
///
/// kinds(for:) 0x10014d808: `[proposal.category] + FileCategory.allCases.filter { $0 !=
/// proposal.category }` (the category byte at +0x1c, the twelve-case loop `cmp x28, #0xc`, the
/// append(contentsOf:) 0x10014d988). Each kind (0x1001504e0) is a Button(action: answer) with a
/// `.plain` style, `.keyboardShortcut(offset == 9 ? "0" : Character("\(offset + 1)"), modifiers:
/// [])` for the first ten (cmp #9 twice, KeyEquivalent(Character) 0x1001509a8) and a space with
/// modifiers for the rest (0x1001508d0-0x100150930), `.accessibilityLabel(offset == 0 ? kind.label :
/// kind.label + ", File Florist's guess")`; its label (0x100150c8c / 0x1001513f0) is HStack(spacing:
/// 9) { Text("\(offset + 1) ").font(.system(size: textScale * 11, weight: .semibold)).monospacedDigit()
/// .foregroundStyle(ink.opacity(0.7)).frame(width: 12, alignment: .center); VStack(alignment: .leading,
/// spacing: 0) { Text(kind.label.localized).font(.system(size: textScale * 12.5)).foregroundStyle(ink);
/// if offset == 0 { Text("File Florist's guess").font(.system(size: textScale * 10)).foregroundStyle(
/// muted) } } }.padding(.horizontal, 12).frame(height: 44, alignment: .center) over a
/// RoundedRectangle(cornerRadius: 12, style: .continuous) card fill with a cardBorder hairline.
///
/// answer (0x100150b58, inner closure 0x100153804): Sounds.play(.land, note: Sounds.note(for:
/// kind.rawValue)); withAnimation(Studio.settle) { _model.teach(proposal, is: kind, in: folder);
/// passed.insert(proposal.original); answered += 1 }. Footer (0x100151eec): HStack { Text("Press a
/// number, or click. Each answer is remembered for files like it.").font(.system(size: textScale *
/// 12)).foregroundStyle(muted); Spacer(); Button("Now") { dismiss() }.buttonStyle(PillButtonStyle())
/// .keyboardShortcut(.rightArrow, modifiers: []) }. finished (0x1001529a8): VStack { Spacer();
/// KoiMark(width: 58, swims: false).frame(width: 62, height: 30); Text(began == 0 ? "Nothing to check"
/// : began == 1 ? "1 file settled" : "\(began) files settled").font(.custom("HiraMinProN-W6",
/// fixedSize: 24)).foregroundStyle(ink); Text(began == 0 ? "Every file here has a place now." :
/// began == 1 ? "1 left as Not sure: it stays out of auto-sort until you say." : "\(began) left as
/// Not sure: they stay out of auto-sort until you say.").font(.system(size: textScale * 13)).
/// foregroundStyle(muted); Button("Done") { dismiss() }.buttonStyle(PillButtonStyle()).
/// keyboardShortcut(.defaultAction).padding(.top, 26); Spacer() } — the settled strings at
/// 0x100152dc0-0x100153120, the KoiMark frame 0x100152d50-0x100152d80.
struct CheckSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let folder: URL
    @State private var passed: Set<URL> = []
    @State private var answered = 0
    @State private var began = 0

    /// The proposals still to check: not sure, and not answered yet.
    private var open: [Proposal] {
        model.state(for: folder).proposals.filter { !$0.sure && !passed.contains($0.original) }
    }

    /// The kinds to offer: the guess first, then every other kind.
    /// Evidence: 0x10014d808 — [category] + allCases.filter { $0 != category }.
    private func kinds(for proposal: Proposal) -> [FileCategory] {
        [proposal.category] + FileCategory.allCases.filter { $0 != proposal.category }
    }

    /// Records one answer.
    private func answer(_ proposal: Proposal, _ kind: FileCategory) {
        Sounds.play(.land, note: Sounds.note(for: kind.rawValue))
        withAnimation(Studio.settle) {
            model.teach(proposal, is: kind, in: folder)
            passed.insert(proposal.original)
            answered += 1
        }
    }

    var body: some View {
        let open = open
        VStack(alignment: .center) {
            if let first = open.first {
                card(first)
                    .padding(26)
                    .id(first.original)
                    .transition(.asymmetric(insertion: .opacity.combined(with: .scale),
                                            removal: .opacity.combined(with: .scale)))
            } else {
                finished
                    .padding(26)
            }
        }
        .frame(width: 640, height: 512, alignment: .center)
        .animation(Studio.settle, value: open.first?.original)
        .onAppear { began = open.count }
    }

    private func card(_ proposal: Proposal) -> some View {
        VStack(alignment: .center) {
            HStack(alignment: .center, spacing: 0) {
                CapsLabel(text: String(localized: "Check \(min(answered + passed.count + 1, max(began, 1))) of \(began)"),
                          color: Studio.serif)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.bottom, 14)

            HStack(alignment: .top, spacing: 0) {
                FileTile(url: proposal.original, size: 96)
                    .onTapGesture(count: 1) {
                        model.preview(proposal.original, among: [proposal.original], at: nil)
                    }
                    .help("Click to look at it")
                VStack(alignment: .leading, spacing: 6) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("What is this?")
                            .font(.custom("HiraMinProN-W6", fixedSize: 24))
                            .foregroundStyle(Studio.ink)
                        Text(proposal.original.lastPathComponent)
                            .font(.system(size: Studio.textScale * 13.5, weight: .semibold))
                            .foregroundStyle(Studio.ink)
                        if proposal.newName != proposal.original.lastPathComponent {
                            Text("was \(proposal.original.lastPathComponent)")
                                .font(.system(size: Studio.textScale * 11.5))
                                .foregroundStyle(Studio.muted)
                                .lineLimit(2)
                                .truncationMode(.tail)
                        }
                    }
                    if !proposal.why.isEmpty {
                        WhyLines(reasons: proposal.why, limit: 3)
                    }
                }
            }
            .padding(.bottom, 20)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10)], alignment: .center, spacing: 10) {
                ForEach(Array(kinds(for: proposal).enumerated()), id: \.element) { offset, kind in
                    kindButton(proposal, kind: kind, offset: offset)
                }
            }

            HStack {
                Text("Press a number, or click. Each answer is remembered for files like it.")
                    .font(.system(size: Studio.textScale * 12))
                    .foregroundStyle(Studio.muted)
                Spacer()
                Button("Now") { dismiss() }
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.rightArrow, modifiers: [])
            }
        }
    }

    private func kindButton(_ proposal: Proposal, kind: FileCategory, offset: Int) -> some View {
        let guess = offset == 0
        return Button { answer(proposal, kind) } label: {
            HStack(alignment: .center, spacing: 9) {
                // the guess (offset 0) is the dark one: onInk over ink; the rest sit on
                // the card colour with muted/ink text (0x100151058 fill, 0x1001516e4 number)
                Text("\(offset + 1) ")
                    .font(.system(size: Studio.textScale * 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle((guess ? Studio.onInk : Studio.muted).opacity(0.7))
                    .frame(width: 12, alignment: .center)
                VStack(alignment: .leading, spacing: 0) {
                    Text(kind.label.localized)
                        .font(.system(size: Studio.textScale * 12.5))
                        .foregroundStyle(guess ? Studio.onInk : Studio.ink)
                    if guess {
                        Text("File Florist's guess")
                            .font(.system(size: Studio.textScale * 10))
                            .foregroundStyle(Studio.onInk.opacity(0.7))
                    }
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 44, alignment: .center)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(guess ? AnyShapeStyle(Studio.ink) : AnyShapeStyle(Studio.card))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(guess ? Studio.cardBorder : .clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .keyboardShortcut(offset == 9 ? "0" : KeyEquivalent(Character("\(offset + 1)")), modifiers: [])
        .accessibilityLabel(guess ? "\(kind.label), File Florist's guess" : kind.label)
    }

    private var finished: some View {
        VStack {
            Spacer()
            KoiMark(width: 58, swims: false)
                .frame(width: 62, height: 30)
            Text(began == 0 ? "Nothing to check" : began == 1 ? "1 file settled" : "\(began) files settled")
                .font(.custom("HiraMinProN-W6", fixedSize: 24))
                .foregroundStyle(Studio.ink)
            Text(began == 0 ? "Every file here has a place now."
                 : began == 1 ? "1 left as Not sure: it stays out of auto-sort until you say."
                 : "\(began) left as Not sure: they stay out of auto-sort until you say.")
                .font(.system(size: Studio.textScale * 13))
                .foregroundStyle(Studio.muted)
            Button("Done") { dismiss() }
                .buttonStyle(PillButtonStyle())
                .keyboardShortcut(.defaultAction)
                .padding(.top, 26)
            Spacer()
        }
        .background(StudioCanvas())
    }
}

/// The lines under a proposal's before/after: one line per reason, as many as
/// `limit` allows. Evidence: fields reasons: [Reason], limit: Int; body witness
/// 0x100145f10 (a View in the binary — it sits in ReviewSheet's row tuple as
/// `WhyLines?`): VStack(alignment: .leading, spacing: 3) { ForEach(reasons.prefix(limit),
/// id: \.self) { reason in row.help(saying(reason)) } } (prefix 0x100145fbc, the
/// ArraySlice<Reason> ForEach 0x10014600c, keypath \.self 0x100145fd8).
/// The row (closure 0x100145848 → tuple 0x1001459b8): HStack(alignment:
/// .firstTextBaseline, spacing: 4) { Image(systemName: kind's symbol).font(.system(size:
/// textScale * 9, weight: .medium)).frame(width: 11, alignment: .center).foregroundStyle(
/// accentText); Text(saying(reason)).font(.system(size: textScale * 10.5)).foregroundStyle(
/// serif) } — symbols by Reason.Kind tag (cmp chain 0x100145ab0-0x100145b44): heard
/// "waveform", seen "eye", read "text.alignleft", from "globe", record "video",
/// learned "graduationcap".
struct WhyLines: View {
    let reasons: [Reason]
    var limit: Int

    private static func symbol(_ kind: Reason.Kind) -> String {
        switch kind {
        case .heard: return "waveform"
        case .seen: return "eye"
        case .read: return "text.alignleft"
        case .from: return "globe"
        case .record: return "video"
        case .learned: return "graduationcap"
        }
    }

    /// One line per reason, in words. Evidence: the specialization
    /// <Arg[1] = Dead> of static Tidy.WhyLines.saying(Reason) -> String 0x100163118 —
    /// six String(localized:) interpolations of reason.text, by kind tag:
    /// heard "Heard in it: " (0x100163258 block), seen "Seen in it: " (0x1001631ec),
    /// read "Written in it: " (0x1001632c0), from "Came from " (0x10016328c), record
    /// "Made with " (0x10016322c), learned "You taught this: " (cstring 0x1006c7660).
    static func saying(_ reason: Reason) -> String {
        switch reason.kind {
        case .heard: return String(localized: "Heard in it: \(reason.text)")
        case .seen: return String(localized: "Seen in it: \(reason.text)")
        case .read: return String(localized: "Written in it: \(reason.text)")
        case .from: return String(localized: "Came from \(reason.text)")
        case .record: return String(localized: "Made with \(reason.text)")
        case .learned: return String(localized: "You taught this: \(reason.text)")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(reasons.prefix(limit), id: \.self) { reason in
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: Self.symbol(reason.kind))
                        .font(.system(size: Studio.textScale * 9, weight: .medium))
                        .frame(width: 11, alignment: .center)
                        .foregroundStyle(Studio.accentText)
                    Text(Self.saying(reason))
                        .font(.system(size: Studio.textScale * 10.5))
                        .foregroundStyle(Studio.serif)
                }
                .help(Self.saying(reason))
            }
        }
    }
}

/// The red "Not sure" pill on a proposal File Florist isn't certain of.
/// Evidence: no fields (fieldmd); body 0x100145294 —
/// ModifiedContent<ModifiedContent<ModifiedContent<Text, _PaddingLayout>, _FrameLayout>,
/// _BackgroundModifier<_ShapeView<Capsule, Color>>> then .help(String) and
/// .accessibilityLabel: Text("Not sure") (small string 0x6e49 6c63 6475 2065 …),
/// .font(.system(size: textScale * 10, weight: .semibold)), .foregroundStyle(.white),
/// .padding(.horizontal, 7), .frame(height: 18, alignment: .center), .background(
/// Capsule().fill(Studio.vermilion)) (0x1002d3b98's Studio.vermilion token 0x10076ba98),
/// .help("Its words and what File Florist thinks disagree. Check it before sorting.
/// Right-click to say what it is." 0x1006c7ab0) and .accessibilityLabel("Not sure").
struct NotSureChip: View {
    var body: some View {
        Text("Not sure")
            .font(.system(size: Studio.textScale * 10, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 7)
            .frame(height: 18, alignment: .center)
            .background(Capsule().fill(Studio.vermilion))
            .help("Its words and what File Florist thinks disagree. Check it before sorting. Right-click to say what it is.")
            .accessibilityLabel("Not sure")
    }
}

/// The "Ready to sort" sheet: a header, the Select All row, one row per proposal,
/// and Cancel / Sort. Evidence: fieldmd ReviewSheet { proposals: [Proposal]; apply:
/// ([Proposal]) -> (); _dismiss: Environment<DismissAction>; __excluded: LazyState<
/// Set<URL>> } (analysis/FF_FIELDS.txt 1182); the private chosen getter 0x100148858
/// = proposals.filter { !excluded.contains($0.original) }; body witness 0x10014c8b0
/// builds VStack(alignment: .center, spacing: 0) (closure 0x100148ba8: seven
/// elements) and applies .frame(width: 760, height: 600, alignment: .center)
/// (_FrameLayout.init 0x10014c974: 0x4087c0… = 760, 0x4082c0… = 600) then
/// .background(StudioCanvas()) (the trailing stores: the canvasDrawnBehind keypath
/// + Environment tag, then Alignment.center for _BackgroundModifier).
///
/// Header (closure 0x1001496f4 / 0x1001499b4): HStack(alignment: .center, spacing: 16)
/// { Bloom(size: 58, open: true); VStack(alignment: .leading, spacing: 5) {
/// MixedTitle.around(count == 1 ? "Ready to sort %@ file?" : "Ready to sort %@ files?",
/// proposals.count.description, size: 25) (0x100149a88-0x100149ae8); Text("Each file gets the
/// name and folder shown. Untick any you want me to leave alone. You can undo this from
/// History.").font(.system(size: textScale * 12.5)).foregroundStyle(muted) }.fixedSize() }
/// .padding(22).frame(maxWidth: .infinity, alignment: .leading).
///
/// Select All row (closure 0x100149d78): HStack(alignment: .center, spacing: 0) {
/// Toggle("Select All", isOn: Binding(get: { excluded.isEmpty } 0x10014a474, set: { on in
/// withAnimation(.default) { excluded = on ? [] : Set(proposals.map(\.original)) } }
/// 0x10014a558 / 0x10014a628)).toggleStyle(.checkbox); Spacer(); Text("\(chosen.count) of \
/// (proposals.count) selected").foregroundStyle(.secondary).monospacedDigit().contentTransition(
/// .numericText(countsDown: false)) }.padding(.horizontal, 22).padding(.vertical, 10).
///
/// List (ForEach content 0x10014a934, row 0x10014ab28): List(proposals).listStyle(.inset)
/// .scrollContentBackground(.hidden); each row HStack(alignment: .center, spacing: 12) {
/// Toggle("Include \(original.lastPathComponent)", isOn: Binding(get: { !excluded.contains(
/// original) } 0x10014b40c, set: { on in withAnimation(.easeOut(duration: 0.18)) { if on {
/// excluded.remove(original) } else { excluded.insert(original) } } } 0x10014b4a4 /
/// 0x10014b584)).toggleStyle(.checkbox).labelsHidden(); FileTile(url: original, size: 32);
/// VStack(alignment: .leading, spacing: 4) { BeforeAfter(proposal:, editing: nil, stage: 0,
/// reveal: 1); if !why.isEmpty { WhyLines(reasons: why, limit: 1) } } (0x10014b7c4);
/// Spacer(); if !sure { NotSureChip() }; if moves, let to = destinationFolder {
/// FolderChip(name: to.lastPathComponent, category: category) } }.padding(.vertical, 6)
/// .opacity(excluded.contains(original) ? 0.45 : 1) (0x10014aac4).
///
/// Bottom bar (closure 0x10014b988): HStack(alignment: .center, spacing: 10) { Spacer();
/// Button("Cancel", role: .cancel) { dismiss() }.buttonStyle(PillButtonStyle()).keyboardShortcut(
/// .cancelAction); Button { apply(chosen); dismiss() } label: { HStack { Bloom(size: 15,
/// open: true); Text("Sort \(chosen.count) file\(chosen.count == 1 ? "" : "s")").contentTransition(
/// .numericText(countsDown: false)) } }.buttonStyle(PillButtonStyle()).keyboardShortcut(
/// .defaultAction) }.padding(16).disabled(chosen.isEmpty) (0x10014c044-0x10014c09c).
struct ReviewSheet: View {
    let proposals: [Proposal]
    let apply: ([Proposal]) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var excluded: Set<URL> = []

    /// The proposals still ticked.
    /// Evidence: the private getter 0x100148858 — proposals.filter with a
    /// Set<URL>.contains(original) test; its count feeds the disabled modifier.
    private var chosen: [Proposal] {
        proposals.filter { !excluded.contains($0.original) }
    }

    var body: some View {
        VStack(alignment: .center, spacing: 0) {
            HStack(alignment: .center, spacing: 16) {
                Bloom(size: 58, open: true)
                VStack(alignment: .leading, spacing: 5) {
                    MixedTitle.around(proposals.count == 1 ? "Ready to sort %@ file?" : "Ready to sort %@ files?",
                                      proposals.count.description, size: 25)
                    Text("Each file gets the name and folder shown. Untick any you want me to leave alone. You can undo this from History.")
                        .font(.system(size: Studio.textScale * 12.5))
                        .foregroundStyle(Studio.muted)
                }
                .fixedSize()
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            HStack(alignment: .center, spacing: 0) {
                Toggle("Select All", isOn: Binding(
                    get: { excluded.isEmpty },
                    set: { on in
                        withAnimation(.default) {
                            excluded = on ? [] : Set(proposals.map(\.original))
                        }
                    }
                ))
                .toggleStyle(.checkbox)
                Spacer()
                Text("\(chosen.count) of \(proposals.count) selected")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: false))
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 10)

            Divider()

            List(proposals) { proposal in
                let included = !excluded.contains(proposal.original)
                HStack(alignment: .center, spacing: 12) {
                    Toggle("Include \(proposal.original.lastPathComponent)", isOn: Binding(
                        get: { included },
                        set: { on in
                            withAnimation(.easeOut(duration: 0.18)) {
                                if on {
                                    excluded.remove(proposal.original)
                                } else {
                                    excluded.insert(proposal.original)
                                }
                            }
                        }
                    ))
                    .toggleStyle(.checkbox)
                    .labelsHidden()
                    FileTile(url: proposal.original, size: 32)
                    VStack(alignment: .leading, spacing: 4) {
                        BeforeAfter(proposal: proposal, editing: nil, stage: 0, reveal: 1)
                        if !proposal.why.isEmpty {
                            WhyLines(reasons: proposal.why, limit: 1)
                        }
                    }
                    Spacer()
                    if !proposal.sure { NotSureChip() }
                    if proposal.moves, let to = proposal.destinationFolder {
                        FolderChip(name: to.lastPathComponent, category: proposal.category)
                    }
                }
                .padding(.vertical, 6)
                .opacity(included ? 1 : 0.45)
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)

            Divider()

            HStack(alignment: .center, spacing: 10) {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button { apply(chosen); dismiss() } label: {
                    HStack {
                        Bloom(size: 15, open: true)
                        Text("Sort \(chosen.count) file\(chosen.count == 1 ? "" : "s")")
                            .contentTransition(.numericText(countsDown: false))
                    }
                }
                .buttonStyle(PillButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
            .padding(16)
            .disabled(chosen.isEmpty)
        }
        .frame(width: 760, height: 600, alignment: .center)
        .background(StudioCanvas())
    }
}

struct CardModel: Identifiable, Equatable {  // Tidy.CardModel : Equatable (witness 0x100119f6c)
    let id: String
    var planned: [Proposal] = []
    var sorted: [SortedFile] = []

    /// The card's heading.
    /// Evidence: CardModel.title.getter 0x100162c28 — id == "Images" → the
    /// small string "Other photos" (0x100162c48); an id without "/" is looked
    /// up in AppModel.shared.settings.folderNames (Observation access on
    /// Tidy.AppModel 0x100162d20, find<String> 0x100162d60) and returned when
    /// non-empty; an "Events/…" id takes NameBuilder.withoutStamp of its last
    /// path component (split.last 0x100162e34, withoutStamp 0x100162e80);
    /// anything else is its last path component, or the id itself.
    var title: String {
        if id == "Images" { return "Other photos" }
        if !id.contains("/"), let name = AppModel.shared.settings.folderNames[id], !name.isEmpty {
            return name
        }
        let leaf = String(id.split(separator: "/").last ?? "")
        if id.hasPrefix(Proposal.eventsFolder + "/") {
            return NameBuilder.withoutStamp(leaf)
        }
        return leaf.isEmpty ? id : leaf
    }
}

// MARK: - FolderCard

/// The press-in the board cards use.
/// Evidence: makeBody 0x100135ca8 — configuration.label.scaleEffect(isPressed
/// ? 0.98 : 1, anchor: .center).animation(Studio.snap, value: isPressed);
/// the type string of FolderCard.body wraps Button<…> in
/// `View.buttonStyle<PressableCardStyle>` (0x100650484).
struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1, anchor: .center)
            .animation(Studio.snap, value: configuration.isPressed)
    }
}

/// One destination card on the board: its stamp, name, tally and slots.
/// Evidence: fieldmd 0x1006bc4cc — _model (Environment<AppModel>, 2 words
/// @0), card @0x10, kind @0x30, deck @0x38, sorting @0x40, __hovering (0x28),
/// __width (0x2c), __bloomed (0x30), __receiving (0x34), _quietNumbers;
/// body 0x10012b954 (lines 793-912: the executor checks in its closures name
/// 883, 888, 893, 896 …). The whole modifier chain is spelled by the
/// symbolic type at 0x100650484:
///   ZStack<TupleView<(StudioCanvas, Button<label>.buttonStyle(Pressable
///   CardStyle).overlay(allowsHitTesting?).contextMenu)>>.onHover.animation(
///   Bool).animation(Bool).dropDestination(URL).onGeometryChange(CGRect)
///   .accessibilityLabel; the label (closure #2 0x10012c4cc, line 810 — its
///   return type is the keyframeAnimator's opaque type and the animated
///   placeholder is PlaceholderContentView<[offset(x:y:)]>, so the animator
///   wraps the label, not the Button) is VStack<TupleView<(HStack(…).
///   frame(height: 20).padding(.bottom, 8), slots(…).frame(maxWidth:
///   .infinity, alignment: .leading))>.padding(13).frame(maxWidth: .infinity,
///   alignment: .topLeading).contentShape(RoundedRectangle(16)).studioCard(
///   16).scaleEffect.offset.keyframeAnimator; the outer stack is
///   VStack(alignment: .leading) (HorizontalAlignment.leading 0x10012c6bc,
///   spacing nil) and the row HStack(alignment: .center, spacing: 7)
///   (VerticalAlignment.center 0x10012c71c, 7.0 = 0x401C…).
struct FolderCard: View {
    @Environment(AppModel.self) private var model
    let card: CardModel
    let kind: FlightDeck.CardKind
    let deck: FlightDeck
    let sorting: Bool
    @State private var hovering = false        // 793
    @State private var width: CGFloat = 200    // 794
    @State private var bloomed = 0             // 796
    @State private var receiving = false       // 798
    @Environment(\.quietNumbers) private var quietNumbers

    var body: some View {                      // 800
        // 0x10012bbc8 tally(for:), 0x10012bc24-0x10012bc4c the sorted and
        // planned counts; landed = max(sorted − airborne, 0).
        let tally = deck.tally(for: card.id)
        let landed = max(card.sorted.count - tally.airborne, 0)
        let total = card.sorted.count + card.planned.count
        let settled = sorting || !card.sorted.isEmpty
        let finished = card.planned.isEmpty && card.sorted.isEmpty && tally.airborne == 0
        ZStack {
            StudioCanvas()
            Button {
                model.openGroup = card.id
            } label: {
                VStack(alignment: .leading) {                     // 811
                    HStack(alignment: .center, spacing: 7) {        // 812
                        // _ConditionalContent<Hanko…, _ConditionalContent<Image,
                        // Image, Image>> (closure #1 0x10012d82c; the "済"
                        // Hanko is the finished card's stamp, 0x10012d814-8c).
                        ZStack(alignment: .center) {                     // 815
                            CardGlyph(card: card, finished: finished, sorting: sorting)
                        }
                        .frame(width: 16, height: 16, alignment: .center)
                        .overlay(alignment: .center) {                   // 827
                            PetalShower(trigger: bloomed, style: .burst, count: 7)
                                .frame(width: 90, height: 90, alignment: .center)
                        }
                        .onChange(of: finished, initial: false) {        // 832
                            // closure #3 0x10012e03c: guard finished, sorting;
                            // bloomed += 1; Haptics.seal() 0x1001ef0f4;
                            // Sounds.play(.seal, note: 0) 0x1002b8530 path.
                            guard finished, sorting else { return }
                            bloomed += 1
                            Haptics.seal()
                            Sounds.play(.seal, note: 0)
                        }
                        // "Duplicates".localized (0x10012d1ac) for the
                        // duplicates card, else card.title (0x10012d1bc).
                        let title = card.id == Proposal.duplicatesFolder ? "Duplicates".localized : card.title
                        Text(title)
                            .font(.custom("HiraginoSans-W5", fixedSize: 12.5 * Studio.textScale))
                            .foregroundStyle(Studio.ink)
                            .lineLimit(1)        // Optional<Int> (1, tag 0) at 0x10012d64c
                        if card.family == "Video" {                       // 0x10012d2fc
                            Image(systemName: "video")
                                .font(.system(size: 9.5 * Studio.textScale, weight: .medium))
                                .foregroundStyle(Studio.muted)
                                .help("Videos")
                        }
                        Spacer(minLength: 4)    // Optional<CGFloat> (4.0, tag 0) at 0x10012d680
                        RollingNumber(value: settled ? landed : total)
                            .font(.custom("HiraginoSans-W5", fixedSize: 12.5).monospacedDigit())
                            .foregroundStyle(settled ? Studio.ink : Studio.muted)
                    }
                    .frame(height: 20, alignment: .top)
                    .padding(.bottom, 8)
                    slots(landed: landed, total: total)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .studioCard(radius: 16, highlighted: hovering || receiving)
                .scaleEffect(hovering ? 1.06 : 1, anchor: .center)
                .offset(x: 0, y: hovering ? -1.5 : 0)
                .keyframeAnimator(initialValue: 1.0, trigger: tally.landings) {   // 869
                    // closure #2 0x10012e7e8 (the placeholder scaled), closure #3
                    // 0x10012e874: two SpringKeyframes — 1.025 / 0.09 s / no
                    // bounce, then 1.0 / 0.3 s / bounce 0.3, both 0.5 s springs.
                    placeholder, scale in
                    placeholder.scaleEffect(scale, anchor: .center)
                } keyframes: { (_: Double) in
                    KeyframeTrack {
                        SpringKeyframe(1.025, duration: 0.09, spring: Spring(duration: 0.5, bounce: 0))
                        SpringKeyframe(1.0, duration: 0.3, spring: Spring(duration: 0.5, bounce: 0.3))
                    }
                }
            }
            .buttonStyle(PressableCardStyle())
            .overlay(alignment: .center) {                                   // 876
                // closure 0x10012ebe8 returns the stroke…allowsHitTesting
                // view or nothing, keyed on openGroup == card.id.
                if model.openGroup == card.id {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Studio.accent, lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
            .contextMenu {                                                   // 882
                // closure #4 0x10012ef7c: TupleView<(Open Card button,
                // TupleView<((Open in Finder button)?, TupleView<(Divider,
                // Sort button, Leave button>)>?)>?)>.
                Button { model.openGroup = card.id } label: {   // 883
                    Label("Open Card", systemImage: "rectangle.expand.vertical")
                }
                .keyboardShortcut(.return, modifiers: [])
                if case .folder(let folder) = model.selection {
                    // URL.appendingPathComponent(_:isDirectory:) 0x10012f698
                    // with self in x20; fileExists(atPath:) 0x10012f7d0.
                    let target = folder.appendingPathComponent(card.id, isDirectory: true)
                    if FileManager.default.fileExists(atPath: target.path) {
                        Button { NSWorkspace.shared.open(target) } label: {     // 888
                            Label("Open in Finder", systemImage: "folder")
                        }
                        .keyboardShortcut("o", modifiers: .command)
                    }
                    if !card.planned.isEmpty {
                        Divider()
                        Button { model.sort(card.planned, in: folder) } label: {   // 893
                            // closure #6 0x10012ffb8 returns Label<Text, Image> straight:
                            // one String(localized:) whose LocalizationValue is a ternary —
                            // `cmp x8, #1` 0x1001300e4 picks LocalizationValue(stringLiteral:)
                            // 0x100130104 for one file, else the StringInterpolation
                            // (literal 0x100130118, appendInterpolation 0x100130138/170,
                            // 0x100130164) — both flow into String(localized:table:bundle:
                            // locale:comment:) 0x1001301a8 (Locale.current 0x100130184).
                            Label(String(localized: card.planned.count == 1 ? "Sort Just This File" : "Sort Just These \(card.planned.count)"),
                                  systemImage: "arrow.down.to.line")
                        }
                        Button { for proposal in card.planned { model.skip(proposal, in: folder) } } label: {   // 896
                            Label("Leave These Where They Are", systemImage: "hand.raised")
                        }
                    }
                }
            }
        }
        .onHover { hovering = $0 }                                       // 902
        .animation(Studio.snap, value: hovering)
        .animation(Studio.snap, value: receiving)
        .dropDestination(for: URL.self) { urls, _ in                      // 906
            // closure #6 0x100130498: guard case .folder(selection) else
            // false; move(_:toCard:in:) 0x1001359… path.
            guard case .folder(let folder) = model.selection else { return false }
            return model.move(urls, toCard: card.id, in: folder)
        } isTargeted: { inside in                                         // 909
            // closure #7 0x1001306d8: inside && draggingInside == nil &&
            // card.id != Proposal.duplicatesFolder.
            receiving = inside && model.draggingInside == nil && card.id != Proposal.duplicatesFolder
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("studio")) } action: { frame in   // 912
            // closure #9 0x100130c74: cardFrames[card.id] = frame;
            // cardKinds[card.id] = kind; |width − frame.width| > 0.5 → width.
            deck.cardFrames[card.id] = frame
            deck.cardKinds[card.id] = kind
            if abs(width - frame.width) > 0.5 { width = frame.width }
        }
        // 0x10012c29c-0x10012c3ac: LocalizedStringKey.StringInterpolation
        // (capacity 7, 3 interpolations) — the title, ", ", total, " file",
        // "s" unless total == 1.
        .accessibilityLabel("\(card.id == Proposal.duplicatesFolder ? "Duplicates" : card.title), \(total) file\(total == 1 ? "" : "s")")
        .accessibilityHint("Shows the files for this folder")
    }

    /// The landed tiles, the planned previews and the empty slots.
    /// Evidence: slots 0x10012e168 (lines 924-952): shown = Array(card.sorted
    /// .prefix(landed)) (prefix 0x10012e28c, _copyCollectionToContiguousArray
    /// 0x10012e2bc); `kind == .row` (byte @0x30) takes the HStack branch
    /// first — closure #1 () -> ForEach (0x100130e90 passes size 26, radius
    /// 6.2, line 929), the LazyVGrid branch is closure #2 (0x100131084: size
    /// 20, radius 4.8, line 940) — and the result is tagged 0 for the HStack,
    /// 1 for the grid (storeEnumTagMultiPayload 0x10012e79c).
    ///   row: columns = max(Int((width − 26 + 5) / 31), 1), count =
    ///        min(columns, max(landed, 1)) (0x10012e57c-0x10012e670);
    ///        HStack(alignment: .center, spacing: 5) { ForEach(0..<count,
    ///        id: \.self) { … size 26 } }.frame(height: 26, alignment: .leading)
    ///   grid: columns = max(Int((width − 26 + 4) / 24), 1), rows =
    ///        ceil(Double(max(landed, 1)) / Double(columns)) (frintp
    ///        0x10012e3f0), count = min(max(rows, 1), 7);
    ///        LazyVGrid(columns: Array(repeating: GridItem(.fixed(20),
    ///        spacing: 4), count: columns), alignment: .leading, spacing: 4,
    ///        pinnedViews: []) { ForEach(0..<min(columns * count,
    ///        max(landed, 1)), id: \.self) { … size 20 } }
    ///        (0x100130ec4: x8 = columns × count, x9 = max(landed, 1), min).
    @ViewBuilder
    private func slots(landed: Int, total: Int) -> some View {
        let shown = Array(card.sorted.prefix(landed))
        if kind == .row {
            let columns = max(Int((width - 26 + 5) / 31), 1)
            let count = min(columns, max(landed, 1))
            HStack(alignment: .center, spacing: 5) {
                ForEach(0..<count, id: \.self) { index in                // 929
                    slot(index < shown.count ? shown[index].id : nil,
                         planned: index >= landed,
                         preview: index >= shown.count && index - shown.count < card.planned.count ? card.planned[index - shown.count] : nil,
                         size: 26)
                }
            }
            .frame(height: 26, alignment: .leading)
        } else {
            let columns = max(Int((width - 26 + 4) / 24), 1)
            let rows = Int(ceil(Double(max(landed, 1)) / Double(columns)))
            let count = min(max(rows, 1), 7)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(20), spacing: 4), count: columns),
                      alignment: .leading, spacing: 4, pinnedViews: []) {
                ForEach(0..<min(columns * count, max(landed, 1)), id: \.self) { index in   // 940
                    slot(index < shown.count ? shown[index].id : nil,
                         planned: index >= landed,
                         preview: index >= shown.count && index - shown.count < card.planned.count ? card.planned[index - shown.count] : nil,
                         size: 20)
                }
            }
        }
    }

    /// One slot: a landed tile, a dimmed planned preview that can be dragged
    /// back out, or an empty rounded slot.
    /// Evidence: the merged ForEach closure 0x1001310b0 — landed non-nil →
    /// FileTile(url:size:).modifier(TilePeek(url, nil)).transition(
    /// .asymmetric(insertion: .scale(scale: 1.35, anchor: .center).combined(with:
    /// .opacity), removal: .opacity)) (0x1001316f8-0x100131758, 1.35 =
    /// 0x3FF599999999999A); else preview non-nil → FileTile(url:
    /// preview.original).opacity(0.42).saturation(0.2).onDrag { … }.modifier(
    /// TilePeek(url, preview)) (0.1001317b0-…, 0.42 = 0x3FDAE147AE147AE1,
    /// 0.2 = 0x3FC999999999999A); else RoundedRectangle(cornerRadius:
    /// kind == .row ? 6.2 : 4.8 — the two closures pass dup(6.2) / dup(4.8)
    /// — .fill(planned ? Color.clear : Studio.slot): the only use of the
    /// landed parameter is `cmp index, landed; b.ge → Color.clear` at
    /// 0x1001314d0-0x1001314dc, Studio.slot loaded at 0x1001314f4 — .frame(
    /// width: size, height: size, alignment: .center).
    @ViewBuilder
    private func slot(_ landed: URL?, planned: Bool, preview: Proposal?, size: CGFloat) -> some View {
        if let landed {
            FileTile(url: landed, size: size)
                .modifier(TilePeek(url: landed, proposal: nil))
                .transition(.asymmetric(insertion: .scale(scale: 1.35, anchor: .center).combined(with: .opacity),
                                        removal: .opacity))
        } else if let preview {
            FileTile(url: preview.original, size: size)
                .opacity(0.42)
                .saturation(0.2)
                .onDrag {                                                   // 962
                    // closure 0x100131c70: Date.now.addingTimeInterval(30)
                    // (0x100131d78-d88) → AppModel.draggingInside.setter
                    // 0x10000f058; URL._bridgeToObjectiveC + objc_allocWithZone
                    // + initWithObject: (0x100131dcc-0x100131de4).
                    model.draggingInside = Date.now.addingTimeInterval(30)
                    return NSItemProvider(object: preview.original as NSURL)
                }
                .modifier(TilePeek(url: preview.original, proposal: preview))
        } else {
            RoundedRectangle(cornerRadius: kind == .row ? 6.2 : 4.8, style: .continuous)
                .fill(planned ? Color.clear : Studio.slot)
                .frame(width: size, height: size, alignment: .center)
        }
    }
}

/// A tile's hover peek and its menu.
/// Evidence: fieldmd 0x1006bc60c — _model (Environment<AppModel>), url: URL,
/// proposal: Proposal?, __peeking (State<Bool>), __waiting (State<Task?,
/// nil-initialized: no initialStoredValue getter>); body(content:)
/// 0x100131e2c (lines 1002-1020 — the executor checks name 1002 (0x3ea),
/// 1004 (0x3ec) and 1020 (0x3fc)):
///   content.onHover { closure #1 (Bool) -> () 0x100132664 }
///   .popover(isPresented: $peeking, attachmentAnchor: .rect(.bounds),
///            arrowEdge: .top, isDetachable: false) { closure #2 0x100133114 }
///   .contextMenu { closure #3 0x100133af4 }
///   .accessibilityLabel(title).accessibilityAddTraits(.isButton)
///   .accessibilityAction(.default) { closure #3 0x100134d28 }
/// The hover closure: waiting?.cancel() (LazyState getter 0x1001328b0, Task.
/// cancel 0x1001328dc); hovering → AppModel.hoveredFile = url (field offset
/// global 0x100775b20 `hoveredFileWvd`, beginAccess modify + assign
/// 0x100132944-d74), waiting = Task { @MainActor in … } (swift_task_create
/// 0x100132c88, LazyState setter 0x100132e20); leaving → `if
/// hoveredFile == url { hoveredFile = nil }` (Optional<URL> == 0x100132d20,
/// assign 0x100132dd4) and peeking = false (0x100132df4). The async closure
/// 0x100132e4c: try? await Task.sleep(for: .seconds(0.55)) (0x3FE199999999999A
/// at 0x100132efc), both resume parts then `guard !Task.isCancelled`
/// (0x100133010 / 0x1001330ac) and peeking = true.
/// The popover content: VStack(alignment: .center, spacing: 8) { FileTile(url:
/// url, size: 192) (0x4067C00000000000); Text(title).font(.system(size: 12 *
/// Studio.textScale, weight: .semibold)).foregroundStyle(Studio.ink).lineLimit
/// (2).multilineTextAlignment(.center).frame(width: 200, alignment: .center)
/// (key paths 0x100607a70 = \.lineLimit, 0x100608e88 = \.multilineTextAlign-
/// ment, 0x4069000000000000 = 200); Text("Space to look closer").font(
/// .system(size: 10.5 * Studio.textScale)).foregroundStyle(Studio.muted) }
/// .padding(14) (closure #1 0x100133290, padding closure 0x100133114).
/// The menu: TupleView<(Button.keyboardShortcut, Button, Button, TupleView<
/// (Divider, Button.keyboardShortcut)>?)> — Look (eye) with
/// .keyboardShortcut(" ", modifiers: []) (KeyEquivalent(extendedGrapheme-
/// ClusterLiteral: 0x20) + EventModifiers(rawValue: 0), 0x100133fd8-fe8) →
/// AppModel.preview(url, among: [], at: nil) 0x10031e0d0; Show in Finder
/// (folder) → NSWorkspace.shared.activateFileViewerSelecting([url]) (0x100134824-
/// 0x1001348cc); Copy Name (doc.on.doc) → NSPasteboard.generalPool.clearContents
/// + setString(url.lastPathComponent, forType:) 0x100134a58-0x100134ac4; and
/// only when proposal != nil and selection is .folder (getEnumTagSinglePayload
/// with 6 empty cases 0x100134248): Divider() + Leave It Where It Is
/// (hand.raised) .keyboardShortcut(.delete, modifiers: .command) →
/// AppModel.skip(proposal, in: folder) 0x100035d00.
struct TilePeek: ViewModifier {
    @Environment(AppModel.self) private var model
    let url: URL
    let proposal: Proposal?
    @State private var peeking = false
    @State private var waiting: Task<(), Never>?

    /// The heading: the proposal's new name when it renames, else the
    /// original's (or the tile's) own name. Inlined at both uses (0x100133458-
    /// 0x100133530 and 0x1001323d0-0x1001324b8): Proposal field 0 is the
    /// `original` URL, field 1 the `newName` String.
    private var title: String {
        if let proposal, proposal.newName != proposal.original.lastPathComponent {
            return proposal.newName
        }
        return (proposal?.original ?? url).lastPathComponent
    }

    func body(content: Content) -> some View {
        content
            .onHover { hovering in
                waiting?.cancel()
                if hovering {
                    model.hoveredFile = url
                    waiting = Task { @MainActor in
                        try? await Task.sleep(for: .seconds(0.55))
                        guard !Task.isCancelled else { return }
                        peeking = true
                    }
                } else {
                    if model.hoveredFile == url {
                        model.hoveredFile = nil
                    }
                    peeking = false
                }
            }
            .popover(isPresented: $peeking, attachmentAnchor: .rect(.bounds), arrowEdge: .top) {
                VStack(alignment: .center, spacing: 8) {
                    FileTile(url: url, size: 192)
                    Text(title)
                        .font(.system(size: 12 * Studio.textScale, weight: .semibold))
                        .foregroundStyle(Studio.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .frame(width: 200, alignment: .center)
                    Text("Space to look closer")
                        .font(.system(size: 10.5 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                }
                .padding(14)
            }
            .contextMenu {
                Button { model.preview(url, among: [], at: nil) } label: {
                    Label("Look", systemImage: "eye")
                }
                .keyboardShortcut(" ", modifiers: [])
                Button { NSWorkspace.shared.activateFileViewerSelecting([url]) } label: {
                    Label("Show in Finder", systemImage: "folder")
                }
                Button {
                    NSPasteboard.general.clearContents()
                    _ = NSPasteboard.general.setString(url.lastPathComponent, forType: .string)
                } label: {
                    Label("Copy Name", systemImage: "doc.on.doc")
                }
                if let proposal, case .folder(let folder) = model.selection {
                    Divider()
                    Button { model.skip(proposal, in: folder) } label: {
                        Label("Leave It Where It Is", systemImage: "hand.raised")
                    }
                    .keyboardShortcut(.delete, modifiers: .command)
                }
            }
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default) {
                model.preview(url, among: [], at: nil)
            }
    }
}

extension CardModel {
    /// The family part of an "Images/Landscapes"-style id.
    /// Evidence: CardModel.family.getter 0x100162f70 — split on "/" (max 2),
    /// parts.count > 1 ? parts[0] : nil.
    var family: String? {
        let parts = id.split(separator: "/")
        return parts.count > 1 ? String(parts[0]) : nil
    }

    /// Whether the card is a photo card (row layout).
    /// Evidence: CardModel.isPhotos 0x10016304c — id == "Images" || hasPrefix
    /// "Images/" || hasPrefix Proposal.eventsFolder + "/".
    var isPhotos: Bool {
        id == "Images" || id.hasPrefix("Images/") || id.hasPrefix(Proposal.eventsFolder + "/")
    }
}

/// The cards a folder's state lays out (Board.all 0x100117950).
/// The group a proposal belongs to, by folder name.
/// Evidence: static (extension in Tidy) TidyCore.Proposal.group(of:) at
/// 0x10008c0fc — nil → the large string "Renamed in place" (0x1006c58d0);
/// otherwise the live folder-name map is read through an Observation
/// keypath (Registrar.access 0x10008c1f0) and copied, the destination's
/// parent (deletingLastPathComponent 0x10008c280 + lastPathComponent
/// 0x10008c288) is mapped through it (find<String> 0x10008c2d0), and when
/// that parent name is one of the category folders (a lazy Set<String>
/// built from FileCategory.allCases at 0x100003bf0; contains 0x10008c314)
/// and differs from the leaf, the group is "parent/leaf" (appends "/" then
/// the leaf, 0x10008c3ec-0x10008c400); else the leaf is mapped through the
/// same table (find 0x10008c350) or returned as is.
extension Proposal {
    /// The category folders, by name.
    private static var categoryFolders: Set<String> {
        Set(FileCategory.allCases.compactMap(\.folderName))
    }

    /// The board group this proposal's destination belongs to.
    static func group(of destination: URL?) -> String {
        guard let destination else { return "Renamed in place" }
        let names = AppModel.shared.settings.folderNames
        let parent = destination.deletingLastPathComponent().lastPathComponent
        let name = destination.lastPathComponent
        let parentName = names[parent] ?? parent
        if categoryFolders.contains(parentName) && parent != name {
            return parentName + "/" + name
        }
        return names[name] ?? name
    }
}

/// Which cards stand on the board.
/// Evidence: Tidy.Board{photos: [CardModel], others: [CardModel],
/// duplicates: CardModel?} — fieldmd 0x1006bc054 prints the third field's
/// type ending in `Sg` (Optional); Board.all 0x100117950 tests the id's
/// bridge-object word ([self+0x18]) against 0 before appending the card,
/// the stage closure copies it with `Optional<CardModel>.assignWithTake`
/// (0x100166528) and Board.init(state:) keeps the dictionary lookup's nil
/// (the session-40 "plain CardModel" reading was wrong).
struct Board {
    let photos: [CardModel]
    let others: [CardModel]
    let duplicates: CardModel?

    init() {
        photos = []
        others = []
        duplicates = nil
    }

    /// Evidence (Board.init(state:) 0x10015732c-0x100158410): a
    /// [String: CardModel] is filled in two passes — state.proposals by
    /// group name (the name is state.groups[proposal.original] when known
    /// (find<URL> 0x1001574d0 over FolderState field 13), else
    /// Proposal.group(of: proposal.moves ? destinationFolder : nil)
    /// (moves 0x100157504, group 0x100157568); the proposal is appended to
    /// the card's `planned` (value+0x10, 0x1001576dc)); then every
    /// state.sorted file (field 9) is appended to its card's `sorted`
    /// (value+0x18, 0x100157a60) under file.group. The cards are then
    /// ranked by name against `names` = Theme.allCases.map { "Images/" +
    /// folderName } (0x100157b50-0x100157c1c) + FileCategory.allCases
    /// folderNames (0x100157cb8-0x100157cb0): events first (-1), a known
    /// name by index, else (index of the part before "/" or 50) + 100
    /// (rank 0x100119fec; split with the default maxSplits/omitting-empty
    /// 0x10011a0e4, `?? 50` @0x10011a198, `+ 100` @0x10011a1a4) and
    /// sorted stably by that (Int, String) (0x100157e08). photos = cards
    /// whose id is "Images" or starts with "Images/" (0x100157e88-0x100157ee8);
    /// others = the rest minus Events/, minus the duplicates card
    /// (0x1001581f8-0x100158320); duplicates = groups[duplicatesFolder] or
    /// an empty card (0x100158064-0x1001580fc).
    init(state: FolderState) {
        var groups: [String: CardModel] = [:]
        for proposal in state.proposals {
            let name = state.groups[proposal.original]
                ?? Proposal.group(of: proposal.moves ? proposal.destinationFolder : nil)
            groups[name, default: CardModel(id: name)].planned.append(proposal)
        }
        for file in state.sorted {
            groups[file.group, default: CardModel(id: file.group)].sorted.append(file)
        }
        let names = Theme.allCases.map { "Images/" + $0.folderName }
            + FileCategory.allCases.compactMap { $0.folderName }
        func rank(_ name: String) -> (Int, String) {
            if name.hasPrefix(Proposal.eventsFolder + "/") { return (-1, name) }
            if let index = names.firstIndex(of: name) { return (index, name) }
            let head = String(name.split(separator: "/").first ?? "")
            return ((names.firstIndex(of: head) ?? 50) + 100, name)
        }
        let cards = groups.values.sorted { rank($0.id) < rank($1.id) }
        photos = cards.filter { $0.id == "Images" || $0.id.hasPrefix("Images/") }
        others = cards.filter {
            $0.id != "Images" && !$0.id.hasPrefix("Images/")
                && !$0.id.hasPrefix(Proposal.eventsFolder + "/")
                && $0.id != Proposal.duplicatesFolder
        }
        duplicates = groups[Proposal.duplicatesFolder]
    }

    var all: [CardModel] {
        photos + others + (duplicates.map { [$0] } ?? [])
    }
}

// MARK: - Rows

/// A proposal shown as it was and as it would become, one at a time.
/// Evidence: Tidy.BeforeAfter — proposal: TidyCore.Proposal, editing:
/// SwiftUI.Binding<String>?, stage: Swift.Int, reveal: Swift.Double.
struct BeforeAfter: View {
    let proposal: Proposal
    var editing: Binding<String>?
    var stage: Int
    var reveal: Double

    var body: some View {
        VStack { }
    }
}

/// One proposal on the board.
/// Evidence: fieldmd _model/folder/proposal/among/chosen/_renaming/__hovering/
/// __draft/_typing.
/// One sorted file in the open group panel. Evidence: fieldmd 0x1006bc390 —
/// _model, file: SortedFile, among: [URL], __hovering (LazyState<Bool>); body
/// 0x10013e298, HStack content closure #1 0x10013e8b4 (line 1253 = 0x4e5),
/// text closure 0x10013f154 (line 1255 = 0x4e7), tap closure #3 0x10013fc10
/// (line 1281 = 0x501), onHover #2 0x10013fa40 (1280), contextMenu #4 0x10013fccc
/// (1282), its Button action 0x10014038c.
///   • renamed = file.original.lastPathComponent != file.id.lastPathComponent
///     (two lastPathComponent 0x10013e424/34, _stringCompare 0x10013e468).
///   • HStack(alignment: .center) (VerticalAlignment.center 0x10013e480) {
///     FileTile(url: file.id, size: 44) (0x4046… = 44.0, 0x10013ebd8);
///     VStack(alignment: .leading, spacing: 3) (0x4008… = 3.0) { Text(original
///     name).font(.system(size: 13.5 * Studio.textScale, weight: .semibold))
///     (0x10013f3c0-c8)…; Text(String(localized: renamed ? "name kept" (0x6E61-
///     6D65_206B_6570 + 't', 0x10013f574) : "was \(file.original.lastPathComponent)"
///     ("was " 0x10013f5b4, appendInterpolation 0x10013f5ec)).font(.system(size:
///     11.5 * Studio.textScale)) (0x10013f674) }; Spacer(); if let entry = model.
///     entry(sortedTo: file.id) (0x10004faa4) { Button { model.undo(entry) }
///     (0x10004e530, called from 0x10013fa14) label: { Text("Put back where it
///     was, as “\(entry.from.lastPathComponent)”") (HistoryEntry offsets[3] = from,
///     0x10013ed38; 0x1006c7c20, 29 chars +
///     "”" E2 80 9D) }.transition(.opacity) (OpacityTransition 0x10013ee10) };
///     Hanko(text: "済", size: 18, stamps: false) (E6 B8 88, 0x4032… = 18.0,
///     stamps byte 0 at +0x18, 0x10013eeb4-d0) }.
///   • .padding(.vertical, 9) (Edge.Set.vertical + 9.0, 0x10013e4b8-c4).
///     padding(.horizontal, 12) (0x10013e504-510).background(hovering ? Studio.
///     slot.opacity(0.6) : Color.clear, in: RoundedRectangle(cornerRadius: 12))
///     (12.0 pair 0x10013e5a4, LazyState read 0x10013e5cc, Studio.slot 0x100775d08
///     at 0x10013e5ec, 0x3FE3_3333_3333_3333 = 0.6 at 0x10013e5f0, Color.clear
///     0x10013e604, Alignment.center 0x10013e634).onTapGesture { model.preview(
///     file.id, among: among, at: nil) } (0x10013e748 → 0x10031e0d0).
///     contextMenu { FileMenu(url: file.id, among: among); if let entry = model.
///     entry(sortedTo: file.id) { Divider(); Button("Put Back Where It Was")
///     (0x1006c6ea0) { model.undo(entry) } } } (0x10013e7f4).accessibilityElement(
///     children: .combine) (0x10013e814/84c).onHover { hovering = $0 }.
struct SortedRow: View {
    @Environment(AppModel.self) private var model
    let file: SortedFile
    var among: [URL] = []
    @State private var hovering = false

    var body: some View {
        let renamed = file.original.lastPathComponent != file.id.lastPathComponent
        HStack(alignment: .center) {
            FileTile(url: file.id, size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(file.original.lastPathComponent)
                    .font(.system(size: 13.5 * Studio.textScale, weight: .semibold))
                    .foregroundStyle(Studio.ink)
                    .truncationMode(.middle)
                Text(String(localized: renamed ? "name kept" : "was \(file.original.lastPathComponent)"))
                    .font(.system(size: 11.5 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                    .truncationMode(.middle)
            }
            Spacer()
            if let entry = model.entry(sortedTo: file.id) {
                Button {
                    model.undo(entry)
                } label: {
                    Text("Put back where it was, as “\(entry.from.lastPathComponent)”")
                }
                .buttonStyle(.plain)
                .transition(.opacity)
            }
            Hanko(text: "済", size: 18, stamps: false)
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 12)
        .background(hovering ? Studio.slot.opacity(0.6) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onTapGesture { model.preview(file.id, among: among, at: nil) }
        .contextMenu {
            FileMenu(url: file.id, among: among)
            if let entry = model.entry(sortedTo: file.id) {
                Divider()
                Button("Put Back Where It Was") { model.undo(entry) }
            }
        }
        .accessibilityElement(children: .combine)
        .onHover { hovering = $0 }
    }
}

/// The "make a keepsake" pill of a sorted row: a Journal (PDF) or a Highlight
/// Reel (film) of the occasion. Evidence: fieldmd 0x1006bc350 — _model
/// (Environment<AppModel>), kind: AppModel.Keepsake (reel = tag 0, journal =
/// tag 1, 0x1006bb5c4), folder: URL, title: String; body 0x100134e04
/// (executor lines 1039 = 0x40f in the action closure 0x1001358cc, 1041 in
/// the label closure 0x10013598c, 1042 in its tuple closure 0x100135a3c).
///   • folder.appendingPathComponent(kind == .journal ? "journal" : "reel")
///     (0x100135128-0x100135174: "reel" 0x6C65_6572 / 0xE4, "journal" 0x6C6F… /
///     0xE7, `cmp w8, #1` on the kind byte @+9).
///   • action: AppModel.make(_:from:title:) 0x1000521cc with (kind, folder,
///     title) — the closure context is the whole self (alloc 0x100135410 =
///     0x10 + sizeof), from: is the folder (indirect), title by value.
///   • label: HStack(alignment: .center, spacing: 6) { if model.makingKeepsake
///     == target { DottedRing(dots: 8, size: 12, spinning: true) } else {
///     Image(systemName: kind == .reel ? "book.closed" : "journal") }; Text(
///     kind == .reel ? "Highlight Reel" : "Journal") } — 0x4018… = 6.0,
///     VerticalAlignment.center 0x100135a04, the stack context [x29-0x90]
///     carries the FIRST `==` (w20 0x100135358, spill [x29-0x80], read by the
///     forwarder 0x100171510), `tbz w21` 0x100135ac4 → Image branch, DottedRing
///     = keypath \.accessibilityReduceMotion + 12.0 + dots 8 + spinning 1.
///   • .buttonStyle(PillButtonStyle()) 0x1001354c8, .disabled(model.
///     makingKeepsake != target) — the SECOND comparison is negated (`eor w20,
///     w19, #1` 0x1001357c4; nil → 1 at 0x1001356e4) and boxed at 0x1001357e8
///     for the _EnvironmentKeyTransformModifier<Bool> written at field 3 with
///     keypath \.isEnabled (0x100607808) and disabled's `{ $0 &= ~flag }`
///     closure (merged forwarder 0x100179608 → 0x1003024d0: `bic w8, w8, w1`).
///   • .help(kind == .reel ? "A 30-second film of this occasion's best
///     photos, saved in its folder" (0x1006c7bd0) : "A PDF of this occasion:
///     its dates, the route for a trip, and a page for each day" (0x1006c7b70))
///     — `ldur w10, [x29,#-0xc4]` (the kind byte), `cmp w10, #0; csel x8, x9,
///     x8, eq` 0x100135830.
struct KeepsakeButton: View {
    @Environment(AppModel.self) private var model
    let kind: AppModel.Keepsake
    let folder: URL
    let title: String

    var body: some View {
        let target = folder.appendingPathComponent(kind == .journal ? "journal" : "reel")
        Button {
            model.make(kind, from: folder, title: title)
        } label: {
            HStack(spacing: 6) {
                if model.makingKeepsake == target {
                    DottedRing(dots: 8, size: 12, spinning: true)
                } else {
                    Image(systemName: kind == .reel ? "book.closed" : "journal")
                }
                Text(kind == .reel ? "Highlight Reel" : "Journal")
            }
        }
        .buttonStyle(PillButtonStyle())
        .disabled(model.makingKeepsake != target)
        .help(kind == .reel ? "A 30-second film of this occasion's best photos, saved in its folder"
                            : "A PDF of this occasion: its dates, the route for a trip, and a page for each day")
    }
}

/// A small square icon button (the panel's tile controls). Evidence: fieldmd
/// 0x1006bc680 — symbol: String, help: String, action: () -> (); body
/// 0x100146030, label closure #1 0x100146354 (line 1489 = 0x5d1):
///   Image(systemName: symbol).font(.system(size: 10.5 * Studio.textScale,
///   weight: .bold)) (fmul d8, [0x10076b828], 10.5 at 0x10014647c-84,
///   Font.Weight.bold 0x100146488).foregroundStyle(Studio.ink) (static
///   0x100775cd0 loaded 0x100146508).frame(width: 24, height: 24, alignment:
///   .center) (0x4038… = 24.0 twice, Alignment.center 0x100146514).background(
///   Material.regular, alignment: .center) (Material.regular 0x10014653c); the
///   Button takes the stored action directly (Button.init 0x1001461a4),
///   .buttonStyle(PlainButtonStyle()) (0x1001461ac / 0x100146210), .help(help)
///   (StringProtocol overload 0x1001462a4) and .accessibilityLabel(Text(symbol))
///   (Text's String copy 0x1001462d4, the Text overload 0x100146314).
struct TileButton: View {
    let symbol: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10.5 * Studio.textScale, weight: .bold))
                .foregroundStyle(Studio.ink)
                .frame(width: 24, height: 24, alignment: .center)
                .background(Rectangle().fill(.regularMaterial), alignment: .center)
        }
        .buttonStyle(PlainButtonStyle())
        .help(help)
        .accessibilityLabel(Text(symbol))
    }
}

struct ProposalRow: View {
    @Environment(AppModel.self) private var model
    let folder: URL
    var proposal: Proposal?
    var among: [URL] = []
    var chosen = false
    @Binding var renaming: Bool
    @State private var hovering = false
    @State private var draft = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let proposal {
                BeforeAfter(proposal: proposal, editing: nil, stage: 0, reveal: 1)
                    .font(.custom("HiraginoSans-W5", fixedSize: 11 * Studio.textScale))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .center) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Studio.card)
                .shadow(color: Studio.shadow, radius: chosen ? 16 : 9, x: 0, y: chosen ? 6 : 3)
        }
        .overlay(alignment: .center) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(chosen ? Studio.accent.opacity(0.55) : Studio.cardBorder, lineWidth: chosen ? 1.5 : 1)
                .background(.clear)
        }
        .onHover { hovering = $0 }
    }
}

/// One change, one line. Evidence: Tidy.HistoryRow (file-private,
/// _7154C0ABE8E4D579B3BB851200BAE334) — _model: Environment<AppModel>,
/// entry: TidyCore.HistoryEntry, __hovering: LazyState<Bool>; plus the static
/// changed(from:to:undone:) -> AttributedString.
private struct HistoryRow: View {

    @Environment(AppModel.self) private var model
    let entry: TidyCore.HistoryEntry
    @State private var hovering = false

    /// The line that shows what a file was called and what it became.
    /// Evidence: static changed(from: String, to: String, undone: Bool) -> AttributedString.
    static func changed(from: String, to: String, undone: Bool) -> AttributedString {
        var old = AttributedString(from)
        var arrow = AttributedString(" → ")
        var new = AttributedString(to)
        if undone {
            old.strikethroughStyle = .single
            old.foregroundColor = .secondary
            new.strikethroughStyle = .single
            new.foregroundColor = .secondary
        }
        arrow.foregroundColor = .secondary
        return old + arrow + new
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: entry.category?.symbol ?? "doc")
                .font(.system(size: 13 * Studio.textScale))
                .foregroundStyle(Studio.accent)
                .contentTransition(.symbolEffect(.replace))
            VStack(alignment: .leading, spacing: 1) {
                Text(Self.changed(from: entry.from.lastPathComponent,
                                  to: entry.to.lastPathComponent,
                                  undone: entry.undone))
                    .font(.system(size: 12.5 * Studio.textScale, design: .serif))
                if let tag = entry.tag {
                    Text(tag)
                        .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                        .foregroundStyle(Studio.muted)
                }
            }
            Spacer()
            if hovering {
                Button {
                    model.undo(entry)
                } label: {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                }
                .buttonStyle(PillButtonStyle())
                .fixedSize()
            } else if entry.undone {
                Text("Undone")
                    .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
        }
        .padding(.vertical, 4)
        .onHover { hovering = $0 }
    }
}

/// The stamp or glyph at the left of a sorted card (closure #1 0x10012d82c):
/// the finished card's "済" Hanko unless it is the duplicates card, the trash or
/// sparkles glyph for those two, else the folder — a view of its own so the
/// card's body type-checks on the SDK's compiler.
private struct CardGlyph: View {
    let card: CardModel
    let finished: Bool
    let sorting: Bool

    var body: some View {
        if finished, card.id != Proposal.duplicatesFolder {
            Hanko(text: "済", size: 15, stamps: sorting)
                .transition(.identity)
        } else if card.id == Proposal.duplicatesFolder {
            CardGlyph.small("trash")
        } else if card.id.hasPrefix(Proposal.eventsFolder + "/") {
            CardGlyph.small("sparkles")
        } else {
            FolderGlyph()
        }
    }

    private static func small(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 11.5 * Studio.textScale, weight: .medium))
            .foregroundStyle(Studio.ink.opacity(0.7))
            .transition(.opacity)
    }
}

/// The folder glyph of an ungrouped card in the grid (the else branch at
/// FolderView 0x10012xxxx: "folder", 11.5 × the text scale, medium, ink at 70%,
/// the opacity transition) — a view of its own so the branch type-checks.
private struct FolderGlyph: View {
    var body: some View {
        Image(systemName: "folder")
            .font(.system(size: 11.5 * Studio.textScale, weight: .medium))
            .foregroundStyle(Studio.ink.opacity(0.7))
            .transition(.opacity)
    }
}
// MARK: - TopBar

/// The shop's sign over the folder page: the blossom mark, the house name,
/// the serif headline and the live status line.
/// Evidence: fieldmd _model / folder / state / board; body 0x10011a348 (the
/// outer tuple closure) = HStack(alignment: .center, spacing: 10) {   // x27 = 10.0 @0x10011a48c, .center @0x10011a4c0
///   VStack(alignment: .leading, spacing: 10) {                 // .leading @0x10011a488
///     HStack(alignment: .center, spacing: 8) {                 // 0x10011a770
///       Bloom(size: 17); Text("花屋").font(.custom("HiraMinProN-W3",
///       fixedSize: 12.5)).accessibilityHidden(true) (0x10011ad00-0x10011aec0);
///       CapsLabel }
///     title(name).transition(.identity)                        // 0x10011a82c
///     status?.transition(.scale(0.9, anchor: .center).combined(with: .opacity))
///                                                               // 0x10011bca0
///   }
///   Spacer
///   HStack(spacing: 16) {                                      // closure #2 0x10011b6c0; spacing 16.0 @0x10011a590
///     if phase == .ready, unsure > 0 { Button("Check N Not Sure") … }   // 0x10011bac8-0x10011bcc4
///     action                                                   // 0x10011c1d4
///   }.padding(.bottom, 4)                                      // Edge.Set.bottom @0x10011a4f0, 4.0
/// }
struct TopBar: View {
    @Environment(AppModel.self) private var model
    let folder: URL
    let state: FolderState
    let board: Board

    /// The six phases a folder can be in.
    /// Evidence: TopBar.Phase fieldmd, six cases in this order.
    enum Phase: Equatable {
        case reading
        case ready
        case sorting
        case sorted
        case tidy
        case failed
    }

    /// Which phase the folder is in right now.
    /// Evidence: phase.getter 0x10011b2b0.
    var phase: Phase {
        // Evidence: phase.getter 0x10011b2b0 (144 B) — error first (the
        // Optional's tag at field offset 0x4c, 0x10011b2dc-0x10011b2e8 → 5),
        // then sorting (byte +0x50 → 2), scanning (byte +8 → 0), a non-empty
        // proposals list (+0x10 count → 1), else `sorted.isEmpty ? 4 : 3`
        // (the cinc at 0x10011b330). There is no `done > 0` test here.
        if state.error != nil { return .failed }
        if state.sorting { return .sorting }
        if state.scanning { return .reading }
        if !state.proposals.isEmpty { return .ready }
        return state.sorted.isEmpty ? .tidy : .sorted
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    Bloom(size: 17, open: true)
                    Text("花屋")
                        .font(.custom("HiraMinProN-W3", fixedSize: 12.5 * Studio.textScale))
                        .foregroundStyle(Studio.accent)
                        .accessibilityHidden(true)
                    CapsLabel(text: "File Florist", color: Studio.muted)
                }
                .padding(.bottom, 4)
                title(folder.lastPathComponent)
                    .transition(.identity)
                if !status.isEmpty {
                    // The status is the file's nested StatusLine (dot + text),
                    // padded and transitioned here — TopBar body type
                    // 0x10011aa4c: IDView<_ConditionalContent<…, ModifiedContent<
                    // StatusLine, _PaddingLayout>>> with a transition trait.
                    TopBarStatusLine(text: status, working: state.scanning || state.sorting)
                        .transition(.scale(scale: 0.9, anchor: .center).combined(with: .opacity))
                        .padding(.top, 2)
                }
            }
            Spacer()
            HStack(spacing: 16) {
                // The not-sure counter (0x10011b8dc-0x10011ba64) runs over
                // state.proposals with a bounds check per element, counting
                // `!sure` (Proposal field offset #0x28); the button shows for
                // phase == .ready (cmp #1 @0x10011bad0) and a positive count.
                let unsure = state.proposals.filter { !$0.sure }.count
                if phase == .ready, unsure > 0 {
                    Button {
                        model.checking = folder                 // closure #2 0x10011be4c → checking.setter
                    } label: {
                        // closure #3 0x10011bf8c: "Check 1 Not Sure" / "Check %lld Not Sure"
                        Text(unsure == 1 ? "Check 1 Not Sure".localized
                                         : String(format: "Check %lld Not Sure".localized, unsure))
                    }
                    .buttonStyle(PillButtonStyle())
                    .help("Go through the files File Florist isn't sure of, one at a time".localized)
                    .transition(.scale(scale: 0.9, anchor: .center).combined(with: .opacity))
                }
                action
            }
            .padding(.bottom, 4)
        }
    }

    /// The trailing pill: Sort while the folder has something to do, Undo
    /// right after a batch. Evidence: action.getter 0x10011c1d4 (2472 B).
    /// The outer `if` is the inlined phase test (error word @0x10011c3d8,
    /// sorting byte +0x50, scanning byte +8, proposals count, then the
    /// sorted count @0x10011c88c): tag 1 (EmptyView) for .tidy/.failed; the
    /// inner _ConditionalContent (0x1006081b8) is Sort for .reading/.ready/
    /// .sorting (tag 0 @0x10011c844) and Undo for .sorted (tag 1 @0x10011cb58).
    /// Sort button (0x10011c458-0x10011c868): action closure #1 0x10011e7bc
    /// = model.sort(state.proposals, in: folder); label closure #2 0x10011e870
    /// = HStack { Bloom(size: 15, open: true); Text(title).contentTransition(
    /// .numericText(countsDown: false)) } with title = "Sorting…" for .sorting,
    /// "Sort 1 File" / "Sort \(count) Files" for .ready, else "Sort"; then
    /// .buttonStyle(PillButtonStyle()), .overlay { PetalShower(trigger:
    /// model.sortsStarted, style: .burst, count: 12).frame(width: 160,
    /// height: 120) } (closure #3 0x10011ed4c), .disabled(phase != .ready)
    /// (the _EnvironmentKeyTransformModifier<Bool> closure @0x10011c6dc),
    /// .tourStop(.sort) (strh 0x0103 @0x10011c65c), .keyboardShortcut(.return,
    /// modifiers: .command), .help("Move every file into its folder (⌘↩). Undo
    /// puts them all back." — 65 bytes @0x1006c7860), .transition(.scale(scale:
    /// 0.9, anchor: .center).combined(with: .opacity)).
    /// Undo button (0x10011c8a0-0x10011cb78): action closure #4 0x10011e658
    /// = model.undoLastSort(in: folder); label closure #5 0x10011e708 =
    /// Label("Undo", systemImage: "arrow.uturn.backward"); .buttonStyle(
    /// PillButtonStyle()), .tourStop(.undo) (strh 0x0104), .help("Put every
    /// file back where it was, with its old name (⌥⌘Z)" — 60 bytes @0x1006c76b0),
    /// the same transition; no shortcut, no overlay.
    @ViewBuilder
    var action: some View {
        if phase != .tidy && phase != .failed {
            if phase == .sorted {
                Button {
                    model.undoLastSort(in: folder)
                } label: {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                }
                .buttonStyle(PillButtonStyle())
                .tourStop(.undo, arrow: .trailing)
                .help("Put every file back where it was, with its old name (⌥⌘Z)".localized)
                .transition(.scale(scale: 0.9, anchor: .center).combined(with: .opacity))
            } else {
                Button {
                    model.sort(state.proposals, in: folder)
                } label: {
                    HStack {
                        Bloom(size: 15, open: true)
                        Text(sortTitle)
                            .contentTransition(.numericText(countsDown: false))
                    }
                }
                .buttonStyle(PillButtonStyle())
                .overlay {
                    PetalShower(trigger: model.sortsStarted, style: .burst, count: 12)
                        .frame(width: 160, height: 120)
                }
                .disabled(phase != .ready)
                .tourStop(.sort, arrow: .trailing)
                .keyboardShortcut(.return, modifiers: .command)
                .help("Move every file into its folder (⌘↩). Undo puts them all back.".localized)
                .transition(.scale(scale: 0.9, anchor: .center).combined(with: .opacity))
            }
        }
    }

    /// The Sort pill's wording (label closure 0x10011eacc-0x10011eb50).
    private var sortTitle: String {
        switch phase {
        case .sorting:
            return "Sorting…".localized
        case .ready:
            let count = state.proposals.count
            return count == 1 ? "Sort 1 File".localized
                              : String(format: "Sort %lld Files".localized, count)
        default:
            return "Sort".localized
        }
    }

    /// The serif headline for a phase.
    /// Evidence: title(name:) 0x10011b04c; the cstring cluster
    /// 0x1006c7950-0x1006c79e0:
    ///   tidy    → "Your %@ folder is in order"
    ///   sorted  → "Your %@ folder is sorted"
    ///   sorting → "Sorting your %@ folder"
    ///   ready   → "Your %@ folder, ready to sort"
    ///   reading → "Reading your %@ folder"
    ///   failed  → "Can’t open …" (small-string 0x10011b24c)
    /// with MixedTitle.around(name, size: 34) — 0x4041000000000000 = 34.0 in
    /// every phase branch.
    /// Every phase builds its line with MixedTitle.around(template, name, size: 34)
    /// (six calls into the specialization 0x1002df564: ready 0x10011b0b8, tidy
    /// 0x10011b11c, reading 0x10011b170, sorted 0x10011b1c4, sorting 0x10011b21c,
    /// failed 0x10011b278); the failed template "Can’t open %@" is a small string
    /// (0x10011b24c-0x10011b268). After each call the two flag bytes at +0x3a are
    /// written per phase: ready 0x0100 (strh at 0x10011b23c, the pair around()
    /// already left), reading 0x0001 (localizesAccent on, translated off: b to the
    /// same strh with w8 = 1), sorting 0x0101 (0x10011b238), sorted localizesAccent
    /// off again (strb wzr 0x10011b1e0), tidy localizesAccent on (strb 1 at
    /// 0x10011b13c), failed both off (strh wzr 0x10011b294).
    func title(_ name: String) -> some View {
        var title: MixedTitle
        switch phase {
        case .ready: title = .around("Your %@ folder, ready to sort", name, size: 34)
        case .reading:
            title = .around("Reading your %@ folder", name, size: 34)
            title.localizesAccent = true
            title.translated = false
        case .sorting:
            title = .around("Sorting your %@ folder", name, size: 34)
            title.localizesAccent = true
            title.translated = true
        case .sorted:
            title = .around("Your %@ folder is sorted", name, size: 34)
            title.localizesAccent = false
        case .tidy:
            title = .around("Your %@ folder is in order", name, size: 34)
            title.localizesAccent = true
        case .failed:
            title = .around("Can’t open %@", name, size: 34)
            title.translated = false
        }
        return title
    }

    /// The one-line status under the headline. Evidence: status.getter
    /// 0x10011b340 (896 B) switches on `phase` (0x10011b414):
    ///  - reading: `state.total == 0` (the +0x18 word, 0x10011b48c-0x10011b490)
    ///    → "Looking through the folder…" (0x1006c78d0), else the
    ///    interpolation "Reading %lld of %lld files" with
    ///    `min(state.done + 1, state.total)` (the adds/csel 0x10011cbe0-
    ///    0x10011bd0) and `state.total` (0x10011b518);
    ///  - ready → readyLine (a tail call, 0x10011b448);
    ///  - sorting → "Arranging into folders…" (0x1006c78b0);
    ///  - sorted → `state.sorted.count == 1 ? "Sorted 1 file" : "Sorted
    ///    \(count) files"` (0x10011b550-0x10011b648);
    ///  - tidy → idleLine (tail call, 0x10011b474);
    ///  - failed → "Can’t read this folder" (0x1006c78f0).
    /// Every branch ends in String(localized:…). The old "N waiting to bloom"
    /// wording was an invention (it belongs to the page-folders summary).
    var status: String {
        switch phase {
        case .reading:
            guard state.total > 0 else { return "Looking through the folder…".localized }
            return String(format: "Reading %lld of %lld files".localized,
                          min(state.done + 1, state.total), state.total)
        case .ready:
            return readyLine
        case .sorting:
            return "Arranging into folders…".localized
        case .sorted:
            return state.sorted.count == 1 ? "Sorted 1 file".localized
                                            : String(format: "Sorted %lld files".localized, state.sorted.count)
        case .tidy:
            return idleLine
        case .failed:
            return "Can’t read this folder".localized
        }
    }

    /// The phase-one summary: phrases joined by " · " (0x10011d788, joined
    /// 0x10011d798). Evidence: readyLine.getter 0x10011cc3c (3188 B), in order:
    ///  1. `files = state.proposals.count` (0x10011cd0c-0x10011cd18) as "1 file"
    ///     (0x10011cfa4) or "%lld files" (0x10011cfc4-0x10011d024), then
    ///     `folders` = the cards of `Board.all` (0x10011cd20) whose id is not
    ///     empty, not "Renamed in place" and not Proposal.duplicatesFolder
    ///     (0x10011ce08-0x10011ce6c) and whose `planned` is non-empty
    ///     ([card+0x10] count, 0x10011cea8-0x10011ceb4): 0 → "… to rename"
    ///     (0x10011d09c-0x10011d0e4), 1 → "… into 1 folder" (0x10011d0e8-
    ///     0x10011d134), n → "… into %lld folders" (0x10011d13c-0x10011d1bc);
    ///  2. `state.duplicates >= 1` (field offset 0x40, 0x10011d20c-0x10011d21c)
    ///     → "1 duplicate" (0x10011d224) or "%lld duplicates" (0x10011d24c-
    ///     0x10011d2bc);
    ///  3. `state.closerLeft >= 1` (field offset 0x54, 0x10011d310-0x10011d31c)
    ///     → "improving %lld" (0x10011d324-0x10011d38c);
    ///  4. `state.waitingBeyond >= 1` (field offset 0x38, 0x10011d3e0-0x10011d3e8)
    ///     → "%lld more after these" with `.formatted()` (0x10011d3f0-0x10011d464,
    ///     the literal 0x1006c7910);
    ///  5. `unsure = state.proposals.filter { !$0.sure }.count` (the `sure`
    ///     byte at Proposal field offset 0x28, 0x10011d564-0x10011d578) when
    ///     non-zero (0x10011d66c) → "%lld not sure" (0x10011d67c-0x10011d6e4).
    var readyLine: String {
        var parts: [String] = []
        let files = state.proposals.count
        let folders = board.all.filter { card in
            !card.id.isEmpty && card.id != "Renamed in place"
                && card.id != Proposal.duplicatesFolder && !card.planned.isEmpty
        }.count
        let named = files == 1 ? "1 file".localized : String(format: "%lld files".localized, files)
        switch folders {
        case 0: parts.append(named + " to rename".localized)
        case 1: parts.append(named + " into 1 folder".localized)
        default: parts.append(named + String(format: " into %lld folders".localized, folders))
        }
        if state.duplicates >= 1 {
            parts.append(state.duplicates == 1 ? "1 duplicate".localized
                                               : String(format: "%lld duplicates".localized, state.duplicates))
        }
        if state.closerLeft >= 1 {
            parts.append(String(format: "improving %lld".localized, state.closerLeft))
        }
        if state.waitingBeyond >= 1 {
            parts.append(String(format: "%lld more after these".localized, state.waitingBeyond))
        }
        let unsure = state.proposals.filter { !$0.sure }.count
        if unsure != 0 {
            parts.append(String(format: "%lld not sure".localized, unsure))
        }
        return parts.joined(separator: " · ".localized)
    }

    /// The tidy summary. Evidence: idleLine.getter 0x10011d8b0 (3496 B): the
    /// date comes from history, not from FolderState (the binary's
    /// FolderState has no "last sorted" field) — model.history is read
    /// newest first, undone entries are skipped (the byte at field offset
    /// 0x24, 0x10011dea4), and the first whose
    /// `from.deletingLastPathComponent().standardizedFileURL.path` equals the
    /// folder's (0x10011dec4-0x10011df34) gives "Nothing waiting · last
    /// sorted %@" (0x1006c7930); otherwise "Nothing waiting" (small string
    /// 0x10011e0e0).
    var idleLine: String {
        let parent = folder.standardizedFileURL.path
        if let last = model.history.first(where: {
            !$0.undone && $0.from.deletingLastPathComponent().standardizedFileURL.path == parent
        })?.date {
            // The date is relative: Date.RelativeFormatStyle relative(
            // presentation: .named, unitsStyle: .wide) 0x10011e4e8-0x10011e510,
            // then Date.formatted 0x10011e584 — "37 seconds ago", "now" — not a
            // clock time (run 53077475090 stage 23: the original "last sorted 37
            // seconds ago", the rebuilt "last sorted 2:57 AM").
            return String(format: "Nothing waiting · last sorted %@".localized,
                          last.formatted(.relative(presentation: .named, unitsStyle: .wide)))
        }
        return "Nothing waiting".localized
    }
}

/// The one-line status under the brand: what the folder is doing.
/// Evidence: StatusLine (file-mate of TopBar) — text: String, working: Bool,
/// _quiet: Environment<Bool>; a Text line swapped by TopBar.Phase.
private struct StatusLine: View {
    let text: String
    let working = false
    @Environment(\.quietNumbers) private var quiet

    var body: some View {
        Text(text)
            .font(.custom("HiraginoSans-W5", fixedSize: 11.5 * Studio.textScale))
            .foregroundStyle(Studio.muted)
    }
}

/// The folder header's status line: a 6pt dot and the sentence.
///
/// Evidence (session 34, nested StatusLine body 0x100122464 + closure
/// 0x100122600): HStack(alignment: .center, spacing: 7) { Image(systemName:
/// "circle.fill").font(.system(size: 6 * textScale)).foregroundStyle(working ?
/// Studio.accent : Studio.done).symbolEffect(.pulse, options: .repeating,
/// isActive: working); Text(text).font(.system(size: 13.5 * textScale,
/// weight: .medium)).foregroundStyle(Studio.muted).contentTransition(working ?
/// .identity : .numericText(countsDown: false)).monospacedDigit() }
/// .animation(Studio.snap, value: text).accessibilityElement(children: .combine).
private struct TopBarStatusLine: View {
    let text: String
    let working: Bool

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "circle.fill")
                .font(.system(size: 6 * Studio.textScale))
                .foregroundStyle(working ? Studio.accent : Studio.done)
                .symbolEffect(.pulse, options: .repeating, isActive: working)
            Text(text)
                .font(.system(size: 13.5 * Studio.textScale, weight: .medium))
                .foregroundStyle(Studio.muted)
                .contentTransition(working ? .identity : .numericText(countsDown: false))
                .monospacedDigit()
        }
        .animation(Studio.snap, value: text)
        .accessibilityElement(children: .combine)
    }
}
