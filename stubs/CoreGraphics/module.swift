// CoreGraphics stub (local typecheck harness only — never shipped).
import Foundation

public typealias CFString = String
public typealias CFData = Foundation.Data
public typealias CFURL = URL
public typealias CFIndex = Int
public typealias CFBoolean = Bool
public typealias CFNumber = NSNumber
public typealias CFDictionary = [AnyHashable: Any]
public typealias CFArray = [Any]
public typealias CFMutableData = NSMutableData

public class CGImage {
    public var width: Int { fatalError() }
    public var dataProvider: CGDataProvider? { nil }
    public var height: Int { fatalError() }
    public var bitsPerComponent: Int { fatalError() }
    public var bitsPerPixel: Int { fatalError() }
    public var bytesPerRow: Int { fatalError() }
    public var colorSpace: Int? { fatalError() }
    public var alphaInfo: CGImageAlphaInfo { fatalError() }
    public func cropping(to rect: CGRect) -> CGImage? { fatalError() }
}
// CGSize, CGPoint, CGRect, CGFloat come from Foundation on this toolchain —
// re-export them so qualified access (CoreGraphics.CGFloat) works too.
public typealias CGFloat = Foundation.CGFloat
public typealias CGSize = Foundation.CGSize
public typealias CGPoint = Foundation.CGPoint
public typealias CGRect = Foundation.CGRect
public struct CGAffineTransform: Sendable {
    public var a, b, c, d, tx, ty: CGFloat
    public init(a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        self.a = a; self.b = b; self.c = c; self.d = d; self.tx = tx; self.ty = ty
    }
    public static let identity = CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0)
    public func translatedBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { self }
    public func scaledBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { self }
    public func rotated(by angle: CGFloat) -> CGAffineTransform { self }
    // real API: the three convenience constructors
    public init(rotationAngle angle: CGFloat) { self.init(a: cos(angle), b: sin(angle), c: -sin(angle), d: cos(angle), tx: 0, ty: 0) }
    public init(translationX tx: CGFloat, y ty: CGFloat) { self.init(a: 1, b: 0, c: 0, d: 1, tx: tx, ty: ty) }
    public init(scaleX sx: CGFloat, y sy: CGFloat) { self.init(a: sx, b: 0, c: 0, d: sy, tx: 0, ty: 0) }
    public func concatenating(_ t: CGAffineTransform) -> CGAffineTransform { self }
}
public class CGContext {
    public init() {}
    // real API: CGContextInit (failable)
    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int,
                bytesPerRow: Int, space: CGColorSpace?, bitmapInfo: UInt32) {}
    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int,
                bytesPerRow: Int, space: CGColorSpace?, bitmapInfo: CGBitmapInfo) {}
    public func setBlendMode(_ mode: CGBlendMode) {}
    public func setFillColorSpace(_ space: CGColorSpace) {}
    public func setStrokeColorSpace(_ space: CGColorSpace) {}
    public func addEllipse(in rect: CGRect) {}
    public func strokeEllipse(in rect: CGRect) {}
    public func addRect(_ rect: CGRect) {}
    public func fillRect(_ rect: CGRect) {}
    public func strokeRect(_ rect: CGRect) {}
    public func clip(to rect: CGRect) {}
    public func clip(to paths: [CGPath]) {}
    public func move(to p: CGPoint) {}
    public func addLine(to p: CGPoint) {}
    public func addCurve(to p: CGPoint, control1: CGPoint, control2: CGPoint) {}
    public func addQuadCurve(to p: CGPoint, control: CGPoint) {}
    public func closePath() {}
    public func translateBy(x: CGFloat, y: CGFloat) {}
    public func scaleBy(x: CGFloat, y: CGFloat) {}
    public func rotate(by angle: CGFloat) {}
    public func concatenate(_ t: CGAffineTransform) {}
    public func draw(_ image: CGImage, in rect: CGRect) {}
    public func setAlpha(_ a: CGFloat) {}
    public var textMatrix: CGAffineTransform = .identity
    public func setLineCap(_ cap: CGLineCap) {}
    public func setLineJoin(_ join: CGLineJoin) {}
    public func setMiterLimit(_ limit: CGFloat) {}
    public func setShadow(offset: CGSize, blur: CGFloat, color: CGColor?) {}
    public func setShadow(offset: CGSize, blur: CGFloat) {}
    public func beginPath() {}
    public func setCharacterSpacing(_ spacing: CGFloat) {}
    public func setAllowsAntialiasing(_ v: Bool) {}
    public func setShouldAntialias(_ v: Bool) {}
    public func setInterpolationQuality(_ q: CGInterpolationQuality) {}
    public func setUsesFontSmoothing(_ v: Bool) {}
    public func flush() {}
    public var data: UnsafeMutableRawPointer? { nil }
    public var width: Int { 0 }
    public var height: Int { 0 }
    public var bytesPerRow: Int { 0 }
    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int,
                 bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace?,
                 bitmapInfo: UInt32, releaseInfo: ((UnsafeMutableRawPointer?) -> Void)? = nil) { nil }
    public init?(_ url: CFURL, mediaBox: UnsafeMutablePointer<CGRect>?, _ aux: Any?) { nil }
    public func beginPDFPage(_ info: CFDictionary?) {}
    public func endPDFPage() {}
    public func closePDF() {}
    public var textPosition: CGPoint { get { .zero } set { } }
    public func showText(_ text: String) {}
    public func setFillColor(_ color: CGColor) {}
    public func setFillColor(gray: CGFloat, alpha: CGFloat) {}
    @discardableResult public func setGrayFillColor(_ gray: CGFloat, alpha: CGFloat) -> () { setFillColor(gray: gray, alpha: alpha) }
    public func setFillColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
    public func fill(_ rect: CGRect) {}
    public func setStrokeColor(_ color: CGColor) {}
    public func setLineWidth(_ width: CGFloat) {}
    public func addPath(_ path: CGPath) {}
    public func fillPath() {}
    public func fillPath(using rule: CGPathFillRule) {}
    public func strokePath() {}
    public func fillEllipse(in rect: CGRect) {}
    public func drawPath(using mode: CGPathDrawingMode) {}
    // macOS 26 CoreGraphics: clip() (current path) and draw(_:in:) (image).
    public func clip() {}
    // real API: clip to the current path with a fill rule; interpolation quality in the SDK's CF_ENUM order
    public func clip(using rule: CGPathFillRule) {}
    public var interpolationQuality: CGInterpolationQuality = .default
    public var blendMode: CGBlendMode = .normal
    public func beginTransparencyLayer(auxiliaryInfo: CFDictionary?) {}
    public func endTransparencyLayer() {}
    public func draw(_ image: CGImage, in rect: CGRect, byTiling: Bool) {}
    public func clear(_ rect: CGRect) {}
    public func saveGState() {}
    public func restoreGState() {}
    public func makeImage() -> CGImage? { nil }
}
public class CGColor {
    public func copy(alpha: CGFloat) -> CGColor? { CGColor(red: 0, green: 0, blue: 0, alpha: alpha) }   // CGColorCreateCopyWithAlpha → optional
    public init(gray: CGFloat, alpha: CGFloat) {}   // non-failable on the macOS 26 SDK (CI 52477259676)
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
    public init(srgbRed r: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
    public static let black = CGColor(gray: 0, alpha: 1)
    public static let white = CGColor(gray: 1, alpha: 1)
    public static let clear = CGColor(gray: 0, alpha: 0)
}
public class CGColorSpace {
    public init() {}
    // real API: +colorSpaceWithName: → init?(name:), and the name constants
    public init?(name: CFString) {}
    public static let sRGB: CFString = "kCGColorSpaceSRGB"
    public static let displayP3: CFString = "kCGColorSpaceDisplayP3"
    public static let extendedLinearSRGB: CFString = "kCGColorSpaceExtendedLinearSRGB"
    public static let genericRGBLinear: CFString = "kCGColorSpaceGenericRGBLinear"
}
public enum CGBlendMode: Int32 { case normal, multiply, screen, overlay, darken, lighten, colorDodge, colorBurn,
    softLight, difference, exclusion, hue, saturation, color, luminosity, clear, copy, sourceIn, sourceOut,
    sourceAtop, destinationOver, destinationIn, destinationOut, destinationAtop, xor, plusDarker, plusLighter }
public let kCGColorSpaceSRGB: CFString = "kCGColorSpaceSRGB"
// PDF contexts (Journal, TaxPack.summaryPDF)
public let kCGPDFContextTitle: CFString = "kCGPDFContextTitle"
public let kCGPDFContextCreator: CFString = "kCGPDFContextCreator"
public func CGPDFContextClose(_ context: CGContext) {}
public func CGPDFContextBeginPage(_ context: CGContext, _ pageInfo: CFDictionary?) {}
public func CGPDFContextEndPage(_ context: CGContext) {}
public func CGColorSpaceCreateDeviceGray() -> CGColorSpace { CGColorSpace() }
public func CGColorSpaceCreateDeviceRGB() -> CGColorSpace { CGColorSpace() }
public enum CGImageAlphaInfo: UInt32 {
    case none = 0, premultipliedLast = 1, premultipliedFirst = 2, last = 3, first = 4
}
public func CGContextCreate(_ rect: CGRect, _ space: CGColorSpace?, _ dict: Int?) -> CGContext? { nil }

public typealias CGPathRef = CGPath
public enum CGImagePropertyOrientation: UInt32 {
    case up = 1, upMirrored = 2, down = 3, downMirrored = 4
    case left = 5, leftMirrored = 6, right = 7, rightMirrored = 8
}
public enum CGPathFillRule: Sendable { case winding, evenOdd }
public class CGPath {
    public init() {}
    public init(ellipseIn rect: CGRect, transform: CGAffineTransform? = nil) {}
    public func subtracting(_ other: CGPath, using rule: CGPathFillRule) -> CGPath { self }
    public static func __cgCreateMutable() -> CGPath { CGPath() }
    public init(rect rect: CGRect, transform: CGAffineTransform? = nil) {}
    public init(roundedRect rect: CGRect, cornerWidth: CGFloat, cornerHeight: CGFloat, transform: CGAffineTransform? = nil) {}
    public static func ellipse(in rect: CGRect, transform: CGAffineTransform? = nil) -> CGPath { CGPath() }
    public static func rect(_ rect: CGRect, transform: CGAffineTransform? = nil) -> CGPath { CGPath() }
}
public class CGMutablePath: CGPath {
    public func move(to point: CGPoint) {}
    public func addLine(to point: CGPoint) {}
    public func addCurve(to point: CGPoint, control1: CGPoint, control2: CGPoint) {}
    public func addQuadCurve(to point: CGPoint, control: CGPoint) {}
    public func addEllipse(in rect: CGRect, transform: CGAffineTransform? = nil) {}
    public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool) {}
    public func closeSubpath() {}
    // real API: every path-taking method has a `transform:` sibling; the
    // mutable path exposes the pen position (the koi loop starts at currentPoint)
    public func move(to point: CGPoint, transform: CGAffineTransform) {}
    public func addLine(to point: CGPoint, transform: CGAffineTransform) {}
    public func addQuadCurve(to point: CGPoint, control: CGPoint, transform: CGAffineTransform) {}
    public var currentPoint: CGPoint { .zero }
}
public enum CGPathDrawingMode: UInt32 { case fill = 0, eofFill = 1, stroke = 2, fillStroke = 3 }
extension CGPath {
    public func contains(_ point: CGPoint, using rule: Int = 0, transform: CGAffineTransform? = nil) -> Bool { false }
    public var boundingBox: CGRect { fatalError() }
}
public func CGPathCreateMutable() -> CGMutablePathAlias { CGMutablePathAlias() }
public class CGMutablePathAlias {}

