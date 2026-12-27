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
    // Evidence (stage-07 pixel pass): "Sort as files arrive" is the DEFAULT
    // selection — the arrive card wears the orange border + filled check
    // before any tap, and stage-08's sidebar shows Auto-sort ON.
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
                // Evidence (body mangle + no double constants anywhere in
                // Welcome.o): the frame is the 9-param overload with ALL SIX
                // dimension parameters nil — i.e. the plain
                // `.frame(alignment:)` API — so the page column's width comes
                // from each page's own content (the picker's 620, the hello
                // card's 520), not a shared fixed frame.
                .frame(alignment: .center)
                .transition(.opacity)
                .id(page)
                Spacer()
                footer
            }
            // Evidence (closure 0x100345e38): THREE padding modifiers with
            // 48 (.horizontal), 56 (.all) and 32 (.all) — 136pt of horizontal
            // inset in total, which is why the original's folder rows sit at
            // window x≈202-204 (session-22 pixel pass).
            .padding(.horizontal, 48)
            .padding(56)
            .padding(32)
        }
    }

    // MARK: page one — the hello

    /// Evidence: TupleView<(Bloom, VStack<(CapsLabel, MixedTitle)>,
    /// feature card, licence card?)>; Bloom sized 40 (0x100347980),
    /// MixedTitle 30pt (0x1003512b4), card paddings 18 (0x100346764/85c).
    private var hello: some View {
        VStack(spacing: 22) {
            Bloom(size: 40, open: true)
            VStack(spacing: 10) {
                CapsLabel(text: "Welcome to File Florist", color: Studio.muted)
                MixedTitle(before: "Your files, ", accent: "arranged", after: "", size: 30,
                           localizesAccent: true, translated: true)
            }
            StudioCard(radius: 14, highlighted: false) {
                VStack(spacing: 14) {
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
            }
            if locked {
                licenceCard
            }
        }
    }

    /// The licence card on the hello page (the Optional child of the hello
    /// tuple). Ground truth: CapsLabel, the key field with its Unlock button,
    /// then the receipt footnote with the Buy link.
    private var licenceCard: some View {
        StudioCard(radius: 14, highlighted: false) {
            VStack(alignment: .leading, spacing: 8) {
                CapsLabel(text: "Your licence key", color: Studio.muted)
                LicenceField()
                HStack(spacing: 0) {
                    Text("It's in your receipt email. Not bought yet? ")
                    Button("Buy File Florist") {
                        NSWorkspace.shared.open(URL(string: "https://fileflorist.com/#pricing")!)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Studio.accentText)
                    Text("(all sales are final, so try the demo first).")
                }
                .font(.system(size: 11.5 * Studio.textScale, design: .serif))
                .foregroundStyle(Studio.muted)
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 520, alignment: .leading)
        }
    }

    /// One feature row of the hello card.
    /// Evidence: point(_:_:_:small:) — HStack(alignment: .top, spacing: 14)
    /// { icon (font + foregroundStyle + frame(width: 20));
    /// VStack(alignment: .leading, spacing: 3) { title; description } }.
    private func point(_ icon: String, _ title: String, _ description: String, small: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: (small ? 11 : 16) * Studio.textScale))
                .foregroundStyle(Studio.serif)
                .frame(width: small ? 14 : 20)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.custom("HiraginoSans-W6", fixedSize: (small ? 11 : 14) * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Text(description)
                    .font(.system(size: (small ? 10 : 12.5) * Studio.textScale, design: .serif))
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
            MixedTitle(before: "Which folders ", accent: "need care?", after: "", size: 24,
                       localizesAccent: true, translated: true)
            Text("File Florist sorts the loose files at the top of each folder. Folders inside are left as they are, and so are code projects.")
                // Evidence: fmov d1, #13.5 @0x10034ab18 in the folders
                // getter — the explainer line is 13.5pt serif, not 12.5.
                .font(.system(size: 13.5 * Studio.textScale, design: .serif))
                .foregroundStyle(Studio.muted)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            FolderPicker(chosen: $chosen, extra: $extra, loose: $loose,
                         offered: offered)
                .frame(maxWidth: 620, alignment: .leading)
        }
        // Evidence (chosen's LazyState init @0x10034517c builds an EMPTY
        // dictionary literal; the rows' binding getter is `chosen[url] ??
        // false` @0x10034b0f4 — so the pre-checked look must be seeded at
        // runtime, and the folders page carries an async task closure
        // (yyYacfU0_ @0x10034b9b4) that walks `offered`): seed Downloads +
        // Desktop checked (stage-06: the two filled badges) and count each
        // folder's loose files.
        .task {
            if chosen.isEmpty {
                for url in offered {
                    chosen[url] = url.lastPathComponent != "Documents"
                }
            }
            await count()
        }
    }

    /// Loose-file counts per offered folder (count @0x10034b9b4's async
    /// helper, `count() async -> [URL]`): fills `loose` for the rows'
    /// subtitle states.
    private func count() async {
        for url in offered {
            let files = (try? FileManager.default.contentsOfDirectory(
                at: url, includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles])) ?? []
            loose[url] = files.filter { !($0.hasDirectoryPath) }.count
        }
    }

    // MARK: page four — how to sort

    /// Evidence (howToSort tree 0x10034c594 + strings): TupleView<(
    /// VStack<(CapsLabel “2 of 2”, MixedTitle)>, fixedSize{HStack{SortChoice…}},
    /// studioCard{frame{padding{VStack{point(small: true) ×2}}}})> — the
    /// “Good to know” card holds the two small points (search + Finder).
    private var howToSort: some View {
        VStack(alignment: .leading, spacing: 18) {
            CapsLabel(text: "3 of 3", color: Studio.muted)
            MixedTitle(before: "How should it ", accent: "sort?", after: "", size: 24,
                       localizesAccent: true, translated: true)
            HStack {
                SortChoice(automatic: $automatic)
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
                StudioCard(radius: 14, highlighted: false) {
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
                }
                .frame(maxWidth: 620, alignment: .leading)
            }
        }
    }

    // MARK: the footer

    /// Evidence: TupleView<(Back?, Spacer, dots, See-It-Work?, advance)> with
    /// the advance button carrying an optional Bloom and keyboardShortcut
    /// (.defaultAction). Session-22 pixel pass on the original stage-01:
    /// the dots render ONLY on the hello page — 4 dots, the first gold-active
    /// at x≈366, cluster x 363-430, centered between the footer column's left
    /// edge and the See-It-Work pill (x 569-690); the footer lives in its own
    /// centered column (elements end at x≈790, not the window edge), and the
    /// advance pill is disabled-gray while locked. Pages 2-4 show Back
    /// (x≈205-263) + Spacer + advance — no dots (their counter “N OF 3” rides
    /// in the content header instead).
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
            if page == 0 {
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
            } else {
                Spacer()
            }
            if locked, page == 0 {
                Button {
                    _model.welcomed = true
                    _model.practiseInTour()
                } label: {
                    Label("See It Work First", systemImage: "play.circle")
                        .foregroundStyle(Studio.muted)
                }
                .buttonStyle(PillButtonStyle())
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

    /// What the advance button does: walk the pages, then hand the choices to
    /// the model. Evidence (WelcomeView.finish @0x10034f584): on the last page
    /// the button calls the private finish(), which keeps only the offered
    /// folders whose `chosen` flag is true and calls
    /// AppModel.finishWelcome(folders:automatic:) — the run then lands on the
    /// FIRST chosen folder with the lesson already up (stage-08: the window
    /// title flips to "Downloads" as "LESSON · 1 OF 10" appears).
    private func advance() {
        if page < pageCount - 1 {
            withAnimation(Studio.pageIn) { page += 1 }
        } else {
            withAnimation(Studio.pageIn) { finish() }
        }
    }

    /// The handoff (finish @0x10034f584): offered folders filtered by the
    /// chosen dictionary (`chosen[url] == true`, a strict find-and-load in the
    /// disassembly), plus the sorting choice from the last page.
    private func finish() {
        _model.finishWelcome(folders: offered.filter { chosen[$0] == true },
                              automatic: automatic)
    }

    /// The folders the picker offers beyond the home defaults: the extras
    /// added with "Add Another Folder…". Evidence (offered @0x1003456c4 +
    /// suggested @0x100345448): offered = suggested + extra, where suggested
    /// reads AppModel.defaultFolders() (the static at 0x10008aa38).
    private var offered: [URL] { suggested + extra }
    private var suggested: [URL] { AppModel.defaultFolders() }

    /// Whether the florist still needs a key (mirrors MainView.locked).
    private var locked: Bool {
        _model.access == .unlicensed
    }
}

