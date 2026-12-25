// stub module CoreText (local typecheck harness only — never shipped)
// Signatures used by the reconstruction: CTLineCreateWithAttributedString,
// CTLineDraw, CTLineGetTypographicBounds (original binary GOT imports).
import Foundation
import CoreGraphics

public struct CTLine: Sendable {}
public func CTLineCreateWithAttributedString(_ string: NSAttributedString) -> CTLine { fatalError() }
public func CTLineDraw(_ line: CTLine, _ context: CGContext) { fatalError() }
public func CTLineGetTypographicBounds(_ line: CTLine) -> Double { fatalError() }
