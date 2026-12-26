import SwiftUI

// Tidy/Tour.swift — reconstructed from binary reflection metadata + disassembly.
// Evidence: __swift5_fieldmd, demangled symbols, and the disassembly of
// TourStop.title/text getters (0x1003096b8 / 0x100309828), TourCard.task
// (0x10030df58), TourOverlay.body (0x100310a40), folderState (0x100312ccc),
// card (0x100313394), finish (0x100313fac) and the __cstring block
// 0x1006ce0a0–0x1006cea80 ("Tidy/Tour.swift" region).

// MARK: - The stop

/// One stop on the one-minute lesson.
/// Evidence: 11 fieldmd cases in this order; `TourStopO8rawValueACSgSi_tcfC`
//  (init?(rawValue: Int) — an Int rawValue for the _tour defaults key).
enum TourStop: Int, CaseIterable {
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

    /// The stop's headline. Evidence: the title getter's jump table —
    /// large strings in __cstring plus one Swift small-string ("You're all set"
    /// packed as x0/x1 immediates 0x6120_6572_2775_6f59 / 0xee00_7465_7320_6c6c,
    /// count 0xee & 0xf = 14).
    var title: String {
        switch self {
        case .start: return "A one-minute lesson"
        case .pond: return "Files land in the pond"
        case .card: return "See what changes"
        case .sort: return "Nothing moves until you say"
        case .undo: return "Everything can be taken back"
        case .search: return "Find a file by what it is"
        case .autoSort: return "Or let it run by itself"
        case .insights: return "What your files say"
        case .intelligence: return "Smarter names with Apple Intelligence"
        case .finder: return "Rename from Finder"
        case .finish: return "You're all set"
        }
    }

    /// The stop's paragraph. Evidence: the text getter's jump table —
    /// every string address and count verified byte-for-byte from __cstring.
    var text: String {
        switch self {
        case .start:
            return "I'll make a practice folder of ten messy files in your home folder (an invoice called “invoice (3).pdf”, a screenshot, a scanned lease, a duplicate), so you can try everything without touching yours."
        case .pond:
            return "Each file is read on this Mac: the words in a PDF, what a photo shows. On the right are the folders they'll go into."
        case .card:
            return "Each card is a folder. Open one to see every file's new name beside its old one, and change any you like."
        case .sort:
            return "Happy with the plan? One press and every file goes to its folder."
        case .undo:
            return "Changed your mind? Every file goes back where it was, under its old name."
        case .search:
            return "You don't need a file's name. Click the search field at the top of the sidebar and type “coffee receipt”."
        case .autoSort:
            return "Turn this on and new downloads and screenshots are sorted as they arrive, even with the window closed. Try it: a new receipt will land in the practice folder."
        case .insights:
            return "Insights picks what's useful from your own files: bills due, trips, subjects, memories. Today and History show everything File Florist did."
        case .intelligence:
            return "Apple Intelligence reads each file on this Mac and helps name it. It's off, so File Florist names files by its own rules for now and leaves more of them for you to check."
        case .finder:
            return "Right-click files in Finder and choose Rename with File Florist: they're renamed where they are, and the notch says what changed. macOS has you switch this on yourself, once."
        case .finish:
            return "This lesson is under Help › Take the Tour whenever you want it again."
        }
    }
}

// MARK: - The card

/// The lesson card: headline, paragraph, numbered steps and the buttons.
/// Evidence: fieldmd (stop, done, _model) + body mangle
/// TupleView<HStack<TupleView<(KoiMark.frame, CapsLabel, Spacer,
/// Button<Text>.plain)>?>, FinderSteps?.padding, NumberedSteps?, buttons>.
struct TourCard: View {
    let stop: TourStop
    let done: Bool
    @Environment(AppModel.self) private var _model

    /// The little task button in the header row — what this stop asks for.
    /// Evidence: the task getter 0x10030df58 — jump-table + csel network over
    /// the stop byte; "Press Sort"/"Press Undo" are Swift small-strings
    /// (0x6f53_2073_7365_7250 + 0x7472, count 10; 0x6e55_2073_7365_7250 +
    /// 0x6f64, count 10); autoSort re-reads AppModel's flag (byte at +0x3a —
    /// settings.automatic) and swaps in "Watch the receipt being sorted".
    private var task: String? {
        switch stop {
        case .start, .insights, .finish: return nil
        case .pond: return "Watch them being read"
        case .card: return "Open a card, then close it"
        case .sort: return "Press Sort"
        case .undo: return "Press Undo"
        case .search: return "Search for something"
        case .autoSort:
            return _model.wrappedValue.settings.automatic
                ? "Watch the receipt being sorted" : "Turn on Auto-sort"
        case .intelligence: return "Turn on Apple Intelligence"
        case .finder: return "Turn on Rename in Finder"
        }
    }

