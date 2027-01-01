import CoreServices
import SwiftUI
import TidyCore

// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/SearchView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

enum SearchStyle: String, CaseIterable {
    case smart
    case classic
}

/// The sheet that offers to split one scanned PDF into several, one per
/// document found in it. Evidence: body 0x10025c73c (Tidy/SearchView.swift,
/// executor checks cite lines 273-304) — VStack(alignment: .leading
/// 0x10025c7a8, spacing: 16.0 0x10025c7ac) { header; rows; note; buttons }
/// .padding(24) (Edge.all 0x10025c7dc, _all 24 0x10025c7e4) .frame(width:
/// 480.0, alignment: .center) (_FrameLayout 0x10025c848) .background {
/// StudioCanvas() } (the canvasDrawnBehind keypath 0x10060fb08 + center
/// 0x10025c864-0x10025c920). Header (closure #1 0x10025d010): HStack(alignment:
/// .center 0x10025cb24, spacing: 12.0 0x10025cb28) { Bloom(size: 40.0, open:
/// true) (0x10025d0f0-0x10025d0fc); MixedTitle.around("This scan holds %@",
/// offer.parts.count.description, size: 24.0) (the 28-byte literal
/// 0x1006cb040, description 0x10025d198, 24.0 0x10025d1ac) }. Rows: VStack(
/// alignment: .leading 0x10025cb5c, spacing: 8.0 0x10025cb60) { ForEach(Array(
/// offer.parts.enumerated()), id: \.offset) (0x10025cbe4-0x10025cc10) {
/// row } } — row (0x10025d2b0 / 0x10025d538): HStack(alignment: .center
/// 0x10025d348) { Image(systemName: "doc.text" 0x10025d640).foregroundStyle(
/// accentText 0x100775ce0); Text(part.title) (Text(String) 0x10025d69c)
/// .font(.system(size: 13.5 × textScale, weight: .semibold)) (0x10025d6b4-
/// 0x10025d700).foregroundStyle(ink 0x10025d770); Spacer(); Text(pages.count
/// == 1 ? "page \(lower)" : "pages \(lower)–\(upper)") (0x10025d7d4-
/// 0x10025d8d8; "–" is E2 80 93) .font(.system(size: 12 × textScale))
/// (0x10025d924).foregroundStyle(muted 0x10025d9c4) }.padding(10) (0x10025d3c4-
/// 0x10025d3d0).studioCard(radius: 10.0 0x10025d4a0, highlighted: false). Note:
/// Text("Each becomes its own PDF next to “\(offer.url.lastPathComponent)”,
/// which is set aside in “\(Cleanup.folderName)”." — literals 0x1006cafd0 (36
/// bytes), 0x1006cb000 (30), 0x1006cb020 (24); lastPathComponent 0x10025cc58,
/// Cleanup.folderName 0x10025cc88) .font(.callout) (0x10025cd10).foregroundStyle(
/// muted 0x100775cc8). Buttons (closure #3 0x10025dbf0): HStack(alignment:
/// .center 0x10025cdc4) { Button("Cancel") { model.splitOffer = nil } (the
/// action 0x10025e214, keypath \\.splitOffer 0x10060fba8).keyboardShortcut(
/// .cancelAction 0x10025deec); Spacer(); Button("Split into \(offer.parts.
/// count) Files") { model.split(offer) } (0x10025e454).keyboardShortcut(
/// .defaultAction 0x10025e08c) }.buttonStyle(PillButtonStyle) (0x10025e120).
struct SplitSheet: View {
    @Environment(AppModel.self) private var model
    let offer: SplitOffer
    init(offer: SplitOffer) {
        self.offer = offer
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                Bloom(size: 40, open: true)
                MixedTitle.around("This scan holds %@", offer.parts.count.description, size: 24)
            }
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(offer.parts.enumerated()), id: \.offset) { _, part in
                    HStack(alignment: .center) {
                        Image(systemName: "doc.text")
                            .foregroundStyle(Studio.accentText)
                        Text(part.title)
                            .font(.system(size: 13.5 * Studio.textScale, weight: .semibold))
                            .foregroundStyle(Studio.ink)
                        Spacer()
                        Text(part.pages.count == 1
                             ? "page \(part.pages.lowerBound)"
                             : "pages \(part.pages.lowerBound)–\(part.pages.upperBound)")
                            .font(.system(size: 12 * Studio.textScale))
                            .foregroundStyle(Studio.muted)
                    }
                    .padding(10)
                    .studioCard(radius: 10, highlighted: false)
                }
            }
            Text("Each becomes its own PDF next to “\(offer.url.lastPathComponent)”, which is set aside in “\(Cleanup.folderName)”.")
                .font(.callout)
                .foregroundStyle(Studio.muted)
            HStack(alignment: .center) {
                Button("Cancel") { model.splitOffer = nil }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Split into \(offer.parts.count) Files") { model.split(offer) }
                    .keyboardShortcut(.defaultAction)
            }
            .buttonStyle(PillButtonStyle())
        }
        .padding(24)
        .frame(width: 480, alignment: .center)
        .background { StudioCanvas() }
    }
}

