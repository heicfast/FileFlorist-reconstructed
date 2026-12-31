import SwiftUI
import AppKit
import Observation
import QuickLookThumbnailing
import UniformTypeIdentifiers
import TidyCore

// Tidy/Island.swift — the Dynamic-Island-style notch window that reports sorting.
// Evidence: __swift5_fieldmd (Island class with 20 @Observable fields; IslandItem
// struct with 9 fields; Island.Stage enum; Island.Geometry struct) + demangled
// symbols: init(), show([(entry: HistoryEntry, category: FileCategory)]),
// showNote(String, String), showSample(), showInFinder(), markSeen(), undo(),
// working(on: Int), dismiss().

/// One thing the island can say: a sorted batch, or a note.
struct IslandItem: Identifiable, Equatable {
    let id = UUID()
    var oldName: String
    var newName: String
    var folder: String?
    var category: FileCategory
    var others: Int
    var headline: String?
    var entries: [HistoryEntry]
    var recalled = false
}

@Observable
final class Island {

    /// The one island the app shows (the notch panel is a singleton window).
    static let shared = Island()

    enum Stage: Equatable {
        case hidden
        case working
        case open
    }

    struct Geometry: Equatable {
        var notchWidth = 0.0
        var notchHeight = 0.0
        var hasNotch = false
        var capsule = false
        var top = 0.0
    }

    // Observable state (fieldmd storage fields)
    var item: IslandItem?
    var stage: Stage = .hidden
    var tall = false
    var speaking = false
    var geometry = Geometry()
    var workingOn = 0
    var hovering = false
    private var queue: [IslandItem] = []
    private var dismissed = false
    private(set) var unseen: [IslandItem] = []
    var glowing = false
    // fileprivate: ThumbnailStack (same file, L815-827) flips it on a tap.
    fileprivate var lookedAt = false
    @ObservationIgnored private var glowMonitors: [Any] = []
    @ObservationIgnored private var glowWatch: Task<(), Never>?
    @ObservationIgnored private var panel: NSPanel?
    @ObservationIgnored private var presenting = false
    @ObservationIgnored private var monitors: [Any] = []

    init() {}

    /// Show a batch of sorted entries.
    /// Evidence: show 0x1001a6424 builds the IslandItem (IslandItemVMa +
    /// HistoryEntry array copies) and hands it to the queue, then the
    /// async closure (0x1001a8cc4, `show(…)`'s yyYacfU_) runs the
    /// presentation — presentNext (0x1001a8dbc) walks the queue.
    func show(_ pairs: [(entry: HistoryEntry, category: FileCategory)]) {
        guard let first = pairs.first else { return }
        // Evidence (show 0x1001a6424): oldName/newName are the first pair's
        // from/to lastPathComponent (0x1001a660c / 0x1001a661c); the folder is
        // nil when the file stayed in its folder (the URL == at 0x1001a6650,
        // the tag-0 store at 0x1001a6678), else the new parent's name
        // (0x1001a669c) — no chip for a rename in place.
        let moved = first.entry.to.deletingLastPathComponent() != first.entry.from.deletingLastPathComponent()
        let item = IslandItem(
            oldName: first.entry.from.lastPathComponent,
            newName: first.entry.to.lastPathComponent,
            folder: moved ? first.entry.to.deletingLastPathComponent().lastPathComponent : nil,
            category: first.category,
            others: pairs.count - 1,
            headline: nil,
            entries: pairs.map(\.entry))
        queue.append(item)
        unseen.append(item)
        Task { await presentNext() }
    }

    /// A note: title + body (licence, tips, alerts).
    /// Evidence: showNote 0x1001a6edc — same queue + presentNext flow
    /// (its own async closure 0x1001abf10).
    func showNote(_ title: String, _ body: String) {
        let item = IslandItem(oldName: "", newName: title, folder: nil,
                              category: .other, others: 0,
                              headline: title, entries: [])
        queue.append(item)
        Task { await presentNext() }
    }

    /// The demo content used in the welcome tour.
    /// Evidence: showSample 0x1001abfd8 — the sample item, presented the
    /// same way.
    func showSample() {
        queue.append(IslandItem(oldName: "invoice (3).pdf",
                                newName: "Invoice 2026-03-01.pdf",
                                folder: "Documents",
                                category: .document,
                                others: 2,
                                headline: nil,
                                entries: []))
        Task { await presentNext() }
    }

    /// Reveal the sorted files in Finder.
    func showInFinder() {
        guard let item, let first = item.entries.first else { return }
        NSApp.activate(ignoringOtherApps: true)
        _ = NSWorkspace.shared.selectFile(first.to.path,
                                      inFileViewerRootedAtPath: first.to.deletingLastPathComponent().path)
    }

    /// User has read the island; record it.
    func markSeen() {
        unseen.removeAll()
        lookedAt = true
    }

