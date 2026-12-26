import SwiftUI
import AppKit
import TidyCore
import FloristWidgetFace

// Tidy/Pond.swift — the pond: files drift as lily pads over layered CALayers.
// Evidence: __swift5_fieldmd — PondView class (world/water/shimmer/glints/koi/tiles
// CALayers, layers: [URL: PondTile], order: [URL], epoch, dark, moving, running,
// built/builtDark, tileTasks, shownUnread/shownDeparted/shownSpread, arriving,
// koiPace, isRunning); PondTile class (picture: CALayer, baseSize, tilt, gone);
// FileSphere struct (deck: FlightDeck, files, departed, unread, looseness, epoch,
// running + colorScheme/reduceMotion/animationsOff environments).

/// One file on the pond: a thumbnail layer with a size and a tilt.
final class PondTile {
    let picture = CALayer()
    var baseSize: CGFloat
    var tilt: Double
    var gone = false

    init(baseSize: CGFloat, tilt: Double) {
        self.baseSize = baseSize
        self.tilt = tilt
    }
}

/// The pond itself: layered water, shimmer, glints, koi and file tiles.
final class PondView {
    let world = CALayer()
    let water = CALayer()
    let shimmer = CALayer()
    var glints: [CALayer] = []
    var koi: [CALayer] = []
    let tiles = CALayer()
    var layers: [URL: PondTile] = [:]
    var order: [URL] = []
    var epoch = Date.distantPast
    var dark = false
    var moving = false
    var running = false
    var built = CGSize.zero
    var builtDark: Bool?
    var tileTasks: [URL: Task<(), Never>] = [:]
    var shownUnread: Set<URL> = []
    var shownDeparted: Set<URL> = []
    var shownSpread: CGFloat = 0
    var arriving: [URL] = []
    var koiPace: Float = 1
    var isRunning = false

    init() {
        world.addSublayer(water)
        world.addSublayer(shimmer)
        world.addSublayer(tiles)
    }

    /// New state from the model: which files, which unread, how loose.
    func update(files: [URL], departed: Set<URL>, unread: Set<URL>,
                looseness: Double, epoch: Date, dark: Bool, moving: Bool, running: Bool) {
        self.order = files
        self.epoch = epoch
        self.dark = dark
        self.moving = moving
        self.running = running
        shownDeparted = departed
        shownUnread = unread
    }

    /// Where a file sits on the pond: point, size, tilt.
    func spot(of url: URL) -> (point: CGPoint, size: CGFloat, tilt: Double)? {
        guard let index = order.firstIndex(of: url) else { return nil }
        let angle = Double(index) * 2.399 // golden-angle scatter
        let radius = 60.0 + 90.0 * sqrt(Double(index % 9 + 1))
        let point = CGPoint(x: 200 + radius * cos(angle), y: 160 + radius * sin(angle))
        return (point, 44 + CGFloat(index % 3) * 8, angle.truncatingRemainder(dividingBy: .pi))
    }

    func stop() {
        running = false
    }
}

/// The pond as a view: files as lily pads, koi underneath, drifting with the season.
struct FileSphere: View {
    let deck: FlightDeck
    let files: [URL]
    let departed: Set<URL>
    let unread: Set<URL>
    let looseness: Double
    let epoch: Date
    let running: Bool

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceMotion) private var animationsOff

    var body: some View {
        VStack { }
    }
}


// MARK: - PondArt