// Tidy/SearchView.swift — the search page. Every body below is decoded from
// the original binary (addresses cite the arm64 listing):
//   body 0x100252adc: `let query = model.searchText.trimmingCharacters(in:
//   .whitespacesAndNewlines)` (searchText 0x10075e838, CharacterSet
//   0x100252eb4/0x100252ed0), `let results = model.searchResults` (0x10075e840),
//   `let among = results.map(\.url)` (the two [URL] loops 0x100252cac/0x100252d90
//   copy each hit's first field, URL value witness 0x1005f6458), then
//   ScrollView(.vertical, showsIndicators: true) { closure 0x100253158 }
//   (0x100252f0c-0x100252f54), `.background { StudioCanvas() }` (the
//   _BackgroundModifier store 0x100252f78-0x100253008: keypath
//   \.canvasDrawnBehind 0x10060fb08 + Alignment.center),
//   .toolbarBackgroundVisibility(.hidden, for: .windowToolbar) (0x10025308c,
//   the placement array 0x100253028-0x100253064) and .toolbar(removing: .title)
//   (0x100253108).
//   closure 0x100253158: LazyVStack(alignment: .leading 0x100253288, spacing:
//   14.0 0x100253344, pinnedViews: []) { closure 0x100253710 } (init 0x100253354)
//   .padding(.horizontal, 40) (0x100253358-0x100253368) .padding(.top, 26)
//   (0x1002533a8-0x1002533b4) .padding(.bottom, 44) (0x1002533f4-0x100253404)
//   .frame(maxWidth: 960) (FlexFrameLayout 0x10025348c: maxWidth 0x408e… some,
//   the rest nil) .frame(maxWidth: .infinity) (0x100253534) .animation(
//   Studio.settle, value: among) (once token 0x100775c90, the [URL] copy
//   0x1002535b0-0x100253680).
//   closure 0x100253710 returns TupleView<(header.padding(.bottom, 8),
//   CommandCard?.transition, pausedAnswers?, AnswerCard?.transition, ForEach)>:
//   `if let command = model.command { CommandCard(command: command, hits:
//   results).transition(.opacity.combined(with: .offset(x: 0, y: 8))) }`
//   (0x100253ae8-0x100253c64: _command 0x10075e868, nil is word1 == 0);
//   `if model.access != .licensed, !model.folders.contains(
//   PracticeFiles.folder(for: model.profile)), model.command == nil,
//   FileQuestions.isQuestion(query) { pausedAnswers }` (0x100253ce0-0x1002544fc:
//   the access test `tst w0, #0xff` 0x100253ce4, the URL == loop 0x100253d9c,
//   isQuestion 0x1002544f4); `if model.answering || model.answer != nil {
//   AnswerCard(answer: model.answer!, question: query) .transition(…) }`
//   (0x100253f50-0x1002541b8: _answering 0x10075e860, _answer 0x10075e858);
//   ForEach(Array(results.enumerated()), id: \.element.id) { offset, hit in
//   SearchRow(hit: hit, among: among) .transition(.asymmetric(insertion:
//   .opacity.combined(with: .offset(x: 0, y: 10)).combined(with: .scale(0.98,
//   anchor: .top)), removal: .opacity)) .animation(Studio.settle.delay(
//   Double(min(offset, 12)) * 0.03), value: among) } (0x1002541cc-0x100254258,
//   row closure 0x1002568f4: offset 10.0 0x100256a60, scale 0.98 anchor .top
//   0x100256a94-0x100256ab0, min(offset, 12) * 0.03 0x100256b1c-0x100256b44).
struct SearchView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let query = model.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let results = model.searchResults
        let among = results.map(\.id)
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: 14) {
                header(query, results)
                    .padding(.bottom, 8)
                if let command = model.command {
                    CommandCard(command: command, hits: results)
                        .transition(.opacity.combined(with: .offset(x: 0, y: 8)))
                }
                if model.access != .licensed,
                   !model.folders.contains(PracticeFiles.folder(for: model.profile)),
                   model.command == nil,
                   FileQuestions.isQuestion(query) {
                    pausedAnswers
                }
                if model.answering || model.answer != nil {
                    AnswerCard(answer: model.answer, question: query)
                        .transition(.opacity.combined(with: .offset(x: 0, y: 8)))
                }
                ForEach(Array(results.enumerated()), id: \.element.id) { offset, hit in
                    SearchRow(hit: hit, among: among)
                        .transition(.asymmetric(
                            insertion: .opacity
                                .combined(with: .offset(x: 0, y: 10))
                                .combined(with: .scale(scale: 0.98, anchor: .top)),
                            removal: .opacity))
                        .animation(Studio.settle.delay(Double(min(offset, 12)) * 0.03),
                                   value: among)
                }
            }
            .padding(.horizontal, 40)
            .padding(.top, 26)
            .padding(.bottom, 44)
            .frame(maxWidth: 960)
            .frame(maxWidth: .infinity)
            .animation(Studio.settle, value: among)
        }
        .background { StudioCanvas() }
        // Session 35: every page sets its OWN window title (navigationTitle
        // call sites: FolderView 0x100112398, HistoryView 0x100179b54 + the
        // subtitle 0x100179be8, FileMapView 0x1000fc3a4 "File Map", InsightsView
        // 0x10018d478 "Insights", OverviewView 0x1001f63f8 "Today", BrowserView
        // 0x1000a3c00 FileManager.displayName(atPath: location.path), KeyPage
        // 0x100244b30 "File Florist", SpendingView 0x1002bf7e8 "Spending",
        // InsightDetailView 0x10019e0f8 insight.title; each preceded by
        // toolbarBackgroundVisibility(.hidden, for: .windowToolbar) [0x100179a38
        // etc., Visibility 2] then toolbar(removing: .title) [0x100179ab8 etc.]).
        // MainView sets no title itself (navscan over all 147k symbols).
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)   // 0x10025308c
        .toolbar(removing: .title)                                     // 0x100253108
    }

    // The page's heading block — closure 0x1002545c8: VStack(alignment:
    // .leading, spacing: 10.0 0x100253a10) { title row 0x100254c90; if
    // !model.searchUnderstood.isEmpty (0x10075e848) { chips 0x10025557c }; if
    // !results.isEmpty (count at buffer+0x10, 0x100254830) { Text(caption(
    // results.count)) .font(.system(size: 13 × textScale)) (0x1002548f8) } }
    // .padding(.bottom, 8) (Edge.Set.bottom + EdgeInsets._all(8) 0x100253a54).
    private func header(_ query: String, _ results: [SearchHit]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            titleRow(query, results)
            if !model.searchUnderstood.isEmpty {
                HStack(alignment: .center, spacing: 6) {   // 0x100254840-0x100254844
                    Text("Looking for")
                        .font(.system(size: 12 * Studio.textScale))
                        .foregroundStyle(Studio.muted)        // 0x100775cc8
                    ForEach(model.searchUnderstood, id: \.self) { chip in   // 0x1002558c4
                        Text(chip)
                            .font(.system(size: 11.5 * Studio.textScale, weight: .semibold))
                            .foregroundStyle(Studio.serif)     // 0x100775cf0
                            .padding(.horizontal, 9)             // 0x100255c44
                            .frame(height: 22, alignment: .center)
                            .background(Studio.glow.opacity(0.7), in: Capsule())
                    }
                }
            }
            if !results.isEmpty {
                Text(caption(results.count))
                    .font(.system(size: 13 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
        }
    }

    // Closure 0x100254c90: HStack { if model.answer != nil || model.command !=
    // nil { MixedTitle(before: "", accent: <saved title>, after: "", size: 34,
    // localizesAccent: false, translated: false) (0x100254fd8) } else {
    // MixedTitle.around(results.isEmpty ? (model.searching ? "Files about %@" :
    // "Nothing about %@") : "Files about %@", query, size: 34) (0x1002552d4,
    // static around 0x1002df564) }; Spacer(); Button { NSWorkspace.shared.
    // showSearchResults(forQueryString: query) } (action 0x1002553e0, selector
    // 0x1005ff260) label: { Label("Search in Finder", systemImage:
    // "magnifyingglass") } (0x1002554b4).buttonStyle(PillButtonStyle())
    // .help("The same search in Finder, as Spotlight does it") }.
    private func titleRow(_ query: String, _ results: [SearchHit]) -> some View {
        HStack {
            if model.answering || model.answer != nil || model.command != nil {
                MixedTitle(before: "", accent: query, after: "", size: 34,
                           localizesAccent: false, translated: false)
            } else if results.isEmpty {
                MixedTitle.around(model.searching ? "Files about %@" : "Nothing about %@",
                                  query, size: 34)
            } else {
                MixedTitle.around("Files about %@", query, size: 34)
            }
            Spacer()
            Button {
                NSWorkspace.shared.showSearchResults(forQueryString: query)
            } label: {
                Label("Search in Finder", systemImage: "magnifyingglass")
            }
            .buttonStyle(PillButtonStyle())
            .help("The same search in Finder, as Spotlight does it")
        }
    }

    /// The one-line status under the heading. Evidence: caption 0x100255ec8 —
    /// a `[String]` (buffer created 0x1002560a4) holding `model.searching ?
    /// "Looking…" (small string 0x100255f78-0x100255f8c) : count > 0 ?
    /// (searchStyle == .smart ? "Only files that really match, best first.
    /// Double-click to open." (0x1006cb100) : "Every file with those words in
    /// its name or text." (0x1006cb0a0)) : (searchStyle == .smart ? "Try
    /// saying what it is or shows: “selfies from March”, “uber receipt”, “the
    /// lease”." (0x1006cb170, 94 bytes) : "No file has those words in its name
    /// or text." (0x1006cb140))`; then `if let indexing = model.indexing {
    /// parts.append("Still reading \(indexing.total - indexing.done) files, so
    /// more may appear.") }` (0x100256110-0x1002561e8: _indexing 0x10075e890,
    /// nil tag 1 at +0x10, `subs x8, x22, x21` = total - done, the literals
    /// "Still reading " and 0x1006cb170-prefixed " files, so more may appear.")
    /// and `parts.joined(separator: " ")` (0x1005f9398, the " " small string
    /// 0x100256234).
    private func caption(_ count: Int) -> String {
        var parts = [
            model.searching ? "Looking…"
                : count > 0
                    ? (model.searchStyle == .smart
                       ? "Only files that really match, best first. Double-click to open."
                       : "Every file with those words in its name or text.")
                    : (model.searchStyle == .smart
                       ? "Try saying what it is or shows: “selfies from March”, “uber receipt”, “the lease”."
                       : "No file has those words in its name or text.")
        ]
        if let indexing = model.indexing {
            parts.append("Still reading \(indexing.total - indexing.done) files, so more may appear.")
        }
        return parts.joined(separator: " ")
    }

    // Closure 0x1002562c0 (inside the `if` at 0x1002544f0): HStack(alignment:
    // .center, spacing: 12.0 0x100254504) { Image(systemName:
    // "apple.intelligence" (0x1006c7210)).foregroundStyle(Studio.accentText
    // 0x100775ce0); Text("Answers from your files are paused after the free
    // week." (0x1006cb060)).font(.system(size: 13 × textScale)).foregroundStyle(
    // Studio.ink 0x10076b890); Spacer(); Button("Keep File Florist") {
    // model.needsPro(.askFiles) } (action 0x100256844: needsPro(Feature?) with
    // the tag byte 1 = .askFiles).buttonStyle(PillButtonStyle()) } .padding(14)
    // (Edge.Set.all + _all(14) 0x10025453c-0x100254548) .studioCard(radius: 16,
    // highlighted: false) (0x1002545a8-0x1002545b0).
    private var pausedAnswers: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "apple.intelligence")
                .foregroundStyle(Studio.accentText)
            Text("Answers from your files are paused after the free week.")
                .font(.system(size: 13 * Studio.textScale))
                .foregroundStyle(Studio.ink)
            Spacer()
            Button("Keep File Florist") {
                _ = model.needsPro(.askFiles)
            }
            .buttonStyle(PillButtonStyle())
        }
        .padding(14)
        .studioCard(radius: 16, highlighted: false)
    }
}

