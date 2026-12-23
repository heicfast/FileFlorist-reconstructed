// TidyCore/VideoReader.swift — what a video shows, says, and where it was taken
import Foundation
import AVFoundation
import Vision
import CoreLocation
import ImageIO
import UniformTypeIdentifiers

public enum VideoReader {

    /// Camera names in metadata, like "iPhone 15 Pro" or "X100V".
    static let cameraNamePattern = "^(?:Apple )?iPhone|iPad|GoPro|DJI|Canon|NIKON|SONY|FUJIFILM|X100V|RaspberryPi"

    /// Film scans and edited exports, whose software betrays them.
    static let filmPattern = "iMovie|Final Cut|Premiere|DaVinci|HandBrake|ffmpeg|FilmLab|Negative Lab"

    /// Social app exports, with their own folders in the metadata.
    static let socialNamePattern = "Instagram|TikTok|Snapchat|WhatsApp|Telegram|CapCut"

    /// Everything one video said and showed, read once from its asset.
    public static func read(_ facts: FileFacts) async throws -> FileContent {
        let asset = AVURLAsset(url: facts.url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        guard let seconds = try? await asset.load(.duration).seconds, seconds > 0 else {
            return await unopenable(facts)
        }
        var content = await look(at: asset, seconds: seconds)
        content.duration = seconds
        if let where_ = try? await whereTaken(asset) {
            content.taken = where_.taken
            content.latitude = where_.latitude
            content.longitude = where_.longitude
        }
        if let maker = try? await camera(of: asset) { content.camera = maker }
        if let tool = try? await software(of: asset) { content.software = tool }
        return content
    }

    /// What a video shows at a spread of frames, without its length or metadata.
    public static func look(at asset: AVURLAsset, seconds: Double) async -> FileContent {
        let marks: [Double] = stride(from: 0.0, to: max(seconds, 0.1), by: max(seconds / 5, 0.5)).map { $0 }
        let looks = await withTaskGroup(of: (Int, FrameLook).self) { group in
            for (index, mark) in marks.enumerated() {
                group.addTask {
                    let frame = await frame(at: mark, from: asset) ?? await frame(at: mark, from: asset)
                    guard let shot = frame else { return (index, FrameLook(close: false, lines: nil, labels: [], faces: [])) }
                    return (index, await lookClosely(at: shot, close: false))
            }
            }
            var looks = Array(repeating: FrameLook(close: false, lines: nil, labels: [], faces: []), count: marks.count)
            for await (index, look) in group { looks[index] = look }
            return looks
        }
        var content = FileContent()
        content.imageLabels = looks.flatMap { $0.labels }
        content.text = looks.compactMap(\.lines).flatMap { $0 }.joined(separator: " ")
        content.faceCount = looks.map { $0.faces.count }.max() ?? 0
        content.largestFace = looks.flatMap { $0.faces }.max() ?? 0
        return content
    }

    /// A file that couldn't be opened as video at all.
    public static func unopenable(_ facts: FileFacts) async -> FileContent {
        FileContent()
    }

    /// What one frame shows: its labels, faces, and printed lines.
    static func lookClosely(at image: CGImage, close: Bool) async -> FrameLook {
        let labels = await Vision.labels(in: image, close: close) ?? []
        let faces = await Vision.faces(in: image) ?? []
        let lines = close ? await Vision.lines(in: image) : nil
        return FrameLook(close: close, lines: lines, labels: labels.map(\.name), faces: faces)
    }

    /// One frame at a moment of an asset, decoded through AVAssetReader.
    static func frame(at seconds: Double, from asset: AVURLAsset) async -> CGImage? {
        guard let track = try? await asset.loadTracks(withMediaType: .video).first else { return nil }
        guard let size = try? await track.load(.naturalSize) else { return nil }
        guard let reader = try? AVAssetReader(asset: asset) else { return nil }
        reader.timeRange = CMTimeRange(start: CMTime(seconds: seconds, preferredTimescale: 600), duration: CMTime(seconds: 0.01, preferredTimescale: 600))
        guard let output = AVAssetReaderVideoCompositionOutput(videoTracks: [track], videoSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]) as? AVAssetReaderOutput else { return nil }
        reader.add(output)
        guard reader.startReading() else { return nil }
        defer { reader.cancelReading() }
        guard let buffer = output.copyNextSampleBuffer() else { return nil }
        return imageFrom(buffer)
    }

