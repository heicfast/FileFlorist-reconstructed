import SwiftUI
import TidyCore

// Tidy/Dashboard.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/FolderView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/InsightsView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct CheckSheet: View {
    let folder: URL
    init(folder: URL) {
        self.folder = folder
    }
    var body: some View {
        VStack { }
    }
}

struct FolderView: View {
    let folder: URL
    @Environment(AppModel.self) private var _model
    /// The board's scroll anchor. Evidence: the private State `scrollPosition`
    /// (fieldmd 3174B0A1…) feeds .scrollPosition(_:anchor:) on the board's
    /// ScrollView — the original's folder page scrolls as one column (the
    /// driven stage-13 window shows the overlay scrollbar's thumb nearly
    /// the full height along the right edge), typed as ScrollPosition per
    /// the modifier's Binding<ScrollPosition> in the body mangle.
    @State private var scrollPosition = ScrollPosition()
    /// The pond's measured height — the bloom on the empty pond sizes off it
    /// (× 190/340, the double pair at 0x1001271cc-1e8).
    @State private var __pondSize: CGFloat = 224

    /// Evidence: body 0x1001117bc = TupleView<(StudioCanvas, ….ignoresSafeArea,
    /// ….ignoresSafeArea, GeometryReader{….environment(…)}, FlightLayer,
    /// ….ignoresSafeArea, (….zIndex)?)>; private State `scrollPosition`
    /// (fieldmd 3174B0A1…); private view `notices` (0x10011557c) — the Apple
    /// Intelligence status lines; header strings decoded at 0x10011b08c+.
    var body: some View {
        // Evidence: the canvas tree (StudioCanvas metadata mangle) —
        // GeometryReader{ ZStack{ SakuraBranch.frame.flexFrame.ignoresSafeArea,
        // DriftingPetals?, scroll-positioned board, FlightLayer, PetalShower?,
        // GroupPanel? } } over the paper: the branch is the page's own layer
        // (the brown limbs behind the cards in the driven screenshots).
        // Branch frame (session 24, closure #1 (GeometryProxy) 0x1001145b4
        // fully disassembled): width = min(proxy.size.width * 0.44, 560.0)
        // (fmul by 0.44 = 0x3fdc28f5c28f5c29, fminnm cap 560.0 =
        // 0x4081800000000000), height = width * 130.0 / 560.0 (fmul by
        // 0x4060400000000000 = 130, fdiv by 560), _FrameLayout(width:height:,
        // .center) then _FlexFrameLayout(maxWidth: .infinity, alignment:
        // .topTrailing) (Alignment.topTrailing stub 0x1005f8f60), then
        // .ignoresSafeArea() — the branch hugs the TOP-RIGHT corner at
        // 560:130 aspect; it does NOT fill the pane (the stage-08 rebuilt
        // screenshot's giant "clothespin" was the missing aspect frame).
        StudioCanvas()
        // The branch's own frame, byte-decoded this session from the
        // FolderView body specialization at 0x1001145b4 (both sessions
        // converged on the same read):
        //   d0 = proxy.width; d1 = 0.4444 (4/9, mov/movk 0x3fdc28f5c28fc29b)
        //   d9 = min(d0 * 4/9, 560.0)            (0x1001c6a0-0x1001c6ac,
        //        fminnm against 0x4081800000000000)
        //   height = d9 * 130 / 560               (0x1001c7f8-0x1001c808:
        //        fmul by 0x4060400000000000 = 130; fdiv by 560)
        // i.e. width = min(w * 4/9, 560), height = width * 130/560 — the
        // 560×130 canvas kept aspect (the fixed frame's own alignment
        // .center), capped at 560, then the flex frame (maxWidth only,
        // .topTrailing per the Alignment stub 0x1005f8f60) pins it to the
        // top-right corner flush under the toolbar (ignoresSafeArea) —
        // measured on the green run's stage-08: the thin limb strokes
        // occupy x 601–1023, y 7–109 (422/102 = 4.14 ≈ 560/130 = 4.31).
        GeometryReader { proxy in
            SakuraBranch(sway: swaying)
                .frame(width: min(proxy.size.width * 4 / 9, 560),
                       height: min(proxy.size.width * 4 / 9, 560) * 130 / 560,
                       alignment: .center)
                .frame(maxWidth: .infinity, alignment: .topTrailing)
                .ignoresSafeArea(.all, edges: .all)
            DriftingPetals()
        }
        // The board's own GeometryReader carries the whole column: the
        // brand eyebrow (the private TopBar view), the serif header, the
        // AI notice, then the card board. Evidence — the body TupleView's
        // seven children are ONLY (StudioCanvas, branch-stack, drift-stack,
        // GeometryReader<environment…>, FlightLayer, ignoresSafeArea?,
        // zIndex?) — no separate TopBar/header/notices children exist, so
        // they all live inside the board's reader (which proposes the full
        // column and lays the stack out from the top, where the driven
        // original pins them: eyebrow y≈60, serif title y≈90-130, notice
        // banner y≈190-230 — stage-08 pixel ground truth).
        GeometryReader { _ in
            // The whole column scrolls as one board: the original's body tree
            // wraps this VStack in a ScrollView carrying .scrollPosition(
            // $scrollPosition, anchor:) (the scrollPosition_/anchor mangle)
            // plus scrollEdgeEffectStyle — the driven original shows the
            // overlay scrollbar's dark thumb down the right edge at stage-13.
            // Evidence (board content closure 0x100114d44, run-52295857508
            // pixels): ScrollView(.vertical, showsIndicators: true) — the
            // w1=#1/w2=#1 at 0x100114b3c/40 — over a VStack{TopBar, two
            // optional Notices, BoardView} carrying exactly THREE paddings:
            // .padding(.horizontal, 40) (Edge.Set.horizontal 0x100115338 +
            // EdgeInsets._all 40.0 = 0x4044000000000000), .padding(.top, 20)
            // (Edge.Set.top + fmov 20.0 at 0x100115390), .padding(.bottom, 44)
            // (0x4046000000000000), then .frame(maxWidth: 1440, alignment:
            // .center) (0x4096800000000000) and .frame(maxWidth: .infinity)
            // (0x7ff0000000000000). Measured: the original's eyebrow, headline
            // and notice all start at x=284 = 244 (sidebar) + 40; ours started
            // at 268 (a 24pt padding on the header only, the TopBar clipped).
            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 0) {
                    TopBar(phase: topBarPhase, title: { _ in "" }, folderName: folder.lastPathComponent, action: nil)
                        .ignoresSafeArea(edges: .top)
                    header
                    notices
                    cards
                }
                .padding(.horizontal, 40)
                .padding(.top, 20)
                .padding(.bottom, 44)
                .frame(maxWidth: 1440, alignment: .center)
                .frame(maxWidth: .infinity)
                .environment(\.textSize, _model.textSize)
            }
            .scrollPosition($scrollPosition)
            .scrollEdgeEffectStyle(.automatic, for: .top)
        }
        // The folder page's own toolbar item — the read toggle — rides on
        // the always-present board reader (NOT on the footer: the footer is
        // an empty Group while total == 0 and an empty view's .toolbar
        // never registers — the green run's AX dumps show 2 toolbar buttons
        // where the original has 3 at every stage).
        // Placement: the original passes ToolbarItemPlacement.automatic
        // (the .automatic getter at 0x1005f8120 called in the item's
        // closure #4, 0x100116988) and the driven run shows it grouped WITH
        // the gear in one leading glass pill (stage-08 pixels: pill x254-323
        // = gear 263-279 + refresh 299-312). In OUR merge an .automatic item
        // lands at the trailing edge (x980, run 52271160249) — so we pin it
        // to the gear's own .primaryAction, which macOS 26 renders adjacent
        // at the leading edge, restoring the one-pill group.
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                let scanning = _model.states[folder]?.scanning ?? false
                Button {
                    if scanning {
                        _model.stopScanning(folder)
                    } else {
                        _model.scan(folder, onlyNew: false, changed: nil)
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
        FlightLayer(deck: _model.deck(for: folder))
        // The petal spill over the pond when files fly to their folders.
        // Evidence: PetalShower(trigger:style:count:) with Style.spill —
        // "shower"/"burst"/"spill" raw values from fieldmd.
        PetalShower(trigger: _model.states[folder]?.done ?? 0, style: .spill, count: 36)
        footer
            .ignoresSafeArea(edges: .bottom)
    }

    /// The branch's sway key: which gust is blowing (the clock ticks this).
    private var swaying: Int { 0 }

    /// Which of the six TopBar phases the folder is in right now.
    /// Evidence (TopBar.Phase fieldmd order reading/ready/sorting/sorted/
    /// tidy/failed + FolderState fields): the phase derives from the same
    /// FolderState the old header read — scanning→reading, nil→ready,
    /// proposals→sorting, done>0→sorted, else tidy (failed is the
    /// scan-error path).
    private var topBarPhase: TopBar.Phase {
        let state = _model.states[folder]
        if state == nil { return .ready }
        if state?.scanning == true { return .reading }
        if let state, !state.proposals.isEmpty { return .sorting }
        if let state, state.done > 0 { return .sorted }
        return .tidy
    }

    /// What the folder is doing right now, over the pond.
    /// Evidence — the header strings decoded from the FolderView.swift
    /// cstring cluster (0x1006c7950-0x1006c79d0):
    ///   'Your %@ folder is in order' / 'Your %@ folder is sorted' /
    ///   'Sorting your %@ folder' / 'Your %@ folder, ready to sort' /
    ///   'Reading your %@ folder' + 'Looking through the folder…' /
    ///   'Arranging into folders…'; the status bullet:
    ///   'Nothing waiting' / 'Nothing waiting · last sorted %@' /
    ///   '%lld waiting to bloom' / '1 waiting to bloom'.
    private var header: some View {
        let name = folder.lastPathComponent
        let state = _model.states[folder]
        // The phase drives the serif headline (title(name:) switch at
        // 0x10011b04c, cstrings 0x1006c7950-0x1006c79e0; the failed
        // branch's literal is the small-string at 0x10011b24c).
        let title: String
        let detail: String
        switch topBarPhase {
        case .ready:
            title = String(format: "Your %@ folder, ready to sort", name)
            detail = "New files that land here fly into the pond, and the folders they'll go into appear beside it."
        case .reading:
            title = String(format: "Reading your %@ folder", name)
            detail = "Looking through the folder…"
        case .sorting:
            title = String(format: "Sorting your %@ folder", name)
            detail = "Arranging into folders…"
        case .sorted:
            title = String(format: "Your %@ folder is sorted", name)
            detail = "Every file here has a place now."
        case .failed:
            title = "Can’t read this folder"
            detail = ""
        case .tidy:
            title = String(format: "Your %@ folder is in order", name)
            detail = ""
        }
        // Evidence (VLM zoom on the stage-08 original + title(name:) decode
        // at 0x10011b04c): the folder name is the accent word in the serif
        // headline ("Your Downloads folder is in order" with "Downloads" in
        // gold) — a MixedTitle split around it, size 34 (0x4041000000000000
        // loaded in every phase branch of title(name:)).
        let split = title.split(separator: name, maxSplits: 1, omittingEmptySubsequences: false)
        let before = String(split.first ?? "")
        let after = split.count > 1 ? name + String(split.last!) : ""
        // Leading alignment: the original's status bullet sits under the
        // headline's left edge (stage-13 pixels: dot x=287, "Nothing waiting"
        // x=296); ours was centred under the wide headline (x 575-683).
        return VStack(alignment: .leading, spacing: 6) {
            if split.count > 1 {
                MixedTitle(before: before, accent: name,
                           after: String(split.last ?? ""), size: 34,
                           localizesAccent: true, translated: false)
            } else {
                Text(title)
                    .font(.custom("HiraMinProN-W6", fixedSize: 34 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
            }
            if !detail.isEmpty {
                Text(detail)
                    .font(.custom("HiraginoSans-W5", fixedSize: 12 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            } else if let last = state?.lastSorted {
                // Evidence 0x1006c7930: 'Nothing waiting · last sorted %@'
                Text(String(format: "Nothing waiting · last sorted %@", last.formatted(date: .omitted, time: .shortened)))
                    .font(.custom("HiraginoSans-W5", fixedSize: 12 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            } else {
                HStack(spacing: 6) {
                    // Evidence (VLM zoom, stage-08 original): a small green
                    // dot rides before "Nothing waiting".
                    Circle()
                        .fill(Color(red: 0.30, green: 0.62, blue: 0.34))
                        .frame(width: 6, height: 6)
                    Text("Nothing waiting")
                        .font(.custom("HiraginoSans-W5", fixedSize: 12 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                }
            }
        }
        .padding(.top, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Evidence (session 24 decode of the notices getter 0x10011557c + the
    /// Notice view 0x1001466c0/0x100147354 + fieldmd `Notice` fields
    /// symbol/tint/text/actionTitle/action/dismiss):
    ///   Notice(symbol: "exclamationmark.triangle.fill", tint: Color.orange
    ///   (stub 0x1005f8b04 = SwiftUI.Color.orange), text: <the five Apple
    ///   Intelligence status lines>, actionTitle: nil, action: nil,
    ///   dismiss: { aiNoticeDismissed = true })
    /// Notice body: HStack{ Image(systemName: symbol).foregroundStyle(tint);
    ///   Text(text); action? Button; dismiss? Button(xmark) }
    ///   .padding(.all, 13) (EdgeInsets._all 13.0 at 0x1001474b4, edges
    ///   .all at 0x1005f8420); the xmark button's string is the small-string
    ///   "xmark" at 0x1001473c0. The notices getter wraps the Notice in a
    ///   .blurReplace(.downUp) transition (BlurReplaceTransition
    ///   Configuration.downUp stub 0x1005f8144 + init 0x1005f815c).
    /// The dismiss state lives on AppModel (fieldmd `_aiNoticeDismissed`),
    /// not the view.
    private var notices: some View {
        Group {
            if !_model.aiNoticeDismissed {
                // Evidence (notices getter 0x10011557c): the Notice view is
                // wrapped in a .blurReplace(.downUp) transition
                // (BlurReplaceTransition.Configuration.downUp stub 0x1005f8144
                // + init 0x1005f815c) — the banner swaps in a soft blur.
                switch _model.aiStatus {
                case .preparing:
                    notice("Apple Intelligence hasn’t finished downloading its model on this Mac. Until it does, File Florist names files with basic rules.")

                        .transition(.blurReplace(.downUp))
                case .ready:
                    notice("Apple Intelligence is naming your files on this Mac.")
                        .transition(.blurReplace(.downUp))
                case .notSupported:
                    notice("This Mac can’t run Apple Intelligence, so File Florist names files with basic rules.")
                        .transition(.blurReplace(.downUp))
                case .unavailable:
                    notice("Apple Intelligence isn’t available right now, so File Florist uses basic rules.")
                        .transition(.blurReplace(.downUp))
                case .notEnabled:
                    notice("Turn on Apple Intelligence in System Settings for smarter names. Until then File Florist uses basic rules.")
                        .transition(.blurReplace(.downUp))

                }
            }
        }
        .padding(.top, 12)
    }

    private func notice(_ text: String) -> some View {
        HStack {
            // The icon, settled by three independent lines of evidence:
            // (1) pixel zoom on the stage-08 original shows a hollow
            // multi-petal rosette (NOT a solid warning triangle); (2) the
            // "apple.intelligence" symbol string sits INSIDE the notice
            // text cluster (0x1006c7210, between the five AI-status lines)
            // while the triangle string at 0x1006c7190 belongs to the
            // neighbouring view; (3) the tint decodes as the warm accent
            // (the rosette renders orange-brown on the paper).
            Image(systemName: "apple.intelligence")
                .foregroundStyle(Studio.accent)
            Text(text)
                .font(.custom("HiraginoSans-W5", fixedSize: 11 * Studio.textScale))
                .foregroundStyle(Studio.muted)
            Spacer(minLength: 4)
            Button {
                _model.aiNoticeDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
            .buttonStyle(.plain)
            .help("Dismiss")
        }
        .padding(13)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Studio.card))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Studio.cardBorder, lineWidth: 1))
    }

    /// The pond: the files float as lily-pad tiles over drawn water, with the
    /// big koi beneath and the caustic shimmer on top.
    /// Evidence (session-24 decode of the _symbolic tree at the FileSphere
    /// cluster): the folder page's pond = VStack { accessibilityElement{
    /// ZStack { PondWater{.frame .offset .scaleEffect .opacity .transition},
    /// FileSphere{.padding}, <geometry action?> } }, TourMark, Bloom+Text
    /// watermark row } — the water is a plain SwiftUI view (PondArt.water +
    /// caustics) entering with the page, and FileSphere is the
    /// NSViewRepresentable pond (PondView: world/water/shimmer/tiles layers,
    /// koi CALayers, per-file PondTiles with QLThumbnailGenerator — the
    /// QLThumbnail symbols live in the original binary).
    private var cards: some View {
        let state = _model.states[folder]
        // FolderState.sphere is the pond's own file list (fieldmd) — the files
        // floating on the water while they're read.
        let floating = state?.sphere ?? []
        return ZStack {
            PondWater()
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .transition(.opacity)
            FileSphere(deck: _model.deck(for: folder),
                       files: floating,
                       departed: [],
                       unread: [],
                       looseness: 0,
                       epoch: state?.lastSorted ?? .distantPast,
                       running: state?.scanning ?? false)
                .padding(24)
            // The blossom on the pond — the cards ZStack's UNCONDITIONAL third
            // child (witness 0x100173374: ZStack<(PondWater…?, FileSphere…?,
            // Bloom + _AllowsHitTestingModifier)>.frame). Size = the pond's
            // measured dimension × 190/340 (the multiplier/divisor double pair
            // 0x4067C…=190.0 / 0x40754…=340.0 at 0x1001271cc-1e8) — on the
            // driven run's empty practice-folder pond the flower measures
            // ~125×95px (stage-13/23). It blooms on the EMPTY pond; when
            // files land they float over it (the driven stages show the open
            // flower behind an otherwise empty pond).
            Bloom(size: __pondSize * 190 / 340, open: floating.isEmpty)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .animation(Studio.gentle, value: floating)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { __pondSize = $0 }
    }

    private var footer: some View {
        let state = _model.states[folder]
        let total = state?.total ?? 0
        let done = state?.done ?? 0
        return Group {
            if total > 0 {
                Text("\(done) of \(total)")
                    .font(.custom("HiraginoSans-W5", fixedSize: 11 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                    .padding(.bottom, 10)
            }
        }
    }
}

/// One file card in the pond.
struct CardView: View {
    let url: URL

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(url.lastPathComponent)
                .font(.custom("HiraginoSans-W6", fixedSize: 13 * Studio.textScale))
                .foregroundStyle(Studio.ink)
                .lineLimit(1)
            Text(url.pathExtension.uppercased())
                .font(.custom("HiraginoSans-W5", fixedSize: 9.5 * Studio.textScale))
                .foregroundStyle(Studio.muted)
        }
        .padding(14)
        .frame(maxWidth: 300, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Studio.card.opacity(0.9)))
        .shadow(color: Studio.shadow.opacity(0.15), radius: 8, x: 0, y: 3)
    }
}

struct CardModel: Identifiable {
    let id: String
    var planned: [Proposal] = []
    var sorted: [SortedFile] = []
}

struct Board {
    var photos: [CardModel] = []
    var others: [CardModel] = []
    var duplicates: CardModel?
}

/// The lines shown when a file asks "why?".
struct WhyLines: Equatable {
    let reasons: [Reason]
    let limit: Int
}
struct ReviewSheet: View {
    let proposals: String
    let apply: String
    init(proposals: String, apply: String) {
        self.proposals = proposals
        self.apply = apply
    }
    var body: some View {
        VStack { }
    }
}


/// One change, one line. Evidence: Tidy.HistoryRow (file-private,
/// _7154C0ABE8E4D579B3BB851200BAE334) — _model: Environment<AppModel>,
/// entry: TidyCore.HistoryEntry, __hovering: LazyState<Bool>; plus the static
/// changed(from:to:undone:) -> AttributedString.
private struct HistoryRow: View {

    @Environment(AppModel.self) private var _model
    let entry: TidyCore.HistoryEntry
    @State private var __hovering = false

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
            if __hovering {
                Button {
                    _model.undo(entry)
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
        .onHover { __hovering = $0 }
    }
}

/// A proposal shown as it was and as it would become, one at a time.
/// Evidence: Tidy.BeforeAfter — proposal: TidyCore.Proposal, editing:
/// SwiftUI.Binding<String>?, stage: Swift.Int, reveal: Swift.Double.
struct BeforeAfter: View {
    let proposal: TidyCore.Proposal
    let editing: Binding<String>?
    let stage: Int
    let reveal: Double

    var body: some View {
        VStack { }
    }
}

/// The shop's sign over the folder page: the blossom mark, the house name,
/// and the live status line.
/// Evidence (session 24 full re-decode of 0x10011a348/0x10011a61c/0x10011b04c):
///   VStack(alignment: .leading, spacing: 10) {
///     HStack(alignment: .center, spacing: 8) {
///       Bloom, Text("花屋").font(.custom("HiraMinProN-W3", fixedSize: 12.5)),
///       CapsLabel("File Florist") }
///     title(name).transition(.identity).id(phase)
///     ... padding(.bottom, 4) (Edge.Set.bottom + EdgeInsets 4.0 at
///         0x10011a4f8/0x1005f7520)
///   }.padding(.top, 10) (0x4024000000000000 = 10.0)
///   Spacer; action? Button.Pill.help.padding(.bottom, 12)
/// Phase enum (fieldmd, 6 cases): reading/ready/sorting/sorted/tidy/failed —
/// title(name) = MixedTitle.around(name, size: 34) per phase from the
/// cstring cluster 0x1006c7950-0x1006c79e0:
///   reading → "Reading your %@ folder"   (0x1006c79d0)
///   ready   → "Your %@ folder, ready to sort" (0x1006c79b0)
///   sorting → "Sorting your %@ folder"   (0x1006c7990)
///   sorted  → "Your %@ folder is sorted" (0x1006c7970)
///   tidy    → "Your %@ folder is in order" (0x1006c7950)
///   failed  → literal "Can’t open …" (small-string 0x10011b24c)
struct TopBar: View {
    @Environment(AppModel.self) private var _model
    let phase: Phase
    let title: (String) -> String
    /// The folder name the status line is about (TopBar itself is
    /// folder-agnostic; the caller's title closure captures the folder).
    var folderName: String = ""
    let action: (text: LocalizedStringKey, help: LocalizedStringKey, run: () -> Void)?

    enum Phase: Equatable {
        case reading
        case ready
        case sorting
        case sorted
        case tidy
        case failed
    }

    var body: some View {
        // The eyebrow row only — the private top view that pins the brand
        // (Bloom + 花屋 + FILE FLORIST caps) at the head of the board's
        // column. Decode details from the parallel session's disassembly
        // (Bloom 17pt, 花屋 HiraMinProN-W3 12.5pt, HStack .center
        // spacing 8, padding .top 10). Pixel ground truth (stage-08 VLM
        // zoom): NO small status line rides between the eyebrow and the
        // serif headline — the phase title(name:) feeds the header's
        // MixedTitle serif headline, not a StatusLine here; no Spacer —
        // it rides the board's VStack directly.
        HStack(alignment: .center, spacing: 8) {
            Bloom(size: 17, open: true)
            Text("花屋")
                .font(.custom("HiraMinProN-W3", fixedSize: 12.5 * Studio.textScale))
                .foregroundStyle(Studio.accent)
            CapsLabel(text: "File Florist", color: Studio.muted)
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
    }
}

/// The one-line status under the brand: what the folder is doing.
/// Evidence: StatusLine (file-mate of TopBar in 3174B0A1…) — a Text line
/// swapped by TopBar.Phase via .id(Phase) with .transition(.identity).
struct StatusLine: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.custom("HiraginoSans-W5", fixedSize: 11.5 * Studio.textScale))
            .foregroundStyle(Studio.muted)
    }
}
