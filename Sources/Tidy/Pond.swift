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
