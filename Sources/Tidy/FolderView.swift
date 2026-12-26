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
    }

    /// The branch's sway key: which gust is blowing (the clock ticks this).
    private var swaying: Int { 0 }

    /// What the folder is doing right now, over the pond.
    private var header: some View {
        let name = folder.lastPathComponent
        let state = _model.states[folder]
        let title: String
        let detail: String
        if state == nil {
            title = "Your %@ folder, ready to sort"
            detail = ""
        } else if state?.scanning == true {
            title = "Reading your %@ folder"
            detail = "Looking through the folder…"
        } else if let state, !state.proposals.isEmpty {
            title = "Sorting your %@ folder"
            detail = "Arranging into folders…"
        } else if let state, state.done > 0 {
            title = "Your %@ folder is sorted"
            detail = ""
        } else {
            title = "Your %@ folder is in order"
            detail = ""
        }
        return VStack(spacing: 6) {
            Text(String(format: title, name))
                .font(.custom("HiraMinProN-W6", fixedSize: 24 * Studio.textScale))
                .foregroundStyle(Studio.ink)
            if !detail.isEmpty {
                Text(detail)
                    .font(.custom("HiraginoSans-W5", fixedSize: 12 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
        }
        .padding(.top, 18)
        .frame(maxWidth: .infinity)
    }

    /// Evidence (0x10011557c notices): icon "exclamationmark.triangle.fill",
    /// the five Apple Intelligence status lines.
    private var notices: some View {
        Group {
            switch _model.aiStatus {
            case .preparing:
                notice("Apple Intelligence hasn’t finished downloading its model on this Mac. Until it does, File Florist names files with basic rules.")
            case .ready:
                notice("Apple Intelligence is naming your files on this Mac.")
            case .notSupported:
                notice("This Mac can’t run Apple Intelligence. File Florist names your files with its own rules instead.")
            case .unavailable:
                notice("Apple Intelligence isn’t available right now. File Florist uses its own rules until it is.")
            case .notEnabled:
                notice("Turn on Apple Intelligence in System Settings for smarter names. Until then File Florist uses basic rules.")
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
        }
        .padding(12)
    }

    /// The pond's cards (first pass: the pending files as a stack).
    private var cards: some View {
        let state = _model.states[folder]
        let pending = state?.pending ?? []
        return ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(pending, id: \.self) { url in
                    CardView(url: url)
                }
            }
            .padding(24)
        }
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
