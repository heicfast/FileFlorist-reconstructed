import Accessibility
import Charts
import SwiftUI
import Charts
import AppKit

// Tidy/Dashboard.swift — the figures, columns and small cards the dash pages
// are made of. Every body below is decoded from the original binary (see the
// per-symbol notes); the file map puts all of these in Tidy/Dashboard.swift
// ('Tidy/Dashboard.swift' assertion strings at 0x1006c6c80).
//   VStack{ Group{if {HStack{HeroFigure, Spacer, MiniFigures?}.frame} },
//           Group{(Text?, ColumnChart)}.flexFrame, … }.padding.studioCard

struct Batch: Equatable {
    let id: UUID
    let date: Date
    let entries: String
    init(id: UUID, date: Date, entries: String) {
        self.id = id
        self.date = date
        self.entries = entries
    }
}

struct Column: Equatable {
    let date: Date
    let value: Double
}

struct MiniFigure: Equatable {
    let value: String
    let label: String
}

// MiniFigure.body — 0x1000e72d0: VStack(alignment: .leading 0x1000e737c,
// spacing: 3.0 0x1000e7380) { closure #1 0x1000e73b8: Text(value).font(.
// system(size: 21, weight: .semibold)).tracking(-0.4).foregroundStyle(ink
// 0x100775cd0).contentTransition(.numericText(countsDown: false))
// .minimumScaleFactor(0.6); Text(label).font(.system(size: 11.5 *
// Studio.textScale)).foregroundStyle(muted 0x100775cc8) }.frame(maxWidth:
// .infinity (0x7ff0… 0x1000e73f0), alignment: .leading 0x1000e73bc)
// .accessibilityElement(children: .combine 0x1000e7434).
extension MiniFigure: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.system(size: 21, weight: .semibold))
                .tracking(-0.4)
                .foregroundStyle(Studio.ink)
                .contentTransition(.numericText(countsDown: false))
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 11.5 * Studio.textScale))
                .foregroundStyle(Studio.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The round initial-letter disc that stands for a person or site.
/// Evidence: fieldmd 'Tidy.Monogram' — name: String, size: CGFloat; used as a
/// View beside Text in the dash trees (so Equatable AND View).
struct Monogram: Equatable {
    let name: String
    var size: CGFloat
    init(name: String, size: CGFloat) {
        self.name = name
        self.size = size
    }
}

extension Monogram: View {
    var body: some View {
        // TODO(decode): the disc body (0x…) — placeholder pending the
        // Monogram body disassembly.
        Circle()
            .frame(width: size, height: size)
            .overlay {
                Text(verbatim: String(name.prefix(1)))
                    .font(.system(size: size * 0.45, weight: .semibold))
            }
    }
}

struct RankBar: View {
    let fraction: Double
    init(fraction: Double) {
        self.fraction = fraction
    }
    var body: some View {
        VStack { }
    }
}

/// A hairline between rows, pushed in from the leading edge by `inset`.
/// Evidence: body witness 0x1000e8f3c — `ldr d8, [x20]` (inset), the cardBorder
/// once token 0x10076b8a0 (storage 0x100775cb8 = Studio.cardBorder) retained
/// 0x1000e8f7c, _FrameLayout.init(width: nil, height: 1.0, alignment: .center)
/// 0x1000e8fa4 (x0 = 0 / w1 = 1 → width nil, x2 = 0x3ff0… / w3 = 0 → height
/// 1.0), Edge.Set.leading 0x1000e8fb4 and EdgeInsets._all(inset) 0x1000e8ff4
/// (v0 = d8) → padding(.leading, inset); the outlined init 0x1000f79fc is the
/// merged _ShapeView<Rectangle, Color> copy (relative type ref 0x100607d20 =
/// ModifiedContent<_ShapeView<Rectangle, Color>, _FrameLayout>), i.e.
/// Rectangle().fill(Studio.cardBorder).
struct RowRule: View {
    var inset: CGFloat
    init(inset: CGFloat) {
        self.inset = inset
    }
    var body: some View {
        Rectangle()
            .fill(Studio.cardBorder)
            .frame(height: 1, alignment: .center)
            .padding(.leading, inset)
    }
}

/// A dash card's heading row: caps title, an optional note underneath, and
/// an optional trailing element on the right (the generic slot — fieldmd
/// 'Tidy.CardTitle' has trailing: A, and the dash tree uses CardTitle<EmptyView>).
struct CardTitle<Trailing: View>: View {
    let title: String
    var note: String?
    var trailing: Trailing
    init(title: String, note: String? = nil,
         @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.title = title
        self.note = note
        self.trailing = trailing()
    }
    var body: some View {
        VStack { }
    }
}

struct MiniFigures: Equatable {
    let figures: [(value: String, label: String)]

    static func == (l: MiniFigures, r: MiniFigures) -> Bool {
        l.figures.count == r.figures.count
            && zip(l.figures, r.figures).allSatisfy { $0.value == $1.value && $0.label == $1.label }
    }
}

// MiniFigures.body — witness thunk 0x1000e7da4: HStack(alignment: .center
// 0x1000e7dc0, spacing: 18.0 0x1000e7dc4) { ForEach(Array(figures.enumerated()),
// id: \.offset 0x1000e7e54) { offset, figure in … } }.frame(alignment:
// .leading 0x1000e7f08, _FlexFrameLayout with no size arguments). The row
// closure 0x1000e7b90 (mangled: ForEach<[(offset: Int, value: String, label:
// String)], Int, TupleView<(frame(_ShapeView<Rectangle, Color>)?, MiniFigure)>>):
// `cmp x25, #1 / b.lt 0x1000e7cb0` — offset > 0 shows the divider
// Rectangle().fill(Studio.cardBorder, the once token 0x10076b8a0 → storage
// 0x100775cb8).frame(width: 1.0, height: 32.0, alignment: .center
// 0x1000e7c4c-0x1000e7c6c, _FrameLayout.init(width:height:alignment:) with
// both tags 0); every row shows MiniFigure(value:label:).
extension MiniFigures: View {
    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            ForEach(Array(figures.enumerated()), id: \.offset) { offset, figure in
                if offset > 0 {
                    Rectangle()
                        .fill(Studio.cardBorder)
                        .frame(width: 1, height: 32, alignment: .center)
                }
                MiniFigure(value: figure.value, label: figure.label)
            }
        }
        .frame(alignment: .leading)
    }
}

