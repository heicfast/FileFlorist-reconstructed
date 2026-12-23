// TidyCore/ScreenTop.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation
import CoreGraphics

public enum ScreenKind: String, Codable, CaseIterable, Sendable {
    case waiting
    case due
    case expires
    case rule
    case cleanup
    case similar
    case autoSort
    case intelligence
    case boardingPass
    case sepaTransfer
    case swissBill
    case upi
    case pix
    case gstInvoice
    case eInvoice
    case heard
    case seen
    case read
    case from
    case record
    case learned
    case none
    case notch
    case capsule
}

public enum ScreenKind: String, Codable, CaseIterable, Sendable {
    case waiting
    case due
    case expires
    case rule
    case cleanup
    case similar
    case autoSort
    case intelligence
    case boardingPass
    case sepaTransfer
    case swissBill
    case upi
    case pix
    case gstInvoice
    case eInvoice
    case heard
    case seen
    case read
    case from
    case record
    case learned
    case none
    case notch
    case capsule
}

public struct ScreenTop {
    public let kind: ScreenKind
    public let width: CGFloat
    public let height: CGFloat
    public let top: CGFloat
    public init(kind: ScreenKind, width: CGFloat, height: CGFloat, top: CGFloat) {
        self.kind = kind
        self.width = width
        self.height = height
        self.top = top
    }
}

public struct ScreenTop {
    public let kind: ScreenKind
    public let width: CGFloat
    public let height: CGFloat
    public let top: CGFloat
    public init(kind: ScreenKind, width: CGFloat, height: CGFloat, top: CGFloat) {
        self.kind = kind
        self.width = width
        self.height = height
        self.top = top
    }
}
