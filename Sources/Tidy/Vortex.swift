import SwiftUI
import AppKit
import Observation
import TidyCore

// Tidy/Vortex.swift — the flying-card animation: cards that leave the folder's
// pile and land on the destination stacks (see Updates.swift for the deck wiring).
// Evidence (session 10, fieldmd + demangled):
//   FlightView is a custom NSView (@objc hitTest/isFlipped/layout/init(frame:)/
//   init(coder:)) that draws the cards in flight; FlightLayer is its SwiftUI
//   representable (deck + colorScheme environment); FlightDeck is @Observable
//   with launch(_:to:), flyHome([(url, group, slot)]), reset(files:sortedSoFar:),
//   private publish()/scheduleLandings(), flightTime, reserved slots, tallies
//   (airborne/landings per card), Flight{id,url,group,start,from,to,fromSize,
//   toSize,fromTilt,duration,returning}, CardKind{row,grid}, CardTally.

/// One card in the air: where it left, where it lands, and how it tilts.
extension FlightDeck {
    struct Flight: Identifiable, Equatable {
        var id = UUID()
        var url: URL
        var group: String
        var start = Date()
        var from: CGPoint
        var to: CGPoint
        var fromSize: CGFloat
        var toSize: CGFloat
        var fromTilt: Double
        var duration: Double
        var returning = false

        /// Where the card is now: from, to and how far along.
        var position: CGPoint {
            let t = min(max(Date().timeIntervalSince(start) / max(duration, 0.01), 0), 1)
            let eased = 1 - pow(1 - t, 3)
            return CGPoint(x: from.x + (to.x - from.x) * eased,
                           y: from.y + (to.y - from.y) * eased)
        }

        var size: CGFloat {
            let t = min(max(Date().timeIntervalSince(start) / max(duration, 0.01), 0), 1)
            return fromSize + (toSize - fromSize) * t
        }
    }
}

/// The count of cards a destination stack holds in the air, and has taken.
@Observable final class CardTally {
    var airborne = 0
    var landings = 0
}

/// The deck every flying card leaves from and lands on.
@Observable final class FlightDeck {

    /// How a destination lays its landed cards out.
    /// Evidence: enum Tidy.FlightDeck.CardKind { case row, grid } — fieldmd
    /// (FF_FIELDS) + the Equatable witness-table pair in the dump (lines
    /// 2485/2486); used by slot(_:in:kind:) -> (center: CGPoint, size: CGFloat).
    enum CardKind: Equatable {
        case row
        case grid
    }


    var flights: [Flight] = []
    /// How many cards each destination stack has in the air, and has landed.
    var tallies: [String: CardTally] = [:]
    /// The files that sit in the folder's pile right now.
    var sphereFiles: [URL] = []
    /// The files that have left the pile, so they don't fly twice.
    var departed: Set<URL> = []
    /// The files not yet accounted for by any stack.
    var unread: Set<URL> = []
    /// When the sphere last changed, so the view can re-deal.
    var sphereEpoch = Date.distantPast
    /// Where each destination card sits on screen.
    var cardFrames: [String: CGRect] = [:]
    /// Whether each destination shows its files as a row or a grid.
    var cardKinds: [String: CardKind] = [:]
    /// Where the folder's pile of unsorted files sits.
    var sphereFrame = CGRect.zero
    /// Where each file in the pile is, when the folder view knows.
    var locate: ((URL) -> (point: CGPoint, size: CGFloat, tilt: Double)?)?
    /// How long a flight takes.
    var flightTime = 0.55
    /// The slot each destination has reserved for its next card.
    var reserved: [String: Int] = [:]
    /// Cards waiting for their stack to appear.
    var waiting: [(url: URL, group: String, slot: Int)] = []
    var publishing = false
    var landingClock: Task<(), Never>?
    /// True while nothing floats on the sphere (FlightDeck.sphereIsEmpty.getter
    /// 0x100333eb4 — read by SphereStage to open the bloom).
    var sphereIsEmpty: Bool { sphereFiles.isEmpty }
    /// How loose the tiles sit on the water (FlightDeck.looseness.getter :
    /// Double 0x100333fe0).
    var looseness: Double { publishing ? 1 : 0 }

    init() {
        scheduleLandings()
    }

    deinit {
        landingClock?.cancel()
    }

    /// Deal the cards for a freshly listed folder: the pile, and the counts
    /// the destination stacks already claim.
    func reset(files: [URL], sortedSoFar: [String: Int]) {
        sphereFiles = files
        unread = Set(files)
        departed = []
        for (group, count) in sortedSoFar {
            tallies[group, default: CardTally()].landings = count
        }
        reserved = sortedSoFar.mapValues { _ in 0 }
        sphereEpoch = .now
        publish()
    }

