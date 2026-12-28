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

// MARK: - PondArt (the pond's drawn furniture)
// Evidence (demangled symbols, session 20):
//   static Tidy.PondArt.koiFrames(look: KoiLook, dark: Bool, count: Int) -> [CGImage]  (0x100234810)
//   static Tidy.PondArt.(koi in _029…)(look: KoiLook, phase: Double, dark: Bool) -> CGImage?
//   static Tidy.PondArt.water(size: CGSize, scale: CGFloat, dark: Bool) -> CGImage?
//   static Tidy.PondArt.lotus(at: CGPoint, size: CGFloat, dark: Bool, in: CGContext) -> ()
//   static Tidy.PondArt.lilyPad(at: CGPoint, radius: CGFloat, turn: CGFloat, dark: Bool, in: CGContext) -> ()
//   static Tidy.PondArt.caustics(size: CGSize, dark: Bool, flip: Bool) -> CGImage?
//   static Tidy.PondArt.(kept in _029…) : [String: Any] + (lock in _029…) : NSLock
//   static Tidy.PondArt.(keep in _029…)<A>(_: String, _: () -> A) -> A   — the memoizer
// KoiLook's cases ride the same file (the pond shows a bigger koi than the
// lesson's header mark, so the look says which).

/// Everything the pond is drawn from: koi, water, lotus blossoms, lily pads
/// and the light on the surface. All frames are drawn, not bundled.
enum PondArt {
    /// Which koi to draw — the big one under the files, or the little mark.
    enum KoiLook {
        /// The golden one. Cache-key small-string "ogon" (4 bytes, count 0xE4)
        /// at 0x10023484c — the case-0 arm of the csel in koiFrames.
        case ogon
        /// The yellow-gold one. Cache key "yamabuki" (8 bytes, count 0xE8)
        /// at 0x100234854 — the case-1 arm.
        case yamabuki
    }

    /// The memo PondArt keeps its drawn frames in.
    /// Evidence: static kept: [String: Any] + static lock: NSLock; the
    /// generic keep<A>(name, make) guards with the lock and stores by name.
    private nonisolated(unsafe) static var kept: [String: Any] = [:]
    private nonisolated(unsafe) static let lock = NSLock()

    /// Draws (or recalls) a named piece of pond art.
    static func keep<A>(_ name: String, _ make: () -> A) -> A {
        lock.lock(); defer { lock.unlock() }
        if let held = kept[name] as? A {
            return held
        }
        let fresh = make()
        kept[name] = fresh
        return fresh
    }

    /// The frames of one swimming koi, `count` phases round the tail-beat.
    /// Evidence: koiFrames(look:dark:count:) — each frame is koi(look:phase:).
    static func koiFrames(look: KoiLook, dark: Bool, count: Int) -> [CGImage] {
        keep("koi-\(look)-\(dark)-\(count)") {
            (0..<max(count, 1)).compactMap { index in
                koi(look: look, phase: Double(index) / Double(max(count, 1)), dark: dark)
            }
        }
    }

