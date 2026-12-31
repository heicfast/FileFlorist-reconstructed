import SwiftUI
import TidyCore

// Tidy/Welcome.swift — the first visit: hello, permissions, folders, sorting.
// Evidence (session 15, getters + closures decoded from the original):
//   • body (0x100345e38): ZStack { StudioCanvas; VStack { page.id(…)
//     .transition(.opacity).frame(minWidth:idealWidth:maxWidth:minHeight:
//     idealHeight:maxHeight:alignment:){ Group{ switch page } }; Spacer();
//     footer }.padding(…).padding(…) } — the page Group wears BOTH an .id and
//     a .frame with all nine parameters.
//   • hello (0x100347130): TupleView<(Bloom, VStack<(CapsLabel, MixedTitle)>,
//     studioCard{ padding(18){ VStack{ point ×4 } } },
//     studioCard{ frame(9-param){ padding{ HStack/(VStack){(LicenceField,
//     footnote Text + plain Button “Buy File Florist”) } } } }?)> — the LAST
//     child is Optional: the licence card only exists while locked (VLM ground
//     truth: it disappears the moment the key unlocks).
//   • point(_:_:_:small:) (0x10034fc80): HStack(alignment: .top, spacing: 14)
//     { Image(systemName:).font(…).foregroundStyle(Color).frame(width: 20);
//     VStack(alignment: .leading, spacing: 3) { Text(title); Text(desc)
//     .fixedSize(horizontal: false, vertical: true) } } — per-point constants
//     (spacing 14 / frame 20 / spacing 3) ×4 at 0x100347f54–0x10034887c.
//   • footer (0x10034e0bc): TupleView<( Back Button<Text>+Pill?, Spacer,
//     HStack{ForEach(0..<N){Circle+Color.frame}}, See-It-Work Button<Label>+Pill?,
//     advance Button{HStack{(label, Bloom?)}}.buttonStyle(Pill)
//     .keyboardShortcut(.defaultAction).disabled(…) )> — dots 6/8pt (0x10034f1e8),
//     the advance button carries an OPTIONAL Bloom and the small-pill vertical
//     padding is 7 (0x10034e3d8).
//   • Strings (de.lproj keys, in file order): “Welcome to File Florist”,
//     “Your files, ” + “arranged”, the four feature titles/descriptions,
//     “1 of 2”, “Which folders \nneed care?”, “2 of 2”, “How should it \nsort?”,
//     “Ask me first”, “Sort as files arrive”, “Good to know”,
//     “Find any file by what it is”, “Smart Rename in Finder”, “Begin”, “Next”,
//     “Start Sorting”, “See It Work First”, “Your licence key”, “It's in your
//     receipt email. Not bought yet?”, “Buy File Florist”, “(all sales are
//     final, so try the demo first).”, “Paste the key from your receipt email”.
// VLM pixel ground truth (green run 51771444081): cream canvas, gold Bloom,
// eyebrow + big serif headline, ONE white card with the 4 feature rows
// (gold icon left, bold title + serif gray description right), the licence
// card below it while locked, footer = dots(1 of 4 active) + “See It Work
// First” (locked only) + Begin (muted while locked, ink pill once unlocked).
struct WelcomeView: View {
    @Environment(AppModel.self) private var model
    @State private var page = 0
    /// Evidence (session 34, initialiser closure 0x10034517c → 0x1003452b8):
    /// the dictionary starts as AppModel.defaultFolders() mapped to true —
    /// Downloads and Desktop pre-checked, nothing else (stage-06 still).
    @State private var chosen: [URL: Bool] = Dictionary(uniqueKeysWithValues: AppModel.defaultFolders().map { ($0, true) })
    @State private var extra: [URL] = []
    /// Evidence (stage-07: the ARRIVE card is selected first, and the
    /// original's stage-08 Auto-sort toggle is ON): the welcome defaults to
    /// automatic sorting.
    @State private var automatic = true
    @State private var loose: [URL: Int] = [:]
    /// Evidence (the LazyState initialiser thunk 0x100345360, line 16 of
    /// this file): MacPermissions(model: .shared) — AppModel.shared, the
    /// once-token at 0x10075f410.
    @State private var access = MacPermissions(model: .shared)

