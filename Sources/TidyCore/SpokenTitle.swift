import Foundation

// TidyCore/SpokenTitle.swift — the topic a recording's own words announce, reconstructed from
// the binary (session 42): `title(in:)` 0x10059f434 (1004 B), `cleaned` 0x10059eeac (1416 B),
// the four patterns (static array 0x1007475d8), the 28 non-topics (0x1007476b8), the sixteen
// loose ends (0x100747898, a Set) and the six leading words (0x100747638).

public enum SpokenTitle {
    /// The openings a recording announces its topic with; capture 1 is the topic.
    static let patterns: [String] = [
        #"\b(?:today|in this (?:video|lesson|lecture|session|class|talk|tutorial|webinar|episode))\b,? (?:we are|we're|we will|we'll|i am|i'm|i will|i'll|we|i) (?:be |going to |gonna )?(?:learning about|learning|talking about|discussing|covering|looking at|going over|going through|reviewing|studying|show you how to|showing you how to|learn about|learn|talk about|discuss|cover|look at|go over|go through|review)\s+(.+?)(?:[.,!?;]|$)"#,
        #"\b(?:let's|let us) (?:get started|begin|start|kick off|kick things off)(?: with| on)? (?:the |our |this |today's )?(.+?)(?:[.,!?;]|$)"#,
        #"\b(?:thanks|thank you)(?:,)?(?: so much)?(?: everyone| all| everybody| guys| team)? for (?:joining|coming to|attending|being at) (?:the |our |this |today's )?(.+?)(?:[.,!?;]|$)"#,
        #"\bwelcome (?:back )?to (?:the |our |this |today's )?(.+?)(?:[.,!?;]|$)"#,
    ]

    /// What a capture is about when it is not really a topic.
    static let notTopics: [String] = [
        "my channel", "the channel", "channel", "my vlog", "the vlog", "vlog", "video", "the video",
        "my video", "the show", "show", "stream", "the stream", "everyone", "everybody", "you all",
        "the team", "team", "call", "the call", "meeting", "the meeting", "session", "class",
        "lesson", "today", "week", "part",
    ]

    /// Words a transcript trails off with, cut from the end of a capture.
    static let looseEnds: Set<String> = [
        "and", "or", "the", "a", "an", "of", "to", "for", "with", "in", "on", "at", "so", "then",
        "which", "that",
    ]

    /// Words a capture leads with, cut from its start.
    private static let leading = ["the", "a", "an", "our", "this", "some"]

    /// The topic a transcript announces, capitalised; nil when none of the openings is heard.
    /// Evidence: 0x10059f434 — the text is cut to 700 characters first (`prefix(700)` 0x10059f474);
    /// each pattern becomes an `NSRegularExpression` case-insensitively (0x10059f54c, options 1;
    /// a failure releases the error and moves on, 0x10059f4d4-0x10059f510); every match's first
    /// capture group (`rangeAtIndex: 1` 0x10059f6c4) is turned into a `Range` in the text, read
    /// as a `String` and cleaned (0x10059f6d0-0x10059f71c) — the first clean one is the title.
    public static func title(in text: String) -> String? {
        let text = String(text.prefix(700))
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { continue }
            for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                if let range = Range(match.range(at: 1), in: text), let cleaned = cleaned(String(text[range])) {
                    return cleaned
                }
            }
        }
        return nil
    }

    /// A capture reduced to a topic: loose ends and leading words dropped, at least four letters
    /// in fewer than eight words, and not one of the non-topics; the first letter capitalised.
    /// Evidence: 0x10059eeac — `split(separator: " ", omittingEmptySubsequences: true).map(String.init)`
    /// (0x10059eef4 / 0x10059ef3c); `while let last = words.last, looseEnds.contains(last.lowercased())
    /// { removeLast() }` (0x10059efc8-0x10059f0f8); the same over the leading words with
    /// `removeFirst()` (0x10059f130-0x10059f1e4); `joined(separator: " ")` (0x10059f238) is nil
    /// when empty or from 8 words (0x10059f244), when its letters number 3 or fewer
    /// (0x10059f27c-0x10059f304), or when `notTopics` holds it lowercased (0x10059f310);
    /// `prefix(1).uppercased() + dropFirst()` (0x10059f37c-0x10059f40c).
    static func cleaned(_ text: String) -> String? {
        var words = text.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        while let last = words.last, looseEnds.contains(last.lowercased()) { words.removeLast() }
        while let first = words.first, leading.contains(first.lowercased()) { words.removeFirst() }
        let joined = words.joined(separator: " ")
        guard !words.isEmpty, words.count < 8, joined.filter(\.isLetter).count > 3,
              !notTopics.contains(joined.lowercased()) else { return nil }
        return joined.prefix(1).uppercased() + joined.dropFirst()
    }
}
