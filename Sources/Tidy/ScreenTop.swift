import SwiftUI

// Tidy/ScreenTop.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

enum Kind: String, CaseIterable {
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

struct ScreenTop: Equatable {
    let kind: Kind
    let width: CoreGraphics.CGFloat
    let height: CoreGraphics.CGFloat
    let top: CoreGraphics.CGFloat
    init(kind: Kind, width: CoreGraphics.CGFloat, height: CoreGraphics.CGFloat, top: CoreGraphics.CGFloat) {
        self.kind = kind
        self.width = width
        self.height = height
        self.top = top
    }
}