    private let pageCount = 4

    var body: some View {
        ZStack {
            StudioCanvas()
            VStack(spacing: 0) {
                Group {
                    switch page {
                    case 0: hello
                    case 1: PermissionsPage(access: access, folders: suggested)
                    case 2: folders
                    default: howToSort
                    }
                }
                // body closure 0x1003460ec: _FlexFrameLayout.init at
                // 0x100346294 — x0/w1 = minWidth nil, x2/w3 = idealWidth nil,
                // maxWidth = x4 built by `mov x4, #0x600000000000; movk x4,
                // #0x4083, lsl #48` = 0x4083600000000000 = 620.0 (session 36
                // re-read; the earlier 0x4083060000000000 = 608.75 was a
                // mis-merge of the two halves), w5 = 0, the height triple
                // nil, alignment .center. The 620 is what the still shows:
                // the licence card (frame(maxWidth: .infinity)) spans
                // x 202..821 = 620 px, and the feature card — whose width is
                // content-driven (no frame; its widest row is the "IMG_4410"
                // line at 533 px) is 611 px because that line FITS in the
                // 620 column (542 px of text width) and wrapped in ours.
                // No height terms: a page lays out from the top of the
                // column (the driven original's "2 OF 3" sits at y ≈ 139 =
                // content top 85 + padding 56; our 540/560/580 frame centred
                // it ~70px lower).
                .frame(maxWidth: 620, alignment: .center)
                // .asymmetric(insertion: .opacity.combined(with:
                // .offset(x: 30)), removal: .opacity.combined(with:
                // .offset(x: -30))) — 0x1003462f4-0x100346364.
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .offset(x: 30)),
                    removal: .opacity.combined(with: .offset(x: -30))))
                .id(page)
                Spacer()
                footer
            }
            // The same frame(maxWidth: 620, alignment: .center) at
            // 0x100346444 (identical mov/movk pair = 0x4083600000000000);
            // paddings horizontal 48 / top 56 / bottom 32 (0x100345f60 /
            // 0x100345fb0 / 0x100346000).
            .frame(maxWidth: 620, alignment: .center)
            .padding(.horizontal, 48)
            .padding(.top, 56)
            .padding(.bottom, 32)
        }
    }

    // MARK: page one — the hello

    /// Evidence: TupleView<(Bloom, VStack<(CapsLabel, MixedTitle)>,
    /// feature card, licence card?)>; Bloom sized 108 — decoded this
    /// session at 0x100347298: `mov x8, #0x800000000000; movk x8, #0x405b,
    /// lsl #48` = 108.0, stored as Bloom's first field with `open = 1`
    /// (strb w8 #1 at 0x1003472a8) — and 108 × the petal span ratio 0.9
    /// ≈ the 164px the driven run measures for the original's flower.
    /// MixedTitle 30pt (0x1003512b4), card paddings 18 (0x100346764/85c).
    private var hello: some View {
        VStack(spacing: 22) {
            Bloom(size: 108, open: true)
            VStack(spacing: 10) {
                CapsLabel(text: "Welcome to File Florist", color: Studio.muted)
                // MixedTitle size 40 (0x100347980: mov x13, #0x4044000000000000);
                // the folders/howToSort pages use 32 (0x10034ac58 / 0x10034ceac).
                MixedTitle(before: "Your files, ", accent: "arranged", after: "", size: 40,
                           localizesAccent: true, translated: true)
            }
            // Evidence (session 34, 0x10034732c-0x1003473fc): the four points
            // sit in VStack(alignment: .leading, spacing: 14), then
            // .padding(22) (EdgeInsets._all(22) @0x100347394), then
            // StudioCard(radius: 16, highlighted: false) (0x1003473fc/0x100347404).
            VStack(alignment: .leading, spacing: 14) {
                point("doc.text.magnifyingglass",
                      "It reads what's inside",
                      "The words in a PDF, what a photo shows, what's said in a recording.",
                      small: false)
                point("character.cursor.ibeam",
                      "It names and sorts",
                      "“IMG_4410.HEIC” becomes “Birthday dinner 2026-03-14”, filed with the rest of that day.",
                      small: false)
                point("lock",
                      "It all happens on this Mac",
                      "Nothing is uploaded, ever. Every change can be undone, file by file.",
                      small: false)
                point("sparkle",
                      "It tells you softly",
                      "A drop of sound when a sort is done, and a gold glow at the notch for anything sorted while you were away.",
                      small: false)
            }
                .padding(22)
                .studioCard(radius: 16)
            if locked {
                licenceCard
            }
        }
    }

    /// The licence card on the hello page (the Optional child of the hello
    /// tuple). Ground truth: CapsLabel, the key field with its Unlock button,
    /// then the receipt footnote with the Buy link.
    private var licenceCard: some View {
        // Evidence (session 34, 0x1003474a8-0x1003475d0): VStack(alignment:
        // .leading, spacing: 10) — the spacing is x28, set to 10.0 once at
        // 0x100347310 for the header stack and stored again at 0x1003474b0
        // (the Optional tag byte at +0x10 is 0 = some) — { CapsLabel;
        // LicenceField; HStack{…} }, then .padding(18) (EdgeInsets._all(18)
        // @0x1003474e0), then .frame(maxWidth: .infinity, alignment:
        // .leading) (_FlexFrameLayout init @0x100347568: min/ideal nil,
        // max +inf, heights nil, .leading), then StudioCard(radius: 16)
        // LAST. Type chain (0x100347508 → 0x100347580 → 0x1003475bc):
        // MC<VStack, _PaddingLayout> → MC<that, _FlexFrameLayout> →
        // MC<that, StudioCard> — the outermost generic argument is the
        // last-applied modifier; the stage-01 still shows the card full
        // column width, which only a card applied AFTER the frame gives.
        VStack(alignment: .leading, spacing: 10) {
            CapsLabel(text: "Your licence key", color: Studio.muted)
            LicenceField()
            HStack(spacing: 0) {
                Text("It's in your receipt email. Not bought yet? ")
                Button("Buy File Florist") {
                    NSWorkspace.shared.open(URL(string: "https://fileflorist.com/#pricing")!)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Studio.accentText)
                // The 1.0.0 still shows a space before "(all" (closure #3
                // 0x10034972c: 12.0 × textScale at 0x100349bb8/bc, no fixedSize).
                Text(" (all sales are final, so try the demo first).")
            }
            .font(.system(size: 12 * Studio.textScale))
            .foregroundStyle(Studio.muted)
        }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .studioCard(radius: 16)
    }

    /// One feature row of the hello card.
    /// Evidence: point(_:_:_:small:) — HStack(alignment: .top, spacing: 14)
    /// { icon (font + foregroundStyle + frame(width: 20));
    /// VStack(alignment: .leading, spacing: 3) { title; description } }.
    private func point(_ icon: String, _ title: String, _ description: String, small: Bool) -> some View {
        // Evidence (session 34 + the parallel decode): the icon is
        // .system(size: 17 [14 when small], weight: .medium) — no ×scale
        // (0x100347c18 / 0x10034d5b8) — in Studio.accentText (the lazy
        // static token 0x10076b878 is initialised by 0x1002d43d8 whose
        // closure 0x1002d5e08 carries light 0x8E561F / dark 0xD6A15E) with
        // .frame(width: 20, alignment: .center) (0x100347ca4/0x10034d634);
        // the title is HiraginoSans-W6 at (small ? 13 : 14.5) * textScale
        // (fcsel @0x10034fd9c, fmul @0x10034fda8); the description is
        // .system(size: small ? 12 : 13) (fcsel @0x10034feb8, no scale).
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: small ? 14 : 17, weight: .medium))
                .foregroundStyle(Studio.accentText)
                .frame(width: 20, alignment: .center)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.custom("HiraginoSans-W6", fixedSize: (small ? 13 : 14.5) * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Text(description)
                    .font(.system(size: small ? 12 : 13))
                    .foregroundStyle(Studio.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: page two — permissions

    // MARK: page three — folders

    /// Evidence (strings cluster + folders tree): the onboarding counter
    /// walks 1-3 (stage-06 screenshot: "2 OF 3" caps), MixedTitle
    /// “Which folders ” + “need care?”, the explainer line,
    /// “Add Another Folder…” button, FolderChoice rows.
    private var folders: some View {
        // Evidence (session 34): the page getter (0x1003467f8) is
        // VStack(alignment: .leading, spacing: 18) of THREE children
        // (0x10034a390): a header VStack(alignment: .leading, spacing: 8) {
        // CapsLabel "2 of 3"; MixedTitle(size: 32); explainer Text }, then
        // VStack(alignment: .center, spacing: 8) { ForEach(offered) {
        // FolderChoice } }, then Button<Label("Add Another Folder…", plus)>
        // .buttonStyle(PillButtonStyle()). The explainer is
        // .font(.system(size: 13.5 * scale)) (0x10034ab18), not a custom font.
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                CapsLabel(text: "2 of 3", color: Studio.muted)
                MixedTitle(before: "Which folders ", accent: "need care?", after: "", size: 32,
                           localizesAccent: true, translated: true)
                Text("File Florist sorts the loose files at the top of each folder. Folders inside are left as they are, and so are code projects.")
                    .font(.system(size: 13.5 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 8) {
                ForEach(offered, id: \.self) { url in
                    // Evidence (closure #1 () -> Bool @0x10034b0f4): the
                    // getter is chosen[url] ?? false — no per-row default.
                    FolderChoice(url: url,
                                 chosen: Binding(get: { chosen[url] ?? false },
                                                 set: { chosen[url] = $0 }),
                                 count: loose[url])
                }
            }
            Button {
                addFolder()
            } label: {
                Label("Add Another Folder…", systemImage: "plus")
            }
            .buttonStyle(PillButtonStyle())
        }
        // Evidence (closure #2 () async -> () in the folders getter, async
        // function pointer 0x100617850): the page carries .task { await
        // count(offered) }.
        .task { await count(offered) }
    }

    /// Evidence (suggested getter 0x100345448 / offered getter 0x1003456c4):
    /// under the test profile `suggested` is `_model.folders` (the registrar
    /// access with the AppModel.folders keypath + beginAccess at
    /// 0x100345590–0x1003455ac); otherwise AppModel.defaultFolders() plus
    /// FileManager.default.homeDirectoryForCurrentUser/"Documents"
    /// (0x100345658: "Documents" appended once, straight-line), i.e.
    /// Downloads, Desktop, Documents on a standard account (stage-06 still).
    /// It is what the permissions page refreshes (page switch closure 0x1003466e0).
    private var suggested: [URL] {
        if model.profile.isTest {
            return model.folders
        }
        var base = AppModel.defaultFolders()
        base.append(FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Documents"))
        return base
    }

    /// `offered` is suggested + the extra picks, de-duplicated by
    /// standardizedFileURL.path (a Set<String> of paths, 0x100345768-0x100345830).
    private var offered: [URL] {
        var seen: Set<String> = []
        return (suggested + extra).filter { url in
            seen.insert(url.standardizedFileURL.path).inserted
        }
    }

    /// Evidence (WelcomeView.count(_ urls:) async @0x10034baf8): for every
    /// offered folder a userInitiated child task (priority .userInitiated
    /// @0x10034bd04, closure #1 () async -> Int @0x100350108) counts the
    /// folder's candidates (FileInspector.candidates(in:now:), see looseCount);
    /// the result lands in `loose[url]` on the main
    /// actor (LazyState<[URL: Int]> set at 0x10034bf80). Until it lands the
    /// row reads "Counting…"; an unreadable folder stores -1.
    private func count(_ urls: [URL]) async {
        let results = await withTaskGroup(of: (URL, Int).self) { group in
            for url in urls {
                group.addTask(priority: .userInitiated) {
                    (url, Self.looseCount(in: url))
                }
            }
            var out: [(URL, Int)] = []
            for await result in group { out.append(result) }
            return out
        }
        for (url, n) in results { loose[url] = n }
    }

    /// The loose files a folder holds, by the app's own rule.
    /// Evidence (child-task body 0x100350120-0x100350204, reached through the
    /// addTask thunk 0x100350108): `try FileInspector.candidates(in: url,
    /// now: .now)` (0x10035019c) → the array's count (ldr x20, [x23, #0x10])
    /// is the child's Int; a thrown error stores -1 (mov x20, #-1 @0x1003501c8
    /// after swift_errorRelease). It is NOT a directory enumeration — the
    /// welcome rows count exactly what the app would later offer to sort.
    nonisolated private static func looseCount(in url: URL) -> Int {
        (try? FileInspector.candidates(in: url, now: .now).count) ?? -1
    }

    /// The page's "Add Another Folder…" action (0x10034b3a4 → the folder
    /// chooser; our AppModel.addFolder opens the same panel).
    private func addFolder() {
        model.addFolder()
    }

    // MARK: page four — how to sort

    /// Evidence (howToSort tree 0x10034c594 + strings): TupleView<(
    /// VStack<(CapsLabel “2 of 2”, MixedTitle)>, fixedSize{HStack{SortChoice…}},
    /// studioCard{frame{padding{VStack{point(small: true) ×2}}}})> — the
    /// “Good to know” card holds the two small points. The two SortChoice
    /// rows come from the parent with chosen/pick bound to `automatic`
    /// (fieldmd: the row struct is stateless).
    private var howToSort: some View {
        // Evidence (session 34, 0x10034c594-0x10034c9a0): the page is
        // VStack(alignment: .leading, spacing: 18) { header
        // VStack(alignment: .leading, spacing: 8) { CapsLabel "3 of 3";
        // MixedTitle(size: 32) }; HStack(alignment: .center, spacing: 12)
        // { SortChoice ×2 }; VStack(alignment: .leading, spacing: 12) {
        // CapsLabel "Good to know"; card } } where card = VStack(alignment:
        // .leading, spacing: 14) { point(small) ×2 }.padding(20)
        // (EdgeInsets._all(20) @0x10034c844).frame(maxWidth: .infinity,
        // alignment: .leading) (@0x10034c888-0x10034c908).studioCard(radius: 16)
        // (0x10034c9a0).
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                CapsLabel(text: "3 of 3", color: Studio.muted)
                MixedTitle(before: "How should it ", accent: "sort?", after: "", size: 32,
                           localizesAccent: true, translated: true)
            }
            HStack(alignment: .center, spacing: 12) {
                SortChoice(title: "Ask me first",
                           detail: "File Florist suggests a name and a folder for each file. You look them over and sort them when you like.",
                           symbol: "hand.draw",
                           chosen: !automatic,
                           pick: { automatic = false })
                SortChoice(title: "Sort as files arrive",
                           detail: "New downloads and screenshots are named and filed a moment after they land. Undo is always in History.",
                           symbol: "wand.and.sparkles",   // the binary's cstring (17 bytes); it has no bolt.badge.clock
                           chosen: automatic,
                           pick: { automatic = true })
            }
            // The label sits INSIDE the card (the driven run's stage-07: the
            // original's "GOOD TO KNOW" is 20 px inside the card's top edge
            // at y 399, the card starting at 378; ours drew the label above a
            // card that started at 398).
            VStack(alignment: .leading, spacing: 14) {
                CapsLabel(text: "Good to know", color: Studio.muted)
                VStack(alignment: .leading, spacing: 14) {
                    point("graduationcap.fill",
                          "A one-minute lesson comes next",
                          "With practice files, so nothing of yours is touched: open a card, sort, undo, search. Skip it any time.",
                          small: true)
                    point("questionmark.bubble",
                          "Ask why",
                          "Right-click any sorted file, here or in Finder, for “Why This Name?”: what File Florist read, and how it chose.",
                          small: true)
                }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .studioCard(radius: 16)
            }
        }
    }

    // MARK: the footer

    /// Evidence: TupleView<(Back?, Spacer, dots, See-It-Work?, advance)> with
    /// the advance button carrying an optional Bloom and keyboardShortcut
    /// (.defaultAction). VLM zoom on stage-07's original footer: the dots
    /// render on EVERY page (4 dots; on the last page the 4th is the larger
    /// active gold one, the first three small gray) and Back is a white pill
    /// with dark text; on the hello page the first dot is gold-active at
    /// x≈366; the footer lives in its own centered column (elements end at
    /// x≈790, not the window edge), and the advance pill is disabled-gray
    /// while locked. Pages 2-4 ALSO carry their counter “N OF 3” in the
    /// content header.
    private var footer: some View {
        HStack {
            if page > 0 {
                Button {
                    // No withAnimation in the original's Back action (the
                    // footer getter has no other withAnimation call).
                    page -= 1
                } label: {
                    Text("Back")
                }
                .buttonStyle(PillButtonStyle())
            }
            Spacer()
            HStack(spacing: 7) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Circle()
                        .fill(index == page ? Studio.accent : Studio.muted.opacity(0.35))   // 0x3fd6666666666666 = 0.35 @0x10034f1c0
                        .frame(width: index == page ? 8 : 6,
                               height: index == page ? 8 : 6)
                }
            }
            Spacer()
            if locked, page == 0 {
                Button {
                    // Evidence (closure #3 @0x10034f2f0): welcomed = true;
                    // withAnimation(Studio.settle) { startDemo() } (the static
                    // at 0x10076b818 is initialised by 0x1002d46a8 = settle);
                    // then practiseInTour(). The chosen folders are NOT
                    // handed over — the demo watches only the practice folder.
                    model.welcomed = true
                    withAnimation(Studio.settle) { model.startDemo() }
                    model.practiseInTour()
                } label: {
                    // The footer getter's mangling (0x10034e0bc) types this
                    // child `Button<Label<Text, Image>>.buttonStyle(
                    // PillButtonStyle)` — no foregroundStyle in the chain, and
                    // the 1.0.0 stage-01 still shows the LIGHT pill with ink
                    // text (fill ≈ F8F6F1 on the canvas, dark glyphs), i.e. the
                    // default non-prominent Pill. (Ours had prominent: true +
                    // onInk and rendered an ink pill.)
                    Label("See It Work First", systemImage: "play.circle")
                }
                .buttonStyle(PillButtonStyle())
            }
            Button {
                advance()
            } label: {
                HStack(spacing: 6) {
                    // Evidence (stage-07): "Start Sorting" carries the flower
                    // icon (Bloom) BEFORE its text; Begin (page 0) does not.
                    if page == pageCount - 1 {
                        Bloom(size: 12, open: true)
                    }
                    Text(page == 0 ? "Begin" : page == pageCount - 1 ? "Start Sorting" : "Next")
                }
            }
            // Evidence: the genuine 1.0.0 stage-01 still's locked Begin is a
            // 72×32 ink-at-45% pill (fill #97928A = ink@0.45 over the canvas,
            // text #C4C0B9 = onInk@0.45 over that fill) and stage-04's Next is
            // the same small ink pill — so the style is ALWAYS prominent and
            // never `large` (the disabled look is the Pill's own
            // .opacity(enabled ? 1 : 0.45)); `mov w8, #1` @0x10034ea98 is the
            // prominent: true literal. (Ours had prominent: !locked, large:
            // true and rendered a 90px light pill when locked.)
            .buttonStyle(PillButtonStyle(prominent: true))
            .keyboardShortcut(.defaultAction)
            .disabled(page == 0 && locked)
        }
        // No frame, no padding in the footer getter (0x10034e0bc-0x10034f1e8
        // has no _FlexFrameLayout/_FrameLayout/EdgeInsets call): the HStack
        // fills the page column. The genuine 1.0.0 stage-06/07 stills agree —
        // Back starts at the column's left edge (x≈203) and Next ends at its
        // right edge (x≈820); the dots HStack spacing is 7 (0x10034e3d8).
    }

    /// What the advance button does: walk the pages, then hand the choices
    /// to the model — AppModel.finishWelcome(folders:automatic:) (symbol
    /// 10748, with its async closure #1) receives the checked folders plus
    /// the added ones, and the sort choice. Driven-run proof: the original's
    /// stage-08 window shows "Downloads" with the Auto-sort toggle ON and
    /// LESSON · 1 OF 10 already up — all three only happen through
    /// finishWelcome's folder selection + automaticSince + startTour.
    // Evidence (closure #5 @0x10034f470 + finish() @0x10034f584): the action
    // is `if page <= 2 { page += 1 } else { finish() }` and finish() is
    // `AppModel.finishWelcome(folders: offered.filter { chosen[$0] ?? false },
    // automatic: automatic)` — neither is wrapped in withAnimation (the
    // footer getter's only withAnimation is the See-It-Work action's).
    private func advance() {
        if page < pageCount - 1 {
            page += 1
        } else {
            model.finishWelcome(folders: offered.filter { chosen[$0] ?? false },
                                 automatic: automatic)
        }
    }

    /// Whether the florist still needs a key (mirrors MainView.locked).
    private var locked: Bool {
        model.access == .unlicensed
    }
}

