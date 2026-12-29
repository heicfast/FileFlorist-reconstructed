import SwiftUI
import TidyCore

// Tidy/Tour.swift — the one-minute lesson: TourStop, TourOverlay, TourCard,
// KoiMark and the tourStop marker.
//
// Evidence base (disassembly + fieldmd + demangled trees, session 20):
//   • TourStop cases (fieldmd): start, pond, card, sort, undo, search, autoSort,
//     insights, intelligence, finder, finish — in that order (jump table at
//     0x1003096f4 indexes by case ordinal).
//   • TourStop.title (0x1003096b8): per-case Swift string literals, each through
//     String.localized (call at 0x10030c3ac); finish's title is the inline
//     small-string "You're all set" (x0="You're a", x1="ll set"+0xEE count 14
//     at 0x1003096bc-d8). Non-localized keys: only "Nothing moves until you
//     say" and "Or let it run by itself" exist in Localizable.strings.
//   • TourStop.text (0x100309828): large-string blocks, data+count decoded.
//   • TourStop.task (0x100309994): Optional<String> — nil for start, insights,
//     finish; the csel chain 0x100309a20-d8 maps case→string.
//   • TourOverlay fields (fieldmd): _model, __done: LazyState<TourStop?>,
//     __opened: LazyState<Bool>. NOTE: the original declares @LazyState;
//     the CI's Xcode 26.6 rejects that attribute, so @State is used here with
//     the same semantics (session 19c lesson).
//   • TourOverlay.body = ZStack { if let stop { if stop == .finish {
//     Color.black.opacity(0.18).ignoresSafeArea(.all, edges: .all)
//       .transition(.opacity)
//     card(stop, width: 540, padding: 24)
//       .transition(.scale(scale: 0.96, anchor: .center).combined(with: .opacity))
//       .id(stop) } else { VStack { Spacer(); card(stop, width: 440, padding: 18)
//       .id(stop).transition(.move(edge: .bottom).combined(with: .opacity)) } } } }
//     .animation(...)  — cmp w27,#0xa at 0x1003130c0 picks the veil branch;
//     veil opacity 0.18 = double 0x3FC70A3D70A3D70A (0x1003130d0-e0); scale
//     0.96 = 0x3FEEB851EB851EB8 (0x10031318c-9c); width 540 = 0x4080E00000000000
//     and padding 24 (0x100313160-6c) for finish; width 440 = 0x407B800000000000
//     and padding 18 (0x100313b1c-28) for the others (session 31 re-checked both
//     doubles with struct.unpack; the driven original's bottom card measures
//     440 px wide incl. the 1pt border at x 292-731, y 472-684); EdgeInsets(_all: 20) after
//     the regular card (stub 0x1005f7520); MoveTransition edge .bottom.
//   • card(_:width:padding:) (0x100313394) returns
//     TourCard(stop:done:).padding(padding).frame(width: width)
//     .background(RoundedRectangle.fill(Studio.card).shadow(...))
//     .overlay(RoundedRectangle.strokeBorder(Studio.cardBorder, 1)) — from the
//     outlined-copy symbol at 0x100313220: IDView<ModifiedContent<×5 …, TourStop>.
//   • TourCard fields (fieldmd): stop, done, _model. Body tree (closure 0x10030c090):
//     TupleView<(HStack<(KoiMark.frame, CapsLabel, Spacer, skipButton?)>, Text,
//     fixedSize(text), fixedSize?, FinderSteps.padding?, …NumberedSteps…,
//     animation?(contentTransition)?, buttons)>.
//     Strings: title.font sizes 18/22; text 13; access-gated notice 13
//     ("Ready for your own folders?…" — model.access read at 0x10030c770);
//     intelligence download note 12.5 ("It's on, and its model is
//     downloading… This step ticks itself once it's ready.");
//     autoSort feedback ("It's on, as you chose: new downloads and screenshots
//     are sorted as they arrive… Watch: a new receipt is landing in the
//     practice folder.").
//   • TourCard.task (private, 0x10030df58): state-aware task labels — autoSort
//     shows "Watch the receipt being sorted" once settings.automatic is on.
//   • buttons (0x10030e76c): ViewBuilder with three branches (closure tree):
//     TupleView<(button, Spacer, disabled, disabled)> |
//     TupleView<(taskButton?, Spacer, keyboardShortcut button)> |
//     TupleView<(button, Spacer, button?, button?, button)> — PillButtonStyle
//     witness + PracticeFiles.folder(for:) + TourStop.task + keyboardShortcut
//     (the last symbol tree at 0x10016f1cc).
//   • KoiMark (fieldmd): width, swims, _scheme: Environment<ColorScheme>,
//     _reduceMotion, _animationsOff, __bob: LazyState<Bool>; static cut:
//     [Bool: CGImage] and trimmed(dark:) -> CGImage? (0x10031c128) which
//     calls PondArt.keep("…", generator) — PondArt.koiFrames(look:dark:count:).
//     Body = Image(decorative:).aspectRatio(1).frame(width:height:)
//     .shadow(.rotationEffect.offset(…)) with a bob animation.

// MARK: - String.localized is declared in Tidy/Welcome.swift (whole-app use).

// MARK: - TourStop

