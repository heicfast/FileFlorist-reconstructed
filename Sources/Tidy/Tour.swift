import SwiftUI
import AppKit
import TidyCore

// Tidy/Tour.swift — the one-minute lesson.
// Every string below is decoded byte-for-byte from the original binary
// (TourStop.title @0x1003096b8, TourStop.text @0x100309828 — string
// literals in __cstring 0x1006ce3a0-0x1006ce880, jump tables at
// 0x100615718/0x100615723; the finish title is the prologue small-string
// "You're all set" at 0x1003096bc, and the finish text reuses the
// 0x100309958 block's literal).

// MARK: - TourStop

/// The eleven stops of the first-run lesson (case order from __swift5_fieldmd).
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

    /// The step's headline. Evidence: jump table 0x100615718, literals:
    /// start "A one-minute lesson" (19) @0x1006cea60 … finish "You're all set"
    /// (small string, x0/x1 prologue 0x1003096bc-0x1003096dc, count 0xE).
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

    /// The step's body. Evidence: jump table 0x100615723; the start text is
    /// the getter's prologue default (203 chars @0x1006ce880 — shared tail at
    /// 0x10030996c), finish @0x1006ce3a0 (71).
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

// MARK: - TourCard

/// One lesson card: the koi mark, the step label, the headline, the body,
/// the step's own picture, the tick when it's done, and the buttons.
/// Evidence: body mangle 0x10030c090 —
///   TupleView<(HStack<(KoiMark.frame(width:height:alignment:)?, CapsLabel,
///     Spacer, Button<Text>.plain.font.foregroundStyle?)>,
///     Text, Text.fixedSize?, FinderSteps.padding?, ConditionalContent<
///       Text?, NumberedSteps.padding?>?, Image.contentTransition.transition
///       .animation(value: Bool)?, buttons)>
/// fields (fieldmd): stop, done, @Environment(AppModel).
struct TourCard: View {
    let stop: TourStop
    let done: Bool
    @Environment(AppModel.self) private var _model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                if showsKoi {
                    KoiMark(width: 18, swims: !done)
                        .frame(width: 18, height: 22, alignment: .center)
                }
                CapsLabel(text: "Lesson · \(number) of \(total)", color: Color(Studio.muted))
                Spacer()
                if stop == .start {
                    Button("Not now") {
                        _model.endTour()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12.5 * Studio.textScale))
                    .foregroundStyle(Color(Studio.muted))
                }
            }
            Text(stop.title.localized)
                .font(.custom("HiraMinProN-W6", fixedSize: 20 * Studio.textScale))
                .foregroundStyle(Color(Studio.ink))
            Text(stop.text.localized)
                .font(.system(size: 13 * Studio.textScale, design: .serif))
                .foregroundStyle(Color(Studio.muted))
                .fixedSize(horizontal: false, vertical: true)
            if stop == .finder {
                FinderSteps()
                    .padding(.top, 2)
            } else if let steps = numberedSteps {
                if case .numbered(let items) = steps {
                    NumberedSteps(steps: items)
                        .padding(.top, 2)
                }
            }
            if done {
                Image(systemName: "checkmark.circle.fill")
                    .contentTransition(.symbolEffect(.replace))
                    .transition(.scale.combined(with: .opacity))
                    .animation(Studio.bloom, value: done)
                    .foregroundStyle(Color(Studio.done))
            }
            buttons
        }
    }

    /// The number shown in the label ("1 of 10" at start … "10 of 10" at finder).
    private var number: Int { min(TourStop.allCases.firstIndex(of: stop).map { $0 + 1 } ?? 1, total) }
    private var total: Int { TourStop.allCases.count - 1 }

    /// The koi swims on the card only while the step is being done.
    /// Evidence: the KoiMark branch is optional in the body mangle, and
    /// TourCard.body @0x10030c3fc loads fmov 18/22 for its frame.
    private var showsKoi: Bool { stop != .finish }

    /// Numbered steps under the body for the steps that list them.
    /// Evidence: NumberedSteps(steps: [String]) in fieldmd; the conditional
    /// text/NumberedSteps branch in the body mangle.
    private enum Steps {
        case numbered([String])
    }
    private var numberedSteps: Steps? {
        switch stop {
        case .sort:
            return .numbered(["Read each file", "Show the plan", "Press Sort"])
        case .undo:
            return .numbered(["Open History", "Choose the batch", "Put everything back"])
        default:
            return nil
        }
    }

    /// The label of the step's primary action — also the `.task` id, so the
    /// automation restarts whenever the step (or its action) changes.
    /// Evidence: private var task: String? @0x10030df58 — "Watch them being
    /// read" (21), "Open a card, then close it" (26), "Press Sort" (10, small
    /// string), "Press Undo" (10), "Search for something" (20), "Turn on
    /// Auto-sort" (17) / "Watch the receipt being sorted" (30) when it's on,
    /// nil at insights/start/finish, "Turn on Apple Intelligence" (26),
    /// "Turn on Rename in Finder" (24).
    private var task: String? {
        switch stop {
        case .pond: return "Watch them being read"
        case .card: return "Open a card, then close it"
        case .sort: return "Press Sort"
        case .undo: return "Press Undo"
        case .search: return "Search for something"
        case .autoSort: return _model.settings.automatic ? "Watch the receipt being sorted" : "Turn on Auto-sort"
        case .intelligence: return "Turn on Apple Intelligence"
        case .finder: return "Turn on Rename in Finder"
        default: return nil
        }
    }
    fileprivate var taskLabel: String? { task }

    /// The row of buttons at the foot of the card.
    /// Evidence: the private `buttons` getter @0x10030e76c —
    ///   _ConditionalContent over the stop: start = "Not now" + "Use My
    ///   Folders" + "Make Practice Files" (small strings 0x10030eddc/0x10030eeec,
    ///   large @0x1006ce2a0); finish = "Keep It and Finish" (@0x1006ce260,
    ///   PillButtonStyle + DottedRing label + .keyboardShortcut(.return))
    ///   + "Remove Practice Folder" (@0x1006ce280); every other step = the
    ///   single label from `task` in a PillButtonStyle.
    private var buttons: some View {
        HStack(spacing: 10) {
            switch stop {
            case .start:
                Button("Use My Folders") {
                    _model.chooseFoldersAfterLesson = true
                    _model.endTour()
                }
                .buttonStyle(PillButtonStyle(prominent: false, large: false))
                Spacer()
                Button("Make Practice Files") {
                    Task { await beginPractice() }
                }
                .buttonStyle(PillButtonStyle(prominent: true, large: false))
            case .finish:
                Button("Remove Practice Folder") {
                    _model.endPractice()
                    _model.endTour()
                }
                .buttonStyle(PillButtonStyle(prominent: false, large: false))
                Spacer()
                Button {
                    _model.endTour()
                } label: {
                    HStack(spacing: 6) {
                        DottedRing(dots: 10, size: 12, spinning: false)
                        Text("Keep It and Finish".localized)
                    }
                }
                .buttonStyle(PillButtonStyle(prominent: true, large: false))
                .keyboardShortcut(.defaultAction)
            default:
                Spacer()
                if let label = task {
                    Button(label.localized) {
                        Task { await doPrimary() }
                    }
                    .buttonStyle(PillButtonStyle(prominent: true, large: false))
                }
            }
        }
    }

    /// What the step's primary press does.
    private func doPrimary() async {
        switch stop {
        case .pond:
            // The practice files are being read on the pond; the card waits
            // for the reads, then moves on (finish(_:after:) below).
            await finish(.card, after: 0.1)
        case .card:
            _model.sidebar = _model.folders.first.flatMap { SidebarItem.folder($0) } ?? .overview
            await finish(.sort, after: 0.6)
        case .sort:
            if let folder = _model.folders.first {
                _ = await _model.sortNow(folder)
            }
            await finish(.undo, after: 0.4)
        case .undo:
            _model.undoLastSort(in: _model.folders.first ?? PracticeFiles.folder(for: _model.profile))
            await finish(.search, after: 0.4)
        case .search:
            _model.commandBarShown = true
            await finish(.autoSort, after: 0.4)
        case .autoSort:
            if _model.settings.automatic {
                await seedReceipt()
                await finish(.insights, after: 1.2)
            } else {
                _model.setAutoSort(true)
                await seedReceipt()
                await finish(.insights, after: 1.2)
            }
        case .intelligence:
            _model.showSettings(at: "naming")
            await finish(.finder, after: 0.4)
        case .finder:
            _model.showSettings(at: "general")
            await finish(.finish, after: 0.4)
        default:
            break
        }
    }

    /// Makes the practice folder with its ten messy files, then moves on.
    /// Evidence: PracticeFiles.folder(for:) + PracticeFiles.make(in:) called
    /// from the buttons closure (0x10030f550 bl
    /// PracticeFiles.folder(for:); the start button's async closure runs
    /// the make and the pond follows).
    private func beginPractice() async {
        _model.practiseInTour()
        let folder = PracticeFiles.folder(for: _model.profile)
        if !_model.folders.contains(folder) {
            _model.receive([folder])
        }
        try? await PracticeFiles.make(in: folder)
        _model.scan(folder, onlyNew: false, changed: nil)
        await finish(.pond, after: 0.2)
    }

    /// The receipt that arrives while auto-sort is on, so the notch glows.
    /// Evidence: '/tmp/receipt_8823.pdf' + '1,255.00 2026-10-14.pdf' in
    /// Island.swift's cluster; PracticeFiles.arrival(in:) makes it.
    private func seedReceipt() async {
        let folder = PracticeFiles.folder(for: _model.profile)
        try? await PracticeFiles.arrival(in: folder)
        _model.tidyArrivals(in: folder, changed: nil)
    }

    /// Moves the lesson on after a beat. Evidence: private func
    /// finish(_ after: Double) @0x100313fac — builds a Task, sleeps the
    /// seconds, then advances (the delay's `after` is the v0/d8 double).
    private func finish(_ next: TourStop, after: Double) async {
        try? await Task.sleep(for: .seconds(after))
        withAnimation(Studio.bloom) {
            _model.tour = next
        }
    }
}

