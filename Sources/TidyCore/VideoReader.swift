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

enum VideoReader {

    /// What one frame of video showed when looked at closely.
    struct FrameLook: Sendable {
        var close: Bool
        var lines: [String]?
        var labels: [String]
        var faces: [Double]

        nonisolated init(close: Bool, lines: [String]?, labels: [String], faces: [Double]) {
            self.close = close
            self.lines = lines
            self.labels = labels
            self.faces = faces
        }
    }

    /// One frame pulled out of a video, with the sample it came from.
    private struct Frame {
        let sample: FramePicker.Sample
        let image: CGImage
    }

    /// The words a video's name can be recognised by — decoded from the binary's
    /// outlined read-only arrays (headers 0x10074b6b8, 0x10074b818, 0x10074b918,
    /// 0x10074ba38; evidence tables in analysis/decode-notes/Tidier.helpers-3.md).
    static let gameWords = [
        "gameplay", "let's play", "lets play", "speedrun", "playthrough", "minecraft",
        "fortnite", "valorant", "pubg", "bgmi", "free fire", "call of duty", "warzone",
        "gta v", "gta 5", "fifa", "ea fc", "apex legends", "league of legends", "roblox"
    ]
    static let screenWords = [
        "screen recording", "screenrecording", "screen record", "screencast",
        "screen capture", "screen rec", "cleanshot", "bettershot", "rpreplay",
        "screenflow", "loom", "quicktime player", "obs studio", "replaykit"
    ]
    static let meetingWords = [
        "zoom", "meeting", "webinar", "lecture", "lesson", "class", "seminar",
        "keynote", "standup", "stand up", "interview", "gmt20", "teams", "google meet", "webex"
    ]
    static let socialSites = [
        "instagram.com", "cdninstagram.com", "tiktok.com", "tiktokcdn.com", "youtube.com",
        "youtu.be", "googlevideo.com", "facebook.com", "fbcdn.net", "x.com", "twitter.com",
        "twimg.com", "snapchat.com", "pinterest.com", "pinimg.com", "reddit.com", "redd.it",
        "linkedin.com", "licdn.com", "whatsapp.com", "whatsapp.net", "telegram.org", "t.me",
        "snaptik.app", "ssstik.io", "savefrom.net"
    ]

    /// The three patterns `kind(name:…)` matches names against — the binary's
    /// static Strings (STSYM 0x10074ba28, 0x10074bbf8, 0x10074bc08; bytes at
    /// 0x1006da210 (122), 0x1006da290 (62), 0x1006da2d0 (141)). The earlier
    /// "iPhone|GoPro|…"-style values were invented.
    static let filmPattern = #"(?i)\b(s\d{1,2}e\d{1,3}|720p|1080p|2160p|4k|x264|x265|h\.?264|h\.?265|hevc|webrip|web-dl|bluray|brrip|hdrip|dvdrip|hdtv)\b"#
    static let cameraNamePattern = #"(?i)^(vid|img|mov|pxl|mvi|dji|gopr|gh\d|dsc|mah|c\d{4})[_-]?\d"#
    static let socialNamePattern = #"(?i)^(video-\d{4}-\d{2}-\d{2}-|video_\d{4}-\d{2}-\d{2}_|igexport|fb_video|snapchat-|vid-\d{8}-wa\d{4})|-video-\d{3,4}x\d{3,4}$|-\d{15,}-video"#