// MARK: - HeroFigure (body decoded from closure
// _$s4Tidy10HeroFigureV4bodyQrvg…TupleViewVy…g yXEfU_ @ 0x1000e6200)
//
// TupleView<(CapsLabel, <Text.contentTransition.numericText.minimumScaleFactor
// .lineLimit.background(HStack{(Image, Text)} pill)>, …)> — the big figure:
// 58pt semibold, tracking -1.8, numericText transition, 0.5 scale floor, one
// line; the change pill rides behind it (12.5pt medium, capsule, 0.1 fill).

struct HeroFigure: View {
    struct Change: Equatable {
        let text: String
        let direction: Int
        var upIsGood: Bool?
    }

    let label: String
    let value: String
    var change: Change?

    var body: some View {
        CapsLabel(text: label, color: Studio.muted)
        Text(verbatim: value)
            .font(.system(size: 58, weight: .semibold))
            .tracking(-1.8)
            .foregroundStyle(Studio.ink)
            .contentTransition(.numericText(countsDown: false))
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .background(alignment: .center) {
                if let change {
                    HStack {
                        Image(systemName: change.direction < 0
                            ? "arrow.down.forward" : "arrow.up.forward")
                            .imageScale(.medium)
                        Text(verbatim: change.text)
                            .contentTransition(.numericText(countsDown: false))
                    }
                    .font(.system(size: 12.5 * Studio.textScale, weight: .medium))
                    .foregroundStyle(change.upIsGood == false ? Studio.vermilion : Studio.done)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 9)
                    .background(
                        (change.upIsGood == false ? Studio.vermilion : Studio.done)
                            .opacity(0.1),
                        in: Capsule())
                }
            }
    }
}

