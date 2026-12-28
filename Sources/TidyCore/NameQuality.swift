// TidyCore/NameQuality.swift — judging whether a name says anything at all

import Foundation

/// Whether a file's name tells you anything about the file.
public enum NameQuality {

    /// Words the machine writes when nobody has named anything.
    public static let defaultNameWords: Set<String> = [
        "img", "image", "dsc", "dcp", "pxl", "mvc", "shot", "screen",
        "screenshot", "scan", "document", "untitled", "new", "file",
        "download", "recording", "clip", "video", "audio", "photo",
        "picture", "note"
    ]

    /// Words that name the tool the file came through, not the file.
    public static let toolWords: Set<String> = [
        "copy", "export", "whatsapp", "telegram", "signal", "zoom",
        "slack", "discord", "pages", "keynote", "numbers", "excel",
        "word", "docs", "gmail", "scanned"
    ]

    /// Words so broad they could mean anything.
    public static let genericWords: Set<String> = [
        "stuff", "things", "misc", "various", "general", "other", "others",
        "items", "documents", "files", "pictures", "photos", "material",
        "information", "info", "data", "personal", "private", "important",
        "work"
    ]

    /// Words that say the name was never really decided.
    public static let unclearWords: Set<String> = [
        "unknown", "unnamed", "temp", "tmp", "test", "draft", "final",
        "version", "todo", "xxx", "aaa", "asdf", "qwerty", "pending",
        "unsorted"
    ]

    /// Words that can begin a name and still say nothing.
    static let genericPrefixes: Set<String> = [
        "new", "old", "copy", "backup", "final", "draft", "version",
        "untitled", "unnamed", "unknown"
    ]

    /// Whether a name is too unclear to be worth keeping.
    public static func isUnclear(_ name: String) -> Bool {
        // the name's words without digits or punctuation: "IMG_4832" is "img"
        let words = name.lowercased()
            .split(whereSeparator: { !$0.isLetter })
            .map(String.init)
        guard !words.isEmpty else { return true }
        // a word tells you something when no list claims it
        let tells: (String) -> Bool = { word in
            !defaultNameWords.contains(word) && !toolWords.contains(word)
                && !genericWords.contains(word) && !unclearWords.contains(word)
                && !genericPrefixes.contains(word)
        }
        // and at least one telling word must be a real word, not noise
        let real: (String) -> Bool = { $0.count >= 3 && !looksRandom($0[...]) }
        return words.filter(tells).first(where: real) == nil
    }

    /// Whether a word reads like keyboard noise.
    static func looksRandom(_ word: Substring) -> Bool {
        let letters = word.filter(\.isLetter).lowercased()
        guard letters.count >= 3 else { return false }
        // no vowel at all, or one unbroken run of consonants: neither gets typed on purpose
        if !letters.contains(where: { "aeiouy".contains($0) }) { return true }
        var run = 0
        for letter in letters {
            run = "aeiouy".contains(letter) ? 0 : run + 1
            if run >= 4 { return true }
        }
        return false
    }
}
