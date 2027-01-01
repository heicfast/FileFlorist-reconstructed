import SwiftUI
import TidyCore

// Tidy/InsightsView.swift — the shop's notice board: what the files say when
// you step back and look at them together.
// Evidence (FF_FILE_MAP 'InsightsView' pool): InsightsView, InsightChart,
// BackPill, FindFilesIntent, SortFolderIntent. The two intents' perform()
// live in this .o too (with SortDownloadsIntent.perform in HistoryView.o —
// one compiled group); the intent structs themselves sit in Intents.swift.
//
// Fields (FF_FIELDS 'Tidy.InsightsView'): _model: Environment<AppModel>,
// __insights: LazyState<[Insight]>, __loading: LazyState<Bool>,
// __open: LazyState<InsightKind?>, __width: LazyState<CGFloat>.
// Members (private hash _86CF2238EA560CBD8E83B148D694C00D):
//   overview(wide:) -> some — the whole board
//   lead(_:wide:) -> some — the top insight, hero'd
//   card(Insight) -> some — one tile in the grid
//   show([Insight]) -> () — records the fetched list
//   close() -> () — clears the open insight
//   closure #2 @Sendable (GeometryProxy) -> CGFloat + #3 (CGFloat) -> ()
//     = onGeometryChange { $0.size.width } { width = $0 }
//   closure #6 () async -> () = the .task that fetches insights
//   closure #7 -> studioCard(...)? = the "Insights are paused after the free
//     week" callout, Optional because it only shows when locked out.
//
// Body tree (closure #1 in overview(wide:)):
//   VStack(TupleView(
//     DashHeader<EmptyView>,                        // the page's header
//     _ConditionalContent<
//       _ConditionalContent<
//         VStack(TupleView(                          // loading state
//           PlaceholderCard,
//           HStack(ForEach(Range<Int>) { dashCard(padding:) }))),
//         dashCard(padding:)>,                      // empty state
//       VStack(TupleView(                           // the board itself
//         lead(insights.first, wide: wide),
//         LazyVGrid(ForEach(insights.dropFirst(), by: \.kind) { card($0) })
//           .padding?)>>)

struct InsightsView: View {
    @Environment(AppModel.self) private var model
    @State private var insights: [Insight] = []
    @State private var loading = true   // initial value closure 0x10018bedc answers 1
    @State private var open: InsightKind?
    @State private var width: CGFloat = 0

    var body: some View {
        overview(wide: width >= 900)
            .frame(minWidth: 480, idealWidth: 900, maxWidth: .infinity,
                   minHeight: 360, idealHeight: 560, maxHeight: .infinity)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { w in
                width = w
            }
            .task {
                // closure #6 () async -> () in body 0x10018e3e4 (+ resumes (2)–(8)).
                let model = self.model
                if model.access == .unlicensed,
                   !model.folders.contains(PracticeFiles.folder(for: model.profile)) {
                    return
                }
                for folder in model.folders where model.states[folder] == nil {
                    model.scan(folder, onlyNew: false, changed: nil)
                }
                try? await Task.sleep(for: .seconds(insights.isEmpty ? 0 : 1))
                // (6) 0x10018ea00: the cached pass, then billingNames, Date.now
                // (0x10018eb28) and Calendar.current (0x10018eb7c); (8) 0x10018eca0:
                // the read pass with billingNames taken again (0x10018ed20) and the
                // same now and calendar.
                let quick = await model.insightFiles(withDetails: false)
                let mine = Set(UserDefaults.standard.stringArray(forKey: "billingNames") ?? [])
                let now = Date()
                let calendar = Calendar.current
                show(Insights.found(in: quick, mine: mine, now: now, calendar: calendar))
                let full = await model.insightFiles(withDetails: true)
                let mineAgain = Set(UserDefaults.standard.stringArray(forKey: "billingNames") ?? [])
                show(Insights.found(in: full, mine: mineAgain, now: now, calendar: calendar))
            }
            // closure #7 (0x10018f55c) is an overlay on the page body
            .overlay { pausedCard() }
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
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar(removing: .title)
        .navigationTitle("Insights")
    }

