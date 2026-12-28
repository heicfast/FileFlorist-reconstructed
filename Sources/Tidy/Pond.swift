import SwiftUI
import AppKit
import QuickLookThumbnailing
import TidyCore

// Tidy/Pond.swift — the pond: files drift as lily pads over layered CALayers.
// Evidence: __swift5_fieldmd — PondView class (world/water/shimmer/glints/koi/tiles
// CALayers, layers: [URL: PondTile], order: [URL], epoch, dark, moving, running,
// built/builtDark, tileTasks, shownUnread/shownDeparted/shownSpread, arriving,
// koiPace, isRunning); PondTile class (picture: CALayer, baseSize, tilt, gone);
// FileSphere struct (deck: FlightDeck, files, departed, unread, looseness, epoch,
// running + colorScheme/reduceMotion/animationsOff environments).
// FileSphere : NSViewRepresentable — makeNSView(context:) -> Tidy.PondView at the
// demangled symbol list; updateNSView(_:context:) feeds the model state in.
// Driven-run ground truth (52178267407 stage-13/23): the folder page shows the
// pond — drawn water, caustic shimmer, a big yamabuki koi (the "otter/capybara"
// in the VLM reads), and the files as tilted floating tiles; the water sits
// behind the lesson card, spanning the page.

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
    private var clock: Timer?

    override init(frame frameRect: CGRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        world.backgroundColor = .clear
        water.backgroundColor = .clear
        shimmer.backgroundColor = .clear
        tiles.backgroundColor = .clear
        layer = world
        world.addSublayer(water)
        world.addSublayer(shimmer)
        world.addSublayer(tiles)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func setFrameSize(_ newSize: CGSize) {
        super.setFrameSize(newSize)
        if newSize != built {
            build()
        }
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
        layoutTiles()
        if running, clock == nil {
            startClock()
        } else if !running {
            clock?.invalidate()
            clock = nil
        }
    }

    func stop() {
        running = false
        clock?.invalidate()
        clock = nil
    }

    /// Where a file sits on the pond: point, size, tilt.
    func spot(of url: URL) -> (point: CGPoint, size: CGFloat, tilt: Double)? {
        guard let index = order.firstIndex(of: url) else { return nil }
        let angle = Double(index) * 2.399 // golden-angle scatter
        let radius = 60.0 + 90.0 * sqrt(Double(index % 9 + 1))
        let point = CGPoint(x: bounds.midX + radius * cos(angle),
                            y: bounds.midY + radius * sin(angle))
        return (point, 44 + CGFloat(index % 3) * 8, angle.truncatingRemainder(dividingBy: .pi))
    }

    /// Builds the pond's furniture once per size/appearance.
    func build() {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let rect = CGRect(origin: .zero, size: bounds.size)
        world.frame = rect
        water.frame = rect
        shimmer.frame = rect
        tiles.frame = rect
        if builtDark != dark || built != bounds.size {
            // The water wash and the caustics — drawn once and cached by PondArt.
            if let drawn = PondArt.water(size: bounds.size, scale: 2, dark: dark) {
                water.contents = drawn
                water.contentsGravity = .resize
                water.opacity = 0.35
            }
            if let light = PondArt.caustics(size: bounds.size, dark: dark, flip: false) {
                shimmer.contents = light
                shimmer.contentsGravity = .resize
                shimmer.opacity = dark ? 0.5 : 0.8
            }
            built = bounds.size
            builtDark = dark
        }
        // The koi: one big yamabuki under the files, drawn frames.
        if koi.isEmpty, moving || true {
            let frames = PondArt.koiFrames(look: .yamabuki, dark: dark, count: 4)
            for frame in frames {
                let swimmer = CALayer()
                swimmer.contents = frame
                swimmer.contentsGravity = .resizeAspect
                swimmer.frame = CGRect(x: bounds.width * 0.16, y: bounds.height * 0.28,
                                       width: bounds.width * 0.34, height: bounds.height * 0.18)
                swimmer.opacity = 0.85
                world.insertSublayer(swimmer, below: tiles)
                koi.append(swimmer)
            }
            // Only the first frame shows; the clock swaps frames while running.
            for (index, layer) in koi.enumerated() {
                layer.isHidden = index != 0
            }
        }
        layoutTiles()
    }

    /// Lays the files out as floating tiles, fetching thumbnails.
    func layoutTiles() {
        for url in order {
            let frame: CGRect
            if let spot = spot(of: url) {
                frame = CGRect(x: spot.point.x - spot.size / 2,
                               y: spot.point.y - spot.size / 2,
                               width: spot.size, height: spot.size)
            } else {
                continue
            }
            let tile: PondTile
            if let held = layers[url] {
                tile = held
            } else {
                tile = PondTile(baseSize: frame.width, tilt: Double.random(in: -0.35...0.35))
                tile.picture.contentsGravity = .resizeAspect
                tile.picture.shadowColor = CGColor(red: 0, green: 0, blue: 0, alpha: 0.25)
                tile.picture.shadowOpacity = 0.7
                tile.picture.shadowRadius = 5
                tile.picture.shadowOffset = CGSize(width: 0, height: -2)
                tiles.addSublayer(tile.picture)
                layers[url] = tile
                fetchThumbnail(for: url, into: tile)
            }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            tile.picture.frame = frame
            tile.picture.transform = CATransform3DMakeRotation(
                CGFloat(tile.tilt), 0, 0, 1)
            tile.picture.opacity = shownDeparted.contains(url) ? 0 : 1
            CATransaction.commit()
        }
        // Tiles for files that left the pond fade out and drop.
        for (url, tile) in layers where !order.contains(url) {
            if !tile.gone {
                tile.gone = true
                CATransaction.begin()
                CATransaction.setAnimationDuration(0.6)
                tile.picture.opacity = 0
                CATransaction.commit()
            }
        }
    }

    /// The QuickLook thumbnail for one file, onto its tile.
    private func fetchThumbnail(for url: URL, into tile: PondTile) {
        let layer = tile.picture
        // NSWorkspace's icon stands in until the thumbnail lands.
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        layer.contents = icon.cgImage(forProposedRect: nil, context: nil, hints: nil)
        if QLThumbnailGenerator.shared == nil { return }
        let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 96, height: 96),
                                                    scale: 2, representationTypes: .thumbnail)
        QLThumbnailGenerator.shared.generateRepresentations(for: request) { representation, _, _ in
            let image = representation?.cgImage
            Task { @MainActor in
                if let image {
                    CATransaction.begin()
                    CATransaction.setAnimationDuration(0.4)
                    layer.contents = image
                    CATransaction.commit()
                }
            }
        }
    }

    /// The pond's heartbeat: the koi beats its tail and drifts.
    private func startClock() {
        var step = 0
        clock = Timer.scheduledTimer(withTimeInterval: 0.24, repeats: true) { [weak self] _ in
            guard let self, self.running else { return }
            step += 1
            if !self.koi.isEmpty {
                let frame = step % max(self.koi.count, 1)
                for (index, layer) in self.koi.enumerated() {
                    layer.isHidden = index != frame
                }
                // A slow drift around the pond's middle.
                let drift = CGFloat(step) * 0.02
                CATransaction.begin()
                CATransaction.setAnimationDuration(2.4)
                for layer in self.koi where !layer.isHidden {
                    layer.position = CGPoint(x: self.bounds.midX * (0.7 + 0.3 * cos(drift)),
                                             y: self.bounds.midY * (0.7 + 0.3 * sin(drift)))
                }
                CATransaction.commit()
            }
            // The shimmer breathes.
            self.shimmer.opacity = 0.55 + 0.25 * sin(Double(step) * 0.35)
        }
    }

    override func draw(_ dirtyRect: CGRect) { }
}

