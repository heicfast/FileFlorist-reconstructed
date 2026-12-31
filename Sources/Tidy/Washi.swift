import SwiftUI

// Tidy/Washi.swift — the paper the Studio draws on (Seigaiha, WashiPaper,
// WashiGrain, Hanko, InkReveal) and the SakuraBranch view itself. Evidence:
// the debug map compiles SakuraBranch.body.getter 0x10033fb24,
// smooth([CGPoint]) 0x1003410c4 and stroke(through:from:to:) 0x10034130c
// into Tidy/Washi.o; the branch's seasonal drawing (limb(nearest:), drawLimb,
// drawBlossom, drawBud) is in Seasons.swift and its point tables plus the
// NSView side (BranchLayers/BranchView/LayerClock, FallView, AmbientFall,
// DriftingPetals) in LivingBranch.swift.
// body: BranchLayers(season:, dark: colorScheme == .dark, moving: !reduceMotion
// && !animationsOff, running: activeState != .inactive, gust: sway)
// .allowsHitTesting(false) .accessibilityHidden(true) (0x10033fc14-0x10033fd90).

struct SakuraBranch: View {
    var sway: Int
    init(sway: Int) {
        self.sway = sway
    }

    @Environment(\.season) private var season
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsOff) private var animationsOff
    @Environment(\.controlActiveState) private var activeState

    var body: some View {
        BranchLayers(season: season,
                     dark: colorScheme == .dark,
                     moving: !reduceMotion && !animationsOff,
                     running: activeState != .inactive,
                     gust: sway)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

extension SakuraBranch {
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
    /// (0x1003413e0-3f8); dx, dy = b - a; len = max(hypot, 0.001)
    /// (0x3F50624DD2F1A9FC = 0.001, fmaxnm at 0x100341454); wobble =
    /// 1 + (1-t)·0.12·sin(23·t) (23 at 0x100341400, 0.12 = 0x3FBE_B851_EB85_1EB8
    /// at 0x1003413a8); halfWidth = (from + (to-from)·t^0.8)·0.5 — v15 = d0 =
    /// `from`, v9 = d1 = `to` (0x3FE999999999999A = 0.8 at 0x1003413b0)
    /// (0x10034133c/340), `fsub d0, d9, d15` = to-from, `fadd d3, d15, d3`
    /// (pow at 0x100341418 with the 0x3FE9… exponent, 0.5 at 0x100341478),
    /// so the FIRST point (the root, meta 10.0 at +0x28) is wide and the
    /// LAST (the tip, 1.2 at +0x30) is thin; h = wobble·halfWidth;
    /// offsets ±(h·dy/len, -h·dx/len); left[i] = (x - ox, y + oy),
    /// right[i] = (x + ox, y - oy) (0x100341490-4dc). Path: move(left[0]),
    /// addLine(left[1...]), addLine(right reversed) (the ReversedCollection
    /// closure 0x100231b6c), closeSubpath.
    static func stroke(through points: [CGPoint], from: CGFloat, to: CGFloat) -> Path {
        stroke(smoothed: smooth(points), from: from, to: to)
    }

    /// The same ribbon over points already smoothed (the winter snow ribbon
    /// lifts the smoothed points themselves, drawLimb 0x100268b10-0x100268b90).
    static func stroke(smoothed pts: [CGPoint], from: CGFloat, to: CGFloat) -> Path {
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
            let len = max((dx * dx + dy * dy).squareRoot(), 0.001)
            let wobble = 1 + (1 - t) * 0.12 * sin(23 * t)
            let halfWidth = (from + delta * CGFloat(pow(t, 0.8))) * 0.5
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
}

struct Seigaiha: View {
    @Environment(\.colorScheme) private var colorScheme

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
        let ring = colorScheme == .dark
            ? CGColor(srgbRed: 0.9, green: 0.76, blue: 0.5, alpha: 1)
            : CGColor(srgbRed: 0.6, green: 0.42, blue: 0.2, alpha: 1)
        let image: CGImage?
        if colorScheme == .dark {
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
                .opacity(colorScheme == .dark ? 0.07 : 0.11)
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
    static let day: CGImage? = tile(fibre: CGColor(gray: 0.35, alpha: 1))
    static let night: CGImage? = tile(fibre: CGColor(gray: 1, alpha: 1))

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
            guard let colour = fibre.copy(alpha: alpha) else { return nil }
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
            guard let colour = fibre.copy(alpha: alpha) else { return nil }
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
///   • .resizable(capInsets: EdgeInsets(), resizingMode: .tile) — capInsets zeroed by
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
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let image = colorScheme == .dark ? WashiPaper.night : WashiPaper.day {
            Image(decorative: image, scale: 2, orientation: .up)
                .resizable(capInsets: EdgeInsets(), resizingMode: .tile)
                .opacity(colorScheme == .dark ? 0.5 : 0.85)
                .blendMode(colorScheme == .dark ? .screen : .multiply)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// The red seal: a rounded ink pad with the (Japanese) word in white, an
/// inner hairline, tilted like a hand stamp.
/// Evidence: fieldmd 0x1006bed7c — text: String, size: CGFloat, stamps: Bool,
/// __pressed (State<Bool>), _reduceMotion (accessibilityReduceMotion),
/// _animationsOff, _colorScheme; body 0x10033fe40 (Washi.swift lines 238-240
/// for its closures) and its result type (0x1003448bc):
/// ModifiedContent<…<_ShapeView<RoundedRectangle, Color>, _OverlayModifier<
/// ModifiedContent<StrokeBorderShapeView<RoundedRectangle, Color, EmptyView>,
/// _PaddingLayout>>>, _OverlayModifier<Text>>, _FrameLayout>, _RotationEffect>,
/// _ScaleEffect>, _OpacityEffect>, _AppearanceActionModifier>.
///   still = !stamps || reduceMotion || animationsOff (0x10033ffd4-0x100340024,
///   short-circuit); ink = dark ? Color(red: 0.89, green: 0.36, blue: 0.3) :
///   Color(red: 0.78, green: 0.2, blue: 0.16) (0x1003400ac-0x100340120);
///   cornerRadius size * 0.2 (0x3FC999999999999A), inner size * 0.14
///   (0x3FC1EB851EB851EC) .strokeBorder(.white.opacity(0.55),
///   lineWidth: max(size * 0.05, 0.6)) (fmaxnm 0x100340234) .padding(size * 0.1);
///   Text(text).font(.custom("HiraMinProN-W6", size: size * 0.56))
///   (0x100340458-0x100340478).foregroundStyle(.white);
///   .frame(width: size, height: size, alignment: .center)
///   .rotationEffect(.degrees(pressed || still ? -6 : -16)) (-0.1047197551196598 /
///   -0.2792526803190927 rad, 0x1003405fc-0x100340624) .scaleEffect(pressed ||
///   still ? 1 : 0.9, anchor: .center) .opacity(pressed || still ? 1 : 0)
///   .onAppear { if !still { withAnimation(Studio.bounce) { pressed = true } } }
///   (closure 0x10034086c / 0x100340978, Studio.bounce 0x100775d48)
///   .accessibilityLabel(text == "済" ? "Done" : text) (0x100340790-0x1003407e0).
struct Hanko: View {
    var text: String
    var size: CGFloat
    var stamps: Bool
    @State private var pressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsOff) private var animationsOff
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let still = !stamps || reduceMotion || animationsOff
        let ink = colorScheme == .dark
            ? Color(red: 0.89, green: 0.36, blue: 0.3)
            : Color(red: 0.78, green: 0.2, blue: 0.16)
        let animate = pressed || still
        RoundedRectangle(cornerRadius: size * 0.2, style: .continuous)
            .fill(ink)
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.14, style: .continuous)
                    .strokeBorder(.white.opacity(0.55), lineWidth: max(size * 0.05, 0.6))
                    .padding(size * 0.1)
            }
            .overlay {
                Text(text)
                    .font(.custom("HiraMinProN-W6", size: size * 0.56))
                    .foregroundStyle(.white)
            }
            .frame(width: size, height: size, alignment: .center)
            .rotationEffect(.degrees(animate ? -6 : -16))
            .scaleEffect(animate ? 1 : 0.9, anchor: .center)
            .opacity(animate ? 1 : 0)
            .onAppear {
                if !still {
                    withAnimation(Studio.bounce) { pressed = true }
                }
            }
            .accessibilityLabel(text == "済" ? "Done" : text)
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
