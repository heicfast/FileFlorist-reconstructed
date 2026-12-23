import SwiftUI
import TidyCore

// Tidy/FolderView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/Pond.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/PondView.swift — reconstructed from demangled symbol evidence
// Evidence: func spot(of:) -> (point, size, tilt)?, update(files:departed:unread:looseness:epoch:dark:moving:running:), stop()

/// The pond: files drift as lily pads. Canvas drawing per frame.
struct PondView: NSViewRepresentable {
    var files: [URL]
    var departed: Set<URL>
    var unread: Set<URL>
    var looseness: Double
    var epoch: Date
    var dark: Bool
    var moving: Bool
    var running: Bool

    func makeNSView(context: Context) -> QLPreviewView {
        QLPreviewView(frame: .zero, style: .normal)
    }

    func updateNSView(_ nsView: QLPreviewView, context: Context) {
        // Pond updates arrive through update(files:...)
    }

    /// Where a file sits on the pond: point, size, tilt.
    func spot(of url: URL) -> (point: CGPoint, size: CGFloat, tilt: Double)? {
        guard let index = files.firstIndex(of: url) else { return nil }
        let angle = Double(index) * 2.399 // golden-angle scatter
        let radius = 60.0 + 90.0 * sqrt(Double(index % 9 + 1))
        let point = CGPoint(x: 200 + radius * cos(angle), y: 160 + radius * sin(angle))
        return (point, 44 + CGFloat(index % 3) * 8, angle.truncatingRemainder(dividingBy: .pi))
    }

    func stop() {
        running = false
    }

    mutating func update(files newFiles: [URL], departed: Set<URL>, unread: Set<URL>, looseness: Double, epoch: Date, dark: Bool, moving: Bool, running: Bool) {
        files = newFiles
        self.departed = departed
        self.unread = unread
        self.looseness = looseness
        self.epoch = epoch
        self.dark = dark
        self.moving = moving
        self.running = running
    }
}

struct PondTile: View {
    var picture: CALayer
    var baseSize: String
    var tilt: Double
    var gone: Bool
    init(picture: CALayer, baseSize: String, tilt: Double, gone: Bool) {
        picture = picture
        baseSize = baseSize
        tilt = tilt
        gone = gone
    }
    var body: some View {
        VStack { }
    }
}

struct FileSphere: View {
    let deck: ntationAD0G0VvgTW
    let files: String
    let departed: String
    let unread: String
    let looseness: Double
    let epoch: String
    let running: Bool
    init(deck: ntationAD0G0VvgTW, files: String, departed: String, unread: String, looseness: Double, epoch: String, running: Bool) {
        deck = deck
        files = files
        departed = departed
        unread = unread
        looseness = looseness
        epoch = epoch
        running = running
    }
    var body: some View {
        VStack { }
    }
}

struct Flight: View {
    let id: UUID
    let url: URL
    let group: String
    let start: String
    let from: CGPoint
    let to: CGPoint
    let fromSize: String
    let toSize: String
    let fromTilt: Double
    let duration: Double
    let returning: Bool
    init(id: UUID, url: URL, group: String, start: String, from: CGPoint, to: CGPoint, fromSize: String, toSize: String, fromTilt: Double, duration: Double, returning: Bool) {
        id = id
        url = url
        group = group
        start = start
        from = from
        to = to
        fromSize = fromSize
        toSize = toSize
        fromTilt = fromTilt
        duration = duration
        returning = returning
    }
    var body: some View {
        VStack { }
    }
}

struct PondFace: View {
    let snapshot: WidgetSnapshot
    let wide: Bool
    init(snapshot: WidgetSnapshot, wide: Bool) {
        snapshot = snapshot
        wide = wide
    }
    var body: some View {
        VStack { }
    }
}