/// The pond's art library: water, caustics, koi and lotus, drawn in code and
/// kept by name. Evidence: PondArt enum (Tidy/Pond.swift pool) —
///   static keep<A>(_ name: String, _ body: () -> A) -> A   (kept + NSLock)
///   static koiFrames(look: KoiLook, dark: Bool, count: Int) -> [CGImageRef]
///     — cache key "koi" + look ("ogon"/"yamabuki", small strings at
///     0x100234838-0x100234860) + dark ("true"/"false") + count
///   private static koi(look: KoiLook, phase: Double, dark: Bool) -> CGImageRef?
///   static caustics(size: CGSize, dark: Bool, flip: Bool) -> CGImageRef?
///   private static causticTile(seed: UInt64) -> CGImageRef?
///   static water(size: CGSize, scale: CGFloat, dark: Bool) -> CGImageRef?
///   static lotus(at: CGPoint, size: CGFloat, dark: Bool, in: CGContext)
enum PondArt {
    /// The two koi in the pond, named for their kinds. Evidence: the
    /// small-string case names at 0x100234848-0x100234860.
    enum KoiLook {
        /// The golden one. ("ogon" — 4 chars, count 0xE4)
        case ogon
        /// The yellow-gold one. ("yamabuki" — 8 chars, count 0xE8)
        case yamabuki
    }

    private static var kept: [String: Any] = [:]
    private static let lock = NSLock()

    /// Keeps a drawn thing by name, so it is drawn but once.
    static func keep<A>(_ name: String, _ body: () -> A) -> A {
        lock.lock(); defer { lock.unlock() }
        if let held = kept[name] as? A { return held }
        let fresh = body()
        kept[name] = fresh
        return fresh
    }

    /// The frames of a swimming koi. Evidence: koiFrames(look:dark:count:)
    /// -> [CGImageRef] @0x100234810 — builds the key, then keeps the frames.
    static func koiFrames(look: KoiLook, dark: Bool, count: Int) -> [CGImageRef] {
        let key = "koi\(look == .ogon ? "ogon" : "yamabuki")\(dark ? "true" : "false")\(count)"
        return keep(key) {
            (0..<max(count, 1)).compactMap { i in
                koi(look: look, phase: Double(i) / Double(max(count, 1)), dark: dark)
            }
        }
    }