    /// What this stop tells the student to do, step by step.
    /// Evidence: NumberedSteps(steps: [String]) in the body mangle; the
    /// instruction strings at 0x1006c9ad0–0x1006c9b90 (intelligence) and
    /// 0x1006c9d00–0x1006c9d70 (finder).
    private var steps: [String] {
        switch stop {
        case .intelligence:
            return [
                "Press Turn On…, and System Settings opens Apple Intelligence & Siri.",
                "Switch on Apple Intelligence. Its model then downloads: that takes a while, and needs several gigabytes free.",
                "No switch? Set your Mac and Siri to the same language, one Apple Intelligence supports.",
            ]
        default: return []
        }
    }

    /// The label over the card. Evidence: the LocalizationValue interpolation
    /// at 0x10030d8f0 — literalCapacity 14, interpolationCount 2,
    /// appendLiteral("Lesson · ") (small-string 0xc220_6e6f_7373_654c +
    /// 0xaa00_20b7, count 10), appendInterpolation(index + 1) with "%lld",
    /// appendLiteral(" of ") (0x2066_6f20, count 4),
    /// appendInterpolation(tourStops.count) with "%lld" — uppercased by
    /// CapsLabel into "LESSON · 1 OF 10".
    private var lessonLabel: String {
        let stops = _model.wrappedValue.tourStops
        if let index = stops.firstIndex(of: stop) {
            return "Lesson · \(index + 1) of \(stops.count)"
        }
        return "Lesson · \(TourStop.allCases.count) of \(TourStop.allCases.count)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The header row: the koi, the lesson label, and the task.
            // Evidence: HStack<TupleView<(KoiMark.frame(width:height:alignment:),
            // CapsLabel, Spacer, Button<Text>.buttonStyle(Plain).font.
            // foregroundStyle)?>.fixedSize(horizontal:vertical:)>.
            HStack {
                KoiMark(width: 28, swims: true)
                    .frame(width: 28, height: 28, alignment: .center)
                CapsLabel(text: lessonLabel, color: Color(Studio.muted))
                Spacer(minLength: 8)
                if let task {
                    Button(task) { act(stop) }
                        .buttonStyle(.plain)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color(Studio.accent))
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            // The headline and paragraph.
            MixedTitle(before: stop.title, accent: "", after: "", size: 20,
                       localizesAccent: true, translated: true)
            Text(stop.text)
                .font(.system(size: 12, design: .serif))
                .foregroundStyle(Studio.muted)

            // The numbered steps, where the stop has them.
            if stop == .finder {
                FinderSteps()
                    .padding(.vertical, 2)
            } else if !steps.isEmpty {
                NumberedSteps(steps: steps)
            }

            buttons
        }
    }

    /// The bottom buttons. Evidence: the buttons mangle —
    /// _ConditionalContent with Button<Text>.buttonStyle(PillButtonStyle)
    /// and Button<HStack<(DottedRing, Bloom)>>; "Make Practice Files" at
    /// 0x1006ce2a0 (start), "Keep It and Finish" 0x1006ce260 and
    /// "Remove Practice Folder" 0x1006ce280 (finish).
    private var buttons: some View {
        HStack {
            switch stop {
            case .start:
                Button("Make Practice Files") { _model.wrappedValue.startPractice() }
                    .buttonStyle(PillButtonStyle(prominent: true))
            case .finish:
                Button("Keep It and Finish") { _model.wrappedValue.finishLesson(keep: true) }
                    .buttonStyle(PillButtonStyle(prominent: true))
                Spacer()
                Button("Remove Practice Folder") { _model.wrappedValue.finishLesson(keep: false) }
                    .buttonStyle(PillButtonStyle())
            default:
                EmptyView()
            }
            Spacer()
        }
    }

    /// What the task button does, per stop.
    private func act(_ stop: TourStop) {
        let model = _model.wrappedValue
        switch stop {
        case .start: model.startPractice()
        case .pond: model.moveTour(by: 1)
        case .card: model.moveTour(by: 1)
        case .sort: Task { await model.sortPractice() }
        case .undo: model.undoPractice()
        case .search: model.moveTour(by: 1)
        case .autoSort:
            if model.settings.automatic {
                Task { await model.watchReceiptArrive() }
            } else {
                model.setAutoSort(true)
                Task { await model.watchReceiptArrive() }
            }
        case .intelligence: model.moveTour(by: 1)
        case .finder: model.moveTour(by: 1)
        case .insights, .finish: break
        }
    }
}

// MARK: - Numbered steps

/// The numbered instruction list on the card.
/// Evidence: NumberedSteps(steps: [String]) in the TourCard body mangle.
struct NumberedSteps: View {
    let steps: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: "\(index + 1).")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Studio.accent)
                        .frame(width: 18, alignment: .leading)
                    Text(step)
                        .font(.system(size: 11))
                        .foregroundStyle(Studio.muted)
                }
            }
        }
    }
}

/// The Finder steps: how to switch the Finder extension on.
/// Evidence: FinderSteps in the TourCard body mangle (the finder stop's
/// content, padded); the three instruction strings 0x1006c9d00/30/70.
struct FinderSteps: View {
    var body: some View {
        NumberedSteps(steps: [
            "Press Turn On…, and System Settings opens.",
            "Under Extensions, click ⓘ beside File Florist.",
            "Switch on its Finder extension, then open a new Finder window.",
        ])
    }
}

