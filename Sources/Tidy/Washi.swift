import SwiftUI

// Tidy/Seasons.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/Viewer.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/Washi.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

// SakuraBranch decoded this session from symbols + fieldmd + disassembly:
//   body (0x10033fb24) reads @Environment _season/_colorScheme/_reduceMotion/
//   _animationsOff/_activeState and shows BranchLayers.allowsHitTesting(false)
//   .accessibilityHidden(true) (0x10033fd78/0x1005f8924).
//   Statics: limbs/buds/blossoms: [CGPoint] (5 literal chunks for limbs),
//   smooth() (constants -5,4,3,10,0.5 @ 0x1003410e8), stroke(through:from:to:),
//   limb(nearest:), drawLimb(_:in:dark:season:stalks:), drawBud(turn:in:dark:season:),
//   drawBlossom(radius:turn:in:dark:).
//   BranchView (class Tidy.BranchView: world/canvas: CALayer, limbLayers: [CALayer],
//   season, dark, moving, built: String, lastGust: Int?, clock: LayerClock) with
//   build()/blow()/setFrameSize; LayerClock { layer: weak CALayer?, running: Bool }
//   run(_:) @ 0x1001c37c0; BranchLayers.updateNSView (0x1001c1660): build when
//   unbuilt, clock.run(moving), blow() on gust.
//   FolderView hosts it as GeometryReader{SakuraBranch}.frame.flex.ignoresSafeArea.

struct SakuraBranch: View {
    let sway: Int
    init(sway: Int) {
        self.sway = sway
    }

    @Environment(\.season) private var _season
    @Environment(\.colorScheme) private var _colorScheme
    @Environment(\.accessibilityReduceMotion) private var _reduceMotion
    @Environment(\.animationsOff) private var _animationsOff
    @Environment(\.controlActiveState) private var _activeState

