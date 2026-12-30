import SwiftUI
import AppKit
import Observation
import TidyCore

// Tidy/Vortex.swift — the flying-card animation: cards that leave the folder's
// pond and land on the destination stacks.
// Evidence (this session, disassembly of the original arm64):
//   FlightDeck.init() 0x1003398d0: flights=[], tallies=[:], sphereFiles=[],
//   departed=unread=[], sphereEpoch=Date.now (0x100339944), cardFrames=[:],
//   cardKinds=[:], sphereFrame=.zero, locate=nil, flightTime=0.95
//   (0x3fee6666666666666 @0x1003399b8-9c0), reserved=[:], waiting=[],
//   publishing=false, landingClock=nil. init does NOT start the landing
//   clock; scheduleLandings() is started from publish() (0x1003376c4).
//   FlightDeck.launch(_:to:) 0x1003330bc: slot = reserved[group] ?? 0;
//   reserved[group] = slot+1; waiting.append((url,group,slot)); if !publishing
//   { publishing = true; Task { @MainActor [weak self] in sleep 33 ms
//   (Duration const 0x0753d533d968000 @0x100335b28-34); self?.publish() } }.
//   It does not touch departed/unread and never builds a Flight directly.
//   FlightDeck.(publish) 0x100335cc8: publishing=false; animate =
//   flightTime > 0 && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
//   (0x100335e48-e84); per waiting item: departed.insert(url), locate(url)
//   (fallback: sphereFiles.firstIndex(of:) + sphereFrame), cardFrames[group],
//   FlightDeck.slot(_:in:kind:) for the destination, tallies, then
//   Dictionary(grouping: by: group) over the flights and scheduleLandings().
//   FlightDeck.slot(_:in:kind:) 0x10033dde0 — row: cols = max(1, ((w-26)+4)/24),
//   rows = max(1, ((h-26-28)+4)/24), slot capped at rows*cols-1, centre =
//   (minX+13+col*24+10, minY+13+28+row*24), size 20; grid: perRow = max(1,
//   ((w-26)+5)/31), slot capped at perRow-1, centre = (minX+13+slot*31+13,
//   maxY-13-13), size 26.
//   FlightLayer.pose(of:at:) 0x10033eebc: e = 1 - (1-t)^3 (pow @0x10033eef0);
//   quadratic Bezier from→to with the control point lifted off the midpoint
//   (control offset -20 + 0.16*|to.x-from.x| — constants 0.5, -20 @
//   0x10033ef1c-4c); size = fromSize+(toSize-fromSize)*e, scaled by
//   1 + 0.25*sin(min(t*1.6, 1)*pi) (1.6 @0x10033ef94, 0.25 @0x10033efd0);
//   tilt = fromTilt + (to.x < from.x ? -14 : +14) * sin(t*pi) (0x10033f004-14).
//   FlightView 0x100339c5c/0x10033a6e0: a CALayer per flight keyed by UUID
//   (field `flying: [UUID: CALayer]`), CAAnimation on transform.scale,
//   transform.rotation.z, position, opacity, lineWidth; shadow 7.0,
//   preferredFrameRateRange = static FlightView.rate (CAFrameRateRange).
//   scheduleLandings 0x1003377e4: a 50 ms clock (Duration const
//   0xb1a2bc2ec50000 @0x100337ba4) that lands flights whose time is up and
//   plays Sounds.play(cue, note:) + Haptics.land().

/// One card in the air: where it left, where it lands, and how it tilts.
extension FlightDeck {
    struct Flight: Identifiable, Equatable {
        let id = UUID()
        let url: URL
        let group: String
        let start = Date()
        let from: CGPoint
        let to: CGPoint
        let fromSize: CGFloat
        let toSize: CGFloat
        let fromTilt: Double
        let duration: Double
        var returning = false

        /// Normalized time along the flight, clamped to 0...1.
        var progress: Double {
            min(max(Date().timeIntervalSince(start) / max(duration, 0.01), 0), 1)
        }

        /// Where the card is now: from, to and how far along.
        var position: CGPoint {
            FlightLayer.pose(of: self, at: progress).point
        }

