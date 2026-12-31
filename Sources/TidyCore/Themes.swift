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
    /// "Nature" (6), "Pets & animals" (14), "Outfits & style" (15, mov/movk
    /// 0x1005acb74-0x1005acb8c: 0x754f 0x7478 0x2620 0x6e20 | 0x2026 0x7473
    /// 0x6c79 0xef65 — the earlier "Outfit style" (12) was a misread),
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
        case .style: return "Outfits & style"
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

    // MARK: - From a picture's labels

    /// The theme of a picture or a page from what the vision labels say, with
    /// the faces as a nudge.
    /// Evidence: static TidyCore.Theme.of(labels:text:faces:largestFace:)
    /// 0x1005ad148 -> specialization 0x1005b1f44 (3448 bytes).
    /// - `labels.map { $0.lowercased() }` (0x1005b1fa0-0x1005b2014);
    /// - `largestFace > 0.06` returns .people at once (fcmp d8, 0x3FAEB851EB851EB8);
    /// - faces >= 1 and a lowered label: the 9 people words (static array
    ///   0x100749a98) are matched one by one and the first hit returns .people;
    /// - `text.count >= 161` (cmp #0xa1) returns .text;
    /// - `var scores: [Theme: Double] = [:]` (dictionaryLiteral, empty storage);
    ///   every label (index i) is weighted `Double(max(5 - i, 1))` (subs/csinz
    ///   0x1005b23bc-c8) against the 10 keyword tables (static 0x1007499d8,
    ///   entries of theme tag + [String] buffer): `scores[theme, default: 0] += weight`;
    /// - `faces >= 1` adds 3 to .people (fmov d1, #3.0 at 0x1005b2aa4);
    /// - the best entry wins, ties broken by the ranking below (people last,
    ///   `sub w13, w10, #1` + clamp 10), and is returned only when its score
    ///   is >= 2 (`fcmp d8, #2.0`); otherwise nil (w0 = 11).
    public static func of(labels: [String], text: String, faces: Int, largestFace: Double) -> Theme? {
        let lowered = labels.map { $0.lowercased() }
        if largestFace > 0.06 { return .people }
        if faces >= 1, !lowered.isEmpty {
            for label in lowered {
                for word in peopleCues where hit(label, word) {
                    return .people
                }
            }
        }
        if text.count >= 161 { return .text }
        var scores: [Theme: Double] = [:]
        for (index, label) in lowered.enumerated() {
            let weight = Double(max(5 - index, 1))
            for (theme, words) in cues {
                for word in words where hit(label, word) {
                    scores[theme, default: 0] += weight
                }
            }
        }
        if faces >= 1 {
            scores[.people, default: 0] += 3
        }
        guard let best = scores.max(by: { $0.value < $1.value || ($0.value == $1.value && rank($0.key) > rank($1.key)) }),
              best.value >= 2 else { return nil }
        return best.key
    }

    /// A keyword with a space in it is looked for as a substring
    /// (`StringProtocol.contains`, 0x1005b24b0); a single word has to be a
    /// whole word of the label — `label.split(separator: " ", maxSplits: .max,
    /// omittingEmptySubsequences: true)` (0x1005b2154) then `part == word`
    /// (Sequence.== 0x100518d94), or `part.hasSuffix("s")` (reversed().starts(
    /// with:) 0x1004b6560) and `part.dropLast() == word` (0x1005b25f4).
    private static func hit(_ label: String, _ word: String) -> Bool {
        if word.contains(" ") {
            return label.contains(word)
        }
        for part in label.split(separator: " ") {
            if part == word {
                return true
            }
            if part.hasSuffix("s"), part.dropLast() == word {
                return true
            }
        }
        return false
    }

    /// Where a theme stands when two scores are equal (the earlier wins).
    /// Evidence: `(tag - 1) & 0xff` clamped to 10 against the other's
    /// `(tag - 1) & 0xff` (0x1005b2b50-0x1005b2b6c): people is 10, the rest
    /// are their declaration order minus one.
    private static func rank(_ theme: Theme) -> Int {
        switch theme {
        case .food: return 0
        case .travel: return 1
        case .nature: return 2
        case .animals: return 3
        case .style: return 4
        case .spaces: return 5
        case .sport: return 6
        case .music: return 7
        case .work: return 8
        case .text: return 9
        case .people: return 10
        }
    }

    /// The 9 words that make a picture a people picture (static array 0x100749a98;
    /// TidyCore.Theme.peopleCues's one-time initialization function).
    static let peopleCues = ["people", "adult", "child", "baby", "crowd", "portrait", "selfie", "wedding", "groom"]

    /// A theme's words, in theme order, food to text (static 0x1007499d8: ten
    /// 16-byte entries, the theme tag then the word array's buffer; the five
    /// outlined values `_WZTv0_r`…`_4_r` of TidyCore.Theme.cues's one-time
    /// initialization function).
    static let cues: [(theme: Theme, words: [String])] = [
        (.food, ["food", "dish", "meal", "cake", "bread", "pizza", "burger", "hamburger", "salad", "sushi", "seafood",
                 "steak", "fruit", "vegetable", "dessert", "cupcake", "pancake", "bagel", "drink", "coffee", "tea", "juice",
                 "beer", "wine", "cocktail", "restaurant", "tableware", "cup", "oatmeal", "hotdog"]),
        (.travel, ["beach", "airport", "airplane", "city", "cityscape", "street", "monument", "tower", "castle", "bridge",
                   "building", "train", "island", "canyon", "desert", "volcano", "sandcastle", "pool", "hotel", "landmark",
                   "temple", "church", "ocean", "surfing"]),
        (.nature, ["mountain", "forest", "tree", "flower", "blossom", "plant", "garden", "sky", "sunset", "sunrise", "lake",
                   "river", "waterfall", "snow", "park", "field", "hiking", "rose", "leaf", "mushroom"]),
        (.animals, ["dog", "cat", "bird", "horse", "animal", "fish", "insect", "puppy", "kitten", "pet"]),
        (.style, ["clothing", "dress", "shoe", "sneaker", "jacket", "hat", "jewelry", "sunglasses", "bag", "handbag", "watch",
                  "swimsuit", "textile", "wedding dress"]),
        (.spaces, ["interior", "room", "living room", "bedroom", "kitchen", "bathroom", "furniture", "sofa", "armchair",
                   "chair", "lamp", "dining", "shop"]),
        (.sport, ["sport", "gym", "dumbbell", "weight", "yoga", "soccer", "basketball", "tennis", "baseball", "swimming",
                  "surfing", "skiing", "skateboard", "bicycle", "running", "gymnastics", "ball"]),
        (.music, ["music", "guitar", "piano", "drum", "violin", "saxophone", "trumpet", "microphone", "headphones", "concert",
                  "turntable", "record", "instrument", "painting", "art"]),
        (.work, ["computer", "laptop", "desk", "office", "keyboard", "monitor", "whiteboard", "classroom", "phone"]),
        (.text, ["document", "handwriting", "sign", "receipt", "book", "paper"]),
    ]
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
    /// Evidence: findAll(in:) 0x1005ad264 and resume (5) — the videos are the
    /// URLs whose contentType conforms to UTType.movie (closure #1 0x1005ad8d8:
    /// resourceValues(forKeys: [.contentTypeKey]).contentType?.conforms(to:
    /// .movie)); each becomes a VideoLength from asset.load(.duration).seconds,
    /// the first video track's naturalSize and resourceValues(forKeys:
    /// [.fileSizeKey]).fileSize; they are sorted by seconds (closure #2) and
    /// walked in order: a run continues while seconds − previous.seconds ≤
    /// max(previous.seconds × 0.01, 0.3) (0x1005b5528–0x1005b55c0) and is handed
    /// to settle #1 when it breaks (0x1005b57fc) and at the end; settle runs one
    /// run at a time (no task group in the function). settle (0x1005adf28 and
    /// resumes 0x1005adfcc / 0x1005ae1ac / 0x1005ae770): runs shorter than two
    /// are dropped (0x1005adff4), the run is sorted by (pixels, bytes) descending
    /// (closure #1: the insertion sort's comparator answers b < a, 0x1005b0ab4),
    /// every fingerprint is taken once into [URL: [[UInt8]]] (0x1005ae044), and
    /// each video in turn is compared with the ones kept so far — sameFrames
    /// (0x1005ae380) then sameWords (0x1005ae61c) — a match pairs it with its
    /// twin (Dictionary.subscript.setter 0x1005ae8ec), otherwise it is kept
    /// (0x1005ae41c).
    public static func findAll(in urls: [URL]) async -> [URL: URL] {
        var pairs = find(in: urls)
        let videos = urls.filter { url in
            (try? url.resourceValues(forKeys: [.contentTypeKey]).contentType?.conforms(to: .movie)) == true
        }
        var lengths: [VideoLength] = []
        for url in videos {
            let asset = AVURLAsset(url: url)
            guard let seconds = try? await asset.load(.duration).seconds else { continue }
            guard let track = try? await asset.loadTracks(withMediaType: .video).first,
                  let size = try? await track.load(.naturalSize) else { continue }
            let bytes = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            lengths.append(VideoLength(url: url, seconds: seconds, pixels: size.width * size.height, bytes: bytes))
        }
        func settle(_ run: [VideoLength]) async {
            guard run.count >= 2 else { return }
            let ordered = run.sorted { ($0.pixels, $0.bytes) > ($1.pixels, $1.bytes) }
            var prints: [URL: [[UInt8]]] = [:]
            for video in ordered {
                prints[video.url] = await FramePicker.fingerprint(of: video.url, seconds: video.seconds)
            }
            var kept: [VideoLength] = []
            for video in ordered {
                var twin: VideoLength?
                for other in kept {
                    if FramePicker.sameFrames(prints[other.url] ?? [], prints[video.url] ?? []),
                       await FramePicker.sameWords(other.url, video.url, seconds: video.seconds) {
                        twin = other
                        break
                    }
                }
                if let twin { pairs[video.url] = twin.url } else { kept.append(video) }
            }
        }
        var run: [VideoLength] = []
        for video in lengths.sorted(by: { $0.seconds < $1.seconds }) {
            if let previous = run.last,
               video.seconds - previous.seconds > max(previous.seconds * 0.01, 0.3) {
                await settle(run)
                run = []
            }
            run.append(video)
        }
        await settle(run)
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
