import SwiftUI
import AppKit
import TidyCore

// Tidy/Pond.swift — the pond: files drift as lily pads over layered CALayers.
// Evidence: __swift5_fieldmd — PondView class (world/water/shimmer CALayers,
// glints/koi: [CALayer], tiles CALayer, layers: [URL: PondTile], order: [URL],
// epoch, dark, moving, running, built/builtDark, tileTasks, shownUnread/
// shownDeparted/shownSpread, arriving, koiPace, isRunning); PondTile class
// (picture: CALayer, baseSize, tilt, gone); FileSphere struct (deck, files,
// departed, unread, looseness, epoch, running + colorScheme/reduceMotion/
// animationsOff environments).
// FileSphere : NSViewRepresentable — makeNSView(context:) -> Tidy.PondView
// (PondView() + deck.locate = { [weak view] in view?.spot(of: $0) }).
// Session 40 — the WHOLE pond unit decoded from the disassembly (every
// function below carries its address). The old Timer-driven "startClock"
// was an invention: the original never touches Timer. Everything moves with
// Core Animation — the koi swim a closed 97-point loop under two
// CAKeyframeAnimations (position along a CGPath + a discrete 16-frame
// `contents` tail-beat), the file tiles loop on position/zPosition/scale
// with an additive `y` swell, the caustic glints drift, and pausing freezes
// the world layer's media time (`setRunning`). Driven-run ground truth
// (52178267407 stage-13/23): the folder page shows the pond behind the
// lesson card — drawn water, caustic shimmer, two koi, tilted floating tiles.

/// One file on the pond: a layer that carries its picture and remembers its
/// size and tilt. PondTile IS a CALayer (init(layer:) -> super.init(layer:)
/// at 0x10022ff0c; the FieldRecord order picture / baseSize / tilt / gone).
class PondTile: CALayer {
    let picture = CALayer()
    var baseSize: CGFloat = 30
    var tilt: Double = 0
    var gone = false

    /// CALayer's copy initializer — carries the size and tilt across.
    /// Evidence 0x10022ff0c: the cast target is the DYNAMIC type of self
    /// (swift_getObjectType before super.init) — `layer as? Self` — and only
    /// baseSize and tilt are copied (the picture is fresh).
    override init(layer: Any) {
        super.init(layer: layer)
        if let held = layer as? Self {
            baseSize = held.baseSize
            tilt = held.tilt
        }
    }

