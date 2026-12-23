// FloristWidgetFace/WidgetFace.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols of app + appex binaries
// WidgetSnapshot{waiting, sortedToday, sortedThisWeek, comingUp:[Due]},
// Due{title, amount:String?, date} (computed id:String), DueList(items:title:),
// PondFace(snapshot:wide:), WidgetBloom(size: CGFloat), plumPetals
import Foundation
import SwiftUI

/// The snapshot both the app and the widget extension render.
public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public var waiting: Int
    public var sortedToday: Int
    public var sortedThisWeek: Int
    public var comingUp: [Due]

    public init(waiting: Int = 0, sortedToday: Int = 0, sortedThisWeek: Int = 0,
                comingUp: [Due] = []) {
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

        public init(title: String, amount: String? = nil, date: Date) {
            self.title = title
            self.amount = amount
            self.date = date
        }
    }
}

/// The list of things coming up, drawn small.
public struct DueList: View {
    public let items: [WidgetSnapshot.Due]
    public let title: String

    public init(items: [WidgetSnapshot.Due], title: String) {
        self.items = items
        self.title = title
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(items.prefix(3)) { due in
                HStack {
                    Text(due.title)
                        .lineLimit(1)
                    Spacer()
                    Text(due.date, style: .date)
                        .foregroundStyle(.secondary)
                }
                .font(.caption)
            }
        }
    }
}

/// The pond face: sorted counts as water.
public struct PondFace: View {
    public let snapshot: WidgetSnapshot
    public let wide: Bool

    public init(snapshot: WidgetSnapshot, wide: Bool) {
        self.snapshot = snapshot
        self.wide = wide
    }

    public var body: some View {
        VStack(spacing: 6) {
            Text("\(snapshot.sortedToday)")
                .font(.system(size: wide ? 34 : 24, weight: .semibold, design: .rounded))
            Text("sorted today")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// One plum blossom, sized for its context.
public struct WidgetBloom: View {
    public let size: CGFloat

    public init(size: CGFloat) {
        self.size = size
    }

    public var body: some View {
        plumPetals(size: size)
    }
}

/// The five petals of a plum blossom.
public func plumPetals(size: CGFloat) -> some View {
    ZStack {
        ForEach(0..<5, id: \.self) { petal in
            Ellipse()
                .fill(Color.pink.opacity(0.85))
                .frame(width: size * 0.45, height: size * 0.28)
                .offset(y: -size * 0.22)
                .rotationEffect(.degrees(Double(petal) * 72))
        }
        Circle()
            .fill(Color.yellow)
            .frame(width: size * 0.18)
    }
    .frame(width: size, height: size)
}