public struct CGVector: Sendable, Equatable {
    public var dx: CGFloat, dy: CGFloat
    public init(dx: CGFloat, dy: CGFloat) { self.dx = dx; self.dy = dy }
}

// QuartzCore surface (re-exported through CoreGraphics for the harness).
// Session 40: the real CA animation surface the pond uses (Tidy/Pond.swift) —
// CALayer is OPEN on macOS (PondTile subclasses it) with the copy initializer
// init(layer:) and the media-time / presentation / KVC members.
public struct CAFrameRateRange { public var minimum: Float; public var maximum: Float; public var preferred: Float; public init(minimum: Float, maximum: Float, preferred: Float) { self.minimum = minimum; self.maximum = maximum; self.preferred = preferred } }
public func CACurrentMediaTime() -> CFTimeInterval { 0 }
public func CGAffineTransformMakeScale(_ sx: CGFloat, _ sy: CGFloat) -> CGAffineTransform { CGAffineTransform(a: sx, b: 0, c: 0, d: sy, tx: 0, ty: 0) }
open class CALayer {
    // Both are designated in the real SDK (CALayer overrides init() in
    // subclasses, e.g. PondTile.init() 0x10022fca8).
    public init() {}
    public init(layer: Any) {}
    public required init?(coder: NSCoder) { nil }
    open func presentation() -> CALayer? { nil }
    open func convertTime(_ t: CFTimeInterval, from layer: CALayer?) -> CFTimeInterval { t }
    open func convert(_ p: CGPoint, to layer: CALayer?) -> CGPoint { p }
    open func value(forKey key: String) -> Any? { nil }
    open func value(forKeyPath keyPath: String) -> Any? { nil }
    open func setValue(_ value: Any?, forKey key: String) {}
    open func setValue(_ value: Any?, forKeyPath keyPath: String) {}
    open func add(_ a: CAAnimation, forKey key: String?) {}
    open func removeAllAnimations() {}
    open func removeAnimation(forKey key: String) {}
    open func action(forKey event: String) -> CAAction? { nil }
    public var frame: CGRect { get { .zero } set { } }
    public var position: CGPoint { get { .zero } set { } }
    public var bounds: CGRect { get { .zero } set { } }
    public var opacity: Float { get { 1 } set { } }
    public var contents: Any? { get { nil } set { } }
    public var speed: Float { get { 1 } set { } }
    public var timeOffset: CFTimeInterval { get { 0 } set { } }
    public var beginTime: CFTimeInterval { get { 0 } set { } }
    // real API surface (macOS 26 SDK): background/gravity/hidden/shadow/transform
    public var backgroundColor: CGColor? { get { nil } set { } }
    public var contentsGravity: CAGravity { get { CAGravity.resize } set { } }
    // real API (CALayerContentsFilter is the String-backed enum; NSNull: CAAction disables an implicit action)
    public var minificationFilter: CALayerContentsFilter { get { .linear } set { } }
    public var actions: [String: CAAction] { get { [:] } set { } }
    public var isHidden: Bool { get { false } set { } }
    public var shadowColor: CGColor? { get { nil } set { } }
    public var shadowOpacity: Float { get { 0 } set { } }
    public var shadowRadius: CGFloat { get { 3 } set { } }
    public var shadowOffset: CGSize { get { .zero } set { } }
    public var shadowPath: CGPath? { get { nil } set { } }
    public var mask: CALayer? { get { nil } set { } }
    public var transform: CATransform3D { get { CATransform3DIdentity } set { } }
    public func setNeedsDisplay() {}
    public func layoutIfNeeded() {}
    public func addSublayer(_ l: CALayer) {}
    public func removeFromSuperlayer() {}
    public func insertSublayer(_ l: CALayer, at index: Int) {}
    public var borderWidth: CGFloat { get { 0 } set { } }
    public var borderColor: CGColor? { get { nil } set { } }
    public var cornerRadius: CGFloat { get { 0 } set { } }
    public var masksToBounds: Bool { get { false } set { } }
    public var contentsScale: CGFloat { get { 1 } set { } }
    public var zPosition: CGFloat { get { 0 } set { } }
    public var name: String? { get { nil } set { } }
    public func insertSublayer(_ l: CALayer, below sibling: CALayer?) {}
    public func insertSublayer(_ l: CALayer, above sibling: CALayer?) {}
    public var sublayers: [CALayer]? { get { nil } set { } }
    public var superlayer: CALayer? { nil }
    public var anchorPoint: CGPoint { get { CGPoint(x: 0.5, y: 0.5) } set { } }
    public var isOpaque: Bool { get { false } set { } }
    public func setAffineTransform(_ t: CGAffineTransform) { transform = CATransform3DMakeAffineTransform(t) }
    public func affineTransform() -> CGAffineTransform { .identity }
    public func setNeedsLayout() {}
    public func layoutSublayers() {}
    public func render(in ctx: CGContext) {}
    public class func layer() -> CALayer { CALayer() }
}
/// The real contentsGravity constants (kCAGravity…); the spellings the
/// source uses must match the macOS SDK's member lookups.
public struct CAGravity: Sendable, Equatable {
    public let rawValue: String
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let center = CAGravity("center")
    public static let top = CAGravity("top")
    public static let bottom = CAGravity("bottom")
    public static let left = CAGravity("left")
    public static let right = CAGravity("right")
    public static let topLeft = CAGravity("topLeft")
    public static let topRight = CAGravity("topRight")
    public static let bottomLeft = CAGravity("bottomLeft")
    public static let bottomRight = CAGravity("bottomRight")
    public static let resize = CAGravity("resize")
    public static let resizeAspect = CAGravity("resizeAspect")
    public static let resizeAspectFill = CAGravity("resizeAspectFill")
}
public struct CATransform3D: Sendable {
    public var m11: CGFloat = 1, m12: CGFloat = 0, m13: CGFloat = 0, m14: CGFloat = 0
    public var m21: CGFloat = 0, m22: CGFloat = 1, m23: CGFloat = 0, m24: CGFloat = 0
    public var m31: CGFloat = 0, m32: CGFloat = 0, m33: CGFloat = 1, m34: CGFloat = 0
    public var m41: CGFloat = 0, m42: CGFloat = 0, m43: CGFloat = 0, m44: CGFloat = 1
    public init() {}
}
public let CATransform3DIdentity = CATransform3D()
public func CATransform3DMakeRotation(_ angle: CGFloat, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { CATransform3D() }
public func CATransform3DScale(_ t: CATransform3D, _ sx: CGFloat, _ sy: CGFloat, _ sz: CGFloat) -> CATransform3D { t }
public func CATransform3DMakeAffineTransform(_ m: CGAffineTransform) -> CATransform3D { CATransform3D() }
public protocol CAAction {}
extension NSNull: @retroactive CAAction {}
public struct CALayerContentsFilter: Hashable, Sendable {
    public static let nearest = CALayerContentsFilter("nearest")
    public static let linear = CALayerContentsFilter("linear")
    public static let trilinear = CALayerContentsFilter("trilinear")
    public let rawValue: String
    public init(_ rawValue: String) { self.rawValue = rawValue }
}
/// CAAnimation and its concrete subclasses (the pond drives CABasicAnimation,
/// CAKeyframeAnimation and CAAnimationGroup; `fillMode`/`calculationMode`/
/// `rotationMode` are the String-backed enums of the real SDK).
public class CAAnimation: NSObject, CAAction {
    public var beginTime: CFTimeInterval = 0
    public var duration: CFTimeInterval = 0
    public var speed: Float = 1
    public var timeOffset: CFTimeInterval = 0
    public var repeatCount: Float = 0
    public var repeatDuration: CFTimeInterval = 0
    public var autoreverses = false
    public var fillMode: CAAnimationFillMode = .removed
    public var timingFunction: CAMediaTimingFunction?
    public var removedOnCompletion = true
    public var preferredFrameRateRange = CAFrameRateRange(minimum: 0, maximum: 0, preferred: 0)
    public func setValue(_ value: Any?, forKey key: String) {}
}
public struct CAAnimationFillMode: RawRepresentable, Sendable, Equatable {
    public let rawValue: String
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let removed = CAAnimationFillMode("removed")
    public static let forwards = CAAnimationFillMode("forwards")
    public static let backwards = CAAnimationFillMode("backwards")
    public static let both = CAAnimationFillMode("both")
    public init(rawValue: String) { self.rawValue = rawValue }
}
public struct CAAnimationCalculationMode: RawRepresentable, Sendable, Equatable {
    public let rawValue: String
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let linear = CAAnimationCalculationMode("linear")
    public static let discrete = CAAnimationCalculationMode("discrete")
    public static let paced = CAAnimationCalculationMode("paced")
    public static let cubic = CAAnimationCalculationMode("cubic")
    public static let cubicPaced = CAAnimationCalculationMode("cubicPaced")
    public init(rawValue: String) { self.rawValue = rawValue }
}
public struct CAAnimationRotationMode: RawRepresentable, Sendable, Equatable {
    public let rawValue: String
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let auto = CAAnimationRotationMode("auto")
    public static let autoReverse = CAAnimationRotationMode("autoReverse")
    public static let rotateAuto = CAAnimationRotationMode("rotateAuto")
    public static let rotateAutoReverse = CAAnimationRotationMode("rotateAutoReverse")
    public init(rawValue: String) { self.rawValue = rawValue }
}
public class CAMediaTimingFunction: NSObject {
    public init(name: CAMediaTimingFunctionName) {}
    public init(controlPoints c0x: Float, _ c0y: Float, _ c1x: Float, _ c1y: Float) {}
}
public struct CAMediaTimingFunctionName: RawRepresentable, Sendable, Equatable {
    public let rawValue: String
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let linear = CAMediaTimingFunctionName("linear")
    public static let easeIn = CAMediaTimingFunctionName("easeIn")
    public static let easeOut = CAMediaTimingFunctionName("easeOut")
    public static let easeInEaseOut = CAMediaTimingFunctionName("easeInEaseOut")
    public static let `default` = CAMediaTimingFunctionName("default")
    public init(rawValue: String) { self.rawValue = rawValue }
}
public class CABasicAnimation: CAAnimation {
    public init(keyPath path: String?) {}
    public var fromValue: Any?
    public var toValue: Any?
    public var byValue: Any?
    public var isAdditive = false
}
public class CAKeyframeAnimation: CAAnimation {
    public init(keyPath path: String?) {}
    public var values: [Any]?
    public var path: CGPath?
    public var keyTimes: [NSNumber]?
    public var timingFunctions: [CAMediaTimingFunction]?
    public var calculationMode: CAAnimationCalculationMode = .linear
    public var rotationMode: CAAnimationRotationMode = .auto
    public var isAdditive = false
}
public class CAAnimationGroup: CAAnimation {
    public var animations: [CAAnimation]?
}
public class CAGradientLayer: CALayer {
    public struct CAGradientLayerType: RawRepresentable, Sendable, Equatable {
        public let rawValue: String
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let axial = CAGradientLayerType("axial")
        public static let radial = CAGradientLayerType("radial")
        public static let conic = CAGradientLayerType("conic")
        public init(rawValue: String) { self.rawValue = rawValue }
    }
    public var type: CAGradientLayerType = .axial
    public var colors: [Any]?
    public var locations: [NSNumber]?
    public var startPoint: CGPoint = CGPoint(x: 0.5, y: 0)
    public var endPoint: CGPoint = CGPoint(x: 0.5, y: 1)
}
public class CAShapeLayer: CALayer {
    public var path: CGPath?
    public var fillColor: CGColor?
    public var strokeColor: CGColor?
    public var lineWidth: CGFloat = 1
}
/// The real CATransaction (explicit transaction scoping around layer edits).
public class CAEmitterLayer: CALayer {}  // FallView's emitter (Tidy/LivingBranch.o)
public class CATransaction {
    public class func begin() {}
    public class func commit() {}
    public class func setDisableActions(_ disable: Bool) {}
    public class func setAnimationDuration(_ dur: CFTimeInterval) {}
    public class func setCompletionHandler(_ handler: @escaping () -> Void) {}
    public class func setCompletionBlock(_ block: (@MainActor @Sendable () -> Void)?) {}
}
public typealias CFTimeInterval = Double
public enum CGLineCap: Int32 { case butt, round, square }
public enum CGLineJoin: Int32 { case miter, round, bevel }
// CGInterpolationQuality in the SDK's CF_ENUM order (bake 0x1002e0a24 passes 3 = medium; isAllButBlank 0x1002e01e8 passes 4 = high)
public enum CGInterpolationQuality: Int32 { case `default` = 0, none = 1, low = 2, medium = 3, high = 4 }
public struct CGBitmapInfo: OptionSet { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let alphaInfoMask = CGBitmapInfo(rawValue: 0x1F)
    public static let byteOrder32Little = CGBitmapInfo(rawValue: 0x2000) }

// CoreFoundation notification surface (harness)
public struct CFNotificationName { public let rawValue: CFString; public init(_ rawValue: CFString) { self.rawValue = rawValue } }
public class CFNotificationCenter {
    public static func getDarwinNotifyCenter() -> CFNotificationCenter { CFNotificationCenter() }
    public func postNotification(_ center: CFNotificationCenter, _ name: CFNotificationName,
                                 _ object: Any?, _ userInfo: Any?, _ deliverImmediately: Bool) {}
}
public func CFNotificationCenterGetDarwinNotifyCenter() -> CFNotificationCenter { CFNotificationCenter() }
public func CFNotificationCenterPostNotification(_ center: CFNotificationCenter, _ name: CFNotificationName,
                                                 _ object: Any?, _ userInfo: Any?, _ deliverImmediately: Bool) {}

public class CGDataProvider {
    public var data: CFDataAlias? { nil }
}
/// CFData for the provider's bytes.
public typealias CFDataAlias = Data
public func CFDataGetBytePtr(_ data: CFDataAlias) -> UnsafePointer<UInt8>? { nil }

// CGPDFDocument (the PDF dictionary/stream C API; Linux's CoreGraphics has no PDF support)
public class CGPDFDocument {
    public init?(_ url: CFURL) { nil }
    public var catalog: CGPDFDictionaryRef? { nil }
}
public typealias CGPDFDictionaryRef = CGPDFDocument
public typealias CGPDFArrayRef = CGPDFDocument
public typealias CGPDFStreamRef = CGPDFDocument
public class CGPDFStringRef {}
public struct CGPDFDataFormat { public static var raw: CGPDFDataFormat { CGPDFDataFormat() } }
public func CGPDFDocumentGetCatalog(_ document: CGPDFDocument) -> CGPDFDictionaryRef? { nil }
public func CGPDFDictionaryGetDictionary(_ dictionary: CGPDFDictionaryRef, _ key: CFString, _ value: UnsafeMutablePointer<CGPDFDictionaryRef?>) -> Bool { false }
public func CGPDFDictionaryGetArray(_ dictionary: CGPDFDictionaryRef, _ key: CFString, _ value: UnsafeMutablePointer<CGPDFArrayRef?>) -> Bool { false }
public func CGPDFDictionaryGetString(_ dictionary: CGPDFDictionaryRef, _ key: CFString, _ value: UnsafeMutablePointer<CGPDFStringRef?>) -> Bool { false }
public func CGPDFDictionaryGetStream(_ dictionary: CGPDFDictionaryRef, _ key: CFString, _ value: UnsafeMutablePointer<CGPDFStreamRef?>) -> Bool { false }
public func CGPDFArrayGetCount(_ array: CGPDFArrayRef) -> Int { 0 }
public func CGPDFArrayGetDictionary(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFDictionaryRef?>) -> Bool { false }
public func CGPDFStringCopyTextString(_ string: CGPDFStringRef) -> CFString? { nil }
public func CGPDFStreamCopyData(_ stream: CGPDFStreamRef, _ format: UnsafeMutablePointer<CGPDFDataFormat>) -> CFData? { nil }
