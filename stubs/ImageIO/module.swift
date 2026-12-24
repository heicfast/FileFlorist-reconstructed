// stub module ImageIO (local typecheck harness only — never shipped)
@_exported import CoreGraphics

public typealias CGImageDestination = ImageDestination
public class ImageDestination {
    public static func createWithURL(_ url: CFURL, type: String, count: Int) -> ImageDestination? { nil }
    public func addImage(_ image: CGImage) {}
    public func finalize_() {}
}
public func CGImageDestinationCreateWithURL(_ url: CFURL, _ type: CFString, _ count: Int, _ options: CFDictionary? = nil) -> ImageDestination? { nil }
public func CGImageDestinationAddImage(_ dest: ImageDestination, _ image: CGImage, _ props: CFDictionary?) {}
public func CGImageDestinationFinalize(_ dest: ImageDestination) {}
public typealias CGImageSource = ImageSource
public class ImageSource {
    public static func createWithURL(_ url: CFURL, options: CFDictionary?) -> ImageSource? { nil }
    public func image(at index: Int) -> CGImage? { nil }
    public var count: Int { 0 }
}
public func CGImageSourceCreateWithURL(_ url: CFURL, _ options: CFDictionary?) -> ImageSource? { nil }
public func CGImageSourceCreateImageAtIndex(_ src: ImageSource, _ index: Int, _ options: CFDictionary?) -> CGImage? { nil }
public func CGImageSourceGetCount(_ src: ImageSource) -> Int { 0 }
public func CGImageSourceCopyTypeIdentifiers() -> [String] { [] }