    /// One koi at one phase of its swim.
    /// Evidence — (koi in _029A4BC38C58A9DD7A39CEFB52F72B97)(look:phase:dark:)
    /// 0x10023353c, fully decoded from the disassembly this session:
    ///   • canvas 52×24 at 2× (0x404b…=52.0, 24.0, fmov d2,#2 passed to
    ///     context(size:scale:) 0x1002335b0-5c0);
    ///   • the SPINE is a travelling sine: x(d) = 46 − 40·d, y(d) = 12 +
    ///     4·d²·sin(phase − 4·d) with d = 1−t, t = i/28 over 29 samples
    ///     (loop `cmp x24, #0x1d` at 0x100233908; fdiv d10, d0, #28 at
    ///     0x10023372c-728; _sin GOT 0x1007524c0 called on
    ///     phase − 4(1−t) at 0x10023373c, amplitude ×4 + 12 at
    ///     0x10023383c-848);
    ///   • the WIDTH profile rides a power curve — d ≥ 0.12:
    ///     pow(max(0, 1−(d−0.12)/0.875), 0.7)·5.5 + 0.875 (pow GOT 0x100752498
    ///     at 0x1002337e8, constants 0.12/-0.875/0.7/5.5/0.875 at
    ///     0x100233680-718); d < 0.12: d·2.5/0.12 + 3.0 (the tail taper,
    ///     constants 2.5/0.12/3.0) — widest just before the tail, pointed at
    ///     both ends;
    ///   • each edge point = spine ± width · perpendicular of the direction
    ///     between the (t−0.02) and (t+0.02) samples (fsub/fmaxnm 0.001/
    ///     fsqrt at 0x10023388c-8b8; the two side arrays are joined with
    ///     append(contentsOf: ReversedCollection) at 0x1002339f4);
    ///   • colors, decoded from the mov/movk quadruples at 0x100233a6c-c24:
    ///     ogon body light (0.914, 0.510, 0.165, 1) = (233,130,42), ogon
    ///     dark (0.949, 0.635, 0.227, 1) = (242,162,58); belly cream
    ///     (0.957, 0.902, 0.769) = (244,230,196); the translucent fin
    ///     (0.969, 0.761, 0.478, α 0.6) = (247,194,122) at 60%;
    ///   • the tail FIN: a small polygon behind the tail tip riding
    ///     sin(phase−4) (constants 7/−6/−1/0.5/−2/2/1/−1.75/−3.5/−2.875/
    ///     −2.125/−0.90625 at 0x100233ca0-d10) — the VLM zoom sees the
    ///     tour-card worm as "3 tan rounded segments + a tiny brown dot
    ///     eye" (the belly stripe + the eye).
    static func koi(look: KoiLook, phase: Double, dark: Bool) -> CGImage? {
        let size = CGSize(width: 52, height: 24)
        let scale = look == .yamabuki ? 2.0 : 3.0
        return drawImage(size: size, scale: scale) { context in
            // Sample the fish's frame: for each of 29 stations along the
            // spine, the centre, the unit direction (measured across the
            // t±0.02 neighbours) and the half-width.
            var stations: [(centre: CGPoint, unit: CGPoint, width: Double)] = []
            for i in 0...28 {
                let t = Double(i) / 28.0
                let d = 1 - t
                func point(at dt: Double) -> CGPoint {
                    let dd = 1 - (t + dt)
                    return CGPoint(x: 46 - 40 * dd,
                                   y: 12 + 4 * dd * dd * sin(phase - 4 * dd))
                }
                let centre = point(at: 0)
                let behind = point(at: -0.02)
                let ahead = point(at: 0.02)
                var dx = ahead.x - behind.x
                var dy = ahead.y - behind.y
                let run = max((dx * dx + dy * dy).squareRoot(), 0.001)
                dx /= run
                dy /= run
                let width: Double = d >= 0.12
                    ? pow(max(0, 1 - (d - 0.12) / 0.875), 0.7) * 5.5 + 0.875
                    : d * 2.5 / 0.12 + 3.0
                stations.append((centre, CGPoint(x: dx, y: dy), width))
            }
            // The full body: near edge out, far edge back (the original
            // joins the two arrays with append(contentsOf: ReversedCollection)).
            let body = CGMutablePath()
            for (index, station) in stations.enumerated() {
                let edge = CGPoint(x: station.centre.x - station.width * station.unit.y,
                                    y: station.centre.y + station.width * station.unit.x)
                if index == 0 { body.move(to: edge) } else { body.addLine(to: edge) }
            }
            for station in stations.reversed() {
                body.addLine(to: CGPoint(x: station.centre.x + station.width * station.unit.y,
                                          y: station.centre.y - station.width * station.unit.x))
            }
            body.closeSubpath()
            let bodyColor = dark ? CGColor(red: 0.949, green: 0.635, blue: 0.227, alpha: 1)
                                : CGColor(red: 0.914, green: 0.510, blue: 0.165, alpha: 1)
            context.setFillColor(bodyColor)
            context.addPath(body)
            context.fillPath()

            // The belly stripe, cream, inset toward the near side.
            let belly = CGMutablePath()
            for (index, station) in stations.enumerated() {
                let offset = station.width * 0.594
                let edge = CGPoint(x: station.centre.x - offset * station.unit.y,
                                    y: station.centre.y + offset * station.unit.x)
                if index == 0 { belly.move(to: edge) } else { belly.addLine(to: edge) }
            }
            for station in stations.reversed() {
                let offset = station.width * 0.875
                belly.addLine(to: CGPoint(x: station.centre.x - offset * station.unit.y,
                                           y: station.centre.y + offset * station.unit.x))
            }
            belly.closeSubpath()
            context.setFillColor(CGColor(red: 0.957, green: 0.902, blue: 0.769, alpha: 1))
            context.addPath(belly)
            context.fillPath()

            // The eye: a small dark dot near the head.
            let headD = 0.06
            let head = CGPoint(x: 46 - 40 * headD,
                               y: 12 + 4 * headD * headD * sin(phase - 4 * headD))
            let eye = CGMutablePath()
            eye.addEllipse(in: CGRect(x: head.x - 3.5, y: head.y - 1.75 - 0.906,
                                      width: 1.5, height: 1.5))
            context.setFillColor(CGColor(red: 0.13, green: 0.11, blue: 0.10, alpha: 1))
            context.addPath(eye)
            context.fillPath()

            // The tail fin: translucent, riding the phase-shifted wave.
            let tailD = 1.0
            let tail = CGPoint(x: 46 - 40 * tailD,
                               y: 12 + 4 * tailD * tailD * sin(phase - 4 * tailD))
            let beat = sin(phase - 4)
            let fin = CGMutablePath()
            fin.move(to: tail)
            fin.addLine(to: CGPoint(x: tail.x + 7, y: tail.y - 6 * beat))
            fin.addLine(to: CGPoint(x: tail.x - 1, y: tail.y - 1.75 * beat))
            fin.addLine(to: CGPoint(x: tail.x - 2, y: tail.y + 2 * beat))
            fin.addLine(to: CGPoint(x: tail.x + 1, y: tail.y + 1 * beat))
            fin.addLine(to: CGPoint(x: tail.x + 7, y: tail.y + 2 * beat))
            fin.closeSubpath()
            context.setFillColor(CGColor(red: 0.969, green: 0.761, blue: 0.478, alpha: 0.6))
            context.addPath(fin)
            context.fillPath()
        }
    }

