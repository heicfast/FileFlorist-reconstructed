// QuickLookThumbnailing stub (local typecheck harness only — never shipped).
import Foundation
@_exported import CoreGraphics

public class QLThumbnailGenerator {
    public static let shared = QLThumbnailGenerator()
    public class Request {
        public init(fileAt url: URL, size: CGSize, scale: CGFloat, representationTypes: QLThumbnailGenerator.RequestRepresentationType) {}
    }
    public struct RequestRepresentationType: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let all: QLThumbnailGenerator.RequestRepresentationType = [.icon, .lowResThumbnail, .thumbnail]
        public static let icon = QLThumbnailGenerator.RequestRepresentationType(rawValue: 1 << 0)
        public static let lowResThumbnail = QLThumbnailGenerator.RequestRepresentationType(rawValue: 1 << 1)
        public static let thumbnail = QLThumbnailGenerator.RequestRepresentationType(rawValue: 1 << 2)
    }
    public class Representation {
        public var cgImage: CGImage? { fatalError() }
        public var nsImage: AnyObject? { fatalError() }
    }
    public func generateBestRepresentation(for request: QLThumbnailGenerator.Request,
                                           completion: @escaping (QLThumbnailGenerator.Representation?, Error?) -> Void) {}
    public func generateRepresentations(for request: QLThumbnailGenerator.Request,
                                        update: @escaping (QLThumbnailGenerator.Representation?, Error?, QLThumbnailGeneratorRepresentationScale) -> Void) {}
}
public struct QLThumbnailGeneratorRepresentationScale: Sendable {
    public static let first = QLThumbnailGeneratorRepresentationScale()
    public static let `default` = QLThumbnailGeneratorRepresentationScale()
    public static let retina = QLThumbnailGeneratorRepresentationScale()
}
public typealias QLThumbnailGeneratorRepresentationType = QLThumbnailGenerator.RequestRepresentationType
public typealias QLThumbnailRepresentationScale = QLThumbnailGeneratorRepresentationScale
