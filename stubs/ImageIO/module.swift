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
public func CGImageSourceCopyPropertiesAtIndex(_ src: ImageSource, _ index: Int, _ options: CFDictionary?) -> CFDictionary? { nil }
public let kCGImagePropertyExifDictionary: CFString = "{Exif}"
public let kCGImagePropertyTIFFDictionary: CFString = "{TIFF}"
public let kCGImagePropertyGPSDictionary: CFString = "{GPS}"
public let kCGImagePropertyTIFFDateTime: CFString = "DateTime"
public let kCGImagePropertyExifDateTimeOriginal: CFString = "DateTimeOriginal"
public let kCGImagePropertyExifOffsetTimeOriginal: CFString = "OffsetTimeOriginal"
public let kCGImagePropertyExifUserComment: CFString = "UserComment"
public let kCGImagePropertyTIFFModel: CFString = "Model"
public let kCGImagePropertyTIFFSoftware: CFString = "Software"
public let kCGImagePropertyGPSLatitude: CFString = "Latitude"
public let kCGImagePropertyGPSLatitudeRef: CFString = "LatitudeRef"
public let kCGImagePropertyGPSLongitude: CFString = "Longitude"
public let kCGImagePropertyGPSLongitudeRef: CFString = "LongitudeRef"
public func CGImageSourceCreateWithData(_ data: CFData, _ options: CFDictionary?) -> ImageSource? { nil }
// thumbnail options + the thumbnail call (EventCover.icon)
public let kCGImageSourceThumbnailMaxPixelSize: CFString = "kCGImageSourceThumbnailMaxPixelSize"
public let kCGImageSourceCreateThumbnailFromImageAlways: CFString = "kCGImageSourceCreateThumbnailFromImageAlways"
public let kCGImageSourceCreateThumbnailWithTransform: CFString = "kCGImageSourceCreateThumbnailWithTransform"
public func CGImageSourceCreateThumbnailAtIndex(_ source: ImageSource, _ index: Int, _ options: CFDictionary?) -> CGImage? { nil }