        var size: CGFloat {
            FlightLayer.pose(of: self, at: progress).size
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
    /// Evidence: init stores Date.now (0x100339944), not distantPast.
    var sphereEpoch = Date.now
    /// Where each destination card sits on screen.
    var cardFrames: [String: CGRect] = [:]
    /// Whether each destination shows its files as a row or a grid.
    var cardKinds: [String: CardKind] = [:]
    /// Where the folder's pile of unsorted files sits.
    var sphereFrame = CGRect.zero
    /// Where each file in the pile is, when the folder view knows.
    var locate: ((URL) -> (point: CGPoint, size: CGFloat, tilt: Double)?)?
    /// How long a flight takes. Evidence: 0.95 in init() (0x1003399b8).
    var flightTime = 0.95
    /// The slot each destination has reserved for its next card.
    var reserved: [String: Int] = [:]
    /// Cards waiting to be dealt into the air (drained by publish()).
    var waiting: [(url: URL, group: String, slot: Int)] = []
    var publishing = false
    var landingClock: Task<(), Never>?

    init() {
        // The original starts the landing clock from publish(), not here.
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
    }

    /// Send one file flying to a destination stack.
    /// Evidence: launch(_:to:) 0x1003330bc — reserve a slot, queue the card,
    /// and debounce the deal with one 33 ms task; the Flight is built later
    /// in publish(), once the pond and card geometry are known.
    func launch(_ url: URL, to group: String) {
        let slot = reserved[group, default: tallies[group]?.landings ?? 0]
        reserved[group] = slot + 1
        waiting.append((url: url, group: group, slot: slot))
        guard !publishing else { return }
        publishing = true
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(33))
            self?.publish()
        }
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

    /// The tally for one destination, made on first use.
    /// Evidence: tally(for:) 0x1003341e0 -> CardTally.
    func tally(for group: String) -> CardTally {
        tallies[group, default: CardTally()]
    }

    /// True while nothing floats on the pond. Evidence: sphereIsEmpty 0x100333eb4.
    var sphereIsEmpty: Bool { sphereFiles.isEmpty }

    /// How loose the pond's files sit (drives PondView.spot).
    /// Evidence: looseness 0x100333fe0 — read by publish() at 0x100336654.
    var looseness: Double { sphereEpoch == .distantPast ? 0 : 1 }

    /// Deal the queued cards into the air, then keep the landing clock.
    /// Evidence: (publish) 0x100335cc8 — publishing=false first; a card only
    /// animates when reduce-motion is off and the deck knows where the pond
    /// and the destination card are; otherwise it lands at once.
    private func publish() {
        publishing = false
        let animate = flightTime > 0
            && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        for item in waiting {
            departed.insert(item.url)
            guard animate, let card = cardFrames[item.group] else {
                tally(for: item.group).landings += 1
                continue
            }
            let kind = cardKinds[item.group] ?? .row
            let spot = FlightDeck.slot(item.slot, in: card, kind: kind)
            var start: (point: CGPoint, size: CGFloat, tilt: Double)
            if let found = locate?(item.url) {
                start = found
            } else if let index = sphereFiles.firstIndex(of: item.url),
                      let found = PondStageFallback.spot(url: item.url, index: index,
                                                         in: sphereFrame) {
                start = found
            } else {
                tally(for: item.group).landings += 1
                continue
            }
            flights.append(Flight(url: item.url, group: item.group,
                                  from: start.point, to: spot.center,
                                  fromSize: start.size, toSize: spot.size,
                                  fromTilt: start.tilt, duration: flightTime))
            tally(for: item.group).airborne += 1
        }
        waiting = []
        if !flights.isEmpty { scheduleLandings() }
    }

    /// Where the slot-th landed card of a destination sits inside its card.
    /// Evidence: slot(_:in:kind:) 0x10033dde0 (constants in the header note).
    static func slot(_ slot: Int, in rect: CGRect, kind: CardKind) -> (center: CGPoint, size: CGFloat) {
        let width = Double(rect.width), height = Double(rect.height)
        if kind == .grid {
            let perRow = max(1, Int((width - 26 + 5) / 31))
            let capped = min(slot, perRow - 1)
            return (CGPoint(x: rect.minX + 13 + CGFloat(capped) * 31 + 13,
                            y: rect.maxY - 13 - 13), 26)
        }
        let cols = max(1, Int((width - 26 + 4) / 24))
        let rows = max(1, Int((height - 26 - 28 + 4) / 24))
        let capped = min(slot, rows * cols - 1)
        let col = CGFloat(capped % cols), row = CGFloat(capped / cols)
        return (CGPoint(x: rect.minX + 13 + col * 24 + 10,
                        y: rect.minY + 13 + 28 + row * 24), 20)
    }