    /// 0x1001bd250: with File Florist as the default viewer the files are
    /// handed to Finder itself (`openURLs:withApplicationAtURL:configuration:
    /// completionHandler:` on a fresh configuration, the app bundle behind
    /// "/System/Library/CoreServices/Finder.app"); otherwise Finder is
    /// activated on them. Finder is first yielded to by bundle id.
    static func revealInFinder(_ urls: [URL]) {
        // The selector the original sends (objc_msgSend$yieldActivationToApplicationWithBundleIdentifier:);
        // sent by name, since the SDK's Swift spelling of the class method moved between versions.
        #if canImport(Darwin)
        _ = NSRunningApplication.perform(NSSelectorFromString("yieldActivationToApplicationWithBundleIdentifier:"),
                                         with: "com.apple.finder")
        #endif
        if FileViewer.isFileFlorist {
            NSWorkspace.shared.open(urls,
                                   withApplicationAt: URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app").deletingLastPathComponent(),
                                   configuration: NSWorkspace.OpenConfiguration(),
                                   completionHandler: nil)
        } else {
            NSWorkspace.shared.activateFileViewerSelecting(urls)
        }
    }

    /// Undo the last batch.
    func undo() {
        _ = queue.popLast()
        if queue.isEmpty { stage = .hidden }
    }

    /// Report busy state: how many files are being worked on.
    func working(on count: Int) {
        workingOn = count
        stage = count > 0 ? .working : (queue.isEmpty ? .hidden : .open)
    }

    /// Whether anything unread waits at the notch (drives the glow).
    var hasUnseenUpdates: Bool { !unseen.isEmpty }

    /// Close the island.
    func dismiss() {
        queue.removeAll()
        unseen.removeAll()
        stage = .hidden
    }

    // MARK: - the panel (preparePanel 0x1001ac2c4, fully disassembled)