    /// The whole board, with its three states. Evidence (session 38, closure
    /// 0x1001905b0 + 0x100190914): ScrollView { VStack(alignment: .leading,
    /// spacing: 30) { DashHeader(eyebrow: "Insights" 0x100190b90, before:
    /// "What your files " 0x1006c84d0, accent: "say", line: "Chosen from
    /// what's in your folders, read on this Mac. A card appears once there's
    /// enough to say something." 0x1006c84f0) … }.padding(.horizontal, wide ?
    /// 40 : 28).padding(.top, 26).padding(.bottom, 45).frame(maxWidth:
    /// .infinity, maxHeight: .infinity, alignment: .leading) }.frame(maxWidth:
    /// .infinity, maxHeight: .infinity, alignment: .center) — the g28 stage-19
    /// still has the eyebrow at x272 / y109 (page edge 232 + 40, page top 83 + 26).
    private func overview(wide: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                DashHeader(eyebrow: "Insights", before: "What your files ", accent: "say",
                           line: "Chosen from what's in your folders, read on this Mac. A card appears once there's enough to say something.")
                if loading {
                    // closure #2 0x100191384: VStack(alignment: .top, spacing: 20)
                    // { PlaceholderCard(saying: "Looking through your files…" 0x1006c8560,
                    // figure: true, lines: 3); HStack { ForEach(0..<(wide ? 4 : 2)) {
                    // _ in PlaceholderBar.dashCard(padding: 12) } } } — an HStack:
                    // VerticalAlignment.top + 20 at 0x100191490.
                    HStack(alignment: .top, spacing: 20) {
                        PlaceholderCard(saying: "Looking through your files…", figure: true, lines: 3)
                        HStack {
                            ForEach(0..<(wide ? 4 : 2), id: \.self) { _ in
                                PlaceholderBar(width: "2", height: "1")
                                    .dashCard(padding: 12)
                            }
                        }
                    }
                } else if insights.isEmpty {
                    // 0x100191004: HStack(alignment: .top, spacing: 18) { closure #3
                    // (0x100191b80, a TupleView of two children): the first is an
                    // opaque `padding(...)` result — a helper whose body ends in
                    // .frame(width: 72, height: 34) (0x100191d20-30) around a 64.0
                    // constant (0x100191c68) with a multi-payload tag store, i.e. a
                    // 64-point ornament in a 72×34 box; the second is VStack(alignment:
                    // .leading, spacing: 6) { Text("Nothing to say yet" 0x1006c8580,
                    // HiraMinProN-W3 20×scale); Text("Insights appear once your folders
                    // hold a few bills, receipts, tickets, notes, papers or photos. As
                    // File Florist reads them, cards show up here." 0x1006c85a0)
                    // .fixedSize(…) }.padding(.top, 2) }.padding(.all, 28).frame(
                    // maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    // .dashCard(padding: 16).
                    HStack(alignment: .top, spacing: 18) {
                        Bloom(size: 64, open: true)
                            .frame(width: 72, height: 34)
                            .padding(8)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Nothing to say yet")
                                .font(.custom("HiraMinProN-W3", fixedSize: 20 * Studio.textScale))
                            Text("Insights appear once your folders hold a few bills, receipts, tickets, notes, papers or photos. As File Florist reads them, cards show up here.")
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.top, 2)
                    }
                    .padding(28)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .dashCard(padding: 16)
                } else {
                    // closure #4 0x100192398: VStack(alignment: .leading, spacing: 20) {
                    // lead(insights[0], wide); if count > 3 (cmp #3 at 0x100192738)
                    // { LazyVGrid(ForEach(dropFirst, id: \.kind) { card }) } else {
                    // HStack(alignment: .center, spacing: 14) { ForEach… { card } } } }
                    VStack(alignment: .leading, spacing: 20) {
                        lead(insights[0], wide: wide)
                        if insights.count > 3 {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                                ForEach(insights.dropFirst(), id: \.kind) { insight in
                                    card(insight)
                                }
                            }
                        } else {
                            HStack(alignment: .center, spacing: 14) {
                                ForEach(insights.dropFirst(), id: \.kind) { insight in
                                    card(insight)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, wide ? 40 : 28)
            .padding(.top, 26)
            .padding(.bottom, 45)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    /// The top insight: its kind, figure, minis and line, then its chart or
    /// its first section's rows.
    /// Evidence: lead(_:wide:) 0x100192b6c — Group { if wide { HStack(alignment:
    /// .top, spacing: 44) { header.frame(width: 340, height: nil, alignment:
    /// .leading); body.frame(maxWidth: .infinity, alignment: .center) } } else {
    /// VStack(alignment: .leading, spacing: 24) { header; body } } }
    /// .dashCard(padding: 28) (closure #4 0x1001956ac: VerticalAlignment.top
    /// 0x100195730 with 44.0, HorizontalAlignment.leading 0x100195770 with
    /// 24.0; the frames 0x10019595c/0x1001959c8 with 340.0 and infinity;
    /// padding 28.0 at 0x100192d98). The header (closure #1 0x100193b90) is
    /// VStack(alignment: .leading, spacing: 14) (the (leading, 14.0) context
    /// built at 0x100192c50-0x100192c5c) { Label { CapsLabel(insight.title) }
    /// icon: { Image(insight.symbol).foregroundStyle(…) } (Label.init
    /// 0x100193e14, Insight.title 0x1001944c4); HeroFigure(label:
    /// insight.figureLabel, value: insight.figure) (the copies at
    /// 0x100193e18-0x100193e30, no change pill); MiniFigures? when minis is
    /// not empty (cbz 0x100193e3c; the labeled-tuple map 0x100193e6c-
    /// 0x100193f18); Text(insight.line).font(.system(size: 13 *
    /// Studio.textScale)).foregroundStyle(…).fixedSize(horizontal: false,
    /// vertical: true) (0x100193f54-0x100194080); Button { open = insight.kind }
    /// label: { Text("Open \(insight.title)") } (closure #5 0x10019460c,
    /// "Open " 0x1001946c8; the action is the card's merged closure
    /// 0x100195db8) .buttonStyle(PillButtonStyle()) .padding(.top, 4)
    /// (0x1001941a0-0x1001941f0) }. The body (closure #3 0x100194778) is
    /// insight.months.contains { $0.value > 0 } (the loop 0x100192cec-
    /// 0x100192d10) ? InsightChart(insight, height: wide ? 152 : 144) (fcsel
    /// 0x10019481c) : sections.first.map { section in VStack(alignment:
    /// .leading) { CardTitle(title: section.title, note: section.note)
    /// .padding(.bottom, 8) (0x100194abc-0x100194ac8); ForEach(Array(section
    /// .rows.prefix(4).enumerated()), id: \.element.title) { _, row in if let
    /// fraction = row.fraction { RowRule(inset: fraction).frame(width: 8) };
    /// HStack(alignment: .center, spacing: 12) { VStack(alignment: .leading,
    /// spacing: 1) { Text(row.title).font(.system(size: 13 * Studio.textScale,
    /// weight: .semibold)).monospacedDigit(); row.detail.map { Text($0) } };
    /// Spacer(); Text(row.value) }.padding(.vertical, 8) } } } (the prefix's
    /// cmp #4 / csel at 0x100194aec-0x100194af4, the ForEach
    /// 0x100194b54, the row closure 0x100194d54 with 12.0 at 0x100194dec and
    /// the vertical 8.0 at 0x100194e88, the texts 0x10019516c with 1.0 at
    /// 0x100195238, 13.0 / semibold at 0x10019529c-0x1001952e0, monospacedDigit
    /// 0x10019535c, and 8.0 at 0x100195530).
    private func lead(_ insight: Insight, wide: Bool) -> some View {
        Group {
            if wide {
                HStack(alignment: .top, spacing: 44) {
                    leadHeader(insight)
                        .frame(width: 340, height: nil, alignment: .leading)
                    leadBody(insight, wide: true)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            } else {
                VStack(alignment: .leading, spacing: 24) {
                    leadHeader(insight)
                    leadBody(insight, wide: false)
                }
            }
        }
        .dashCard(padding: 28)
    }

    private func leadHeader(_ insight: Insight) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label {
                CapsLabel(text: insight.title, color: Studio.muted)
            } icon: {
                Image(systemName: insight.symbol)
                    .foregroundStyle(Studio.accent)
            }
            HeroFigure(label: insight.figureLabel, value: insight.figure)
            if !insight.minis.isEmpty {
                MiniFigures(figures: insight.minis.map { (value: $0.value, label: $0.label) })
            }
            Text(insight.line)
                .font(.system(size: 13 * Studio.textScale))
                .foregroundStyle(Studio.muted)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                open = insight.kind
            } label: {
                Text("Open \(insight.title)")
            }
            .buttonStyle(PillButtonStyle())
            .padding(.top, 4)
        }
    }

    @ViewBuilder
    private func leadBody(_ insight: Insight, wide: Bool) -> some View {
        if insight.months.contains(where: { $0.value > 0 }) {
            InsightChart(insight: insight, height: wide ? 152 : 144)
        } else if let section = insight.sections.first {
            VStack(alignment: .leading, spacing: 0) {
                CardTitle(title: section.title, note: section.note)
                    .padding(.bottom, 8)
                ForEach(Array(section.rows.prefix(4).enumerated()), id: \.element.title) { _, row in
                    if let fraction = row.fraction {
                        RowRule(inset: fraction)
                            .frame(width: 8)
                    }
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(row.title)
                                .font(.system(size: 13 * Studio.textScale, weight: .semibold))
                                .monospacedDigit()
                            if !row.detail.isEmpty {
                                Text(row.detail)
                            }
                        }
                        Spacer()
                        Text(row.value)
                    }
                    .padding(.vertical, 8)
                }
            }
        }
    }

    /// One tile in the board: the figure, the kind, a tap to open.
    /// Evidence: the card() mangling —
    ///   dashCard(padding:) -> contentShape(Rectangle) -> frame(...) -> VStack(
    ///     HStack(Image.font.foregroundStyle(Color), Text.minimumScaleFactor
    ///       .lineLimit, Spacer, Text.fixedSize), Text)
    private func card(_ insight: Insight) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11))
                    .foregroundStyle(Studio.accent)
                Text(insight.figure)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Spacer()
                Text("\(insight.files.count)")
                    .fixedSize()
            }
            Text(label(for: insight.kind))
                .font(.custom("HiraginoSans-W5", fixedSize: 10 * Studio.textScale))
                .foregroundStyle(Studio.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(minWidth: 130, idealWidth: 150, maxWidth: .infinity,
               minHeight: 70, alignment: .leading)
        .contentShape(Rectangle())
        .dashCard(padding: 14)
        .onTapGesture { open = insight.kind }
    }

    /// The card that says insights are locked. Evidence (session 38, closure
    /// #1 0x10018f8bc — TupleView<(Bloom, Text, frame.0, padding.0)> inside the
    /// body's optional overlay closure #7 0x10018f55c, gated on _model.access
    /// 0x10018f634 + a PracticeFiles.folder comparison 0x10018f6d0):
    /// VStack(alignment: .center) { Bloom(size: 45); Text("Insights are paused
    /// after the free week" 0x1006c83c0, HiraMinProN-W3 21×scale); Text("What
    /// your files say, chosen from what's in your folders: bills due,
    /// spending, trips, tax papers, subjects, memories and more." 0x1006c83f0,
    /// system 13×scale); VStack { Button("Keep File Florist" 0x1006c8470) {
    /// _model.needsPro(…) (0x1001903b0) }.buttonStyle(…) }.frame(maxWidth:
    /// 350, 0x4076…).padding(.top, 4) }.padding(.all,
    /// …).studioCard(radius: 16, highlighted: false).
    @ViewBuilder
    private func pausedCard() -> some View {
        if model.access == .unlicensed, model.trialLabel == "Free trial ended" {
            VStack(spacing: 10) {
                Bloom(size: 45, open: true)
                Text("Insights are paused after the free week")
                    .multilineTextAlignment(.center)
                    .font(.custom("HiraMinProN-W3", fixedSize: 21 * Studio.textScale))
                Text("What your files say, chosen from what's in your folders: bills due, spending, trips, tax papers, subjects, memories and more.")
                    .multilineTextAlignment(.center)
                    .font(.system(size: 13 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                VStack {
                    Button {
                        // 0x1001903ac: needsPro(w0 = 3) = .spending
                        _ = model.needsPro(.spending)
                    } label: {
                        Text("Keep File Florist")
                    }
                    .buttonStyle(PillButtonStyle(prominent: true))
                }
                .frame(maxWidth: 350)
                .padding(.top, 4)
            }
            .frame(maxWidth: 350)
            .padding(18)
            .studioCard(radius: 16, highlighted: false)
        }
    }

    /// Record what the board shows. Evidence: show([Insight]) -> ()
    /// 0x10018ee68 (1780 B): `loading` is read first (LazyState<Bool> getter
    /// 0x10018eebc; true goes straight to the change at 0x10018f4e8); otherwise
    /// the board is compared field by field — the kinds (map + Array.== for
    /// [InsightKind] 0x10018f04c), the lines (0x10018f1dc) and the sections
    /// (0x10018f4cc) — and an unchanged board is left alone; a changed one is
    /// swapped inside withAnimation (closure #1 0x1001903d0: `insights = list`
    /// 0x100190488 then `loading = false` 0x100190494–0x1001904b8).
    private func show(_ list: [Insight]) {
        let same = list.map(\.kind) == insights.map(\.kind)
            && list.map(\.line) == insights.map(\.line)
            && list.map(\.sections) == insights.map(\.sections)
        if loading || !same {
            withAnimation(Studio.pageIn) {
                insights = list
                loading = false
            }
        }
    }

    /// Clear the open insight. Evidence: close() -> ().
    private func close() {
        withAnimation(Studio.snap) {
            open = nil
        }
    }

    private func label(for kind: InsightKind) -> String {
        switch kind {
        case .bills: "Bills to pay and papers to renew, added to Reminders on the right day."
        case .expiring: "Reminders from documents"
        case .spending: "Spending"
        case .trips: "Trips"
        case .tax: "Tax Pack"
        case .studies: "Study material"
        case .memories: "Photos"
        case .screenshots: "Screenshots"
        case .videos: "Videos"
        case .storage: "Big files you may have forgotten, biggest first."
        }
    }
}

/// A chart of an insight's months. Evidence: fields insight: Insight,
/// height: CGFloat; private describe(Double) -> String formats the axis.
struct InsightChart: View {
    let insight: Insight
    var height: CGFloat

    /// How a value is said on the axis. Evidence: InsightChart.describe(Double) -> String
    /// 0x1001985ec -- .money(code): FloatingPointFormatStyle.Currency(code:locale:) with
    /// Locale.autoupdatingCurrent and .precision(.fractionLength(0)) (the view's own
    /// formatting, not Insights.money), then BinaryFloatingPoint.formatted; .count:
    /// Int(value).formatted() (BinaryInteger.formatted() stub); .bytes:
    /// ByteCountFormatter.string(fromByteCount: Int64(value), countStyle: .file) (x3 = 0).
    private func describe(_ value: Double) -> String {
        switch insight.monthUnit {
        case let .money(code):
            // same SDK split as Insights.money (062370d): the 6.3 SDK no
            // longer takes locale: in the currency initializer; the 6.2
            // spelling is the original's (Currency(code:locale:) at 0x1001985ec).
            #if compiler(>=6.3)
            value.formatted(.currency(code: code).locale(.autoupdatingCurrent).precision(.fractionLength(0)))
            #else
            value.formatted(.currency(code: code, locale: .autoupdatingCurrent).precision(.fractionLength(0)))
            #endif
        case .count: Int(value).formatted()
        case .bytes: ByteCountFormatter.string(fromByteCount: Int64(value), countStyle: .file)
        }
    }

    /// Evidence: InsightChart.body.getter 0x100197270 and its closure #1
    /// 0x100197524 (TupleView<(HStack<TupleView<(Text, Spacer, Text?)>>,
    /// ColumnChart)>) with the caption closure 0x100197c6c: VStack(alignment:
    /// .leading, spacing: 14) (0x1001974b0-0x1001974b4) { HStack(alignment:
    /// .center, 0x10019774c) { Text("Each month") (0x100197ef8, the 11-byte
    /// small string) .font(.system(size: 12.5 * Studio.textScale, weight:
    /// .semibold)) (fmul 0x100197f5c, Font.Weight.semibold 0x100197f60,
    /// Font.system 0x100197fac); Spacer(); the optional "Most: " caption —
    /// the month with the greatest value, when it is above zero (fcmp #0;
    /// b.le 0x100198110), as "Most: " + start.formatted(.dateTime.month(
    /// .wide)) (0x10019814c-0x10019816c) + ", " + describe(value) };
    /// ColumnChart(columns: months as Column(date: start, value: value)
    /// (the map 0x10019779c-0x1001978bc), unit: .month, emphasised: Calendar
    /// .current.dateInterval(of: .month, for: .now)?.start (0x1001973bc-
    /// 0x100197494), describe: describe, height: height, level: nil,
    /// axisFormat: .dateTime.month(.abbreviated) (0x10019797c-0x100197998)) }.
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                Text("Each month")
                    .font(.system(size: 12.5 * Studio.textScale, weight: .semibold))
                    .foregroundStyle(Studio.ink)
                Spacer()
                if let top = insight.months.max(by: { $0.value < $1.value }), top.value > 0 {
                    Text("Most: " + top.start.formatted(.dateTime.month(.wide)) + ", " + describe(top.value))
                        .font(.system(size: 12.5 * Studio.textScale, weight: .semibold))
                        .foregroundStyle(Studio.ink)
                }
            }
            ColumnChart(columns: insight.months.map { ColumnChart.Column(date: $0.start, value: $0.value) },
                        unit: .month,
                        emphasised: Calendar.current.dateInterval(of: .month, for: .now)?.start,
                        describe: describe, height: height, level: nil,
                        axisFormat: .dateTime.month(.abbreviated))
        }
    }
}