    /// A CGImage from one sample buffer, flipped the way video frames come.
    static func imageFrom(_ sample: CMSampleBuffer) -> CGImage? {
        guard let pixels = CMSampleBufferGetImageBuffer(sample) as? CVPixelBuffer else { return nil }
        return CGImage(pixel: pixels)
    }

    /// Where and when a video was taken, from its metadata items.
    static func whereTaken(_ asset: AVURLAsset) async throws -> (taken: Date?, latitude: Double?, longitude: Double?) {
        let items = try await asset.loadMetadata(for: [AVMetadataIdentifier.quickTimeMetadataLocationISO6709,
                                                        AVMetadataIdentifier("iso/isom:mdta/com.apple.quicktime.location.ISO6709")])
        guard let text = items.first?.stringValue ?? items.first?.dataValue.map({ String(data: $0, encoding: .ascii) }) else {
            return (nil, nil, nil)
        }
        return (nil, parse(latitudeFrom: text), parse(longitudeFrom: text))
    }

    /// Which camera made a video, from its maker metadata.
    static func camera(of asset: AVURLAsset) async throws -> String? {
        let items = try await asset.loadMetadata(for: [AVMetadataIdentifier.quickTimeMetadataMake,
                                                       AVMetadataIdentifier("iso/isom:mdta/com.apple.quicktime.make")])
        let maker = items.compactMap(\.stringValue).first
        return maker?.range(of: cameraNamePattern, options: .regularExpression) != nil ? maker : nil
    }

    /// Which software produced a video, from its tools metadata.
    static func software(of asset: AVURLAsset) async throws -> String? {
        let items = try await asset.loadMetadata(for: [AVMetadataIdentifier.quickTimeMetadataSoftware])
        return items.compactMap(\.stringValue).first
    }

    /// Latitude out of an ISO-6709 location string like "+52.3740-004.8833/".
    static func parse(latitudeFrom text: String) -> Double? {
        let pieces = text.split(separator: "/").first ?? ""
        let match = pieces.range(of: #"[+-]\d+\.\d+"#, options: .regularExpression)
        return match.flatMap { Double(pieces[$0]) }
    }

    /// Longitude out of an ISO-6709 location string.
    static func parse(longitudeFrom text: String) -> Double? {
        let pieces = text.split(separator: "/").first ?? ""
        let matches = pieces.ranges(of: #"[+-]\d+\.\d+"#)
        return matches.count > 1 ? Double(pieces[matches[1]]) : nil
    }
}

/// What one frame of video showed when looked at closely.
public struct FrameLook: Sendable {
    public var close: Bool
    public var lines: [String]?
    public var labels: [String]
    public var faces: [Double]

    public init(close: Bool, lines: [String]?, labels: [String], faces: [Double]) {
        self.close = close
        self.lines = lines
        self.labels = labels
        self.faces = faces
    }
}

extension CGImage {
    /// A CGImage from a pixel buffer, for frames that came out of a reader.
    init?(pixel buffer: CVPixelBuffer) {
        guard let image = CIContext().createCGImage(CIImage(cvPixelBuffer: buffer), from: CIImage(cvPixelBuffer: buffer).extent) else { return nil }
        self = image
    }
}

extension Vision {
    /// What a frame shows, as classified labels with their confidences.
    static func labels(in image: CGImage, close: Bool) async -> [(name: String, confidence: Float)]? {
        let request = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do { try handler.perform([request]) } catch { return nil }
        let observations = request.results ?? []
        let wanted = observations.prefix(close ? 10 : 5).map { (name: $0.identifier, confidence: $0.confidence) }
        return wanted
    }

    /// The sizes of faces in a frame, as fractions of the image.
    static func faces(in image: CGImage) async -> [Double]? {
        let request = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do { try handler.perform([request]) } catch { return nil }
        let observations = request.results ?? []
        return observations.map { Double($0.boundingBox.width * $0.boundingBox.height) }
    }

    /// Lines of text visible in a frame, read when looked at closely.
    static func lines(in image: CGImage) async -> [String]? {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do { try handler.perform([request]) } catch { return nil }
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
    }
}


public struct Streamed {
    public var start: Double
    public var text: String
}

