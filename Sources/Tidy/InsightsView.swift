import SwiftUI

// Tidy/InsightsView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/SearchView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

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

struct InsightsView: View {
    var body: some View {
        VStack { }
    }
}

struct InsightChart: Equatable {
    let insight: String
    let height: String
    init(insight: String, height: String) {
        self.insight = insight
        self.height = height
    }
}

struct BackPill: View {
    let title: String
    let action: String
    init(title: String, action: String) {
        self.title = title
        self.action = action
    }
    var body: some View {
        VStack { }
    }
}

enum CardKind: String, CaseIterable {
    case row
    case grid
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