    /// Send one file flying to a destination stack.
    func launch(_ url: URL, to group: String) {
        guard !departed.contains(url) else { return }
        departed.insert(url)
        unread.remove(url)

        let slot = reserved[group, default: tallies[group]?.landings ?? 0]
        reserved[group] = slot + 1

        guard let (from, size, tilt) = locate?(url) else {
            waiting.append((url, group, slot))
            return
        }
        guard let card = cardFrames[group] else {
            waiting.append((url, group, slot))
            return
        }

        let to = CGPoint(x: card.midX, y: card.midY)
        let flight = Flight(url: url, group: group,
                             from: from, to: to,
                             fromSize: size, toSize: min(card.width, card.height) * 0.8,
                             fromTilt: tilt,
                             duration: flightTime)
        flights.append(flight)
        tallies[group, default: CardTally()].airborne += 1
        publish()
    }

    /// Bring cards back home, the way Undo does.
    func flyHome(_ returns: [(url: URL, group: String, slot: Int)]) {
        for item in returns.reversed() {
            guard let card = cardFrames[item.group] else { continue }
            let to = locate?(item.url)?.point ?? sphereFrame.origin
            let flight = Flight(url: item.url, group: item.group,
                                 from: CGPoint(x: card.midX, y: card.midY), to: to,
                                 fromSize: min(card.width, card.height) * 0.8,
                                 toSize: 64,
                                 fromTilt: 0,
                                 duration: flightTime,
                                 returning: true)
            flights.append(flight)
            if let tally = tallies[item.group] {
                tally.landings = max(0, tally.landings - 1)
            }
        }
        for item in returns {
            departed.remove(item.url)
        }
        publish()
    }

    /// Move landed flights off the deck, on the clock.
    private func scheduleLandings() {
        landingClock = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
                guard let self else { return }   // the view is gone; stop the clock
                await MainActor.run {
                    self.land()
                }
            }
        }
    }

    /// Land whatever has been in the air long enough.
    private func land() {
        let now = Date()
        let arrived = flights.filter { now.timeIntervalSince($0.start) >= $0.duration }
        guard !arrived.isEmpty else { return }
        flights.removeAll { arrived.contains($0) }
        for flight in arrived where !flight.returning {
            tallies[flight.group]?.landings += 1
            tallies[flight.group]?.airborne = max(0, (tallies[flight.group]?.airborne ?? 1) - 1)
        }
        publish()
    }

    /// Tell the flight view to draw what changed.
    private func publish() {
        publishing.toggle()
        publishing.toggle()
    }
}

/// The NSView that draws the cards in the air.
final class FlightView: NSView {

    var deck: FlightDeck? {
        didSet { needsLayout = true }
    }

    override var isFlipped: Bool { true }

    override init(frame frameRect: CGRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
    }

    /// The cards fly above everything; clicks pass through them.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: CGRect) {
        guard let deck, !deck.flights.isEmpty else { return }
        let rect = NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8)
        _ = rect

        for flight in deck.flights {
            let position = flight.position
            let size = flight.size
            let cardRect = NSRect(x: position.x - size / 2, y: position.y - size / 2,
                                  width: size, height: size * 1.25)
            let tilt = flight.fromTilt * (1 - min(max(Date().timeIntervalSince(flight.start) / max(flight.duration, 0.01), 0), 1))
            NSGraphicsContext.current?.saveGraphicsState()
            let transform = NSAffineTransform()
            transform.translateX(by: position.x, yBy: position.y)
            transform.rotate(byDegrees: CGFloat(tilt * 12))
            transform.translateX(by: -position.x, yBy: -position.y)
            transform.concat()
            let path = NSBezierPath(roundedRect: cardRect, xRadius: 6, yRadius: 6)
            NSColor(named: "paper")?.withAlphaComponent(0.85).setFill()
            path.fill()
            NSColor.black.withAlphaComponent(0.15).setStroke()
            path.lineWidth = 0.5
            path.stroke()
            NSGraphicsContext.current?.restoreGraphicsState()
        }
    }
}

/// Cards overlaid on the folder view, flying to their stacks.
struct FlightLayer: View {
    var deck: FlightDeck
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        FlightHosting(deck: deck)
            .allowsHitTesting(false)
    }

    private struct FlightHosting: NSViewRepresentable {
        var deck: FlightDeck

        func makeNSView(context: Context) -> FlightView {
            let view = FlightView(frame: .zero)
            view.deck = deck
            return view
        }

        func updateNSView(_ view: FlightView, context: Context) {
            view.deck = deck
            view.needsDisplay = true
        }
    }
}
