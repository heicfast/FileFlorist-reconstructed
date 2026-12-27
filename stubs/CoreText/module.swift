// stub module CoreText (local typecheck harness only — never shipped)
// Signatures used by the reconstruction: CTLineCreateWithAttributedString,
// CTLineDraw, CTLineGetTypographicBounds (original binary GOT imports).
import Foundation
import CoreGraphics

public struct CTLine: Sendable {}
public func CTLineCreateWithAttributedString(_ string: NSAttributedString) -> CTLine { fatalError() }
public func CTLineDraw(_ line: CTLine, _ context: CGContext) { fatalError() }
public func CTLineGetTypographicBounds(_ line: CTLine) -> Double { fatalError() }
// macOS 26 CoreText: optical bounds (Studio.bake centres its glyph by them).
public struct CTLineBoundsOptions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let useOpticalBounds = CTLineBoundsOptions(rawValue: 1 << 0)
}
public func CTLineGetBoundsWithOptions(_ line: CTLine, _ options: CTLineBoundsOptions) -> CGRect { .zero }