    /// One koi at one point of its swim: a body with a swishing tail.
    /// Evidence: the private koi(look:phase:dark:) specialisation
    /// (three outlined read-only objects — the fills, the tails, the fins).
    static func koi(look: KoiLook, phase: Double, dark: Bool) -> CGImageRef? {
        let size = CGSize(width: 64, height: 40)
        let scale: CGFloat = 2
        let width = Int(size.width * scale), height = Int(size.height * scale)
        guard let context = CGContext(data: nil, width: width, height: height,
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.scaleBy(x: scale, y: scale)
        let body = look == .ogon
            ? (dark ? CGColor(red: 0.85, green: 0.63, blue: 0.32, alpha: 1)
                    : CGColor(red: 0.87, green: 0.59, blue: 0.18, alpha: 1))
            : (dark ? CGColor(red: 0.82, green: 0.74, blue: 0.28, alpha: 1)
                    : CGColor(red: 0.88, green: 0.76, blue: 0.22, alpha: 1))
        let fin = look == .ogon
            ? CGColor(red: 0.72, green: 0.48, blue: 0.14, alpha: 0.9)
            : CGColor(red: 0.74, green: 0.62, blue: 0.12, alpha: 0.9)
        let wag = sin(phase * 2 * .pi)
        // The tail, swishing with the phase.
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: 44, y: 20))
        tail.addCurve(to: CGPoint(x: 60, y: 20 + 10 * wag),
                      control1: CGPoint(x: 50, y: 24 + 6 * wag),
                      control2: CGPoint(x: 54, y: 20 + 9 * wag))
        tail.addLine(to: CGPoint(x: 57, y: 20 + 4 * wag))
        tail.addCurve(to: CGPoint(x: 44, y: 17),
                      control1: CGPoint(x: 52, y: 18 + 6 * wag),
                      control2: CGPoint(x: 48, y: 18))
        tail.closeSubpath()
        context.setFillColor(fin)
        context.addPath(tail)
        context.fillPath()
        // The body, arcing slightly with the swim.
        let arced = CGMutablePath()
        arced.addEllipse(in: CGRect(x: 8, y: 12 - 2 * wag, width: 40, height: 16))
        context.setFillColor(body)
        context.addPath(arced)
        context.fillPath()
        // The little fins.
        context.setFillColor(fin)
        context.fillEllipse(in: CGRect(x: 18, y: 6, width: 10, height: 6))
        context.fillEllipse(in: CGRect(x: 18, y: 28, width: 10, height: 6))
        // The eye.
        context.setFillColor(CGColor(gray: 0.15, alpha: 1))
        context.fillEllipse(in: CGRect(x: 13, y: 18, width: 3.5, height: 3.5))
        return context.makeImage()
    }

    /// Caustics: the light on water, tiled and flippable.
    /// Evidence: caustics(size:dark:flip:) over causticTile(seed:).
    static func caustics(size: CGSize, dark: Bool, flip: Bool) -> CGImageRef? {
        let scale: CGFloat = 2
        guard let context = CGContext(data: nil, width: Int(size.width * scale),
                                      height: Int(size.height * scale),
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.scaleBy(x: scale, y: flip ? -scale : scale)
        if flip { context.translateBy(x: 0, y: -size.height) }
        context.setFillColor(dark ? CGColor(red: 0.10, green: 0.12, blue: 0.13, alpha: 1)
                                  : CGColor(red: 0.55, green: 0.70, blue: 0.71, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))
        let light = CGColor(red: 1.0, green: 0.99, blue: 0.92, alpha: dark ? 0.10 : 0.28)
        context.setFillColor(light)
        let step = 34.0
        var seed: UInt64 = 0x9E3779B97F4A7C15
        for row in stride(from: 0.0, to: size.height, by: step) {
            for col in stride(from: 0.0, to: size.width, by: step) {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let w = 10.0 + Double((seed >> 33) & 7) * 2.5
                let h = 4.0 + Double((seed >> 39) & 3) * 1.5
                context.fillEllipse(in: CGRect(x: col + Double((seed >> 50) & 15),
                                               y: row + Double((seed >> 57) & 7),
                                               width: CGFloat(w), height: CGFloat(h)))
            }
        }
        return context.makeImage()
    }

    /// The pond's water, kept by size and scheme.
    /// Evidence: water(size:scale:dark:) -> CGImageRef?.
    static func water(size: CGSize, scale: CGFloat, dark: Bool) -> CGImageRef? {
        let width = max(Int(size.width * scale), 1), height = max(Int(size.height * scale), 1)
        guard let context = CGContext(data: nil, width: width, height: height,
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        let colors = dark
            ? [CGColor(red: 0.07, green: 0.08, blue: 0.09, alpha: 1),
               CGColor(red: 0.04, green: 0.05, blue: 0.06, alpha: 1)]
            : [CGColor(red: 0.66, green: 0.77, blue: 0.78, alpha: 1),
               CGColor(red: 0.51, green: 0.65, blue: 0.68, alpha: 1)]
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                        colors: colors as CFArray, locations: [0, 1])
        else { return nil }
        context.drawLinearGradient(gradient, start: .zero,
                                   end: CGPoint(x: 0, y: size.height * scale),
                                   options: [])
        return context.makeImage()
    }

    /// A lotus on the water, drawn where a file rests.
    /// Evidence: lotus(at:size:dark:in:) — draws into a given context.
    static func lotus(at point: CGPoint, size: CGFloat, dark: Bool, in context: CGContext) {
        let petal = dark ? CGColor(red: 0.93, green: 0.86, blue: 0.80, alpha: 0.95)
                         : CGColor(red: 0.97, green: 0.94, blue: 0.90, alpha: 0.95)
        context.saveGState()
        context.translateBy(x: point.x, y: point.y)
        for i in 0..<6 {
            let angle = CGFloat(i) * .pi / 3
            context.saveGState()
            context.rotate(by: angle)
            let leaf = CGMutablePath()
            leaf.move(to: .zero)
            leaf.addQuadCurve(to: CGPoint(x: size, y: 0),
                              control: CGPoint(x: size * 0.5, y: size * 0.45))
            leaf.addQuadCurve(to: .zero, control: CGPoint(x: size * 0.5, y: size * -0.2))
            leaf.closeSubpath()
            context.setFillColor(petal)
            context.addPath(leaf)
            context.fillPath()
            context.restoreGState()
        }
        context.restoreGState()
    }
}
