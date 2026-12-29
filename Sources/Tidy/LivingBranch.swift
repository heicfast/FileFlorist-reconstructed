import SwiftUI

// Tidy/LivingBranch.swift — the living branch behind the Studio canvas and
// the falling-petal views. Evidence: the debug map compiles BranchLayers,
// BranchView, LayerClock, FallView, AmbientFall and DriftingPetals here, and
// the outlined read-only objects of SakuraBranch.limbs / .blossoms / .buds
// (0x100723b70-0x100724040) too (GSYM rows under Tidy/LivingBranch.o).
// fieldmd: BranchView{world, canvas: CALayer, limbLayers: [CALayer], season,
// dark, moving, built: String, lastGust: Int?, clock: LayerClock};
// LayerClock{layer: weak CALayer?, running}; BranchLayers{season, dark, moving,
// running, gust: Int}. Decoded: SakuraBranch.body (Washi.o) builds
// BranchLayers(season:, dark:, moving: !reduceMotion && !animationsOff,
// running: activeState != .inactive, gust: sway); makeNSView 0x1001c1720 =
// BranchView() (allocWithZone + init); updateNSView 0x1001c1660. OPEN:
// BranchView.init(frame:) 0x1001c185c, build 0x1001c1a80 (7472 B, closures
// 0x1001c3cb4/0x1001c440c/0x1001c44a0, render(size:scale:_:) 0x1001c4a48,
// grow #1(at:side:flutter:index:draw:) 0x1001c7770), blow 0x1001c389c,
// LayerClock.run 0x1001c37c0 (timeOffset/setSpeed/setBeginTime on the layer),
// FallView.build / AmbientFall / DriftingPetals — the bodies below the field
// shapes are the earlier approximation, kept until decoded.

extension SakuraBranch {
    /// The five limbs: the polyline, the stroke's width where it starts and
    /// where it ends. Evidence: limbs' storage 0x100723d40 = five 24-byte
    /// tuples (points buffer, from, to) — (10, 1.2), (3.4, 0.9), (3.0, 0.8),
    /// (2.6, 0.8), (2.2, 0.7) — over five static point arrays at
    /// 0x100723b70/0x100723c00/0x100723c50/0x100723ca0/0x100723cf0; the
    /// points are laid out on the 560 x 130 canvas.
    static let limbs: [(points: [CGPoint], from: Double, to: Double)] = [
        (points: [CGPoint(x: 590, y: -10), CGPoint(x: 510, y: 20), CGPoint(x: 410, y: 38),
                  CGPoint(x: 300, y: 44), CGPoint(x: 200, y: 60), CGPoint(x: 112, y: 70),
                  CGPoint(x: 34, y: 92)], from: 10, to: 1.2),
        (points: [CGPoint(x: 436, y: 35), CGPoint(x: 396, y: 16), CGPoint(x: 356, y: 6)],
         from: 3.4, to: 0.9),
        (points: [CGPoint(x: 252, y: 52), CGPoint(x: 234, y: 78), CGPoint(x: 216, y: 102)],
         from: 3, to: 0.8),
        (points: [CGPoint(x: 180, y: 63), CGPoint(x: 156, y: 44), CGPoint(x: 130, y: 32)],
         from: 2.6, to: 0.8),
        (points: [CGPoint(x: 112, y: 70), CGPoint(x: 100, y: 94), CGPoint(x: 92, y: 114)],
         from: 2.2, to: 0.7),
    ]