/// The back button on an opened insight. Evidence: fields title:
/// LocalizedStringKey, action: () -> ().
struct BackPill: View {
    let title: LocalizedStringKey
    let action: () -> Void

    // 0x10019e134: Button(action:label:) → Label(title, systemImage: "chevron.left")
    // → .font(…) → .buttonStyle(PlainButtonStyle()) → .keyboardShortcut("[",
    // modifiers: .command) → .help("Back to Insights").
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: "chevron.left")
                .font(.custom("HiraginoSans-W6", fixedSize: 12 * Studio.textScale))
        }
        .buttonStyle(.plain)
        .keyboardShortcut("[", modifiers: .command)
        .help("Back to Insights")
    }
}

// ---------------------------------------------------------------------------
// InsightDetailView — one insight, opened. Lives in InsightsView.swift (its
// metadata accessor sits in this .o's stab range — scripts/fffile.py
// InsightsView.swift). Fields (FF_FIELDS): _model: Environment<AppModel>,
// insight: Insight, wide: Bool, onBack: () -> ().
// Body tree (closure #1 0x100198c98): TupleView<(BackPill, DashHeader<EmptyView>,
//   VStack<TupleView<(hero, _ConditionalContent<DashColumns<section, VStack<ForEach<
//   ArraySlice<Section>>>>, ForEach<[Section], String, section>>)>)>)>.
// Decoded session 39: the heading is a static [InsightKind: (before, accent)]
// (one-time init 0x100199b20 — scripts/ffstatic.py reads all nine pairs off
// the stack stores; .spending has no entry because it owns SpendingView).
// ---------------------------------------------------------------------------

