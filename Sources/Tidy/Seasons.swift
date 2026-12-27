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

/// A wash of colour behind a page, painted for the season.
/// Evidence: struct (View) with fields _season: Environment<Season>,
/// _scheme: Environment<ColorScheme>, width: CGFloat; body draws via
/// GraphicsContext (closure #1 (inout GraphicsContext, CGSize) in body).
struct SeasonVignette: View {
    @Environment(\.season) private var _season
    @Environment(\.colorScheme) private var _scheme
    let width: CGFloat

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

/// The flower's heart: a cream disc with a ring of dark stamens.
/// VLM ground truth (stage-01 logo crop): "cream/off-white disc… with 6
/// small dark gray/near-black dots arranged in a ring inside the cream disc
/// (5–6 in a circle plus one near the middle)". The disc sits over the
/// petals' meeting point; the ring of six matches the plum-blossom mark.
struct PlumStamens: View {
    var body: some View {
        GeometryReader { geo in
            let radius = min(geo.size.width, geo.size.height) * 0.28
            ZStack {
                Circle()
                    .fill(Studio.card)
                ForEach(0..<6, id: \.self) { index in
                    Circle()
                        .fill(Studio.ink.opacity(0.8))
                        .frame(width: min(2.6, geo.size.width * 0.10),
                               height: min(2.6, geo.size.width * 0.10))
                        .offset(x: radius * cos(Double(index) / 6 * 2 * .pi - .pi / 2),
                                y: radius * sin(Double(index) / 6 * 2 * .pi - .pi / 2))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

/// The season the interface is dressed for, flowing through the environment.
extension EnvironmentValues {
    @Entry var season: Season = .spring
}
