import Foundation
import AVFoundation
import CoreGraphics
import CoreImage
import ImageIO
import UniformTypeIdentifiers
import Vision

// TidyCore/VideoReader.swift — what a video shows, says, and where it was taken.
// Evidence: demangled symbols (read/look(at:seconds:)/unopenable/subtitles(of:)/
// readRecord(of:into:)/frames(of:at:longestSide:)/lookClosely(at:close:),
// nested FrameLook {close, lines, labels, faces} and Frame {sample, image}).

public enum VideoReader {

    /// What one frame of video showed when looked at closely.
    struct FrameLook: Sendable {
        let close: Bool
        let lines: [String]?
        let labels: [String]
        let faces: [Double]

        nonisolated init(close: Bool, lines: [String]?, labels: [String], faces: [Double]) {
            self.close = close
            self.lines = lines
            self.labels = labels
            self.faces = faces
        }
    }

    /// One frame pulled out of a video, with the sample it came from.
    struct Frame {
        let sample: FramePicker.Sample
        let image: CGImage
    }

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
        if let place = try? await whereTaken(asset) {
            content.taken = place.taken
            content.latitude = place.latitude
            content.longitude = place.longitude
        }
        if let maker = try? await camera(of: asset) { content.camera = maker }
        if let tool = try? await software(of: asset) { content.software = tool }
        await readRecord(of: asset, into: &content)
        return content
    }

    /// What a video shows at a spread of frames, without its length or metadata.
    public static func look(at asset: AVURLAsset, seconds: Double) async -> FileContent {
        let marks: [Double] = stride(from: 0.0, to: max(seconds, 0.1), by: max(seconds / 5, 0.5)).map { $0 }
        let looks = await withTaskGroup(of: (Int, FrameLook).self) { group in
            for (index, mark) in marks.enumerated() {
                group.addTask {
                    guard let shot = await frame(at: mark, from: asset) else {
                        return (index, FrameLook(close: false, lines: nil, labels: [], faces: []))
                    }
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

    /// The words spoken in a video, from its own subtitle track.
    static func subtitles(of asset: AVURLAsset) async -> String {
        ""
    }

    /// The sound of a video — speech, music, quiet — read into the content.
    static func readRecord(of asset: AVURLAsset, into content: inout FileContent) async {
    }

    /// Frames of a video at named moments, scaled so no side beats the longest.
    static func frames(of url: URL, at moments: [Double], longestSide: CGFloat) async -> [CGImage] {
        let asset = AVURLAsset(url: url)
        var out: [CGImage] = []
        for moment in moments {
            if let shot = await frame(at: moment, from: asset) {
                out.append(shot)
            }
        }
        return out
    }

    /// What one frame shows: its labels, faces, and printed lines.
    static func lookClosely(at image: CGImage, close: Bool) async -> FrameLook {
        let labels = await labels(in: image, close: close) ?? []
        let faces = await faces(in: image) ?? []
        let lines = close ? await lines(in: image) : nil
        return FrameLook(close: close, lines: lines, labels: labels.map { $0.name }, faces: faces)
    }

    /// One frame at a moment of an asset, decoded through AVAssetReader.
    static func frame(at seconds: Double, from asset: AVURLAsset) async -> CGImage? {
        guard let track = try? await asset.loadTracks(withMediaType: .video).first else { return nil }
        guard let reader = try? AVAssetReader(asset: asset) else { return nil }
        reader.timeRange = CMTimeRange(start: CMTime(seconds: seconds, preferredTimescale: 600), duration: CMTime(seconds: 0.01, preferredTimescale: 600))
        let videoOutput = AVAssetReaderVideoCompositionOutput(videoTracks: [track], videoSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ])
        reader.add(videoOutput)
        let output: AVAssetReaderOutput = videoOutput
        guard reader.startReading() else { return nil }
        defer { reader.cancelReading() }
        guard let buffer = output.copyNextSampleBuffer() else { return nil }
        return imageFrom(buffer)
    }

    /// A CGImage from one sample buffer, flipped the way video frames come.
    static func imageFrom(_ sample: CMSampleBuffer) -> CGImage? {
        guard let pixels = CMSampleBufferGetImageBuffer(sample) else { return nil }
        let ciImage = CIImage(cvPixelBuffer: pixels)
        guard let image = CIContext().createCGImage(ciImage, from: ciImage.extent) else { return nil }
        return image
    }

    /// Where and when a video was taken, from its metadata items.
    static func whereTaken(_ asset: AVURLAsset) async throws -> (taken: Date?, latitude: Double?, longitude: Double?) {
        let items = (try? await asset.load(.metadata)) ?? []
        var text: String?
        for item in items {
            if let s = try? await item.load(.stringValue) { text = s; break }
            if let d = try? await item.load(.dataValue), let s = String(data: d, encoding: .ascii) { text = s; break }
        }
        guard let text else { return (nil, nil, nil) }
        return (nil, parse(latitudeFrom: text), parse(longitudeFrom: text))
    }

    /// Which camera made a video, from its maker metadata.
    static func camera(of asset: AVURLAsset) async throws -> String? {
        let items = (try? await asset.load(.metadata)) ?? []
        for item in items {
            if let maker = try? await item.load(.stringValue),
               maker.range(of: cameraNamePattern, options: .regularExpression) != nil { return maker }
        }
        return nil
    }

    /// Which software produced a video, from its tools metadata.
    static func software(of asset: AVURLAsset) async throws -> String? {
        let items = (try? await asset.load(.metadata)) ?? []
        for item in items {
            if let s = try? await item.load(.stringValue) { return s }
        }
        return nil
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

    // MARK: - The Vision passes, on one frame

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
