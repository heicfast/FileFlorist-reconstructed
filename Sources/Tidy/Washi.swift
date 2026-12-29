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
    var sway: Int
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
    var season: Season
    var dark: Bool
    var moving: Bool
    var built = ""
    var lastGust: Int?
    let clock = LayerClock()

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

    /// 0x18) and normalizes each point by the canvas before stroking
    /// (fdiv d0, d11, d9 with d9 = 0x4081800000000000 = 560, d10 =
    /// 0x4060400000000000 = 130 at 0x1001c2038-0x1001c204c — the canvas is
    /// 560×130, not 540×132; 422/102 = the measured limb extent on the
    /// green run's stage-08 = 4.14 ≈ 560/130 = 4.31, and the width cap in
    /// the FolderView mount is the same 560). Limb colour: light mode draws
    /// near-ink (measured stroke core (58,54,46) = Studio.ink 0x2A2723 at
    /// ~85% coverage on the 181,173,160 paper); dark mode keeps petalBase.
    private func drawBranch(in context: inout GraphicsContext, size: CGSize) {
        // The branch is drawn in its canvas space — 560×130 (the mount frame
        // in FolderView is min(w·7/16, 560) × 130/560, and build() normalises
        // the points x/560, y/130 before placing the limb layers: 0x1001c2088
        // `fdiv d0, d11, d9` / 0x1001c208c `fdiv d1, d12, d10`). The limb
        // metas' widths 10.0 → 1.2 etc. are consumed by drawLimb UNSCALED as
        // the ribbon's from/to: meta[+0x28]/[+0x30] at 0x10026850c → d11/d12
        // at 0x1002688b0 → stroke(through:from:to:) at 0x1002688bc), so the
        // points are scaled uniformly by the view here through `scale` (the
        // mount keeps the 130/560 aspect, so x and y scales agree).
        let scale = size.width / 560
        // drawLimb's light-mode ink: Color(.sRGB, red: 0.1640625,
        // green: 0.1484375, blue: 0.1171875).opacity(0.84375) — the
        // 0x3FC5…/0x3FC3…/0x3FBE… triple at 0x1002685b8-5e0 and the 0x3FEB…
        // opacity at 0x1002685fc-604; filled (not stroked) at 0x1002688ec.
        let ink = dark ? Studio.petalBase
            : Color(.sRGB, red: 0.1640625, green: 0.1484375, blue: 0.1171875).opacity(0.84375)
        for limb in SakuraBranch.limbs {
            var points: [CGPoint] = []
            for unit in limb.points {
                points.append(CGPoint(x: unit.x * scale, y: unit.y * scale))
            }
            // from = the root width (meta 10.0 / 3.4 / 3.0 / 2.6 / 2.2),
            // to = the tip width (1.2 / 0.9 / 0.8 / 0.8 / 0.7), both in
            // canvas units.
            let path = SakuraBranch.stroke(through: points,
                                           from: CGFloat(limb.length) * scale,
                                           to: CGFloat(limb.width) * scale)
            context.fill(path, with: .color(ink))
        }
        for bud in SakuraBranch.buds {
            let point = CGPoint(x: bud.point.x * scale, y: bud.point.y * scale)
            context.translateBy(x: point.x, y: point.y)
            if season == .spring {
                SakuraBranch.drawBlossom(radius: CGFloat(bud.size) * scale * 1.9,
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
        // The six drifting petals — small ink dots below the sweep (the
        // const triples at 0x100724060; driven-run stage-08 shows them as
        // scattered seeds under the branch).
        for petal in SakuraBranch.petals {
            let point = CGPoint(x: petal.point.x * scale, y: petal.point.y * scale)
            let dot = Path(ellipseIn: CGRect(x: point.x - 1.1 * scale,
                                             y: point.y - 1.1 * scale,
                                             width: 2.2 * scale, height: 2.2 * scale))
            context.fill(dot, with: .color((dark ? Studio.petalBase : Studio.ink).opacity(0.6)))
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

    /// The canvas the const points are laid out on: 560×130 — BranchView.build
    /// normalises every point with `fdiv d0, d11, d9` / `fdiv d1, d12, d10`
    /// where d9 = `mov x8, #0x800000000000; movk x8, #0x4081, lsl #48` =
    /// 0x4081800000000000 = 560.0 and d10 = 0x4060400000000000 = 130.0
    /// (0x1001c2038-0x1001c208c; the same 560 is the FolderView mount's
    /// fminnm cap at 0x1001146a4 and the divisor of its 130/560 aspect at
    /// 0x100114808). Session 36: the "540" here was a decimal mis-conversion
    /// of the correct hex.
    static let canvas = CGSize(width: 560, height: 130)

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

    /// Smooths a polyline the way a brush would — a Catmull-Rom spline
    /// sampled at ten steps per segment. Full decode (session 34,
    /// smooth([CGPoint]) @0x1003410c4): for every segment i in 0..<n-1 the
    /// control points are p0 = points[i > 1 ? i-1 : 0] (csinc at
    /// 0x100341154), p1 = points[i], p2 = points[i+1], p3 =
    /// points[min(n-1, i+2)] (csel at 0x100341174); for k in 0..<10
    /// (`cmp x27, #0xa` at 0x10034120c) with t = k/10 the point is
    ///   0.5 · (2p1 + (p2-p0)·t + (2p0-5p1+4p2-p3)·t² + (-p0+3p1-3p2+p3)·t³)
    /// (the -5/4/3/0.5 vector constants at 0x100341124-134, the 10 at
    /// 0x100341130); the final point points[n-1] is appended afterwards
    /// (0x100341260-294). n == 0 → [], n == 1 → [points[0]].
    static func smooth(_ points: [CGPoint]) -> [CGPoint] {
        let n = points.count
        if n == 0 { return [] }
        if n == 1 { return [points[0]] }
        var out: [CGPoint] = []
        out.reserveCapacity((n - 1) * 10 + 1)
        for i in 0..<(n - 1) {
            let p0 = points[i > 1 ? i - 1 : 0]
            let p1 = points[i]
            let p2 = points[i + 1]
            let p3 = points[min(n - 1, i + 2)]
            for k in 0..<10 {
                let t = Double(k) / 10
                let t2 = t * t
                let t3 = t2 * t
                func axis(_ p0: CGFloat, _ p1: CGFloat, _ p2: CGFloat, _ p3: CGFloat) -> CGFloat {
                    CGFloat(0.5 * (2 * p1 + (p2 - p0) * t
                                   + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                                   + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
                }
                out.append(CGPoint(x: axis(p0.x, p1.x, p2.x, p3.x),
                                   y: axis(p0.y, p1.y, p2.y, p3.y)))
            }
        }
        out.append(points[n - 1])
        return out
    }

    /// A tapered ribbon: the smoothed polyline widened into a CLOSED
    /// polygon — left edge forward, right edge reversed, closeSubpath —
    /// that the caller fills. Full decode (session 34, stroke(through:
    /// from:to:) @0x10034130c): pts = smooth(points), last = n-1, for i in
    /// 0..<n: t = i/last; a = pts[i > 1 ? i-1 : 0], b = pts[min(last, i+1)]
    /// (0x1003413e0-3f8); dx, dy = b - a; len = max(hypot, 1/1024)
    /// (0x3F50624DD2F1A9FC); wobble = 1 + (1-t)·0.1171875·sin(23·t) (the
    /// 23 at 0x100341400, 0x3FBE… at 0x1003413a8); halfWidth =
    /// (from + (to-from)·t^0.78125)·0.5 — v15 = d0 = `from`, v9 = d1 = `to`
    /// (0x10034133c/340), `fsub d0, d9, d15` = to-from, `fadd d3, d15, d3`
    /// (pow at 0x100341418 with the 0x3FE9… exponent, 0.5 at 0x100341478),
    /// so the FIRST point (the root, meta 10.0 at +0x28) is wide and the
    /// LAST (the tip, 1.2 at +0x30) is thin; h = wobble·halfWidth;
    /// offsets ±(h·dy/len, -h·dx/len); left[i] = (x - ox, y + oy),
    /// right[i] = (x + ox, y - oy) (0x100341490-4dc). Path: move(left[0]),
    /// addLine(left[1...]), addLine(right reversed) (the ReversedCollection
    /// closure 0x100231b6c), closeSubpath.
    static func stroke(through points: [CGPoint], from: CGFloat, to: CGFloat) -> Path {
        let pts = smooth(points)
        let n = pts.count
        guard n > 1 else { return Path() }
        let last = n - 1
        let delta = to - from
        var left: [CGPoint] = []
        var right: [CGPoint] = []
        left.reserveCapacity(n)
        right.reserveCapacity(n)
        for i in 0..<n {
            let t = Double(i) / Double(last)
            let a = pts[i > 1 ? i - 1 : 0]
            let b = pts[min(last, i + 1)]
            let dx = b.x - a.x
            let dy = b.y - a.y
            let len = max((dx * dx + dy * dy).squareRoot(), 0.0009765625)
            let wobble = 1 + (1 - t) * 0.1171875 * sin(23 * t)
            let halfWidth = (from + delta * CGFloat(pow(t, 0.78125))) * 0.5
            let h = CGFloat(wobble) * halfWidth
            let ox = h * dy / len
            let oy = h * dx / len
            left.append(CGPoint(x: pts[i].x - ox, y: pts[i].y + oy))
            right.append(CGPoint(x: pts[i].x + ox, y: pts[i].y - oy))
        }
        var path = Path()
        path.move(to: left[0])
        for point in left.dropFirst() { path.addLine(to: point) }
        for point in right.reversed() { path.addLine(to: point) }
        path.closeSubpath()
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
    /// (Calibrated to the green run's stage-08 pixel buds: 2–4 px dots.)
    static func drawBud(turn: Double, in context: inout GraphicsContext, dark: Bool, season: Season) {
        // Winter buds sample #794F22 on the light paper (stage-08 pixel audit).
        let budColor: Color = season == .winter
            ? Color(light: 0x794F22, dark: 0xB27A2C)
            : (dark ? Studio.petalTip : Studio.petalBase)
        context.rotate(by: Angle(radians: turn))
        context.fill(Path(ellipseIn: CGRect(x: -1.5, y: -2.0, width: 3.0, height: 4.0)),
                     with: .color(budColor))
        context.fill(Path(CGRect(x: -1.8, y: -0.8, width: 3.6, height: 1.6)),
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
// MARK: - Seigaiha (the shop's paper wave texture)
//
// Evidence (session 22, full decode of static func tile(ring:) @0x1003443e4):
//   • the type caches TWO tiles — `static var day: CGImageRef?` /
//     `static var night: CGImageRef?` (SeigaihaV3day/5night…vpZ + accessors);
//   • tile(ring:) builds a 104×52 bitmap (CGBitmapContextCreate at
//     0x100344428: width 0x68=104, height 0x34=52, 8bpp), fills the base
//     circles (radius 26.0, the tile height's half) on a 26px staggered grid
//     (columns -1…2, x = col·26 − 52, odd rows offset), then the concentric
//     rings at radii 37.44 / 14.56 / 3.12 (= 0.72 / 0.28 / 0.06 × 52 — the
//     d9/d10/d11 mov/movk doubles at 0x1003444c8-0x100344500), alternating
//     the paper and the passed ring color so each arc reads as a wave scale;
//   • the driven screenshots show the result: a faint wave/seigaiha texture
//     across the cream canvas (VLM: "wave/seigaiha texture", "seigaiha beige"),
//     NOT the geometric circle grid our old ellipse-stroke attempt drew
//     (st-06/st-13/st-15 all flagged the reconstruction's pattern as a
//     "triangular/geometric grid").
struct Seigaiha: View {
    @Environment(\.colorScheme) private var _colorScheme

    /// The cached day tile (evidence: static var day: CGImageRef?).
    static var day: CGImage?

    /// The cached night tile (evidence: static var night: CGImageRef?).
    static var night: CGImage?

    /// Draws one 104×52 tile of the wave pattern in the given ring color.
    /// Full decode, session 28 + session 34 re-read (tile(ring:) @0x1003443e4):
    ///   • CGBitmapContextCreate(data: nil, width: 0x68 = 104, height:
    ///     0x34 = 52, bitsPerComponent: 8, bytesPerRow: 0 — system-computed,
    ///     space: sRGB, bitmapInfo: 1 = premultipliedLast). Our old copy
    ///     passed bytesPerRow: 104, which makes the RGBA context creation
    ///     FAIL, so nothing ever rendered (green run 52271160249: pattern
    ///     std 0.45 vs the original's 1.94 — the arcs invisible).
    ///   • CGContextSetStrokeColorWithColor(ring) + setLineWidth(1.6)
    ///     (0x3FF999… at 0x10034446c).
    ///   • A NESTED loop (session 34: the inner counter x20 from -1 to 2 at
    ///     0x100344528 / 0x100344604-60c had been missed, and the outer
    ///     iterator is `stride(from: 4, through: -2, by: -1)` — current 4
    ///     stored at [x20+0x28] by `mov w8,#4; str x8,[sp,#0x38]`, end -2 and
    ///     step -1 from the __const 0x100617140 pair — NOT a four-row walk):
    ///     for idx in stride(from: 4, through: -2, by: -1) {          // 7 rows
    ///       for inner in -1...2 {
    ///         rect = CGRect(x: (idx even ? idx·26 : 52) + inner·104 - 52,
    ///                        y: idx·26 - 52, width: 104, height: 104)
    ///         // fan centre = (idx even ? idx·26 : 52) + inner·104, idx·26
    ///         // (the -52 / +52 pair is d14 = 0xC04A000000000000)
    ///   • Per fan: SetBlendMode(.clear) + FillEllipseInRect(rect) — the
    ///     cleared disc r 52 — then SetBlendMode(.normal) and four
    ///     StrokeEllipseInRect calls on CGRectInset(rect, inset) with the
    ///     INSETS 3.12 / 14.56 / 26 / 37.44 (d9/d10/literal/d11 at
    ///     0x1003444c8-500), i.e. the concentric RING RADII 48.88 / 37.44 /
    ///     26 / 14.56 — evenly spaced 11.44 apart.
    ///   • Because the rows run from y = 52 (the tile's top) DOWN to -104,
    ///     each lower fan's clear disc wipes the bottom of the fans above it,
    ///     which is exactly what makes a seigaiha: the visible part of every
    ///     circle is its top "scale", overlapped by the two half-offset fans
    ///     in the row below. The old three-fan list ((0,0), (52,0), (52,26),
    ///     middle fan last) drew the circle grid the stage-08 rebuilt still
    ///     showed; the genuine 1.0.0 still is the staggered wave texture
    ///     (50px scale period, 26px rows — reproduced offline from this loop
    ///     in session 34).
    ///   • The ring colors (CGColorCreateSRGB at 0x10033f5ac / 0x10033f618):
    ///     DAY (0.6, 0.42, 0.2, 1) — warm brown; NIGHT (0.9, 0.76, 0.5, 1).
    static func tile(ring: CGColor) -> CGImage? {
        let box = 104.0
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        guard let context = CGContext(data: nil, width: 104, height: 52,
                                       bitsPerComponent: 8, bytesPerRow: 0,
                                       space: space,
                                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.setStrokeColor(ring)
        context.setLineWidth(1.6)
        // Rows from the top of the tile down to two tiles below it: the
        // rect's origin sits 52 below/left of the fan's centre.
        for idx in stride(from: 4, through: -2, by: -1) {
            let originY = Double(idx) * 26 - 52
            let baseX = idx % 2 == 0 ? Double(idx) * 26 : 52
            for inner in -1...2 {
                let originX = baseX + Double(inner) * 104 - 52
                let boxRect = CGRect(x: originX, y: originY, width: box, height: box)
                // The clear disc that wipes each fan's background.
                context.setBlendMode(.clear)
                context.fillEllipse(in: boxRect)
                // The four concentric rings, outermost first, stroked via
                // CGRectInset of the box (insets 3.12 / 14.56 / 26 / 37.44 →
                // radii 48.88 / 37.44 / 26 / 14.56).
                context.setBlendMode(.normal)
                for inset in [3.12, 14.56, 26.0, 37.44] {
                    context.strokeEllipse(in: boxRect.insetBy(dx: inset, dy: inset))
                }
            }
        }
        return context.makeImage()
    }

    var body: some View {
        // Full decode, session 28 — Seigaiha.body @0x10033f67c; the witness
        // at 0x1003442d4 gives the exact modifier stack:
        //   ModifiedContent<ModifiedContent<ModifiedContent<Image,
        //   _OpacityEffect>, _MaskEffect<LinearGradient>>,
        //   _AllowsHitTestingModifier>
        //   • Image(decorative: tile, scale: 2, orientation: .up) — fmov
        //     d0,#2.0 + w1=#0 at 0x10033f7f0-7f8, so the 104×52 bitmap tiles
        //     at 52×26 points (the ~26px arc spacing the driven run
        //     measures).
        //   • .resizable(resizingMode: .tile) (GOT 0x1007555a0).
        //   • .opacity(0.11 day / 0.07 night) — the fcsel d12 at
        //     0x10033f8a0-8cc (0x3FBC… = 0.11, 0x3FB1… = 0.07).
        //   • .mask(LinearGradient(stops: [.init(color: .clear, location:
        //     0.62), .init(color: .black, location: 1.0)], .top, .bottom)) —
        //     Gradient(stops:) at 0x1005f8eac with the two stops (0.62 at
        //     0x10033f918, 1.0 at 0x10033f92c) + UnitPoint.top/.bottom: the
        //     pattern fades in over the lower 38% of the window (the driven
        //     run measures arcs only below y≈476 = 62% of 768).
        //   • .allowsHitTesting(false) — `sturb wzr` at 0x10033f974 (the
        //     _AllowsHitTestingModifier field of the witness at 0x1003442d4).
        //   • .accessibilityHidden(true) — the final call at 0x10033f9d0
        //     (GOT 0x1007552f0) with w0 = 1 (session 35 re-read).
        let ring = _colorScheme == .dark
            ? CGColor(srgbRed: 0.9, green: 0.76, blue: 0.5, alpha: 1)
            : CGColor(srgbRed: 0.6, green: 0.42, blue: 0.2, alpha: 1)
        let image: CGImage?
        if _colorScheme == .dark {
            if let cached = Seigaiha.night { image = cached }
            else { image = Seigaiha.tile(ring: ring); Seigaiha.night = image }
        } else {
            if let cached = Seigaiha.day { image = cached }
            else { image = Seigaiha.tile(ring: ring); Seigaiha.day = image }
        }
        guard let tileImage = image else { return AnyView(EmptyView()) }
        return AnyView(
            Image(decorative: tileImage, scale: 2, orientation: .up)
                .resizable(resizingMode: .tile)
                .opacity(_colorScheme == .dark ? 0.07 : 0.11)
                .mask(LinearGradient(stops: [
                    .init(color: .clear, location: 0.62),
                    .init(color: .black, location: 1.0)
                ], startPoint: .top, endPoint: .bottom))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        )
    }
}


/// The fibre texture of the washi sheet: one 320×320 sRGB tile per appearance,
/// drawn once and tiled across the canvas by `WashiGrain`.
///
/// Full decode (session 35 — byte-driven emulation of the specialization
/// `static Tidy.WashiPaper.tile(fibre:)` @0x100343ee0..0x1003442cc, cross-
/// checked against an independent model: all 2600 specks and 150 fibres agree
/// to 1e-9):
///   • `static let day = tile(fibre: CGColor(gray: 0.35, alpha: 1))` and
///     `static let night = tile(fibre: CGColor(gray: 1, alpha: 1))` — the two
///     once-functions @0x10033f134 / @0x10033f17c call CGColorCreateGenericGray
///     with d0 = 0x3FD6666666666666 (0.35) / 1.0 and d1 = 1.0.
///   • CGBitmapContextCreate(data: nil, width: 320, height: 320,
///     bitsPerComponent: 8, bytesPerRow: 0, space: sRGB,
///     bitmapInfo: 1 = premultipliedLast) — 0x100343f2c..0x100343f48.
///   • A Knuth multiplicative LCG inlined at 0x100343f5c: state = state &*
///     6364136223846793005 &+ 1442695040888963407 seeded with
///     0x7E4328BC0F7DFB8A; each draw is `ucvtf d, x, #53` =
///     Double(state >> 11) / 2^53.
///   • 2600 specks (counter 0xA28), four draws each in the order
///     x = r·320, y = r·320, alpha = r·0.05 + 0.025, size = r·0.9 + 0.4;
///     SetFillColorWithColor(CopyWithAlpha(fibre, alpha)) then
///     FillEllipseInRect(CGRect(x: x, y: y, width: size, height: size)) — the
///     rect origin IS the random point (no centring; the HVA is passed as
///     d0…d3 = D9, D8, D2, D2 at 0x100344048-54).
///   • CGContextSetLineCap(1 = round), then 150 fibres (counter 0x96), eight
///     draws each: x = r·320, y = r·320, drift = (r − 0.5)·1.6,
///     turn = r < 0.7 ? 0 : π/2 (d13 = 0x3FF921FB54442D18), length = r·46 + 10,
///     bend = (r − 0.5)·14, alpha = r·0.07 + 0.05, width = r·0.6 + 0.35.
///     angle = drift + turn; end = (x + cos·length, y + sin·length);
///     middle = ((x + end.x)·0.5, (y + end.y)·0.5);
///     control = (middle.x − sin·bend, middle.y + cos·bend);
///     SetStrokeColorWithAlpha(fibre, alpha), SetLineWidth(width),
///     move(to: (x, y)), addQuadCurve(to: end, control: control), StrokePath.
///   • CGBitmapContextCreateImage.
enum WashiPaper {
    static let day: CGImage? = tile(fibre: CGColor(gray: 0.35, alpha: 1)!)
    static let night: CGImage? = tile(fibre: CGColor(gray: 1, alpha: 1)!)

    static func tile(fibre: CGColor) -> CGImage? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: 320, height: 320,
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        var generator = WashiRandom(seed: 0x7E43_28BC_0F7D_FB8A)
        for _ in 0..<2600 {
            let x = generator.next() * 320
            let y = generator.next() * 320
            let alpha = generator.next() * 0.05 + 0.025
            let size = generator.next() * 0.9 + 0.4
            guard let colour = CGColorCreateCopyWithAlpha(fibre, alpha) else { return nil }
            context.setFillColor(colour)
            context.fillEllipse(in: CGRect(x: x, y: y, width: size, height: size))
        }
        context.setLineCap(.round)
        for _ in 0..<150 {
            let x = generator.next() * 320
            let y = generator.next() * 320
            let drift = (generator.next() - 0.5) * 1.6
            let turn = generator.next() < 0.7 ? 0 : Double.pi / 2
            let length = generator.next() * 46 + 10
            let bend = (generator.next() - 0.5) * 14
            let alpha = generator.next() * 0.07 + 0.05
            let width = generator.next() * 0.6 + 0.35
            let angle = drift + turn
            let end = CGPoint(x: x + cos(angle) * length, y: y + sin(angle) * length)
            let middle = CGPoint(x: (x + end.x) * 0.5, y: (y + end.y) * 0.5)
            let control = CGPoint(x: middle.x - sin(angle) * bend,
                                  y: middle.y + cos(angle) * bend)
            guard let colour = CGColorCreateCopyWithAlpha(fibre, alpha) else { return nil }
            context.setStrokeColor(colour)
            context.setLineWidth(width)
            context.move(to: CGPoint(x: x, y: y))
            context.addQuadCurve(to: end, control: control)
            context.strokePath()
        }
        return context.makeImage()
    }

    /// The inlined Knuth LCG (multiplier 6364136223846793005, increment
    /// 1442695040888963407); a draw is the top 53 bits as a fraction.
    private struct WashiRandom {
        var state: UInt64
        init(seed: UInt64) { state = seed }
        mutating func next() -> Double {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Double(state >> 11) / 9_007_199_254_740_992
        }
    }
}

/// The grain of the washi paper itself: the cached fibre tile, tiled at
/// 160 pt (scale 2) over the whole canvas.
///
/// Full decode (session 35 — WashiGrain.body.getter @0x10033f1bc; the witness
/// at 0x100343d40 is ModifiedContent<ModifiedContent<ModifiedContent<Image,
/// _OpacityEffect>, _BlendMode>, _AllowsHitTestingModifier>):
///   • the image is `colorScheme == .dark ? WashiPaper.night : WashiPaper.day`
///     (globals 0x100775da8 / 0x100775da0) and the body is an `if let` on it
///     (the nil path at 0x10033f518 instantiates the Optional's empty case);
///   • Image(decorative:scale: 2, orientation: .up) — fmov d0,#2.0, w1 = 0;
///   • .resizable(capInsets: .zero, resizingMode: .tile) — capInsets zeroed by
///     the four `movi v0…v3.2d, #0` at 0x10033f394-3a0 and the mode from GOT
///     0x1007555a0 = enum case Image.ResizingMode.tile;
///   • .opacity(dark ? 0.5 : 0.85) — fcsel d8 at 0x10033f428 (0.5 / 0x3FEB33…);
///   • .blendMode(dark ? .screen : .multiply) — csel between GOT 0x100755aa8
///     (BlendMode.screen) and 0x100755ab0 (BlendMode.multiply) at 0x10033f4ac;
///   • .allowsHitTesting(false) — `strb wzr` at 0x10033f4d0;
///   • .accessibilityHidden(true) — 0x1005f8924 with w0 = 1.
/// The driven still confirms the mode: the original's grain is a 1 px-scale
/// hairline texture (high-pass σ ≈ 1.0 gray levels, x-lag autocorrelation
/// 0.30 / 0.09), not a stretched copy of the tile.
struct WashiGrain: View {
    @Environment(\.colorScheme) private var _colorScheme

    var body: some View {
        if let image = _colorScheme == .dark ? WashiPaper.night : WashiPaper.day {
            Image(decorative: image, scale: 2, orientation: .up)
                .resizable(capInsets: .zero, resizingMode: .tile)
                .opacity(_colorScheme == .dark ? 0.5 : 0.85)
                .blendMode(_colorScheme == .dark ? .screen : .multiply)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

struct Hanko: View {
    // fieldmd: text: String, size: CoreGraphics.CGFloat, stamps: Bool
    var text: String
    var size: CGFloat
    var stamps: Bool
    init(text: String, size: CGFloat, stamps: Bool) {
        self.text = text
        self.size = size
        self.stamps = stamps
    }
    var body: some View {
        VStack { }
    }
}

/// The ink-sweep that brings a headline in: a leading-to-trailing mask whose
/// black stop rides `reach`; on appear `reach` restarts at -0.2 and eases to
/// 1 over 0.75 s, so the words read left to right like brush strokes.
///
/// Evidence (0x100340ae0, #file "Tidy/Washi.swift" line 16 at 0x100340a9c):
/// fieldmd `__reach: LazyState<Double>`, `_reduceMotion`, `_animationsOff`
/// (both Environment<Bool>); init closure stores -0.2 (0xbfc999999999999a at
/// 0x100340ac0). body = `content.mask(alignment: .center) { LinearGradient
/// (gradient: Gradient(stops: [.init(color: .black, location: reach), .init(
/// color: .clear, location: flag ? 1.2 : reach + 0.18)]), startPoint:
/// .leading, endPoint: .trailing) }.onAppear { reach = -0.2;
/// withAnimation(.easeOut(duration: 0.75)) { reach = 1 } }` — flag =
/// reduceMotion || animationsOff (0x100340b90-bb4); +0.18 = 0x3fc70a3d70a3d70a3
/// at 0x100340e24; 1.2 = 0x3ff3333333333333 at 0x100340de4 (the still form:
/// the clear stop parks past the trailing edge so nothing is hidden);
/// .easeOut(duration: 0.75) at 0x100340f90; the inner closure stores 1.0
/// (0x3ff0cccccccccccd at 0x100341064).
struct InkReveal: ViewModifier {
    @State private var reach = -0.2
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsOff) private var animationsOff

    func body(content: Content) -> some View {
        let still = reduceMotion || animationsOff
        content
            .mask(alignment: .center) {
                LinearGradient(
                    gradient: Gradient(stops: [
                        .init(color: .black, location: reach),
                        .init(color: .clear, location: still ? 1.2 : reach + 0.18),
                    ]),
                    startPoint: .leading,
                    endPoint: .trailing)
            }
            .onAppear {
                reach = -0.2
                withAnimation(.easeOut(duration: 0.75)) { reach = 1 }
            }
    }
}
