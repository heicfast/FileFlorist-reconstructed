// FloristWidgetFace/WidgetFace.swift — reconstructed from the original appex binary
// Evidence: field metadata, demangled symbols, and disassembly of the appex:
//   WidgetSnapshot{waiting, sortedToday, sortedThisWeek, comingUp:[Due]},
//   Due{title, amount:String?, date} (computed id:String), CodingKeys synthesized,
//   static file: URL, static load(from:)->?, save(to:), static sample,
//   DueList{items, title, @Environment(\.colorScheme) scheme},
//   PondFace{snapshot, wide, scheme}, WidgetBloom{size, scheme},
//   WidgetBlossomShape: Shape (path(in:) ignores rect), plumPetals(size:origin:)->[CGPathRef],
//   WidgetPalette.color(UInt32, UInt32, ColorScheme)->Color,
//   WidgetPalette.paper(ColorScheme)->LinearGradient,
//   fonts: .custom("HiraMinProN-W3", size: 45 / 12 / 11),
//   widget file: Library/Application Support/Tidy/widget.json.
import Foundation
import SwiftUI

public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public var waiting: Int
    public var sortedToday: Int
    public var sortedThisWeek: Int
    public var comingUp: [Due]

    public init(waiting: Int, sortedToday: Int, sortedThisWeek: Int,
                comingUp: [WidgetSnapshot.Due]) {
        self.waiting = waiting
        self.sortedToday = sortedToday
        self.sortedThisWeek = sortedThisWeek
        self.comingUp = comingUp
    }

    public struct Due: Codable, Equatable, Identifiable, Sendable {
        public var title: String
        public var amount: String?
        public var date: Date

        public var id: String { title + String(date.timeIntervalSince1970) }

        public init(title: String, amount: String?, date: Date) {
            self.title = title
            self.amount = amount
            self.date = date
        }
    }

    /// Where the app leaves the small summary the widgets read.
    public static var file: URL {
        URL(fileURLWithPath: "Library/Application Support/Tidy/widget.json",
            relativeTo: URL(fileURLWithPath: NSHomeDirectory()))
    }

    public static let sample = WidgetSnapshot(
        waiting: 3, sortedToday: 5, sortedThisWeek: 24,
        comingUp: [Due(title: "Internet bill", amount: "$39", date: Date(timeIntervalSinceNow: 86_400))])

    public static func load(from url: URL) -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(WidgetSnapshot.self, from: data)
    }

    public func save(to url: URL) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(self) {
            try? data.write(to: url)
        }
    }
}

/// Light/dark palette shared by the widget faces. Case-less on purpose:
/// a namespace of functions, never a value.
public enum WidgetPalette {
    public static func color(_ light: UInt32, _ dark: UInt32,
                             _ scheme: ColorScheme) -> Color {
        let v = scheme == .dark ? dark : light
        return Color(.sRGB,
                      red: Double((v >> 16) & 0xFF) / 255,
                      green: Double((v >> 8) & 0xFF) / 255,
                      blue: Double(v & 0xFF) / 255)
    }

    public static func paper(_ scheme: ColorScheme) -> LinearGradient {
        LinearGradient(gradient: Gradient(colors: [
            color(0xF6F2EA, 0x1F1C19, scheme),
            color(0xF1EBDF, 0x191714, scheme),
        ]), startPoint: .top, endPoint: .bottom)
    }
}

/// The list of things coming up, drawn small.
public struct DueList: View {
    public let items: [WidgetSnapshot.Due]
    public let title: String
    @Environment(\.colorScheme) private var scheme

    public init(items: [WidgetSnapshot.Due], title: String) {
        self.items = items
        self.title = title
    }