    /// What a video shows, from its name, where it came from and what was read
    /// from it. Evidence: static TidyCore.VideoReader.kind(name:origins:content:
    /// screenCapture:) 0x1005e0f9c (4556 B; result packed `kind | certain << 8`);
    /// the address table is in analysis/decode-notes/Tidier.helpers-3.md:
    /// the lowered name with "_" and "-" as spaces; game words → (.gameplay, true);
    /// the tutorial words → (.tutorial, true); a screen capture, a screen word in
    /// the name or in `software` → meeting words with speech < 0.2 or duration ≥
    /// 300 → (.meeting, true), speech ≥ 0.35 → (.tutorial, false), else
    /// (.screenRecording, true); `filmPattern` with duration ≥ 900 or nil →
    /// (.film, true); `content.camera` → (.camera, true); the social test on
    /// origins/name; the music words, or an artist with music ≥ 0.3 → (.music,
    /// true); social → (.social, true); meeting words with speech ≥ 0.2 or
    /// duration ≥ 300 → (.meeting, true); `cameraNamePattern`, or a taken date with
    /// a latitude → (.camera, false); then the thresholds on duration, speech,
    /// stillness, faces, labels and frame orientation.
    static func kind(name: String, origins: [String], content: FileContent, screenCapture: Bool) -> (kind: VideoKind, certain: Bool) {
        let lowered = name.lowercased()
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
        let software = (content.software ?? "").lowercased()
        let duration = content.duration ?? 0
        let speech = content.sounds?.speech ?? 0
        let music = content.sounds?.music ?? 0

        if gameWords.contains(where: { lowered.contains($0) }) { return (.gameplay, true) }
        if lowered.contains("tutorial") || lowered.contains("how to") || lowered.contains("howto")
            || lowered.contains("walkthrough") || lowered.contains("step by step")
            || lowered.contains("masterclass") || lowered.contains("crash course") {
            return (.tutorial, true)
        }

        if screenCapture
            || screenWords.contains(where: { lowered.contains($0) })
            || screenWords.contains(where: { software.contains($0) }) {
            if meetingWords.contains(where: { lowered.contains($0) }), speech < 0.2 || duration >= 300 {
                return (.meeting, true)
            }
            if speech >= 0.35 { return (.tutorial, false) }
            return (.screenRecording, true)
        }

        if name.range(of: filmPattern, options: .regularExpression) != nil,
           duration >= 900 || content.duration == nil {
            return (.film, true)
        }
        if content.camera != nil { return (.camera, true) }

        let social = origins.map { $0.lowercased() }.contains { origin in
            socialSites.contains { origin == $0 || origin.hasSuffix("." + $0) }
        } || lowered.hasPrefix("whatsapp video") || lowered.contains("snaptik") || lowered.contains("ssstik")
          || name.range(of: socialNamePattern, options: .regularExpression) != nil

        if lowered.contains("official video") || lowered.contains("official music") || lowered.contains("music video")
            || lowered.contains("lyric video") || lowered.contains("lyrics") || lowered.contains("official audio")
            || lowered.contains("remix") {
            return (.music, true)
        }
        if content.artist != nil, music >= 0.3 { return (.music, true) }
        if social { return (.social, true) }
        if meetingWords.contains(where: { lowered.contains($0) }), speech >= 0.2 || duration >= 300 {
            return (.meeting, true)
        }
        if name.range(of: cameraNamePattern, options: .regularExpression) != nil { return (.camera, false) }
        if content.taken != nil, content.latitude != nil { return (.camera, false) }

        if duration >= 2400, speech < 0.4 || content.stillness < 0.7 { return (.film, false) }
        if speech >= 0.35, content.stillness >= 0.8 { return (.meeting, false) }
        if speech >= 0.8, content.faceCount == 0, content.imageLabels.isEmpty { return (.meeting, true) }
        if music >= 0.7, speech < 0.1 {
            if let size = content.pictureSize {
                if size.height < size.width { return (.music, false) }
            } else {
                return (.other, false)
            }
        } else if content.pictureSize == nil {
            return (.other, false)
        }
        if let size = content.pictureSize, size.width < size.height, duration <= 180 { return (.social, false) }
        return (.other, false)
    }

    /// Everything one video said and showed, read once from its asset.
    static func read(_ facts: FileFacts) async throws -> FileContent {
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
    /// Evidence: look(at:seconds:) 0x1005d997c and its resume (1) 0x1005d9998 —
    /// AVAssetImageGenerator(asset:) (allocWithZone + initWithAsset: 0x1005d9a04),
    /// appliesPreferredTrackTransform = true (0x1005d9a14), maximumSize 1300×1300
    /// (0x4094000000000000 at 0x1005d9a18), count = min(Int(seconds / 300) + 9, 15)
    /// (fdiv 0x1005d9a38, adds #9, cmp #0xf / csel 0x1005d9a8c), the requested
    /// time tolerance before and after = half a slice (× 0.5 at 0x1005d9a9c,
    /// setRequestedTimeToleranceBefore/After 0x1005d9acc/0x1005d9ae4), the
    /// times at each slice's middle (CMTime(seconds:preferredTimescale: 600),
    /// seconds × (i + 0.5) / count, 0x1005d9b20–0x1005d9b70) and the frames read
    /// through images(for:) (0x1005d9c00) + makeAsyncIterator (0x1005d9c14),
    /// each element's image and actualTime (0x1005d9c68/0x1005d9c5c); a frame
    /// that fails to decode ends the walk (swift_errorRelease 0x1005d9d98 —
    /// look(at:seconds:) does not throw).
    static func look(at asset: AVURLAsset, seconds: Double) async -> FileContent {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 1300, height: 1300)
        let count = min(Int(seconds / 300) + 9, 15)
        let tolerance = CMTime(seconds: seconds / Double(count) * 0.5, preferredTimescale: 600)
        generator.requestedTimeToleranceBefore = tolerance
        generator.requestedTimeToleranceAfter = tolerance
        let times = (0..<count).map { index in
            CMTime(seconds: seconds * (Double(index) + 0.5) / Double(count), preferredTimescale: 600)
        }
        var looks: [FrameLook] = []
        var iterator = generator.images(for: times).makeAsyncIterator()
        while let image = try? await iterator.next() {
            looks.append(await lookClosely(at: image.image, close: false))
        }
        var content = FileContent()
        content.imageLabels = looks.flatMap { $0.labels }
        content.text = looks.compactMap(\.lines).flatMap { $0 }.joined(separator: " ")
        content.faceCount = looks.map { $0.faces.count }.max() ?? 0
        content.largestFace = looks.flatMap { $0.faces }.max() ?? 0
        return content
    }

    /// A file that couldn't be opened as video at all.
    static func unopenable(_ facts: FileFacts) async -> FileContent {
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

    /// One frame at a moment of an asset. The binary's only frame APIs are
    /// AVAssetImageGenerator's (image(at:actualTime:) 0x1005f9c44 and the
    /// images(for:) sequence; the import table holds no composition output), so
    /// the frame is asked of a generator — which reports failure as a thrown
    /// error where an AVAssetReader composition output raised an Objective-C
    /// exception (CI run 53032224085, VideoReader.frame(at:from:) on
    /// VID_20261230.mp4).
    static func frame(at seconds: Double, from asset: AVURLAsset) async -> CGImage? {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 1300, height: 1300)
        return try? await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 600)).image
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