    /// Makes the notch's borderless panel, once, and keeps its geometry in
    /// step with the screen.
    ///
    /// Evidence (preparePanel 0x1001ac2c4):
    ///   • reads NSEvent.mouseLocation (0x1001ac330) and NSScreen.screens
    ///     (0x1001ac350) to find the pointer's screen; Island.fullScreenApp
    ///     (on:) 0x1001ac558 guards the full-screen case.
    ///   • measures via TidyCore.ScreenTop.measure(screenWidth:safeTop:
    ///     left:right:menuBar:) (0x1001ac648) — safeAreaInsets
    ///     (0x1001ac584) and NSScreen.frame feed it — and writes the
    ///     result into island.geometry (setter 0x1001ac734).
    ///   • the panel: contentRect 760 × 224 (0x4087c00000000000 and
    ///     0x406cc00000000000 at 0x1001ac7c0-0x1001ac7d4), styleMask 0x80
    ///     (borderless), backing 2 (buffered), defer false
    ///     (initWithContentRect:… 0x1001ac848).
    ///   • isOpaque false (0x1001ac85c), backgroundColor clearColor
    ///     (0x1001ac86c-0x1001ac884), hasShadow false (0x1001ac898),
    ///     ignoresMouseEvents true (w2=#1 at 0x1001ac8a4 — the ISLAND view
    ///     itself only takes events once open), isReleasedWhenClosed false
    ///     (0x1001ac8b0), level 26 (0x1001ac8b8 — just above
    ///     NSStatusWindowLevel 25, the notch band), collectionBehavior
    ///     0x151 (canJoinAllSpaces + fullScreenAuxiliary + ignoress at
    ///     0x1001ac8c4), sharingType none (0x1001ac8d4).
    ///   • an NSAppearance named at 0x1001ac8f4 (the dark notch look) and
    ///     setAppearance (0x1001ac90c).
    ///   • the content view: NSHostingView(rootView: IslandView(island:))
    ///     — the type instantiation at 0x1001ac968-0x1001ac978 then
    ///     setContentView (0x1001ac998).
    ///   • the panel is stored via the private panel setter (0x1001ac9c0);
    ///     the return is `!existed` (bic of 1 with the had-panel bit).
    /// The driven run's AX evidence: the original app carries an UNTITLED
    /// second window (the panel) that shows the sorted batch at the pond
    /// stop — ours had no panel at all.
    @discardableResult
    private func preparePanel() -> Bool {
        if let panel {
            // The existing panel just moves with the screen's geometry.
            if let screen = targetScreen {
                let frame = screen.frame
                let width = min(760, frame.width)
                panel.setFrame(NSRect(x: frame.midX - width / 2,
                                       y: frame.maxY - 224,
                                       width: width, height: 224), display: false)
                measureGeometry(on: screen)
            }
            return false
        }
        guard let screen = targetScreen else { return false }
        measureGeometry(on: screen)
        let frame = screen.frame
        // 760 x 224 (0x4087c00000000000 / 0x406cc00000000000 at 0x1001ac7c0-0x1001ac830;
        // the original's panel sits at [132,0,760,230] on the 1024-wide runner).
        let panel = NSPanel(contentRect: NSRect(x: frame.midX - 380,
                                                y: frame.maxY - 224,
                                                width: 760, height: 224),
                            styleMask: [.borderless],
                            backing: .buffered,
                            defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.level = NSWindow.Level(rawValue: 26)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.sharingType = .none
        panel.appearance = NSAppearance(named: .vibrantDark)
        // The panel keeps its fixed frame: AppKit must not derive constraints
        // from the SwiftUI root's intrinsic size. CI 52842042447 (a52b361) died
        // the moment this panel first appeared with "NSWindow has reached its
        // updateConstraints limit" (NSWindow._postWindowNeedsUpdateConstraints →
        // _crashOnException, 21:41:33) — the hosting view asked for a
        // constraint update every layout pass.
        let hosting = NSHostingView(rootView: IslandView(island: self))
        hosting.sizingOptions = []
        // The SwiftUI view sits inside a plain container, pinned to the panel's
        // full 760 x 224: as the contentView itself it kept re-measuring the
        // panel (run 52848335089 showed the 224-tall panel as [132,0,760,53])
        // and its "updateWindowContentSizeExtrema" pass could feed itself —
        // "NSWindow has reached its updateConstraints limit" about twenty
        // seconds after a sort (runs 52842042447, 52848335089, 52852661411).
        // The original's panel stays [132,0,760,230] from the pond stop to the
        // end of its run, empty or not.
        let container = NSView(frame: NSRect(x: 0, y: 0, width: panel.frame.width, height: 224))
        container.autoresizingMask = [.width, .height]
        hosting.frame = container.bounds
        hosting.autoresizingMask = [.width, .height]
        container.addSubview(hosting)
        panel.contentView = container
        panel.contentMinSize = container.frame.size
        panel.contentMaxSize = container.frame.size
        panel.orderFrontRegardless()
        self.panel = panel
        return true
    }

    /// A QuickLook picture of a sorted file for the stack.
    /// Evidence: IslandContent's task (resume (1) 0x1001ba098): `QLThumbnailGenerator
    /// .sharedGenerator` (0x1001ba298) with a request `initWithFileAtURL:
    /// size:scale:representationTypes:` (0x1001ba278) — entry.to, CGSize(44, 44)
    /// (0x4046000000000000 twice), scale 2 (fmov d2, #2.0), representationTypes
    /// rawValue 4 (.thumbnail) — then `generateBestRepresentationForRequest:
    /// completionHandler:` (0x1001ba380) awaited through a continuation; the
    /// representation's NSImage (0x1001ba4e8) is what the stack keeps.
    static func thumbnail(of url: URL) async -> NSImage? {
        let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 44, height: 44),
                                                   scale: 2, representationTypes: .thumbnail)
        return await withCheckedContinuation { (continuation: CheckedContinuation<NSImage?, Never>) in
            QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { representation, _ in
                continuation.resume(returning: representation.flatMap { NSImage(cgImage: $0.cgImage, size: NSSize(width: 44, height: 44)) })
            }
        }
    }

    /// The screen the island belongs to: the pointer's, else the first.
    private var targetScreen: NSScreen? {
        NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) }
            ?? NSScreen.screens.first
    }

    /// Reads the notch geometry into island.geometry.
    /// Evidence: the ScreenTop.measure call at 0x1001ac648 with
    /// safeAreaInsets (0x1001ac584) and the menu-bar thickness
    /// (0x1001ac60c-0x1001ac61c: systemStatusBar.thickness).
    private func measureGeometry(on screen: NSScreen) {
        let safe = screen.safeAreaInsets
        let notch: ScreenTop = ScreenTop.measure(
            screenWidth: screen.frame.width,
            safeTop: safe.top > 0 ? safe.top : nil,
            left: safe.left,
            right: safe.right,
            menuBar: screen.frame.maxY - screen.visibleFrame.maxY)
        geometry = Geometry(notchWidth: notch.kind == .none ? notch.width : notch.width,
                            notchHeight: notch.height,
                            hasNotch: notch.kind == .notch,
                            capsule: notch.kind == .capsule,
                            top: notch.top)
    }

    // MARK: - the presentation (presentNext 0x1001a8dbc)

    /// Presents the queued island content, one item at a time.
    /// Evidence: presentNext 0x1001a8dbc — a 20-suspend-point async walk
    /// that dequeues an item, prepares the panel, opens the island, waits,
    /// and closes it again; the decoded doubles along the walk are 0.2
    /// (0x3FC999999999999A) and 0.14 (0x3FC1EB851EB851EC) — NOT sleeps:
    /// stub-resolved they feed SwiftUI.Animation.easeOut(duration: 0.2)
    /// (GOT 0x1005f9a88) and Animation.easeIn(duration: 0.14) (GOT
    /// 0x1005f8fd8), the close and reopen halves of the notch fold. The
    /// fullScreenApp(on:) guard (0x1001ac558) suppresses the panel while a
    /// full-screen app owns the screen.
    /// Main-actor isolated: the original's presentNext opens with the hop to
    /// MainActor.shared (the ScM.shared / unownedExecutor check and
    /// swift_task_switch at 0x1001a8eb8-0x1001a8f08) before preparePanel
    /// makes the NSPanel; show(_:)'s `Task { }` closure (0x1001a8cc4) is
    /// itself nonisolated. Run 52829721990's rebuilt aborted in NSPanel.init
    /// on a cooperative thread without this.
    @MainActor
    private func presentNext() async {
        while !queue.isEmpty {
            guard let item = queue.first else { return }
            if let screen = targetScreen, fullScreenApp(on: screen) { return }
            preparePanel()
            self.item = item
            // The open island "speaks": presentNext's closure #2 (0x1001ae738)
            // stores 1 into `speaking` under the registrar's withMutation, and
            // closure #3 (0x1001afa1c) stores 0 again — IslandContent strikes
            // the old name and brings in the stack 0.7 s after it opens.
            speaking = true
            withAnimation(Self.widen) {
                stage = .open
            }
            // The stay: long enough to read, then it folds back into the notch.
            try? await Task.sleep(for: .seconds(6.0))
            guard !hovering, !Task.isCancelled else { continue }
            speaking = false
            withAnimation(Self.narrow) {
                stage = .hidden
            }
            try? await Task.sleep(for: .seconds(0.2))
            if let shown = queue.first, shown.id == item.id {
                queue.removeFirst()
                if unseen.first?.id == item.id { unseen.removeFirst() }
            }
            self.item = nil
        }
    }

    /// Whether a full-screen app owns the given screen (the island stays
    /// out of the way). Evidence: the static helper Island.fullScreenApp
    /// (on:) 0x1001bc2d4 consulted by preparePanel at 0x1001ac558: a
    /// full-screen app leaves no menu-bar or Dock reservation on the
    /// screen — the visible frame fills the whole frame.
    private func fullScreenApp(on screen: NSScreen) -> Bool {
        abs(screen.visibleFrame.height - screen.frame.height) < 1.0
            && abs(screen.visibleFrame.minY - screen.frame.minY) < 1.0
    }

    /// The island's named animations (statics in the original's symbol
    /// list): speak, widen, narrow.
    /// Evidence: `static Tidy.Island.speak : SwiftUI.Animation` (+widen,
    /// +narrow) in the demangled symbol list; the 0.2 and 0.14 doubles in
    /// presentNext feed SwiftUI.Animation.easeOut(duration:) (0.2,
    /// GOT 0x1005f9a88) and Animation.easeIn(duration:) (0.14, GOT
    /// 0x1005f8fd8) — the close and reopen halves of the notch fold.
    static let speak = Animation.spring(duration: 0.5)
    static let widen = Animation.easeIn(duration: 0.14)
    static let narrow = Animation.easeOut(duration: 0.2)
}