struct InsightDetailView: View {
    @Environment(AppModel.self) private var model
    let insight: Insight
    let wide: Bool
    let onBack: () -> Void

    /// The DashHeader's two halves for each kind — every pair a small-string
    /// pair in the binary (sp offsets 0x28-0x178 in the init function).
    private static let heading: [InsightKind: (String, String)] = [
        .bills: ("What's ", "due"),
        .expiring: ("What runs ", "out"),
        .trips: ("Where you're ", "going"),
        .tax: ("Your tax ", "papers"),
        .studies: ("What you're ", "studying"),
        .memories: ("What you ", "photograph"),
        .screenshots: ("What you ", "capture"),
        .videos: ("Your ", "videos"),
        .storage: ("What takes the ", "space"),
    ]

    /// The hero: the big figure with its minis, and the months' chart.
    /// Evidence (hero getter 0x1001993c8): Group { if wide { HStack(alignment:
    /// .top, spacing: 44) { closure #1 0x10019a048: frame(width: 260, height:
    /// 140?)…; frame(min…max) } } else { VStack(alignment: .leading,
    /// spacing: 24) { closure #2 0x10019a598: TupleView<(VStack<(HeroFigure,
    /// MiniFigures?)>, InsightChart?)> } } }.padding(… 28).
    private var hero: some View {
        // (the hero getter 0x1001993c8 never reads `heading` — only the
        // title does; the lookup that stood here was invented)
        let figure = HeroFigure(label: insight.figureLabel, value: insight.figure,
                                 change: nil)
        let minis: MiniFigures? = insight.minis.isEmpty
            ? nil : MiniFigures(figures: insight.minis.map { ($0.value, $0.label) })
        let chart = insight.months.isEmpty ? nil : InsightChart(insight: insight, height: 90)
        return Group {
            if wide {
                HStack(alignment: .top, spacing: 44) {
                    VStack(alignment: .leading, spacing: 0) {
                        figure
                        if let minis {
                            minis
                        }
                    }
                    .frame(width: 260, height: 140, alignment: .leading)
                    .frame(minWidth: 240, idealWidth: 260, maxWidth: 300,
                           minHeight: 120, idealHeight: 140, maxHeight: 160,
                           alignment: .leading)
                    if let chart {
                        chart.frame(minWidth: 260, idealWidth: 320, maxWidth: .infinity,
                                    minHeight: 120, idealHeight: 140, maxHeight: 160,
                                    alignment: .leading)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 0) {
                        figure
                        if let minis {
                            minis
                        }
                    }
                    if let chart {
                        chart
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(28)
    }

    /// One section of rows: the rule bars with their context menus.
    /// Evidence (section 0x1001996e8 + closure #1 0x10019a848):
    ///   VStack(alignment: .leading, spacing: 24) {
    ///     CardTitle(title:).padding(.bottom, 12)…;
    ///     ForEach(Array(rows.enumerated()), id: \.offset) { row in
    ///       padding { TupleView<(RowRule?, contextMenu { … })> } };
    ///     padding? { Text("And \(n) more") } } — the trailing "And N more"
    ///   line (appendLiteral "And ", "%lld", " more" at 0x10019ab14-0x10019ab60)
    ///   shows only when the section hides rows.
    private func section(_ section: Insight.Section) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            CardTitle(title: section.title, note: section.note, trailing: { EmptyView() })
                .padding(.bottom, 12)
            ForEach(Array(section.rows.prefix(wide ? 6 : 8).enumerated()), id: \.offset) { _, row in
                rowView(row)
                    .padding(.bottom, 12)
            }
            if section.rows.count > (wide ? 6 : 8) {
                Text("And \(section.rows.count - (wide ? 6 : 8)) more")
                    .font(.system(size: 11))
                    .foregroundStyle(Studio.muted)
                    .padding(.top, 10)
            }
        }
    }

    /// One row: the file (its tile or a monogram), two lines, the trailing
    /// value, and a context menu (closure #1 (Int, Row) 0x10019af00 →
    /// TupleView<(RowRule?, contextMenu)>; the row content 0x10019ba68:
    /// HStack { FileTile(url, 32) | Monogram; VStack(.leading, 1) { Text(13,
    /// .semibold).monospacedDigit(); Text? }; Spacer; Text? }.padding?).
    private func rowView(_ row: Insight.Row) -> some View {
        let file = row.files.first
        return HStack(spacing: 8) {
            if let file {
                FileTile(url: file, size: 32)
            } else {
                Monogram(name: String(row.title.prefix(1)), size: 32)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(row.title)
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                if !row.detail.isEmpty {
                    Text(row.detail)
                        .lineLimit(1)
                }
            }
            Spacer()
            if !row.value.isEmpty {
                Text(row.value)
                    .monospacedDigit()
            }
        }
        .padding(12)
        .contextMenu {
            // closure #3 0x10019c910: TupleView<(Button?, Button?, TupleView<
            //   (Button, Button)>?)> — a bill row's "I sent this", a reminder
            //   while the date is less than a day gone (0x10019ced0-0x10019cefc:
            //   Date.now.addingTimeInterval(-86400) then the > compare), and the
            //   tag pair once a row gathers two or more files (cmp #2 at
            //   0x10019d100); the tag is the title with its newlines and commas
            //   removed, cut at 40 and trimmed (0x10019d170-0x10019d25c).
            if insight.kind == .bills {
                Button("I Sent This: It's Not a Bill") {
                    model.addBillingName(row.title)
                }
            }
            if let date = row.date, date > Date.now.addingTimeInterval(-86_400) {
                Button(insight.kind == .expiring ? "Remind Me Before It Expires" : "Remind Me Before It's Due") {
                    let kind = insight.kind
                    Task { @MainActor in
                        _ = await Deadlines.remind(row, kind: kind, date: date, testing: false)
                    }
                }
            }
            if row.files.count >= 2 {
                let tag = String(row.title.replacingOccurrences(of: "\n", with: " ")
                    .replacingOccurrences(of: ",", with: "").prefix(40))
                    .trimmingCharacters(in: .whitespaces)
                Button("Tag These \(row.files.count) Files “\(tag)”") {
                    model.tag(row.files, as: tag)
                }
                Button("Remove the Tag “\(tag)”") {
                    model.untag(row.files, tag: tag)
                }
            }
        }
    }

    var body: some View {
        let head = Self.heading[insight.kind] ?? ("", "")
        return VStack(alignment: .leading, spacing: 20) {
            BackPill(title: "Insights", action: onBack)
            DashHeader(eyebrow: "insight", before: head.0, accent: head.1, line: insight.title)
            VStack(alignment: .leading, spacing: 20) {
                hero
                if wide {
                    // Evidence: DashColumns<section, VStack<ForEach<ArraySlice<Section>>>>
                    // — the wide layout's first section beside the rest.
                    if let first = insight.sections.first {
                        DashColumns(wide: true, trailingWidth: 300,
                                    leading: { section(first) },
                                    trailing: {
                                        VStack(alignment: .leading, spacing: 20) {
                                            ForEach(insight.sections.dropFirst(), id: \.title) { s in
                                                section(s)
                                            }
                                        }
                                    })
                    }
                } else {
                    ForEach(insight.sections, id: \.title) { s in
                        section(s)
                    }
                }
            }
        }
        .padding(20)
        .frame(minWidth: 320, idealWidth: 560, maxWidth: .infinity,
               minHeight: 240, idealHeight: 460, maxHeight: .infinity,
               alignment: .top)
        // 0x10019e0a8 TidyCore.Insight.title.getter → navigationTitle(String) 0x10019e0f8.
        .navigationTitle(insight.title)
    }
}