    public var body: some View {
        VStack {
            Text(title)
                .font(.custom("HiraMinProN-W3", size: 11))
            if items.isEmpty {
                Text("Nothing due. Bills and renewals File Florist reads appear here.")
                    .foregroundStyle(WidgetPalette.color(0x6E675A, 0xB5AC9C, scheme))
            }
            ForEach(items) { due in
                HStack {
                    Circle()
                        .fill(WidgetPalette.color(dueSoon(due) ? 0xC8332A : 0xA9692E,
                                                  dueSoon(due) ? 0xE35D4E : 0xD6A15E, scheme))
                        .frame(width: 6, height: 6)
                    VStack {
                        Text(due.title)
                            .lineLimit(1)
                        Text(due.date.formatted(.dateTime.month(.abbreviated).day()))
                            .foregroundStyle(WidgetPalette.color(0x6E675A, 0xB5AC9C, scheme))
                    }
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func dueSoon(_ due: WidgetSnapshot.Due) -> Bool {
        due.date.timeIntervalSinceNow < 3 * 24 * 3600
    }
}

/// The pond face: files waiting as water, sorted counts as ripples.
public struct PondFace: View {
    public let snapshot: WidgetSnapshot
    public let wide: Bool
    @Environment(\.colorScheme) private var scheme

    public init(snapshot: WidgetSnapshot, wide: Bool) {
        self.snapshot = snapshot
        self.wide = wide
    }

    public var body: some View {
        HStack {
            VStack {
                HStack {
                    WidgetBloom(size: 45)
                    Text("\(snapshot.waiting)")
                        .font(.custom("HiraMinProN-W3", size: 45))
                        .foregroundStyle(WidgetPalette.color(0x2A2723, 0xEEE8DC, scheme))
                }
                Spacer()
                Text(snapshot.waiting == 1 ? "file waiting" : "files waiting")
                    .font(.custom("HiraMinProN-W3", size: 12))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundStyle(WidgetPalette.color(0x2A2723, 0xEEE8DC, scheme))
                Text("\(snapshot.sortedThisWeek) sorted this week")
                    .font(.custom("HiraMinProN-W3", size: 12))
                    .foregroundStyle(WidgetPalette.color(0x94602A, 0xE2B47A, scheme))
            }
            if wide {
                Rectangle()
                    .fill(WidgetPalette.color(0x6E675A, 0xB5AC9C, scheme).opacity(0.2))
                    .frame(width: 1)
                DueList(items: Array(snapshot.comingUp.prefix(3)), title: "Coming up")
            }
        }
    }
}

/// One plum blossom, sized for its context.
public struct WidgetBloom: View {
    public let size: CGFloat
    @Environment(\.colorScheme) private var scheme

    public init(size: CGFloat) {
        self.size = size
    }

    public var body: some View {
        WidgetBlossomShape()
            .fill(RadialGradient(gradient: Gradient(colors: [
                WidgetPalette.color(0xA9692E, 0xD6A15E, scheme),
                WidgetPalette.color(0xEED39A, 0xE9C27A, scheme),
            ]), center: UnitPoint(x: 0.5, y: 0.526),
                 startRadius: size * 0.1, endRadius: size * 0.9))
            .frame(width: size, height: size)
    }
}

/// The five petals of a plum blossom.
public struct WidgetBlossomShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        var path = Path()
        for petal in plumPetals(size: 45, origin: .zero) {
            path.addPath(Path(petal))
        }
        return path
    }
}

/// The five petal paths of a plum blossom, arranged around the center.
public func plumPetals(size: CGFloat, origin: CGPoint) -> [CGPathRef] {
    (0..<5).map { i in
        let angle = CGFloat(i) / 5 * 2 * .pi - .pi / 2
        let cx = origin.x + size / 2 + cos(angle) * size * 0.26
        let cy = origin.y + size / 2 + sin(angle) * size * 0.26
        return CGPath(ellipseIn: CGRect(x: cx - size * 0.15,
                                        y: cy - size * 0.22,
                                        width: size * 0.3,
                                        height: size * 0.44),
                      transform: nil)
    }
}
