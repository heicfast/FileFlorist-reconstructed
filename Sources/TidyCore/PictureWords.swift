import Foundation

// TidyCore/PictureWords.swift — what Vision's labels are worth as a name

/// Judging the labels Vision finds on a picture: which ones say what the
/// picture is of, and which are too broad or too vague to name a file by.
public enum PictureWords {

    // MARK: - Labels

    /// Labels so broad they name nothing in particular. Evidence: the static
    /// string array at 0x1007435b8 (60 entries, the elements from 0x1007435d8:
    /// "recreation", "sport", "weather forecast" (a large string, 16
    /// characters, pointed at from 0x1007435f8), "ballgames", …), built into a
    /// set by the one-time initializer 0x1005538b0.
    static let broad: Set<String> = [
        "recreation", "sport", "weather forecast", "ballgames", "games", "structure",
        "wood processed", "material", "outdoor", "indoor", "land", "sky", "liquid", "water",
        "water body", "animal", "mammal", "bird", "raptor", "arthropods", "insect", "invertebrate",
        "reptile", "plant", "foliage", "people", "adult", "consumable", "food", "baked goods",
        "conveyance", "vehicle", "machine", "tool", "textile", "art", "music",
        "musical instrument", "string instrument", "keyboard instrument", "document",
        "printed page", "electronics", "container", "decoration", "ungulates", "ungulate",
        "canine", "feline", "primate", "rodent", "carnivore", "herbivore", "bovine", "equine",
        "vertebrate", "reptilia", "amphibian", "crustacean", "mollusk"
    ]

    /// Labels too vague to sort by. Evidence: the static string array at
    /// 0x100743438 (22 entries), the one-time initializer 0x100553a30.
    static let vague: Set<String> = [
        "recreation", "sport", "weather forecast", "ballgames", "games", "structure",
        "wood processed", "material", "outdoor", "indoor", "land", "sky", "liquid", "water",
        "water body", "consumable", "conveyance", "textile", "container", "decoration", "media",
        "record"
    ]

    // MARK: - Judging

    /// The labels worth naming by. Evidence: the specialization of
    /// `specific` at 0x100553bb0 — the labels are lowercased first
    /// (`String.lowercased()` through the per-element loop 0x100553c04),
    /// the broad ones are dropped (the set at 0x100776148, the loop
    /// 0x100553ca8-0x100553dcc), and when anything is left it is returned
    /// as it is (0x100553e08-0x100553e1c). When the broad ones took
    /// everything, the lowercased labels are walked from the end
    /// (0x100553e64-0x100553f34) and the last one that is not vague
    /// (the set at 0x100776150) is returned alone, in a one-element array
    /// built by hand (swift_allocObject, count 1 and capacity 2 at
    /// 0x100553f84-0x100553fa0); with none left, the empty array.
    public static func specific(_ labels: [String]) -> [String] {
        let lowered = labels.map { $0.lowercased() }
        let kept = lowered.filter { !broad.contains($0) }
        if !kept.isEmpty { return kept }
        if let last = lowered.last(where: { !vague.contains($0) }) { return [last] }
        return []
    }

    /// Whether a label is really a list of things, not one thing at all.
    /// Evidence: the specialization of `isList` at 0x1005544ac — every
    /// character equal to "," (0x2c, the small string at 0x10055453c) is
    /// appended to a string that starts empty (0x1005544c4) and the answer
    /// is whether that string has more than one character
    /// (`String.count` at 0x100554570, `cset gt` at 0x100554584).
    public static func isList(_ label: String) -> Bool {
        label.filter { $0 == "," }.count > 1
    }

    /// The labels worth a glance, for the name's "about" words: the labels
    /// lowercased, without the broad or vague ones. Evidence: the
    /// specialization of `hints` at 0x100554158 — the per-element
    /// `String.lowercased()` at 0x1005541b0, the broad check from
    /// 0x10055426c, the vague check from 0x100554328, the plain append at
    /// 0x10055441c. The cut to four is the caller's (`readImage`).
    public static func hints(_ labels: [String]) -> [String] {
        labels.map { $0.lowercased() }
            .filter { !broad.contains($0) && !vague.contains($0) }
    }

    /// The one thing a picture is of, from its labels, or nil when there is
    /// no label worth naming by. Evidence: the specialization of `subject`
    /// at 0x100553fd4 — `specific` (0x100553ff4); an empty result is nil
    /// (0x100554000-0x100554114); the first label is kept (0x100554004,
    /// returned at 0x100554148); each label in turn is the candidate
    /// (0x100554044-0x10055406c) and the others are walked (0x10055408c),
    /// a candidate equal to the other skipped (`_stringCompareWithSmolCheck`
    /// at 0x1005540bc), and the first candidate that contains another of
    /// the labels (Foundation's `StringProtocol.contains`, the candidate as
    /// self at 0x1005540d4, the other as the argument at 0x1005540d0) is
    /// the subject (0x1005540e8-0x100554104) — "palm tree" over "tree",
    /// which is how the original names IMG_0001 "Photo of palm tree" where
    /// the first specific label alone ("blue sky") would name it wrong
    /// (run 53110483522).
    public static func subject(_ labels: [String]) -> String? {
        let held = specific(labels)
        for candidate in held {
            for other in held where other != candidate {
                if candidate.contains(other) { return candidate }
            }
        }
        return held.first
    }
}
