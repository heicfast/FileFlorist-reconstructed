// FloristWidgetFace/WidgetFace.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (shared widget/app snapshot)
import Foundation

/// The snapshot both the app and the widget extension render.
public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public var taken: Date
    public var due: [Due]
    public var comingUp: [Due]
    public var amounts: [Month]

    public init(taken: Date = .init(), due: [Due] = [], comingUp: [Due] = [], amounts: [Month] = []) {
        self.taken = taken
        self.due = due
        self.comingUp = comingUp
        self.amounts = amounts
    }

    public struct Due: Codable, Equatable, Identifiable, Sendable {
        public var id: UUID
        public var title: String
        public var when: Date
        public var kind: String

        public init(id: UUID = UUID(), title: String, when: Date, kind: String = "event") {
            self.id = id
            self.title = title
            self.when = when
            self.kind = kind
        }
    }

    public struct Month: Codable, Equatable, Sendable {
        public var start: Date
        public var money: Double

        public init(start: Date, money: Double) {
            self.start = start
            self.money = money
        }
    }
}
