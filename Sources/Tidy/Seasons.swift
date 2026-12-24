// Tidy/Seasons.swift — the four seasons the shop dresses in
// Evidence: Tidy.Season{automatic, spring, summer, autumn, winter};
// _Key_season default = .spring (defaultValue witness `mov w9, #1`);
// Season.resolved(on: Date, region: String?) — Calendar(identifier:
// .gregorian).component(.month, from: date), months 3–5→.spring, 6–8→.summer,
// 9–11→.autumn, else .winter; nil region → .spring; southern region set
// (22 codes from the outlined array at 0x100727b48) flips spring↔autumn,
// summer↔winter (swap table 0x01040302 in the flip branch).
import SwiftUI

enum Season: String, CaseIterable {
    case automatic
    case spring
    case summer
    case autumn
    case winter

    /// The half of the world that reads the year upside-down.
    private static let southern: Set<String> = [
        "AU", "NZ", "ZA", "AR", "CL", "UY", "PY", "BO", "PE", "BR", "NA",
        "BW", "LS", "SZ", "MZ", "ZW", "ZM", "MG", "MU", "FJ", "NC", "PG",
    ]

    /// The season the calendar says it is, south of the equator included.
    static func resolved(on date: Date, region: String?) -> Season {
        guard let region else { return .spring }
        let month = Calendar(identifier: .gregorian).component(.month, from: date)
        let season: Season
        switch month {
        case 3...5: season = .spring
        case 6...8: season = .summer
        case 9...11: season = .autumn
        default: season = .winter
        }
        guard southern.contains(region) else { return season }
        switch season {
        case .spring: return .autumn
        case .summer: return .winter
        case .autumn: return .spring
        case .winter: return .summer
        case .automatic: return .automatic
        }
    }
}

struct SeasonVignette: Equatable {
    let width: String
    init(width: String) {
        self.width = width
    }
}

struct PlumStamens: View {
    var body: some View { VStack { } }
}

/// The season the interface is dressed for, flowing through the environment.
extension EnvironmentValues {
    @Entry var season: Season = .spring
}