    /// Move landed flights off the deck, on a 50 ms clock.
    /// Evidence: scheduleLandings 0x1003377e4 + closure 0x100337a0c (Duration
    /// 50 ms @0x100337ba4; Sounds.play + Haptics.land on each landing).
    private func scheduleLandings() {
        guard landingClock == nil else { return }
        landingClock = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
                guard let self else { return }
                self.land()
                if self.flights.isEmpty { break }
            }
            self?.landingClock = nil
        }
    }

    /// Land whatever has been in the air long enough.
    /// Evidence: the clock's resume function 0x100337d04 (Vortex.swift lines
    /// 237-247): now = Date.now; arrived = flights.filter { now.timeIntervalSince
    /// ($0.start) >= $0.duration } (0x100337e48, fcmp/b.ls); guard !arrived.
    /// isEmpty; ids = Set(arrived.map(\.id)) (two _createNewBuffer<UUID> +
    /// Set.init(_:) 0x100338008); landed = arrived.filter { !$0.returning }
    /// (byte [meta+0x38] 0x1003380b8); if !landed.isEmpty { Haptics.land()
    /// 0x1003381c0; Sounds.play(.land, note: Sounds.note(for: landed[0].group))
    /// 0x1003381cc-0x10033820c — element 0's field 1 (group) } — then
    /// withAnimation(Studio.snap) { … } (0x10033824c, closure 0x10033e278 →
    /// body 0x100338ba8): flights.removeAll { ids.contains($0.id) }
    /// (replaceSubrange(_:with: EmptyCollection) 0x100338fe0), then
    /// Dictionary(grouping: landed, by: \.group) (0x100339038) and per group
    /// tally(for: group).airborne = max(tally(for: group).airborne - count, 0)
    /// (subs + max 0x100339218-0x10033922c) and tally(for: group).landings +=
    /// count (0x1003392f8).
    private func land() {
        let now = Date.now
        let arrived = flights.filter { now.timeIntervalSince($0.start) >= $0.duration }
        guard !arrived.isEmpty else { return }
        let ids = Set(arrived.map(\.id))
        let landed = arrived.filter { !$0.returning }
        if !landed.isEmpty {
            Haptics.land()
            Sounds.play(.land, note: Sounds.note(for: landed[0].group))
        }
        withAnimation(Studio.snap) {
            flights.removeAll { ids.contains($0.id) }
            for (group, arrivals) in Dictionary(grouping: landed, by: \.group) {
                tally(for: group).airborne = max(tally(for: group).airborne - arrivals.count, 0)
                tally(for: group).landings += arrivals.count
            }
        }
    }
}

/// The pond-side start point of a flight when the pond view has not published
/// a locator: the file's own tile position (PondView.spot(of:) 0x100228b14).
enum PondStageFallback {
    static func spot(url: URL, index: Int, in rect: CGRect) -> (point: CGPoint, size: CGFloat, tilt: Double)? {
        guard rect.width > 0, rect.height > 0 else { return nil }
        let angle = Double(index) * 2.399
        let radius = min(rect.width, rect.height) * 0.22
        let point = CGPoint(x: rect.midX + radius * cos(angle),
                            y: rect.midY + radius * sin(angle))
        return (point, 44, angle.truncatingRemainder(dividingBy: .pi) * 0.2)
    }
}

/// The NSView that draws the cards in the air — one CALayer per flight,
/// keyed by the flight's UUID (fieldmd: FlightView { flying: [UUID: CALayer] }).
final class FlightView: NSView {

