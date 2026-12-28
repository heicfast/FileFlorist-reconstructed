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
/// Evidence: the original's PondView is an NSView — init(frame:),
/// init(coder:) and the setFrameSize override all appear in the symbol
/// table (029A4BC3… file hash), alongside build/buildWater/rebuildTiles(
/// files:)/setRunning/pace()/stop/greet(at:)/flyIn and the world/water/
/// koi/tiles CALayer fields.
final class PondView: NSView {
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

    /// The koi tail-beat clock (the swim animation's driver).
    private var swimTimer: Timer?
    /// Which frame each koi is showing.
    private var swimPhase = 0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = world
        world.backgroundColor = .clear
        water.backgroundColor = .clear
        shimmer.backgroundColor = .clear
        tiles.backgroundColor = .clear
        world.addSublayer(water)
        world.addSublayer(shimmer)
        world.addSublayer(tiles)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        let size = CGSize(width: newSize.width, height: newSize.height)
        if size != built {
            built = size
            build()
        }
    }

    /// The full build: water, its shimmer, the koi and the light glints.
    /// Evidence: build() + buildWater() in the symbol table; the pond's
    /// layers stack world → water → shimmer → koi → tiles so the koi swim
    /// BENEATH the floating files (stage-08: the koi glides under the
    /// bottom of the pond, its body ink-dark against the pale water).
    func build() {
        guard built.width > 8, built.height > 8 else { return }
        buildWater()
        rebuildKoi()
        rebuildTiles(files: order)
        if running { setRunning(true) }
    }

    /// The water wash and its moving light.
    func buildWater() {
        water.sublayers?.forEach { $0.removeFromSuperlayer() }
        shimmer.sublayers?.forEach { $0.removeFromSuperlayer() }
        glints.removeAll()
        let scale = window?.backingScaleFactor ?? 2
        if let surface = PondArt.water(size: built, scale: scale, dark: dark) {
            water.contents = surface
            water.contentsGravity = .resize
        }
        // The caustic light, mirrored on either half.
        let half = CGSize(width: built.width / 2, height: built.height)
        for flip in [false, true] {
            let band = CALayer()
            band.frame = CGRect(origin: .zero, size: half)
            if let light = PondArt.caustics(size: half, dark: dark, flip: flip) {
                band.contents = light
                band.contentsGravity = .resize
            }
            band.frame.origin.x = flip ? half.width : 0
            shimmer.addSublayer(band)
        }
        // A few glints on the surface.
        for index in 0..<4 {
            let glint = CALayer()
            let angle = Double(index) * 1.7
            glint.frame = CGRect(x: built.width * (0.5 + 0.32 * cos(angle)) - 10,
                                 y: built.height * (0.55 + 0.3 * sin(angle)) - 3,
                                 width: 20, height: 6)
            glint.backgroundColor = CGColor(red: 1, green: 1, blue: 1,
                                            alpha: dark ? 0.10 : 0.22)
            glint.cornerRadius = 3
            shimmer.addSublayer(glint)
            glints.append(glint)
        }
    }

    /// The koi layers, one big one small, swimming under the files.
    func rebuildKoi() {
        koi.forEach { $0.removeFromSuperlayer() }
        koi.removeAll()
        let looks: [PondArt.KoiLook] = [.yamabuki, .ogon]
        for (index, look) in looks.enumerated() {
            let fish = CALayer()
            let length: CGFloat = look == .yamabuki ? 88 : 44
            fish.frame = CGRect(x: built.width * (0.30 + 0.34 * CGFloat(index)),
                                y: built.height * 0.32,
                                width: length * 1.8, height: length)
            fish.contentsGravity = .resizeAspect
            // The koi swim between the shimmer and the tiles.
            world.addSublayer(fish)
            koi.append(fish)
        }
        swimPhase = 0
    }

    /// One beat of the koi's tail: swap frames and drift a little.
    /// Evidence: pace() -> () (koiPace: Float field) — the swim clock.
    func pace() {
        let looks: [PondArt.KoiLook] = [.yamabuki, .ogon]
        for (index, fish) in koi.enumerated() {
            guard index < looks.count else { continue }
            let frames = PondArt.koiFrames(look: looks[index], dark: dark, count: 8)
            guard !frames.isEmpty else { continue }
            fish.contents = frames[swimPhase % frames.count]
            // The drift: a slow lissajous around the pond's lower half.
            let t = Date().timeIntervalSinceReferenceDate * Double(koiPace) * 0.22
            let length: CGFloat = looks[index] == .yamabuki ? 88 : 44
            fish.position = CGPoint(x: bounds.width * (0.5 + 0.30 * sin(t + Double(index) * 2.1)),
                                    y: bounds.height * (0.42 + 0.18 * sin(t * 0.63 + Double(index))))
            fish.frame.size = CGSize(width: length * 1.8, height: length)
        }
        swimPhase += 1
    }

    /// The files as floating tiles with their thumbnails.
    /// Evidence: rebuildTiles(files:) — async (its closure carries async
    /// function metadata), so each tile's thumbnail lands when the
    /// thumbnail generator answers.
    func rebuildTiles(files: [URL]) {
        order = files
        let live = Set(files)
        for (url, tile) in layers where !live.contains(url) {
            tile.picture.removeFromSuperlayer()
            layers.removeValue(forKey: url)
        }
        for url in files {
            guard layers[url] == nil else { continue }
            guard let spot = spot(of: url) else { continue }
            let tile = PondTile(baseSize: spot.size, tilt: spot.tilt)
            tile.picture.frame = CGRect(x: spot.point.x - spot.size / 2,
                                        y: spot.point.y - spot.size / 2,
                                        width: spot.size, height: spot.size)
            tile.picture.cornerRadius = 8
            tile.picture.masksToBounds = true
            tile.picture.backgroundColor = CGColor(red: 0.98, green: 0.96, blue: 0.92, alpha: 0.96)
            tile.picture.borderColor = CGColor(red: 0.72, green: 0.66, blue: 0.55, alpha: 0.7)
            tile.picture.borderWidth = 1
            tiles.addSublayer(tile.picture)
            layers[url] = tile
            // The thumbnail, fetched async and landed on the layer.
            tileTasks[url]?.cancel()
            tileTasks[url] = Task { @MainActor in
                if let image = await Thumbnails.shared.thumbnail(for: url) {
                    guard !Task.isCancelled, let tile = layers[url] else { return }
                    tile.picture.contents = image
                }
            }
        }
    }

    /// A file lands: greet it with a ripple.
    /// Evidence: greet(at: Double) -> () — the arrival beat.
    func greet(at when: Double) {
        let ripple = CALayer()
        ripple.frame = CGRect(x: built.width / 2 - 4, y: built.height * 0.4 - 4,
                              width: 8, height: 8)
        ripple.borderColor = CGColor(red: 1, green: 1, blue: 1, alpha: 0.5)
        ripple.borderWidth = 1.5
        ripple.cornerRadius = 4
        world.addSublayer(ripple)
        CATransaction.begin()
        CATransaction.setAnimationDuration(1.6)
        CATransaction.setCompletionBlock { ripple.removeFromSuperlayer() }
        ripple.frame = CGRect(x: built.width / 2 - 36, y: built.height * 0.4 - 36,
                              width: 72, height: 72)
        ripple.borderColor = CGColor(red: 1, green: 1, blue: 1, alpha: 0)
        CATransaction.commit()
    }

    /// The files fly in after a sort.
    /// Evidence: flyIn() -> ().
    func flyIn() {
        for (url, tile) in layers {
            guard let spot = spot(of: url) else { continue }
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.7)
            tile.picture.position = CGPoint(x: spot.point.x, y: spot.point.y)
            tile.picture.opacity = 1
            CATransaction.commit()
        }
    }

    /// Starts or stops the swim clock.
    /// Evidence: setRunning(Bool) + stop().
    func setRunning(_ on: Bool) {
        running = on
        isRunning = on
        if on {
            if swimTimer == nil {
                swimTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
                    self?.pace()
                }
            }
        } else {
            swimTimer?.invalidate()
            swimTimer = nil
        }
    }

    /// New state from the model: which files, which unread, how loose.
    func update(files: [URL], departed: Set<URL>, unread: Set<URL>,
                looseness: Double, epoch: Date, dark: Bool, moving: Bool, running: Bool) {
        let darkChanged = self.dark != dark
        self.dark = dark
        self.moving = moving
        if darkChanged { buildWater(); rebuildKoi() }
        if self.order != files {
            rebuildTiles(files: files)
        }
        self.order = files
        self.epoch = epoch
        shownDeparted = departed
        shownUnread = unread
        setRunning(running && moving)
    }

    /// Where a file sits on the pond: point, size, tilt.
    /// Evidence: spot(of:) -> (point: CGPoint, size: CGFloat, tilt: Double)?
    /// — the golden-angle scatter across the pond's middle band.
    func spot(of url: URL) -> (point: CGPoint, size: CGFloat, tilt: Double)? {
        guard let index = order.firstIndex(of: url) else { return nil }
        let angle = Double(index) * 2.399 // golden-angle scatter
        let radius = 60.0 + 90.0 * sqrt(Double(index % 9 + 1))
        let point = CGPoint(x: built.width / 2 + radius * cos(angle) * 0.9,
                            y: built.height * 0.44 + radius * sin(angle) * 0.55)
        return (point, 44 + CGFloat(index % 3) * 8, angle.truncatingRemainder(dividingBy: .pi))
    }

    func stop() {
        setRunning(false)
    }
}

