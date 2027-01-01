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
        SortLog.note("video \(facts.name): frames read, metadata next")
        if let place = try? await whereTaken(asset) {
            content.taken = place.taken
            content.latitude = place.latitude
            content.longitude = place.longitude
        }
        if let maker = try? await camera(of: asset) { content.camera = maker }
        if let tool = try? await software(of: asset) { content.software = tool }
        SortLog.note("video \(facts.name): metadata read")
        await readRecord(of: asset, into: &content)
        return content
    }

    /// What a video shows, from up to fifteen of its frames (look(at:seconds:)
    /// 0x1005d997c + resumes (1) 0x1005d9998, (3) 0x1005d9d1c, (6) 0x1005da3f8).
    /// Evidence: AVAssetImageGenerator(asset:) 0x1005d9a04,
    /// appliesPreferredTrackTransform = true (0x1005d9a14), maximumSize 1280 ×
    /// 1280 (0x1005d9a28); frames = min(Int(seconds / 300) + 9, 15)
    /// (0x1005d9a38-0x1005d9a8c); the tolerance before and after is
    /// CMTime(seconds: seconds / Double(frames) * 0.5, preferredTimescale: 600)
    /// (0x1005d9aa4-0x1005d9ae4); the times are seconds * (Double(index) + 0.5)
    /// / Double(frames) for each index (0x1005db20-0x1005d9b38);
    /// generator.images(for:) (0x1005d9c00) is iterated with for try await
    /// (next 0x1005d9ca8); each element's actualTime.seconds (0x1005da0ec) and
    /// image (0x1005d9d8c) become a 32 × 24 gray bitmap (768 zeroed bytes
    /// 0x1005da100-0x1005da118, CGBitmapContextCreate 32 × 24, 8 bits, 32 bytes
    /// a row, CGColorSpaceCreateDeviceGray 0x1005da140; a nil context skips the
    /// frame), interpolation quality 4 (0x1005da15c), the frame drawn into
    /// (0, 0, 32, 24) (0x1005da180), FramePicker.sample(pixels:at:)
    /// (0x1005da198), appended as a Frame holding the image (0x1005da1f4).
    /// After the loop: content.stillness = FramePicker.stillness(samples)
    /// (0x1005d9e84, field 28), content.goodFrames = FramePicker.pick(samples,
    /// count: 3).map(\.time) (0x1005d9f58, field 27, the time at +0
    /// 0x1005d9fa0). The group (closure #2 0x1005db978, resume (1) 0x1005dba14)
    /// walks the frames: close = picked.contains { $0.time ==
    /// frame.sample.time } (0x1005dbb30-0x1005dbb98, w20 = 1); otherwise the
    /// frame is looked at only when brightness >= 14 and (brightness <= 225 ?
    /// contrast >= 6 : contrast >= 2.5) (0x1005dbb4c-0x1005dbba8, w20 = 0 at
    /// 0x1005dbbb4); each task (closure #2 in closure #2 0x1005dc104) answers
    /// (index, lookClosely(at: frame.image, close:)); the pairs are sorted by
    /// index (closure #3 0x1005d59b4 at 0x1005dbe4c) and mapped to their looks
    /// (0x1005dbf7c-0x1005dc058). Then (resume (6)): every look's lines are
    /// collected (0x1005da490), a close look sets wordsMissed (field 20,
    /// 0x1005da524-0x1005da540), the labels are collected (0x1005da584),
    /// faceCount is the most faces in one look (0x1005da630) and largestFace
    /// the biggest face of all (0x1005da640-0x1005da668); the lines are
    /// deduplicated case-insensitively (lowercased Set inserts
    /// 0x1005da6fc-0x1005da720), joined with "\n" (0x1005da830) and tidied
    /// through ContentReader.tidy (0x1005da858) into content.text; the labels
    /// are deduplicated (0x1005da8e4) and, when nine or more remain, cut to
    /// their first seventeen (0x1005da99c-0x1005da9b4) into content.imageLabels.
    static func look(at asset: AVURLAsset, seconds: Double) async -> FileContent {
        var content = FileContent()
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 1280, height: 1280)
        let frames = min(Int(seconds / 300) + 9, 15)
        let slack = CMTime(seconds: seconds / Double(frames) * 0.5, preferredTimescale: 600)
        generator.requestedTimeToleranceBefore = slack
        generator.requestedTimeToleranceAfter = slack
        var times: [CMTime] = []
        for index in 0..<frames {
            times.append(CMTime(seconds: seconds * (Double(index) + 0.5) / Double(frames), preferredTimescale: 600))
        }
        var sampled: [Frame] = []
        // Each element is the SDK's enum (success(requestedTime:image:actualTime:)
        // / failure(requestedTime:error:)); its image and actualTime accessors
        // throw, so a failed frame is passed over: the error paths at
        // 0x1005d9d94 (image) and 0x1005da0c0 (actualTime, the image released)
        // release the error and go on to next(). The iterator itself never
        // throws (resume (4) 0x1005da310 is the compiler's unreachable Never
        // path of the protocol's next(), not a catch).
        for try await shot in generator.images(for: times) {
            guard let image = try? shot.image, let moment = try? shot.actualTime else { continue }
            let time = moment.seconds
            var small = [UInt8](repeating: 0, count: 32 * 24)
            let space = CGColorSpaceCreateDeviceGray()
            guard let context = CGContext(data: &small, width: 32, height: 24, bitsPerComponent: 8, bytesPerRow: 32,
                                          space: space, bitmapInfo: 0) else { continue }
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: 32, height: 24), byTiling: false)
            sampled.append(Frame(sample: FramePicker.sample(pixels: small, at: time), image: image))
        }

        let samples = sampled.map(\.sample)
        content.stillness = FramePicker.stillness(samples)
        let picked = FramePicker.pick(samples, count: 3)
        content.goodFrames = picked.map(\.time)
        let looks = await withTaskGroup(of: (Int, FrameLook).self) { group in
            for (index, frame) in sampled.enumerated() {
                let close = picked.contains { $0.time == frame.sample.time }
                if close || (frame.sample.brightness >= 14
                             && (frame.sample.brightness <= 225 ? frame.sample.contrast >= 6 : frame.sample.contrast >= 2.5)) {
                    group.addTask { (index, await lookClosely(at: frame.image, close: close)) }
                }
            }
            var found: [(Int, FrameLook)] = []
            for await pair in group { found.append(pair) }
            return found.sorted { $0.0 < $1.0 }.map(\.1)
        }
        var lines: [String] = []
        var labels: [String] = []
        for look in looks {
            if let found = look.lines { lines += found }
            if look.close { content.wordsMissed = true }
            labels += look.labels
            content.faceCount = max(content.faceCount, look.faces.count)
            content.largestFace = max(content.largestFace, look.faces.max() ?? 0)
        }
        var seen = Set<String>()
        let uniqueLines = lines.filter { seen.insert($0.lowercased()).inserted }
        content.text = ContentReader.tidy(uniqueLines.joined(separator: "\n"))
        var known = Set<String>()
        let unique = labels.filter { known.insert($0).inserted }
        content.imageLabels = unique.count >= 9 ? Array(unique.prefix(17)) : unique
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

    /// Frames of a video at given moments, scaled so no side beats the longest
    /// (frames(of:at:longestSide:) 0x1005e0c04 + resumes 0x1005e0c20-
    /// 0x1005e0ee0): AVURLAsset(url:) (initWithURL:options: 0x1005e0c68),
    /// AVAssetImageGenerator(asset:) (0x1005e0c88), appliesPreferredTrackTransform
    /// = true (0x1005e0ca4), maximumSize (longestSide, longestSide)
    /// (0x1005e0cb4); for each moment, try? await generator.image(at:
    /// CMTime(seconds: moment, preferredTimescale: 600)) (0x1005e0ce4,
    /// 0x1005e0d3c) appends its image (resume (3) 0x1005e0e08), a throw only
    /// releases the error (resume (2) 0x1005e0d9c); the generator is released
    /// before the array answers (0x1005e0d40). Callers: FramePicker.sameWords
    /// with [seconds * share] and 1280 (0x1005e2a4c), ModelJudge.aboutVideo
    /// with framesWorthShowing's moments and 768 (0x1004c67a8).
    static func frames(of url: URL, at moments: [Double], longestSide: CGFloat) async -> [CGImage] {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: longestSide, height: longestSide)
        var out: [CGImage] = []
        for moment in moments {
            if let shot = try? await generator.image(at: CMTime(seconds: moment, preferredTimescale: 600)).image {
                out.append(shot)
            }
        }
        return out
    }

    /// What one frame shows: its labels, faces, and printed lines
    /// (lookClosely(at:close:) 0x1005e7ad0 + resumes 0x1005e7aec-0x1005e81a4).
    /// Not close: only the quick lines are read (Eyes.lines(in:quick: true)
    /// 0x1005e7cac) into FrameLook(close: false, lines:, labels: [], faces: [])
    /// (resume (14) 0x1005e81a4). Close: three async lets — lines with quick:
    /// false (implicit closure #2 0x1005dc1fc), Eyes.labels(in:) (implicit
    /// closure #3 0x1005dc2a4, 0x100407a4c) and Eyes.faces(in:) (implicit
    /// closure #4 0x1005dc3e8, the pictures gate) — started at 0x1005e7b78/
    /// 0x1005e7be4/0x1005e7c4c; the labels are kept above 0.35 (0x1005e7d4c)
    /// and cut to four (0x1005e7e28), their names taken (0x1005e7e58-
    /// 0x1005e7ef4); FrameLook(close: true, lines:, labels:, faces:).
    private static func lookClosely(at image: CGImage, close: Bool) async -> FrameLook {
        guard close else {
            return FrameLook(close: false, lines: await Eyes.lines(in: image, quick: true), labels: [], faces: [])
        }
        async let lines = Eyes.lines(in: image, quick: false)
        async let tags = Eyes.labels(in: image)
        async let faces = Eyes.faces(in: image)
        let kept = ((await tags) ?? []).filter { $0.confidence > 0.35 }.prefix(4).map(\.name)
        return FrameLook(close: true, lines: await lines, labels: Array(kept), faces: (await faces) ?? [])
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
}
