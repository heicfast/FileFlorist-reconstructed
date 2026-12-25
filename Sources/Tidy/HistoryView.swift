import SwiftUI
import TidyCore

// Tidy/HistoryView.swift — every change, grouped by batch, with a way back.
// Evidence: __swift5_fieldmd + demangled body-tree closures.
//   HistoryView.body:
//     content = TupleView<(padding(VStack<(MixedTitle, Text)>, Spacer,
//                                help-menu("Tax Pack"), help-menu("Export Receipts…")),
//                          ForEach<[AppModel.Batch], UUID, transition>)>
//                .animation(_:value:)        (closure #3)
//     .background { if empty { TupleView<(SeasonVignette, MixedTitle, Text)> }
//                   else { …paper } }        (closure #1, ConditionalContent)
//     .toolbar { ToolbarItem<(), help(...)?> }   (optional toolbar item)
//   makeTaxPack(TidyCore.TaxPack.Period) -> () — Menu content =
//     TupleView<(ForEach<[TaxPack.Period], Period, Button<Text>?>, Divider,
//                ForEach<[Int], Int, Button<Text>>, Divider?,
//                ForEach<[Int], Int, Button<Text>>)>  (pill menu, fixed size)
//   exportReceipts() -> ()
//   BatchCard (file-private): _model: Environment<AppModel>, batch: AppModel.Batch,
//     __expanded: LazyState<Bool>
//   InsightDetailView lives in this file per the __swift5_reflstr pool map.

struct HistoryView: View {

    @Environment(AppModel.self) private var _model

