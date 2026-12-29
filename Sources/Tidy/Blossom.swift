import SwiftUI

// Tidy/Blossom.swift — the petal shower and the Shapes it draws. Evidence: object file
// Blossom.o (debug map Tidy/Blossom): SakuraPetal.path(in:) 0x100099c74, GinkgoLeaf.path(in:)
// 0x100099f04, PetalShower.body 0x100097e04 (+ closures 0x10009896c/0x100098c20/0x100098da0/
// 0x1000991e4), begin() 0x100098e2c, dayTints/nightTints one-time initialisers 0x1000994d4/
// 0x100099860, petal(for:quick:) 0x10009cfe4, draw(_:elapsed:length:style:season:tints:dark:
// in:size:) 0x10009bf04. fieldmd: AirbornePetal {x, y, size, speed: Double, push: CGVector, sway,
// swaySpeed, phase, spin, flip, delay: Double, tint: Int}; PetalShower {trigger, style, count,
// _reduceMotion, _animationsOff, _quick, _colorScheme, _season, __petals, __started, __length};
// Style {shower, burst, spill} Hashable only (no raw value, no CaseIterable); AirbornePetal
// conforms to nothing. Line evidence: the three @State lines 85-87, the TimelineView closure 93,
// the Canvas closure 94, onChange 101, .task 102, the petal(for:) loop 112.

/// A plum petal from above: a heart with the notch at the tip (path(in:) 0x100099c74).
struct SakuraPetal: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let base = CGPoint(x: rect.minX + 0.5 * w, y: rect.minY + h)
        var path = Path()
        path.move(to: base)
        let notch = w * 0.06
        path.addCurve(to: CGPoint(x: rect.minX + notch, y: rect.minY + 0.3 * h), control1: CGPoint(x: rect.minX + 0.16 * w, y: rect.minY + 0.88 * h), control2: CGPoint(x: rect.minX - notch, y: rect.minY + 0.55 * h))
        path.addQuadCurve(to: CGPoint(x: rect.minX + 0.4 * w, y: rect.minY + 0.02 * h), control: CGPoint(x: rect.minX + 0.16 * w, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + 0.5 * w, y: rect.minY + 0.15 * h))
        path.addLine(to: CGPoint(x: rect.minX + 0.6 * w, y: rect.minY + 0.02 * h))
        path.addQuadCurve(to: CGPoint(x: rect.minX + 0.94 * w, y: rect.minY + 0.3 * h), control: CGPoint(x: rect.minX + 0.84 * w, y: rect.minY))
        path.addCurve(to: base, control1: CGPoint(x: rect.minX + 1.06 * w, y: rect.minY + 0.55 * h), control2: CGPoint(x: rect.minX + 0.84 * w, y: rect.minY + 0.88 * h))
        path.closeSubpath()
        return path
    }
}

/// A fan-shaped ginkgo leaf with its stem (path(in:) 0x100099f04).
struct GinkgoLeaf: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 0.5 * w, y: rect.minY + 0.66 * h))
        path.addQuadCurve(to: CGPoint(x: rect.minX + 0.02 * w, y: rect.minY + 0.2 * h), control: CGPoint(x: rect.minX + 0.08 * w, y: rect.minY + 0.52 * h))
        path.addQuadCurve(to: CGPoint(x: rect.minX + 0.45 * w, y: rect.minY + 0.06 * h), control: CGPoint(x: rect.minX + 0.16 * w, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + 0.5 * w, y: rect.minY + 0.24 * h))
        path.addLine(to: CGPoint(x: rect.minX + 0.55 * w, y: rect.minY + 0.06 * h))
        path.addQuadCurve(to: CGPoint(x: rect.minX + 0.98 * w, y: rect.minY + 0.2 * h), control: CGPoint(x: rect.minX + 0.84 * w, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.minX + 0.5 * w, y: rect.minY + 0.66 * h), control: CGPoint(x: rect.minX + 0.92 * w, y: rect.minY + 0.52 * h))
        path.closeSubpath()
        path.addRoundedRect(in: CGRect(x: rect.minX + 0.475 * w, y: rect.minY + 0.62 * h, width: 0.05 * w, height: 0.38 * h), cornerSize: CGSize(width: 0.025 * w, height: 0.025 * w), style: .continuous)
        return path
    }
}

/// One petal in the air: where it starts (x, y), how big it is, how fast it
/// falls, the shove it was given (push), how it sways (sway, swaySpeed,
/// phase), how it turns (spin), the flip that flattens it, when it leaves
/// (delay) and which tint pair it wears (tint, 0..<4). Every field is `var`
/// (fieldmd); begin() creates them through petal(for:) and draw() reads them.
struct AirbornePetal {
    var x: Double
    var y: Double
    var size: Double
    var speed: Double
    var push: CGVector
    var sway: Double
    var swaySpeed: Double
    var phase: Double
    var spin: Double
    var flip: Double
    var delay: Double
    var tint: Int
}