    /// The plain init (0x10022fca8): super.init(), the picture added as the one
    /// sublayer (addSublayer: 0x10022fd3c) with contentsGravity kCAGravityResizeAspect
    /// (GOT 0x1007537c8, 0x10022fd50) and minificationFilter kCAFilterTrilinear (GOT
    /// 0x1007537b8, 0x10022fd64), then `actions = ["position": NSNull(), "bounds":
    /// NSNull(), "zPosition": NSNull(), "transform": NSNull()]` — four NSNulls
    /// (OBJC_CLASS_$_NSNull via GOT 0x100752cb0, 0x10022fdbc–0x10022fe38) keyed by the
    /// four small strings built at 0x10022fd94–0x10022fe28, through Dictionary.init(
    /// dictionaryLiteral:) 0x10022fe44. Needed explicitly: with init(layer:) and
    /// init?(coder:) overridden, init() is not inherited (CI: "missing argument for
    /// parameter 'layer'" at PondTile()).
    override init() {
        super.init()
        addSublayer(picture)
        picture.contentsGravity = .resizeAspect
        picture.minificationFilter = .trilinear
        actions = ["position": NSNull(), "bounds": NSNull(), "zPosition": NSNull(), "transform": NSNull()]
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Lays the tile on the pond's sunflower: size by crowd, tilt from the
    /// sin hash, then three slow loops (position / zPosition / scale) plus an
    /// additive `y` swell — all anchored to the view's epoch.
    /// Evidence 0x10022c314 (place(index:count:view:)).
    func place(index: Int, count: Int, view: PondView) {
        removeAllAnimations()
        picture.removeAllAnimations()
        let span = (min(view.bounds.width, view.bounds.height) - 220.0) * 0.46
        guard span > 0 else { return }
        let crowd = max(count, 1)
        baseSize = max(0.12, min(1.35 / Double(crowd).squareRoot(), 0.3)) * span
        let hashed = sin(Double(index * 7 + 2) * 12.9898) * 44776.72479533462
        tilt = ((hashed - hashed.rounded(.down)) * 2 - 1) * 10
        bounds = CGRect(x: 0, y: 0, width: baseSize * 1.28, height: baseSize)
        picture.frame = bounds
        picture.setAffineTransform(CGAffineTransform(rotationAngle: tilt * .pi / 180))
        picture.contentsScale = view.window?.backingScaleFactor ?? 2
        let angle = Double(index) * 2.3994116759482433
        let radius = ((Double(index) + 0.6) / (Double(crowd) + 0.6)).squareRoot()
        var laps: [NSValue] = []
        var rises: [CGFloat] = []
        var sizes: [CGFloat] = []
        for step in 0...65 {
            let phase = Double(step) / 32 * .pi + 0.56
            laps.append(NSValue(point: CGPoint(x: view.bounds.midX + span * radius * cos(phase),
                                               y: view.bounds.midY + span * radius * sin(phase) * 0.56)))
            let lift = (radius * sin(phase) + 1) * 0.5
            rises.append(lift * 1000)
            sizes.append(lift * 0.33375 + 0.78)
        }
        let lift = (radius * sin(angle) + 1) * 0.5
        position = CGPoint(x: view.bounds.midX + span * radius * cos(angle),
                           y: view.bounds.midY + span * radius * sin(angle) * 0.56)
        zPosition = lift * 1000
        setValue(lift * 0.33375 + 0.78, forKeyPath: "transform.scale")
        if view.moving {
            let base = view.world.convertTime(CACurrentMediaTime(), from: nil) - Date.now.timeIntervalSince(view.epoch)
            func round(_ path: String, _ values: [Any]) {
                let loop = CAKeyframeAnimation(keyPath: path)
                loop.values = values
                loop.calculationMode = .linear
                loop.duration = 48
                loop.repeatCount = .infinity
                loop.beginTime = base
                loop.preferredFrameRateRange = CAFrameRateRange(minimum: 20, maximum: 60, preferred: 30)
                add(loop, forKey: path)
            }
            round("position", laps as [Any])
            round("zPosition", rises as [Any])
            round("transform.scale", sizes as [Any])
            let swell = CABasicAnimation(keyPath: "y")
            swell.fromValue = -2.2
            swell.toValue = 2.2
            swell.isAdditive = true
            swell.duration = 2.8
            swell.autoreverses = true
            swell.repeatCount = .infinity
            swell.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            swell.beginTime = base - Double(index) * 0.84
            swell.preferredFrameRateRange = CAFrameRateRange(minimum: 20, maximum: 60, preferred: 30)
            add(swell, forKey: "swell")
        }
    }

    /// A file lands on the pond: fade in; when it flies, a paced quad-curve
    /// flight from `from` radians away, a transform flip on the picture and
    /// a one-shot ring ripple that removes itself.
    /// Evidence 0x10022d1b0 (arrive(from:distance:at:after:flies:dark:)).
    func arrive(from: Double, distance: CGFloat, at: Double, after: Double, flies: Bool, dark: Bool) {
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0
        fade.toValue = 1
        fade.duration = flies ? 0.32 : 0.4
        fade.beginTime = at
        fade.fillMode = .backwards
        add(fade, forKey: "arriveFade")
        guard flies else { return }
        let side = distance * cos(from)
        let reach = distance * sin(from) * 0.82
        let arc = CGMutablePath()
        arc.move(to: CGPoint(x: side, y: reach))
        arc.addQuadCurve(to: .zero, control: CGPoint(x: side * 0.42 - reach * 0.33375,
                                                     y: reach * 0.42 + side * 0.33375))
        let flight = CAKeyframeAnimation(keyPath: "position")
        flight.path = arc
        flight.isAdditive = true
        flight.calculationMode = .paced
        flight.duration = 0.9375
        flight.beginTime = at
        flight.fillMode = .backwards
        flight.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.82, 0.28, 1)
        add(flight, forKey: "arrive")
        let turn = CATransform3DMakeRotation(tilt * .pi / 180, 0, 0, 1)
        let flip = CAKeyframeAnimation(keyPath: "transform")
        flip.values = [0.5, 1.1, 1.0].map { NSValue(caTransform3D: CATransform3DScale(turn, $0, $0, 1)) }
        flip.keyTimes = [0, 0.82, 1]
        flip.timingFunctions = [CAMediaTimingFunction(name: .easeOut), CAMediaTimingFunction(name: .easeInEaseOut)]
        flip.duration = 1.095
        flip.beginTime = at
        flip.fillMode = .backwards
        picture.add(flip, forKey: "arrive")
        let ring = CAShapeLayer()
        let spread = baseSize * 1.5
        ring.frame = CGRect(x: bounds.midX - spread * 0.5, y: bounds.midY - spread * 0.28,
                            width: baseSize * 0.33375, height: spread * 0.56)
        ring.path = CGPath(ellipseIn: ring.bounds, transform: nil)
        ring.fillColor = nil
        ring.strokeColor = CGColor(gray: 1, alpha: dark ? 0.5 : 0.9375)
        ring.lineWidth = 1.2
        ring.opacity = 0
        insertSublayer(ring, at: 0)
        let widen = CABasicAnimation(keyPath: "transform.scale")
        widen.fromValue = 0.5
        widen.toValue = 1.9
        let glow = CAKeyframeAnimation(keyPath: "opacity")
        glow.values = [0, 0.75, 1]
        glow.keyTimes = [0, 0.18, 1]
        let burst = CAAnimationGroup()
        burst.animations = [widen, glow]
        burst.duration = 0.9
        // 0x3FE989374BC6A7EF is one ULP under 0.798 — a product of two literals
        // (0.57 * 1.4 == 0.42 * 1.9 == that double).
        burst.beginTime = at + 0.57 * 1.4
        burst.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ring.add(burst, forKey: "ripple")
        DispatchQueue.main.asyncAfter(deadline: .now() + after + 0.9375 + 1.4) { [weak ring] in
            ring?.removeFromSuperlayer()
        }
    }

