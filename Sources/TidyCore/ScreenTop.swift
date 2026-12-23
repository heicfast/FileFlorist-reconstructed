// TidyCore/ScreenTop.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public enum Kind: String, Codable, CaseIterable, Sendable {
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

public enum Kind: String, Codable, CaseIterable, Sendable {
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

public struct ScreenTop: Codable, Equatable, Sendable {
    public let kind: Kind
    public let width: CoreGraphics.CGFloat
    public let height: CoreGraphics.CGFloat
    public let top: CoreGraphics.CGFloat
    public init(kind: Kind, width: CoreGraphics.CGFloat, height: CoreGraphics.CGFloat, top: CoreGraphics.CGFloat) {
        self.kind = kind
        self.width = width
        self.height = height
        self.top = top
    }
}

public struct ScreenTop: Codable, Equatable, Sendable {
    public let kind: Kind
    public let width: CoreGraphics.CGFloat
    public let height: CoreGraphics.CGFloat
    public let top: CoreGraphics.CGFloat
    public init(kind: Kind, width: CoreGraphics.CGFloat, height: CoreGraphics.CGFloat, top: CoreGraphics.CGFloat) {
        self.kind = kind
        self.width = width
        self.height = height
        self.top = top
    }
}