/// The pond as a view: files as lily pads, koi underneath, drifting with the season.
/// Evidence: FileSphere : NSViewRepresentable (makeNSView -> PondView,
/// updateNSView feeds state); fields deck/files/departed/unread/looseness/
/// epoch/running per the fieldmd.
struct FileSphere: View, NSViewRepresentable {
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
        let view = PondView(frame: .zero)
        update(view)
        return view
    }

    func updateNSView(_ view: PondView, context: Context) {
        update(view)
    }

    private func update(_ view: PondView) {
        view.update(files: files, departed: departed, unread: unread,
                    looseness: looseness, epoch: epoch,
                    dark: colorScheme == .dark,
                    moving: !reduceMotion && !animationsOff,
                    running: running && !reduceMotion && !animationsOff)
    }
}

/// The pond's water backdrop — the drawn wash and the caustic shimmer,
/// entering with the page (offset/scale/opacity ride the transition).
/// Evidence: PondWater (FolderView's private hash 3174B0A1…) — a plain
/// SwiftUI view over PondArt.water/caustics, wrapped in the pond ZStack's
/// first slot with frame/offset/scale/opacity/transition modifiers.
struct PondWater: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            Group {
                if let drawn = PondArt.water(size: proxy.size, scale: 2,
                                             dark: colorScheme == .dark) {
                    Image(decorative: drawn, scale: 2)
                        .resizable()
                        .opacity(0.35)
                }
                if let light = PondArt.caustics(size: proxy.size,
                                                dark: colorScheme == .dark, flip: false) {
                    Image(decorative: light, scale: 2)
                        .resizable()
                        .opacity(0.5)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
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
            // The koi's silhouette: a fat peanut body (head at the right) with
            // a beating tail at the left. Driven-run zoom: the card's badge
            // reads as a "peanut-shaped tan organic blob" at 14px — the body
            // must stay convex and fat; the old concave curve pair read as a
            // scribble at that size.
            let midY = size.height / 2
            let wag = sin((phase * 2 - 0.5) * .pi) * size.height * 0.08
            let body = CGMutablePath()
            body.move(to: CGPoint(x: size.width * 0.74, y: midY))
            body.addCurve(
                to: CGPoint(x: size.width * 0.28, y: midY),
                control1: CGPoint(x: size.width * 0.68, y: midY - size.height * 0.44),
                control2: CGPoint(x: size.width * 0.38, y: midY - size.height * 0.44))
            body.addCurve(
                to: CGPoint(x: size.width * 0.74, y: midY),
                control1: CGPoint(x: size.width * 0.38, y: midY + size.height * 0.44),
                control2: CGPoint(x: size.width * 0.68, y: midY + size.height * 0.44))
            body.closeSubpath()
            let ink = dark ? CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.85)
                           : CGColor(red: 0.12, green: 0.11, blue: 0.10, alpha: 0.8)
            context.setFillColor(ink)
            context.addPath(body)
            context.fillPath()
            // the tail, beating with the phase
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: size.width * 0.30, y: midY))
            tail.addLine(to: CGPoint(x: size.width * 0.06, y: midY - size.height * 0.30 + wag * 2))
            tail.addLine(to: CGPoint(x: size.width * 0.14, y: midY + wag * 2))
            tail.addLine(to: CGPoint(x: size.width * 0.06, y: midY + size.height * 0.30 + wag * 2))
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
