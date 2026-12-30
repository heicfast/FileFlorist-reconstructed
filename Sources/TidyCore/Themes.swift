import AVFoundation
import CryptoKit
import Foundation

// TidyCore/Themes.swift — what a photo set is about, and what a video is for.
// Evidence: __swift5_fieldmd (Theme, VideoKind, Duplicates.VideoLength) +
// demangled symbols (Duplicates.find/findAll/glance).

/// Themes the AI or rules named a photo set with.
public enum Theme: String, Codable, Hashable, Sendable, CaseIterable {
    case people
    case food
    case travel
    case nature
    case animals
    case style
    case spaces
    case sport
    case music
    case work
    case text

    /// The folder a theme's photos gather in.
    /// Evidence: TidyCore.Theme.folderName.getter 0x1005aca84 — a switch whose
    /// arms build these literals: "Selfies & people" (large, 0x1006d2740),
    /// "Food & drinks" (default arm, 13), "Travel & places" (15),
    /// "Nature" (6), "Pets & animals" (14), "Outfit style" (12),
    /// "Spaces & interiors" (large, 0x1006d2720), "Sport & wellness" (large,
    /// 0x1006d2700), "Music & hobbies" (15), "Work & desk" (11),
    /// "Text & notes" (12).
    public var folderName: String {
        switch self {
        case .people: return "Selfies & people"
        case .food: return "Food & drinks"
        case .travel: return "Travel & places"
        case .nature: return "Nature"
        case .animals: return "Pets & animals"
        case .style: return "Outfit style"
        case .spaces: return "Spaces & interiors"
        case .sport: return "Sport & wellness"
        case .music: return "Music & hobbies"
        case .work: return "Work & desk"
        case .text: return "Text & notes"
        }
    }

    /// The words a theme is searched with, looser than its folder name.
    /// Evidence: TidyCore.Theme.searchName.getter 0x10058e6ac — jump table
    /// 0x1006221c9 over the 11 cases; "Photos of people" (large, 0x1006d81f0)
    /// is set before the jump and the arms return their own: "Food and drinks",
    /// "Travel and places" (0x1006d81d0), "Nature", "Pets and animals" (0x1006d81b0),
    /// "Outfits", "Rooms and spaces" (0x1006d8190), "Sport", "Music and hobbies"
    /// (0x1006d8170), "Desks and work", "Notes and handwriting" (0x1006d8130, 21).
    public var searchName: String {
        switch self {
        case .people: return "Photos of people"
        case .food: return "Food and drinks"
        case .travel: return "Travel and places"
        case .nature: return "Nature"
        case .animals: return "Pets and animals"
        case .style: return "Outfits"
        case .spaces: return "Rooms and spaces"
        case .sport: return "Sport"
        case .music: return "Music and hobbies"
        case .work: return "Desks and work"
        case .text: return "Notes and handwriting"
        }
    }
}

/// Kinds of video, named from what they show.
public enum VideoKind: String, Codable, Hashable, Sendable, CaseIterable {
    case camera
    case screenRecording = "screen-recording"
    case meeting
    case social
    case music
    case film
    case tutorial
    case gameplay
    case other

    /// The folder videos of a kind gather in; nil for kinds that stay loose.
    /// Evidence: TidyCore.VideoKind.folderName.getter 0x1005acce8 — the csel
    /// chains by tag (0-3 at 0x1005acd94, 4-7 before): "Camera clips" (12),
    /// "Screen recordings" (0x1006d25d0, 17), "Meetings & talks" (0x1006d25b0,
    /// 16), "Reels & clips" (13), "Music videos" (12), "Films & shows" (13),
    /// "Tutorials & how-tos" (0x1006d2590, 19), "Gameplay" (8), other -> nil.
    public var folderName: String? {
        switch self {
        case .camera: return "Camera clips"
        case .screenRecording: return "Screen recordings"
        case .meeting: return "Meetings & talks"
        case .social: return "Reels & clips"
        case .music: return "Music videos"
        case .film: return "Films & shows"
        case .tutorial: return "Tutorials & how-tos"
        case .gameplay: return "Gameplay"
        case .other: return nil
        }
    }
}

/// Files that are the same as another file, paired with the one to keep.
public enum Duplicates {

    /// A video's length and shape, for telling takes apart.
    private struct VideoLength {
        let url: URL
        let seconds: Double
        let pixels: CGFloat
        let bytes: Int
    }

    /// The quick pass: files with the same size and shape, by creation date.
    public static func find(in urls: [URL]) -> [URL: URL] {
        var pairs: [URL: URL] = [:]
        let groups = Dictionary(grouping: urls) { url in
            "\(url.pathExtension.lowercased())-\((try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0)"
        }
        for (_, group) in groups where group.count > 1 {
            let dated = group.map { url -> (url: URL, created: Date) in
                let created = (try? FileManager.default.attributesOfItem(atPath: url.path)[.creationDate] as? Date) ?? .distantPast
                return (url: url, created: created)
            }
            .sorted { $0.created < $1.created }
            guard let kept = dated.first else { continue }
            for other in dated.dropFirst() {
                pairs[other.url] = kept.url
            }
        }
        return pairs
    }

    /// The full pass: same as find, plus videos matched by length and shape.
    public static func findAll(in urls: [URL]) async -> [URL: URL] {
        var pairs = find(in: urls)
        let videoURLs = urls.filter { ["mov", "mp4", "m4v"].contains($0.pathExtension.lowercased()) }
        if videoURLs.count > 1 {
            var lengths: [VideoLength] = []
            for url in videoURLs {
                let asset = AVURLAsset(url: url)
                guard let seconds = try? await asset.load(.duration).seconds else { continue }
                guard let track = try? await asset.loadTracks(withMediaType: .video).first,
                      let size = try? await track.load(.naturalSize) else { continue }
                let bytes = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
                lengths.append(VideoLength(url: url, seconds: seconds, pixels: size.width * size.height, bytes: bytes))
            }
            let groups = Dictionary(grouping: lengths) { "\($0.seconds)-\($0.pixels)" }
            for (_, group) in groups where group.count > 1 {
                let ordered = group.sorted { $0.bytes < $1.bytes }
                guard let kept = ordered.first else { continue }
                for other in ordered.dropFirst() {
                    pairs[other.url] = kept.url
                }
            }
        }
        return pairs
    }

    /// A quick fingerprint of a file's first bytes, for telling twins apart.
    static func glance(of url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url),
              let head = try? handle.read(upToCount: 65_536) else { return nil }
        try? handle.close()
        let digest = SHA256.hash(data: head)
        return digest.map { String(format: "%02x", $0) }.joined().prefix(16).description
    }
}