/// The choice of how to arrange files (welcome's last page).
/// Evidence: type SortChoice shares WelcomeView's file discriminator; the
/// tree is HStack{(SortChoice…)} wrapped in fixedSize; strings "Ask me first"
/// / "Sort as files arrive" (0x6cf210) with their descriptions. Stage-07
/// screenshot: "Sort as files arrive" is the DEFAULT selection — orange
/// border + filled orange checkmark badge at the card's top-right — and
/// each card stacks icon ABOVE title with an empty radio circle at the
/// top-right when unselected. The advance button carries a flower icon.
struct SortChoice: View {
    @Environment(AppModel.self) private var _model
    /// The two cards write the view's `automatic` State (stage-08: the
    /// finished welcome carries the choice into the Auto-sort switch ON).
    @Binding var automatic: Bool

    var body: some View {
        HStack(spacing: 14) {
            choice(true, icon: "hand.draw", title: "Ask me first",
                   text: "File Florist suggests a name and a folder for each file. You look them over and sort them when you like.")
            choice(false, icon: "bolt.badge.clock", title: "Sort as files arrive",
                   text: "New downloads and screenshots are named and filed a moment after they land. Undo is always in History.")
        }
    }

    private func choice(_ isAsk: Bool, icon: String, title: String, text: String) -> some View {
        // Evidence (stage-07): the ARRIVE card is selected first — the
        // onboarding defaults to automatic sorting ("Sort as files arrive"
        // = automatic true). The selected card shows the orange border +
        // filled orange check badge; the unselected shows the radio circle.
        let selected = isAsk == !automatic
        return Button {
            automatic = !isAsk
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(alignment: .leading, spacing: 8) {
                    // Icon above the title (stage-07: the glyph leads the card).
                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundStyle(Studio.serif)
                    Text(title)
                        .font(.custom("HiraginoSans-W6", fixedSize: 14 * Studio.textScale))
                        .foregroundStyle(Studio.ink)
                    Text(text)
                        .font(.system(size: 12.5 * Studio.textScale, design: .serif))
                        .foregroundStyle(Studio.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .frame(maxWidth: 260, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Studio.card))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? Studio.accent : Studio.cardBorder,
                                  style: StrokeStyle(lineWidth: 1)))
                // The top-right badge: a filled orange check when selected,
                // an empty radio circle otherwise (stage-07 pixel pass).
                if selected {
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

/// The folder picker of the welcome (shares WelcomeView's file). Evidence
/// (folders tree @0x10034b9b4's getter): the page's second column is
/// VStack<(ForEach<[URL], FolderChoice>, Button<Image>.buttonStyle(Pill))> —
/// one FolderChoice row per offered URL, then the add button.
struct FolderPicker: View {
    @Binding var chosen: [URL: Bool]
    @Binding var extra: [URL]
    @Binding var loose: [URL: Int]
    let offered: [URL]
    @Environment(AppModel.self) private var _model

    var body: some View {
        VStack(spacing: 12) {
            ForEach(offered, id: \.self) { url in
                FolderChoice(url: url, chosen: Binding(
                    get: { chosen[url] ?? false },
                    set: { chosen[url] = $0 }
                ), loose: loose[url])
            }
            Button {
                // The original opens the folder-choosing sheet here
                // (addFolder @0x10034e… is async in the original — the
                // NSOpenPanel run; extras land in `extra`).
                _model.addFolder()
            } label: {
                Label("Add Another Folder…", systemImage: "plus")
            }
            .buttonStyle(PillButtonStyle())
            .frame(maxWidth: 620, alignment: .leading)
        }
    }
}

/// One offered folder of the welcome's picker (FolderChoice in the binary,
/// @0x1002ee6e4's file-private view). Evidence (body mangle @0x100351d1c):
/// HStack<(icon Image.font.foregroundStyle inside frame(width:height:),
/// VStack<(Text name, Text count.contentTransition)>, Spacer, Image
/// .foregroundStyle)>.padding.padding.contentShape(Rectangle, eoFill: false)
/// — the whole row is the hit area. Pixel ground truth (stage-06): white
/// card rows with ~14pt corners; the checked rows wear a thin warm border;
/// solid ochre folder glyph; filled badge with WHITE check when chosen,
/// thin gray ring when not.
private struct FolderChoice: View {
    let url: URL
    @Binding var chosen: Bool
    let loose: Int?

    var body: some View {
        Button {
            chosen.toggle()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "folder.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(Studio.serif)
                    .frame(width: 24, height: 20, alignment: .center)
                VStack(alignment: .leading, spacing: 1) {
                    Text(url.lastPathComponent)
                        .font(.custom("HiraginoSans-W6",
                                      fixedSize: 13 * Studio.textScale))
                        .foregroundStyle(Studio.ink)
                    Text(subtitle)
                        .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                        .foregroundStyle(Studio.muted)
                        .contentTransition(.numericText())
                }
                Spacer()
                // The trailing badge: filled brown circle with a white
                // checkmark when chosen (stage-06), thin gray ring when not.
                Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 17))
                    .foregroundStyle(chosen ? Studio.accent : Studio.muted.opacity(0.5))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Studio.card))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(chosen ? Studio.accent.opacity(0.55) : Studio.cardBorder,
                              style: StrokeStyle(lineWidth: 1)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// The count line under a folder's name. Evidence (the (String, Int)
    /// closure @0x100351d1c): nil → "macOS hasn't allowed this folder yet"
    /// (cstring 0x1006cf2a0), 0 → "Already neat" (small-string), 1 →
    /// "1 loose file", n → "%@ loose files" — all localized keys.
    private var subtitle: String {
        switch loose {
        case .none: return "macOS hasn't allowed this folder yet"
        case .some(0): return "Already neat"
        case .some(1): return "1 loose file"
        case .some(let n): return "\(n) loose files"
        }
    }
}
