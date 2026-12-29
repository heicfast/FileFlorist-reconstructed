// Tidy/Seasons.swift — the four seasons the shop dresses in
// Evidence: Tidy.Season{automatic, spring, summer, autumn, winter};
// _Key_season default = .spring (defaultValue witness `mov w9, #1`);
// instance method Season.resolved(on: Date, region: String?) -> Season
// (_$s4Tidy6SeasonO8resolved2on6regionAC10Foundation4DateV_SSSgtF — no static
// `Z`; called on AppModel._season at 0x1002efac8/0x1002f2d54/0x1002f3460 and
// in SmartRename.show 0x1002aad98) — Calendar(identifier:
// .gregorian).component(.month, from: date), months 3–5→.spring, 6–8→.summer,
// 9–11→.autumn, else .winter; nil region → self; southern region set
// (22 codes from the outlined array at 0x100727b48) flips spring→autumn,
// summer→winter, autumn→spring, winter/automatic→summer (table 0x01040302
// indexed by rawValue in the flip branch).
import SwiftUI

enum Season: String, CaseIterable {
    case automatic
    case spring
    case summer
    case autumn
    case winter

    /// The picker's line for each season (the settings pane's menu).
    /// Evidence: the cstring cluster 0x6cb780-0x6cb870 — 'The branch
    /// through the year: white plum blossom, green leaves, gold ginkgo
    /// leaves or snow…', 'Spring: plum blossom' (0x6cb850), 'Summer:
    /// fireflies' (0x6cb830), 'Autumn: golden leaves' (0x6cb810), and
    /// 'Follow the calendar (now %@)' (0x6cb870 — the automatic line,
    /// formatted with the resolved season).
    var pickerTitle: String {
        switch self {
        case .automatic: return "Follow the calendar"
        case .spring: return "Spring: plum blossom"
        case .summer: return "Summer: fireflies"
        case .autumn: return "Autumn: golden leaves"
        case .winter: return "Winter: snow"
        }
    }

    /// The half of the world that reads the year upside-down.
    private static let southern: Set<String> = [
        "AU", "NZ", "ZA", "AR", "CL", "UY", "PY", "BO", "PE", "BR", "NA",
        "BW", "LS", "SZ", "MZ", "ZW", "ZM", "MG", "MU", "FJ", "NC", "PG",
    ]

    /// The season the calendar says it is, south of the equator included.
    func resolved(on date: Date, region: String?) -> Season {
        guard let region else { return self }
        let month = Calendar(identifier: .gregorian).component(.month, from: date)
        let season: Season
        switch month {
        case 3...5: season = .spring
        case 6...8: season = .summer
        case 9...11: season = .autumn
        default: season = .winter
        }
        guard Self.southern.contains(region) else { return season }
        switch season {
        case .spring: return .autumn
        case .summer: return .winter
        case .autumn: return .spring
        default: return .summer
        }
    }
}

/// The leaf colours of two seasons. Evidence: one-time initialisers
/// `autumn` 0x100266acc (4 colours, array storage 0x40 bytes) and `summer`
/// 0x100266ce4 (3 colours, 0x38 bytes) in Seasons.o; PetalShower.draw takes
/// Leaf.autumn[tint % count] for the autumn leaves (0x10009c794-0x10009c7c4).
enum Leaf {
    static let autumn: [Color] = [
        Color(red: 0.773, green: 0.565, blue: 0.212),
        Color(red: 0.851, green: 0.682, blue: 0.341),
        Color(red: 0.698, green: 0.682, blue: 0.173),
        Color(red: 0.902, green: 0.753, blue: 0.173),
    ]
    static let summer: [Color] = [
        Color(red: 0.42, green: 0.62, blue: 0.3),
        Color(red: 0.52, green: 0.7, blue: 0.3),
        Color(red: 0.52, green: 0.53, blue: 0.27),
    ]
}

/// A wash of colour behind a page, painted for the season.
/// Evidence: struct (View) with fields _season: Environment<Season>,
/// _scheme: Environment<ColorScheme>, width: CGFloat; body draws via
/// GraphicsContext (closure #1 (inout GraphicsContext, CGSize) in body).
struct SeasonVignette: View {
    @Environment(\.season) private var _season
    @Environment(\.colorScheme) private var _scheme
    var width: CGFloat

    var body: some View {
        Canvas { context, size in
            let hues: [Season: Color] = [
                .spring: Color(red: 0.96, green: 0.91, blue: 0.86),
                .summer: Color(red: 0.97, green: 0.93, blue: 0.82),
                .autumn: Color(red: 0.95, green: 0.88, blue: 0.78),
                .winter: Color(red: 0.93, green: 0.93, blue: 0.94),
            ]
            let gradient = Gradient(colors: [hues[_season] ?? .gray.opacity(0.2), .clear])
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(gradient,
                                              startPoint: .zero,
                                              endPoint: CGPoint(x: 0, y: size.height)))
        }
        .frame(width: width)
        .accessibilityHidden(true)
    }
}

/// A six-armed snow crystal: each arm runs from the centre to its tip at
/// angle (arm + 1)·π/3, with two short forks at 56% of the way out, ±π/4
/// from the arm and 5% of the radius long. Evidence: static path(radius:)
/// 0x100268244 (Seasons.o): sincos per angle, 0x3fe199999999999a = 0.56,
/// 0x3fd47ae147ae147b = 0.05, ±0x3fe921fb54442d18 = ±π/4, loop x21 == 6.
enum SnowCrystal {
    static func path(radius: CGFloat) -> Path {
        var path = Path()
        for arm in 0..<6 {
            let angle = Double(arm + 1) * .pi / 3
            let tip = CGPoint(x: radius * cos(angle), y: radius * sin(angle))
            path.move(to: .zero)
            path.addLine(to: tip)
            let fork = CGPoint(x: tip.x * 0.56, y: tip.y * 0.56)
            path.move(to: fork)
            path.addLine(to: CGPoint(x: fork.x + radius * 0.05 * cos(angle - .pi / 4),
                                     y: fork.y + radius * 0.05 * sin(angle - .pi / 4)))
            path.move(to: fork)
            path.addLine(to: CGPoint(x: fork.x + radius * 0.05 * cos(angle + .pi / 4),
                                     y: fork.y + radius * 0.05 * sin(angle + .pi / 4)))
        }
        return path
    }
}

/// The season the interface is dressed for, flowing through the environment.
extension EnvironmentValues {
    @Entry var season: Season = .spring
}
