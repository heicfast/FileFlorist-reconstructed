// AVFoundation stub (local typecheck harness only — never shipped).
// Signatures from the original binary's GOT imports + standard AVFoundation API.
import Foundation
@_exported import CoreGraphics
@_exported import CoreImage

public struct CMTime: Sendable {
    public var seconds: Double { fatalError() }
    public init(seconds: Double, preferredTimescale: Int32) { fatalError() }
    public init(value: Int64, timescale: Int32) { fatalError() }
    public static let zero = CMTime(seconds: 0, preferredTimescale: 600)
    /// SDK shape: kCMTimePositiveInfinity / kCMTimeNegativeInfinity (PlayerView.makeNSView seeks with .positiveInfinity).
    public static let positiveInfinity = CMTime(seconds: .infinity, preferredTimescale: 600)
    public static let negativeInfinity = CMTime(seconds: -.infinity, preferredTimescale: 600)
}
public struct CMTimeRange: Sendable {
    public var start: CMTime
    public var end: CMTime { fatalError() }
    public init(start: CMTime, duration: CMTime) { fatalError() }
}
public struct CMTimeMapping: Sendable {}

public typealias AVAudioFramePosition = Int64
public typealias AVAudioFrameCount = UInt32
public typealias AVAudioChannelCount = UInt32

public class AVAudioFormat: @unchecked Sendable {
    public var sampleRate: Double { fatalError() }
    public var channelCount: AVAudioChannelCount { fatalError() }
    public var isInterleaved: Bool { fatalError() }
    public var commonFormat: AVAudioCommonFormat { fatalError() }
}
public struct AVAudioCommonFormat: Sendable, Equatable {
    public static let pcmFormatFloat32 = AVAudioCommonFormat()
    public static let pcmFormatFloat64 = AVAudioCommonFormat()
}
public class AVAudioFile: @unchecked Sendable {
    public var url: URL { fatalError() }
    public var processingFormat: AVAudioFormat { fatalError() }
    public var length: AVAudioFramePosition { fatalError() }
    public var framePosition: AVAudioFramePosition {
        get { fatalError() } set { fatalError() }
    }
    public init(forReading url: URL) throws { fatalError() }
    public func read(into buffer: AVAudioPCMBuffer) throws { fatalError() }
}
public class AVAudioPCMBuffer: @unchecked Sendable {
    public var frameLength: AVAudioFrameCount { get { fatalError() } set { fatalError() } }
    public init?(pcmFormat: AVAudioFormat, frameCapacity: AVAudioFrameCount) { fatalError() }
}

// async property loading (AVAsyncProperty shape — statics on constrained extensions)
public struct AVAsyncProperty<Owner, Value> {}
public class AVAsset: Sendable {
    public func load<Value>(_ property: AVAsyncProperty<AVAsset, Value>) async throws -> Value { fatalError() }
    public func loadTracks(withMediaType type: AVMediaType) async throws -> [AVAssetTrack] { fatalError() }
}
extension AVAsyncProperty where Owner == AVAsset, Value == [AVMetadataItem] {
    public static var metadata: AVAsyncProperty<AVAsset, [AVMetadataItem]> { fatalError() }
    public static var commonMetadata: AVAsyncProperty<AVAsset, [AVMetadataItem]> { fatalError() }
}
extension AVAsyncProperty where Owner == AVAsset, Value == AVMetadataItem? {
    public static var creationDate: AVAsyncProperty<AVAsset, AVMetadataItem?> { fatalError() }
}
extension AVAsyncProperty where Owner == AVAsset, Value == CMTime {
    public static var duration: AVAsyncProperty<AVAsset, CMTime> { fatalError() }
}
extension AVAsyncProperty where Owner == AVAssetTrack, Value == CGSize {
    public static var naturalSize: AVAsyncProperty<AVAssetTrack, CGSize> { fatalError() }
}
extension AVAsyncProperty where Owner == AVAssetTrack, Value == CGAffineTransform {
    public static var preferredTransform: AVAsyncProperty<AVAssetTrack, CGAffineTransform> { fatalError() }
}
public final class AVURLAsset: AVAsset {
    public init(url: URL, options: [String: Any]? = nil) { fatalError() }
    /// SDK shape: `var url: URL { get }` (non-optional on the real class; PlayerView.updateNSView reads it).
    public var url: URL { get { URL(fileURLWithPath: "/") } }
}
public class AVAssetTrack: Sendable {
    public var naturalSize: CGSize { fatalError() }
    public var preferredTransform: CGAffineTransform { fatalError() }
    public func load<Value>(_ property: AVAsyncProperty<AVAssetTrack, Value>) async throws -> Value { fatalError() }
}
public struct AVMediaType: Sendable, Hashable {
    public static let video = AVMediaType()
    public static let audio = AVMediaType()
}
public let AVMediaTypeVideo = AVMediaType.video
public let AVMediaTypeAudio = AVMediaType.audio