/// The pond as a view: files as lily pads, koi underneath, drifting with the season.
/// Evidence: FileSphere : NSViewRepresentable (makeNSView/updateNSView in the
/// symbol table, returning PondView) — mounted as the folder page's board.
struct FileSphere: NSViewRepresentable {
    let deck: FlightDeck
    let files: [URL]
    let departed: Set<URL>
    let unread: Set<URL>
    let looseness: Double
    let epoch: Date
    let running: Bool

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsOff) private var animationsOff

    func makeNSView(context: Context) -> PondView {
        PondView(frame: .zero)
    }

    func updateNSView(_ pond: PondView, context: Context) {
        let moving = !reduceMotion && !animationsOff
        pond.update(files: files, departed: departed, unread: unread,
                    looseness: looseness, epoch: epoch,
                    dark: colorScheme == .dark,
                    moving: moving,
                    running: running && moving)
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
    /// Evidence: (koi in _029…)(look:phase:dark:) -> CGImage? — a drawn
    /// fish: body, tail and fins in ink on paper, white in the dark.
    static func koi(look: KoiLook, phase: Double, dark: Bool) -> CGImage? {
        let length = look == .yamabuki ? 44.0 : 14.0
        let scale = look == .yamabuki ? 2.0 : 3.0
        let size = CGSize(width: length * 1.8, height: length)
        return drawImage(size: size, scale: scale) { context in
            let body = CGMutablePath()
            let midY = size.height / 2
            let bodyW = size.width * 0.62
            let wag = sin((phase * 2 - 0.5) * .pi) * size.height * 0.10
            body.move(to: CGPoint(x: size.width * 0.12, y: midY - size.height * 0.16))
            body.addCurve(
                to: CGPoint(x: size.width * 0.12, y: midY + size.height * 0.16),
                control1: CGPoint(x: size.width * 0.40, y: midY - size.height * 0.42),
                control2: CGPoint(x: size.width * 0.40, y: midY + size.height * 0.42))
            body.addLine(to: CGPoint(x: size.width - bodyW * 0.18, y: midY + wag))
            body.addCurve(
                to: CGPoint(x: size.width * 0.30, y: midY),
                control1: CGPoint(x: size.width * 0.72, y: midY - size.height * 0.30 + wag),
                control2: CGPoint(x: size.width * 0.52, y: midY - size.height * 0.10))
            body.closeSubpath()
            let ink = dark ? CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.85)
                           : CGColor(red: 0.12, green: 0.11, blue: 0.10, alpha: 0.8)
            context.setFillColor(ink)
            context.addPath(body)
            context.fillPath()
            // the tail, beating with the phase
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: size.width * 0.14, y: midY))
            tail.addLine(to: CGPoint(x: size.width * 0.02, y: midY - size.height * 0.28 + wag * 2))
            tail.addLine(to: CGPoint(x: size.width * 0.05, y: midY + wag * 2))
            tail.addLine(to: CGPoint(x: size.width * 0.02, y: midY + size.height * 0.28 + wag * 2))
            tail.closeSubpath()
            context.setFillColor(ink.copy(alpha: 0.65) ?? ink)
            context.addPath(tail)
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