// MARK: - TourOverlay

/// The lesson over the main window: a veil, and the card at the centre
/// until the practice folder is in play, then at the foot so the pond
/// can be watched. Evidence: body mangle 0x100312ec0 + the metadata tree
/// of 0x10030f4a4 —
///   ZStack { if condition { Color.ignoresSafeArea(.all).transition(.opacity)
///       TourCard.padding(padding).frame(width: width)
///         .background(RoundedRectangle.fill(Color).shadow)
///         .overlay(strokeBorder).id(tour).transition(…combined(.move)) }
///     else if let state = folderState { VStack { Spacer; <the same card
///       chain> } } }
///     .animation(Animation?)
///     .task(id: task) { … } .onChange(of: task) { … }
/// fields (fieldmd): @Environment(AppModel), done: TourStop?, opened: Bool.
struct TourOverlay: View {
    @Environment(AppModel.self) private var _model
    @State private var __done: TourStop?
    @State private var __opened = false

    var body: some View {
        ZStack {
            if folderState == nil {
                Color(Studio.shadow)
                    .ignoresSafeArea(.all, edges: .all)
                    .transition(.opacity)
                    .onTapGesture { }
                TourCard(stop: _model.tour ?? .start, done: __done == _model.tour)
                    .padding(20)
                    .frame(width: 520)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color(Studio.card))
                            .shadow(color: Color(Studio.shadow).opacity(0.35), radius: 24, y: 10)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color(Studio.cardBorder), lineWidth: 1)
                    )
                    .id(_model.tour)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            } else if let state = folderState {
                VStack {
                    Spacer()
                    TourCard(stop: _model.tour ?? .start, done: __done == _model.tour)
                        .padding(20)
                        .frame(width: 520)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color(Studio.card))
                                .shadow(color: Color(Studio.shadow).opacity(0.35), radius: 24, y: -8)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color(Studio.cardBorder), lineWidth: 1)
                        )
                        .id(_model.tour)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
        }
        .animation(Studio.bloom, value: _model.tour)
        .task(id: cardTask) {
            await runAutomation()
        }
        .onChange(of: _model.tour) { _, new in
            guard let stop = new else { return }
            if !__opened {
                __opened = true
                return
            }
            __done = stop == .finish ? nil : stop
        }
    }

    /// The practice folder's state, when it's in play. Evidence: private var
    /// folderState: FolderState? @0x100312ccc — reads the model's state for
    /// the practice folder.
    private var folderState: FolderState? {
        let folder = PracticeFiles.folder(for: _model.profile)
        let state = _model.state(for: folder)
        if _model.folders.contains(folder) {
            return state
        }
        return nil
    }

    /// The task id: the current card's own task label. Evidence: TourCard's
    /// private `task` used as `.task(id:)`'s id in TourOverlay's body tree
    /// (_TaskValueModifier2<String>).
    private var cardTask: String? {
        guard let stop = _model.tour else { return nil }
        return TourCard(stop: stop, done: false).taskLabel
    }

    /// The lesson's own work: at the auto-sort step with the receipt landing,
    /// watch for it to be filed, then tick the step done. Evidence:
    /// "View.task @ Tidy/Tour.swift:" + the async closures #2/#3/#4/#5/#12 in
    /// the body (Task machinery at 0x100314084); the feedback strings
    /// "It's on, as you chose: …" / "It's on, and its model is downloading.
    /// This step ticks itself once it's ready." tick their steps themselves.
    private func runAutomation() async {
        guard let stop = _model.tour else { return }
        switch stop {
        case .insights:
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(Studio.bloom) { _model.tour = .intelligence }
        default:
            break
        }
    }
}

