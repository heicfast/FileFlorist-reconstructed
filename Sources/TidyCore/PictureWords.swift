import Foundation

// TidyCore/PictureWords.swift — what Vision's labels are worth as a name

/// Judging the labels Vision finds on a picture: which ones say what the
/// picture is of, and which are too broad or too vague to name a file by.
public enum PictureWords {

    // MARK: - Labels

    /// Labels so broad they name nothing in particular.
    public static let broad: Set<String> = [
        "object", "text", "screenshot", "wallpaper", "background", "interface",
        "device", "computer", "screen", "monitor", "keyboard", "font", "graphic",
        "design", "pattern", "material", "surface", "equipment", "appliance",
        "product", "furniture", "building", "room", "city", "area"
    ]

    /// Labels too vague to sort by.
    public static let vague: Set<String> = [
        "close-up", "macro", "angle", "view", "shot", "scene", "still", "frame",
        "photograph", "snapshot", "image", "picture", "sample", "example",
        "layout", "illustration", "vector", "render", "stock", "clip art",
        "art", "display", "cover"
    ]

    // MARK: - Judging

    /// The labels worth naming by, with the broad and vague ones washed out.
    public static func specific(_ labels: [String]) -> [String] {
        labels.map { $0.lowercased().trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .filter { !broad.contains($0) && !vague.contains($0) }
            .filter { $0.count >= 3 }
    }

    /// Whether a label is really a list of things, not one thing at all.
    public static func isList(_ label: String) -> Bool {
        let marks = label.filter { $0 == "," || $0 == "/" || $0 == "&" }
        guard !marks.isEmpty else { return false }
        return label.split(separator: " ").count >= 3
    }

    /// The one thing a picture is of, from its labels, or nil when the labels
    /// can't agree on a subject.
    public static func subject(_ labels: [String]) -> String? {
        let held = specific(labels).filter { !isList($0) }
        guard let best = held.first else { return nil }
        // Vision's first specific label is its best guess; long ones are trimmed.
        let words = best.split(separator: " ").map(String.init)
        guard words.count > 4 else { return best }
        return words.prefix(4).joined(separator: " ")
    }

    /// Naming hints from labels: the specific ones, titled the way names go.
    public static func hints(_ labels: [String]) -> [String] {
        var made: [String] = []
        for label in specific(labels).prefix(4) where !isList(label) {
            let titled = label.split(separator: " ").map { word in
                word.prefix(1).uppercased() + word.dropFirst()
            }.joined(separator: " ")
            if !made.contains(titled) { made.append(titled) }
        }
        return made
    }
}
