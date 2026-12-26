import SwiftUI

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

struct ColumnChart: View {
    let columns: [Column]
    let unit: Calendar.Component
    let emphasised: Date?
    let describe: (Double) -> String
    let height: CGFloat
    var level: (value: Double, label: String)?
    var axisFormat: Date.FormatStyle
    @State private var __pointed: String?

    var body: some View { EmptyView() }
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