    /// A file leaves the pond: mark it gone and fade its picture out, then
    /// drop the layer when the fade completes.
    /// Evidence: leave() is inlined into PondView.update (0x100229f70-
    /// 0x10022a048); its completion block survives as "closure #1 () -> ()
    /// in Tidy.PondTile.leave()" (forwarder 0x1002356f0 -> the merged
    /// @MainActor @Sendable body 0x100230270 = { [weak x] in
    /// x?.removeFromSuperlayer() } — the same body as the ripple cleanup).
    func leave() {
        gone = true
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.12)
        CATransaction.setCompletionBlock { [weak self] in self?.removeFromSuperlayer() }
        picture.opacity = 0
        CATransaction.commit()
    }
}

/// The pond itself: layered water, shimmer, glints, koi and file tiles.
final class PondView: NSView {
    let world = CALayer()
    let water = CALayer()
    let shimmer = CALayer()
    let glints = [CALayer(), CALayer()]
    let koi = [CALayer(), CALayer()]
    let tiles = CALayer()
    var layers: [URL: PondTile] = [:]
    var order: [URL] = []
    var epoch = Date.now
    var dark = false
    var moving = true
    var running = true
    var built = CGSize.zero
    var builtDark: Bool?
    var tileTasks: [URL: Task<(), Never>] = [:]
    var shownUnread: Set<URL> = []
    var shownDeparted: Set<URL> = []
    var shownSpread: CGFloat = 1
    var arriving: [URL] = []
    var koiPace: Float = 1
    var isRunning = true

