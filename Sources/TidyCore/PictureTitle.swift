import Foundation

// TidyCore/PictureTitle.swift — naming a picture from the words it shows

/// The titles of pictures: what a screenshot is of, what a scanned paper is
/// called, and which words on a screen are worth naming a file by.
public enum PictureTitle {

    // MARK: - Patterns

    /// A window's title line, as screenshots print it: "Name — Subtitle".
    public static let windowTitlePattern = #"[^\n—–]{2,40} [—–] [^\n—–]{2,40}"#

    /// A code file's name, as editors print it in their title bars.
    public static let codeTitlePattern = #"[A-Za-z0-9_+.-]+\.(swift|py|js|ts|rs|go|java|c|cpp|h|rb|php|sh|css|html|json|md|ya?ml)"#

    /// A prompt line, as terminals print it: "name@host:folder $".
    public static let promptPattern = #"[a-z_][a-z0-9_-]*@[a-z0-9.-]+:[^ ]* [$%>#]"#

    /// A presenter's credit, as slide decks and talks print it.
    public static let presenterPattern = #"(?i)(presented|presenter|speaker|host) by:? [A-Z][A-Za-z. -]{2,40}"#

    // MARK: - Words that tell

    /// The kinds an alert can call itself.
    public static let alertKinds: Set<String> = [
        "error", "warning", "caution", "critical", "alert", "failure", "failed",
        "problem", "attention"
    ]

    /// Words that introduce a person, for pictures someone sent along.
    public static let fromSomeone: Set<String> = ["from", "by", "sender", "sent", "shared"]

    /// The heads of system notices, which never name anything.
    public static let noticeHeads: Set<String> = [
        "notice", "attention", "important", "system", "software update",
        "update available", "reminder", "storage almost full"
    ]

    /// The buttons alerts print, which are furniture and not words.
    public static let alertButtons: Set<String> = [
        "ok", "okay", "cancel", "don't allow", "allow", "later", "remind me later",
        "install", "not now", "got it", "close", "continue", "retry", "skip",
        "agree", "disagree", "yes", "no", "next", "back", "done", "save", "open"
    ]

    /// Kinds that stand on a line of their own in a picture.
    public static let ownLineKinds: Set<String> = [
        "invoice", "receipt", "ticket", "boarding pass", "password", "login",
        "checkout", "cart", "settings", "preferences", "reservation", "booking"
    ]

    /// Placeholder titles that say nothing at all.
    public static let placeholders: Set<String> = [
        "untitled", "untitled document", "untitled folder", "new document",
        "document", "image", "photo", "screenshot", "screen shot", "img", "dsc",
        "picture", "untitle"
    ]

    /// Words that introduce a reference code: invoice numbers, booking codes.
    public static let referenceWords: Set<String> = [
        "invoice", "receipt", "order", "reference", "ref", "number", "no",
        "confirmation", "booking", "ticket", "flight", "account", "tracking", "id"
    ]

    /// Labels so generic they name nothing.
    public static let generic: Set<String> = [
        "document", "file", "image", "picture", "photo", "screenshot", "screen",
        "page", "paper", "text", "window", "app", "application", "website",
        "webpage", "browser", "desktop", "home screen", "notification"
    ]

    /// The furniture of books, which never names the file it's printed in.
    public static let bookLines: Set<String> = [
        "table of contents", "contents", "chapter", "index", "preface", "foreword",
        "appendix", "glossary", "bibliography", "copyright", "all rights reserved",
        "about the author"
    ]

    /// Lines that are the headline of what a screenshot shows.
    public static let headlined: Set<String> = [
        "welcome", "what's new", "get started", "introducing", "now available",
        "new in", "release notes", "breaking", "top story", "announcing"
    ]

    // MARK: - Which one it is

    /// The reference a word points at — the number beside "Invoice", the code
    /// beside "Booking" — read from the picture's own words.
    public static func which(for word: String, in content: FileContent) -> String? {
        // The token glued to the word on the same line: "Invoice #1042".
        func short(_ line: String) -> String? {
            guard let spot = line.range(of: word, options: .caseInsensitive) else { return nil }
            let rest = line[spot.upperBound...].drop { $0 == ":" || $0 == " " || $0 == "#" }
            let token = rest.prefix { !$0.isWhitespace }
            guard token.count >= 2, token.count <= 24,
                  token.contains(where: \.isNumber) else { return nil }
            return String(token)
        }
        // A whole short line that is itself the reference: "INV-2026-1042".
        func whole(_ line: String?) -> String? {
            guard let line, line.count >= 4, line.count <= 32, isReference(line) else { return nil }
            return line
        }
        let lines = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map(String.init)
        for line in lines {
            if let token = short(line) { return token }
        }
        for line in lines where line.count <= 32 {
            if let held = whole(line) { return held }
        }
        // The printed codes carry references of their own.
        for code in content.codes ?? [] {
            if let reference = code.reference, !reference.isEmpty { return reference }
        }
        return nil
    }

