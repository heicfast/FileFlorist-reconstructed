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
    @Environment(AppModel.self) private var _model
    @State private var page = 0
    @State private var chosen: [URL: Bool] = [:]
    @State private var extra: [URL] = []
    /// Evidence (stage-07: the ARRIVE card is selected first, and the
    /// original's stage-08 Auto-sort toggle is ON): the welcome defaults to
    /// automatic sorting.
    @State private var automatic = true
    @State private var loose: [URL: Int] = [:]
    @State private var access = MacPermissions()

    private let pageCount = 4

    var body: some View {
        ZStack {
            StudioCanvas()
            VStack(spacing: 0) {
                Group {
                    switch page {
                    case 0: hello
                    case 1: PermissionsPage(access: $access)
                    case 2: folders
                    default: howToSort
                    }
                }
                // body closure 0x1003460ec: _FlexFrameLayout.init at
                // 0x100346294 — x0/w1 = minWidth nil, x2/w3 = idealWidth nil,
                // x4 = 0x4083060000000000 = 608.75 (maxWidth), w5 = 0, the
                // height triple nil, alignment .center. No height terms: a
                // page lays out from the top of the column (the driven
                // original's "2 OF 3" sits at y ≈ 139 = content top 85 +
                // padding 56; our 540/560/580 frame centred it ~70px lower).
                .frame(maxWidth: 608.75, alignment: .center)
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
            // The same frame(maxWidth: 608.75, alignment: .center) at
            // 0x100346444; paddings horizontal 48 / top 56 / bottom 32
            // (0x100345f60 / 0x100345fb0 / 0x100346000).
            .frame(maxWidth: 608.75, alignment: .center)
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
                MixedTitle(before: "Your files, ", accent: "arranged", after: "", size: 40,
                           localizesAccent: true, translated: true)
            }
            // The original applies StudioCard as a modifier after the
            // content's own padding (session 32): padding → frame → card.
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
                .padding(18)   // hello: studioCard{ padding(18){ VStack{ point ×4 } } }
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
        // The original applies StudioCard as a modifier after the
        // content's own padding, and the frame last (hello closure
        // 0x1003474a8-568): VStack(alignment: .leading) — HorizontalAlignment
        // .leading at 0x1003474a8, the spacing byte nil (default) — then
        // .padding(EdgeInsets(all: 18)) (0x1003474e0; session 32 read this
        // as 16 — 16 is the card radius at 0x1003475cc), .studioCard(radius:
        // 16), .frame(maxWidth: .infinity, alignment: .leading).
        VStack(alignment: .leading) {
            CapsLabel(text: "Your licence key", color: Studio.muted)
            LicenceField()
            HStack(spacing: 0) {
                Text("It's in your receipt email. Not bought yet? ")
                Button("Buy File Florist") {
                    NSWorkspace.shared.open(URL(string: "https://fileflorist.com/#pricing")!)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Studio.accentText)
                Text(" (all sales are final, so try the demo first).")
            }
            // Closure #3 (0x10034972c): HStack(alignment: .leading, spacing:
            // 0) { Text; Button("Buy File Florist").buttonStyle(.plain)
            // .foregroundStyle }.font(.system(size: 12 * textScale))
            // .foregroundStyle — 12.0 at 0x100349bb8, the ×textScale fmul at
            // 0x100349bbc. The 1.0.0 still shows a space before "(all".
            .font(.system(size: 12 * Studio.textScale))
            .foregroundStyle(Studio.muted)
        }
        // The licence card fills the welcome column like the features
        // card above it (the driven run measures the original's card at
        // x203-820 = 617px wide vs our old 520-capped 553px).
        .padding(18)
        .studioCard(radius: 16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One feature row of the hello card.
    /// Evidence: point(_:_:_:small:) — HStack(alignment: .top, spacing: 14)
    /// { icon (font + foregroundStyle + frame(width: 20));
    /// VStack(alignment: .leading, spacing: 3) { title; description } }.
    /// One feature row. Evidence: the card closure (0x100347a38) builds
    /// `HStack(alignment: .top, spacing: 14) { Image(systemName:).font(.system(
    /// size: 17, weight: .medium)).frame(width: 20, alignment: .center);
    /// VStack(alignment: .leading, spacing: 3) { … } }` — .top at
    /// 0x100347b38, 14.0 at 0x100347b3c, Image(systemName:) + Weight.medium at
    /// 0x100347bdc-be4, 17.0 at 0x100347c18, _FrameLayout(width: 20, height:
    /// nil, .center) at 0x100347ca4-cb4, 3.0 at 0x100347cd4. The text closure
    /// (0x10034fc80): title = Font.custom("HiraginoSans-W6", fixedSize:
    /// (small ? 13 : 14.5) * Studio.textScale) — 14.5/13 at 0x10034fd94-9c,
    /// the ×textScale fmul at 0x10034fda8 (textScale is the AppModel-driven
    /// global at 0x10076b828); detail = Font.system(size: small ? 12 : 13)
    /// (0x10034feb4-b8) + .fixedSize(horizontal: false, vertical: true).
    private func point(_ icon: String, _ title: String, _ description: String, small: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Studio.serif)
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
    /// “Add Another Folder…” button, FolderPicker.
    private var folders: some View {
        VStack(alignment: .leading, spacing: 18) {
            CapsLabel(text: "2 of 3", color: Studio.muted)
            MixedTitle(before: "Which folders ", accent: "need care?", after: "", size: 32,
                       localizesAccent: true, translated: true)
            Text("File Florist sorts the loose files at the top of each folder. Folders inside are left as they are, and so are code projects.")
                .font(.custom("HiraginoSans-W5", fixedSize: 12.5 * Studio.textScale))
                .foregroundStyle(Studio.muted)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            // The rows (VStack(alignment: .center) { ForEach(offered) {
            // FolderChoice } }, 0x10034a57c/0x10034a5fc) and then the
            // "Add Another Folder…" Button<Label> (0x10034a410) as a direct
            // child of the leading-aligned page stack — leading, not centred.
            FolderPicker(chosen: $chosen, extra: $extra, automatic: $automatic)
            Button {
                addFolder()
            } label: {
                Label("Add Another Folder…", systemImage: "plus")
            }
            .buttonStyle(PillButtonStyle())
        }
    }

    /// The page's "Add Another Folder…" action (0x10034b3a4 → the folder
    /// chooser; our AppModel.addFolder opens the same panel).
    private func addFolder() {
        _model.addFolder()
    }

    // MARK: page four — how to sort

    /// Evidence (howToSort tree 0x10034c594 + strings): TupleView<(
    /// VStack<(CapsLabel “2 of 2”, MixedTitle)>, fixedSize{HStack{SortChoice…}},
    /// studioCard{frame{padding{VStack{point(small: true) ×2}}}})> — the
    /// “Good to know” card holds the two small points. The two SortChoice
    /// rows come from the parent with chosen/pick bound to `automatic`
    /// (fieldmd: the row struct is stateless).
    private var howToSort: some View {
        VStack(alignment: .leading, spacing: 18) {
            CapsLabel(text: "3 of 3", color: Studio.muted)
            MixedTitle(before: "How should it ", accent: "sort?", after: "", size: 32,
                       localizesAccent: true, translated: true)
            HStack(spacing: 14) {
                SortChoice(title: "Ask me first",
                           detail: "File Florist suggests a name and a folder for each file. You look them over and sort them when you like.",
                           symbol: "hand.draw",
                           chosen: !automatic,
                           pick: { automatic = false })
                SortChoice(title: "Sort as files arrive",
                           detail: "New downloads and screenshots are named and filed a moment after they land. Undo is always in History.",
                           symbol: "bolt.badge.clock",
                           chosen: automatic,
                           pick: { automatic = true })
            }
            .fixedSize()
            // Evidence (session 22, stage-07 VLM + cstrings): the panel's
            // header reads "GOOD TO KNOW" (letter-spaced caps) and carries
            // exactly two items — the upcoming lesson (graduationcap.fill,
            // cstring-adjacent to "A one-minute lesson comes next" @0x6cf070,
            // body @0x6cf090) and "Ask why" (questionmark.bubble @0x6cf110,
            // body @0x6cf120). The old magnifier/smart-rename pair belonged
            // elsewhere; both strings DO exist in the binary but not on this
            // page.
            VStack(alignment: .leading, spacing: 14) {
                CapsLabel(text: "Good to know", color: Studio.muted)
                // The original applies StudioCard as a modifier after the
                // content's own padding (session 32): padding → frame → card.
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
                    .padding(16)
                    .studioCard(radius: 16)
                .frame(maxWidth: 620, alignment: .leading)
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
                    withAnimation(Studio.pageIn) { page -= 1 }
                } label: {
                    Text("Back")
                }
                .buttonStyle(PillButtonStyle())
                .padding(.trailing, 12)
            }
            Spacer()
            HStack(spacing: 6) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Circle()
                        .fill(index == page ? Studio.accent : Studio.muted.opacity(0.4))
                        .frame(width: index == page ? 8 : 6,
                               height: index == page ? 8 : 6)
                }
            }
            Spacer()
            if locked, page == 0 {
                Button {
                    let picked = chosen.compactMap { url, on in on ? url : nil } + extra
                    _model.finishWelcome(folders: picked, automatic: automatic)
                    _model.practiseInTour()
                } label: {
                    Label("See It Work First", systemImage: "play.circle")
                        .foregroundStyle(Studio.onInk)
                }
                .buttonStyle(PillButtonStyle(prominent: true))
                .padding(.trailing, 12)
            }
            Button {
                advance()
            } label: {
                HStack(spacing: 6) {
                    Text(page == 0 ? "Begin" : page == pageCount - 1 ? "Start Sorting" : "Next")
                    // Evidence (stage-07): "Start Sorting" carries the flower
                    // icon (Bloom) before its text; Begin (page 0) does not.
                    if page == pageCount - 1 {
                        Bloom(size: 12, open: true)
                    }
                }
            }
            .buttonStyle(PillButtonStyle(prominent: !locked, large: true))
            .keyboardShortcut(.defaultAction)
            .disabled(page == 0 && locked)
        }
        // Evidence: the footer's own centered column — its elements END at
        // x≈790 on the 1024 runner window, not at the window edge, and the
        // dots center within it (active dot measured at x≈366).
        .frame(minWidth: 540, idealWidth: 556, maxWidth: 576)
    }

    /// What the advance button does: walk the pages, then hand the choices
    /// to the model — AppModel.finishWelcome(folders:automatic:) (symbol
    /// 10748, with its async closure #1) receives the checked folders plus
    /// the added ones, and the sort choice. Driven-run proof: the original's
    /// stage-08 window shows "Downloads" with the Auto-sort toggle ON and
    /// LESSON · 1 OF 10 already up — all three only happen through
    /// finishWelcome's folder selection + automaticSince + startTour.
    private func advance() {
        if page < pageCount - 1 {
            withAnimation(Studio.pageIn) { page += 1 }
        } else {
            let picked = FolderPicker.defaults.compactMap { entry -> URL? in
                let url = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(entry.name)
                return (chosen[url] ?? entry.on) ? url : nil
            }
            withAnimation(Studio.pageIn) {
                _model.finishWelcome(folders: picked + extra, automatic: automatic)
            }
        }
    }

    /// Whether the florist still needs a key (mirrors MainView.locked).
    private var locked: Bool {
        _model.access == .unlicensed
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

    var body: some View {
        Button(action: pick) {
            ZStack(alignment: .topTrailing) {
                VStack(alignment: .leading, spacing: 8) {
                    // Icon above the title (stage-07: the glyph leads the card).
                    Image(systemName: symbol)
                        .font(.system(size: 20))
                        .foregroundStyle(Studio.serif)
                    Text(title)
                        .font(.custom("HiraginoSans-W6", fixedSize: 14 * Studio.textScale))
                        .foregroundStyle(Studio.ink)
                    Text(detail)
                        .font(.system(size: 12.5 * Studio.textScale, design: .serif))
                        .foregroundStyle(Studio.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .frame(maxWidth: 260, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Studio.card))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(chosen ? Studio.accent : Studio.cardBorder,
                                  style: StrokeStyle(lineWidth: 1)))
                // The top-right badge: a filled orange check when selected,
                // an empty radio circle otherwise (stage-07 pixel pass).
                if chosen {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Studio.accent)
                        .padding(8)
                } else {
                    Circle()
                        .strokeBorder(Studio.muted.opacity(0.5), lineWidth: 1)
                        .frame(width: 15, height: 15)
                        .padding(8)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

/// The folder picker of the welcome (shares WelcomeView's file).
struct FolderPicker: View {
    @Binding var chosen: [URL: Bool]
    @Binding var extra: [URL]
    @Binding var automatic: Bool
    @Environment(AppModel.self) private var _model

    /// The three default folders the onboarding page offers, in card order
    /// (stage-06 screenshot: Downloads, Desktop, Documents), with the first
    /// two pre-checked — the filled check circles — and Documents unchosen.
    static let defaults: [(name: String, on: Bool)] = [
        ("Downloads", true), ("Desktop", true), ("Documents", false)
    ]

    var body: some View {
        VStack(spacing: 12) {
            ForEach(Self.defaults, id: \.name) { entry in
                let url = URL(fileURLWithPath: NSHomeDirectory())
                    .appendingPathComponent(entry.name)
                Button {
                    chosen[url] = !(chosen[url] ?? entry.on)
                } label: {
                    HStack(spacing: 12) {
                        // Solid warm-brown folder glyph (stage-06: filled
                        // rounded folder with tab, serif tone).
                        Image(systemName: "folder.fill")
                            .font(.system(size: 17))
                            .foregroundStyle(Studio.serif)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(entry.name)
                                .font(.custom("HiraginoSans-W6",
                                              fixedSize: 13 * Studio.textScale))
                                .foregroundStyle(Studio.ink)
                            // Evidence: "Already neat" is a real localization
                            // key (de/es/hi/ja carry translations; the English
                            // build renders the key itself) — the subtitle a
                            // folder wears when nothing loose is waiting.
                            Text("Already neat")
                                .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                                .foregroundStyle(Studio.muted)
                        }
                        Spacer()
                        Image(systemName: (chosen[url] ?? entry.on) ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 15))
                            .foregroundStyle((chosen[url] ?? entry.on) ? Studio.accent : Studio.muted.opacity(0.5))
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Studio.card))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