    /// Where the blossoms sit — twelve (x, y, size, turn) quadruples decoded
    /// from the 12 x 32-byte array at 0x100723e28 (header 0x801…0002 /
    /// 0x833…0001 / count 0xc / capacity 0x18).
    static let blossoms: [(point: CGPoint, size: Double, turn: Double)] = [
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

    /// Six buds — (x, y, turn) triples decoded from the 6 x 24-byte array at
    /// 0x100724040 (header 0x801…0002 / 0x815…0001 / 6 / 0xc).
    static let buds: [(point: CGPoint, turn: Double)] = [
        (CGPoint(x: 330, y: 2), -0.5),
        (CGPoint(x: 268, y: 40), 0.3),
        (CGPoint(x: 446, y: 56), 0.4),
        (CGPoint(x: 190, y: 46), -0.3),
        (CGPoint(x: 16, y: 102), 0.7),
        (CGPoint(x: 112, y: 100), 0.2),
    ]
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
    var season: Season = .spring
    var dark: Bool = false
    var moving: Bool = false
    var built = ""
    var lastGust: Int?
    let clock = LayerClock()

    override init(frame: CGRect) {
        super.init(frame: frame)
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
                                           from: CGFloat(limb.from) * scale,
                                           to: CGFloat(limb.to) * scale)
            context.fill(path, with: .color(ink))
        }
        for bud in SakuraBranch.blossoms {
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
        for petal in SakuraBranch.buds {
            let point = CGPoint(x: petal.point.x * scale, y: petal.point.y * scale)
            let dot = Path(ellipseIn: CGRect(x: point.x - 1.1 * scale,
                                             y: point.y - 1.1 * scale,
                                             width: 2.2 * scale, height: 2.2 * scale))
            context.fill(dot, with: .color((dark ? Studio.petalBase : Studio.ink).opacity(0.6)))
        }
    }
}

/// The SwiftUI bridge to the branch view. Evidence: fieldmd BranchLayers
/// {season, dark, moving, running, gust: Int} (lets); makeNSView 0x1001c1720
/// is `BranchView()` (allocWithZone + init); updateNSView 0x1001c1660 copies
/// season/dark/moving (strb w2 / ubfx #8 / ubfx #16), calls build(), runs
/// the clock while moving && running (`bics wzr, #0x1010000, w22` → both
/// bits set), blows only when lastGust is set, differs from gust and moving
/// is on (cmp #1 tag, ccmp #0, #4, ne), then stores lastGust = gust.
struct BranchLayers: NSViewRepresentable {
    let season: Season
    let dark: Bool
    let moving: Bool
    let running: Bool
    let gust: Int

    func makeNSView(context: Context) -> BranchView {
        BranchView(frame: .zero)
    }

    func updateNSView(_ branch: BranchView, context: Context) {
        branch.season = season
        branch.dark = dark
        branch.moving = moving
        branch.build()
        branch.clock.run(moving && running)
        if let last = branch.lastGust, last != gust, moving {
            branch.blow()
        }
        branch.lastGust = gust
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

/// The falling-petal host (fieldmd FallView: world, emitter: CAEmitterLayer,
/// built: String, running: Bool, season: Season, dark: Bool; init(frame:)
/// 0x1001c185c is BranchView's — FallView's own init and build are OPEN).
final class FallView: NSView {
    let world: CALayer
    let emitter: CAEmitterLayer
    var built = ""
    var running = false
    var season: Season = .spring
    var dark = false

    init(world: CALayer, emitter: CAEmitterLayer) {
        self.world = world
        self.emitter = emitter
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}

/// fieldmd AmbientFall {season, dark, running} (lets): the NSViewRepresentable
/// that mounts a FallView; updateNSView and the FallView factory (petalImage /
/// leafImage / snow / firefly / falling) are OPEN.
struct AmbientFall: NSViewRepresentable {
    let season: Season
    let dark: Bool
    let running: Bool

    func makeNSView(context: Context) -> FallView {
        FallView(world: CALayer(), emitter: CAEmitterLayer())
    }

    func updateNSView(_ view: FallView, context: Context) {}
}

/// fieldmd DriftingPetals {_season, _colorScheme, _reduceMotion,
/// _animationsOff, _activeState} (the five environments SakuraBranch reads);
/// body is OPEN.
struct DriftingPetals: View {
    @Environment(\.season) private var season
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsOff) private var animationsOff
    @Environment(\.controlActiveState) private var activeState

    var body: some View {
        EmptyView()
    }
}