    // MARK: - Judging lines

    /// A line washed of the marks screens print: pipes, carets, lone bullets.
    public static func readable(_ line: String) -> String {
        let washed = line.replacingOccurrences(of: "|", with: " ")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        return washed.trimmingCharacters(in: CharacterSet(charactersIn: "•‣⁃·▪▫-—–"))
    }

    /// Whether a line is OCR noise: rune soup, lone numbers, bare codes.
    public static func isJunk(_ line: String) -> Bool {
        let bare = line.trimmingCharacters(in: .whitespaces)
        guard !bare.isEmpty else { return true }
        guard bare.contains(where: \.isLetter) else { return true }
        if Double(bare) != nil { return true }
        let odd = bare.filter { !$0.isLetter && !$0.isNumber && !$0.isWhitespace && !$0.isPunctuation }
        return odd.count > max(2, bare.count / 3)
    }

    /// Whether a line is what screens print around their content: buttons,
    /// menus, clocks, and the heads of notices.
    public static func isScreenFurniture(_ line: String) -> Bool {
        let bare = line.trimmingCharacters(in: .whitespaces).lowercased()
        guard !bare.isEmpty else { return false }
        if alertButtons.contains(bare) || noticeHeads.contains(bare) { return true }
        if bare.hasPrefix("file ") && bare.contains("edit") { return true }
        if bare.range(of: #"^([0-9]{1,2}:[0-9]{2}( ?[ap]m)?|100%|wifi|bluetooth|battery)$"#,
                      options: .regularExpression) != nil { return true }
        return false
    }