/// One way to sort, as a card. Evidence: the original's SortChoice fieldmd —
/// title/detail/symbol/chosen/pick, NO state of its own (the parent owns
/// `automatic` and supplies both rows); our old container with its private
/// `asking` state was wrong. Stage-07 pixel ground truth: "Sort as files
/// arrive" is the DEFAULT selection — orange border + filled orange check
/// badge at the card's top-right — and each card stacks icon ABOVE title
/// with an empty radio circle at the top-right when unselected.
private struct SortChoice: View {
    let title: String
    let detail: String
    let symbol: String
    let chosen: Bool
    let pick: () -> ()

    // Evidence (session 34, body getter 0x100351f04 + closures 0x100352188 /
    // 0x1003525b4 / 0x100352b68): the body type is
    //   ModifiedContent<ModifiedContent<Button<label>, PlainButtonStyle>,
    //     StudioCard>, _AnimationModifier<Bool>>
    // with label = VStack(alignment: .leading, spacing: 10) {
    //   HStack(alignment: .center) { Image(symbol).font(.system(size: 18 *
    //   scale, weight: .medium)).foregroundStyle(accentText); Spacer();
    //   Image(chosen ? "checkmark.circle.fill" : "circle").font(.system(size:
    //   18 * scale, weight: .medium)).foregroundStyle(chosen ? accent :
    //   muted.opacity(0.5)) }; Text(title).font(.custom("HiraginoSans-W6",
    //   fixedSize: 15 * scale)).foregroundStyle(ink); Text(detail)
    //   .font(.system(size: 12.5 * scale)).foregroundStyle(muted)
    //   .fixedSize(horizontal: false, vertical: true) }
    //   .padding(16) (EdgeInsets._all(16) @0x100352304)
    //   .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
    //   (_FlexFrameLayout init @0x100352468: min/ideal nil, max +inf,
    //   minHeight 150 = 0x4062c00000000000, alignment @0x10035239c)
    //   .contentShape(.rect) } .buttonStyle(.plain)
    //   .studioCard(radius: 16, highlighted: chosen) (0x1003520e0)
    //   .animation(Studio.snap, value: chosen).
    var body: some View {
        Button(action: pick) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center) {
                    Image(systemName: symbol)
                        .font(.system(size: 18 * Studio.textScale, weight: .medium))
                        .foregroundStyle(Studio.accentText)
                    Spacer()
                    Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18 * Studio.textScale, weight: .medium))
                        .foregroundStyle(chosen ? Studio.accent : Studio.muted.opacity(0.5))
                }
                Text(title)
                    .font(.custom("HiraginoSans-W6", fixedSize: 15 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Text(detail)
                    .font(.system(size: 12.5 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .studioCard(radius: 16, highlighted: chosen)
        .animation(Studio.snap, value: chosen)
    }
}

/// One folder row of the welcome's third page.
///
/// Evidence (session 34, body getter 0x1003509a4 + closures 0x100350e20 /
/// 0x100350fdc / 0x100351734 / 0x100351d1c): the body type is
///   ModifiedContent<ModifiedContent<Button<label>, PlainButtonStyle>,
///     StudioCard>, _AnimationModifier<Bool>>
/// i.e. Button { chosen.toggle() } label: { HStack(alignment: .center,
/// spacing: 12) { folder.fill icon .font(.system(size: 22 * scale))
/// .foregroundStyle(accentText).frame(width: 30, height: 30);
/// VStack(alignment: .leading, spacing: 2) { Text(url.lastPathComponent)
/// .font(.custom("HiraginoSans-W5", fixedSize: 14 * scale)).foregroundStyle(ink);
/// Text(subtitle).font(.system(size: 12 * scale)).foregroundStyle(muted)
/// .contentTransition(.opacity) }; Spacer(); Image(chosen ?
/// "checkmark.circle.fill" : "circle").font(.system(size: 20 * scale))
/// .foregroundStyle(chosen ? accent : muted.opacity(0.5))
/// .contentTransition(.symbolEffect(.replace, options: .default)) }
/// .padding(.horizontal, 14).padding(.vertical, 10).contentShape(.rect) }
/// .buttonStyle(.plain).studioCard(radius: 16, highlighted: chosen)
/// .animation(Studio.snap, value: chosen).
/// The subtitle (texts closure 0x100351734 + 0x100351d1c): "Counting…" while
/// the count is nil, else n < 0 → "macOS hasn’t allowed this folder yet",
/// 1 → "1 loose file", 0 → "Already neat", n → "%lld loose files".
private struct FolderChoice: View {
    let url: URL
    @Binding var chosen: Bool
    let count: Int?

    var body: some View {
        Button {
            chosen.toggle()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "folder.fill")
                    .font(.system(size: 22 * Studio.textScale))
                    .foregroundStyle(Studio.accentText)
                    .frame(width: 30, height: 30, alignment: .center)
                VStack(alignment: .leading, spacing: 2) {
                    Text(url.lastPathComponent)
                        .font(.custom("HiraginoSans-W5", fixedSize: 14 * Studio.textScale))
                        .foregroundStyle(Studio.ink)
                    Text(subtitle)
                        .font(.system(size: 12 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                        .contentTransition(.opacity)
                }
                Spacer()
                Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20 * Studio.textScale))
                    .foregroundStyle(chosen ? Studio.accent : Studio.muted.opacity(0.5))
                    .contentTransition(.symbolEffect(.replace, options: .default))
            }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .studioCard(radius: 16, highlighted: chosen)
        .animation(Studio.snap, value: chosen)
    }

    private var subtitle: String {
        guard let count else { return "Counting…".localized }
        return Self.caption(count)
    }

    /// Evidence (closure #1 (Int) -> String @0x100351d1c).
    static func caption(_ n: Int) -> String {
        if n < 0 { return "macOS hasn’t allowed this folder yet".localized }
        if n == 1 { return "1 loose file".localized }
        if n == 0 { return "Already neat".localized }
        return String(format: "%lld loose files".localized, n)
    }
}
