// Vision stub (local typecheck harness only — never shipped).
import Foundation
@_exported import CoreGraphics
@_exported import ImageIO

public class VNRequest {
    public init() {}
    public var recognitionLevel: VNRequestTextRecognitionLevel { get { fatalError() } set { fatalError() } }
    public var recognitionLanguages: [String] { get { fatalError() } set { fatalError() } }
    public var usesLanguageCorrection: Bool { get { fatalError() } set { fatalError() } }
}
public enum VNRequestTextRecognitionLevel: Sendable {
    case fast
    case accurate
}
public class VNRecognizeTextRequest: VNRequest {
    public var automaticallyDetectsLanguage: Bool { get { fatalError() } set { fatalError() } }
    public var results: [VNRecognizedTextObservation]? { fatalError() }
}
public class VNImageRequestHandler {
    public init(cgImage: CGImage, options: [String: Any] = [:]) { fatalError() }
    public init(url: URL, options: [String: Any] = [:]) { fatalError() }
    public func perform(_ requests: [VNRequest]) throws { fatalError() }
}
public class VNObservation {}
public class VNRecognizedTextObservation: VNObservation {
    public func topCandidates(_ n: Int) -> [VNRecognizedText] { fatalError() }
}
public class VNRecognizedText {
    public var string: String { fatalError() }
    public var boundingBox: CGRect { fatalError() }
    public var confidence: Float { fatalError() }
}
public class VNRectangleObservation: VNObservation {
    public var boundingBox: CGRect { fatalError() }
}
public class VNClassificationObservation: VNObservation {
    public var identifier: String { fatalError() }
    public var confidence: Float { fatalError() }
}
public class VNClassifyImageRequest: VNRequest {
    public var results: [VNClassificationObservation]? { fatalError() }
}
public class VNGenerateFaceLandmarksRequest: VNRequest {}
public class VNDetectFaceRectanglesRequest: VNRequest {
    public var results: [VNRectangleObservation]? { fatalError() }
}
public class FeaturePrintObservation: NSObject, NSSecureCoding, Codable {
    public func distance(to other: FeaturePrintObservation) throws -> Float { fatalError() }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) {}
    public required init?(coder: NSCoder) { nil }
    public required init(from decoder: Decoder) throws {}
    public func encode(to encoder: Encoder) throws {}
}
public struct AestheticsScoresObservation {
    public var overallScore: Float
    public var isUtility: Bool
}
public struct CalculateImageAestheticsScoresRequest {
    public init() {}
    public func perform(on url: URL, orientation: CGImagePropertyOrientation?) async throws -> AestheticsScoresObservation {
        fatalError()
    }
}
public struct GenerateImageFeaturePrintRequest {
    public init() {}
    public func perform(on url: URL, orientation: CGImagePropertyOrientation?) async throws -> FeaturePrintObservation {
        fatalError()
    }
}