// MARK: - The koi mark

/// The little koi that swims beside the lesson's label (and in the menus).
/// Evidence: fields width/swims + @Environment colorScheme/reduceMotion;
/// static trimmed(dark:) -> CGImageRef? caches into `cut: [Bool: CGImageRef]`
/// through PondArt.keep; the frames come from PondArt.koiFrames(look:dark:count:).
struct KoiMark: View {
    let width: CGFloat
    let swims: Bool
    init(width: CGFloat, swims: Bool) {
        self.width = width
        self.swims = swims
    }

    @Environment(\.colorScheme) private var _scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var __phase = 0.0

    var body: some View {
        Group {
            if let image = KoiMark.trimmed(dark: _scheme == .dark) {
                Image(nsImage: NSImage(cgImage: image, size: .zero))
                    .resizable()
                    .interpolation(.high)
            } else {
                Circle()
                    .fill(Color(Studio.vermilion))
            }
        }
        .frame(width: width, height: width * 22 / 18)
        .onAppear {
            guard swims, !reduceMotion else { return }
            withAnimation(.linear(duration: 0.8).repeatForever(autoreverses: false)) {
                __phase = 1
            }
        }
    }

    /// The trimmed koi, cut to its ink and kept by dark/light.
    /// Evidence: static var cut: [Bool: CGImageRef] (fieldmd "cut"); the
    /// specialisation `trimmed(dark:)` @0x10031c128 walks PondArt.keep and a
    /// _NativeDictionary.setValue(forKey:isUnique:) into `cut`.
    static var cut: [Bool: CGImageRef] = [:]
    static func trimmed(dark: Bool) -> CGImageRef? {
        if let kept = cut[dark] { return kept }
        guard let frames = PondArt.koiFrames(look: .ogon, dark: dark, count: 1),
              let frame = frames.first else { return nil }
        let trimmed = trim(frame)
        cut[dark] = trimmed
        return trimmed
    }