/// Petals falling (shower), bursting from the top (burst) or spilling from the middle (spill).
struct PetalShower: View {
    var trigger: Int
    var style: Style
    var count: Int

    enum Style: Hashable { case shower, burst, spill }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsOff) private var animationsOff
    @Environment(\.quickAnimations) private var quick
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.season) private var season
    @State private var petals: [AirbornePetal] = []
    @State private var started = Date.distantPast
    @State private var length = 0.0

    /// Painted up to 120 times a second while petals are aloft; the tints follow the colour scheme.
    var body: some View {
        let tints = colorScheme == .dark ? Self.nightTints : Self.dayTints
        let dark = colorScheme == .dark
        TimelineView(.animation(minimumInterval: 1 / 120, paused: petals.isEmpty)) { context in
            Canvas(rendersAsynchronously: true) { ctx, size in
                Self.draw(petals, elapsed: context.date.timeIntervalSince(started), length: length,
                          style: style, season: season, tints: tints, dark: dark, in: &ctx, size: size)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) { begin() }
        .task(id: started) {
            guard count > 0 else { return }
            try? await Task.sleep(for: .seconds(length))
            petals = []
        }
    }
    /// begin() 0x100098e2c — half the petals (at least 3) in the quick gear, then the flight length.
    private func begin() {
        guard !reduceMotion, !animationsOff else { return }
        let n = quick ? max(count / 2, 3) : count
        petals = (0..<n).map { _ in Self.petal(for: style, quick: quick) }
        let seasonal = season == .winter ? 1.35 : season == .autumn ? 1.15 : 1
        let byStyle = style == .shower ? (quick ? 4.6 : 2.8) : style == .burst ? 1 : 1.8
        length = seasonal * byStyle
        started = .now
    }

    /// One petal for the style. Evidence: petal(for:quick:) 0x10009cfe4 — the
    /// first `next(2^53)` of every branch is one hoisted draw (the shower's
    /// 0.65 gate, the burst's angle and the spill's offset share it); the
    /// closed ranges' degenerate cases carry the upper bound (0.98, 105,
    /// -0.05π, 0.62 …). `x == 2^53` fallbacks on the power-law branch are
    /// LLVM filler for an unreachable path. Tint is drawn last.
    static func petal(for style: Style, quick: Bool) -> AirbornePetal {
        let x: Double, y: Double, size: Double, speed: Double, push: CGVector
        let sway: Double, swaySpeed: Double, phase: Double, spin: Double, flip: Double, delay: Double
        switch style {
        case .shower:
            if Double.random(in: 0...1) < 0.65 {
                x = Double.random(in: 0.6 ... 0.98)
                y = Double.random(in: 8 ... 105)
            } else {
                x = 1.08 - 1.2 * pow(Double.random(in: 0 ... 1), 1.3)
                y = Double.random(in: -80 ... -10)
            }
            size = Double.random(in: 9 ... 17)
            speed = Double.random(in: 110 ... 190) * (quick ? 1.5 : 1)
            push = CGVector(dx: 0, dy: 0)
            sway = Double.random(in: 14 ... 38)
            swaySpeed = Double.random(in: 14 ... 38)
            phase = Double.random(in: 0 ... (.pi * 2))
            spin = Double.random(in: 0 ... (.pi * 2))
            flip = Double.random(in: 2 ... 4.5)
            delay = Double.random(in: 2 ... (quick ? 2.6 : 3.1))
        case .burst:
            let angle = Double.random(in: -0.95 * .pi ... -0.05 * .pi)
            let force = Double.random(in: 60 ... 130)
            x = 0.5
            y = 0
            size = Double.random(in: 8 ... 13)
            speed = 0
            push = CGVector(dx: cos(angle) * force, dy: sin(angle) * force)
            sway = Double.random(in: 3 ... 8)
            swaySpeed = Double.random(in: 3 ... 8)
            phase = Double.random(in: 0 ... (.pi * 2))
            spin = Double.random(in: 0 ... (.pi * 2))
            flip = Double.random(in: 3 ... 6)
            delay = Double.random(in: 3 ... 6)
        case .spill:
            x = 0.5 + Double.random(in: -0.12 ... 0.12)
            // y stays 0: movi v11.2d, #0 at 0x10009d50c right after the push
            // Ints, and the tail's `stp d8, d11, [x19]` stores d11 at offset 8
            // (y). Without it -typecheck passes but the build fails: "constant
            // 'y' used before being initialized" (the DI pass, run on the
            // merged tree).
            y = 0
            size = Double.random(in: 7 ... 12)
            speed = Double.random(in: 40 ... 80)
            push = CGVector(dx: Double(Int.random(in: -50 ... 50)),
                            dy: Double(Int.random(in: 10 ... 40)))
            sway = Double.random(in: 6 ... 14)
            swaySpeed = Double.random(in: 6 ... 14)
            phase = Double.random(in: 0 ... (.pi * 2))
            spin = Double.random(in: 0 ... (.pi * 2))
            flip = Double.random(in: 2.5 ... 5)
            delay = Double.random(in: 2.5 ... 5)
        }
        return AirbornePetal(x: x, y: y, size: size, speed: speed, push: push,
                            sway: sway, swaySpeed: swaySpeed, phase: phase, spin: spin,
                            flip: flip, delay: delay, tint: Int.random(in: 0..<4))
    }

    /// The tint pairs — body and highlight — for the four petals of each
    /// kind, by colour scheme. One-time initialisers 0x1000994d4 (day) and
    /// 0x100099860 (night): eight Color(red:green:blue:) literals each, sRGB,
    /// opacity 1; stored as four (Color, Color) tuples.
    static let dayTints: [(Color, Color)] = [
        (Color(red: 0.773, green: 0.565, blue: 0.212), Color(red: 0.941, green: 0.843, blue: 0.624)),
        (Color(red: 0.698, green: 0.478, blue: 0.173), Color(red: 0.914, green: 0.784, blue: 0.529)),
        (Color(red: 0.831, green: 0.643, blue: 0.322), Color(red: 0.961, green: 0.886, blue: 0.714)),
        (Color(red: 0.663, green: 0.412, blue: 0.18), Color(red: 0.902, green: 0.745, blue: 0.471)),
    ]
    static let nightTints: [(Color, Color)] = [
        (Color(red: 0.914, green: 0.761, blue: 0.478), Color(red: 0.969, green: 0.898, blue: 0.745)),
        (Color(red: 0.969, green: 0.631, blue: 0.369), Color(red: 0.969, green: 0.631, blue: 0.651)),
        (Color(red: 0.969, green: 0.816, blue: 0.557), Color(red: 0.98, green: 0.929, blue: 0.812)),
        (Color(red: 0.788, green: 0.565, blue: 0.314), Color(red: 0.922, green: 0.784, blue: 0.573)),
    ]

    /// Paint the petals. Evidence: draw 0x10009bf04 — the two flight fades
    /// (0...(height/2)).clamp(2·(length − elapsed)) and clamp((length −
    /// elapsed)/0.8) are the shower's fade-outs; every petal waits out its
    /// delay, then t = elapsed − delay drives an alpha min(4t, 1). Positions
    /// are per style, the shapes per season, and a petal whose fade is 0.01
    /// or less is skipped.
    static func draw(_ petals: [AirbornePetal], elapsed: Double, length: Double, style: Style,
                     season: Season, tints: [(Color, Color)], dark: Bool,
                     in context: inout GraphicsContext, size: CGSize) {
        guard !petals.isEmpty else { return }
        let mass = season == .autumn ? 0.7 : season == .winter ? 0.42 : 1
        let swing = season == .winter ? 0.8 : season == .autumn ? 1.5 : 1
        let band = size.height * 0.18
        let drift = season == .winter ? 0.4 : 1
        let left = length - elapsed
        let endFade = min(max(2 * left, 0), size.height / 2)
        let longFade = min(max(left / 0.8, 0), size.height / 2)
        for petal in petals {
            let t = elapsed - petal.delay
            guard t > 0 else { continue }
            let alpha = min(4 * t, 1)
            let sway = sin(petal.phase + petal.swaySpeed * t) * petal.sway * swing
            let x: Double, y: Double, fade: Double
            switch style {
            case .shower:
                if season == .summer {
                    let u = (petal.x * 3.1 + petal.phase * 1.7).truncatingRemainder(dividingBy: 1)
                    let v = (petal.phase * 2.3).truncatingRemainder(dividingBy: 1)
                    x = size.width * u + petal.sway * cos(petal.phase + 0.7 * sway * t)
                    y = (0.55 * v + 0.4) * size.height - 24 * t + 0.6 * petal.push.dy
                    fade = longFade * alpha
                } else {
                    x = size.width * petal.x + sway - 30 * t * drift
                    y = petal.y + mass * (petal.speed * t + 8 * t * t)
                    fade = endFade * alpha * min(max((size.height - y) / band, 0), 1)
                }
            case .burst:
                let drag = 1 - exp(-2.6 * t)
                let fall = season == .summer ? -18 * t : 70 * t * t * mass
                x = size.width / 2 + sway + petal.push.dx * drag / 2.6
                y = size.height / 2 + fall + petal.push.dy * drag / 2.6
                fade = alpha * max(1 + t / -0.9, 0)
            case .spill:
                x = size.width * petal.x + petal.push.dx * t + sway
                y = mass * (petal.push.dy * t + petal.speed * t + 20 * t * t)
                fade = alpha * max(1 + t / -1.3, 0)
            }
            guard fade > 0.01 else { continue }
            context.opacity = fade
            context.translateBy(x: x, y: y)
            switch season {
            case .winter:
                let ink = dark ? Color.white : Color(red: 1, green: 0.995, blue: 0.985)
                let shadow = Color(red: 0.55, green: 0.5, blue: 0.44).opacity(dark ? 0 : 0.7)
                if petal.tint == 0 {
                    context.rotate(by: .radians(petal.phase + petal.spin * 0.25 * t))
                    let path = SnowCrystal.path(radius: petal.size * 0.62)
                    context.stroke(path, with: .color(shadow), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
                    context.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                } else {
                    let r = petal.size * 0.3
                    let core = Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r))
                    let halo = Path(ellipseIn: CGRect(x: -1.8 * r, y: -1.8 * r, width: 3.6 * r, height: 3.6 * r))
                    context.fill(halo, with: .radialGradient(
                        Gradient(colors: [shadow.opacity(0.35), shadow.opacity(0)]),
                        center: .zero, startRadius: 0.8 * r, endRadius: 1.8 * r))
                    context.fill(core, with: .color(ink))
                    context.stroke(core, with: .color(shadow), lineWidth: 0.9)
                }
            case .autumn:
                context.rotate(by: .radians(petal.phase + petal.spin * 0.6 * t))
                context.scaleBy(x: abs(cos(petal.phase + petal.flip * 0.8 * t)) * 0.75 + 0.25, y: 1)
                let ink = Leaf.autumn[petal.tint % Leaf.autumn.count]
                let r = petal.size * 0.98
                let w = r * 0.42
                context.translateBy(x: 0, y: -r * 0.5)
                var leaf = Path()
                leaf.move(to: .zero)
                leaf.addCurve(to: CGPoint(x: 0, y: -r),
                              control1: CGPoint(x: 0.62 * w, y: -0.18 * r),
                              control2: CGPoint(x: 0.42 * w, y: -0.78 * r))
                leaf.addCurve(to: .zero,
                              control1: CGPoint(x: -0.42 * w, y: -0.78 * r),
                              control2: CGPoint(x: -0.62 * w, y: -0.18 * r))
                leaf.closeSubpath()
                context.fill(leaf, with: .color(ink))
                var vein = Path()
                vein.move(to: CGPoint(x: 0, y: -0.04 * r))
                vein.addLine(to: CGPoint(x: 0, y: -0.9 * r))
                context.stroke(vein, with: .color(.white.opacity(0.3)), lineWidth: 0.5)
            case .summer:
                context.opacity = fade * ((sin(petal.phase + 3.2 * petal.swaySpeed * t) * 0.5 + 0.5) * 0.55 + 0.44)
                let glow = dark ? Color(red: 1, green: 0.88, blue: 0.44) : Color(red: 0.9, green: 0.62, blue: 0.12)
                let halo = 1.1 * petal.size
                let core = 0.17 * petal.size
                context.fill(Path(ellipseIn: CGRect(x: -halo, y: -halo, width: 2 * halo, height: 2 * halo)),
                            with: .radialGradient(Gradient(colors: [glow.opacity(dark ? 0.5 : 0.35), glow.opacity(0)]),
                                                  center: .zero, startRadius: 0, endRadius: halo))
                context.fill(Path(ellipseIn: CGRect(x: -core, y: -core, width: 2 * core, height: 2 * core)),
                            with: .color(glow))
            default:
                context.rotate(by: .radians(petal.phase + petal.spin * t))
                context.scaleBy(x: abs(cos(petal.phase + petal.flip * t)) * 0.7 + 0.3, y: 1)
                let (body, light) = tints[petal.tint % tints.count]
                let rect = CGRect(x: -0.5 * petal.size, y: -0.57 * petal.size,
                                  width: petal.size, height: 1.14 * petal.size)
                context.fill(GinkgoLeaf().path(in: rect), with: .color(body))
                let inner = rect.insetBy(dx: 0.2 * petal.size, dy: 0.28 * petal.size)
                    .offsetBy(dx: 0, dy: 0.1 * petal.size)
                context.fill(GinkgoLeaf().path(in: inner), with: .color(light.opacity(0.75)))
            }
        }
    }
}
