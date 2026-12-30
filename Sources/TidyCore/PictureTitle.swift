import Foundation

// TidyCore/PictureTitle.swift — naming a picture from the words it shows

/// The titles of pictures: what a screenshot is of, what a scanned paper is
/// called, and which words on a screen are worth naming a file by.
public enum PictureTitle {

    // MARK: - Patterns

    /// A window's title line, as screenshots print it: "Name — Subtitle".
    public static let windowTitlePattern = #"\s[—–-]\s(safari|google chrome|chrome|firefox|microsoft edge|edge|arc|brave|opera|inbox|mail|finder|preview)$|^(mail|outlook|gmail)\s[—–-]\s"#

    /// A code file's name, as editors print it in their title bars.
    public static let codeTitlePattern = #"^([\w.-]+\.(?:py|js|ts|swift|java|kt|go|rb|rs|c|cpp|h|cs|php|html|css|sh|json|ya?ml|sql))\s[-—–]\s"#

    /// A prompt line, as terminals print it: "name@host:folder $".
    public static let promptPattern = #"^\S+@\S+\s+\S+\s*[%$#]\s+(\S.*)$"#

    /// A presenter's credit, as slide decks and talks print it.
    public static let presenterPattern = #"^\p{Lu}[\p{L}.'’-]+(?: \p{Lu}[\p{L}.'’-]+){0,2}\s*[•|·]\s*(?:January|February|March|April|May|June|July|August|September|October|November|December|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)\.?\s+(?:19|20)\d{2}$"#

    // MARK: - Words that tell

    /// The kinds an alert can call itself.
    public static let alertKinds: Set<String> = [
        "error", "alert", "dialog", "warning"
    ]

    /// Words that introduce a person, for pictures someone sent along.
    public static let fromSomeone: Set<String> = [
        "receipt", "invoice", "bill", "statement",
        "bank statement", "payslip", "pay slip", "salary slip",
        "estimate", "quotation", "tax invoice", "cash receipt",
        "sales receipt"
    ]

    /// The heads of system notices, which never name anything.
    public static let noticeHeads: Set<String> = [
        "notice", "important notice", "public notice", "notice board"
    ]

    /// The buttons alerts print, which are furniture and not words.
    public static let alertButtons: Set<String> = [
        "ok", "cancel", "try again", "retry",
        "dismiss", "close", "allow", "don't allow",
        "got it"
    ]

    /// Kinds that stand on a line of their own in a picture.
    public static let ownLineKinds: Set<String> = [
        "nutrition label", "notice", "terminal", "code",
        "video call", "quote", "book cover", "wireframe",
        "meme", "alert", "email", "balance",
        "otp", "steps"
    ]

    /// Placeholder titles that say nothing at all.
    public static let placeholders: Set<String> = [
        "image", "header", "text block", "button",
        "input", "placeholder", "logo", "nav",
        "navigation", "footer", "card", "search bar",
        "sidebar", "icon", "text field"
    ]

    /// Words that introduce a reference code: invoice numbers, booking codes.
    public static let referenceWords: Set<String> = [
        "order", "qty", "quantity", "ref",
        "reference", "id", "no", "number",
        "invoice", "receipt", "bill", "booking",
        "txn", "transaction", "account", "acct",
        "item", "items", "pnr", "tracking",
        "awb"
    ]

    /// Labels so generic they name nothing.
    public static let generic: Set<String> = [
        "picture", "image", "photo", "photograph",
        "pic", "text", "words", "writing",
        "screen", "screenshot", "graphic", "illustration",
        "design", "page", "document", "file",
        "thing", "object", "item"
    ]

    /// The furniture of books, which never names the file it's printed in.
    public static let bookLines: Set<String> = [
        "a novel", "a memoir", "a thriller", "a mystery",
        "stories", "poems", "a novella"
    ]

