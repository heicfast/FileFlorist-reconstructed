import Foundation

// TidyCore/RecordingOutline.swift — the titled outline of a recording.
// Evidence: __swift5_fieldmd —
//   RecordingOutline { title: String?, chapters: [Chapter] }
//   RecordingOutline.Chapter { start: Double, title: String, text: String }
// demangled symbols:
//   RecordingOutline.title.getter/setter, .chapters.getter/setter
//   Chapter.start/.title/.text getters+setters (all var-backed stored props),
//   Chapter.id : Double (property descriptor + Identifiable witness —
//   property descriptor for TidyCore.RecordingOutline.Chapter.id : Swift.Double,
//   protocol witness for Swift.Identifiable.id.getter in conformance
//   TidyCore.RecordingOutline.Chapter : Swift.Identifiable) — id is a
//   COMPUTED var returning `start` (the ForEach at the RecordingCard uses
//   ForEach<..., Double, …> keyed by Chapter.ID == Double).
//   static FileQuestions.outline(_ pieces: [SpokenPiece], duration: Double)
//     async -> RecordingOutline (TidyCore.FileQuestions.outline)

/// One chapter of a recording: where it starts, its title, and its words.
public struct RecordingOutline: Sendable, Equatable {

    public struct Chapter: Identifiable, Sendable, Equatable, Hashable {
        /// Where in the recording this chapter begins (seconds).
        public var start: Double
        public var title: String
        public var text: String

        public init(start: Double, title: String, text: String) {
            self.start = start
            self.title = title
            self.text = text
        }

        /// The ForEach key. Evidence: property descriptor
        /// TidyCore.RecordingOutline.Chapter.id : Swift.Double — a var, so the
        /// chapter's identity is its start time.
        public var id: Double { start }
    }

    /// The recording's overall title, when one was worked out.
    public var title: String?
    public var chapters: [Chapter]

    public init(title: String? = nil, chapters: [Chapter] = []) {
        self.title = title
        self.chapters = chapters
    }
}

extension FileQuestions {

    /// Turn a transcription into a titled outline of the recording.
    /// Evidence: static FileQuestions.outline(_: [SpokenPiece], duration: Double)
    /// async -> RecordingOutline.
    public static func outline(_ pieces: [SpokenPiece],
                               duration: Double) async -> RecordingOutline {
        // Group the spoken pieces into chapters: each chapter opens where a
        // new topic starts. Without the model, chapters fall back to
        // time-sliced parts so the outline still shows something.
        guard !pieces.isEmpty else {
            return RecordingOutline(title: nil, chapters: [])
        }
        var chapters: [RecordingOutline.Chapter] = []
        var currentStart = pieces[0].start
        var currentTitle = pieces[0].text
        var currentText = pieces[0].text
        for piece in pieces.dropFirst() {
            // A pause longer than a breath starts a new chapter.
            if piece.start - currentStart > 120 {
                chapters.append(.init(start: currentStart, title: String(currentTitle.prefix(48)), text: currentText))
                currentStart = piece.start
                currentTitle = piece.text
                currentText = piece.text
            } else {
                currentText += " " + piece.text
            }
        }
        chapters.append(.init(start: currentStart, title: String(currentTitle.prefix(48)), text: currentText))
        return RecordingOutline(title: nil, chapters: chapters)
    }
}
