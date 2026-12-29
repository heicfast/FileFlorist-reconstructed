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

// The branch's seasonal dressing — Tidy/Seasons.o compiles limb(nearest:)
// 0x100268130, drawLimb(_:in:dark:season:stalks:) 0x1002683f0 (its min(by:)
// closure sits on line 132 and its snow map on line 148 of the original file),
// drawBlossom(radius:turn:in:dark:) 0x100268db0 and drawBud(turn:in:dark:
// season:) 0x1002695dc; smooth/stroke/body live in Washi.swift and the three
// point tables (limbs/blossoms/buds) in LivingBranch.swift.
// Decoded facts: limbs' storage is five 24-byte tuples (points buffer, from,
// to) at 0x100723d40 — stroke widths (10,1.2), (3.4,.9), (3,0.8), (2.6,.8),
// (2.2,.7); drawLimb bounds-checks the index against 5 (b.hi trap), keeps
// the stalk twigs only when the nearest smoothed point is > 3 pt away, draws
// the knots (433,32.6), (249,49.6), (177,60.6) on limb 0 alone and the snow
// cap on limbs 0-2 in winter; drawBlossom's gradient colours are 0.992/0.973,
// 0.965/0.922/0.839 and 0.914/0.827/0.659 (y = -0.96 → 0), its petal edge
// 0.55 wide, the filament brown 0.612/0.416/0.165 at 0.8, anthers
// 0.92/0.7/0.3; drawBud reads season (cmp #4) and never the `Arg[4]` slot.
extension SakuraBranch {
    /// Which limb hangs nearest to a point: every point of every smoothed limb
    /// is measured (hypot) and the closest one names its limb.
    static func limb(nearest point: CGPoint) -> Int {
        var best = 0
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for (index, limb) in limbs.enumerated() {
            for unit in smooth(limb.points) {
                let distance = hypot(unit.x - point.x, unit.y - point.y)
                if distance < bestDistance {
                    bestDistance = distance
                    best = index
                }
            }
        }
        return best
    }

    /// One limb: the smoothed line inked in, a curved twig to every stalk
    /// farther than 3 pt from its nearest line point (width 0.3, round, 0.75
    /// ink), three knots on the main limb (index 0) and, in winter on the
    /// three main limbs, a snow cap (the line minus its last point, lifted
    /// 0.3·from, widened 0.62·from → max(1.4·to, 1.2), white with a faint
    /// grey edge). Ink: dark 0.62/0.53/0.40 at 0.75, light 0.17/0.15/0.12 at
    /// 0.86 (the SeasonVignette ink).
    static func drawLimb(_ index: Int, in context: inout GraphicsContext, dark: Bool, season: Season,
                        stalks: [CGPoint]) {
        let limb = limbs[index]
        let ink = dark
            ? Color(red: 0.62, green: 0.53, blue: 0.4).opacity(0.75)
            : Color(red: 0.17, green: 0.15, blue: 0.12).opacity(0.86)
        let line = smooth(limb.points)
        for stalk in stalks {
            let near = line.min { hypot($0.x - stalk.x, $0.y - stalk.y) < hypot($1.x - stalk.x, $1.y - stalk.y) }!
            guard hypot(near.x - stalk.x, near.y - stalk.y) > 3 else { continue }
            var twig = Path()
            twig.move(to: near)
            twig.addQuadCurve(to: stalk, control: CGPoint(x: (stalk.x + near.x) / 2 + (stalk.y - near.y) * 0.2,
                                                         y: (stalk.y + near.y) / 2 - (stalk.x - near.x) * 0.2))
            context.stroke(twig, with: .color(ink.opacity(0.75)),
                            style: StrokeStyle(lineWidth: 0.3, lineCap: .round))
        }
        context.fill(stroke(through: line, from: limb.from, to: limb.to), with: .color(ink))
        if index == 0 {
            context.fill(Path(ellipseIn: CGRect(x: 433, y: 32.6, width: 6, height: 4.8)), with: .color(ink))
            context.fill(Path(ellipseIn: CGRect(x: 249, y: 49.6, width: 6, height: 4.8)), with: .color(ink))
            context.fill(Path(ellipseIn: CGRect(x: 177, y: 60.6, width: 6, height: 4.8)), with: .color(ink))
        }
        if season == .winter, index <= 2 {
            let snow = line.dropLast().map { CGPoint(x: $0.x, y: $0.y - limb.from * 0.3) }
            let cap = stroke(through: snow, from: limb.from * 0.62, to: max(limb.to * 1.4, 1.2))
            context.fill(cap, with: .color(Color(white: dark ? 0.94 : 1)))
            context.stroke(cap, with: .color(Color(red: 0.6, green: 0.56, blue: 0.5).opacity(dark ? 0.2 : 0.35)), lineWidth: 0.7)
        }
    }

