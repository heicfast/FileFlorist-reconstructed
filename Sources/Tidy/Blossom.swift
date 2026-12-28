import SwiftUI
import AppKit

// Tidy/Blossom.swift — reconstructed from disassembly + reflection metadata.
// Evidence: object file Blossom.o; symbols:
//   Tidy.plumPetals(size:origin:) -> [CGPathRef]          @0x1001eade0
//   Tidy.plumStamens(size:origin:) -> CGPathRef           @0x1001eb6e4
//   Tidy.PageBloom.petalPaths(size:origin:) -> [CGPathRef] @0x1001ecb34
//   Tidy.PageBloom.{petalLock, petalCache} statics         @0x1001eb6a8/0x1001eb6d0
//   Tidy.PageBloom.menuBar: NSImage                        @0x1001eb920
//   Tidy.PlumPetal: Shape+Animatable {index: Int}          (path @0x1001ebc3c)
//   Tidy.PlumStamens: Shape+Animatable {}                  (path @0x1001ebe7c)
//   Tidy.Bloom {size, open, reduceMotion, animationsOff, colorScheme}

// MARK: - The petal paths (byte-decoded geometry from plumPetals @0x1001eade0)

/// The five plum petals, each a circle at a pentagon tip minus the next
/// petal's larger circle and the center circle — the notched petal shape.
/// Geometry decoded from the disassembly:
///   center = (origin.x + 0.5·size, origin.y + 0.526·size)
///   tip ring r = 0.27·size; petal R = 0.21·size; gap = max(0.018·size, 0.6)
///   petal_i = circle(pt_i, 0.21s) − circle(pt_{i+1}, 0.21s+gap)
///             − circle(center, 0.12s+gap), fill rule .winding.
func plumPetals(size: CGFloat, origin: CGPoint) -> [CGPath] {
    let scale = max(size * 0.018, 0.6)          // 0x3f926e978d4fdf3b + fcsel max with 0.6
    let center = CGPoint(x: origin.x + size * 0.5,        // fmov 0.5
                        y: origin.y + size * 0.526)      // 0x3fe0d4fdf3b645a2
    let ring = size * 0.27                          // 0x3fd147ae147ae148
    let tips: [CGPoint] = [
        CGPoint(x: center.x, y: center.y - ring),
        CGPoint(x: center.x + ring * 0.95105652, y: center.y - ring * 0.30901699),
        CGPoint(x: center.x + ring * 0.58778525, y: center.y + ring * 0.80901699),
        CGPoint(x: center.x - ring * 0.58778525, y: center.y + ring * 0.80901699),
        CGPoint(x: center.x - ring * 0.95105652, y: center.y - ring * 0.30901699),
    ]
    let petalR = size * 0.21                        // 0x3fcae147ae147ae1
    let bigR = petalR + scale                       // the neighbor's bigger circle
    let innerR = size * 0.12 + scale                // 0x3fbeb851eb851eb8 + scale
    let rect = { (p: CGPoint, r: CGFloat) in
        CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
    }

    var petals: [CGPath] = []
    petals.reserveCapacity(5)
    for i in 0..<5 {
        let main = CGPath(ellipseIn: rect(tips[i], petalR), transform: nil)
        let next = CGPath(ellipseIn: rect(tips[(i + 1) % 5], bigR), transform: nil)
        let inner = CGPath(ellipseIn: rect(center, innerR), transform: nil)
        petals.append(main.subtracting(next, using: .winding)
                           .subtracting(inner, using: .winding))
    }
    return petals
}

/// The five stamen dots — a CGMutablePath of five ellipses at the same
/// pentagon angles, ring radius 0.07·size, each dot radius 0.018·size.
/// Decoded from plumStamens @0x1001eb6e4 (identity transform at [sp]).
func plumStamens(size: CGFloat, origin: CGPoint) -> CGPath {
    let path = CGMutablePath()
    let center = CGPoint(x: origin.x + size * 0.5,
                          y: origin.y + size * 0.526)
    let dot = size * 0.018
    let ring = size * 0.07
    for k in 0..<5 {
        let angle = Double(90 - 72 * k) * .pi / 180
        let p = CGPoint(x: center.x + ring * CGFloat(cos(angle)),
                        y: center.y - ring * CGFloat(sin(angle)))
        path.addEllipse(in: CGRect(x: p.x - dot, y: p.y - dot,
                                    width: dot * 2, height: dot * 2),
                         transform: .identity)
    }
    return path
}

// MARK: - The shared petal cache + menu bar flower (PageBloom @0x1001ecb34)

/// The flower the app reuses: cached petals keyed by half-point size, plus
/// the menu-bar template image. Decoded from PageBloom's statics: petalLock
/// (objc lock/unlock), petalCache dictionary keyed by round(size*2),
/// and menuBar (36×36 2× bitmap rep, 18pt image, black template flower).
enum PageBloom {
    private static let petalLock = NSLock()
    private static var petalCache: [Int: [CGPath]] = [:]