public class AVMetadataItem: Sendable {
    public func load(_ property: AVAsyncProperty<AVMetadataItem, String?>) async throws -> String? { fatalError() }
    public func load(_ property: AVAsyncProperty<AVMetadataItem, Data?>) async throws -> Data? { fatalError() }
    public func load(_ property: AVAsyncProperty<AVMetadataItem, Date?>) async throws -> Date? { fatalError() }
}
extension AVMetadataItem {
    public func load<Value>(_ property: AVAsyncProperty<AVMetadataItem, Value>) async throws -> Value { fatalError() }
    public class func metadataItems(from metadataItems: [AVMetadataItem],
                                    filteredByIdentifier metadataIdentifier: AVMetadataIdentifier) -> [AVMetadataItem] { fatalError() }
}
extension AVAsyncProperty where Owner == AVMetadataItem, Value == String? {
    public static var stringValue: AVAsyncProperty<AVMetadataItem, String?> { fatalError() }
}
extension AVAsyncProperty where Owner == AVMetadataItem, Value == Data? {
    public static var dataValue: AVAsyncProperty<AVMetadataItem, Data?> { fatalError() }
}
extension AVAsyncProperty where Owner == AVMetadataItem, Value == Date? {
    public static var dateValue: AVAsyncProperty<AVMetadataItem, Date?> { fatalError() }
}
// AVMetadataIdentifier (SDK struct; rawValue is the reverse-DNS key)
public struct AVMetadataIdentifier: Hashable, Sendable {
    public let rawValue: String
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let commonIdentifierLocation = AVMetadataIdentifier("com.apple.quicktime.location.ISO6706")
    public static let iTunesMetadataUserComment = AVMetadataIdentifier("com.apple.iTunes.userComment")
}
public let AVMetadataCommonIdentifierArtist = "AVMetadataCommonIdentifierArtist"
public let AVMetadataCommonIdentifierMake = "AVMetadataCommonIdentifierMake"
public let AVMetadataCommonIdentifierSoftware = "AVMetadataCommonIdentifierSoftware"
public let AVMetadataCommonIdentifierLocation = "AVMetadataCommonIdentifierLocation"
public let AVURLAssetPreferPreciseDurationAndTimingKey = "AVURLAssetPreferPreciseDurationAndTimingKey"