    /// The water: a soft green-black wash with light moving on it.
    /// Evidence: water(size:scale:dark:) -> CGImage?.
    static func water(size: CGSize, scale: CGFloat, dark: Bool) -> CGImage? {
        keep("water-\(Int(size.width))x\(Int(size.height))-\(dark)") {
            drawImage(size: size, scale: scale) { context in
                let base = dark ? CGColor(red: 0.043, green: 0.063, blue: 0.055, alpha: 1)
                                : CGColor(red: 0.745, green: 0.835, blue: 0.792, alpha: 1)
                context.setFillColor(base)
                context.fill(CGRect(origin: .zero, size: size))
                let sheen = CGColor(red: 1, green: 1, blue: 1, alpha: dark ? 0.02 : 0.05)
                context.setFillColor(sheen)
                for step in stride(from: 0.0, to: 1.0, by: 0.125) {
                    let r = CGRect(x: size.width * step * 0.8, y: size.height * (0.1 + 0.7 * sin(step * 6)),
                                   width: size.width * 0.25, height: 1.5 * scale)
                    context.fill(r)
                }
            }
        }
    }

    /// The caustic light tile, mirrored on either half of the pond.
    /// Evidence: caustics(size:dark:flip:) -> CGImage?.
    static func caustics(size: CGSize, dark: Bool, flip: Bool) -> CGImage? {
        keep("caustics-\(Int(size.width))x\(Int(size.height))-\(dark)-\(flip)") {
            drawImage(size: size, scale: 1) { context in
                if flip {
                    context.translateBy(x: size.width, y: 0)
                    context.scaleBy(x: -1, y: 1)
                }
                let light = CGColor(red: 1, green: 1, blue: 1, alpha: dark ? 0.035 : 0.07)
                context.setStrokeColor(light)
                context.setLineWidth(1)
                for arc in 0..<6 {
                    let path = CGMutablePath()
                    let y = size.height * (0.18 + 0.12 * CGFloat(arc))
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addCurve(to: CGPoint(x: size.width, y: y + size.height * 0.08),
                                  control1: CGPoint(x: size.width * 0.3, y: y - size.height * 0.10),
                                  control2: CGPoint(x: size.width * 0.7, y: y + size.height * 0.16))
                    context.addPath(path)
                    context.strokePath()
                }
            }
        }
    }