// MARK: - The notch's views (session 24 first pass)
// Evidence: Island.swift's file map owns IslandView, IslandContent,
// NotchShape, NotchGlow.GlowView; fieldmd:
//   NotchShape{width, height, bottomRadius, shoulder, top, capsule}
//   IslandContent{island: Island, item: IslandItem, speaking: Bool,
//     __crossedOut: LazyState<Bool>,
//     __thumbnails: LazyState<[(url: URL, image: NSImage)]>}
//   IslandView body: TupleView<(transition?, shadow, transition?,
//   clipShape?)> inside simultaneousGesture+allowsHitTesting with a
//   DragGesture (closure #5 = the dismiss drag) and a Bool closure #3
//   (the hovering flip).

/// The notch's own silhouette: a rounded-bottom capsule that hugs the notch.
/// Evidence: fieldmd width/height/bottomRadius/shoulder/top/capsule; the
/// geometry the Island model carries (notchWidth/notchHeight/hasNotch/
/// capsule/top) feeds exactly these fields.
struct NotchShape: Shape {
    var width: CGFloat
    var height: CGFloat
    var bottomRadius: CGFloat
    var shoulder: CGFloat
    var top: CGFloat
    var capsule: Bool

    func path(in rect: CGRect) -> Path {
        // The notch's rounded rectangle: flat top (the screen's edge at
        // `top`), rounded bottom corners of `bottomRadius`, with the
        // `shoulder` easing the sides. A capsule rounds everything.
        let frame = CGRect(x: rect.midX - width / 2, y: top,
                           width: width, height: height)
        let radius = capsule ? min(width, height + bottomRadius) / 2 : bottomRadius
        return Path(roundedRect: frame,
                    cornerRadius: radius,
                    style: .continuous)
    }
}

