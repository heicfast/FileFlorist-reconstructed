import Foundation
import SwiftUI

// FloristWidgetFace/WidgetFace.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (shared widget/app snapshot)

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


public struct WidgetBloom: Codable, Equatable, Sendable {
    public let size: String
    public let _scheme: String
    public init(size: String, _scheme: String) {
        self.size = size
        self._scheme = _scheme
    }
}


public struct Due: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var title: String
    public var when: Date
}
public struct WidgetBlossomShape: Shape {
    public func path(in rect: CGRect) -> Path { Path() }
}
public struct WidgetPalette {
    public var ink: String
    public var paper: String
}

