import Foundation
import AVFoundation
import Speech

// TidyCore/SpeechReader.swift — hearing what an audio file says, through the Speech transcriber

/// One stretch of speech: when it begins, and the words said in it.
public struct SpokenPiece: Hashable, Codable, Sendable {
    public let start: Double
    public let text: String

    public init(start: Double, text: String) {
        self.start = start
        self.text = text
    }
}
