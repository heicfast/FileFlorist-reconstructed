// CoreGraphics stub (local typecheck harness only — never shipped).
import Foundation

public typealias CFString = String
public typealias CFURL = URL
public typealias CFIndex = Int
public typealias CFBoolean = Bool
public typealias CFNumber = NSNumber
public typealias CFDictionary = [AnyHashable: Any]
public typealias CFArray = [Any]
public typealias CFMutableData = NSMutableData

public class CGImage {
    public var width: Int { fatalError() }
    public var height: Int { fatalError() }
    public var bitsPerComponent: Int { fatalError() }
    public var bitsPerPixel: Int { fatalError() }
    public var bytesPerRow: Int { fatalError() }
    public var colorSpace: Int? { fatalError() }
    public var alphaInfo: CGImageAlphaInfo { fatalError() }
    public func cropping(to rect: CGRect) -> CGImage? { fatalError() }
}
// CGSize, CGPoint, CGRect, CGFloat come from Foundation on this toolchain.
public struct CGAffineTransform: Sendable {
    public var a, b, c, d, tx, ty: CGFloat
    public init(a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        self.a = a; self.b = b; self.c = c; self.d = d; self.tx = tx; self.ty = ty
    }
    public static let identity = CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0)
    public func translatedBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { self }
    public func scaledBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { self }
    public func rotated(by angle: CGFloat) -> CGAffineTransform { self }
    public func concatenating(_ t: CGAffineTransform) -> CGAffineTransform { self }
}
public class CGContext {
    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int,
                 bitsPerComponent: Int, bytesPerRow: Int, space: Int?,
                 bitmapInfo: UInt32, releaseInfo: ((UnsafeMutableRawPointer?) -> Void)? = nil) { nil }
    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int,
                 bitsPerComponent: Int, bytesPerRow: Int, space: Int?,
                 bitmapInfo: UInt32) { nil }
    public func setFillColor(gray: CGFloat, alpha: CGFloat) {}
    public func fill(_ rect: CGRect) {}
    public func makeImage() -> CGImage? { nil }
}
public func CGColorSpaceCreateDeviceGray() -> Int { 0 }
public func CGColorSpaceCreateDeviceRGB() -> Int { 0 }
public enum CGImageAlphaInfo: UInt32 { case none, premultipliedLast, premultipliedFirst, last, first }
public func CGContextCreate(_ rect: CGRect, _ space: Int?, _ dict: Int?) -> CGContext? { nil }

public typealias CGPathRef = CGPath
public class CGPath {
    public init() {}
    public init(ellipseIn rect: CGRect, transform: CGAffineTransform? = nil) {}
    public init(rect rect: CGRect, transform: CGAffineTransform? = nil) {}
    public init(roundedRect rect: CGRect, cornerWidth: CGFloat, cornerHeight: CGFloat, transform: CGAffineTransform? = nil) {}
    public static func ellipse(in rect: CGRect, transform: CGAffineTransform? = nil) -> CGPath { CGPath() }
    public static func rect(_ rect: CGRect, transform: CGAffineTransform? = nil) -> CGPath { CGPath() }
    public func contains(_ point: CGPoint, using rule: Int = 0, transform: CGAffineTransform? = nil) -> Bool { false }
    public var boundingBox: CGRect { fatalError() }
}
public func CGPathCreateMutable() -> CGMutablePathAlias { CGMutablePathAlias() }
public class CGMutablePathAlias {}