    /// Evidence: closure #1 () -> TupleView<(padding.0, ForEach<[Batch]…>.0)> —
    /// the populated list, one card per batch, each with a transition.
    var body: some View {
        Group {
            (
            VStack(spacing: 18) {
                VStack(spacing: 4) {
                    MixedTitle(before: "History", accent: "", after: "", size: 24,
                               localizesAccent: true, translated: true)
                    Text("What it did, and Undo")
                        .font(.system(size: 11.5 * Studio.textScale, design: .serif))
                        .foregroundStyle(Studio.muted)
                }
                Spacer()
                taxMenu
                    .help("Every invoice and receipt File Florist has filed, with its date and total, as a spreadsheet")
                exportMenu
                    .help("Every invoice and receipt File Florist has filed, with its date and total, as a spreadsheet")
            }
            .padding(24)
            ,
            ForEach(_model.batches) { batch in
                BatchCard(batch)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            )
        }
        .animation(.snappy, value: _model.batches)
        .background {
            if _model.batches.isEmpty {
                SeasonVignette(width: "sorts")
                MixedTitle(before: "Nothing ", accent: "yet", after: "", size: 24,
                           localizesAccent: true, translated: true)
                Text("When File Florist renames or moves a file, it shows up here, with a way to undo it.")
                    .font(.system(size: 11.5 * Studio.textScale, design: .serif))
                    .foregroundStyle(Studio.muted)
            } else {
                StudioCanvas()
            }
        }
        .toolbar {
            if !_model.batches.isEmpty {
                ToolbarItem {
                    Button {
                        _model.clearHistory()
                    } label: {
                        Label("Clear History", systemImage: "sparkles")
                    }
                    .help("When I rename or move a file, it shows up here, with a way to undo it.")
                }
            }
        }
    }

    /// The tax-pack menu. Evidence: Menu<Label<Text, Image>, TupleView<(
    /// ForEach<[TaxPack.Period], Button<Text>?>, Divider,
    /// ForEach<[Int], Button<Text>>, Divider?, ForEach<[Int], Button<Text>>)>,
    /// pill button style, fixed size.
    private var taxMenu: some View {
        Menu {
            ForEach(pastPeriods, id: \.self) { period in
                if period != currentPeriod {
                    Button(period.title) {
                        makeTaxPack(period)
                    }
                }
            }
            Divider()
            ForEach(recentYears, id: \.self) { year in
                Button(String(year)) {
                    makeTaxPack(.calendar(year))
                }
            }
            if let quarterYear = recentYears.first {
                Divider()
                ForEach(1...4, id: \.self) { quarter in
                    Button(quarterName(quarter)) {
                        makeTaxPack(.month(quarter * 3 - 2, quarterYear))
                    }
                }
            }
        } label: {
            Label("Tax Pack", systemImage: "shippingbox.fill")
        }
        .buttonStyle(PillButtonStyle())
        .fixedSize()
    }

    private var exportMenu: some View {
        Menu {
            ForEach(recentYears, id: \.self) { year in
                Button(String(year)) {
                    exportReceipts()
                }
            }
        } label: {
            Label("Export Receipts…", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(PillButtonStyle())
        .fixedSize()
    }

    /// Periods worth offering: this calendar year and the one before it,
    /// plus the current financial year.
    private var pastPeriods: [TaxPack.Period] {
        let now = Date()
        let year = Calendar.current.component(.year, from: now)
        let month = Calendar.current.component(.month, from: now)
        var periods: [TaxPack.Period] = [.calendar(year), .calendar(year - 1)]
        if month >= 7 {
            periods.append(.financial(year))
        } else {
            periods.append(.financial(year - 1))
        }
        return periods
    }

    private var currentPeriod: TaxPack.Period {
        .calendar(Calendar.current.component(.year, from: Date()))
    }

    private var recentYears: [Int] {
        let year = Calendar.current.component(.year, from: Date())
        return [year, year - 1, year - 2]
    }

    private func quarterName(_ quarter: Int) -> String {
        ["Q1", "Q2", "Q3", "Q4"][quarter - 1]
    }

    /// Evidence: makeTaxPack(TidyCore.TaxPack.Period) -> (), with an async
    /// closure that awaits a throwing call returning Int (the number of
    /// papers packed).
    func makeTaxPack(_ period: TaxPack.Period) {
        Task { @MainActor in
            _model.makeTaxPack(period)
        }
    }

    /// Evidence: exportReceipts() -> () — a share of "Receipts for %@…".
    func exportReceipts() {
        _model.exportReceipts()
    }
}

/// One batch of changes, as a card that can open to show its files.
/// Evidence: Tidy.BatchCard (file-private) — _model: Environment<AppModel>,
/// batch: Tidy.AppModel.Batch, __expanded: LazyState<Bool>.
private struct BatchCard: View {

    @Environment(AppModel.self) private var _model
    let batch: AppModel.Batch
    @State private var __expanded = false

    var body: some View {
        StudioCard(radius: 14, highlighted: false) {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    withAnimation(.snappy) { __expanded.toggle() }
                } label: {
                    HStack(spacing: 10) {
                        DottedRing(dots: 10, size: 18, spinning: false, reduceMotion: false)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(batch.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.system(size: 12.5 * Studio.textScale, design: .serif))
                                .foregroundStyle(Studio.ink)
                            Text("\(batch.entries.count) sorted")
                                .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                                .foregroundStyle(Studio.muted)
                        }
                        Spacer()
                        if __expanded {
                            Text(batch.entries.allSatisfy(\.undone) ? "Undone" : "")
                                .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                                .foregroundStyle(Studio.muted)
                        }
                        Text(__expanded ? "▾" : "▸")
                            .font(.system(size: 11 * Studio.textScale, design: .serif))
                            .foregroundStyle(Studio.muted)
                    }
                }
                .buttonStyle(.plain)
                if __expanded {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(batch.entries) { entry in
                            Divider()
                            HStack(spacing: 8) {
                                Image(systemName: entry.category?.symbol ?? "doc")
                                    .font(.system(size: 12 * Studio.textScale))
                                    .foregroundStyle(Studio.accent)
                                    .contentTransition(.symbolEffect(.replace))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(entry.from.lastPathComponent)
                                        .font(.system(size: 12 * Studio.textScale, design: .serif))
                                        .foregroundStyle(entry.undone ? Studio.muted : Studio.ink)
                                        .strikethrough(entry.undone)
                                    Text(entry.to.lastPathComponent)
                                        .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                                        .foregroundStyle(Studio.muted)
                                }
                                Spacer()
                                Text(entry.undone ? "Undone" : "")
                                    .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                                    .foregroundStyle(Studio.muted)
                            }
                            .padding(.vertical, 6)
                        }
                    }
                }
                HStack {
                    Spacer()
                    Button {
                        _model.undo(batch) { }
                    } label: {
                        Label("Put Back Where It Was", systemImage: "arrow.uturn.backward")
                    }
                    .buttonStyle(PillButtonStyle())
                    .fixedSize()
                }
            }
            .padding(6)
        }
    }
}

// InsightDetailView lives in this file per the __swift5_reflstr pool map
// (HistoryView group), not InsightsView.
struct InsightDetailView: View {
    let insight: String
    let wide: Bool
    let onBack: (() -> ())?
    init(insight: String, wide: Bool, onBack: (() -> ())?) {
        self.insight = insight
        self.wide = wide
        self.onBack = onBack
    }
    var body: some View {
        VStack { }
    }
}
