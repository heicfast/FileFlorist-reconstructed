import SwiftUI
import AppKit
import Observation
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
    var dismissed = false
    private(set) var unseen: [IslandItem] = []
    var glowing = false
    private var lookedAt = false
    @ObservationIgnored private var glowMonitors: [Any] = []
    @ObservationIgnored private var glowWatch: Task<(), Never>?
    @ObservationIgnored private var panel: NSPanel?
    @ObservationIgnored private var presenting = false
    @ObservationIgnored private var monitors: [Any] = []

    init() {}

    /// Show a batch of sorted entries.
    func show(_ pairs: [(entry: HistoryEntry, category: FileCategory)]) {
        guard let first = pairs.first else { return }
        let item = IslandItem(
            oldName: first.entry.from.lastPathComponent,
            newName: first.entry.to.lastPathComponent,
            folder: first.entry.to.deletingLastPathComponent().lastPathComponent,
            category: first.category,
            others: pairs.count - 1,
            headline: nil,
            entries: pairs.map(\.entry))
        queue.append(item)
        unseen.append(item)
        stage = .open
    }

    /// A note: title + body (licence, tips, alerts).
    func showNote(_ title: String, _ body: String) {
        let item = IslandItem(oldName: "", newName: title, folder: nil,
                              category: .other, others: 0,
                              headline: title, entries: [])
        queue.append(item)
        stage = .open
    }

    /// The demo content used in the welcome tour.
    func showSample() {
        stage = .open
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

/// The content the island shows once it opens: what changed.
/// Evidence: fieldmd — the item's before/after names, the folder, the
/// thumbnails (a (url, NSImage) pair list read through QuickLook), the
/// crossed-out old name (LazyState Bool), and `speaking` for the spoken
/// summary.
struct IslandContent: View {
    let island: Island
    let item: IslandItem
    let speaking: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let headline = item.headline {
                Text(headline)
                    .font(.custom("HiraginoSans-W6", fixedSize: 13 * Studio.textScale))
                    .foregroundStyle(Studio.onInk)
            } else {
                HStack(spacing: 6) {
                    Text(item.oldName)
                        .strikethrough()
                        .font(.system(size: 11 * Studio.textScale))
                        .foregroundStyle(Studio.onInk.opacity(0.7))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 9))
                        .foregroundStyle(Studio.onInk.opacity(0.6))
                    Text(item.newName)
                        .font(.custom("HiraginoSans-W6", fixedSize: 12 * Studio.textScale))
                        .foregroundStyle(Studio.onInk)
                    if item.others > 0 {
                        Text("+\(item.others)")
                            .font(.system(size: 10))
                            .foregroundStyle(Studio.onInk.opacity(0.7))
                    }
                }
            }
            if let folder = item.folder {
                Text("in \(folder)")
                    .font(.system(size: 10 * Studio.textScale))
                    .foregroundStyle(Studio.onInk.opacity(0.75))
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
    }
}

/// The island's window face: the notch capsule, opening and closing.
/// Evidence: IslandView.body — TupleView<(transition?, shadow,
/// transition?, clipShape?)> under simultaneousGesture + allowsHitTesting
/// (closure #5 = the DragGesture's dismiss; closure #3 (Bool) = hover);
/// the shadow rides the capsule, the clipShape = NotchShape.
struct IslandView: View {
    @Environment(AppModel.self) private var _model
    // Island is @Observable (Observation), so the view holds it in @State —
    // @ObservedObject needs the older Combine ObservableObject and does not
    // compile against an @Observable class.
    @State private var island: Island

    init(island: Island) {
        _island = State(wrappedValue: island)
    }

    var body: some View {
        Group {
            switch island.stage {
            case .hidden:
                EmptyView()
            case .working:
                HStack(spacing: 8) {
                    DottedRing(dots: 8, size: 11, spinning: true)
                    Text("Sorting \(island.workingOn) files…")
                        .font(.custom("HiraginoSans-W5", fixedSize: 11 * Studio.textScale))
                        .foregroundStyle(Studio.onInk)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .transition(.opacity)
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
struct NotchGlow: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        if _model.islandGlowsUntilSeen, Island.shared.hasUnseenUpdates {
            Circle()
                .fill(Studio.glow)
                .frame(width: 10, height: 10)
                .blur(radius: 4)
        }
    }
}