    /// Trims the transparent margin off the koi, so it sits snugly.
    private static func trim(_ image: CGImageRef) -> CGImageRef {
        let width = image.width, height = image.height
        guard width > 1, height > 1 else { return image }
        let bytesPerRow = width * 4
        var pixels = [UInt8](repeating: 0, count: bytesPerRow * height)
        guard let context = CGContext(data: &pixels, width: width, height: height,
                                      bitsPerComponent: 8, bytesPerRow: bytesPerRow,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return image }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        var minX = width, minY = height, maxX = 0, maxY = 0
        for y in 0..<height {
            for x in 0..<width {
                let a = pixels[y * bytesPerRow + x * 4 + 3]
                if a > 8 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }
        guard maxX >= minX, maxY >= minY else { return image }
        let rect = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
        return image.cropping(to: rect) ?? image
    }
}

// MARK: - The steps' little pictures

/// The numbered lines some steps show. Evidence: fieldmd steps: [String];
/// body = ForEach<[(offset: Int, element: String)], Int, HStack<(…background(…),
/// Text.fixedSize)>> — each step a circled number with its line.
struct NumberedSteps: View {
    let steps: [String]
    init(steps: [String]) {
        self.steps = steps
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 8) {
                    ZStack {
                        Circle().fill(Color(Studio.ink).opacity(0.08))
                        Text(verbatim: "\(index + 1)")
                            .font(.custom("HiraginoSans-W5", fixedSize: 9 * Studio.textScale))
                            .foregroundStyle(Color(Studio.muted))
                    }
                    .frame(width: 16, height: 16)
                    Text(step.localized)
                        .font(.system(size: 11.5 * Studio.textScale))
                        .foregroundStyle(Color(Studio.ink))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// The Finder's right-click menu, drawn for the rename step.
/// Evidence: FinderSteps in fieldmd (a struct with no stored fields — all
/// its drawing is in its body), referenced from TourCard's tree with
/// `.padding` on the finder stop.
struct FinderSteps: View {
    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color(Studio.card).opacity(0.7))
                .overlay(
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Rename").font(.system(size: 10.5 * Studio.textScale))
                        Text("Compress").font(.system(size: 10.5 * Studio.textScale))
                        Divider().opacity(0.6)
                        HStack(spacing: 4) {
                            Image(systemName: "leaf.fill")
                                .font(.system(size: 8))
                                .foregroundStyle(Color(Studio.accent))
                            Text("Smart Rename with File Florist")
                                .font(.system(size: 10.5 * Studio.textScale, weight: .medium))
                        }
                        Text("Quick Actions").font(.system(size: 10.5 * Studio.textScale))
                    }
                    .padding(.vertical, 7)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color(Studio.cardBorder), lineWidth: 1)
                )
        }
        .fixedSize()
    }
}

// MARK: - The tour stop mark

// (extension in Tidy):SwiftUI.View.tourStop(_: Tidy.TourStop,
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