    /// A plum blossom: five SakuraPetal shapes, each turned by the running angle (turn + Σ i·2π/5),
    /// filled with a three-stop cream gradient (bottom → top) and edged 0.55 wide in the petal brown;
    /// a 0.4·radius centre disc; then eight filaments (i·2π/8 from that same final angle),
    /// 0.36·radius long (width 0.5, brown at 0.8) with 1.6-pt anther dots.
    static func drawBlossom(radius: CGFloat, turn: Double, in context: inout GraphicsContext, dark: Bool) {
        let petal = Color(red: 0.722, green: 0.541, blue: 0.29).opacity(dark ? 0.35 : 0.45)
        var angle = turn
        for index in 0..<5 {
            angle += Double(index) * 2 * .pi / 5
            context.rotate(by: .radians(angle))
            let shape = SakuraPetal().path(in: CGRect(x: -0.48 * radius, y: -0.96, width: 0.96 * radius, height: 1.02 * radius))
            context.fill(shape, with: .linearGradient(
                Gradient(colors: [Color(red: 1, green: 0.992, blue: 0.973),
                                 Color(red: 0.965, green: 0.922, blue: 0.839),
                                 Color(red: 0.914, green: 0.827, blue: 0.659)]),
                startPoint: CGPoint(x: 0, y: -0.96), endPoint: .zero))
            context.stroke(shape, with: .color(petal), lineWidth: 0.55)
        }
        context.fill(Path(ellipseIn: CGRect(x: -0.2 * radius, y: -0.2 * radius, width: 0.4 * radius, height: 0.4 * radius)),
                     with: .color(Color(red: 0.698, green: 0.478, blue: 0.173)))
        for stamen in 0..<8 {
            let a = angle + Double(stamen) * 2 * .pi / 8
            let tip = CGPoint(x: cos(a) * radius * 0.36, y: sin(a) * radius * 0.36)
            var filament = Path()
            filament.move(to: .zero)
            filament.addLine(to: tip)
            context.stroke(filament, with: .color(Color(red: 0.612, green: 0.416, blue: 0.165).opacity(0.8)), lineWidth: 0.5)
            context.fill(Path(ellipseIn: CGRect(x: tip.x - 0.8, y: tip.y - 0.8, width: 1.6, height: 1.6)),
                         with: .color(Color(red: 0.92, green: 0.7, blue: 0.3)))
        }
    }

    /// A bud, turned by `turn`: in winter a brown 4.8×7 body with a white
    /// cap; otherwise a green 4.4×4 oval over a 6.4×9 sepal.
    static func drawBud(turn: Double, in context: inout GraphicsContext, dark: Bool, season: Season) {
        context.rotate(by: .radians(turn))
        if season == .winter {
            context.fill(Path(ellipseIn: CGRect(x: -2.4, y: -5, width: 4.8, height: 7)),
                         with: .color(Color(red: 0.42, green: 0.325, blue: 0.251).opacity(dark ? 0.8 : 0.9)))
            context.fill(Path(ellipseIn: CGRect(x: -2.6, y: -6.4, width: 5.2, height: 3)),
                         with: .color(Color(white: dark ? 0.94 : 1)))
        } else {
            context.fill(Path(ellipseIn: CGRect(x: -2.2, y: 0, width: 4.4, height: 4)),
                         with: .color(Color(red: 0.42, green: 0.5, blue: 0.32).opacity(dark ? 0.7 : 0.8)))
            context.fill(Path(ellipseIn: CGRect(x: -3.2, y: -6.5, width: 6.4, height: 9)),
                         with: .color(Color(red: 0.788, green: 0.604, blue: 0.353)))
        }
    }
}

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

/// A small seasonal vignette behind titles: two ink contours and, per season, four ginkgo
/// leaves, a snow drift with four flakes, four firefly glows or four plum blossoms.
/// Evidence: fieldmd {_season, _scheme, width}; body 0x100266e90 = Canvas with every default
/// (opaque false, nonLinear, rendersAsynchronously false) + .frame(width: width * 0.45) +
/// .accessibilityHidden(true); closure #1 0x100267090 on line 236.
struct SeasonVignette: View {
    @Environment(\.season) private var season
    @Environment(\.colorScheme) private var colorScheme
    var width: CGFloat