/// The island's window face: the notch capsule, opening and closing.
/// Evidence: IslandView.body — TupleView<(transition?, shadow,
/// transition?, clipShape?)> under simultaneousGesture + allowsHitTesting
/// (closure #5 = the DragGesture's dismiss; closure #3 (Bool) = hover);
/// the shadow rides the capsule, the clipShape = NotchShape.
struct IslandView: View {
    // Evidence: the FieldRecords of IslandView are `let island: Tidy.Island`
    // (flags 0x0, no wrapper storage) beside the two @State vars — and NO
    // Environment<AppModel>: the panel's NSHostingView gets no model, so an
    // @Environment(AppModel.self) here traps at the first update ("No
    // Observable object of type AppModel found", EnvironmentValues.subscript
    // getter; CI 52837398966, the moment the tour reached the pond stop).
    private let island: Island

    init(island: Island) {
        self.island = island
    }

    var body: some View {
        Group {
            switch island.stage {
            case .hidden:
                EmptyView()
            case .working:
                // 0x1001b3884-0x1001b3a48: stage tag 1 -> WorkingEars(count: workingOn,
                // notchWidth: geometry.notchWidth, height: geometry.notchHeight)
                // .padding(.top, geometry.top) .transition(opacity combined with
                // scale(scale: 0.9, anchor: .center) (0x3feccccccccccccd at 0x1001b3978), animated
                // .easeOut(duration: 0.2) (0x3fc999999999999a at 0x1001b39b4)
                WorkingEars(count: island.workingOn, notchWidth: island.geometry.notchWidth, height: island.geometry.notchHeight)
                    .padding(.top, island.geometry.top)
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .center)).animation(.easeOut(duration: 0.2)))
            case .open:
                if let item = island.item ?? island.unseen.first {
                    IslandContent(island: island, item: item, speaking: island.speaking)
                        .transition(.opacity)
                }
            }
        }
        .background(Studio.ink)
        .shadow(color: Color.black.opacity(0.4), radius: 12, y: 6)
        .clipShape(NotchShape(width: island.geometry.notchWidth,
                              height: island.geometry.notchHeight,
                              bottomRadius: 12,
                              shoulder: 6,
                              top: island.geometry.top,
                              capsule: island.geometry.capsule))
        .simultaneousGesture(DragGesture()
            .onEnded { value in
                if value.translation.height > 20 { island.dismiss() }
            })
        .allowsHitTesting(island.stage != .hidden)
        .onHover { island.hovering = $0 }
        .animation(Studio.gentle, value: island.stage)
    }
}

/// The glow that stays at the notch while unseen updates wait.
/// Evidence: file map 'Tidy.…NotchGlow' + 'NotchGlow.GlowView' — the
/// island's unread marker; the settings pane's 'Show updates at the notch'
/// string ("a soft gold glow stays round the notch until you move the
/// pointer to it").
private struct NotchGlow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.islandGlowsUntilSeen, Island.shared.hasUnseenUpdates {
            Circle()
                .fill(Studio.glow)
                .frame(width: 10, height: 10)
                .blur(radius: 4)
        }
    }
}


// MARK: - the stack of what moved (L815-827)

/// The "Sorting N files" ears shown at the notch while a sort runs.
/// Evidence (session 43): body 0x1001b5ddc (L691): `HStack(alignment: .center) { …
/// }.frame(height: height, alignment: .center).accessibilityElement(children: .ignore)
/// .accessibilityLabel("Sorting \(count) files")` (literalCapacity 14 = "Sorting " + " files",
/// count as %lld); the HStack's content 0x1001b60ac = `TupleView<(onAppear.0, frame.0, frame.0)>`
/// (full type: symbol 0x100766658). The ZStack's content 0x1001b68bc (L692) is
/// `TupleView<(animation.0, frame.0, phaseAnimator.0)>`: a trimmed arc (0x10060a9f0 = 0.0/0.3)
/// stroked Studio.accent.opacity(0.9) with StrokeStyle(lineWidth: 0.9, lineCap: .round)
/// (0x3feccccccccccccd / 0x3fe6666666666666, cap tag 1 at 0x1001b6a5c), frame 22x22,
/// rotationEffect(.radians(spin ? 2 * .pi : 0), anchor: .center) (0x40192… 2π, fcsel at
/// 0x1001b6c98), .animation(reduceMotion ? nil : .linear(duration: 0.9).repeatForever(
/// autoreverses: false), value: spin) (tbnz at 0x1001b6c50: _AnimationModifier<Bool>);
/// a plain Circle().stroke(Studio.accent.opacity(0.18), lineWidth: 0.9) (0x3fc7a3d70a3d70a,
/// StrokeShapeView<Circle, Color, EmptyView>, cap tag 0) frame 22x22; and
/// Bloom(size: 15, open: true).phaseAnimator(reduceMotion ? [1] : [0.88, 1.06]) (the two static
/// arrays 0x1007236b8 = [0.88, 1.06] and 0x1007236e8 = [1], csel on the reduceMotion read at
/// 0x1001b6f6c) { view, phase in view.scaleEffect(phase, anchor: .center) } (closure L704 =
/// 0x1001b7388: stp d10, d10) animation: { _ in .easeInOut(duration: 0.9) } (closure L706 =
/// 0x1001b7484). ZStack.frame(width: 38, height: height, alignment: .center).onAppear { spin = true }
/// (closure L709 = 0x1001b7520); Spacer().frame(width: notchWidth, alignment: .center)
/// (FrameLayout at 0x1001b63b4, arg3 = 1); Text("\(count)") (literalCapacity 0,
/// interpolationCount 1) .font(.system(size: 12.5, weight: .semibold, design: .rounded))
/// .monospacedDigit() .foregroundStyle(Studio.accentText) .contentTransition(
/// .numericText(value: Double(count))) (scvtf d8, x20) .animation(Studio.snap, value: count)
/// (_AnimationModifier<Int>) .frame(width: 38, height: height, alignment: .center).
/// Fields (fieldmd 0x1006bcb7c): count let Int, notchWidth let CGFloat, height let CGFloat,
/// _reduceMotion Environment<Bool>, __spin LazyState<Bool> — the 26.4 SDK's @State macro stores
/// `__name: LazyState<T>` (thunk `Tidy.(WorkingEars…).$s…spin…State…initialStoredValue…`).
private struct WorkingEars: View {
    let count: Int
    let notchWidth: CGFloat
    let height: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    @State private var spin = false