/// One step of the first-run lesson.
/// Evidence: enum TourStop: Int — init?(rawValue: Si) specialisation at
/// 0x100318ddc (the _tour defaults key stores the index); CaseIterable
/// (witness 0x100308bb0), fieldmd case list in this order.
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

    /// The step's heading. Evidence: title getter 0x1003096b8; every case is a
    /// literal wrapped by String.localized at the body call site (0x10030c3ac).
    var title: String {
        switch self {
        case .start: return "A one-minute lesson".localized
        case .pond: return "Files land in the pond".localized
        case .card: return "See what changes".localized
        case .sort: return "Nothing moves until you say".localized
        case .undo: return "Everything can be taken back".localized
        case .search: return "Find a file by what it is".localized
        case .autoSort: return "Or let it run by itself".localized
        case .insights: return "What your files say".localized
        case .intelligence: return "Smarter names with Apple Intelligence".localized
        case .finder: return "Rename from Finder".localized
        case .finish: return "You're all set".localized
        }
    }

    /// The step's body copy. Evidence: text getter 0x100309828 (data+count
    /// decoded per case block; the finder text is 174 bytes at 0x1006c83f0,
    /// finish 71 at 0x1006ce3a0, and so on).
    var text: String {
        switch self {
        case .start:
return "I'll make a practice folder of ten messy files in your home folder " + "(an invoice called “invoice (3).pdf”, a screenshot, a scanned " + "lease, a duplicate), so you can try everything without touching yours.".localized
        case .pond:
return "Each file is read on this Mac: the words in a PDF, what a photo shows. " + "On the right are the folders they'll go into.".localized
        case .card:
return "Each card is a folder. Open one to see every file's new name beside its old one, " + "and change any you like.".localized
        case .sort:
return "Happy with the plan? One press and every file goes to its folder.".localized
        case .undo:
return "Changed your mind? Every file goes back where it was, under its old name.".localized
        case .search:
return "You don't need a file's name. Click the search field at the top of the sidebar " + "and type “coffee receipt”.".localized
        case .autoSort:
return "Turn this on and new downloads and screenshots are sorted as they arrive, " + "even with the window closed. Try it: a new receipt will land in the practice folder.".localized
        case .insights:
return "Insights picks what's useful from your own files: bills due, trips, subjects, " + "memories. Today and History show everything File Florist did.".localized
        case .intelligence:
return "Apple Intelligence reads each file on this Mac and helps name it. " + "It's off, so File Florist names files by its own rules for now " + "and leaves more of them for you to check.".localized
        case .finder:
return "Right-click files in Finder and choose Rename with File Florist: they're renamed " + "where they are, and the notch says what changed. macOS has you switch this " + "on yourself, once.".localized
        case .finish:
            return "This lesson is under Help › Take the Tour whenever you want it again.".localized
        }
    }

    /// The label of the step's action pill, when it has one.
    /// Evidence: task getter 0x100309994 — nil for start/insights/finish (the
    /// csel chain leaves count 0 for those cases); "Press Sort" and
    /// "Press Undo" are small strings built by mov+add (0x6f64+0x50e = "rt").
    var task: String? {
        switch self {
        case .start, .insights, .finish: nil
        case .pond: "Watch them being read"
        case .card: "Open a card, then close it"
        case .sort: "Press Sort"
        case .undo: "Press Undo"
        case .search: "Search for something"
        case .autoSort: "Turn on Auto-sort"
        case .intelligence: "Turn on Apple Intelligence"
        case .finder: "Turn on Rename in Finder"
        }
    }

    /// The stops the lesson walks, for this Mac. Evidence (the static
    /// `TourStop.lesson(for model: AppModel) -> [TourStop]` 0x100318b28,
    /// re-disassembled this session): a loop over all ELEVEN cases (cmp #0xb)
    /// that appends each one to the array — except `intelligence` (cmp w22,
    /// #8), which appends only when BOTH byte checks pass:
    ///   check 1 (0x100318c58): ldrb w8,[x19,#0x39]; cmp w8,#1 — the
    ///   settings.useAppleIntelligence Bool (TidySettings+0x29 within the
    ///   AppModel's first field, so model+0x39; the getter 0x1004feda0
    ///   reads [x,#0x29]) must be TRUE;
    ///   check 2 (0x100318c94): ldrb w20,[x19,<GOT 0x10075e808>] — the
    ///   _aiStatus field-offset variable
    ///   (_$s4Tidy8AppModelC9_aiStatus…vpWvd) — then `orr w8,w20,#2;
    ///   cmp w8,#3` ⇒ status ∈ {1, 3} = .notEnabled or .preparing
    ///   (AppleIntelligence.Status case order: ready=0, notEnabled=1,
    ///   notSupported=2, preparing=3, unavailable=4, per fieldmd).
    /// So the teaching step walks only when the app's AI naming is wanted
    /// AND the Mac hasn't finished turning it on (it's skipped on a Mac
    /// where AI is already ready, and on one that can't run it). The
    /// macos-26 runner's AI is ready → ten stops → the driven run's
    /// "LESSON · 1 OF 10" ✓ (our single-check version walked eleven).
    static func lesson(for model: AppModel) -> [TourStop] {
        allCases.filter { stop in
            if stop == .intelligence {
                return model.settings.useAppleIntelligence
                    && (model.aiStatus == .notEnabled || model.aiStatus == .preparing)
            }
            return true
        }
    }
}

// MARK: - TourOverlay

/// The lesson overlay: a card at the foot of the window for every stop but the
/// last, and a dimmed veil with the card centred for the finish.
/// Evidence: body tree closure #2 (U0) — Optional<_ConditionalContent<
/// TupleView<(veil, card.id)>, VStack<(Spacer, card.transition(move))>>>.
struct TourOverlay: View {
    @Environment(AppModel.self) private var _model
    // The original stores both as @LazyState (fieldmd: SwiftUI.LazyState<…>);
    // CI Xcode 26.6 rejects @LazyState, so @State stands in (same semantics).
    @State private var __done: TourStop?
    @State private var __opened = false

