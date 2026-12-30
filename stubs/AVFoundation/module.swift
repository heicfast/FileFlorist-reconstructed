// AVFoundation stub (local typecheck harness only — never shipped).
// Signatures from the original binary's GOT imports + standard AVFoundation API.
import Foundation
@_exported import CoreGraphics
@_exported import CoreImage

public struct CMTime: Sendable {
    public var seconds: Double { fatalError() }
    public init(seconds: Double, preferredTimescale: Int32) { fatalError() }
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
public let kCVPixelFormatType_32BGRA = 32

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
}

public typealias AVFileType = String
public let AVFileTypeMPEG4: AVFileType = "m4v"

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