    @MainActor var body: some View {
        HStack(alignment: .center) {
            ZStack {
                Circle().trim(from: 0, to: 0.3)
                    .stroke(Studio.accent.opacity(0.9), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
                    .frame(width: 22, height: 22)
                    .rotationEffect(.radians(spin ? 2 * .pi : 0), anchor: .center)
                    .animation(reduceMotion ? nil : .linear(duration: 0.9).repeatForever(autoreverses: false), value: spin)
                Circle()
                    .stroke(Studio.accent.opacity(0.18), lineWidth: 0.9)
                    .frame(width: 22, height: 22)
                Bloom(size: 15, open: true)
                    .phaseAnimator(reduceMotion ? [1] : [0.88, 1.06]) { view, phase in
                        view.scaleEffect(phase, anchor: .center)
                    } animation: { _ in
                        .easeInOut(duration: 0.9)
                    }
            }
            .frame(width: 38, height: height, alignment: .center)
            .onAppear { spin = true }
            Spacer().frame(width: notchWidth, alignment: .center)
            Text("\(count)")
                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Studio.accentText)
                .contentTransition(.numericText(value: Double(count)))
                .animation(Studio.snap, value: count)
                .frame(width: 38, height: height, alignment: .center)
        }
        .frame(height: height, alignment: .center)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sorting \(count) files")
    }
}