    /// The practice folder's live sorting state, if it's being shown.
    /// Evidence: folderState getter 0x100312ccc reads AppModel via the
    /// Observation registrar and calls AppModel.state(for:) (0x100312e5c)
    /// — the dictionary find at 0x100312e5c returns nil when the folder has
    /// no state yet (the start card then renders centred with the veil; the
    /// driven run's stage-08 original shows the 540px centred card over the
    /// dimmed window: sidebar measured 196,193,191 = the un-dimmed
    /// 240,237,234 × 0.82). Our old `states[url] ?? FolderState()` NEVER
    /// returned nil, so the card always fell to the bottom branch — the
    /// stage-08 rebuilt card sat at the foot of the page instead of centred.
    private var folderState: FolderState? {
        _model.states[PracticeFiles.folder(for: _model.profile)]
    }

    var body: some View {
        ZStack {
            if let stop = _model.tour {
                // The centred card with the veil shows for the START and
                // FINISH stops only (TourOverlay.body 0x1003130b4-c4: the
                // tour tag byte 0 (start) and 0xa (finish) take the veil
                // branch, 0xb (nil) the empty branch, every other stop the
                // bottom-anchored card). Stage 08 has Downloads selected
                // (folderState non-nil) yet shows the start card centred at
                // 540 wide (x 243-781, y 286-501) under the 0.18 veil.
                if stop == .start || stop == .finish {
                    // The finish veil: 0.18 black over everything
                    // (Color.black.opacity(0.18), double 0x3FC70A3D70A3D70A).
                    Color.black.opacity(0.18)
                        .ignoresSafeArea(.all, edges: .all)
                        .transition(.opacity)
                    card(stop, width: 540, padding: 24)
                        .transition(.scale(scale: 0.96, anchor: .center)
                            .combined(with: .opacity))
                        .id(stop)
                } else {
                    VStack {
                        Spacer()
                        card(stop, width: 440, padding: 18)
                            .animation(Studio.bloom, value: _model.tour)
                            .id(stop)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    .padding(20)
                }
            }
        }
        .animation(Studio.bloom, value: _model.tour)
        // Evidence (TourOverlay.body 0x100310a40-0x100310b70): the body first
        // computes `hasProposals = (folderState?.proposals.count ?? 0) != 0`
        // (folderState getter 0x100312ccc, array count at [ptr+0x10], cset ne
        // at 0x100310b6c) and the first `.task` is keyed on that Bool — its
        // synthesized name is "View.task @ Tidy/Tour.swift:<line>" + the id's
        // description ("true"/"false", small-strings at 0x1003112a8-0x1003112d8).
        // So the pond card NEVER polls `total`/`scanning`: it waits until the
        // practice folder actually has proposals (the files were read and a
        // plan exists), then gives the user 6 s to watch before moving on.
        .task(id: hasProposals) { await run(hasProposals: hasProposals) }
        .onChange(of: __done) { _, done in
            // A finished step ticks itself and the lesson moves on
            // (closures #9/#13 are (Int, Int) onChange handlers on the
            // folder counters; the same advance is driven from the task).
            guard let done, done != .finish else { return }
            if done == _model.tour {
                _model.advanceTour()
            }
        }
    }

    /// The card shell: TourCard with padding, a width cap, the paper fill with
    /// its shadow, and the hairline border.
    /// Evidence: card 0x100313394 — IDView<ModifiedContent<×5 wrapping TourCard,
    /// _PaddingLayout, _FrameLayout, _BackgroundModifier<ShapeView<
    /// RoundedRectangle, Color>._ShadowEffect>, _OverlayModifier<StrokeBorder…>>,
    /// TourStop> (outlined-copy symbol at 0x100313220).
    private func card(_ stop: TourStop, width: CGFloat, padding: CGFloat) -> some View {
        TourCard(stop: stop, done: __done == stop || done(stop))
            .padding(padding)
            .frame(width: width, alignment: .center)
            // Decoded from TourOverlay.card 0x100313394: RoundedRectangle(
            // cornerRadius: 22, style: .continuous) (fmov 22 at 0x1003135d4,
            // RoundedCornerStyle.continuous 0x1003135a8) filled with
            // Studio.canvasTop (the once-token at 0x100313928 → one-time
            // initialization function for canvasTop; the driven original's
            // card measures (246,242,234) = F6F2EA), shadow black.opacity(0.2)
            // (0x3FC999999999999A) radius 30 y 12 (the (30, 0) pair at
            // 0x100616070 + 0x4028000000000000 at 0x10031367c), overlay
            // strokeBorder(Studio.cardBorder, lineWidth: 1) (StrokeStyle init
            // 0x1003137bc; cardBorder's once at 0x100313940).
            .background(alignment: .center) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Studio.canvasTop)
                    .shadow(color: Color.black.opacity(0.2), radius: 30, x: 0, y: 12)
            }
            .overlay(alignment: .center) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Studio.cardBorder, lineWidth: 1)
            }
    }

    /// Whether the practice folder already has a sorting plan.
    /// Evidence: body head 0x100310aac-0x100310b70 — `folderState` (optional
    /// FolderState) is unwrapped and `proposals.count != 0` is stored as the
    /// first `.task`'s id. This is the ONLY AppModel state the pond stop reads.
    private var hasProposals: Bool {
        (folderState?.proposals.count ?? 0) != 0
    }

    /// Marks a step done (animated with `snap`), then advances the lesson.
    /// Evidence: finish(_:after:) 0x100313fac — `withAnimation(snap) { _done =
    /// stop }` (closure #1 0x100317908: LazyState<TourStop?>.wrappedValue.setter
    /// with the stop tag) then `Task { try? await Task.sleep(for: .seconds(after))
    /// ; guard model.tour == stop else { return }; model.moveTour(by: 1) }`
    /// (closure #2 0x1003179e0: ContinuousClock sleep, the `cmp #0xb / ccmp
    /// w26` guard at 0x100317c34, moveTour(by:) with x0 = 1 at 0x100317c54).
    /// The lesson therefore AUTO-ADVANCES once a step's task is complete — no
    /// click is needed (the Skip/Next button only ever moves by one).
    private func finish(_ stop: TourStop, after seconds: Double) async {
        guard _model.tour == stop else { return }
        withAnimation(Studio.snap) { __done = stop }
        try? await Task.sleep(for: .seconds(seconds))
        guard !Task.isCancelled, _model.tour == stop else { return }
        _model.moveTour(by: 1)
    }

    /// The watchful part of the lesson: each stop's own task notices when its
    /// story has played out and ticks the step, then advances.
    /// Evidence: closure #4 (0x100313e54, resume 0x100313ec4) is the body's
    /// first `.task` action: `if model.tour == .pond && hasProposals { finish(
    /// .pond, after: 6.0) }` — `cmp w20,#1; ccmp w24,#0,#4,eq` at 0x100313f68,
    /// the 6.0 double 0x400199999999999A at 0x100313f78-0x100313f84.
    /// Closures #5 (0x100314268) and #6 (0x100314ed8) are the finder and
    /// intelligence watchers (poll every 1.5 s; intelligence calls finish(
    /// .intelligence, after: 2.5) once aiStatus == .ready, 0x10031538c-0x100315400;
    /// finder only sets `_done = .finder` under withAnimation(snap), 0x100314e08).
    private func run(hasProposals: Bool) async {
        if _model.tour == .pond, hasProposals {
            await finish(.pond, after: 6.0)
        }
    }

    /// Whether a step's own condition has already come true.
    private func done(_ stop: TourStop) -> Bool {
        switch stop {
        case .autoSort: return _model.settings.automatic
        default: return false
        }
    }
}

