import SwiftUI
import Charts

// Tidy/SpendingView.swift — reconstructed from binary reflection metadata +
// the demangled body-tree mangle (the lazy protocol-witness metadata at
// 0x1002c7a30 demangles to the COMPLETE view tree, quoted below).
//
// Evidence: __swift5_fieldmd 'Tidy.SpendingView' = { _model:
// Environment<AppModel>, __payments: State<[Payment]> (LazyState in the binary), __loading:
// LazyState<Bool>, __currency: LazyState<String?>, __width:
// LazyState<CGFloat>, onBack: (() -> ())? }.
//
// body tree (demangled):
//   VStack<TupleView<(
//     BackPill?,
//     DashHeader<(labelsHidden Picker<Text, String, ForEach<[(key: String,
//       value: [Payment])], String, Text.tag(String, includeOptional:)>>>)?>,
//     _ConditionalContent<
//       _ConditionalContent<
//         VStack<TupleView<(PlaceholderCard, PlaceholderCard)>>,   // loading
//         StudioCard<VStack<TupleView<(Text, Text)>>>>,            // empty
//       VStack<TupleView<(                                    // content
//         (padding(flexFrame(Group<_ConditionalContent<
//            HStack<(frame(VStack<(HeroFigure, Spacer, MiniFigures)>),
//                    flexFrame(VStack<(HStack<(Text, Spacer, Text?)>,
//                                      ColumnChart)>))>>),
//          VStack<(HeroFigure, MiniFigures,
//                  VStack<(HStack<(Text, Spacer, Text?)>, ColumnChart)>)>>>),
//         DashColumns<
//           StudioCard<VStack<(padding CardTitle<EmptyView>,
//             ForEach<[(offset: Int, element: (key: Date, value: [Payment]))], Date,
//               (padding(padding HStack<(CapsLabel, Spacer, Text)>),
//                ForEach<[(offset: Int, element: Payment)], URL,
//                  (RowRule?, help(HoverRow<...FileTile row...>))>)>)>>,
//           StudioCard<VStack<(CardTitle<EmptyView>,
//             ForEach<[(key: String, value: Double)], String,
//               accessibilityElement(Monogram+RankBar row)>)>>>)>>>?)>>
//
// Private members (all in the _02896DAB9AC976539F98236C1A80D20D pool):
//   load() async -> ()          — the .task loader
//   money(Double, String) -> String
//   hero(_:currency:wide:) -> some
//   ledger(_:currency:) -> some
//   vendors(_:currency:) -> some
// Strings (link-order after the file marker @0x6cdaa0):
//   "Spending is paused after the free week"
//   "Where the money went, by month and by who was paid, from your receipts and invoices."
//   "\\s*[₹$€£¥]\\s?[\\d,]+(\\.\\d+)?"  (amount pattern)
//   "^(Billed to|From|To)\\s*[-–:]\\s*"  (vendor pattern)
//   "Where the money "                  (split literal)
//   "From the receipts and invoices in your folders, read on this Mac. Amounts are as printed; currencies are kept apart, never converted."
//   "Reading receipts and invoices…"
//   "No receipts or invoices with an amount yet. They appear here once File Florist has read some."
//   "Spent this month"

struct Payment: Equatable {
    let file: URL
    let name: String
    let vendor: String
    let amount: String
    let value: Double
    let currency: String
    let date: Date
    init(file: URL, name: String, vendor: String, amount: String, value: Double, currency: String, date: Date) {
        self.file = file
        self.name = name
        self.vendor = vendor
        self.amount = amount
        self.value = value
        self.currency = currency
        self.date = date
    }
}

struct SpendingView: View {
    @Environment(AppModel.self) private var _model
    @State private var __payments: [Payment] = []
    @State private var __loading = true
    @State private var __currency: String? = nil
    @State private var __width: CGFloat = 0
    var onBack: (() -> ())?

    init(onBack: (() -> ())? = nil) {
        self.onBack = onBack
    }