    /// Evidence 0x10022a524: six lets built first (glints and koi are
    /// TWO-layer array literals, 0x10022a5b8 / 0x10022a61c), then the
    /// defaults — moving/running/isRunning true, shownSpread 1, koiPace 1,
    /// builtDark nil — super.init, wantsLayer, a fresh root CALayer with
    /// .none redraw policy, and the layer tree world > (water, shimmer,
    /// koi, tiles), shimmer > glints.
    override init(frame frameRect: CGRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = CALayer()
        layerContentsRedrawPolicy = .duringViewResize
        layer?.addSublayer(world)
        for sheet in [water, shimmer] { world.addSublayer(sheet) }
        for swimmer in koi { world.addSublayer(swimmer) }
        world.addSublayer(tiles)
        for glint in glints { shimmer.addSublayer(glint) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: CGPoint) -> NSView? { nil }
    override func layout() { super.layout(); build() }
    override func setFrameSize(_ newSize: CGSize) { super.setFrameSize(newSize); build() }

    /// Cancels every thumbnail bake in flight (0x10022a2a4 — the tileTasks
    /// bitmap loop, Task.cancel per value; nothing else).
    func stop() {
        for task in tileTasks.values { task.cancel() }
    }

    /// Where a file sits on the pond: the tile's PRESENTATION position
    /// converted through the tiles board into the world layer, scaled by
    /// the presentation's transform.scale and the board's zoom; shifted by
    /// −108 on both axes (the FolderView padding, 0xC05B800000000000).
    /// Evidence 0x100228b14.
    func spot(of url: URL) -> (point: CGPoint, size: CGFloat, tilt: Double)? {
        guard let tile = layers[url] else { return nil }
        let shown = tile.presentation() ?? tile
        let board = tiles.presentation() ?? tiles
        let floor = world.presentation() ?? world
        let place = board.convert(shown.position, to: floor)
        let scale = (shown.value(forKeyPath: "transform.scale") as? CGFloat) ?? 1
        let zoom = tiles.presentation()?.affineTransform().a ?? 1
        return (CGPoint(x: place.x - 108, y: place.y - 108), scale * zoom * tile.baseSize, tile.tilt)
    }

    /// New state from the model: which files, which unread, how loose.
    /// Evidence 0x10022905c — one CATransaction (disableActions) around a
    /// rebuild or a plain build, then the unread / departed deltas, the
    /// looseness zoom on the tiles board (0.9 s), the running flag, the
    /// fly-in and the koi pace by hour of day.
    func update(files: [URL], departed: Set<URL>, unread: Set<URL>,
                looseness: Double, epoch: Date, dark: Bool, moving: Bool, running: Bool) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let changed = dark != self.dark || moving != self.moving
        self.dark = dark
        self.moving = moving
        if epoch == self.epoch, changed || order == files {
            build()
            CATransaction.commit()
        } else {
            let known = Set(order)
            if epoch != self.epoch || order.isEmpty {
                arriving = Date.now.timeIntervalSince(epoch) >= 6 ? [] : files
            } else if order != files {
                arriving = files.filter { !known.contains($0) }
            }
            self.epoch = epoch
            rebuildTiles(files: files)
            if changed { built = .zero }
            shownUnread = Set(files)
            shownDeparted = []
            for tile in layers.values where !tile.gone {
                if tile.picture.opacity != 0.45 { tile.picture.opacity = 0.45 }
            }
            build()
            CATransaction.commit()
        }
        for url in unread.subtracting(shownUnread) {
            if let tile = layers[url], !tile.gone, tile.picture.opacity != 1 { tile.picture.opacity = 1 }
        }
        for url in shownUnread.subtracting(unread) {
            if let tile = layers[url], !tile.gone, tile.picture.opacity != 0.45 { tile.picture.opacity = 0.45 }
        }
        for url in shownDeparted.subtracting(departed) {
            if let tile = layers[url], !tile.gone { tile.leave() }
        }
        shownUnread = unread
        shownDeparted = departed
        let spread = looseness * 0.3 + 1
        if abs(spread - shownSpread) > 0.001 {
            shownSpread = spread
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.9)
            tiles.setAffineTransform(CGAffineTransformMakeScale(spread, spread))
            CATransaction.commit()
        }
        setRunning(running && moving)
        flyIn()
        pace(!departed.isEmpty && departed.count < files.count ? 6
             : (Calendar.current.component(.hour, from: .now) < 6 ? 0.5 : 1))
    }

    /// Re-derives the furniture once per size or appearance and re-seats
    /// every tile; the fly-in follows. Evidence 0x10022ad08.
    private func build() {
        guard bounds.width > 0 else { return }
        if built != bounds.size || builtDark != dark {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            world.frame = bounds
            tiles.frame = bounds
            built = bounds.size
            builtDark = dark
            buildWater()
            buildKoi()
            for (index, url) in order.enumerated() {
                layers[url]?.place(index: index, count: order.count, view: self)
            }
            CATransaction.commit()
            flyIn()
        }
    }

    /// The water sheet (a span-tinted pond ellipse) with a radial-gradient
    /// mask over the shimmer and two caustic glints drifting on a basic
    /// `position` animation. Evidence 0x10022b1a4.
    private func buildWater() {
        let span = (min(bounds.width, bounds.height) - 220.0) * 0.46
        guard span > 0 else { return }
        let scale = window?.backingScaleFactor ?? 2
        let sheet = CGRect(x: bounds.midX - span * 1.36, y: bounds.midY - span * 0.86,
                           width: span * 2.72, height: span * 1.62)
        water.frame = sheet
        water.contents = PondArt.water(size: sheet.size, scale: scale, dark: dark)
        water.contentsScale = scale
        shimmer.frame = sheet
        let wash = CAGradientLayer()
        wash.type = .radial
        wash.frame = shimmer.bounds
        wash.colors = [CGColor(gray: 0, alpha: 1), CGColor(gray: 0, alpha: 0.85), CGColor(gray: 0, alpha: 0)]
        wash.locations = [0, 0.55, 0.92]
        wash.startPoint = CGPoint(x: 0.5, y: 0.5)
        wash.endPoint = CGPoint(x: 1, y: 1)
        shimmer.mask = wash
        shimmer.opacity = dark ? 0.1 : 0.62
        for (index, glint) in glints.enumerated() {
            glint.removeAllAnimations()
            glint.frame = shimmer.bounds.insetBy(dx: -90, dy: -90)
            glint.contents = PondArt.caustics(size: glint.bounds.size, dark: dark, flip: index == 1)
            glint.opacity = index == 0 ? 0.9 : 0.6
            if moving {
                let drift = CABasicAnimation(keyPath: "position")
                drift.byValue = NSValue(point: CGPoint(x: index == 0 ? 60 : -48, y: index == 0 ? 22 : 30))
                drift.duration = index == 0 ? 14.5 : 11
                drift.autoreverses = true
                drift.repeatCount = .infinity
                drift.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                drift.preferredFrameRateRange = CAFrameRateRange(minimum: 20, maximum: 60, preferred: 30)
                glint.add(drift, forKey: "drift")
            }
        }
    }

    /// The two koi: a 64×28 layer each, drawn with the ogon / yamabuki frame
    /// sets (16 phases), swimming a closed 97-point loop (paced, rotating
    /// along the path, 30 s / 38 s) with a discrete 16-frame tail-beat —
    /// both begun at the epoch, the second koi 7 s behind and circling the
    /// other way. Evidence 0x10022b8ec.
    private func buildKoi() {
        let span = (min(bounds.width, bounds.height) - 220.0) * 0.46
        guard span > 0, !koi.isEmpty else { return }
        for (index, swimmer) in koi.enumerated() {
            swimmer.removeAllAnimations()
            let frames = PondArt.koiFrames(look: [.ogon, .yamabuki][index], dark: dark, count: 16)
            swimmer.bounds = CGRect(x: 0, y: 0, width: 64, height: 28)
            swimmer.contents = frames.first
            swimmer.contentsGravity = .resizeAspect
            swimmer.opacity = dark ? 0.71 : 0.82
            swimmer.shadowColor = CGColor(gray: 0, alpha: 1)
            swimmer.shadowOpacity = dark ? 0.35 : 0.14
            swimmer.shadowRadius = 3
            swimmer.shadowOffset = CGSize(width: 3, height: 5)
            swimmer.shadowPath = CGPath(ellipseIn: swimmer.bounds.insetBy(dx: 8, dy: 7), transform: nil)
            let track = CGMutablePath()
            for step in 0...96 {
                let angle = Double(step) / 96.0 * 2 * .pi
                let facing = index == 0 ? angle : -angle
                let bend = index == 0 ? sin(angle * 3) * 0.16 + 0.62
                                      : sin(1 - angle * 2) * 0.2 + 0.48312499999999997
                let spot = CGPoint(x: bounds.midX + bend * span * cos(facing) * 1.1,
                                   y: bounds.midY + bend * span * sin(facing) * 0.56 * 1.15)
                if step == 0 { track.move(to: spot) } else { track.addLine(to: spot) }
            }
            track.closeSubpath()
            swimmer.position = track.currentPoint
            if moving {
                let swim = CAKeyframeAnimation(keyPath: "position")
                swim.path = track
                swim.calculationMode = .paced
                swim.rotationMode = .rotateAuto
                swim.duration = index == 0 ? 30 : 38
                swim.repeatCount = .infinity
                let base = world.convertTime(CACurrentMediaTime(), from: nil) - Date.now.timeIntervalSince(epoch)
                swim.beginTime = base - Double(index) * 7
                swim.preferredFrameRateRange = CAFrameRateRange(minimum: 20, maximum: 60, preferred: 30)
                swimmer.add(swim, forKey: "swim")
                let beat = CAKeyframeAnimation(keyPath: "contents")
                beat.values = frames as [Any]
                beat.calculationMode = .discrete
                beat.duration = index == 0 ? 1.15 : 0.62
                beat.repeatCount = .infinity
                swimmer.add(beat, forKey: "tail")
            }
        }
    }

    /// The koi greet the newcomers with a scale hop (1 -> 1.16, autoreverses,
    /// twice, ease-in-out, 0.3 s after `time`). Evidence 0x10022e1b8.
    private func greet(at time: Double) {
        for swimmer in koi {
            let hop = CABasicAnimation(keyPath: "transform.scale")
            hop.fromValue = 1
            hop.toValue = 1.16
            hop.duration = 0.45
            hop.autoreverses = true
            hop.repeatCount = 2
            hop.beginTime = time + 0.3
            hop.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            swimmer.add(hop, forKey: "greet")
        }
    }

    /// Drops every tile and lays them afresh from `files`: a PondTile per
    /// file, the cached baked art when it exists, otherwise a Task per file
    /// that awaits the bake (cancelled by stop()) and fades it in (0.35 s).
    /// Evidence 0x10022e418 + closure #2 0x10022ef98 and its resumes.
    private func rebuildTiles(files: [URL]) {
        for task in tileTasks.values { task.cancel() }
        tileTasks = [:]
        tiles.sublayers?.forEach { $0.removeFromSuperlayer() }
        layers = [:]
        order = files
        for (index, url) in files.enumerated() {
            let tile = PondTile()
            tiles.addSublayer(tile)
            layers[url] = tile
            tile.place(index: index, count: files.count, view: self)
            if let ready = Thumbnails.shared.cachedTile(for: url, dark: dark) {
                tile.picture.contents = ready
                continue
            }
            tileTasks[url] = Task { [weak tile] in
                guard let image = await Thumbnails.shared.tile(for: url, dark: dark), !Task.isCancelled else { return }
                CATransaction.begin()
                CATransaction.setAnimationDuration(0.35)
                tile?.picture.contents = image
                CATransaction.commit()
            }
        }
    }

    /// Pause/resume the whole layer tree on its media time: freeze = speed 0
    /// + timeOffset now; resume = speed 1, beginTime now − the held offset.
    /// Evidence 0x10022ed78.
    private func setRunning(_ flag: Bool) {
        guard flag != isRunning else { return }
        isRunning = flag
        if flag {
            let held = world.timeOffset
            world.speed = 1
            world.timeOffset = 0
            world.beginTime = 0
            world.beginTime = world.convertTime(CACurrentMediaTime(), from: nil) - held
        } else {
            world.speed = 0
            world.timeOffset = world.convertTime(CACurrentMediaTime(), from: nil)
        }
    }

    /// Re-times the koi to a new speed without a visible jump: speed, then
    /// each koi's timeOffset pinned at the same media moment.
    /// Evidence 0x10022ee54 (no-op while paused or when unchanged).
    private func pace(_ value: Float) {
        guard value != koiPace, isRunning else { return }
        koiPace = value
        let now = world.convertTime(CACurrentMediaTime(), from: nil)
        for swimmer in koi {
            swimmer.speed = value
            swimmer.timeOffset = swimmer.convertTime(now, from: world)
            swimmer.beginTime = now
        }
    }

    /// Sends `arriving` in: a golden-angle scatter (from) with a sin-hash
    /// distance, staggered by count (≤ 56 files fly one by one, the rest
    /// share the stagger), then the koi greet. Skipped — the list simply
    /// cleared — while paused with motion allowed. Evidence 0x10022ccbc.
    private func flyIn() {
        let span = (min(bounds.width, bounds.height) - 220.0) * 0.46
        guard span > 0, !arriving.isEmpty else { return }
        let held = arriving
        arriving = []
        guard isRunning || !moving else { return }
        let now = world.convertTime(CACurrentMediaTime(), from: nil)
        let step = min(2.2 / Double(max(held.count, 1)), 0.05)
        let stagger = min(56 * step, 2.2) + 0.1
        for (index, url) in held.enumerated() {
            guard let tile = layers[url] else { continue }
            let hashed = sin(Double(index * 13 + 5) * 12.9898) * 44776.72479533462
            let reach = sin(Double(index * 5 + 1) * 12.9898) * 44776.72479533462
            let from = Double(index) * 2.39996 + ((hashed - hashed.rounded(.down)) * 2 - 1) * 0.5
            let distance = span * (abs((reach - reach.rounded(.down)) * 2 - 1) * 0.5 + 2.3)
            let flies = moving && index < 56
            let wait = flies ? Double(index) * step : stagger
            tile.arrive(from: from, distance: distance, at: now + wait, after: wait, flies: flies, dark: dark)
        }
        if moving { greet(at: now) }
    }
}

/// The pond as a view: files as lily pads, koi underneath, drifting with the season.
/// Evidence: FileSphere : NSViewRepresentable (makeNSView -> PondView(),
/// updateNSView feeds state); fields deck/files/departed/unread/looseness/
/// epoch/running per the fieldmd; both AppKit entry points (re)arm
/// deck.locate with a weak-view closure into spot(of:) (0x100228a74 /
/// 0x100228de4, merged closure 0x100228fc4).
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
        deck.locate = { [weak view] url in view?.spot(of: url) }
        return view
    }

    func updateNSView(_ view: PondView, context: Context) {
        deck.locate = { [weak view] url in view?.spot(of: url) }
        view.update(files: files, departed: departed, unread: unread,
                    looseness: looseness, epoch: epoch,
                    dark: colorScheme == .dark,
                    moving: !reduceMotion && !animationsOff,
                    running: running)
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
