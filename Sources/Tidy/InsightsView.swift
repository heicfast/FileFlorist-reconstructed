// Tidy/InsightsView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

enum CardKind: String, CaseIterable {
    case row
    case grid
}

struct CardModel: View {
    let id: String
    let planned: String
    let sorted: String
    init(id: String, planned: String, sorted: String) {
        id = id
        planned = planned
        sorted = sorted
    }
    var body: some View {
        VStack { }
    }
}

struct CardTally: View {
    var body: some View {
        VStack { }
    }
}

struct ColumnChart: Equatable {
    let columns: String
    let unit: String
    let emphasised: String
    let describe: SSSdc
    let height: String
    let level: Sd5value_SS5labeltSg
    let axisFormat: String
    init(columns: String, unit: String, emphasised: String, describe: SSSdc, height: String, level: Sd5value_SS5labeltSg, axisFormat: String) {
        columns = columns
        unit = unit
        emphasised = emphasised
        describe = describe
        height = height
        level = level
        axisFormat = axisFormat
    }
}

struct InsightChart: Equatable {
    let insight: String
    let height: String
    init(insight: String, height: String) {
        insight = insight
        height = height
    }
}

struct InsightDetailView: View {
    let insight: String
    let wide: Bool
    let onBack: (() -> ())?
    init(insight: String, wide: Bool, onBack: (() -> ())?) {
        insight = insight
        wide = wide
        onBack = onBack
    }
    var body: some View {
        VStack { }
    }
}

struct InsightsView: View {
    var body: some View {
        VStack { }
    }
}

enum InsightKind: String, CaseIterable {
    case bills
    case expiring
    case spending
    case trips
    case tax
    case studies
    case memories
    case screenshots
    case videos
    case storage
}

struct CardTitle: View {
    let title: String
    let note: String?
    let trailing: String
    init(title: String, note: String?, trailing: String) {
        title = title
        note = note
        trailing = trailing
    }
    var body: some View {
        VStack { }
    }
}


public struct DueList: Codable, Equatable, Sendable {
    public let items: String
    public let title: String
    public let _scheme: String
    public init(items: String, title: String, _scheme: String) {
        self.items = items
        self.title = title
        self._scheme = _scheme
    }
}