public class AVAssetReader: @unchecked Sendable {
    public init(asset: AVAsset) throws { fatalError() }
    public var timeRange: CMTimeRange { get { fatalError() } set { fatalError() } }
    public func add(_ output: AVAssetReaderOutput) { fatalError() }
    public func startReading() -> Bool { fatalError() }
    public func cancelReading() { fatalError() }
}
public class AVAssetReaderOutput: @unchecked Sendable {
    public func copyNextSampleBuffer() -> CMSampleBuffer? { fatalError() }
}
public final class AVAssetReaderTrackOutput: AVAssetReaderOutput {
    public init(track: AVAssetTrack, outputSettings: [String: Any]?) { fatalError() }
}
public final class AVAssetReaderVideoCompositionOutput: AVAssetReaderOutput {
    public init(videoTracks: [AVAssetTrack], videoSettings: [String: Any]?) { fatalError() }
}
public let kCVPixelBufferPixelFormatTypeKey = "kCVPixelBufferPixelFormatTypeKey"
public typealias CVPixelBufferPool = NSObject
public let noErr: Int32 = 0
public struct CVPixelBufferLockFlags: OptionSet { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public func CVPixelBufferPoolCreatePixelBuffer(_ allocator: UnsafeMutableRawPointer?, _ pool: CVPixelBufferPool, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> Int32 { 0 }
public func CVPixelBufferLockBaseAddress(_ buffer: CVPixelBuffer, _ flags: CVPixelBufferLockFlags) -> Int32 { 0 }
public func CVPixelBufferUnlockBaseAddress(_ buffer: CVPixelBuffer, _ flags: CVPixelBufferLockFlags) -> Int32 { 0 }
public func CVPixelBufferGetBaseAddress(_ buffer: CVPixelBuffer) -> UnsafeMutableRawPointer? { nil }
public func CVPixelBufferGetBytesPerRow(_ buffer: CVPixelBuffer) -> Int { 0 }

// The reel writer (HighlightReel.make).
public struct AVFileType: Hashable, Sendable { public let rawValue: String; public init(_ rawValue: String) { self.rawValue = rawValue } }
extension AVFileType { public static let mp4 = AVFileType("mp4") }
public struct AVVideoCodecType: Hashable, Sendable { public let rawValue: String; public init(_ rawValue: String) { self.rawValue = rawValue } }
public let AVVideoCodecTypeH264 = AVVideoCodecType("avc1")
extension AVVideoCodecType { public static let h264 = AVVideoCodecTypeH264 }
public let AVVideoCodecKey = "AVVideoCodecKey"
public let AVVideoWidthKey = "AVVideoWidthKey"
public let AVVideoHeightKey = "AVVideoHeightKey"
public let AVVideoCompressionPropertiesKey = "AVVideoCompressionPropertiesKey"
public let AVVideoAverageBitRateKey = "AVVideoAverageBitRateKey"
public let AVVideoExpectedSourceFrameRateKey = "AVVideoExpectedSourceFrameRateKey"
public enum AVAssetWriterStatus: Int { case unknown = 0, writing = 1, completed = 2, failed = 3, cancelled = 4 }
public class AVAssetWriter: @unchecked Sendable {
    public init(outputURL: URL, fileType: AVFileType) throws { fatalError() }
    public func add(_ input: AVAssetWriterInput) { fatalError() }
    public func startWriting() -> Bool { fatalError() }
    public func startSession(atSourceTime time: CMTime) { fatalError() }
    public func cancelWriting() { fatalError() }
    public func finishWriting(completionHandler: @Sendable @escaping () -> Void) { fatalError() }
    public var status: AVAssetWriterStatus { .unknown }
    public var error: Error? { nil }
}
public class AVAssetWriterInput: @unchecked Sendable {
    public init(mediaType: AVMediaType, outputSettings: [String: Any]?) { fatalError() }
    public var expectsMediaDataInRealTime: Bool { get { false } set { } }
    public var isReadyForMoreMediaData: Bool { true }
    public func markAsFinished() { fatalError() }
}
public class AVAssetWriterInputPixelBufferAdaptor: @unchecked Sendable {
    public init(assetWriterInput: AVAssetWriterInput, sourcePixelBufferAttributes: [String: Any]?) { fatalError() }
    public var pixelBufferPool: CVPixelBufferPool? { nil }
    public func append(_ pixelBuffer: CVPixelBuffer, withPresentationTime time: CMTime) -> Bool { false }
}
public let kCVPixelFormatType_32BGRA: UInt32 = 0x42475241
public let kCVPixelBufferWidthKey = "kCVPixelBufferWidthKey"
public let kCVPixelBufferHeightKey = "kCVPixelBufferHeightKey"

public struct CMSampleBuffer {
    public var dataBuffer: Data? { fatalError() }
}
public func CMSampleBufferGetImageBuffer(_ s: CMSampleBuffer) -> CVPixelBuffer? { fatalError() }

public class AVAssetImageGenerator: @unchecked Sendable {
    public init(asset: AVAsset) { fatalError() }
    public var appliesPreferredTrackTransform: Bool { get { fatalError() } set { fatalError() } }
    public var requestedTimeToleranceBefore: CMTime { get { fatalError() } set { fatalError() } }
    public var requestedTimeToleranceAfter: CMTime { get { fatalError() } set { fatalError() } }
    public var maximumSize: CGSize { get { fatalError() } set { fatalError() } }
    public func copyCGImage(at requestedTime: CMTime, actualTime: UnsafeMutablePointer<CMTime>?) throws -> CGImage { fatalError() }
    public func generateCGImageAsynchronously(for requestedTime: CMTime, completionHandler: @Sendable @escaping (CGImage?, CMTime?, Error?) -> Void) { fatalError() }
    public func image(at requestedTime: CMTime) async throws -> (image: CGImage, actualTime: CMTime) { fatalError() }
    public func generateCGImage(for requestedTime: CMTime) async throws -> (CGImage, CMTime) { fatalError() }
    // real API (macOS 13): Images is an AsyncSequence that is its own iterator
    // with a non-throwing next(); its Element is a frozen enum whose accessors
    // throw (images/element: success(requestedTime:image:actualTime:) /
    // failure(requestedTime:error:)). VideoReader.look calls the image getter
    // ($sSo21AVAssetImageGeneratorC12AVFoundationE6ImagesV7ElementO5image…,
    // 0x1005d9d8c) then actualTime (…10actualTime…, 0x1005da0b8), each followed
    // by swift_errorRelease on the error path, and the protocol's next()
    // dispatch thunk at 0x1005da2c4.
    public struct Images: AsyncSequence, AsyncIteratorProtocol {
        public enum Element {
            case success(requestedTime: CMTime, image: CGImage, actualTime: CMTime)
            case failure(requestedTime: CMTime, error: any Error)
            public var image: CGImage {
                get throws { guard case .success(_, let image, _) = self else { throw _FFFailure() }; return image }
            }
            public var requestedTime: CMTime {
                get throws { guard case .success(let requested, _, _) = self else { throw _FFFailure() }; return requested }
            }
            public var actualTime: CMTime {
                get throws { guard case .success(_, _, let actual) = self else { throw _FFFailure() }; return actual }
            }
        }
        private struct _FFFailure: Error {}
        public init() {}
        public func makeAsyncIterator() -> Images { self }
        public mutating func next() async -> Element? { fatalError() }
    }
    public func images(for times: [CMTime]) -> Images { fatalError() }
}


// MARK: - Playback (Viewer.swift's PlayerView evidence)
public class AVPlayerItem: Sendable {
    public var asset: AVAsset { get { fatalError() } }
    public init(url: URL) { fatalError() }
}
public class AVPlayer: Sendable {
    public var currentItem: AVPlayerItem? { get { fatalError() } }
    public init(url: URL) { fatalError() }
    public func play() { fatalError() }
    public func pause() { fatalError() }
    public func seek(to time: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime) { fatalError() }
}