    var body: some View {
        Canvas { context, size in
            let dark = colorScheme == .dark
            let ink = dark
                ? Color(red: 0.62, green: 0.53, blue: 0.4).opacity(0.75)
                : Color(red: 0.17, green: 0.15, blue: 0.12).opacity(0.86)
            var ground = Path()
            ground.move(to: CGPoint(x: size.width * 0.06, y: size.height * 0.82))
            ground.addQuadCurve(to: CGPoint(x: size.width * 0.94, y: size.height * 0.28),
                                control: CGPoint(x: size.width * 0.48, y: size.height * 0.98))
            context.stroke(ground, with: .color(ink), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            var ridge = Path()
            ridge.move(to: CGPoint(x: size.width * 0.52, y: size.height * 0.8))
            ridge.addQuadCurve(to: CGPoint(x: size.width * 0.64, y: size.height * 0.3),
                               control: CGPoint(x: size.width * 0.5, y: size.height * 0.5))
            context.stroke(ridge, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            let spots = [CGPoint(x: size.width * 0.64, y: size.height * 0.28),
                        CGPoint(x: size.width * 0.9, y: size.height * 0.26),
                        CGPoint(x: size.width * 0.3, y: size.height * 0.8),
                        CGPoint(x: size.width * 0.78, y: size.height * 0.52)]
            switch season {
            case .autumn:
                let tints = [Color(red: 0.64, green: 0.37, blue: 0.37),
                             Color(red: 0.77, green: 0.56, blue: 0.21),
                             Color(red: 0.9, green: 0.75, blue: 0.48)]
                for (index, spot) in spots.enumerated() {
                    context.translateBy(x: spot.x, y: spot.y)
                    context.rotate(by: .radians((Double(index) * 47 - 30) * 0.84))
                    let side = 16 - 1.5 * Double(index)
                    context.fill(GinkgoLeaf().path(in: CGRect(x: -side / 2, y: -side / 2, width: side, height: side)),
                                 with: .color(tints[index % tints.count]))
                }
            case .winter:
                var drift = Path()
                drift.move(to: CGPoint(x: size.width * 0.2, y: size.height * 0.84))
                drift.addQuadCurve(to: CGPoint(x: size.width * 0.8, y: size.height * 0.45),
                                   control: CGPoint(x: size.width * 0.48, y: size.height * 0.88))
                let snow = Color(white: dark ? 0.92 : 1, opacity: dark ? 0.85 : 0.75)
                context.stroke(drift, with: .color(snow), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                let flake = Color(white: dark ? 0.7 : 0.75, opacity: 1)
                context.fill(Path(ellipseIn: CGRect(x: size.width * 0.4 - 2, y: size.height * 0.2 - 2, width: 4, height: 4)),
                             with: .color(flake))
                context.fill(Path(ellipseIn: CGRect(x: size.width * 0.7 - 2, y: size.height * 0.1 - 2, width: 4, height: 4)),
                             with: .color(flake))
                context.fill(Path(ellipseIn: CGRect(x: size.width * 0.2 - 2, y: size.height * 0.4 - 2, width: 4, height: 4)),
                             with: .color(flake))
                context.fill(Path(ellipseIn: CGRect(x: size.width * 0.88 - 2, y: size.height * 0.7 - 2, width: 4, height: 4)),
                             with: .color(flake))
            case .summer:
                let lights = [CGPoint(x: size.width * 0.3, y: size.height * 0.3),
                              CGPoint(x: size.width * 0.58, y: size.height * 0.58),
                              CGPoint(x: size.width * 0.82, y: size.height * 0.82),
                              CGPoint(x: size.width * 0.16, y: size.height * 0.7)]
                for (index, light) in lights.enumerated() {
                    let radius = 10 - index
                    let halo = Path(ellipseIn: CGRect(x: light.x - Double(radius), y: light.y - Double(radius),
                                                     width: Double(2 * radius), height: Double(2 * radius)))
                    context.fill(halo, with: .radialGradient(
                        Gradient(colors: [Color(red: 1, green: 0.88, blue: 0.5).opacity(dark ? 0.9 : 0.7), .clear]),
                        center: light, startRadius: 0, endRadius: Double(radius)))
                    let core = Path(ellipseIn: CGRect(x: light.x - 1.6, y: light.y - 1.6, width: 3.2, height: 3.2))
                    context.fill(core, with: .color(Color(red: 1, green: 0.85, blue: 0.4)))
                }
            default:
                context.translateBy(x: spots[0].x, y: spots[0].y)
                SakuraBranch.drawBlossom(radius: 9, turn: 0, in: &context, dark: dark)
                context.translateBy(x: spots[1].x, y: spots[1].y)
                SakuraBranch.drawBlossom(radius: 8, turn: 0.7, in: &context, dark: dark)
                context.translateBy(x: spots[2].x, y: spots[2].y)
                SakuraBranch.drawBlossom(radius: 7, turn: 1.4, in: &context, dark: dark)
                context.translateBy(x: spots[3].x, y: spots[3].y)
                SakuraBranch.drawBlossom(radius: 6, turn: -2, in: &context, dark: dark)
            }
        }
        .frame(width: width * 0.45)
        .accessibilityHidden(true)
    }
}

/// The season the interface is dressed for, flowing through the environment.
extension EnvironmentValues {
    @Entry var season: Season = .spring
}