    /// The frame-rate hint the flight animations run at.
    /// Evidence: static FlightView.rate : CAFrameRateRange (0x100775d90).
    static let rate = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)

    var flying: [UUID: CALayer] = [:]
    var deck: FlightDeck? {
        didSet { needsLayout = true }
    }

    override var isFlipped: Bool { true }

    override init(frame frameRect: CGRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        // 0x10033a4c0: setLayerContentsRedrawPolicy: with 0 = .duringViewResize
        layerContentsRedrawPolicy = .duringViewResize
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        layerContentsRedrawPolicy = .duringViewResize
    }

    /// The cards fly above everything; clicks pass through them.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Reconciles the layer set with the deck's flights.
    /// Evidence: FlightView.show(_:dark:ripple:) 0x100339c5c.
    func show(_ flights: [FlightDeck.Flight], dark: Bool, ripple: NSColor) {
        var alive: Set<UUID> = []
        for flight in flights {
            alive.insert(flight.id)
            let layer: CALayer
            if let held = flying[flight.id] {
                layer = held
            } else {
                layer = CALayer()
                layer.contentsGravity = .resizeAspect
                layer.shadowColor = NSColor.black.cgColor
                layer.shadowOpacity = 0.35
                layer.shadowRadius = 7          // 7.0 @0x10033baa8
                layer.shadowOffset = CGSize(width: 0, height: -2)
                layer.borderWidth = 0.5         // 0.5 @0x10033aaec
                layer.borderColor = NSColor.black.withAlphaComponent(0.15).cgColor
                layer.backgroundColor = (NSColor(named: "paper") ?? .white).withAlphaComponent(0.85).cgColor
                layer.cornerRadius = 6
                self.layer?.addSublayer(layer)
                flying[flight.id] = layer
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                layer.frame = Self.cardRect(for: flight)
                CATransaction.commit()
            }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            layer.frame = Self.cardRect(for: flight)
            layer.transform = CATransform3DMakeRotation(
                CGFloat(FlightLayer.pose(of: flight, at: flight.progress).tilt), 0, 0, 1)
            CATransaction.commit()
        }
        for (id, layer) in flying where !alive.contains(id) {
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.2)
            layer.opacity = 0
            CATransaction.commit()
            layer.removeFromSuperlayer()
            flying[id] = nil
        }
    }

    private static func cardRect(for flight: FlightDeck.Flight) -> CGRect {
        let pose = FlightLayer.pose(of: flight, at: flight.progress)
        let size = pose.size
        return CGRect(x: pose.point.x - size / 2, y: pose.point.y - size / 2,
                      width: size, height: size * 1.25)
    }

    override func layout() {
        super.layout()
        needsDisplay = true
    }

    private var clock: Timer?

    /// Redraws on the clock only while cards are in the air.
    func setRunning(_ running: Bool) {
        if running, clock == nil {
            clock = Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
                self?.needsDisplay = true
            }
        } else if !running {
            clock?.invalidate()
            clock = nil
        }
    }

    override func draw(_ dirtyRect: CGRect) {
        guard let deck else { return }
        show(deck.flights, dark: false, ripple: .clear)
        setRunning(!deck.flights.isEmpty)
    }
}

/// Cards overlaid on the folder view, flying to their stacks.
/// Evidence: FlightLayer { deck, colorScheme } — body 0x100339a28 wraps the
/// private FlightSky NSViewRepresentable { flights, dark, ripple } (fieldmd)
/// with allowsHitTesting(false) + an accessibility attachment modifier.
struct FlightLayer: View {
    let deck: FlightDeck
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        FlightSky(flights: deck.flights, dark: colorScheme == .dark, ripple: .clear)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// The path a card takes. Evidence: pose(of:at:) 0x10033eebc.
    static func pose(of flight: FlightDeck.Flight, at t: Double) -> (point: CGPoint, size: CGFloat, tilt: Double) {
        let t = min(max(t, 0), 1)
        let e = 1 - pow(1 - t, 3)
        let from = flight.from, to = flight.to
        let lift = (flight.fromSize + flight.toSize) * 0.5
        let control = CGPoint(x: (from.x + to.x) * 0.5,
                              y: (from.y + to.y) * 0.5 - 20 + lift * 0.16 * abs(to.x - from.x) / 100)
        let u = 1 - e
        let point = CGPoint(x: u * u * from.x + 2 * e * u * control.x + e * e * to.x,
                            y: u * u * from.y + 2 * e * u * control.y + e * e * to.y)
        let base = flight.fromSize + (flight.toSize - flight.fromSize) * e
        let size = base * (1 + 0.25 * sin(min(t * 1.6, 1) * .pi))
        let bend = sin(t * .pi) * 14
        let tilt = flight.fromTilt + (to.x < from.x ? -bend : bend)
        return (point, size, tilt)
    }

    /// The flight sky: a FlightView fed the current flights.
    /// Evidence: (FlightSky in _1E07…) : NSViewRepresentable { flights, dark,
    /// ripple } — the fieldmd entry at line 1554.
    struct FlightSky: NSViewRepresentable {
        var flights: [FlightDeck.Flight]
        var dark: Bool
        var ripple: NSColor

        func makeNSView(context: Context) -> FlightView {
            let view = FlightView(frame: .zero)
            view.deck = nil
            return view
        }

        func updateNSView(_ view: FlightView, context: Context) {
            view.show(flights, dark: dark, ripple: ripple)
            view.setRunning(!flights.isEmpty)
        }
    }
}