    var body: some View {
        VStack {
            if let onBack {
                BackPill(title: "Spending", action: onBack)
            }
            DashHeader(eyebrow: "spending", before: "Where the money ",
                       accent: "went", line: "Where the money went, by month and by who was paid, from your receipts and invoices.") {
                Picker("Currency", selection: Binding(get: { __currency ?? "" }, set: { __currency = $0.isEmpty ? nil : $0 })) {
                    ForEach(Dictionary(grouping: __payments, by: \.currency).keys.sorted(), id: \.self) { key in
                        Text(key).tag(key, includeOptional: true)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize()
            }
            if _model.access == .unlicensed {
                PlaceholderCard(saying: "Spending is paused after the free week", figure: true, lines: 2)
            } else if __loading {
                VStack {
                    PlaceholderCard(saying: "Reading receipts and invoices…", figure: true, lines: 3)
                    PlaceholderCard(saying: "From the receipts and invoices in your folders, read on this Mac. Amounts are as printed; currencies are kept apart, never converted.", figure: false, lines: 3)
                }
            } else if __payments.isEmpty {
                // The original applies StudioCard as a modifier after the
                // content's own padding (session 32): padding → frame → card.
                VStack {
                    Text("No receipts or invoices with an amount yet.")
                    Text("They appear here once File Florist has read some.")
                }
                    .padding(34)
                    .studioCard(radius: 16)
            } else {
                // The original applies StudioCard as a modifier after the
                // content's own padding (session 32): padding → frame → card.
                hero(__payments, currency: __currency ?? __payments[0].currency, wide: __width > 700)
                    .padding(34)
                    .studioCard(radius: 16)
                DashColumns(wide: __width > 700, trailingWidth: 240,
                            leading: { ledger(__payments, currency: __currency ?? __payments[0].currency) },
                            trailing: { vendors(__payments, currency: __currency ?? __payments[0].currency) })
            }
        }
        .padding(EdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24))
        .frame(minWidth: 320, idealWidth: 560, maxWidth: .infinity,
               minHeight: 240, idealHeight: 460, maxHeight: .infinity, alignment: .top)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { new in
            __width = new
        }
        .task { await load() }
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
        .navigationTitle("Spending")
    }

    // MARK: - private members (the _02896… pool)

    /// The loader (.task closure #5, async): walks the recently-sorted
    /// history, reads each file's KeyDetails (the amount/vendor fields the
    /// regex cluster at 0x6cdaa0 feeds: "\\s*[₹$€£¥]\\s?[\\d,]+(\\.\\d+)?"
    /// and "^(Billed to|From|To)\\s*[-–:]\\s*") and keeps only papers with
    /// a value — "No receipts or invoices with an amount yet…" otherwise.
    /// "View.task @ Tidy/SpendingView.swift:" is the discriminator string
    /// right after the file marker.
    private func load() async {
        var papers: [Payment] = []
        var seen: Set<URL> = []
        for entry in _model.history where seen.insert(entry.from).inserted {
            let details = await _model.details(for: entry.from)
            if let value = details.value, let currency = details.currency,
               let date = details.date {
                papers.append(Payment(file: entry.from,
                                      name: entry.from.deletingPathExtension().lastPathComponent,
                                      vendor: details.vendor ?? entry.from.deletingLastPathComponent().lastPathComponent,
                                      amount: details.amount ?? "",
                                      value: value,
                                      currency: currency,
                                      date: date))
            }
        }
        let currencies = Dictionary(grouping: papers, by: \.currency).keys.sorted()
        let picked = currencies.count == 1 ? currencies.first : nil
        __payments = papers
        __currency = picked
        __loading = false
    }

    /// money(_:_) — 0x1002c788c: formats a Double with the currency code;
    /// the frinta/fcmp pair chooses 0 fraction digits when the value is
    /// integral, 2 otherwise (csel #2 / #0 on the exponent).
    private func money(_ value: Double, _ currency: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        formatter.maximumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    /// hero(_:currency:wide:) — the counters row.
    /// Demangled tree: Group<_ConditionalContent<
    ///   HStack<(frame(VStack<(HeroFigure, Spacer, MiniFigures)>),
    ///           flexFrame(VStack<(HStack<(Text, Spacer, Text?)>, ColumnChart)>))>,
    ///   VStack<(HeroFigure, MiniFigures,
    ///           VStack<(HStack<(Text, Spacer, Text?)>, ColumnChart)>)>>>
    /// — wide: hero figure left, chart right; narrow: stacked.
    private func hero(_ payments: [Payment], currency: String, wide: Bool) -> some View {
        let months = Dictionary(grouping: payments) { payment in
            Calendar.current.dateInterval(of: .month, for: payment.date)?.start ?? payment.date
        }.map { (date: $0.key, payments: $0.value) }
            .sorted { $0.date < $1.date }
        let thisMonth = Calendar.current.dateInterval(of: .month, for: Date())?.start ?? Date()
        let spentThisMonth = months.last(where: { $0.date == thisMonth })?
            .payments.reduce(0.0) { $0 + $1.value } ?? 0
        let lastMonth = Calendar.current.date(byAdding: .month, value: -1, to: thisMonth) ?? thisMonth
        let spentLastMonth = months.first(where: { $0.date == lastMonth })?
            .payments.reduce(0.0) { $0 + $1.value }
        let change: HeroFigure.Change? = spentLastMonth.map { last in
            HeroFigure.Change(text: money(spentThisMonth - last, currency),
                              direction: spentThisMonth >= last ? 1 : -1,
                              upIsGood: false)
        }
        let columns = months.map { month in
            ColumnChart.Column(date: month.date,
                               value: month.payments.reduce(0.0) { $0 + $1.value })
        }
        let figure = HeroFigure(label: "Spent this month",
                                value: money(spentThisMonth, currency),
                                change: change)
        let minis = MiniFigures(figures: [
            (value: money(payments.map(\.value).max() ?? 0, currency), label: "Largest"),
            (value: "\(payments.count)", label: "papers"),
        ])
        let most = months.max { a, b in
            a.payments.reduce(0.0) { $0 + $1.value } < b.payments.reduce(0.0) { $0 + $1.value }
        }.map { month in
            money(month.payments.reduce(0.0) { $0 + $1.value }, currency)
        } ?? ""
        let chart = VStack {
            HStack {
                Text("Each month")
                Spacer()
                Text("Most: \(most)")
            }
            ColumnChart(columns: columns, unit: .month, emphasised: nil,
                        describe: { self.money($0, currency) }, height: 120,
                        level: nil, axisFormat: .dateTime.month(.abbreviated))
        }
        return Group {
            if wide {
                HStack {
                    VStack { figure; Spacer(); minis }
                        .frame(width: 200)
                    chart.frame(minWidth: 240, maxWidth: .infinity)
                }
            } else {
                VStack {
                    figure
                    minis
                    chart
                }
            }
        }
    }

    /// ledger(_:currency:) — the month-by-month list.
    /// Demangled tree: StudioCard<VStack<(padding CardTitle<EmptyView>,
    /// ForEach<[(offset, (key: Date, value: [Payment]))], Date,
    ///   (padding(padding HStack<(CapsLabel, Spacer, Text)>),
    ///    ForEach<[(offset, Payment)], URL,
    ///      (RowRule?, help(HoverRow<FileTile row>))>)>)>>
    private func ledger(_ payments: [Payment], currency: String) -> some View {
        // The original applies StudioCard as a modifier after the
        // content's own padding (session 32): padding → frame → card.
        VStack(alignment: .leading, spacing: 0) {
            CardTitle(title: "Ledger", note: nil)
                .padding(.bottom, 6)
            let months = Dictionary(grouping: payments) { payment in
                Calendar.current.dateInterval(of: .month, for: payment.date)?.start ?? payment.date
            }.map { (key: $0.key, value: $0.value) }
                .sorted { $0.key < $1.key }
            ForEach(months, id: \.key) { month in
                HStack {
                    CapsLabel(text: month.key.formatted(.dateTime.month(.wide).year()), color: Studio.muted)
                    Spacer()
                    Text(month.value.reduce(0.0) { $0 + $1.value }.formatted(.number.precision(.fractionLength(0))))
                        .font(.custom("HiraginoSans-W6", fixedSize: 11 * Studio.textScale))
                        .foregroundStyle(Studio.ink)
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 4)
                ForEach(Array(month.value.enumerated()), id: \.element.file) { index, payment in
                    if index > 0 { RowRule(inset: 34) }
                    HoverRow { hovering in
                        HStack {
                            FileTile(url: payment.file, size: 22)
                            VStack(alignment: .leading) {
                                Text(payment.name)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Text(payment.vendor)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                            Spacer()
                            Text(money(payment.value, payment.currency))
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }
                    .help(payment.file.path)
                }
            }
        }
        .padding(14)
            .padding(20)
            .studioCard(radius: 16)
    }

    /// vendors(_:currency:) — who was paid most.
    /// Demangled tree: StudioCard<VStack<(CardTitle<EmptyView>,
    /// ForEach<[(key: String, value: Double)], String,
    ///   accessibilityElement(children: .ignore)
    ///     (HStack<(Monogram, HStack<(Text, Text)>)>, RankBar)>)>>
    private func vendors(_ payments: [Payment], currency: String) -> some View {
        // The original applies StudioCard as a modifier after the
        // content's own padding (session 32): padding → frame → card.
        VStack(alignment: .leading, spacing: 8) {
            CardTitle(title: "Most paid", note: nil)
            let totals = Dictionary(grouping: payments, by: \.vendor)
                .mapValues { list in list.reduce(0.0) { $0 + $1.value } }
                .sorted { $0.value > $1.value }
            let top = totals.first?.value ?? 0
            ForEach(totals, id: \.key) { vendor, total in
                HStack {
                    Monogram(name: vendor, size: 18)
                    VStack(alignment: .leading) {
                        Text(vendor).lineLimit(1)
                        Text(money(total, currency)).lineLimit(1)
                    }
                    RankBar(fraction: top > 0 ? total / top : 0)
                }
                .accessibilityElement(children: .ignore)
            }
        }
        .padding(14)
            .padding(20)
            .studioCard(radius: 16)
    }
}

// MARK: - HoverRow (evidence: Tidy.HoverRow — content: (Bool) -> A,
// __hovering: LazyState<Bool>; used by the ledger rows and the insights
// list; the Bool tells the row's content whether it is hovered so it can
// deepen its background).
struct HoverRow<Content: View>: View {
    @ViewBuilder var content: (Bool) -> Content
    @State private var __hovering = false

    var body: some View {
        content(__hovering)
            .background((__hovering ? Studio.ink : Studio.ink).opacity(__hovering ? 0.05 : 0))
            .onHover { __hovering = $0 }
    }
}