/// The content the island shows once it opens: what changed.
/// Evidence (fieldmd): the item, `speaking`, `__crossedOut: LazyState<Bool>`,
/// `__thumbnails: LazyState<[(url: URL, image: NSImage)]>`; body 0x1001b7718 =
/// `HStack(alignment: .center) { closure #1 }.onChange(of: Bool, initial: true,
/// closure #2).task(id: UUID, name:, executorPreference: .userInitiated, …)
/// { closure #3 }`.
/// Closure #1 (0x1001b7cb4) lays out four things:
///   • the stack: `Group { thumbnails.isEmpty ? Bloom(size: 42) : ThumbnailStack }`
///     (inner closure 0x1001b84ac, 42.0 at 0x1001b85c4) `.frame(width: 44,
///     height: 44, alignment: .center)` (0x1001b7f0c) `.scaleEffect(x:
///     crossedOut ? 1 : 0.7, y: 1, anchor: .center)` (fcsel at 0x1001b7f90)
///     `.opacity(crossedOut ? 1 : 0)` (0x1001b7fa8) `.animation(Island.speak,
///     value: crossedOut)` (the speak token 0x1007660e8) `.layoutPriority(1)`;
///   • the text column (closure #2 0x1001b8680): `VStack(alignment: .leading,
///     spacing: 2.5)` (0x1001b7ff8/0x1001b7ffc) of
///     `Text(item.headline ?? (item.others == 0 ? "Sorted a file" : "Sorted
///     \(item.others + 1) files"))` ("Sorted " at 0x1001b8930, " files" at
///     0x1001b8980, "Sorted a " + " file" at 0x1001b89a4/0x1001b89b0)
///     `.font(.system(size: 11.5, weight: .semibold))` `.foregroundStyle(Studio.
///     accentText)` (0x1001b8ab0) `.lineLimit(1)`; then `RevealText(text:
///     shown, delay: 0.1)` (0x1002e5ae4, 0x3fc999999999999a at 0x1001b8d88)
///     `.font(.system(size: 15, weight: .semibold))` `.foregroundStyle(.white)`
///     `.truncationMode(.middle)` (0x1001b8ec8) where `shown` is the new name
///     without its extension while `AppModel.shared.islandShowsNames`
///     (key path 0x10060b5c0), else "In \(folder)" (0x1001b8c3c) or "Named
///     and put away" (0x1006c8940); then, when the old name is not empty
///     (0x1001b8f1c), `Text(oldName.deletingPathExtension).font(.system(size:
///     11.5)).foregroundStyle(.white.opacity(0.45)).strikethrough(crossedOut,
///     color: .white.opacity(0.55)).lineLimit(1)` (0x1001b9030-0x1001b91a8);
///   • a Spacer;
///   • the chips (closure #3 0x1001b9470): `HStack(alignment: .center,
///     spacing: 8)` of `if let folder = item.folder { FolderChip(name:category:) }`
///     and, when `item.entries` is not empty, `Button("Undo") { island.undo() }`
///     (0x1001b97a0) `.buttonStyle(.plain)` `.font(.system(size: 12, weight:
///     .semibold))` `.foregroundStyle(.white.opacity(hovering ? 0.95 : 0.62))`
///     (0x1001b9974) `.padding(.horizontal, 11)` `.frame(height: 24, alignment:
///     .center)` `.background(.white.opacity(hovering ? 0.18 : 0.07), in:
///     Capsule())` (0x1001b9aac) `.animation(Island.speak, value: hovering)`.
/// Each part is wrapped in the file's `arriving(_:after:from:)` (the 1.0 /
/// 7.0 doubles and the (0, 0) / (10, 0) offsets at 0x1001b8134/0x1001b82a8,
/// Island.speak.delay(0.05) when crossedOut, easeIn(0.125) otherwise).
/// Closure #2 (0x1001b9db0): `if speaking { withAnimation(.easeOut(duration:
/// 0.3).delay(0.7)) { crossedOut = true } }` (0x1001b9e38/0x1001b9e4c) — the
/// old name is struck and the stack appears 0.7 s after the island opens.
/// Closure #3 (0x1001b9f9c + resumes): up to three of the item's entries
/// (`cmp x24, #3` at 0x1001ba1d0) get a QuickLook thumbnail
/// (QLThumbnailGenerator(fileAtURL: entry.to, size: 44 x 44, scale: 2),
/// generateBestRepresentation, 0x1001ba278/0x1001ba380), each appended under
/// withAnimation.
/// The driven run's AX evidence (run 52829721990, stops 3-4): `AXUnknown
/// "3 of the sorted files"`, "Sorted 10 files", "Residential Lease Agreement
/// 2026-03-01", the chip's "Move" image + "Documents", an "Undo" button and
/// the old name "scan0001" — ours showed "a8f3…zip → a8f3…zip +5 / in
/// Archives" in a 53 px panel.
private struct IslandContent: View {
    let island: Island
    let item: IslandItem
    let speaking: Bool
    @State private var crossedOut = false
    @State private var thumbnails: [(url: URL, image: NSImage)] = []

    /// What the name line says: the new name, or where the file went.
    private var shown: String {
        if AppModel.shared.islandShowsNames {
            return (item.newName as NSString).deletingPathExtension
        }
        if let folder = item.folder {
            return String(localized: "In \(folder)")
        }
        return String(localized: "Named and put away")
    }

    private var headline: String {
        if let headline = item.headline { return headline }
        return item.others == 0 ? String(localized: "Sorted a file")
                                : String(localized: "Sorted \(item.others + 1) files")
    }

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Group {
                if thumbnails.isEmpty {
                    Bloom(size: 42, open: true)
                } else {
                    ThumbnailStack(thumbnails: thumbnails, island: island)
                }
            }
            .frame(width: 44, height: 44, alignment: .center)
            .scaleEffect(x: crossedOut ? 1 : 0.7, y: 1, anchor: .center)
            .opacity(crossedOut ? 1 : 0)
            .animation(Island.speak, value: crossedOut)
            .layoutPriority(1)

            VStack(alignment: .leading, spacing: 2.5) {
                Text(headline)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Studio.accentText)
                    .lineLimit(1)
                RevealText(text: shown, delay: 0.1)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .truncationMode(.middle)
                if !item.oldName.isEmpty {
                    Text((item.oldName as NSString).deletingPathExtension)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color.white.opacity(0.45))
                        .strikethrough(crossedOut, color: Color.white.opacity(0.55))
                        .lineLimit(1)
                }
            }
            .arriving(crossedOut, after: 0.1, from: CGSize(width: 0, height: 10))

            Spacer()

            HStack(alignment: .center, spacing: 8) {
                if let folder = item.folder {
                    FolderChip(name: folder, category: item.category)
                }
                if !item.entries.isEmpty {
                    Button("Undo") {
                        island.undo()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(island.hovering ? 0.95 : 0.62))
                    .padding(.horizontal, 11)
                    .frame(height: 24, alignment: .center)
                    .background(Color.white.opacity(island.hovering ? 0.18 : 0.07), in: Capsule())
                    .animation(Island.speak, value: island.hovering)
                }
            }
            .arriving(crossedOut, after: 0.2, from: CGSize(width: 10, height: 0))
        }
        .onChange(of: speaking, initial: true) { _, speaking in
            guard speaking else { return }
            withAnimation(.easeOut(duration: 0.3).delay(0.7)) {
                crossedOut = true
            }
        }
        .task(id: item.id) {
            var made: [(url: URL, image: NSImage)] = []
            for entry in item.entries.prefix(3) {
                if let picture = await Island.thumbnail(of: entry.to) {
                    made.append((entry.to, picture))
                    withAnimation { thumbnails = made }
                }
            }
        }
    }
}