// MARK: - TourCard

/// One lesson card: the koi header, the heading, the body copy, the step's
/// task pill and its buttons.
struct TourCard: View {
    let stop: TourStop
    var done: Bool
    @Environment(AppModel.self) private var _model

    init(stop: TourStop, done: Bool) {
        self.stop = stop
        self.done = done
    }

    var body: some View {
        // The original's body is a TupleView of the same sections (body
        // mangle at 0x10030c090: TupleView<(HStack<(KoiMark.frame,
        // CapsLabel, Spacer, EndLesson?)>, Text.fixedSize, FinderSteps?,
        // task-line?, buttons)>); the sections compose as one vertical
        // stack inside the single card background. Wrapped here in an
        // explicit leading VStack so the card can never render fragmented
        // (the driven run's stage-08 rebuilt showed the sections as four
        // separate panels) and the title/body stay left-aligned like the
        // original card.
        VStack(alignment: .leading, spacing: 10) {
        // HStack(alignment: .center, spacing: 10) — 0x10030c340 VerticalAlignment
        // .center + 0x4024000000000000 = 10.0.
        HStack(alignment: .center, spacing: 10) {
            // The koi beside the label: width 62 with the outer 66×32 frame —
            // both byte-decoded from the TourCard body closure (0x10030d808
            // mov x8,#0x404f…=62.0; the frame init at 0x10030d8c4-8dc passes
            // 66.0 × 32.0 with .center alignment; swims = !done, the w24
            // byte at 0x10030d804-814).
            KoiMark(width: 62, swims: !done)
                .frame(width: 66, height: 32, alignment: .center)
            CapsLabel(text: label, color: Color(Studio.muted))
            Spacer()
            // Evidence (session 22, stage-08/20 screenshots): the START card
            // has no top-right link; every later card carries a plain-text
            // "End Lesson" link. "End Lesson" is a small-string in the body
            // getter's region (built at 0x10030f898 alongside "Skip"/
            // "Back"/"Next"), and the body mangle's header row closes with
            // Optional<Button<Text> .buttonStyle(PlainButtonStyle)>.
            if stop != .start, stop != .finish {
                Button(String(localized: "End Lesson")) {
                    _model.tour = nil
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color(Studio.ink))
            }
        }
        // The title: SERIF — Font.custom("HiraMinProN-W6", size:) with
        // 22 on the start (0) AND finish (10) cards, 18 on the rest.
        // Evidence (TourCard body 0x10030c3f0-404): cmp w23, #0xa;
        // ccmp w23, #0, #4, ne; fmov d0, #18.0; d1, #22.0;
        // fcsel d0, d1, d0, eq — eq holds for 10 (finish) and for 0
        // (start) via the ccmp; no textScale multiply on this one.
        // Then the font name small-string pair x0/x1 =
        // 0x506e_694d_6172_6948 + 0xee00_3657_2d4e_6f72 =
        // "HiraMinProN-W6" (count 0xEE→14). VLM (stage-13 zoom): the
        // title is a classic bookish serif, ~2x the body height, dark,
        // left. The title is a bare Text (body mangle: element 2 is
        // `SwiftUI.Text` — only Text-returning modifiers):
        // Font.custom("HiraMinProN-W6", fixedSize: start||finish ? 22
        // : 18) (0x10030c3fc-0x10030c428) and foregroundStyle
        // (0x10030c4ac). No frame/fixedSize/lineSpacing.
        Text(stop.title)
            .font(.custom("HiraMinProN-W6", fixedSize: (stop == .start || stop == .finish) ? 22.0 : 18.0))
            .foregroundStyle(Color(Studio.ink))
        // One Text whose copy is chosen first (0x10030c568: cmp w20,#1 picks
        // the "It's on, as you chose…" literal at 0x1006ce1b0 when auto-sort
        // is already on, else TourStop.text), then String.localized
        // (0x10030c5bc), Font.system(size: 13 × textScale, weight: nil)
        // (0x10030c5fc-64c: ldr d0,[0x10076b828]; fmov d1,#13; fmul;
        // mov x0,#0 for the weight) and
        // .fixedSize(horizontal: false, vertical: true).
        Text(copy.localized)
            .font(.system(size: 13 * Studio.textScale))
            .foregroundStyle(Color(Studio.muted))
            .fixedSize(horizontal: false, vertical: true)
        // Stop-specific extras (switch on the stop tag at 0x10030c72c; the
        // gate byte `w & 0x100` at 0x10030c5ac is the `done` flag — the
        // closure receives stop | done<<8 in x0):
        //   .intelligence (8) + !done + aiStatus == 3 (.preparing):
        //     "It’s on, and its model is downloading…" (0x1006ce0d0),
        //     Font.system(size: 12.5 × textScale, weight: .medium)
        //     (0x10030cafc: ldr d0,[0x10076b828]; fmov d1,#12.5; fmul;
        //     bl Font.Weight.medium.getter at 0x10030cb08).
        //   .finish (10) + access == .unlicensed (cbz w19 skips licensed,
        //     0x10030c780): "Ready for your own folders? …" (0x1006ce130),
        //     Font.system(size: 13 × textScale, weight: .medium)
        //     (0x10030c7ec-7f8).
        //   .finder (9) + !done: FinderSteps().padding(.top, 2)
        //     (Edge.Set.top + EdgeInsets._all(2) at 0x10030c98c-8).
        if stop == .intelligence, !done, _model.aiStatus == .preparing {
            Text("It\u{2019}s on, and its model is downloading. This step ticks itself once it\u{2019}s ready.")
                .font(.system(size: 12.5 * Studio.textScale, weight: .medium))
                .foregroundStyle(Color(Studio.muted))
                .fixedSize(horizontal: false, vertical: true)
        }
        if stop == .finish, _model.access == .unlicensed {
            Text("Ready for your own folders? Choose Unlock at the foot of the sidebar and paste the licence key from your receipt email.")
                .font(.system(size: 13 * Studio.textScale, weight: .medium))
                .foregroundStyle(Color(Studio.muted))
                .fixedSize(horizontal: false, vertical: true)
        }
        if stop == .finder, !done {
            FinderSteps()
                .padding(.top, 2)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let task, stop != .start, stop != .finish {
            // The task line: a radio-like ring + the task label — STATIC, not a
            // button (the original's stage-20 AX dump lists "Watch them being
            // read" as AXStaticText with the ring decorative; the pond card
            // shows Back/Skip as the only foot buttons). The ring becomes a
            // checkmark.circle.fill (cstring 0x6c8320) once the step's own
            // condition comes true — the checkmark.contentTransition witness
            // in the body mangle.
            // The task-line closure (0x10030e164): its Text font is
            // Font.system(size: 12.5 × textScale, weight: .semibold) —
            // ldr d0,[0x10076b828]; fmov d1,#12.5; fmul at 0x10030e49c-4a4
            // followed by bl Font.Weight.semibold.getter (0x1005f84c8).
            HStack(spacing: 8) {
                // Evidence (stage-13 AX dump): the ring renders as an
                // AXImage — an SF-symbol Image, not a drawn Circle shape;
                // the done state swaps to checkmark.circle.fill via
                // contentTransition (the body mangle's Image.contentTransition).
                if done {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Studio.accent)
                        .contentTransition(.symbolEffect(.replace))
                } else {
                    Image(systemName: "circle")
                        .foregroundStyle(Studio.accent)
                        .contentTransition(.symbolEffect(.replace))
                }
                Text(task)
                    .font(.system(size: 12.5 * Studio.textScale, weight: .semibold))
                    .foregroundStyle(done ? Studio.muted : Studio.accent)
            }
            .padding(.top, 2)
            .animation(Studio.gentle, value: done)
        }
        buttons
            // Edge.Set.top + EdgeInsets._all(6) at 0x10030ce78-84.
            .padding(.top, 6)
        }
    }

