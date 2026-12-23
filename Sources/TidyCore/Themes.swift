import Foundation

// TidyCore/Models.swift — data structures reconstructed from field metadata

/// Themes the AI or rules named a photo set with.
public enum Theme: String, Codable, Hashable, Sendable, CaseIterable {
    case nature, food, family, animals, sport, sports, travel, music, work, party
}

/// Kinds of video, named from what they show.
public enum VideoKind: String, Codable, Hashable, Sendable, CaseIterable {
    case cameraClip = "camera-clip"
    case screenRecording = "screen-recording"
    case meeting = "meeting"
    case reel = "reel"
    case musicVideo = "music-video"
    case film = "film"
}