/// One result card. Evidence: fieldmd 'Tidy.(SearchRow in _0E62B3AB…)' —
/// _model, hit: SearchHit, among: [URL], __hovering: LazyState<Bool>.
/// body 0x100259010: HStack(alignment: .center 0x100259264, spacing: 14.0
/// 0x100259268) { closure 0x100259760 }.padding(12) (0x10025929c-0x1002592a8)
/// .studioCard(radius: 16.0, highlighted: hovering) (0x1002592fc-0x100259334)
/// .contentShape(Rectangle()) .onHover { hovering = $0 } (_HoverRegionModifier,
/// closure #2 0x10025b770 / its setter body 0x10025b864) .onTapGesture(count:
/// 2) { model.preview(hit.item.id, among: among, at: hit.moment) } (0x1002594b0,
/// closure #3 0x10025b940: the moment tag 0x10025b9ec) .contextMenu { FileMenu(
/// url: hit.item.id, among: among) } (0x100259568, closure #4 0x10025ba20)
/// .accessibilityElement(children: .combine) (0x1002595d0) .accessibilityAction(
/// named: "Open") { model.preview(hit.item.id, among: among, at: nil) }
/// (0x1002596f8, closure #5 0x10025bb50).
struct SearchRow: View {
    @Environment(AppModel.self) private var model
    let hit: SearchHit
    let among: [URL]
    // fieldmd says LazyState<Bool>; @LazyState is not an attribute on the CI's
    // Xcode 26.6 (unknown-attribute); kept as @State for CI-green.
    @State private var hovering = false

