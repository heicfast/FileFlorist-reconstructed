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
    @State private var scrollPosition: Int?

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
        StudioCanvas()
        GeometryReader { _ in
            SakuraBranch(sway: swaying)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea(.all, edges: .all)
            DriftingPetals()
        }
        TopBar(phase: 0, title: { name in
            // Evidence (cstring cluster 0x1006c7950-0x1006c79d0): the five
            // folder states the top bar's status line cycles through.
            let state = _model.states[folder]
            if state == nil { return String(format: "Your %@ folder, ready to sort", name) }
            if state?.scanning == true { return String(format: "Reading your %@ folder", name) }
            if let state, !state.proposals.isEmpty { return String(format: "Sorting your %@ folder", name) }
            if let state, state.done > 0 { return String(format: "Your %@ folder is sorted", name) }
            return String(format: "Your %@ folder is in order", name)
        }, folderName: folder.lastPathComponent, action: nil)
            .ignoresSafeArea(edges: .top)
        header
            .ignoresSafeArea(edges: .top)
        notices
            .ignoresSafeArea(edges: .top)
        GeometryReader { _ in
            cards
                .environment(\.textSize, _model.textSize)
        }
        FlightLayer(deck: _model.deck(for: folder))
        // The petal spill over the pond when files fly to their folders.
        // Evidence: PetalShower(trigger:style:count:) with Style.spill —
        // "shower"/"burst"/"spill" raw values from fieldmd.
        PetalShower(trigger: _model.states[folder]?.done ?? 0, style: .spill, count: 36)
        footer
            .ignoresSafeArea(edges: .bottom)
            .toolbar {
                // The folder page's own toolbar item — the read toggle.
                // Evidence (closure #4 in FolderView.body, mangled
                // ToolbarItem<(), Button<ModifiedContent<Label<Text,Image>,
                // _EnvironmentKeyWritingModifier<ContentTransition>>>
                // .help(...).keyboardShortcut(_:modifiers:)> at 0x1001168cc):
                // the disassembled label closure builds "Read Again" /
                // "Stop" (small-strings 0x100117058/0x10011702c) with
                // systemImage "arrow.clockwise" / "stop.fill" (0x100117074/
                // 0x10011703c); the help strings are the cstrings at
                // 0x1006c7150 "Read the folder again" / 0x1006c7170 "Stop
                // reading files"; the action calls AppModel.scan(_:onlyNew:
                // changed:) (0x10001c018) or stopScanning(_:) (0x10002b020).
                // Driven-run pixel ground truth: the second toolbar glyph
                // is the clockwise arc arrow, icon-only in the unified pill.
                ToolbarItem {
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
    }

    /// The branch's sway key: which gust is blowing (the clock ticks this).
    private var swaying: Int { 0 }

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
        let title: String
        let detail: String
        if state == nil {
            title = String(format: "Your %@ folder, ready to sort", name)
            detail = "New files that land here fly into the pond, and the folders they'll go into appear beside it."
        } else if state?.scanning == true {
            title = String(format: "Reading your %@ folder", name)
            detail = "Looking through the folder…"
        } else if let state, !state.proposals.isEmpty {
            title = String(format: "Sorting your %@ folder", name)
            detail = "Arranging into folders…"
        } else if let state, state.done > 0 {
            title = String(format: "Your %@ folder is sorted", name)
            detail = "Every file here has a place now."
        } else {
            title = String(format: "Your %@ folder is in order", name)
            detail = ""
        }
        // Evidence (VLM zoom on the stage-08 original): the folder name is
        // the accent word in the headline ("Your Downloads folder is in
        // order" with "Downloads" in gold) — a MixedTitle split around it.
        let split = title.split(separator: name, maxSplits: 1, omittingEmptySubsequences: false)
        let before = String(split.first ?? "")
        let after = split.count > 1 ? name + String(split.last!) : ""
        return VStack(spacing: 6) {
            if split.count > 1 {
                MixedTitle(before: before, accent: name,
                           after: String(split.last ?? ""), size: 24,
                           localizesAccent: true, translated: false)
            } else {
                Text(title)
                    .font(.custom("HiraMinProN-W6", fixedSize: 24 * Studio.textScale))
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
        .padding(.top, 18)
        .frame(maxWidth: .infinity)
    }

    /// Evidence (0x10011557c notices getter + cstrings 0x1006c71b0-0x1006c7390):
    /// icon "exclamationmark.triangle.fill", the five Apple Intelligence
    /// status lines, and the "apple.intelligence" defaults key. The stage-08
    /// driven screenshot shows the banner as a rounded card with a close ×.
    @State private var noticeDismissed = false

    private var notices: some View {
        Group {
            if !noticeDismissed {
                switch _model.aiStatus {
                case .preparing:
                    notice("Apple Intelligence hasn’t finished downloading its model on this Mac. Until it does, File Florist names files with basic rules.")
                case .ready:
                    notice("Apple Intelligence is naming your files on this Mac.")
                case .notSupported:
                    notice("This Mac can’t run Apple Intelligence, so File Florist names files with basic rules.")
                case .unavailable:
                    notice("Apple Intelligence isn’t available right now, so File Florist uses basic rules.")
                case .notEnabled:
                    notice("Turn on Apple Intelligence in System Settings for smarter names. Until then File Florist uses basic rules.")
                }
            }
        }
    }

    private func notice(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Studio.accent)
            Text(text)
                .font(.custom("HiraginoSans-W5", fixedSize: 11 * Studio.textScale))
                .foregroundStyle(Studio.muted)
            Spacer(minLength: 4)
            Button {
                noticeDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
            .buttonStyle(.plain)
            .help("Dismiss")
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Studio.card))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Studio.cardBorder, lineWidth: 1))
        .padding(.horizontal, 24)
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
        }
        .accessibilityElement(children: .contain)
        .animation(Studio.gentle, value: floating)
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
/// Evidence (mangle at 0x10011a348, file-private in FolderView.swift's
/// 3174B0A1… hash): body = TupleView<(VStack<(HStack<(Bloom,
/// Text.a11y, CapsLabel)>, StatusLine.transition(.identity).id(Phase)
/// .padding)>.padding, Spacer, Optional<transition{Button.help
/// .buttonStyle(PillButtonStyle)}> = action?)>. The brand row renders
/// Bloom + "花屋" + CapsLabel("FILE FLORIST") — the driven run's stage-08
/// screenshot shows the gold flower, the Japanese house name, and the
/// letter-spaced caps (the "blossom" image asset + system-dark variant in
/// Assets.car supply the mark; drawn here with the vector Bloom until the
/// asset extraction lands).
struct TopBar: View {
    @Environment(AppModel.self) private var _model
    let phase: Int
    let title: (String) -> String
    /// The folder name the status line is about (TopBar itself is
    /// folder-agnostic; the caller's title closure captures the folder).
    var folderName: String = ""
    let action: (text: LocalizedStringKey, help: LocalizedStringKey, run: () -> Void)?

    enum Phase: Equatable {
        case quiet
        case working
        case done
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Bloom(size: 18, open: true)
                    Text("花屋")
                        .font(.custom("HiraMinProN-W6", fixedSize: 15 * Studio.textScale))
                        .foregroundStyle(Studio.accent)
                    CapsLabel(text: "File Florist", color: Studio.muted)
                }
                StatusLine(text: title(folderName))
                    .transition(.identity)
                    .id(phase)
                    .padding(.horizontal, 24)
            }
            .padding(.top, 18)
            Spacer()
            if let action {
                Button {
                    action.run()
                } label: {
                    Text(action.text)
                }
                .buttonStyle(PillButtonStyle())
                .help(action.help)
                .padding(.bottom, 12)
            }
        }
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