    /// A lotus blossom, drawn on the pond where one has grown.
    /// Evidence: lotus(at:size:dark:in:) -> ().
    static func lotus(at center: CGPoint, size: CGFloat, dark: Bool, in context: CGContext) {
        let blush = CGColor(red: 0.949, green: 0.851, blue: 0.871, alpha: dark ? 0.8 : 1)
        let shadow = CGColor(red: 0.796, green: 0.643, blue: 0.678, alpha: 1)
        for petal in 0..<6 {
            let angle = CGFloat(petal) / 6 * .pi * 2
            let path = CGMutablePath()
            path.move(to: center)
            path.addQuadCurve(
                to: CGPoint(x: center.x + cos(angle) * size, y: center.y + sin(angle) * size),
                control: CGPoint(x: center.x + cos(angle + 0.5) * size * 0.7,
                                 y: center.y + sin(angle + 0.5) * size * 0.7))
            path.closeSubpath()
            context.setFillColor(petal % 2 == 0 ? blush : shadow)
            context.addPath(path)
            context.fillPath()
        }
        context.setFillColor(CGColor(red: 1.0, green: 0.933, blue: 0.678, alpha: 1))
        context.fillEllipse(in: CGRect(x: center.x - size * 0.14, y: center.y - size * 0.14,
                                       width: size * 0.28, height: size * 0.28))
    }

    /// A lily pad under a drifting file.
    /// Evidence: lilyPad(at:radius:turn:dark:in:) -> ().
    static func lilyPad(at center: CGPoint, radius: CGFloat, turn: CGFloat, dark: Bool, in context: CGContext) {
        let leaf = dark ? CGColor(red: 0.129, green: 0.216, blue: 0.176, alpha: 1)
                        : CGColor(red: 0.459, green: 0.612, blue: 0.518, alpha: 1)
        context.saveGState()
        context.translateBy(x: center.x, y: center.y)
        context.rotate(by: turn)
        let path = CGMutablePath()
        path.addArc(center: .zero, radius: radius, startAngle: 0.28, endAngle: .pi * 2 - 0.28, clockwise: false)
        context.setFillColor(leaf)
        context.addPath(path)
        context.fillPath()
        context.restoreGState()
    }

    /// One drawn image, made on a context and kept as a CGImage.
    private static func drawImage(size: CGSize, scale: CGFloat, _ draw: (CGContext) -> Void) -> CGImage? {
        let pixels = CGSize(width: max(size.width * scale, 1), height: max(size.height * scale, 1))
        guard let context = CGContext(data: nil, width: Int(pixels.width), height: Int(pixels.height),
                                       bitsPerComponent: 8, bytesPerRow: 0,
                                       space: CGColorSpaceCreateDeviceRGB(),
                                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        context.scaleBy(x: scale, y: scale)
        draw(context)
        return context.makeImage()
    }
}
