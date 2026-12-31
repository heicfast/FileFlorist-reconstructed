import Foundation

// TidyCore/PictureTitle.swift — naming a picture from the words it shows

/// The titles of pictures: what a screenshot is of, what a scanned paper is
/// called, and which words on a screen are worth naming a file by.
enum PictureTitle {

    // MARK: - Patterns

    /// A window's title line, as screenshots print it: "Name — Subtitle".
    static let windowTitlePattern = #"\s[—–-]\s(safari|google chrome|chrome|firefox|microsoft edge|edge|arc|brave|opera|inbox|mail|finder|preview)$|^(mail|outlook|gmail)\s[—–-]\s"#

    /// A code file's name, as editors print it in their title bars.
    static let codeTitlePattern = #"^([\w.-]+\.(?:py|js|ts|swift|java|kt|go|rb|rs|c|cpp|h|cs|php|html|css|sh|json|ya?ml|sql))\s[-—–]\s"#

    /// A prompt line, as terminals print it: "name@host:folder $".
    static let promptPattern = #"^\S+@\S+\s+\S+\s*[%$#]\s+(\S.*)$"#

    /// A presenter's credit, as slide decks and talks print it.
    static let presenterPattern = #"^\p{Lu}[\p{L}.'’-]+(?: \p{Lu}[\p{L}.'’-]+){0,2}\s*[•|·]\s*(?:January|February|March|April|May|June|July|August|September|October|November|December|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)\.?\s+(?:19|20)\d{2}$"#

    // MARK: - Words that tell

    /// The kinds an alert can call itself.
    static let alertKinds: Set<String> = [
        "error", "alert", "dialog", "warning"
    ]

    /// Words that introduce a person, for pictures someone sent along.
    static let fromSomeone: Set<String> = [
        "receipt", "invoice", "bill", "statement",
        "bank statement", "payslip", "pay slip", "salary slip",
        "estimate", "quotation", "tax invoice", "cash receipt",
        "sales receipt"
    ]

    /// The heads of system notices, which never name anything.
    static let noticeHeads: Set<String> = [
        "notice", "important notice", "public notice", "notice board"
    ]

    /// The buttons alerts print, which are furniture and not words.
    static let alertButtons: Set<String> = [
        "ok", "cancel", "try again", "retry",
        "dismiss", "close", "allow", "don't allow",
        "got it"
    ]

    /// Kinds that stand on a line of their own in a picture.
    static let ownLineKinds: Set<String> = [
        "nutrition label", "notice", "terminal", "code",
        "video call", "quote", "book cover", "wireframe",
        "meme", "alert", "email", "balance",
        "otp", "steps"
    ]

    /// Placeholder titles that say nothing at all.
    static let placeholders: Set<String> = [
        "image", "header", "text block", "button",
        "input", "placeholder", "logo", "nav",
        "navigation", "footer", "card", "search bar",
        "sidebar", "icon", "text field"
    ]

    /// Words that introduce a reference code: invoice numbers, booking codes.
    static let referenceWords: Set<String> = [
        "order", "qty", "quantity", "ref",
        "reference", "id", "no", "number",
        "invoice", "receipt", "bill", "booking",
        "txn", "transaction", "account", "acct",
        "item", "items", "pnr", "tracking",
        "awb"
    ]

    /// Labels so generic they name nothing.
    static let generic: Set<String> = [
        "picture", "image", "photo", "photograph",
        "pic", "text", "words", "writing",
        "screen", "screenshot", "graphic", "illustration",
        "design", "page", "document", "file",
        "thing", "object", "item"
    ]

    /// The furniture of books, which never names the file it's printed in.
    static let bookLines: Set<String> = [
        "a novel", "a memoir", "a thriller", "a mystery",
        "stories", "poems", "a novella"
    ]

    /// Lines that are the headline of what a screenshot shows.
    static let headlined: Set<String> = [
        "article", "post", "blog post", "blog",
        "story", "news", "news article", "newsletter",
        "essay"
    ]

    // MARK: - Which one it is