extension View {
    /// Slides in from `offset` when `shown` turns true.
    /// Evidence: the file-private `(arriving in _B0CFD…)(_:after:from:)` used
    /// three times in IslandContent's HStack — its modifier holds a CGSize
    /// ((0, 0) once arrived, (10, 0) or (0, 10) before: 0x10060aa00/0x10060aa10),
    /// an Animation (Island.speak.delay(0.05) arriving, easeIn(0.125) leaving)
    /// and the Bool.
    func arriving(_ shown: Bool, after delay: Double, from slide: CGSize) -> some View {
        offset(x: shown ? 0 : slide.width, y: shown ? 0 : slide.height)
            .opacity(shown ? 1 : 0)
            .animation((shown ? Island.speak.delay(0.05) : .easeIn(duration: 0.125)).delay(delay), value: shown)
    }
}

/// The sorted files' pictures, fanned round the centre of the opened island.
/// Evidence: body 0x1001bae34 = ForEach<Array<(offset: Int, element: (url:
/// URL, image: NSImage))>, Int, …>(Array(thumbnails.enumerated().reversed()),
/// id: \.offset) { … }.accessibilityElement(children: .ignore)
/// .accessibilityLabel(thumbnails.count == 1 ? "The sorted file" :
/// "\(thumbnails.count) of the sorted files"); the row 0x1001bb280:
/// Image(nsImage:) → resizable → frame(38 × 44, .center) → rounded clip →
/// white 0.18 stroke (lineWidth 0.5, miterLimit 10) → black 0.11 shadow →
/// a rotation/scale fan (OPEN: the exact per-offset angles — degrees at
/// offset 0, 2° at 1, a π/180 factor beyond) → .onDrag { NSItemProvider } →
/// .onTapGesture { island.lookedAt = true; Island.revealInFinder([url]) } →
/// .help("Drag it anywhere, or click to see it in Finder").
private struct ThumbnailStack: View {
    let thumbnails: [(url: URL, image: NSImage)]
    let island: Island

    @MainActor var body: some View {
        ZStack {
            ForEach(Array(thumbnails.enumerated().reversed()), id: \.offset) { _, thumbnail in
                Image(nsImage: thumbnail.image)
                    .resizable()
                    .frame(width: 38, height: 44, alignment: .center)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18),
                                           style: StrokeStyle(lineWidth: 0.5, miterLimit: 10, dash: []))
                    )
                    .shadow(color: Color.black.opacity(0.11), radius: 2)
                    .rotationEffect(.degrees(0), anchor: .center)
                    .onDrag {
                        NSItemProvider(contentsOf: thumbnail.url) ?? NSItemProvider()
                    }
                    .onTapGesture {
                        island.lookedAt = true
                        Island.revealInFinder([thumbnail.url])
                    }
                    .help("Drag it anywhere, or click to see it in Finder")
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(thumbnails.count == 1
                            ? "The sorted file"
                            : "\(thumbnails.count) of the sorted files")
    }
}

/// The system's icon for a file's kind, kept by extension.
/// Evidence (the unit's statics carry the Island.swift discriminator
/// _7284AA88…): `lock: NSLock` and `icons: [String: NSImage]` behind
/// one-time tokens; `for(_:)` (the Arg[1]-dead specialization 0x1002e5128):
/// pathExtension.lowercased() (0x1002e51c0-0x1002e51c8),
/// UTType(filenameExtension:conformingTo: .data) (0x1002e5270-0x1002e5290),
/// lock (0x1002e51f8) → icons[ext] (find 0x1002e523c) → unlock
/// (0x1002e5268), a hit answers at once; otherwise
/// NSWorkspace.shared.iconForContentType(type ?? .data) (0x1002e52cc-
/// 0x1002e5364, the .data fallback 0x1002e52e8), then lock (0x1002e53a0) →
/// icons[ext] = icon (setValue 0x1002e53fc) → unlock (0x1002e5424).
/// Internal, not private: Thumbnails.tile(for:dark:) (SpendingView) calls it
/// across files (0x1002d40c0), while only its two statics carry the file's
/// private discriminator.
enum FileIcon {
    private static let lock = NSLock()
    private static var icons: [String: NSImage] = [:]

    static func `for`(_ url: URL) -> NSImage {
        let ext = url.pathExtension.lowercased()
        let type = UTType(filenameExtension: ext, conformingTo: .data)
        lock.lock()
        if let icon = icons[ext] {
            lock.unlock()
            return icon
        }
        lock.unlock()
        let icon = NSWorkspace.shared.iconForContentType(type ?? .data)
        lock.lock()
        icons[ext] = icon
        lock.unlock()
        return icon
    }
}