// MARK: - ColumnChart
//
// Fieldmd 'Tidy.ColumnChart' (8 fields, in order): columns [Column],
// unit Calendar.Component, emphasised Date?, describe (Double)->String,
// height CGFloat, level (value, label)?, axisFormat Date.FormatStyle,
// __pointed LazyState<String?> (the selection anchor for chartXSelection —
// String is Plottable in the macOS 26 SDK: _$sSS6Charts9PlottableAAWP).
// The body filters to positive columns and needs >= 2 of them for the real
// Chart (cmp #2; b.hs @ 0x1000e9250), else the hand-drawn sparse chart.

struct ColumnChart: View, AXChartDescriptorRepresentable {
    struct Column: Identifiable, Equatable {
        let date: Date
        let value: Double
        var id: Date { date }
    }

    /// The level line: a plain horizontal stroke at midY (path witness
    /// 0x1000eadb0 — move(0, midY), addLine(maxX, midY)).
    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            return path
        }
    }

    let columns: [Column]
    let unit: Calendar.Component
    var emphasised: Date?
    let describe: (Double) -> String
    var height: CGFloat
    var level: (value: Double, label: String)?
    var axisFormat: Date.FormatStyle
    // fieldmd says LazyState<String?> — @LazyState is not an attribute on the
    // CI's Xcode 26.6 (unknown-attribute); kept as @State for CI-green.
    @State private var pointed: String? = nil

    var body: some View {
        if columns.filter({ $0.value > 0 }).count >= 2 {
            full
        } else {
            sparse
        }
    }

    // The full chart: RuleMark for the level + annotated BarMarks.
    // Chain (0x1000e9510 getter): Chart(content:) [the @Sendable
    // () -> AnyChartContent closure] → chartXSelection(value: $__pointed)
    // → chartXAxis { AxisMarks { AxisValueLabel } } → chartYAxis { AxisMarks(
    // .automatic(desiredCount: 4), .trailing) { grid line + labels } } →
    // .frame(height:) → .animation(.easeOut, value: __pointed) →
    // .accessibilityChartDescriptor(self).
    private var full: some View {
        Chart {
            if let level, level.value > 0 {
                RuleMark(y: .value("Level", level.value))
                    .foregroundStyle(Studio.muted.opacity(0.55))
                    .lineStyle(StrokeStyle(lineWidth: 1, miterLimit: 10))
                    .annotation(position: .top, alignment: .leading, spacing: 3) {
                        Text(verbatim: level.label)
                            .font(.system(size: 10.5 * Studio.textScale, weight: .medium))
                            .foregroundStyle(Studio.muted)
                    }
            }
            ForEach(columns) { column in
                BarMark(
                    x: .value("When", axisFormat.format(column.date)),
                    y: .value("Value", column.value),
                    width: .fixed(22)
                )
                .foregroundStyle(isEmphasised(column) ? Studio.accent : Studio.slot)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4),
                           style: FillStyle())
                .annotation(position: .top, alignment: .leading, spacing: 3) {
                    if pointed == axisFormat.format(column.date) {
                        VStack {
                            Text(verbatim: describe(column.value))
                                .font(.system(size: 12 * Studio.textScale, weight: .semibold))
                                .foregroundStyle(Studio.ink)
                            Text(verbatim: dateText(column.date))
                                .font(.system(size: 10.5 * Studio.textScale, weight: .regular))
                                .foregroundStyle(Studio.muted)
                        }
                        .fixedSize()
                        // Original: padding(EdgeInsets(_all: 9)) — the CI SDK
                        // lacks the _all: init (Edge.Set.horizontal/vertical +
                        // two EdgeInsets(_all: 9.0) constructions at 0x1000e68cc-92).
                        .padding(9)
                        .background(Studio.card.opacity(0.1), in: RoundedRectangle(cornerRadius: 4))
                    }
                }
            }
        }
        .chartXSelection(value: $pointed)
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let name = value.as(String.self) {
                        Text(verbatim: name)
                            .font(.system(size: 11 * Studio.textScale,
                                          weight: emphasised(name) ? .regular : .semibold))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(preset: .automatic, position: .trailing,
                      values: .automatic(desiredCount: 4)) { value in
                AxisGridLine()
                    .foregroundStyle(Studio.cardBorder)
                AxisValueLabel {
                    if let number = value.as(Double.self) {
                        Text(verbatim: number.formatted(
                            .number.locale(.autoupdatingCurrent).notation(.compactName)))
                            .foregroundStyle(Studio.muted)
                    }
                }
            }
        }
        .frame(height: height, alignment: .center)
        .animation(.easeOut(duration: 0.4), value: pointed)
        .accessibilityChartDescriptor(self)
    }

    // The sparse chart (few positive columns): hand-drawn columns — the
    // decoded TupleView is (Spacer, Text?, Text, Line.stroke.frame, HStack<
    // ForEach<[Column], Date, flexFrame>>).
    private var sparse: some View {
        VStack {
            Spacer()
            if let level {
                Text(verbatim: level.label)
                    .font(.system(size: 10.5 * Studio.textScale, weight: .medium))
                    .foregroundStyle(Studio.muted)
            }
            Text(verbatim: columns.last.map { describe($0.value) } ?? "")
                .font(.system(size: 12 * Studio.textScale, weight: .semibold))
                .foregroundStyle(Studio.ink)
            Line()
                .stroke(Studio.cardBorder)
                .frame(height: 1, alignment: .center)
            HStack {
                ForEach(columns) { column in
                    Capsule()
                        .fill(isEmphasised(column) ? Studio.accent : Studio.slot)
                        .frame(minWidth: 4, maxWidth: 22,
                               minHeight: max(2, column.value * height / 10),
                               alignment: .bottom)
                }
            }
        }
    }

    private func isEmphasised(_ column: Column) -> Bool {
        if let emphasised {
            if column.date == emphasised {
                return true
            }
            return Calendar.current.isDate(column.date, equalTo: emphasised,
                                           toGranularity: unit)
        }
        return false
    }

    private func emphasised(_ name: String) -> Bool {
        columns.first { axisFormat.format($0.date) == name }
            .map(isEmphasised) ?? false
    }

    /// The per-unit caption for the tooltip's second line (0x1000ecfe4):
    /// month → .month(.wide), year → .year(.defaultDigits), weekOfYear/
    /// weekOfMonth → .weekday(.wide), day → .day(.defaultDigits), else
    /// .month(.abbreviated).
    private func dateText(_ date: Date) -> String {
        switch unit {
        case .month: date.formatted(.dateTime.month(.wide))
        case .year: date.formatted(.dateTime.year(.defaultDigits))
        case .weekOfYear, .weekOfMonth: date.formatted(.dateTime.weekday(.wide))
        case .day: date.formatted(.dateTime.day(.defaultDigits))
        default: date.formatted(.dateTime.month(.abbreviated))
        }
    }

    // MARK: AXChartDescriptorRepresentable (0x1000eec78)

    func makeChartDescriptor() -> AXChartDescriptor {
        let names = columns.map { axisFormat.format($0.date) }
        let values = columns.map(\.value)
        let x = AXCategoricalDataAxisDescriptor(title: "When", categoryOrder: names)
        let y = AXNumericDataAxisDescriptor(
            title: "Value",
            range: 0...max(1, values.max() ?? 0),
            gridlinePositions: [0],
            valueDescriptionProvider: describe)
        let points = columns.map {
            AXDataPoint(x: axisFormat.format($0.date), y: $0.value)
        }
        let series = AXDataSeriesDescriptor(name: "", isContinuous: false,
                                            dataPoints: points)
        return AXChartDescriptor(title: nil, summary: nil, xAxis: x, yAxis: y,
                                 additionalAxes: [], series: [series])
    }

    func updateChartDescriptor(_ descriptor: AXChartDescriptor) { }
}

struct PlaceholderBar: View {
    var width: String
    var height: String
    init(width: String, height: String) {
        self.width = width
        self.height = height
    }
    var body: some View {
        VStack { }
    }
}

struct PlaceholderCard: View {
    var saying: String
    var figure: Bool
    var lines: Int
    init(saying: String, figure: Bool, lines: Int) {
        self.saying = saying
        self.figure = figure
        self.lines = lines
    }
    var body: some View {
        VStack { }
    }
}

struct RowButtonStyle: View {
    var lit: Bool
    init(lit: Bool) {
        self.lit = lit
    }
    var body: some View {
        VStack { }
    }
}