    /// Lines that are the headline of what a screenshot shows.
    public static let headlined: Set<String> = [
        "article", "post", "blog post", "blog",
        "story", "news", "news article", "newsletter",
        "essay"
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

    /// A line as a person would read it: long words lowercased, calendar words and "I"
    /// keeping their first letter, short words left alone, and the line capitalised.
    public static func readable(_ line: String) -> String {
        let calendarWords: Set<String> = [
            "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday",
            "january", "february", "march", "april", "june", "july", "august",
            "september", "october", "november", "december", "christmas", "diwali", "eid", "easter",
        ]
        let fillerWords: Set<String> = [
            "me", "my", "you", "the", "and", "for", "one", "on", "of", "to", "in", "at", "is", "it", "vs",
            "a", "an", "be", "we", "us", "our", "all", "get", "got", "new", "now", "out", "how", "why",
            "who", "day", "so", "or", "no", "not", "but", "can", "her", "his", "him", "she", "he", "i",
        ]
        var kept: [String] = []
        let words = line.split(whereSeparator: \.isWhitespace)
        kept.reserveCapacity(words.count)
        for word in words {
            let letters = String(word.filter(\.isLetter))
            if letters.count < 4 && !fillerWords.contains(letters.lowercased()) {
                kept.append(String(word))
            } else if calendarWords.contains(letters.lowercased()) || letters.lowercased() == "i" {
                kept.append(word.prefix(1) + word.dropFirst().lowercased())
            } else {
                kept.append(word.lowercased())
            }
        }
        let text = kept.joined(separator: " ")
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    /// Whether a line is OCR noise: rune soup, lone numbers, bare codes.
    public static func isJunk(_ line: String) -> Bool {
        let bare = line.filter { !$0.isWhitespace }
        guard !bare.isEmpty else { return true }
        let letters = bare.filter(\.isLetter)
        guard Double(letters.count) / Double(bare.count) >= 0.6 else { return true }
        let allowed = "&’.,:!?-+#/()"
        for character in line where !character.isLetter && !character.isNumber && !character.isWhitespace {
            if !allowed.contains(character) { return true }
        }
        return false
    }

    /// Whether a line is what screens print around their content: buttons,
    /// menus, clocks, and the heads of notices.
    public static func isScreenFurniture(_ line: String) -> Bool {
        let bare = line.trimmingCharacters(in: .whitespaces)
        guard bare.filter(\.isLetter).count >= 2 else { return false }
        let options: String.CompareOptions = [.regularExpression, .caseInsensitive]
        if bare.range(of: #"^\d{1,2}:\d{2}(\s?(am|pm))?$"#, options: options) != nil { return true }
        if bare.range(of: #"\b(5g|4g|lte|wi-?fi)\b|•{2,}|^0{3,}"#, options: options) != nil { return true }
        if bare.range(of: #"^(https?://|www\.)|^[a-z0-9-]+(\.[a-z0-9-]+)+(/\S*)?$"#, options: options) != nil { return true }
        if bare.range(of: windowTitlePattern, options: options) != nil { return true }
        return ["safari", "chrome", "messages", "back", "done", "edit", "o a",
                "now playing", "up next", "playing next"].contains(bare.lowercased())
    }

    /// Whether a line is an address: house numbers, post codes, and roads.
    public static func isAddress(_ line: String) -> Bool {
        let bare = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !bare.isEmpty, !bare.contains(" ") else { return false }
        return bare.range(of: #"(?i)^(https?://)?(www\.)?[a-z0-9-]+(\.[a-z0-9-]+)+(/\S*)?$"#, options: .regularExpression) != nil
    }

    /// Whether a line is a reference code: invoice numbers, booking codes.
    public static func isReference(_ line: String) -> Bool {
        if line.range(of: #"#?\d{4,}"#, options: .regularExpression) != nil { return false }
        return line.lowercased().split(separator: " ").allSatisfy { referenceWords.contains(String($0)) }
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
    /// Every kind a picture can be, named as a picture would print it.
    public static let kinds = [
        "business card", "book cover", "sticky note",
        "to-do list", "music player", "bank statement",
        "boarding pass", "quote card", "shop sign",
        "whiteboard", "email", "chat",
        "message", "sign", "poster",
        "flyer", "banner", "advert",
        "menu", "recipe", "receipt",
        "ticket", "invitation", "map",
        "chart", "graph", "dashboard",
        "slide", "presentation", "meme",
        "quote", "logo", "wireframe",
        "mockup", "article", "certificate",
        "note", "list", "letter",
        "form", "weather forecast", "forecast",
        "song", "order", "error",
        "dialog", "calendar", "invoice",
        "diagram", "flowchart"
    ]

    /// The kind a line names, in the singular, when it names one at all.
    public static func kindNamed(in line: String) -> String? {
        let plain = Classifier.plain(line)
        for kind in kinds {
            if Classifier.has(kind, in: plain) || Classifier.has(kind + "s", in: plain) { return kind }
        }
        return nil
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
