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
    @Environment(AppModel.self) private var _model
    @State private var _insights: [Insight] = []
    @State private var _loading = false
    @State private var _open: InsightKind?
    @State private var _width: CGFloat = 0

    var body: some View {
        overview(wide: _width >= 900)
            .frame(minWidth: 480, idealWidth: 900, maxWidth: .infinity,
                   minHeight: 360, idealHeight: 560, maxHeight: .infinity)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { width in
                _width = width
            }
            .task { await gather() }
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

    /// The whole board, with its three states.
    private func overview(wide: Bool) -> some View {
        VStack(spacing: 16) {
            DashHeader(eyebrow: "Insights", before: "What the files ", accent: "say",
                        line: "Answered on this Mac by Apple Intelligence, only from what the files say. Figures are checked against them.")
            if _loading {
                VStack(spacing: 12) {
                    PlaceholderCard(saying: "Asking…", figure: true, lines: 3)
                    HStack(spacing: 12) {
                        ForEach(0..<(wide ? 4 : 2), id: \.self) { _ in
                            Text(" ").dashCard(padding: 12)
                        }
                    }
                }
            } else if _insights.isEmpty {
                Text("Nothing here needs you right now.")
                    .dashCard(padding: 24)
            } else {
                VStack(spacing: 14) {
                    lead(_insights[0], wide: wide)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                        ForEach(_insights.dropFirst(), id: \.kind) { insight in
                            card(insight)
                        }
                    }
                    .padding(.top, 2)
                }
            }
            pausedCard()
        }
        .padding(24)
    }

    /// The top insight: its figure large, its chart or rows beneath.
    /// Evidence: closure #3 in lead — _ConditionalContent<InsightChart,
    /// VStack(TupleView(padding, ForEach<[(offset, element: Row)], String,
    ///   TupleView<(RowRule?, padding)>)>)>? — the months chart when there
    /// are months, the rows otherwise, nil when there's neither.
    private func lead(_ insight: Insight, wide: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 13))
                    .foregroundStyle(Studio.accent)
                Text(insight.figure)
                    .font(.custom("HiraMinProN-W6", fixedSize: 30 * Studio.textScale))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Spacer()
                Text(insight.figureLabel)
                    .font(.custom("HiraginoSans-W5", fixedSize: 10 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                    .frame(width: wide ? nil : 140, alignment: .trailing)
            }
            Text(insight.line)
                .font(.system(size: 11.5, design: .serif))
                .foregroundStyle(Studio.muted)
            if !insight.months.isEmpty {
                InsightChart(insight: insight, height: 90)
            } else if let first = insight.sections.first {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(first.rows.enumerated()), id: \.element.title) { _, row in
                        HStack {
                            if let fraction = row.fraction {
                                RowRule(inset: fraction)
                            }
                            Text(row.title)
                                .foregroundStyle(Studio.ink)
                            Spacer()
                            Text(row.value)
                                .foregroundStyle(Studio.muted)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dashCard(padding: 18)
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
        .onTapGesture { _open = insight.kind }
    }

    /// The card that says insights are locked.
    /// Evidence: closure #7 -> studioCard(radius:highlighted:)? wrapping
    /// padding{ VStack(Bloom, Text) .frame.multilineTextAlignment } +
    /// Button(PillButtonStyle) — the "Insights are paused after the free
    /// week" callout with its Buy button.
    @ViewBuilder
    private func pausedCard() -> some View {
        if _model.access == .unlicensed, _model.trialLabel == "Free trial ended" {
            VStack(spacing: 10) {
                Bloom(size: 40, open: true)
                Text("Insights are paused after the free week")
                    .multilineTextAlignment(.center)
                    .font(.system(size: 11.5, design: .serif))
                    .foregroundStyle(Studio.muted)
                Button {
                    _model.proOffer = ProOffer(feature: nil)
                } label: {
                    Text("Buy File Florist")
                }
                .buttonStyle(PillButtonStyle(prominent: true))
            }
            .frame(maxWidth: 320)
            .padding(18)
            .studioCard(radius: 14, highlighted: false)
        }
    }

    /// Fetch the board's insights off the main path.
    /// Evidence: closure #6 () async -> () in body.
    private func gather() async {
        _loading = true
        let files: [InsightFile] = _model.history.compactMap { entry in
            guard let category = entry.category else { return nil }
            return InsightFile(url: entry.to, category: category, date: entry.date,
                               size: 0, folder: entry.to.deletingLastPathComponent().lastPathComponent,
                               details: nil, suggestedName: nil)
        }
        let found = await Task.detached(priority: .utility) {
            Insights.found(in: files, mine: [],
                           now: Date(), calendar: .current)
        }.value
        show(found)
        _loading = false
    }

    /// Record what the board shows. Evidence: show([Insight]) -> ().
    private func show(_ list: [Insight]) {
        withAnimation(Studio.pageIn) {
            _insights = list
        }
    }

    /// Clear the open insight. Evidence: close() -> ().
    private func close() {
        withAnimation(Studio.snap) {
            _open = nil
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

    /// How a value is said on the axis. Evidence: describe(Double) -> String.
    private func describe(_ value: Double) -> String {
        switch insight.monthUnit {
        case .money: Insights.money(value, "")
        case .count: "\(Int(value))"
        case .bytes: ByteCountFormatter().string(fromByteCount: Int64(value))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(insight.months, id: \.start) { month in
                HStack(spacing: 8) {
                    Text(month.start.formatted(.dateTime.month(.abbreviated)))
                        .font(.custom("HiraginoSans-W5", fixedSize: 9 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Studio.accent)
                        .frame(width: max(4, CGFloat(month.value) / max(1, insight.months.map(\.value).max() ?? 1) * 120),
                               height: 8)
                    Text(describe(month.value))
                        .font(.custom("HiraginoSans-W5", fixedSize: 9 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                }
            }
        }
        .frame(height: height)
    }
}

/// The back button on an opened insight. Evidence: fields title:
/// LocalizedStringKey, action: () -> ().
struct BackPill: View {
    let title: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: "chevron.left")
                .font(.custom("HiraginoSans-W6", fixedSize: 12 * Studio.textScale))
        }
        .buttonStyle(PillButtonStyle())
    }
}