    /// Whether a line is an address: house numbers, post codes, and roads.
    public static func isAddress(_ line: String) -> Bool {
        let roads = ["street", "st", "road", "rd", "avenue", "ave", "lane", "ln",
                     "drive", "dr", "boulevard", "blvd", "court", "ct", "place",
                     "pl", "way", "suite", "ste", "floor", "po box"]
        let words = line.split(separator: " ")
        guard words.count >= 2, words.count <= 8 else { return false }
        let lowered = words.map { $0.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ",.")) }
        guard lowered.contains(where: roads.contains) else { return false }
        let startsNumber = lowered.first?.contains(where: \.isNumber) == true
        let holdsPostCode = lowered.contains { $0.range(of: "[0-9]{4,6}", options: .regularExpression) != nil }
        return startsNumber || holdsPostCode
    }

    /// Whether a line is a reference code: invoice numbers, booking codes.
    public static func isReference(_ line: String) -> Bool {
        let bare = line.trimmingCharacters(in: .whitespaces)
        guard bare.count >= 4, bare.count <= 32,
              bare.contains(where: \.isNumber) else { return false }
        let lowered = bare.lowercased()
        if referenceWords.contains(where: { lowered.contains($0) }) { return true }
        return bare.range(of: "[A-Z]{2,}-[0-9]{2,}", options: .regularExpression) != nil
    }

    /// Whether the picture's own labels already say a word, so a title needn't.
    public static func seen(_ word: String, in content: FileContent) -> Bool {
        let wanted = word.lowercased()
        guard !wanted.isEmpty else { return false }
        return content.imageLabels.contains { $0.lowercased().contains(wanted) }
            || content.imageHints.contains { $0.lowercased().contains(wanted) }
    }

    /// Whether a line is the picture's heading: printed early, short, and tall.
    public static func isHeading(_ line: String, of content: FileContent) -> Bool {
        let bare = readable(line)
        guard bare.count >= 3, bare.count <= 48, !isJunk(bare) else { return false }
        let lines = content.text.split(separator: "\n").map { readable(String($0)) }
        guard let place = lines.firstIndex(of: bare) else { return false }
        return place < 4 || content.headings.contains(bare)
    }

    // MARK: - What a picture is

    /// What a line says the picture is of, when it says it plainly.
    public static func what(_ line: String) -> String? {
        let bare = readable(line)
        guard bare.count >= 3, bare.count <= 64 else { return nil }
        guard bare.split(separator: " ").count <= 8 else { return nil }
        guard !isJunk(bare), !isScreenFurniture(bare), !isAddress(bare) else { return nil }
        guard !placeholders.contains(bare.lowercased()) else { return nil }
        guard !generic.contains(bare.lowercased()) else { return nil }
        return bare
    }

    /// The subject when a line describes the picture in so many words.
    public static func described(_ line: String) -> String? {
        let lowered = line.lowercased()
        for head in ["photo of", "picture of", "screenshot of", "image of",
                     "photo showing", "picture showing", "scan of"] {
            if let spot = lowered.range(of: head) {
                let subject = String(line[spot.upperBound...]).trimmingCharacters(in: .whitespaces)
                if subject.count >= 2 { return subject }
            }
        }
        return nil
    }

    /// The theme a line's words point at, for sorting pictures by subject.
    public static func theme(of line: String) -> Theme? {
        let words = Set(line.lowercased()
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map(String.init))
        guard !words.isEmpty else { return nil }
        var votes: [Theme: Int] = [:]
        for (theme, keys) in themesWords {
            votes[theme] = words.filter { keys.contains($0) }.count
        }
        guard let winner = votes.max(by: { $0.value < $1.value }), winner.value > 0 else { return nil }
        return winner.key
    }

    /// The words each theme goes by.
    static let themesWords: [Theme: Set<String>] = [
        .nature: ["mountain", "forest", "beach", "sunset", "sunrise", "flower", "tree",
                  "river", "lake", "ocean", "sky", "park", "garden", "leaf", "snow"],
        .food: ["food", "meal", "dinner", "lunch", "breakfast", "coffee", "cake",
                "restaurant", "menu", "recipe", "pizza", "sushi", "kitchen", "baking"],
        .people: ["people", "family", "mom", "dad", "baby", "wedding", "birthday",
                  "grandma", "grandpa", "kids", "home", "brother", "sister", "friend"],
        .animals: ["dog", "cat", "bird", "horse", "animal", "puppy", "kitten", "zoo",
                   "fish", "rabbit", "pet"],
        .travel: ["flight", "airport", "hotel", "passport", "ticket", "trip", "travel",
                  "boarding", "train", "map", "vacation", "holiday", "itinerary"],
        .style: ["outfit", "fashion", "dress", "shirt", "shoes", "style", "wardrobe",
                 "jewellery", "jewelry", "makeup", "haircut"],
        .spaces: ["room", "kitchen", "living", "bedroom", "house", "office", "studio",
                  "interior", "balcony", "garden", "building", "apartment"],
        .sport: ["football", "soccer", "tennis", "cricket", "basketball", "match",
                 "game", "score", "goal", "stadium", "run", "gym", "race"],
        .music: ["music", "song", "concert", "guitar", "piano", "album", "playlist",
                 "band", "singer", "spotify", "vinyl"],
        .work: ["meeting", "invoice", "report", "project", "email", "presentation",
                "spreadsheet", "document", "contract", "office", "code", "server"],
        .text: ["screenshot", "note", "message", "chat", "reply", "form", "letter",
                "certificate", "card", "slide", "page"]
    ]

    /// The kind a line names outright: "INVOICE", "Boarding Pass".
    public static func kindNamed(in line: String) -> String? {
        let words = line.lowercased()
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map(String.init)
        guard !words.isEmpty, words.count <= 3 else { return nil }
        let held = words.filter { ownLineKinds.contains($0) }
        guard !held.isEmpty else { return nil }
        return held.joined(separator: " ")
    }

    // MARK: - Putting titles together

    /// A title put together from what a thing is and which one it is.
    public static func compose(what: String, which: String) -> String {
        let subject = what.trimmingCharacters(in: .whitespaces)
        let reference = which.trimmingCharacters(in: .whitespaces)
        if subject.isEmpty { return reference }
        if reference.isEmpty { return subject }
        return "\(subject) \(reference)"
    }

    /// Whether a title and a summary say the same thing, word for word.
    public static func agrees(_ title: String, summary: String) -> Bool {
        func words(_ line: String) -> Set<String> {
            Set(line.lowercased()
                .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
                .map(String.init))
        }
        let held = words(title)
        let said = words(summary)
        guard !held.isEmpty, !said.isEmpty else { return false }
        return !held.isDisjoint(with: said)
    }

    /// Whether a line tells anything beyond what the summary already says.
    public static func tells(_ line: String, beyond summary: String) -> Bool {
        let held = line.lowercased()
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map(String.init)
        let known = Set(summary.lowercased()
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map(String.init))
        return held.contains { !known.contains($0) }
    }

    /// The biggest line a picture prints, when it prints one worth naming.
    public static func printed(_ line: String, in content: FileContent) -> String? {
        let bare = readable(line)
        guard !bare.isEmpty else { return nil }
        guard !isJunk(bare), !isScreenFurniture(bare), !isAddress(bare) else { return nil }
        let lowered = bare.lowercased()
        guard !placeholders.contains(lowered) else { return nil }
        guard !bookLines.contains(where: { lowered.hasPrefix($0) }) else { return nil }
        return bare
    }

    /// The kind of picture this is, from what it shows of the world.
    public static func kind(from content: FileContent, screenshot: Bool, screenLike: Bool) -> String? {
        let lines = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map(String.init)
        if screenshot || screenLike {
            for line in lines {
                let bare = line.trimmingCharacters(in: .whitespaces)
                if bare.range(of: codeTitlePattern, options: .regularExpression) != nil { return "code" }
                if bare.range(of: promptPattern, options: .regularExpression) != nil { return "terminal" }
                if bare.range(of: presenterPattern, options: .regularExpression) != nil { return "presentation" }
                let lowered = bare.lowercased()
                if alertKinds.contains(where: { lowered.hasPrefix($0) }) { return "alert" }
            }
            return "screenshot"
        }
        if let named = content.headings.compactMap({ kindNamed(in: $0) }).first { return named }
        if !(content.codes ?? []).isEmpty { return "document" }
        return nil
    }

    /// The title the rules would give a picture, read from its own lines.
    public static func forRules(heading: String?, content: FileContent, screenshot: Bool, screenLike: Bool) -> String? {
        let lines = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map(String.init)
        // Screenshots are named by what they show of the screen.
        if screenshot || screenLike {
            for line in lines {
                let bare = readable(line)
                guard bare.count >= 3, !isScreenFurniture(bare), !isJunk(bare) else { continue }
                if bare.range(of: windowTitlePattern, options: .regularExpression) != nil,
                   let held = sides(of: bare) {
                    if !generic.contains(held.name.lowercased()) { return held.name }
                }
            }
            for line in lines {
                let lowered = readable(line).lowercased()
                if headlined.contains(where: { lowered.hasPrefix($0) }) { return readable(line) }
            }
        }
        // Photos someone sent carry their name in a "from" line.
        for line in lines {
            let words = line.split(separator: " ").map(String.init)
            guard words.count >= 2, fromSomeone.contains(words[0].lowercased()) else { continue }
            let who = words.dropFirst().joined(separator: " ")
            if who.count >= 2, who.count <= 40, !isAddress(who) { return who }
        }
        // What the picture is, said in so many words, beats any heading.
        for line in lines {
            if let subject = described(line) { return subject }
        }
        guard let heading, !heading.isEmpty else { return nil }
        return printed(heading, in: content)
    }

    /// A title made sharper by what the picture also shows.
    public static func sharpened(_ title: String, summary: String, content: FileContent) -> String {
        let sharper = title.trimmingCharacters(in: .whitespaces)
        guard !sharper.isEmpty else { return summary }
        // A generic title is sharpened by any line that tells more than the summary.
        guard generic.contains(sharper.lowercased()) else { return sharper }
        for line in content.text.split(separator: "\n").map(String.init) {
            let bare = readable(line)
            guard bare.count >= 3, bare.count <= 48,
                  !isJunk(bare), !isScreenFurniture(bare), !isAddress(bare),
                  tells(bare, beyond: summary) else { continue }
            if let held = what(bare) { return held }
        }
        return sharper
    }

    /// The title for a picture when the model has had its say.
    public static func forModel(title: String, whatItIs: String, whichOne: String, summary: String, content: FileContent) -> String? {
        let kind = whatItIs.trimmingCharacters(in: .whitespaces)
        let one = whichOne.trimmingCharacters(in: .whitespaces)
        // A picture the model couldn't read keeps whatever the rules found.
        if kind.isEmpty && one.isEmpty {
            return title.isEmpty ? nil : title
        }
        var made = compose(what: kind, which: one)
        // Never claim what the picture's own words don't support.
        made = sharpened(made, summary: summary, content: content)
        return made.isEmpty ? nil : made
    }

    /// Whether a picture's own words name it: the line that says what it is,
    /// with the word it must have and the word it must not.
    public static func ownWords(_ line: String, naming: String, not: String, in content: FileContent) -> Bool {
        // The words a line holds, as a set, for telling one kind from another.
        let words: (String) -> Set<String> = { held in
            Set(held.lowercased()
                .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
                .map(String.init))
        }
        let bare = readable(line)
        guard !bare.isEmpty, !isJunk(bare), !isScreenFurniture(bare) else { return false }
        let held = words(bare)
        if !naming.isEmpty, !held.contains(naming.lowercased()) { return false }
        if !not.isEmpty, held.contains(not.lowercased()) { return false }
        return true
    }

    /// What an alert says, with its buttons and furniture taken off.
    public static func message(_ line: String) -> String {
        line.split(separator: " ")
            .filter { !alertButtons.contains($0.lowercased()) }
            .joined(separator: " ")
    }

    // MARK: - Inside

    /// The two sides of a window's title line, when it really has both.
    static func sides(of line: String) -> (name: String, rest: String)? {
        for dash in [" — ", " – ", " - "] {
            let held = line.components(separatedBy: dash)
            guard held.count >= 2 else { continue }
            let name = held[0].trimmingCharacters(in: .whitespaces)
            let rest = held[1].trimmingCharacters(in: .whitespaces)
            guard name.count >= 2, rest.count >= 2 else { continue }
            return (name, rest)
        }
        return nil
    }
}