    /// The reference a word points at — the number beside "Invoice", the code
    /// beside "Booking" — read from the picture's own words, one branch per kind.
    /// Evidence: which(for:) specialization 0x100549798 (switch on the word,
    /// compares 0x100549f64 "weather", 0x10054a098 "map", 0x10054a59c "order",
    /// 0x10054a918 "invitation", 0x10054addc "recipe", 0x10054b0ac "article",
    /// 0x10054b340 "email", 0x10054b7a0 "balance", 0x10054bb38 "otp",
    /// 0x10054be38 "steps", 0x10054bebc "song", 0x10054c070 "nutrition label",
    /// 0x10054c1d0 "notice", 0x10054c6f8 "terminal", 0x10054c858 "code",
    /// 0x10054cd64 "quote", 0x10054cee8 "book cover", 0x10054d0ec "wireframe",
    /// 0x10054d184 "slide", 0x10054d1d0 "ad", 0x10054d25c "meme", 0x10054d3e0
    /// "alert", 0x10054d484 "video call"); short #1 at 0x1005445ac; whole #1 at
    /// 0x100544694 (pattern 0x1006d7200 at 0x100544b34); closure #20 at
    /// 0x100542688 (0x1006d7910), closure #22 at 0x100542800, #23 at 0x100542a04,
    /// #24 at 0x100542988, #25 at 0x100542ba4 (0x1006d7280).
    static func which(for word: String, in content: FileContent) -> String? {
        // The token glued to the word on the same line: "Invoice #1042".
        func short(_ line: String) -> String? {
            guard let spot = line.range(of: word, options: .caseInsensitive) else { return nil }
            let rest = line[spot.upperBound...].drop { $0 == ":" || $0 == " " || $0 == "#" }
            let token = rest.prefix { !$0.isWhitespace }
            guard token.count >= 2, token.count <= 24,
                  token.contains(where: \.isNumber) else { return nil }
            return String(token)
        }
        // A whole line that is itself the reference: "INV-2026-1042", so long as
        // it is not a heading a recipe or an invitation begins with.
        func whole(_ line: String?) -> String? {
            guard let line, line.count >= 4, line.count <= 32 else { return nil }
            if line.range(of: #"(?i)^(by|ingredients|method|directions|serves|menu|rsvp|a novel|presents|with|and|or)\b"#,
                          options: .regularExpression) != nil { return nil }
            let parts = line.split(separator: " ", omittingEmptySubsequences: true)
            guard parts.count >= 1, parts.count <= 3, parts.allSatisfy({ $0.contains(where: \.isNumber) }) else { return nil }
            return line
        }
        let lines = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let said = lines.filter { !isScreenFurniture($0) }
        let caseInsensitive: String.CompareOptions = [.regularExpression, .caseInsensitive]
        switch word {
        case "weather":
            // The temperature's line, and the word for the day printed just above it.
            for (place, line) in lines.enumerated()
            where line.range(of: #"^-?\d{1,3}\s?°[CF]?$"#, options: .regularExpression) != nil {
                guard place > 0 else { continue }
                for before in lines[..<place].reversed() where !isScreenFurniture(before) {
                    if before.contains(where: \.isNumber) { break }
                    return short(before)
                }
            }
        case "map":
            // The place after "to", and the step after the directions.
            let to = /(?i)\bto\s+([^•\n]{3,40}?)\s*(?:•|\n|$)/
            for line in lines {
                if let held = try? to.firstMatch(in: line[...]),
                   let token = short(String(held.1).trimmingCharacters(in: .whitespaces)) { return token }
            }
            for (place, line) in lines.enumerated()
            where line.range(of: #"(?i)^(directions|route)$"#, options: .regularExpression) != nil {
                if place + 1 < lines.count, let token = short(lines[place + 1]) { return token }
                if place + 2 < lines.count, let token = short(lines[place + 2]) { return token }
            }
        case "order":
            // The order's own line, named as a window names a page: "Order #1042 — Shop".
            let titled = /^(.{2,40}?)\s[—–-]\s.*(?i:order)/
            for line in lines {
                if let held = try? titled.firstMatch(in: line[...]) {
                    let name = String(held.1).trimmingCharacters(in: .whitespaces)
                    if let token = short(name) ?? whole(name) { return token }
                }
            }
            for line in said
            where line.range(of: "out for delivery|arriving|delivered|shipped|ordered|\\border\\b|qty|track|expected|on the way|#\\d",
                             options: caseInsensitive) != nil
            || line.range(of: #"(?i)\b\d+\s?(min|km|mi|h)\b"#, options: .regularExpression) != nil {
                if let token = short(line) { return token }
                if (try? titled.firstMatch(in: line[...])) != nil, let token = whole(line) { return token }
            }
        case "invitation":
            // Who invites, and what they ask for.
            for line in lines
            where line.range(of: "you are invited|you're invited|invited|join us|please join|save the date|together with|celebrate|rsvp|presents",
                             options: caseInsensitive) != nil {
                if let token = short(line) { return token }
            }
        case "recipe":
            for line in said
            where line.range(of: #"(?i)^ingredients\b"#, options: .regularExpression) != nil {
                if let token = short(line) { return token }
                if let token = whole(line) { return token }
            }
        case "article":
            for line in said
            where line.range(of: #"(?i)\bmin read\b"#, options: .regularExpression) != nil {
                if let token = short(line) { return token }
                if let token = whole(line) { return token }
            }
        case "email":
            // The sender's line: "From: Anna Lee", "By Anna Lee".
            for line in lines
            where line.range(of: #"(?i)^from:?\s"#, options: .regularExpression) != nil
            || line.range(of: #"(?i)^by\s"#, options: .regularExpression) != nil {
                if let token = short(line) { return token }
                let sender = line.split(separator: " ").suffix(2).joined(separator: " ").uppercased()
                if said.contains(where: { $0.uppercased() == sender }), let token = whole(line) { return token }
            }
        case "balance":
            for line in lines
            where line.range(of: #"(?i)balance|account|savings"#, options: .regularExpression) != nil {
                let kept = line.split(separator: " ").joined(separator: " ")
                if let token = short(kept) { return token }
                var rest = line.split(separator: " ").map(String.init)
                if rest.count >= 13 { rest.removeFirst() }
                if let token = short(rest.joined(separator: " ")) { return token }
            }
        case "otp":
            let sender = /[—–-]\s*([A-Z][\w&.' -]{2,40}?)\s*$/
            for line in lines {
                if let token = short(line) { return token }
                if let held = try? sender.firstMatch(in: line[...]) {
                    let name = String(held.1).trimmingCharacters(in: .whitespaces)
                    if let token = short(name) { return token }
                }
            }
        case "steps":
            return "daily"
        case "song":
            for line in lines
            where line.range(of: #"\d{1,2}:\d{2}"#, options: caseInsensitive) != nil {
                if let token = short(line) { return token }
            }
        case "nutrition label":
            for line in lines
            where line.range(of: #"(?i)\bnutrition(al)? (facts|information)\b"#, options: .regularExpression) != nil {
                if let token = short(line) { return token }
            }
        case "notice":
            // When a notice is for: the words around "starts", "tomorrow" and the like.
            let when: Set<String> = ["starts", "begins", "closes", "off", "shall", "would", "in", "by", "this", "today", "tomorrow"]
            let dated = lines.filter { line in
                line.split(separator: " ").contains { when.contains($0.lowercased()) }
            }.joined(separator: " ")
            let trimmed = dated.trimmingCharacters(in: .punctuationCharacters)
            if let token = short(trimmed) { return token }
            for line in lines where line.range(of: promptPattern, options: .regularExpression) != nil {
                if let token = short(line) { return token }
            }
        case "terminal":
            let prompt = /^\S+@\S+\s+\S+\s*[%$#]\s+(\S.*)$/
            for line in lines {
                if let held = try? prompt.firstMatch(in: line[...]) {
                    let command = String(held.1).trimmingCharacters(in: .whitespaces)
                    if let token = short(command) { return token }
                }
            }
        case "code":
            let file = /^([\w.-]+\.[A-Za-z]{1,5})\s/
            for line in lines.prefix(2) where line.range(of: codeTitlePattern, options: .regularExpression) != nil {
                if let token = short(line) { return token }
                if let held = try? file.firstMatch(in: line[...]),
                   let token = short(String(held.1).trimmingCharacters(in: .whitespaces)) { return token }
            }
        case "quote":
            let bookish = lines.filter { bookLines.contains($0.lowercased()) }.count
            for line in lines where line.range(of: #"^[—–-]\s*\p{L}"#, options: .regularExpression) != nil {
                if bookish > 0, let token = short(line) { return token }
                let cleaned = said.joined(separator: " ").replacingOccurrences(of: "\"“”'‘’.,:;", with: "")
                if let token = short(cleaned) { return token }
            }
        case "book cover":
            // The book's own lines, with "— after …" and the like taken off the front.
            let kept = lines.filter { !bookLines.contains($0.lowercased()) }
                .map { $0.replacingOccurrences(of: "^[—–-]\\s*(?:after\\s+)?", with: "", options: .regularExpression) }
            if let token = short(kept.joined(separator: " ")) { return token }
        case "wireframe":
            if let first = lines.first(where: { placeholders.contains($0.lowercased()) }),
               let token = short(first) { return token }
        case "slide":
            if let token = short(lines.prefix(2).joined(separator: " ")) { return token }
        case "ad":
            if let token = short(lines.joined(separator: " ")) { return token }
        case "meme":
            let text = lines.prefix(2).joined(separator: " ")
            if let token = short(readable(text)) { return token }
        case "alert":
            if lines.contains(where: { $0.hasSuffix(".") }), let token = short(lines.joined(separator: " ")) { return token }
        case "video call":
            // Who is still on the call: the names printed above "Leave".
            if lines.contains(where: { $0.range(of: #"(?i)•\s*leave$"#, options: .regularExpression) != nil }) {
                let callers = lines.map {
                    $0.replacingOccurrences(of: #"(?i)\s*•\s*leave$"#, with: "", options: .regularExpression)
                }
                if let token = short(callers.joined(separator: " ")) { return token }
            }
        default:
            break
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
    static func readable(_ line: String) -> String {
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
    /// Evidence: isJunk specialization 0x10054f86c — the punctuation a line may
    /// keep is the literal at 0x1006d7980, `"&'’.,:!?-+#/()"`.
    static func isJunk(_ line: String) -> Bool {
        let bare = line.filter { !$0.isWhitespace }
        guard !bare.isEmpty else { return true }
        let letters = bare.filter(\.isLetter)
        guard Double(letters.count) / Double(bare.count) >= 0.6 else { return true }
        let allowed = "&'’.,:!?-+#/()"
        for character in line where !character.isLetter && !character.isNumber && !character.isWhitespace {
            if !allowed.contains(character) { return true }
        }
        return false
    }

    /// Whether a line is what screens print around their content: buttons,
    /// menus, clocks, and the heads of notices.
    static func isScreenFurniture(_ line: String) -> Bool {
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
    static func isAddress(_ line: String) -> Bool {
        let bare = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !bare.isEmpty, !bare.contains(" ") else { return false }
        return bare.range(of: #"(?i)^(https?://)?(www\.)?[a-z0-9-]+(\.[a-z0-9-]+)+(/\S*)?$"#, options: .regularExpression) != nil
    }

    /// Whether a line is a reference code: invoice numbers, booking codes.
    static func isReference(_ line: String) -> Bool {
        if line.range(of: #"#?\d{4,}"#, options: .regularExpression) != nil { return false }
        return line.lowercased().split(separator: " ").allSatisfy { referenceWords.contains(String($0)) }
    }

    /// Whether the picture's own labels already say a word, so a title needn't.
    static func seen(_ word: String, in content: FileContent) -> Bool {
        let wanted = word.lowercased()
        guard !wanted.isEmpty else { return false }
        return content.imageLabels.contains { $0.lowercased().contains(wanted) }
            || content.imageHints.contains { $0.lowercased().contains(wanted) }
    }

    /// Whether a line is the picture's heading: printed early, short, and tall.
    static func isHeading(_ line: String, of content: FileContent) -> Bool {
        let bare = readable(line)
        guard bare.count >= 3, bare.count <= 48, !isJunk(bare) else { return false }
        let lines = content.text.split(separator: "\n").map { readable(String($0)) }
        guard let place = lines.firstIndex(of: bare) else { return false }
        return place < 4 || content.headings.contains(bare)
    }

    // MARK: - What a picture is

    /// What a line says the picture is of, when it says it plainly.
    static func what(_ line: String) -> String? {
        let bare = readable(line)
        guard bare.count >= 3, bare.count <= 64 else { return nil }
        guard bare.split(separator: " ").count <= 8 else { return nil }
        guard !isJunk(bare), !isScreenFurniture(bare), !isAddress(bare) else { return nil }
        guard !placeholders.contains(bare.lowercased()) else { return nil }
        guard !generic.contains(bare.lowercased()) else { return nil }
        return bare
    }

    /// The subject when a line describes the picture in so many words, with a
    /// leading article taken off: "a sunset", not "photo of a sunset".
    /// Evidence: describe specialization 0x100552f6c — replacingOccurrences of
    /// 0x1006d79a0 `^(?i)(a|an|the)\s+` with "" at 0x1005530d8 (options 0x400).
    static func described(_ line: String) -> String? {
        let lowered = line.lowercased()
        for head in ["photo of", "picture of", "screenshot of", "image of",
                     "photo showing", "picture showing", "scan of"] {
            if let spot = lowered.range(of: head) {
                let subject = String(line[spot.upperBound...]).trimmingCharacters(in: .whitespaces)
                    .replacingOccurrences(of: "^(?i)(a|an|the)\\s+", with: "", options: .regularExpression)
                    .trimmingCharacters(in: .whitespaces)
                if subject.count >= 2 { return subject }
            }
        }
        return nil
    }

    /// The theme a line's words point at, for sorting pictures by subject.
    static func theme(of line: String) -> Theme? {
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
    static let kinds = [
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
    static func kindNamed(in line: String) -> String? {
        let plain = Classifier.plain(line)
        for kind in kinds {
            if Classifier.has(kind, in: plain) || Classifier.has(kind + "s", in: plain) { return kind }
        }
        return nil
    }

    // MARK: - Putting titles together

    /// A title put together from what a thing is and which one it is.
    static func compose(what: String, which: String) -> String {
        let subject = what.trimmingCharacters(in: .whitespaces)
        let reference = which.trimmingCharacters(in: .whitespaces)
        if subject.isEmpty { return reference }
        if reference.isEmpty { return subject }
        return "\(subject) \(reference)"
    }

    /// Whether a title and a summary say the same thing, word for word.
    static func agrees(_ title: String, summary: String) -> Bool {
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
    static func tells(_ line: String, beyond summary: String) -> Bool {
        let held = line.lowercased()
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map(String.init)
        let known = Set(summary.lowercased()
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map(String.init))
        return held.contains { !known.contains($0) }
    }

    /// The biggest line a picture prints, when it prints one worth naming, with
    /// the quotes and stops around it taken off.
    /// Evidence: printed specialization 0x10054fb68 — trimmingCharacters(in:
    /// .whitespacesAndNewlines.union(CharacterSet(charactersIn: 0x1006d7960
    /// `"“”'‘’.,:;`))) at 0x10054fc48-0x10054fc88.
    static func printed(_ line: String, in content: FileContent) -> String? {
        let bare = readable(line).trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"“”'‘’.,:;")))
        guard !bare.isEmpty else { return nil }
        guard !isJunk(bare), !isScreenFurniture(bare), !isAddress(bare) else { return nil }
        let lowered = bare.lowercased()
        guard !placeholders.contains(lowered) else { return nil }
        guard !bookLines.contains(where: { lowered.hasPrefix($0) }) else { return nil }
        return bare
    }

    /// The kind of picture this is, from what it shows of the world.
    /// Evidence: kind(from:) specialization 0x100545c54 — "business card" 0x100546310
    /// (phone 0x1006d73d0 @0x100546110, e-mail 0x1006d7410 @0x100546198, web
    /// 0x1006d7440 @0x100546214, options 0x401 = [.regularExpression, .caseInsensitive]);
    /// measure words 0x1007426b8 loop 0x100546378; "recipe" 0x1005470e0 (ingredients
    /// @0x10054659c, method 0x1006d7460 @0x100546630); priced lines 0x1006d74a0 @0x100546734
    /// (options 0x400); "menu" 0x100547160 (@0x1005468ac); "invitation" 0x1005471a0
    /// (0x1006d74d0 @0x10054694c, 0x1006d7500 @0x1005469d0); "nutrition label" 0x1005477c0
    /// (0x1006d7520 @0x100546a54, 0x1006d7550 @0x100546ad8, 0x1006d7570 @0x100546b5c);
    /// "notice" 0x100547ad0; "quote" 0x100547b24 (0x1006d6ea0 @0x100546e9c, options
    /// 0x400); "book cover" 0x1005475ac; "wireframe" 0x100547134; "slide" 0x100548404
    /// (presenterPattern 0x100742748 @0x100547278); "ad" 0x100547438 (0x1006d7770 @0x100547350,
    /// 0x1006d77f0 @0x1005473e8); "meme" 0x100548c08; then the screen kinds from 0x100547b74:
    /// "weather" 0x100548430, "song" 0x1005485a0, "map" 0x100548930, "email" 0x1005485f4,
    /// "balance" 0x1005485cc, "otp" 0x100548980, "steps" 0x1005483cc, "order" 0x100548a2c,
    /// "article" 0x100548960, "alert" 0x100549074, "terminal" 0x100549010, "code" 0x100549034,
    /// "video call" 0x100548fc4 (closure #19 0x1005455c8, closure #20 0x100542688).
    static func kind(from content: FileContent, screenshot: Bool, screenLike: Bool) -> String? {
        let lines = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        // Every line run together, lowercased, with a space kept at the end so that
        // patterns anchored at the end still find a word.
        let flat = content.text.lowercased().replacingOccurrences(of: "\n", with: " ") + " "
        let options: String.CompareOptions = [.regularExpression, .caseInsensitive]
        func has(_ pattern: String) -> Bool { flat.range(of: pattern, options: options) != nil }
        // A business card: a phone number, and a web address whenever it has an e-mail,
        // over a handful of short lines.
        if !screenshot,
           has(#"(\+\d{1,3}[\s-]?)?\(?\d{2,5}\)?[\s-]?\d{3,5}[\s-]?\d{3,5}"#),
           !has(#"[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}"#) || has(#"\bwww\.|https?://"#),
           (3...14).contains(lines.count),
           lines.allSatisfy({ $0.split(separator: " ").count < 9 }) {
            return "business card"
        }
        // A recipe names its ingredients, and either its method or a couple of measures.
        let measures = ["tsp", "tbsp", "teaspoon", "tablespoon", "cup", "cups", "grams", "ml", "pinch"]
            .filter { has("\\b\($0)\\b") }.count
        if has(#"\bingredients\b"#),
           has(#"\b(method|directions|instructions|steps|preparation)\b"#) || measures >= 2 {
            return "recipe"
        }
        // A menu is mostly lines that end in a price.
        let priced = lines.filter {
            $0.range(of: #"(\s|^)[₹$€£]?\d{2,4}(\.\d{2})?$"#, options: .regularExpression) != nil
        }
        if priced.count > 4, has(#"\bmenu\b"#) { return "menu" }
        if has(#"\b(you are invited|you're invited|rsvp)\b"#), has(#"\b(invited|join us|celebrate)\b"#) {
            return "invitation"
        }
        if has(#"\bnutrition(al)? (facts|information)\b"#), has(#"\b(energy|calories|kcal)\b"#),
           has(#"\b(protein|fat|carbohydrates?|sugars?)\b"#) {
            return "nutrition label"
        }
        if lines.count >= 2,
           noticeHeads.contains(lines[0].lowercased()) || noticeHeads.contains(lines[1].lowercased()) {
            return "notice"
        }
        if let first = lines.first?.first, "\"“'«".contains(first),
           lines.dropFirst().contains(where: { $0.range(of: #"^[—–-]\s*\p{L}"#, options: .regularExpression) != nil }) {
            return "quote"
        }
        if lines.count <= 8, lines.contains(where: { bookLines.contains($0.lowercased()) }) {
            return "book cover"
        }
        if lines.filter({ placeholders.contains($0.lowercased()) }).count > 2 { return "wireframe" }
        if lines.count <= 3,
           lines.dropFirst().contains(where: { $0.range(of: presenterPattern, options: .regularExpression) != nil }) {
            return "slide"
        }
        if lines.count <= 5,
           has(#"\b(shop now|order now|book now|buy now|sign up|learn more|join us|register now|visit us|shop the|\d+% off|free shipping|sale)\b"#),
           !has(#"\b(total|paid|invoice|receipt|subtotal)\b"#) {
            return "ad"
        }
        // A meme is a few lines of plain words shouted in capitals.
        let words = lines.flatMap { $0.split(separator: " ") }
        let lettered = words.filter { $0.contains { $0.isLetter } }
        let wordlike = words.filter { $0.count >= 2 && ($0.first?.isLetter == true || $0.first == "'" || $0.first == "’") }
        if (2...4).contains(lines.count), (3...12).contains(lettered.count), wordlike.count >= 3,
           lettered.count * 3 <= wordlike.count * 4,
           content.text.filter(\.isLetter).allSatisfy(\.isUppercase) {
            return "meme"
        }
        guard screenshot || screenLike else { return nil }
        // What screens print around their content.
        if has(#"\bh:\s?-?\d+°"#), has(#"\bl:\s?-?\d+°"#) { return "weather" }
        if has(#"\b\d{1,2}:\d{2}\b"#), has(#"-\d{1,2}:\d{2}\b"#) { return "song" }
        if has(#"\b\d+\s?min\b"#), has(#"\b\d+(\.\d)?\s?(km|mi)\b"#), has(#"\b(route|directions|go)\b"#) {
            return "map"
        }
        if has(#"\bfrom:?\s"#), has(#"\bto me\b"#) || has(#"\binbox\b"#) { return "email" }
        if has(#"\bavailable balance\b"#) { return "balance" }
        if has(#"\b(otp|one[- ]time password|verification code)\b"#),
           has(#"\b(do not share|don't share|valid for|is your)\b"#) {
            return "otp"
        }
        if has(#"\bsteps\b"#), has(#"\b\d+(\.\d)?\s?km\b"#) || has(#"\bkcal\b"#), !has(#"\bingredients\b"#) {
            return "steps"
        }
        if has(#"\b(out for delivery|arriving (today|tomorrow|monday|tuesday|wednesday|thursday|friday|saturday|sunday))\b"#),
           has(#"\border\b"#) {
            return "order"
        }
        if has(#"\b\d+\s?min read\b"#) || has(#"\bmin read\b"#) { return "article" }
        // An alert: its button first, then the message ending in a full stop.
        let said = lines.filter { !isScreenFurniture($0) }
        if (2...6).contains(said.count), alertButtons.contains(said[0].lowercased()),
           said.dropFirst().contains(where: { $0.hasSuffix(".") }) {
            return "alert"
        }
        if lines.contains(where: { $0.range(of: promptPattern, options: .regularExpression) != nil }) {
            return "terminal"
        }
        if lines.prefix(2).contains(where: { $0.range(of: codeTitlePattern, options: .regularExpression) != nil }) {
            return "code"
        }
        // A call: several lines that are only a person's name, and a Leave button.
        let named = lines.filter { $0.range(of: #"^\p{Lu}\p{Ll}+$"#, options: .regularExpression) != nil }
        if named.count >= 3,
           lines.contains(where: {
               $0.range(of: #"(?i)(•\s*leave$|^leave$|^end call$|^mute$|^unmute$|^share screen$)"#, options: .regularExpression) != nil
           }) {
            return "video call"
        }
        return nil
    }

    /// The title the rules would give a picture, read from its own lines.
    static func forRules(heading: String?, content: FileContent, screenshot: Bool, screenLike: Bool) -> String? {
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
    /// Evidence: sharpened specialization 0x100550e50 — "sticky note" checked at
    /// 0x100551154, then range(of: 0x1006d7a60 `note|list|to-do|todo|checklist|
    /// schedule|plan`, options 0x400) at 0x100551204 returning "note" when it does
    /// not match (0x10055123c); replacingOccurrences(of: 0x1006d7a00 `\s(about|for|
    /// with|showing|that|which|from|to|on|in|at|by|listing|containing)\s.*$` with
    /// "", options 0x400) at 0x100551328.
    static func sharpened(_ title: String, summary: String, content: FileContent) -> String {
        var sharper = title.trimmingCharacters(in: .whitespaces)
        guard !sharper.isEmpty else { return summary }
        // "Sticky note about X" says less than X does; "sticky note" alone stays a note.
        if sharper == "sticky note",
           sharper.range(of: "note|list|to-do|todo|checklist|schedule|plan", options: .regularExpression) != nil {
            return "note"
        }
        sharper = sharper.replacingOccurrences(of: #"\s(about|for|with|showing|that|which|from|to|on|in|at|by|listing|containing)\s.*$"#,
                                               with: "", options: .regularExpression)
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
    static func forModel(title: String, whatItIs: String, whichOne: String, summary: String, content: FileContent) -> String? {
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
    static func ownWords(_ line: String, naming: String, not: String, in content: FileContent) -> Bool {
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
    static func message(_ line: String) -> String {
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