    /// Petal paths for a size rounded to the nearest half point
    /// (cache key = Int((size * 2).rounded())).
    static func petalPaths(size: CGFloat, origin: CGPoint) -> [CGPath] {
        let key = Int((size * 2).rounded())
        petalLock.lock()
        if let cached = petalCache[key] {
            petalLock.unlock()
            return cached
        }
        petalLock.unlock()
        let paths = plumPetals(size: CGFloat(key) / 2, origin: origin)
        petalLock.lock()
        petalCache[key] = paths
        petalLock.unlock()
        return paths
    }

    /// The menu bar flower: a black template NSImage (18pt, 36px 2× rep),
    /// petals drawn at size 17.5 from origin (0.25, 0.25) after
    /// translate(0, 34) + scale(2, −2), each filled with the .winding rule.
    static let menuBar: NSImage = {
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                                          pixelsWide: 36, pixelsHigh: 36,
                                          bitsPerSample: 8, samplesPerPixel: 4,
                                          hasAlpha: true, isPlanar: false,
                                          colorSpaceName: NSColorSpaceName.deviceRGB,
                                          bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep)?.cgContext else {
            return NSImage(size: NSSize(width: 18, height: 18))
        }
        context.translateBy(x: 0, y: 34)
        context.scaleBy(x: 2, y: -2)
        context.setFillColor(CGColor.black)
        for petal in petalPaths(size: 17.5, origin: CGPoint(x: 0.25, y: 0.25)) {
            context.addPath(petal)
            context.fillPath(using: .winding)
        }
        let image = NSImage(size: NSSize(width: 18, height: 18))
        image.addRepresentation(rep)
        image.isTemplate = true
        return image
    }()
}

// MARK: - The shapes (PlumPetal/PlumStamens — field metadata FF_FIELDS.json)

/// One petal, taken whole from the shared petal-path cache.
/// path(in:) @0x1001ebc3c: Path(PageBloom.petalPaths(size: min(w,h),
/// origin: rect.origin)[index]).
struct PlumPetal: Shape {
    let index: Int

    func path(in rect: CGRect) -> Path {
        let size = min(rect.width, rect.height)
        return Path(PageBloom.petalPaths(size: size, origin: rect.origin)[index])
    }
}

/// The dotted stamen center.
/// path(in:) @0x1001ebe7c: Path(plumStamens(size: min(w,h), origin: rect.origin)).
struct PlumStamens: Shape {
    func path(in rect: CGRect) -> Path {
        let size = min(rect.width, rect.height)
        return Path(plumStamens(size: size, origin: rect.origin))
    }
}

// MARK: - The flower view (Bloom — body mangle @0x1001ed920)

/// The plum blossom itself: five gradient petals (blend mode .multiply)
/// plus, when it opens wide enough, the stamens — all in one compositing
/// group sized to the flower.
struct Bloom: View {
    let size: CGFloat
    let open: Bool
    @Environment(\.accessibilityReduceMotion) private var _reduceMotion
    @Environment(\.animationsOff) private var _animationsOff
    @Environment(\.colorScheme) private var _colorScheme

    var body: some View {
        ZStack {
            ForEach(0..<5) { index in
                PlumPetal(index: index)
                    .fill(gradient)
                    .blendMode(.multiply)
                    .scaleEffect(open ? 1 : 0.2)                    // 0x3fc999999999999a
                    .rotationEffect(.radians(open ? 0 : -0.6468464914318888))
                    .opacity(open ? 1 : 0)
                    .animation(_reduceMotion || _animationsOff ? nil : Studio.bloom, value: open)
            }
            if _colorScheme != nil, size >= 40 {
                PlumStamens()
                    .fill(Studio.petalBase)
                    .scaleEffect(open ? 1 : 0.1)
                    .opacity(open ? 1 : 0.9)
                    .animation(_reduceMotion || _animationsOff ? nil : Studio.bloom, value: open)
            }
        }
        .compositingGroup()
        .frame(width: size, height: size)
    }

    /// petalTip at the heart, petalBase at the rim — opacities stepped by
    /// size (40pt threshold @0x1001ec29c) and color scheme:
    /// light+big 0.95/0.58, light+small 0.99/0.99, dark 1.0/1.0.
    private var gradient: RadialGradient {
        let big = size >= 40
        let lightTip = _colorScheme == .dark ? 1.0 : (big ? 0.95 : 0.99)
        let lightBase = _colorScheme == .dark ? 1.0 : (big ? 0.58 : 0.99)
        return RadialGradient(gradient: Gradient(colors: [Studio.petalTip.opacity(lightTip),
                                                           Studio.petalBase.opacity(lightBase)]),
                              center: UnitPoint(x: 0.5, y: 0.526),
                              startRadius: 0.1,
                              endRadius: 0.9)
    }
}