    /// The step copy, or the "already on" wording for a switched-on Auto-sort.
    private var copy: String {
        if stop == .autoSort, _model.settings.automatic {
            return "It's on, as you chose: new downloads and screenshots are sorted as they arrive, "
                + "even with the window closed. Watch: a new receipt is landing in the practice folder."
        }
        return stop.text
    }

    /// "LESSON · 1 OF 10" — the header cap.
    /// Evidence (disassembly, 0x10030d900-0x10030db18): the label is a
    /// LocalizationValue built with StringInterpolation(
    /// literalCapacity: 2, interpolationCount: 2) — appendLiteral("Lesson · ")
    /// (small-string, 10 bytes at 0x10030d908), appendInterpolation(index)
    /// with the "%lld" specifier (0x10030da10), appendLiteral(" of ")
    /// (0x10030da2c), appendInterpolation(total) with "%lld", then
    /// String.localized(table: nil, bundle: nil, locale: current, ...) at
    /// 0x10030db14. No table carries the key, so the fallback pattern
    /// "Lesson · N of M" shows — uppercased by CapsLabel to "LESSON · N OF M".
    /// The two interpolations read the model's tourStops (keyPath access at
    /// 0x10030d940/0x10030da4c): index = firstIndex(of: stop) + 1 and
    /// total = tourStops.count. AX ground truth: "1 OF 10" at .start,
    /// "2 OF 10" at .pond with the practice window up — tourStops is the
    /// ten-stop list (eleven cases minus intelligence, which lesson(for:)
    /// drops when Apple Intelligence is off; finish stays and counts as 10).
    private var label: String {
        let stops = _model.tourStops.isEmpty ? TourStop.lesson(for: _model) : _model.tourStops
        let index = stops.firstIndex(of: stop).map { $0 + 1 } ?? stops.count
        return "Lesson \u{00b7} \(index) of \(stops.count)"
    }

