// CoreImage stub (local typecheck harness only — never shipped).
import Foundation
@_exported import ImageIO
@_exported import CoreGraphics

public typealias CVPixelBuffer = AVFoundationStubPixelBuffer
public final class AVFoundationStubPixelBuffer {}
public class CIImage {
    public init(cvPixelBuffer: CVPixelBuffer) { fatalError() }
    public init(cgImage: CGImage) { fatalError() }
    public init?(data: Data) { nil }
    public var extent: CGRect { fatalError() }
    public func oriented(_ orientation: CGImagePropertyOrientation) -> CIImage { fatalError() }
    public func transformed(by t: CGAffineTransform) -> CIImage { fatalError() }
    public func cropped(to rect: CGRect) -> CIImage { fatalError() }
    public func applyingFilter(_ name: String, parameters: [String: Any]) -> CIImage { fatalError() }
}
public class CIContext {
    public init(options: [String: Any]? = nil) { fatalError() }
    public func createCGImage(_ image: CIImage, from rect: CGRect) -> CGImage? { fatalError() }
    public func writeJPEGRepresentation(of image: CIImage, to url: URL, colorSpace: Int?, options: [CIImageRepresentationOption: Any]) throws { fatalError() }
}
public struct CIImageRepresentationOption: Hashable, Sendable, RawRepresentable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
}