// MARK: - The overlay

/// The first-run lesson over everything: a dim veil and the card.
/// Evidence: fieldmd (_model, __done: LazyState<TourStop?>,
/// __opened: LazyState<Bool>) — reconstructed as @State (LazyState is a
/// NO-GO on the CI Xcode; the original's toolchain had it) — plus the body
/// mangle: ZStack<_ConditionalContent<TupleView<(Color.ignoresSafeArea
/// +transition(.opacity), card().transition.id(TourStop))>,
/// VStack<TupleView<(Spacer, card)>>>>.animation; the disassembly of
/// body (0x100310a40) shows the branch reads folderState?.proposals
/// (offset 0x10 of FolderState, the non-empty test).
struct TourOverlay: View {
    @Environment(AppModel.self) private var _model
    @State private var __done: TourStop?
    @State private var __opened = false

    /// The practice folder's state while the lesson runs.
    /// Evidence: folderState getter 0x100312ccc — reads an AppModel keypath
    /// and a dictionary subscript, returning FolderState?.
    private var folderState: FolderState? {
        _model.wrappedValue.states[PracticeFiles.folder(for: _model.wrappedValue.profile)]
    }

    var body: some View {
        ZStack {
            if let folderState, !folderState.proposals.isEmpty {
                Color(Studio.shadow)
                    .ignoresSafeArea(.all, edges: .all)
                    .transition(.opacity)
                card(_model.wrappedValue.tour ?? .start, width: 960, padding: 24)
                    .transition(.opacity)
                    .id(_model.wrappedValue.tour)
            } else {
                VStack {
                    Spacer()
                    card(_model.wrappedValue.tour ?? .start, width: 960, padding: 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(Studio.bloom, value: _model.wrappedValue.tour)
        .task(id: _model.wrappedValue.tour) {
            // "View.task @ Tidy/Tour.swift:" — the lesson's own task drives
            // the steps that tick themselves (the model download tick).
            await _model.wrappedValue.tickLesson(stop: _model.wrappedValue.tour)
        }
    }

    /// The card itself, framed and backed.
    /// Evidence: card(_:TourStop, width: CGFloat, padding: CGFloat) at
    /// 0x100313394; called from the body closure with d0 = 0x4080E00000000000
    /// = 960 and d1 = 24.0. The card chain: TourCard.padding.padding.frame.
    /// background(RoundedRectangle.fill.shadow).overlay(strokeBorder).
    private func card(_ stop: TourStop, width: CGFloat, padding: CGFloat) -> some View {
        TourCard(stop: stop, done: __done == stop)
            .padding(padding)
            .frame(maxWidth: width, alignment: .center)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Studio.card)
                    .shadow(color: Color(Studio.shadow).opacity(0.35), radius: 18, y: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Studio.cardBorder, lineWidth: 1)
            )
    }

    /// Finishes a stop: marks it done, waits, then moves on.
    /// Evidence: finish(_: TourStop, after: Double) at 0x100313fac — builds a
    /// Task with the delay and the dismissal (the after-sleep-then-advance).
    private func finish(_ stop: TourStop, after: Double) {
        __done = stop
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(after))
            if _model.wrappedValue.tour == stop {
                _model.wrappedValue.moveTour(by: 1)
            }
        }
    }
}

// MARK: - The koi mark

/// The little koi on the card's header. Evidence: fieldmd — width: CGFloat,
/// swims: Bool, _scheme: Environment<ColorScheme>, _reduceMotion,
/// _animationsOff: Environment<Bool>, __bob: LazyState<Bool> (the bob
/// animation's toggle; reconstructed as @State).
struct KoiMark: View {
    let width: CGFloat
    let swims: Bool
    @Environment(\.colorScheme) private var _scheme
    @Environment(\.accessibilityReduceMotion) private var _reduceMotion
    @Environment(\.animationsOff) private var _animationsOff
    @State private var __bob = false

    var body: some View {
        ZStack {
            // The ripple the koi leaves on the pond.
            Circle()
                .strokeBorder(Studio.accent.opacity(0.35), lineWidth: width / 32)
                .frame(width: width, height: width)
            // The koi itself, a simple fish: body + tail.
            HStack(spacing: 0) {
                Image(systemName: "leaf.fill")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: width * 0.62, height: width * 0.34)
                    .rotationEffect(.degrees(-24))
                    .foregroundStyle(Studio.accent)
                Triangle()
                    .fill(Studio.accent.opacity(0.8))
                    .frame(width: width * 0.22, height: width * 0.3)
                    .rotationEffect(.degrees(-8))
            }
            .offset(y: __bob ? -width / 16 : width / 16)
            .animation(_reduceMotion || _animationsOff ? nil : Studio.settle,
                       value: __bob)
        }
        .frame(width: width, height: width)
        .task(id: swims) {
            while swims && !_reduceMotion {
                __bob.toggle()
                try? await Task.sleep(for: .seconds(1.4))
            }
        }
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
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
                if _model.wrappedValue.tour == stop && visible {
                    TourMark(arrow: arrow)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(Studio.bloom, value: _model.wrappedValue.tour)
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
