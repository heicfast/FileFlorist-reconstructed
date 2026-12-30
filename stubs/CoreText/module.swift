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
// HighlightReel.draw / Journal: font per text, kern on the brand label.
public struct CTFont: Sendable {}
public func CTFontCreateWithName(_ name: CFString, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?) -> CTFont { fatalError() }
public func CTLineGetTypographicBounds(_ line: CTLine, _ ascent: UnsafeMutablePointer<CGFloat>?, _ descent: UnsafeMutablePointer<CGFloat>?, _ leading: UnsafeMutablePointer<CGFloat>?) -> Double { fatalError() }
extension NSAttributedString.Key {
    public static let kCTFontAttributeName = NSAttributedString.Key(rawValue: "kCTFontAttributeName")
    public static let kCTForegroundColorAttributeName = NSAttributedString.Key(rawValue: "kCTForegroundColorAttributeName")
    public static let kCTKernAttributeName = NSAttributedString.Key(rawValue: "kCTKernAttributeName")
}