    /// The state-aware task line (some steps change their task once done).
    /// Evidence: private task getter 0x10030df58 — reads the model first, then
    /// returns the same strings as TourStop.task, with autoSort switching to
    /// "Watch the receipt being sorted" once automatic sorting is on.
    private var task: String? {
        if stop == .autoSort, _model.settings.automatic {
            return "Watch the receipt being sorted".localized
        }
        return stop.task?.localized
    }

    /// The pill row at the foot of the card.
    /// Evidence (session 22 full re-decode of the buttons getter 0x10030e76c):
    ///   • START row = TupleView<(Button<Text>+Pill, Spacer, disabled(Button<Text>+Pill),
    ///     hidden?(keyboardShortcut(Button<HStack<(DottedRing, (Bloom, Text))>>)+Pill))> —
    ///     "Not Now" · "Use My Folders" (small-strings 0x10030eddc/0x10030eeec)
    ///     · "Make Practice Files" (cstring 0x1006ce2a0) with the DottedRing+
    ///     Bloom-decorated label and .keyboardShortcut(.return). The driven
    ///     run proves the shortcut: the ONE Return the harness sent advanced
    ///     the original from stop 1 to stop 2 AND created the practice folder
    ///     (stages 19→20).
    ///   • MID row = Back + Skip (stage-20 pond card: "Back" bottom-left,
    ///     "Skip" bottom-right; small-strings 0x10030f600/0x10030f898). The
    ///     advance button becomes "Next" (0x10030f870) once the step's own
    ///     condition has come true (done).
    ///   • FINISH row = "Keep It and Finish" + Spacer + "Remove Practice
    ///     Folder"(disabled !practiceExists) + "Back"(disabled).
    /// PillButtonStyle witnesses at 0x10030eeac/0x10030f6b8/0x10030fc18/0x10030fe7c;
    /// PracticeFiles.folder(for:) at 0x10030f550/0x10030fcf4.
    @ViewBuilder private var buttons: some View {
        if stop == .start {
            HStack {
                Button(String(localized: "Not Now")) {
                    _model.tour = nil
                }
                .buttonStyle(PillButtonStyle())
                Spacer()
                Button(String(localized: "Use My Folders")) {
                    _model.tour = nil
                    _model.chooseFoldersAfterLesson = true
                }
                .buttonStyle(PillButtonStyle())
                .disabled(_model.folders.isEmpty)
                Button {
                    makePracticeFiles()
                } label: {
                    // Evidence (session 24, the big mangle at 19718):
                    // HStack<(Bloom, Text.contentTransition)> — no DottedRing
                    // (that was the VLM-flagged extra icon), plus the
                    // PetalShower overlay + zIndex + TourMark applied by the
                    // card. Single line: fixedSize keeps the pill from
                    // wrapping to two rows (the VLM diff's other finding).
                    HStack {
                        Bloom(size: 13, open: true)
                        Text(String(localized: "Make Practice Files"))
                    }
                    // Stage-08 VLM: the original's prominent button keeps its
                    // label on ONE line ("Make Practice Files", never wrapped
                    // to two); fixedSize keeps the pill from wrapping inside
                    // the 540-wide card.
                    .fixedSize(horizontal: true, vertical: false)
                }
                .buttonStyle(PillButtonStyle(prominent: true))
                // The default-action flavour: on the driven run the plain
                // .return variant never fired from the overlay on the runner
                // while the welcome's .defaultAction button (which provably
                // advanced our pages 04→07) always did — both send Return, so
                // the default action is the robust registration.
                .keyboardShortcut(.defaultAction)
                .overlay {
                    PetalShower(trigger: 0, style: .burst, count: 12)
                        .frame(width: 160, height: 60)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        } else if stop == .finish {
            HStack {
                Button(String(localized: "Remove Practice Folder")) { removePracticeFolder() }
                    .buttonStyle(PillButtonStyle())
                    .disabled(!practiceExists)
                Spacer()
                Button(String(localized: "Keep It and Finish")) { _model.tour = nil }
                    .buttonStyle(PillButtonStyle(prominent: true))
                    .disabled(!practiceExists)
                Button(String(localized: "Back")) { _model.advanceTour(by: -1) }
                    .buttonStyle(PillButtonStyle())
                    .disabled(true)
            }
        } else {
            HStack {
                Button(String(localized: "Back")) { _model.advanceTour(by: -1) }
                    .buttonStyle(PillButtonStyle())
                Spacer()
                Button(done ? String(localized: "Next") : String(localized: "Skip")) {
                    _model.advanceTour()
                }
                .buttonStyle(PillButtonStyle())
            }
        }
    }

    /// Whether the practice folder is there to keep or remove.
    private var practiceExists: Bool {
        FileManager.default.fileExists(atPath: PracticeFiles.folder(for: _model.profile).path)
    }

    /// Makes the ten messy files for the lesson, brings the folder into the
    /// model, and lets the pond take over. Evidence: the start branch's
    /// async closure (TourOverlay body closure #2) calls
    /// PracticeFiles.folder(for:) at 0x10030f550 and AppModel's own
    /// startPractice drives the make + scan before the lesson moves on.
    private func makePracticeFiles() {
        Task {
            await _model.startPractice()
            _model.advanceTour()
        }
    }

    /// Takes the practice folder away again.
    private func removePracticeFolder() {
        _model.endPractice()
        try? FileManager.default.removeItem(at: PracticeFiles.folder(for: _model.profile))
    }

    /// Performs the step's own action: the pill's title says what happens.
    private func performTask() {
        switch stop {
        case .pond, .card, .sort, .undo, .search, .insights:
            _model.advanceTour()
        case .autoSort:
            _model.settings.automatic = true
        case .intelligence:
            _model.settings.useAppleIntelligence = true
        case .finder:
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/PreferencePanes/Extensions.prefPane"))
        case .start, .finish:
            break
        }
    }
}

// MARK: - KoiMark

/// The little koi that swims beside the lesson label.
/// Evidence: fieldmd width/swims/_scheme/_reduceMotion/_animationsOff/__bob;
/// static cut: [Bool: CGImage] and trimmed(dark:) (0x10031c128) calling
/// PondArt.keep(_:_) with a koiFrames generator; body = Image(decorative:)
/// .aspectRatio(1).frame(width:height:).shadow(...).rotationEffect(...).offset(...)
/// (outlined-copy 0x100318850).
struct KoiMark: View {
    var width: CGFloat
    var swims: Bool
    @Environment(\.colorScheme) private var _scheme
    @Environment(\.accessibilityReduceMotion) private var _reduceMotion
    @Environment(\.animationsOff) private var _animationsOff
    @State private var __bob = false

    init(width: CGFloat, swims: Bool) {
        self.width = width
        self.swims = swims
    }

    /// The trimmed koi, cached by appearance.
    /// Evidence: static cut: [Bool : CGImage] (fieldmd) — keyed by dark;
    /// trimmed(dark:) 0x10031c128 consults it before generating via PondArt.
    private nonisolated(unsafe) static let cut = LockedCut()

    private final class LockedCut: @unchecked Sendable {
        private var store: [Bool: CGImage] = [:]
        private let lock = NSLock()

        func get(_ dark: Bool) -> CGImage? {
            lock.lock(); defer { lock.unlock() }
            return store[dark]
        }

        func set(_ dark: Bool, _ image: CGImage) {
            lock.lock(); defer { lock.unlock() }
            store[dark] = image
        }
    }

    static func trimmed(dark: Bool) -> CGImage? {
        if let held = cut.get(dark) {
            return held
        }
        guard let frame = PondArt.koiFrames(look: .ogon, dark: dark, count: 1).first else {
            return nil
        }
        // The original TRIMS the frame to its ink — decoded from
        // trimmed(dark:) 0x10031c128: CGImageGetWidth/Height, an
        // [UInt8] pixel buffer alloc + bzero, CGBitmapContextCreate, the
        // per-pixel walk (w·h loop, stride 4 — the alpha channel), then
        // CGImageCreateWithImageInRect cropping to the ink's bounding box.
        let held = Self.crop(frame) ?? frame
        cut.set(dark, held)
        return held
    }

    /// Crops a CGImage to the bounding box of its non-transparent pixels.
    private static func crop(_ image: CGImage) -> CGImage? {
        let w = image.width, h = image.height
        guard w > 0, h > 0,
              let ctx = CGContext(data: nil, width: w, height: h,
                                  bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let base = ctx.data else { return nil }
        let px = base.assumingMemoryBound(to: UInt8.self)
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h {
            for x in 0..<w {
                if px[(y * w + x) * 4 + 3] > 0 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }
        guard maxX >= minX, maxY >= minY else { return nil }
        return image.cropping(to: CGRect(x: minX, y: minY,
                                         width: maxX - minX + 1, height: maxY - minY + 1))
    }

    var body: some View {
        // Re-decoded 0x100317e64 (session 31) against the store layout; the
        // body type is ModifiedContent<...,_AppearanceActionModifier>?
        // (the nil branch at 0x1003188b4 only calls the value witness at
        // VWT+0x38 = storeEnumTagSinglePayload, whichCase 1, emptyCases 1 —
        // i.e. stores Optional's nil; there is no fallback view).
        //
        //   Image(decorative: image, scale: 1, orientation: .up)   0x100318068
        //     .resizable(capInsets: .zero, resizingMode: .stretch)  0x1003180b4
        //     .interpolation(.high)                                   0x100318104
        //     .aspectRatio(contentMode: .fit)   — _AspectRatioLayout stores
        //         xzr at +0x5e0 (value 0) and halfword 1 at +0x5e8: nil
        //         flag = 1, contentMode raw = 0 (.fit).
        //     .frame(width: width, alignment: .center) — _FrameLayout.init
        //         0x10031814c: x0 = self.width (field offset [md+0x18]),
        //         w1 = 0 (width some), w2 = 0, w3 = 1 (height nil).
        //     .shadow(color: Color.black.opacity(dark ? 0 : 0.22), radius: 0.6,
        //             x: 0, y: 0.4)  — fcsel at 0x1003181d0 (dark → 0), the
        //         (0.6, 0.0) pair at 0x100616080 and 0.4 at 0x1003183e0.
        //     .shadow(color: Color(.sRGB, red: 0.45, green: 0.33, blue: 0.2)
        //             .opacity(dark ? 0 : 0.14), radius: 3, x: 0, y: 1.5)
        //         — Color.init at 0x1003182f4 (d0..d3 = 0.45/0.33/0.2/1),
        //         fcsel 0.14 at 0x100318358, stored as the second
        //         _ShadowEffect at +0x448 with (3.0, 0.0) from 0x100603610
        //         and 1.5 at 0x100318560.
        //     .rotationEffect(.degrees(__bob ? -9 : -4), anchor: .center)
        //         — fcsel at 0x1003184a4 (-0.15708 rad / -0.06981 rad).
        //     .offset(x: 0, y: __bob ? -1.5 : 1.5)  — xzr + fcsel ±1.5.
        //     .onAppear { ... } .accessibilityHidden(true)
        if let koi = Self.trimmed(dark: _scheme == .dark) {
            Image(decorative: koi, scale: 1, orientation: .up)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: width, alignment: .center)
                .shadow(color: Color.black.opacity(_scheme == .dark ? 0 : 0.22),
                        radius: 0.6, x: 0, y: 0.4)
                .shadow(color: Color(.sRGB, red: 0.45, green: 0.33, blue: 0.2)
                        .opacity(_scheme == .dark ? 0 : 0.14),
                        radius: 3, x: 0, y: 1.5)
                .rotationEffect(.degrees(__bob ? -9 : -4), anchor: .center)
                .offset(x: 0, y: __bob ? -1.5 : 1.5)
                .onAppear {
                    // closure 0x10031890c: captured `swims` must be true
                    // ([ctx+8] == 1), then _reduceMotion (field 3) and
                    // _animationsOff (field 4) must both be false; duration
                    // 0.9 (0x3FFE666666666666), autoreverses true; the inner
                    // closure 0x100318a54 stores true (strb #1).
                    if swims, !_reduceMotion, !_animationsOff {
                        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                            __bob = true
                        }
                    }
                }
                .accessibilityHidden(true)
        }
    }
}

// MARK: - The tour stop marker

/// The glowing ring that marks a stop while the tour is on it.
/// Evidence: Tidy.TourMark is a ViewModifier (fieldmd: stop, marked, _model,
/// _reduceMotion: Environment<Bool>, __glow: LazyState<Bool>; conformance
/// descriptor "TourMark : ViewModifier"; the sidebar rows' types read
/// ModifiedContent<HStack<…>, TourMark<…>>, i.e. `.modifier(TourMark(…))`).
/// body(content:) 0x10030b524 (Tour.swift ~140-157): the gate is
///   marked && _model.tour == stop && _model.tour != .finish && _model.openGroup == nil
/// (ldrb [self+1] == 1 @0x10030b590; keypath 0x100615898 → _tour, cmp #0xb
/// .finish @0x10030b624, cmp tour == stop @0x10030b630; keypath 0x100615910 →
/// _openGroup, nil → shown @0x10030b6a0); then
///   content.overlay(alignment: .center) { ring? }.animation(Studio.settle, value: gate)
/// (Alignment.center @0x10030b6bc; "one-time initialization token for settle"
/// 0x10076b818; _AnimationModifier<Bool> in the opaque tree).
/// The ring (closure #1 0x10030b7cc, Tour.swift 151-165):
///   RoundedRectangle(cornerRadius: 14, style: .continuous)      — fmov 14.0 @0x10030b968, .continuous GOT
///   .strokeBorder(Studio.accent.opacity(__glow ? 0.6 : 0.15), lineWidth: 2)
///        StrokeStyle(lineWidth: 2.0, miterLimit: 10) @0x10030b994-9a8; fcsel 0.6/0.15 @0x10030bb40
///   .padding(-6)                                               — EdgeInsets(_all: -6.0) @0x10030baac
///   .shadow(color: <same colour>, radius: __glow ? 12 : 3)     — fcsel 3/12 @0x10030bb70, x/y 0
///   .allowsHitTesting(false).transition(.opacity)
///   .onAppear { reduceMotion ? __glow = true
///                               : withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { __glow = true } }
///   .onDisappear { __glow = false }                            — lines 159/161/163 (0x9f/0xa1/0xa3)
/// (Environment<Bool> read @0x10030be50; easeInOut(1.1) @0x10030be7c-80; repeatForever @0x10030be90)
struct TourMark: ViewModifier {
    let stop: TourStop
    let marked: Bool
    @Environment(AppModel.self) private var _model
    @Environment(\.accessibilityReduceMotion) private var _reduceMotion
    @State private var __glow = false

    func body(content: Content) -> some View {
        let shown = marked && _model.tour == stop && _model.tour != .finish && _model.openGroup == nil
        content
            .overlay(alignment: .center) {
                if shown {
                    let ring = Studio.accent.opacity(__glow ? 0.6 : 0.15)
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(ring, lineWidth: 2)
                        .padding(-6)
                        .shadow(color: ring, radius: __glow ? 12 : 3)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                        .onAppear {
                            if _reduceMotion {
                                __glow = true
                            } else {
                                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                                    __glow = true
                                }
                            }
                        }
                        .onDisappear {
                            __glow = false
                        }
                }
            }
            .animation(Studio.settle, value: shown)
    }
}

extension View {
    /// Flags this view as a stop on the first-run tour: while the tour is at
    /// `stop` (and `when` holds), the view wears TourMark's glowing ring.
    /// Evidence: (extension in Tidy).SwiftUI.View.tourStop(_: Tidy.TourStop,
    /// arrow: SwiftUI.Edge, when: Swift.Bool) -> some; the opaque result is
    /// ModifiedContent<Self, TourMark> (sidebar rows 0x1007671b8), so the
    /// modifier IS TourMark (the `arrow` parameter is not stored — TourMark has
    /// no edge field and its overlay is centred).
    func tourStop(_ stop: TourStop, arrow: Edge, when: Bool = true) -> some View {
        modifier(TourMark(stop: stop, marked: when))
    }
}
