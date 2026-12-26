import SwiftUI
import Charts
import AppKit

// Tidy/Dashboard.swift — the figures, columns and small cards the dash pages
// are made of. Evidence: FF_FIELDS (fieldmd) for every type below + the
// OverviewView dash tree (symbolic dump line 2272):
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

/// A month-by-month bar chart.
/// Evidence (body tree from the demangled (full in _8590…) pool):
///   Chart(columns) { BarMark with .annotation(position: .top, …) — the
///     annotation content an optional overlay showing (Text, Text) when
///     pointed/emphasised }
///   .chartXAxis { AxisMarks { AxisValueLabel(Text?(axisFormat)) } }
///   .chartYAxis { AxisMarks { … AxisValueLabel + AxisGridLine } }
///   plus the accessible summary row (Spacer, Text?, Text, frame,
///     HStack<ForEach<Column, Date, flexFrame(Text)>>) that renders the
///     tallied values as text under the marks.
/// makeChartDescriptor() (0x1000eec78, decoded) builds the AXChartDescriptor:
///   title "Value" (small-string 0x6857_6e65 = "Wen"… actually "When" + the
///   nil-able category list from columns' axisFormat dates), a numeric
///   AXNumericDataAxisDescriptor "Value" (range 0…max(values, 1), gridline
///   positions [0]), one AXChart.DataPoint per column via
///   initWithName:isContinuous:dataPoints:, and the summary line composed
///   from the describe closure (closure #2 (Double) -> String).
struct ColumnChart: View {
    let columns: [Column]
    let unit: Calendar.Component
    let emphasised: Date?
    let describe: (Double) -> String
    let height: CGFloat
    var level: (value: Double, label: String)?
    var axisFormat: Date.FormatStyle
    @State private var __pointed: String?

    /// One bar. Evidence: Column { date: Date, value: Double }, Identifiable
    /// with id: Date (ForEach<[Column], Date, …> in the demangled tree).
    struct Column: Identifiable, Equatable {
        let date: Date
        let value: Double
        var id: Date { date }
    }

