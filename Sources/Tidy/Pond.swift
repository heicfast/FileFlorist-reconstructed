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
    let glints: [CALayer] = []
    // OPEN ITEM (session 35): the binary's FieldRecord is `let koi: [CALayer]`
    // (flags 0x0) — the 16 swimmers are made once and never appended, so the
    // original builds them before build() runs; this lazy append still needs var.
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
    private func build() {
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
        // Evidence (buildKoi 0x10022b8ec, fully disassembled this session):
        //   • the layer count is SIXTEEN frames — the koiFrames call at
        //     0x10022bccc passes w2 = #0x10 (16), not four;
        //   • each frame layer: setBounds height 28 (fmov d3, #28 at
        //     0x10022bcdc — the 52×24 art scales into a 28pt-tall bounds),
        //     setContents, contentsGravity resizeAspect;
        //   • the layer's width = (min(bounds.w, bounds.h) − 216.0) × 0.46
        //     (the fcsel min at 0x10022b9b0, the −216.0 and ×0.46 at
        ///    0x10022b9b8-0x10022b9d8);
        //   • opacity: fcsel on the dark flag (0x10022bd7c — light and
        //     dark values differ);
        //   • the SHADOW: setShadowColor black (0x10022bd8c-d8c), the
        //     opacity fcsel'd dark/light (0x10022bdac-dcc), radius 3.0
        //     (0x10022bdd0), offset (3, 5) (0x10022bddc-bde0) — the koi
        //     floats with a soft drop shadow under the files.
        // Session 34: the frame arithmetic must follow EVERY size — the
        // layers were created once at the first setFrameSize, while the view
        // still carried a provisional size, and then kept that geometry
        // (the 10230f0 rebuilt still showed a ≈120px koi under the stones;
        // the genuine 1.0.0 still has none visible: with the 400×224 water
        // of this window size (min − 216) × 0.46 ≈ 3.7pt). The layers are
        // still built once; their frame is re-derived on every build().
        let body = min(bounds.width, bounds.height) - 216
        let width = body * 0.46
        let height = width * 24 / 52
        let koiFrame = CGRect(x: bounds.width * 0.16, y: bounds.height * 0.28,
                              width: width, height: height)
        if koi.isEmpty {
            let frames = PondArt.koiFrames(look: .yamabuki, dark: dark, count: 16)
            for frame in frames {
                let swimmer = CALayer()
                swimmer.contents = frame
                swimmer.contentsGravity = .resizeAspect
                swimmer.frame = koiFrame
                swimmer.opacity = dark ? 0.8 : 0.85
                swimmer.shadowColor = CGColor(red: 0, green: 0, blue: 0, alpha: 1)
                swimmer.shadowOpacity = dark ? 0.35 : 0.25
                swimmer.shadowRadius = 3
                swimmer.shadowOffset = CGSize(width: 3, height: 5)
                world.insertSublayer(swimmer, below: tiles)
                koi.append(swimmer)
            }
            // Only the first frame shows; the clock swaps frames while running.
            for (index, layer) in koi.enumerated() {
                layer.isHidden = index != 0
            }
        } else {
            for layer in koi {
                layer.frame = koiFrame
                layer.opacity = dark ? 0.8 : 0.85
                layer.shadowOpacity = dark ? 0.35 : 0.25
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

    /// The tile's picture: the generic icon until the baked tile lands.
    /// Evidence: rebuildTiles (0x10022e418) sets contents from
    /// Thumbnails.cachedTile (the lock / closure 0x1002dbae0 / unlock at
    /// 0x10022ea34-0x10022ea60), and its async closure #2 resumes straight
    /// into Thumbnails.tile(for:dark:) (0x10022f06c → 0x1002e29cc) — the pond
    /// never calls QuickLook itself (that is Thumbnails.thumbnail(for:),
    /// 0x1002da448). The old inline QLThumbnailGenerator code here carried
    /// `QLThumbnailGenerator.shared == nil` — "always returns false" (the
    /// macOS warning inventory, run 52505776825).
    private func fetchThumbnail(for url: URL, into tile: PondTile) {
        let layer = tile.picture
        // NSWorkspace's icon stands in until the thumbnail lands.
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        layer.contents = icon.cgImage(forProposedRect: nil, context: nil, hints: nil)
        Task {
            guard let image = await Thumbnails.shared.tile(for: url, dark: dark) else { return }
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.4)
            layer.contents = image
            CATransaction.commit()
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
            // The shimmer breathes. (CALayer.opacity is Float — the sin
            // arithmetic is Double; wrap the assignment.)
            self.shimmer.opacity = Float(0.55 + 0.25 * sin(Double(step) * 0.35))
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
    var running: Bool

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
    private static let lock = NSLock()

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
            // Palette from PondArt.koi (0x100233a78-0x100233c2c): LIGHT mode
            // fills the body CREAM (0.93, 0.875, 0.78 — 0x3FEE…/0x3FEC…/
            // 0x3FE8…, the branch at 0x100233b68 taken when the dark flag is
            // clear) with TAN discs (0.82, 0.625, 0.37 — 0x3FEA…/0x3FE4…/
            // 0x3FD7…) and PALE fins (1.0, 0.875, 0.59); the orange pair
            // (0.93, 0.625, 0.226) / (0.914, 0.5, 0.148) is the DARK-mode
            // branch (0x100233a78-afc, `cmp w8, #1`). Session 34: the light
            // body had been filled with the dark orange — the rebuilt's
            // card koi was a flat orange fish where the genuine still shows
            // a cream fish with three tan blotches.
            let bodyColor = dark ? CGColor(red: 0.914, green: 0.510, blue: 0.165, alpha: 1)
                                : CGColor(red: 0.930, green: 0.875, blue: 0.780, alpha: 1)
            context.setFillColor(bodyColor)
            context.addPath(body)
            context.fillPath()
            // The tan blotches (0x100233f24-0x100234140: two more
            // CGContextAddPath / FillEllipseInRect passes with a sin(phase)
            // wobble), clipped to the body so they read as markings.
            context.saveGState()
            context.addPath(body)
            context.clip()
            context.setFillColor(CGColor(red: 0.820, green: 0.625, blue: 0.370, alpha: 1))
            for (d, radius) in [(0.30, 5.5), (0.48, 5.0), (0.64, 4.2)] {
                let centre = CGPoint(x: 46 - 40 * d,
                                     y: 12 + 4 * d * d * sin(phase - 4 * d))
                let wobble = 0.6 * sin(phase * 2 + d * 9)
                context.fillEllipse(in: CGRect(x: centre.x - radius + wobble,
                                               y: centre.y - radius * 0.85,
                                               width: radius * 2, height: radius * 1.7))
            }
            context.restoreGState()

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
            context.setFillColor(CGColor(red: 1.0, green: 0.875, blue: 0.590, alpha: dark ? 1 : 0.55))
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

    /// The caustic light, the original's drawn interference net.
    /// Evidence — causticTile(seed:) 0x100232c34, constants fully decoded
    /// this session: the RNG is PCG (state × 0x5851F42D4C957F2D +
    /// 0x14057B7EF767814F, the madd chain at 0x100232c84-0x100232cd4),
    /// seeded with 18 draws (w24 = 0x12), each mapped to [0,1) via
    /// (state >> 11) × 2⁻⁵³ (ushr #11 + the 0x3CA0… scale at
    /// 0x100232ce0-f4); the field sums three sine families at 10π
    /// (31.41592653589793 @ 0x100232d84), 2π (6.283185307179586 @
    /// 0x100232d98) and 8π (25.132741228718345 @ 0x100232dc0) with
    /// amplitude 0.045 (0x100232dd4) and skew −0.026 (0x100232de8),
    /// thresholded at 2.203 (0x100232df8); the tile is 224×224 (224.0 @
    /// 0x100232d70; 255/256 channel constants @ 0x100232e04-e10; the
    /// 150.0 @ 0x100233228 rides the cluster). The caustics(size:dark:
    /// flip:) wrapper (0x100233334) draws the net across the whole pond
    /// and mirrors it when flip.
    static func caustics(size: CGSize, dark: Bool, flip: Bool) -> CGImage? {
        keep("caustics-\(Int(size.width))x\(Int(size.height))-\(dark)-\(flip)") {
            drawImage(size: size, scale: 1) { context in
                if flip {
                    context.translateBy(x: size.width, y: 0)
                    context.scaleBy(x: -1, y: 1)
                }
                // The seeded PCG draws (fixed seed — the pond's caustics
                // never shimmer between rebuilds).
                var state: UInt64 = 0x9E3779B97F4A7C15
                let draws: [Double] = (0..<18).map { _ in
                    state = state &* 0x5851F42D4C957F2D &+ 0x14057B7EF767814F
                    return Double(state >> 11) * 1.1102230246251565e-16
                }
                let light = CGColor(red: 1, green: 1, blue: 1, alpha: dark ? 0.045 : 0.09)
                context.setStrokeColor(light)
                context.setLineWidth(1)
                // The interference field: three π-multiple sine sums whose
                // parameters come from the draws, swept across the pond and
                // stroked where the waves reinforce past the threshold.
                for arc in 0..<6 {
                    let a = draws[arc], b = draws[arc + 6], c = draws[arc + 12]
                    let f = [31.41592653589793, 6.283185307179586, 25.132741228718345][arc % 3]
                    let path = CGMutablePath()
                    let y0 = size.height * (0.18 + 0.12 * CGFloat(arc))
                    path.move(to: CGPoint(x: 0, y: y0))
                    var x = 0.0
                    while x <= Double(size.width) {
                        let t = x / Double(size.width)
                        let y = y0 + size.height * CGFloat(
                            0.045 * sin(f * t + a * 6.283185307179586)
                            + 0.045 * sin(f * t * 0.5 + b * 6.283185307179586)
                            - 0.026 * t + c * 0.02)
                        path.addLine(to: CGPoint(x: x, y: y))
                        x += 4
                    }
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