    var body: some View {
        content
            .padding(12)
            .studioCard(radius: 16, highlighted: hovering)
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
            .onTapGesture(count: 2) {
                model.preview(hit.item.id, among: among, at: hit.moment)
            }
            .contextMenu {
                FileMenu(url: hit.item.id, among: among)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAction(named: "Open") {
                model.preview(hit.item.id, among: among, at: nil)
            }
    }

    // Closure 0x100259760: FileTile(url: hit.item.id, size: 46.0 0x100259ae4)
    // and VStack(alignment: .leading 0x100259afc, spacing: 4.0 0x100259b00) {
    // title row 0x10025a03c }, Spacer(), the folder chip Button (action 0x10025c534:
    // NSWorkspace.shared.activateFileViewerSelectingURLs([hit.item.id]);
    // label FolderChip(name: hit.item.id.deletingLastPathComponent().
    // lastPathComponent (0x100259b44/0x100259b4c), category: hit.item.category ??
    // .other (the 22 → 21 remap 0x100259b7c-0x100259b88))).buttonStyle(
    // PlainButtonStyle()) .help("Show in Finder") .accessibilityLabel("Show in
    // Finder") .opacity(hovering ? 1 : 0.35) (0x100259e58-0x100259e6c).
    private var content: some View {
        HStack(alignment: .center, spacing: 14) {
            FileTile(url: hit.item.id, size: 46)
            VStack(alignment: .leading, spacing: 4) {
                titleRow
                if !hit.item.summary.isEmpty {           // 0x10025a204-0x10025a224
                    Text(hit.item.summary)
                        .font(.system(size: 12.5 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                        .lineLimit(2)                   // keypath \.lineLimit 0x100610170, value 2 (0x10025a3b8)
                }
                if !hit.reasons.isEmpty {                // 0x10025a3f8-0x10025a404
                    HStack(alignment: .center, spacing: 5) {   // 0x10025a408-0x10025a40c
                        ForEach(hit.reasons.prefix(min(hit.reasons.count, 3)), id: \.self) { reason in
                            Text(reason)
                                .font(.system(size: 10.5 * Studio.textScale, weight: .medium))
                                .foregroundStyle(Studio.serif)      // 0x100775cf0
                                .padding(.horizontal, 7)             // 0x10025b290
                                .frame(height: 18, alignment: .center)   // 0x10025b314
                                .background(Studio.cardBorder, in: Capsule())   // 0x100775cb8
                        }
                    }
                }
            }
            Spacer()
            Button {
                NSWorkspace.shared.activateFileViewerSelecting([hit.item.id])
            } label: {
                FolderChip(name: hit.item.id.deletingLastPathComponent().lastPathComponent,
                           category: hit.item.category ?? .other)
            }
            .buttonStyle(.plain)
            .help("Show in Finder")
            .accessibilityLabel("Show in Finder")
            .opacity(hovering ? 1 : 0.35)
        }
    }

    // Closure 0x10025a624: HStack(alignment: .center, spacing: 6.0 0x10025a1c8)
    // { Text(hit.item.id.lastPathComponent (0x10025a7d8)).font(.system(size: 14 ×
    // textScale, weight: .semibold (0x1005f84c8))).foregroundStyle(Studio.ink
    // 0x10076b890).lineLimit(1) (keypath 0x100610170).truncationMode(.middle)
    // (keypath 0x1006101d0, Text.TruncationMode.middle 0x100754f98); if
    // !hit.item.upcoming.isEmpty (SearchItem field 14, 0x10025a9cc-0x10025a9f0)
    // { Image(systemName: "arrow.right").font(.system(size: 10 × textScale)).
    // foregroundStyle(Studio.muted 0x100775cc8); Text(hit.item.upcoming).font(
    // .system(size: 14 × textScale, weight: .medium (0x1005f84b0))).foregroundStyle(
    // Studio.accentText 0x100775ce0).lineLimit(1) } }.
    private var titleRow: some View {
        HStack(alignment: .center, spacing: 6) {
            Text(hit.item.id.lastPathComponent)
                .font(.system(size: 14 * Studio.textScale, weight: .semibold))
                .foregroundStyle(Studio.ink)
                .lineLimit(1)
                .truncationMode(.middle)
            if !hit.item.upcoming.isEmpty {
                Image(systemName: "arrow.right")
                    .font(.system(size: 10 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                Text(hit.item.upcoming)
                    .font(.system(size: 14 * Studio.textScale, weight: .medium))
                    .foregroundStyle(Studio.accentText)
                    .lineLimit(1)
            }
        }
    }
}

/// The answer card shown while the model answers or once it has. Evidence:
/// fieldmd 'Tidy.(AnswerCard in _0E62B3AB…)' (0x1006bda78) — _model, answer:
/// TidyCore.FileQuestions.Answer?, question: String; the page passes
/// `AnswerCard(answer: model.answer, question: query)` (0x100254058-0x1002540c0).
/// body 0x100256bdc: VStack(alignment: .leading 0x100256c4c, spacing: 12.0
/// 0x100256c50) { closure 0x100256d9c }.padding(18) (0x100256c80-0x100256c8c)
/// .frame(maxWidth: .infinity, alignment: .leading) (0x100256ccc-0x100256d10)
/// .studioCard(radius: 16.0, highlighted: …) (0x100256d5c). The content:
/// header row 0x100257b9c — HStack(alignment: .center, spacing: 8.0) {
/// Image(systemName: "apple.intelligence" (18 bytes, 0x1006c7210)).
/// foregroundStyle(Studio.accentText 0x100775ce0); CapsLabel(text: "From your
/// files", color: Studio.serif 0x100775cf0) (the small string 0x100257cb4-
/// 0x100257cd0); Spacer(); DottedRing(dots: 8, size: 13.0, spinning: true)
/// shown while `answer == nil` (0x100257c68: the nil word at +0x18) }; then
/// `if let answer, !answer.text.isEmpty { Text(answer.text).font(.custom(
/// "HiraMinProN-W3", fixedSize: 19.0)) (0x1002570e4-0x100257108).foregroundStyle(
/// Studio.ink).textSelection(.enabled) (0x100257220); if !answer.sources.isEmpty
/// { ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 8.0) {
/// ForEach(answer.sources, id: \.self) { url in FileTile(url:, size: 22.0
/// 0x100258cf8).overlay { HStack(alignment: .center 0x1002586e0, spacing: 7.0
/// 0x1002586e4) { FileTile(url: url, size: 22.0 0x100258cf8); Text(url.
/// lastPathComponent 0x100258d0c).lineLimit(1) (keypath 0x100610…).
/// truncationMode(.middle 0x100258d88).frame(maxWidth: 256.0 0x100258e08,
/// alignment: .center) }.font(.system(size: 12.0 × textScale, weight: .medium)
/// 0x100258718-0x100258760).foregroundStyle(ink 0x100775cd0).padding(.leading,
/// 5.0) (Edge.leading 0x1002587ec, _all 5 0x1002587f4).padding(.trailing, 11.0)
/// (0x100258838-0x100258844).frame(height: 32.0, alignment: .center)
/// (_FrameLayout 0x1002588a4).background(canvasTop 0x100775d00, in: Capsule())
/// (0x100258910-0x100258980).overlay(Capsule().strokeBorder(cardBorder
/// 0x100775cb8, lineWidth: 1.0) 0x1002589a8-0x100258a68, alignment: .center)
/// }.help("Look at it" 0x1002583a4) } } } } (0x1002575cc-0x100257658; the
/// overlay is closure #2 0x100258524, its content closure #1 0x100258b74)
/// } else { Text(answer == nil ? "Reading the files about “\(question)”"
/// (the interpolated key 0x10025725c-0x1002572ac) : answer!.sources.isEmpty ?
/// "None of your files says." (0x1006cb370) : "These files may have the
/// answer, but File Florist couldn't find it written in them, so it won't
/// guess. Have a look:" (0x1006cb2f0)) (0x100257410-0x100257440).font(.system(
/// size: 13.5 × textScale)).foregroundStyle(Studio.muted) }; then Text(
/// "Answered on this Mac by Apple Intelligence, only from what the files say.
/// Figures are checked against them." (107 bytes at 0x1006cb280, 0x100257794-
/// 0x1002577a8)).font(.system(size: 11 × textScale)).foregroundStyle(Studio.muted
/// .opacity(0.8)) (0x1002578b8-0x1002578c4).
struct AnswerCard: View {
    @Environment(AppModel.self) private var model
    let answer: FileQuestions.Answer?
    let question: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Image(systemName: "apple.intelligence")
                    .foregroundStyle(Studio.accentText)
                CapsLabel(text: "From your files", color: Studio.serif)
                Spacer()
                if answer == nil {
                    DottedRing(dots: 8, size: 13, spinning: true)
                }
            }
            if let answer, !answer.text.isEmpty {
                Text(answer.text)
                    .font(.custom("HiraMinProN-W3", fixedSize: 19))
                    .foregroundStyle(Studio.ink)
                    .textSelection(.enabled)
                if !answer.sources.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .center, spacing: 8) {
                            ForEach(answer.sources, id: \.self) { url in
                                FileTile(url: url, size: 22)
                                    .overlay {
                                        HStack(spacing: 7) {
                                            FileTile(url: url, size: 22)
                                            Text(url.lastPathComponent)
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                                .frame(maxWidth: 256)
                                        }
                                        .font(.system(size: 12 * Studio.textScale, weight: .medium))
                                        .foregroundStyle(Studio.ink)
                                        .padding(.leading, 5)
                                        .padding(.trailing, 11)
                                        .frame(height: 32, alignment: .center)
                                        .background(Studio.canvasTop, in: Capsule())
                                        .overlay(Capsule().strokeBorder(Studio.cardBorder, lineWidth: 1))
                                    }
                                    .help("Look at it")
                            }
                        }
                    }
                }
            } else if answer == nil {
                Text("Reading the files about “\(question)”")
                    .font(.system(size: 13.5 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            } else {
                Text(answer?.sources.isEmpty == true
                     ? "None of your files says."
                     : "These files may have the answer, but File Florist couldn't find it written in them, so it won't guess. Have a look:")
                    .font(.system(size: 13.5 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
            Text("Answered on this Mac by Apple Intelligence, only from what the files say. Figures are checked against them.")
                .font(.system(size: 11 * Studio.textScale))
                .foregroundStyle(Studio.muted.opacity(0.8))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .studioCard(radius: 16, highlighted: false)
    }
}

/// The context menu shared by the sorted row, the proposal row and the search
/// row. Evidence: fieldmd 0x1006bdaac — url: URL, among: [URL] (indirect),
/// _model (Environment<AppModel>); only conformance SwiftUI.View (0x100610338,
/// no Equatable); body 0x10025bc1c with four Button<Text>s (LocalizedStringKey
/// stringLiteral 0x10025be48/be…): "Open Here" (9), "Open in its App" (15),
/// "Show in Finder" (14); then `url.pathExtension.lowercased() == "pdf"`
/// (0x10025bffc-0x10025c058, "pdf" = 0x66_6470) gates a Divider and "Look for
/// Separate Documents…" (30 chars, 0x1006cb390). Actions (executor lines 256-
/// 259): model.preview(url, among: among, at: nil) 0x10025c3a0 → 0x10025c44c;
/// NSWorkspace.shared.open(url) 0x10025c46c → 0x10025c50c; NSWorkspace.shared.
/// activateFileViewerSelectingURLs([url]) 0x10025c5xx → 0x10025c654;
/// model.lookForDocuments(in: url) 0x10025c684 → 0x10025c718.
struct FileMenu: View {
    let url: URL
    var among: [URL] = []
    @Environment(AppModel.self) private var model

    var body: some View {
        Button("Open Here") { model.preview(url, among: among, at: nil) }
        Button("Open in its App") { NSWorkspace.shared.open(url) }
        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        if url.pathExtension.lowercased() == "pdf" {
            Divider()
            Button("Look for Separate Documents…") { model.lookForDocuments(in: url) }
        }
    }
}







// Tidy/SearchView.swift — Spotlight's own index of what files say.
// Evidence: demangled symbols — static Tidy.SpotlightSearch.files(containing: [Swift.String],
// in: [Foundation.URL]) async -> Set<URL>: specialization <Arg[2] = Dead> 0x10026188c (entry),
// resume (1) 0x1002618f8 (1,776 B), await resumes (2) 0x100261fe8 / (3) 0x10026203c; closure #4
// (CheckedContinuation<Set<URL>, Never>) -> () 0x10025e680 (1,412 B); closure #1 @Sendable
// 0x10025ec04 (564 B); closure #2's partial apply forwarder 0x100262160; the nested class
// SpotlightSearch.Once (fieldmd 0x1006bd994: continuation var, lock let NSLock) with
// give<A> 0x10025ee38 and deinit 0x10025efd0. Caller: AppModel's find(_:show:) resume (6)
// 0x1000475d8 awaits it (0x100047844 -> 0x10026188c).

enum SpotlightSearch {

    /// Hands a continuation its one answer, whatever arrives first.
    final class Once<Value> {
        var continuation: CheckedContinuation<Value, Never>?
        let lock = NSLock()

        /// Evidence: give 0x10025ee38 — lock.lock (0x10025eecc), the continuation copied out
        /// and set to nil (0x10025eefc-0x10025ef50), unlock (0x10025ef60), resume(returning:)
        /// (0x10025ef98); nothing happens once it is nil.
        func give(_ value: Value) {
            lock.lock()
            let held = continuation
            continuation = nil
            lock.unlock()
            held?.resume(returning: value)
        }
    }

    /// The files whose Spotlight text or name holds every word, asked of Spotlight's own
    /// index and answered within three seconds.
    /// Evidence: resume (1) 0x1002618f8 — each word keeps its letters, numbers and "-"
    /// (isLetter 0x1002619a4, isNumber 0x1002619b4, "-" 0x1002619bc-0x1002619e4) and empty
    /// results are skipped (0x100261ac8); the clause is "(kMDItemTextContent == \"*" + word +
    /// "\"cd || kMDItemDisplayName == \"*" + word + "\"cd)" (literals at 0x1006caf40 /
    /// 0x1006caf60, `"cd)` built at 0x100261c50), the clauses joined by " && "
    /// (0x100261d48); MDQueryCreate(kCFAllocatorDefault, query, nil, nil) (0x100261da0), no sort descriptors or value-list attributes
    /// answers early (0x100261db4), MDQuerySetSearchScope(query, folders.map(\.path), 0)
    /// (URL.path 0x100261e10, NSArray bridge 0x100261e94, 0x100261eb0) and
    /// MDQuerySetMaxCount(query, 5000) (0x1388, 0x100261ec4); then
    /// withCheckedContinuation (0x100261f58, "files(containing:in:)" 0x100261f38) running
    /// closure #4: the continuation goes into a fresh Once (assign 0x10025e870);
    /// DispatchQueue.global(qos: .userInitiated).async (0x10025e8b8-0x10025ea14) runs
    /// closure #1: MDQueryExecute(query, kMDQuerySynchronous) (0x10025ecb0, the constant sent as CFOptionFlags; false gives the
    /// empty set 0x10025edf4), MDQueryGetResultCount (0x10025ecc8), MDQueryGetResultAtIndex
    /// per result (0x10025ed1c), MDItemCopyAttribute(item, kMDItemPath) cast to String
    /// (0x10025ed30-0x10025ed54), URL(fileURLWithPath:).standardizedFileURL
    /// (0x10025ed68 / 0x10025ed80) into a Set (insert 0x10025edb0), once.give (0x10025ee08);
    /// DispatchQueue.global().asyncAfter(deadline: .now() + 3) (0x10025eab0-0x10025eb98)
    /// runs closure #2: MDQueryStop(query) (0x100262170) and once.give([]) (0x10026217c).
    static func files(containing words: [String], in folders: [URL]) async -> Set<URL> {
        let clauses = words
            .map { String($0.filter { $0.isLetter || $0.isNumber || $0 == "-" }) }
            .filter { !$0.isEmpty }
            .map { "(kMDItemTextContent == \"*\($0)*\"cd || kMDItemDisplayName == \"*\($0)*\"cd)" }
        guard !clauses.isEmpty, !folders.isEmpty, let query = MDQueryCreate(kCFAllocatorDefault, clauses.joined(separator: " && ") as NSString, nil, nil) else {
            return []
        }
        MDQuerySetSearchScope(query, folders.map(\.path) as NSArray, 0)
        MDQuerySetMaxCount(query, 5000)
        return await withCheckedContinuation { continuation in
            let once = Once<Set<URL>>()
            once.continuation = continuation
            DispatchQueue.global(qos: .userInitiated).async {
                var found = Set<URL>()
                if MDQueryExecute(query, CFOptionFlags(kMDQuerySynchronous.rawValue)) {
                    let count = MDQueryGetResultCount(query)
                    for index in 0..<count {
                        guard let raw = MDQueryGetResultAtIndex(query, index) else { continue }
                        // SDK shapes: the result is an UnsafeRawPointer that the caller wraps as
                        // the MDItem class reference it is (Unmanaged<MDItem>.fromOpaque), and
                        // MDItemCopyAttribute answers a managed CFTypeRef? bridged to String
                        // (CI 53044380429 / 53045209360) -- the binary wraps the pointer
                        // (0x10025ed1c-0x10025ed2c) and bridges the path (0x10025ed30-0x10025ed54).
                        let item = Unmanaged<MDItem>.fromOpaque(raw).takeUnretainedValue()
                        guard let path = MDItemCopyAttribute(item, kMDItemPath) as? String else { continue }
                        found.insert(URL(fileURLWithPath: path).standardizedFileURL)
                    }
                }
                once.give(found)
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
                MDQueryStop(query)
                once.give([])
            }
        }
    }
}
