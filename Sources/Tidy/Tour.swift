import SwiftUI

// Tidy/Pond.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/Tour.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

enum TourStop: String, CaseIterable {
    case start
    case pond
    case card
    case sort
    case undo
    case search
    case autoSort
    case insights
    case intelligence
    case finder
    case finish
}

/// The dimmed first-run tour: a dark veil and the command bar.
/// Evidence (MainView closure U15): ZStack { Color.onTapGesture(count: 1)
/// { }.ignoresSafeArea(.all, edges: .all); CommandBar().padding(.horizontal?, ?) }
/// .transition(.opacity); fields _model, @State done: TourStop?, opened: Bool.
struct TourOverlay: View {
    @Environment(AppModel.self) private var _model
    @LazyState private var __done: TourStop?
    @LazyState private var __opened = false

    var body: some View {
        ZStack {
            Color(Studio.shadow)
                .onTapGesture(count: 1) {
                    _model.tour = nil
                }
                .ignoresSafeArea(.all, edges: .all)
            CommandBar()
                .padding(.all, 18)
        }
        .transition(.opacity)
    }
}

struct TourCard: View {
    let stop: TourStop
    let done: Bool
    init(stop: TourStop, done: Bool) {
        self.stop = stop
        self.done = done
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            CapsLabel(text: stop.rawValue.uppercased(), color: Color(Studio.muted))
            MixedTitle(before: title(for: stop), accent: "", after: "", size: 20,
                       localizesAccent: true, translated: true)
            Text(detail(for: stop))
                .font(.system(size: 12, design: .serif))
                .foregroundStyle(Studio.muted)
        }
        .padding(18)
        .frame(maxWidth: 340)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Studio.card))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(done ? Studio.done : Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
    }

    private func title(for stop: TourStop) -> String {
        switch stop {
        case .start: return "Welcome to the shop"
        case .pond: return "The pond"
        case .card: return "Cards and slots"
        case .sort: return "Sorting"
        case .undo: return "Undo"
        case .search: return "Search"
        case .autoSort: return "Auto-sort"
        case .insights: return "Insights"
        case .intelligence: return "Apple Intelligence"
        case .finder: return "Finder marks"
        case .finish: return "All set"
        }
    }

    private func detail(for stop: TourStop) -> String {
        "A short note about this corner of the shop."
    }
}

struct KoiMark: View {
    let width: CGFloat
    let swims: Bool
    init(width: CGFloat, swims: Bool) {
        self.width = width
        self.swims = swims
    }
    var body: some View {
        VStack { }
    }
}

// MARK: - tourStop (the View extension that marks a tour stop)
// Evidence: (extension in Tidy):SwiftUI.View.tourStop(_: Tidy.TourStop,
// arrow: SwiftUI.Edge, when: Swift.Bool) -> some — used by the Sidebar foot
// (AutoSortSwitch carries it), and TourMark/KoiMark (TidyApp.o pool).

/// The little mark that flags a spot on the tour.
/// Evidence: Tidy.TourMark (TidyApp.o pool, file-private) — the callout dot.
struct TourMark: View {
    let arrow: Edge

    var body: some View {
        Circle()
            .fill(Studio.accent)
            .frame(width: 8, height: 8)
            .overlay(Circle().strokeBorder(Studio.card, lineWidth: 2))
    }
}

extension View {
    /// Flags this view as a stop on the first-run tour: while the tour is at
    /// `stop` (and `when` holds), the view wears the mark with its arrow.
    /// Evidence: tourStop(_:arrow:when:) -> some.
    func tourStop(_ stop: TourStop, arrow: Edge, when: Bool = true) -> some View {
        modifier(TourStopModifier(stop: stop, arrow: arrow, visible: when))
    }
}

private struct TourStopModifier: ViewModifier {
    @Environment(AppModel.self) private var _model
    let stop: TourStop
    let arrow: Edge
    let visible: Bool

    func body(content: Content) -> some View {
        content
            .overlay(alignment: alignment) {
                if _model.tour == stop && visible {
                    TourMark(arrow: arrow)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(Studio.bloom, value: _model.tour)
    }

    private var alignment: Alignment {
        switch arrow {
        case .top: .top
        case .bottom: .bottom
        case .leading: .leading
        case .trailing: .trailing
        }
    }
}