    /// The accessibility rendering of the chart (makeChartDescriptor's data,
    /// reused by the visible summary row: the tallest column and its label).
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Spacer()
            if let level {
                Text(level.label)
                    .font(.custom("HiraginoSans-W6", fixedSize: 10 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
            Text(pointedSummary)
                .font(.custom("HiraginoSans-W6", fixedSize: 11 * Studio.textScale))
                .foregroundStyle(Studio.ink)
                .frame(height: 14, alignment: .leading)
            marks
                .frame(height: height)
            valuesRow
                .frame(height: 14)
        }
    }

    /// The Bars themselves. Evidence: Chart(columns) { BarMark(x: .value(
    /// "Month", date, unit:), y: .value("Value",)) with .annotation(
    /// position: .top) showing (date, value) when pointed, X axis = AxisMarks
    /// (.stride(by: unit)) with AxisValueLabel(axisFormat), Y axis = marks +
    /// gridlines, legend hidden.
    private var marks: some View {
        Chart(columns) { column in
            BarMark(
                x: .value("Month", column.date, unit: unit),
                y: .value("Value", column.value)
            )
            .foregroundStyle(emphasised == column.date ? Studio.accent : Studio.ink.opacity(0.75))
            .annotation(position: .top, alignment: .center) {
                if __pointed == column.date.formatted(axisFormat) {
                    VStack(spacing: 1) {
                        Text(column.date.formatted(axisFormat))
                            .font(.custom("HiraginoSans-W6", fixedSize: 9 * Studio.textScale))
                        Text(describe(column.value))
                            .font(.custom("HiraginoSans-W6", fixedSize: 9 * Studio.textScale))
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: unit)) {
                AxisValueLabel(format: axisFormat)
            }
        }
        .chartYAxis {
            AxisMarks {
                AxisGridLine()
            }
        }
        .chartLegend(ChartLegend.hidden)
    }

    /// The tallied values as text under the marks (the demangled
    /// HStack<ForEach<[Column], Date, flexFrame(Text)>> row).
    private var valuesRow: some View {
        HStack(spacing: 0) {
            ForEach(columns) { column in
                Text(describe(column.value))
                    .font(.custom("HiraginoSans-W5", fixedSize: 9 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                    .lineLimit(1)
                    .frame(minWidth: 0, maxWidth: .infinity, minHeight: 12,
                           maxHeight: .infinity, alignment: .top)
            }
        }
    }

    /// The line under the chart: the pointed column's value, else the total.
    private var pointedSummary: String {
        if let pointed = __pointed {
            for column in columns where column.date.formatted(axisFormat) == pointed {
                return describe(column.value)
            }
        }
        if let level {
            return describe(level.value)
        }
        let total = columns.reduce(0.0) { $0 + $1.value }
        return describe(total)
    }

    /// The VoiceOver chart descriptor (AXChartDescriptor) — evidence:
    /// makeChartDescriptor() 0x1000eec78; initWithTitle:categoryOrder: with
    /// title "Value"; AXNumericDataAxisDescriptor named "Value" with range
    /// 0…max(values, 1) (the fcsel 1.0/fmaxnm pair at 0x1000eef94-a4) and
    /// gridline positions [0]; one data point per column
    /// (initWithName:isContinuous:dataPoints:, name = the axisFormat'd date).
    func makeChartDescriptor() -> AXChartDescriptor {
        let axis = AXNumericDataAxisDescriptor(
            title: "Value",
            range: 0...(columns.map(\.value).max() ?? 1),
            gridlinePositions: [0]
        ) { describe($0) }
        let names = columns.map { $0.date.formatted(axisFormat) }
        let points = columns.map { column in
            AXDataPoint(name: column.date.formatted(axisFormat),
                        isContinuous: false,
                        values: [AXDataPointValue(name: "Value", value: column.value)])
        }
        return AXChartDescriptor(
            title: "Value",
            summary: describe(columns.reduce(0.0) { $0 + $1.value }),
            xAxis: AXCategoricalAxisDescriptor(title: "Month", categoryOrder: names),
            yAxis: axis,
            additionalAxes: [],
            dataPoints: points
        )
    }
}

/// The round initial-letter disc that stands for a person or site.
/// Evidence: fieldmd 'Tidy.Monogram' — name: String, size: CGFloat.
struct Monogram: Equatable {
    let name: String
    let size: CGFloat
    init(name: String, size: CGFloat) {
        self.name = name
        self.size = size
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

struct RowRule: View {
    let inset: CGFloat
    init(inset: CGFloat) {
        self.inset = inset
    }
    var body: some View {
        VStack { }
    }
}

/// A dash card's heading row: caps title, an optional note underneath, and
/// an optional trailing element on the right (the generic slot — fieldmd
/// 'Tidy.CardTitle' has trailing: A, and the dash tree uses CardTitle<EmptyView>).
struct CardTitle<Trailing: View>: View {
    let title: String
    let note: String?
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

struct HeroFigure: Equatable {
    struct Change: Equatable {
        let text: String
        let direction: Int
        let upIsGood: Bool?
    }

    let label: String
    let value: String
    let change: Change?
}

struct PlaceholderBar: View {
    let width: String
    let height: String
    init(width: String, height: String) {
        self.width = width
        self.height = height
    }
    var body: some View {
        VStack { }
    }
}

struct PlaceholderCard: View {
    let saying: String
    let figure: Bool
    let lines: Int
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
    let lit: Bool
    init(lit: Bool) {
        self.lit = lit
    }
    var body: some View {
        VStack { }
    }
}

enum Cue: String, CaseIterable {
    case brush
    case land
    case seal
    case chime
    case undo
    case attention
    case open
    case close
}