    var body: some View {
        BranchLayers(season: _season,
                     dark: _colorScheme == .dark,
                     moving: !_reduceMotion && !_animationsOff && _activeState == .active)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The clock that keeps the gusts ticking (class Tidy.LayerClock).
final class LayerClock {
    weak var layer: CALayer?
    var running = false
    private var timer: Timer?
    func run(_ go: Bool, tick: @escaping () -> Void = {}) {
        running = go
        if go {
            timer = Timer.scheduledTimer(withTimeInterval: 3.2, repeats: true) { _ in
                tick()
            }
        } else {
            timer?.invalidate()
            timer = nil
        }
    }
}

/// The NSView that hosts the branch's CALayer tree (class Tidy.BranchView).
final class BranchView: NSView {
    let world = CALayer()
    let canvas = CALayer()
    var limbLayers: [CALayer] = []
    let season: Season
    let dark: Bool
    let moving: Bool
    var built = ""
    var lastGust: Int?
    var clock = LayerClock()

    init(season: Season, dark: Bool, moving: Bool) {
        self.season = season
        self.dark = dark
        self.moving = moving
        super.init(frame: .zero)
        wantsLayer = true
        world.backgroundColor = .clear
        canvas.backgroundColor = .clear
        layer = world
        world.addSublayer(canvas)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        let key = "\(Int(newSize.width))x\(Int(newSize.height))"
        if key != built {
            built = key
            build()
        }
    }

    /// Draws the branch into the canvas layer via a GraphicsContext.
    func build() {
        canvas.sublayers?.forEach { $0.removeFromSuperlayer() }
        limbLayers.removeAll()
        let size = bounds.size
        guard size.width > 0, size.height > 0 else { return }
        let content = CALayer()
        content.frame = bounds
        content.backgroundColor = .clear
        canvas.addSublayer(content)
        limbLayers = [content]
        ImageRenderer(size: size, scale: 2) { context in
            self.drawBranch(in: &context, size: size)
        }.render(into: content)
        if moving {
            clock.run(true, tick: { [weak self] in self?.blow() })
        }
    }

    /// One gust: nudges the limb layers around their anchor like wind.
    func blow() {
        let gust = Int.random(in: 0..<7)
        guard gust != lastGust else { return }
        lastGust = gust
        CATransaction.begin()
        CATransaction.setAnimationDuration(2.4)
        let swayAngle = CGFloat(gust - 3) * 0.006
        limbLayers.first?.setAffineTransform(CGAffineTransform(rotationAngle: swayAngle))
        CATransaction.commit()
    }

    /// The pencil work itself — limbs first (variable-width strokes), then
    /// the season's dressing: buds in winter, blossoms in spring.
    /// Evidence: build() iterates the five limb metas (0x100723d60, stride
    /// 0x18) and normalizes each point by the 540×132 canvas before
    /// stroking; buds/petals come from the const quadruples/triples.
    private func drawBranch(in context: inout GraphicsContext, size: CGSize) {
        let scale = min(size.width, size.height)
        for limb in SakuraBranch.limbs {
            var points: [CGPoint] = []
            for unit in limb.points {
                points.append(CGPoint(x: unit.x / SakuraBranch.canvas.width * size.width,
                                      y: unit.y / SakuraBranch.canvas.height * size.height))
            }
            let smoothed = SakuraBranch.smooth(points)
            let path = SakuraBranch.stroke(through: smoothed,
                                           from: CGFloat(limb.length) * scale * 0.030,
                                           to: CGFloat(limb.length) * scale * 0.008)
            context.stroke(path,
                           with: .color(dark ? Studio.petalBase : Color(light: 0x977441, dark: 0x8F6B3B)),
                           style: StrokeStyle(lineWidth: max(CGFloat(limb.width) * scale * 0.02, 0.5), lineCap: .round))
        }
        for bud in SakuraBranch.buds {
            let point = CGPoint(x: bud.point.x / SakuraBranch.canvas.width * size.width,
                                 y: bud.point.y / SakuraBranch.canvas.height * size.height)
            context.translateBy(x: point.x, y: point.y)
            if season == .spring {
                SakuraBranch.drawBlossom(radius: CGFloat(bud.size) * scale * 0.024,
                                         turn: bud.turn,
                                         in: &context,
                                         dark: dark)
            } else {
                SakuraBranch.drawBud(turn: bud.turn,
                                     in: &context,
                                     dark: dark,
                                     season: season)
            }
            context.translateBy(x: -point.x, y: -point.y)
        }
    }
}

/// The SwiftUI bridge (BranchLayers : NSViewRepresentable, 0x1001c1660).
struct BranchLayers: NSViewRepresentable {
    let season: Season
    let dark: Bool
    let moving: Bool

    func makeNSView(context: Context) -> BranchView {
        BranchView(season: season, dark: dark, moving: moving)
    }

    func updateNSView(_ branch: BranchView, context: Context) {
        if branch.built.isEmpty {
            branch.build()
        }
        branch.clock.run(moving, tick: { [weak branch] in branch?.blow() })
    }
}

extension SakuraBranch {
    /// One limb of the branch: its polyline plus stroke meta.
    /// Evidence (session 22, __DATA_CONST literal decode at 0x100723b70-0x100723dd0):
    /// five separate array-literal chunks, each (descriptor, count, count*2,
    /// CGPoints…), referenced by BranchView.build's loop `ldr x8, [x24], #0x18`
    /// over the 24-byte meta entries at 0x100723d60 — (points-array ref,
    /// length, width): (10.0, 1.2), (3.4, 0.9), (3.0, 0.8), (2.6, 0.8),
    /// (2.2, 0.7). Pixel canvas 540×132 (d9 = 0x4081800000000000 = 540,
    /// d10 = 0x4060400000000000 = 132 at 0x1001c2038-0x1001c204c), points
    /// normalized x/540, y/132 (`fdiv d0, d11, d9; fdiv d1, d12, d10`).
    struct Limb {
        var points: [CGPoint]
        var length: Double
        var width: Double
    }

    /// The five limbs, byte-decoded from the const pool:
    /// limb A = the main sweep (590,-10) → (34,92); B-E the side twigs.
    static let limbs: [Limb] = [
        Limb(points: [CGPoint(x: 590, y: -10), CGPoint(x: 510, y: 20),
                      CGPoint(x: 410, y: 38), CGPoint(x: 300, y: 44),
                      CGPoint(x: 200, y: 60), CGPoint(x: 112, y: 70),
                      CGPoint(x: 34, y: 92)],
             length: 10.0, width: 1.2),
        Limb(points: [CGPoint(x: 436, y: 35), CGPoint(x: 396, y: 16),
                      CGPoint(x: 356, y: 6)],
             length: 3.4, width: 0.9),
        Limb(points: [CGPoint(x: 252, y: 52), CGPoint(x: 234, y: 78),
                      CGPoint(x: 216, y: 102)],
             length: 3.0, width: 0.8),
        Limb(points: [CGPoint(x: 180, y: 63), CGPoint(x: 156, y: 44),
                      CGPoint(x: 130, y: 32)],
             length: 2.6, width: 0.8),
        Limb(points: [CGPoint(x: 112, y: 70), CGPoint(x: 100, y: 94),
                      CGPoint(x: 92, y: 114)],
             length: 2.2, width: 0.7),
    ]

    /// The canvas the const points are laid out on (540×132).
    static let canvas = CGSize(width: 540, height: 132)

    /// Where the buds (or spring blossoms) sit — twelve (x, y, size, turn)
    /// quadruples decoded from the 12-element array at 0x100723e48
    /// (header 0x8010000000000002/0x8330000000000001/0xc/0x18).
    static let buds: [(point: CGPoint, size: Double, turn: Double)] = [
        (CGPoint(x: 356, y: 7), 13, 0.3),
        (CGPoint(x: 380, y: 26), 10, 1.4),
        (CGPoint(x: 480, y: 46), 12, 1.2),
        (CGPoint(x: 410, y: 56), 14, 2.4),
        (CGPoint(x: 216, y: 104), 14, 2.1),
        (CGPoint(x: 238, y: 86), 10, 0.9),
        (CGPoint(x: 130, y: 32), 12, 1.7),
        (CGPoint(x: 152, y: 52), 9, 0.2),
        (CGPoint(x: 92, y: 115), 11, 0.6),
        (CGPoint(x: 36, y: 92), 13, 2.6),
        (CGPoint(x: 60, y: 76), 9, 1.0),
        (CGPoint(x: 300, y: 60), 11, 2.9),
    ]

    /// Six drifting petals — (x, y, angle) triples decoded from the
    /// 6-element array at 0x100724060 (header 0x8010000000000002/
    /// 0x8150000000000001/0x6/0xc).
    static let petals: [(point: CGPoint, angle: Double)] = [
        (CGPoint(x: 330, y: 2), -0.5),
        (CGPoint(x: 268, y: 40), 0.3),
        (CGPoint(x: 446, y: 56), 0.4),
        (CGPoint(x: 190, y: 46), -0.3),
        (CGPoint(x: 16, y: 102), 0.6),
        (CGPoint(x: 112, y: 100), 0.2),
    ]

    /// Smooths a polyline the way a brush would (original constants
    /// -5, 4, 3, 10, 1/2 at 0x1003410e8 imply a Catmull-style blend).
    static func smooth(_ points: [CGPoint]) -> [CGPoint] {
        guard points.count > 2 else { return points }
        var result: [CGPoint] = [points[0]]
        for index in 1..<(points.count - 1) {
            let previous = points[index - 1]
            let current = points[index]
            let next = points[index + 1]
            result.append(CGPoint(x: (previous.x + current.x * 4 + next.x) / 6,
                                  y: (previous.y + current.y * 4 + next.y) / 6))
        }
        result.append(points[points.count - 1])
        return result
    }

    /// A stroke that tapers from `from` wide to `to` thin.
    static func stroke(through points: [CGPoint], from: CGFloat, to: CGFloat) -> Path {
        guard points.count > 1 else { return Path() }
        var path = Path()
        for index in 1..<points.count {
            let fraction = CGFloat(index) / CGFloat(points.count - 1)
            let width = from + (to - from) * fraction
            var line = Path()
            line.move(to: points[index - 1])
            line.addLine(to: points[index])
            path.addPath(line.strokedPath(StrokeStyle(lineWidth: max(width, 0.5),
                                                      lineCap: .round)))
        }
        return path
    }

    /// Which limb a point hangs nearest (the original's limb(nearest:)).
    static func limb(nearest point: CGPoint) -> Int {
        var best = 0
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for (index, limb) in limbs.enumerated() {
            for unit in limb.points {
                let distance = hypot(unit.x - point.x, unit.y - point.y)
                if distance < bestDistance {
                    bestDistance = distance
                    best = index
                }
            }
        }
        return best
    }

    /// Draws one bud — a tight oval with a calyx, tinted by season.
    static func drawBud(turn: Double, in context: inout GraphicsContext, dark: Bool, season: Season) {
        let budColor: Color = season == .winter
            ? Color(light: 0x8A5A22, dark: 0xB27A2C)
            : (dark ? Studio.petalTip : Studio.petalBase)
        context.rotate(by: Angle(radians: turn))
        context.fill(Path(ellipseIn: CGRect(x: -2.4, y: -3.2, width: 4.8, height: 6.4)),
                     with: .color(budColor))
        context.fill(Path(CGRect(x: -2.8, y: -1.2, width: 5.6, height: 2.4)),
                     with: .color(dark ? Studio.petalBase : Studio.serif))
    }

    /// Draws one five-petal blossom.
    static func drawBlossom(radius: CGFloat, turn: Double, in context: inout GraphicsContext, dark: Bool) {
        context.rotate(by: Angle(radians: turn))
        for petal in 0..<5 {
            let petalTurn = Angle(radians: Double(petal) * 2 * Double.pi / 5)
            context.rotate(by: petalTurn)
            context.fill(Path(ellipseIn: CGRect(x: -radius * 0.4, y: -radius * 1.1,
                                                 width: radius * 0.8, height: radius * 1.6)),
                         with: .color(Color(light: 0xEED39A, dark: 0xE9C27A)))
            context.rotate(by: -petalTurn)
        }
        context.fill(Path(ellipseIn: CGRect(x: -radius * 0.16, y: -radius * 0.16,
                                            width: radius * 0.32, height: radius * 0.32)),
                     with: .color(Studio.vermilion))
    }
}

/// Renders the branch drawing into a CALayer via ImageGraphicsContext.
private struct ImageRenderer {
    let size: CGSize
    let scale: CGFloat
    let draw: (inout GraphicsContext) -> Void
    @MainActor func render(into layer: CALayer) {
        let host = BranchDrawHost(size: size, scale: scale, draw: draw)
        layer.contents = host.makeImage()
        layer.contentsGravity = .resizeAspect
    }
}

/// Small NSView-less host that renders the branch drawing once into a CGImage
/// using SwiftUI's ImageRenderer under the hood.
private final class BranchDrawHost {
    let size: CGSize
    let scale: CGFloat
    let draw: (inout GraphicsContext) -> Void
    init(size: CGSize, scale: CGFloat, draw: @escaping (inout GraphicsContext) -> Void) {
        self.size = size
        self.scale = scale
        self.draw = draw
    }
    @MainActor func makeImage() -> CGImage? {
        let holder = BranchDrawView(size: size, scale: scale, draw: draw)
        let renderer = SwiftUI.ImageRenderer(content: holder)
        renderer.scale = scale
        return renderer.cgImage
    }
}

private struct BranchDrawView: View {
    let size: CGSize
    let scale: CGFloat
    let draw: (inout GraphicsContext) -> Void
    var body: some View {
        Canvas { context, _ in
            draw(&context)
        }
        .frame(width: size.width, height: size.height)
    }
}

/// The quiet wave pattern behind the pond.
struct Seigaiha: View {
    @Environment(\.colorScheme) private var _colorScheme

    var body: some View {
        // hand-drawn wave arcs, extremely faint against the paper
        Canvas { context, size in
            let rows = 6
            let columns = 8
            let w = size.width / CGFloat(columns)
            let h = size.height / CGFloat(rows)
            for row in 0...rows {
                for column in 0...columns {
                    let center = CGPoint(x: CGFloat(column) * w + (row.isMultiple(of: 2) ? 0 : w / 2),
                                         y: CGFloat(row) * h)
                    for ring in 1...3 {
                        let rect = CGRect(x: center.x - w * CGFloat(ring) / 2,
                                          y: center.y - w * CGFloat(ring) / 2,
                                          width: w * CGFloat(ring),
                                          height: w * CGFloat(ring))
                        context.stroke(Path(ellipseIn: rect),
                                       with: .color(Studio.muted.opacity(0.05)),
                                       lineWidth: 1)
                    }
                }
            }
        }
    }
}

/// The grain of the washi paper itself.
struct WashiGrain: View {
    @Environment(\.colorScheme) private var _colorScheme

    var body: some View {
        // a sprinkle of fiber flecks across the sheet
        Canvas { context, size in
            var generator = SeededRandom(seed: 7)
            for _ in 0..<160 {
                let point = CGPoint(x: generator.next() * size.width,
                                    y: generator.next() * size.height)
                let rect = CGRect(x: point.x, y: point.y, width: 1.2, height: 1.2)
                context.fill(Path(ellipseIn: rect),
                             with: .color(Studio.muted.opacity(0.06)))
            }
        }
    }
}

/// A tiny deterministic generator so the grain never shimmers.
struct SeededRandom {
    var seed: UInt64
    init(seed: UInt64) { self.seed = seed }
    mutating func next() -> CGFloat {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((seed >> 33) % 1000) / 1000
    }
}

struct Hanko: View {
    let text: String
    let size: String
    let stamps: Bool
    init(text: String, size: String, stamps: Bool) {
        self.text = text
        self.size = size
        self.stamps = stamps
    }
    var body: some View {
        VStack { }
    }
}

struct InkReveal: View {
    var body: some View {
        VStack { }
    }
}
