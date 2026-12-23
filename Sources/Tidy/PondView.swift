// Tidy/PondView.swift — reconstructed from demangled symbol evidence
// Evidence: func spot(of:) -> (point, size, tilt)?, update(files:departed:unread:looseness:epoch:dark:moving:running:), stop()
import SwiftUI
import TidyCore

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
