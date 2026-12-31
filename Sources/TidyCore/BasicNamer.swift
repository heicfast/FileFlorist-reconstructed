// TidyCore/BasicNamer.swift — naming without any model, from the file alone

import Foundation

/// The no-AI fallback: what a file can be called from its own facts and words.
enum BasicNamer {

    /// Words a title is cut at: the attribution begins.
    static let breakWords: Set<String> = ["by", "from", "via"]

    /// Small words that may sit inside a title but never at its ends.
    static let joiningWords: Set<String> = [
        "and", "or", "at", "in", "of", "with", "to", "for"
    ]

    /// Words the menu bar puts into a screenshot, saying nothing.
    static let menuBarWords: Set<String> = [
        "file", "edit", "view", "history", "bookmarks", "window", "help",
        "search", "share", "save", "close", "cut", "paste", "undo", "redo",
        "settings", "preferences", "account", "inbox", "compose", "reply",
        "forward", "send", "trash", "sidebar", "reload", "back", "next", "home"
    ]

    /// Each kind's plain noun, and the words that mean it.
    static let kindWords: [FileCategory: (noun: String, synonyms: [String])] = [
        .invoice: ("invoice", ["bill", "vat invoice"]),
        .receipt: ("receipt", ["till receipt"]),
        .bankStatement: ("statement", ["bank statement"]),
        .taxDocument: ("tax return", ["tax document"]),
        .contract: ("contract", ["agreement"]),
        .idDocument: ("ID document", ["passport", "licence", "license"]),
        .ticket: ("ticket", ["boarding pass"]),
        .resume: ("résumé", ["cv", "resume"]),
        .studyMaterial: ("study notes", ["revision notes"]),
        .document: ("document", ["letter", "report"]),
        .screenshot: ("screenshot", ["screen grab"]),
        .photo: ("photo", ["picture"]),
        .graphic: ("graphic", ["poster", "logo"]),
        .spreadsheet: ("spreadsheet", ["sheet"]),
        .presentation: ("presentation", ["slides", "deck"]),
        .ebook: ("book", ["novel"]),
        .installer: ("installer", ["setup"]),
        .archive: ("archive", ["zip", "backup"]),
        .audio: ("recording", ["podcast", "track"]),
        .video: ("video", ["clip", "footage"]),
        .code: ("code", ["source", "script"])
    ]

    /// What the file is, from its own facts and words, without any model.
    static func describe(_ facts: FileFacts, _ content: FileContent) -> FileDescription? {
        // the kind: its own words first, then its facts
        let said = ([content.text] + content.headings).joined(separator: " ").lowercased()
        var guessed: FileCategory? = FileCategory.allCases.first { kind in
            guard let plain = kindWords[kind] else { return false }
            return (plain.synonyms + [plain.noun]).contains(where: said.contains)
        }
        // A picture whose words name a kind without saying it ("Thank you for
        // your order" is a receipt) takes the reading's kind: the practice
        // photo of a coffee receipt is filed as Finance/"Blue Bottle Coffee
        // receipt $9.75 2026-10-18.jpg" in the original.
        if guessed == nil, let type = facts.type, type.conforms(to: .image) {
            let read = Classifier.judge(facts, content).category
            if read != .photo, read != .document { guessed = read }
        }
        let category: FileCategory = guessed ?? {
            if facts.isScreenshot { return .screenshot }
            switch facts.fileExtension.lowercased() {
            case "jpg", "jpeg", "png", "heic", "tif", "tiff": return .photo
            case "mp4", "mov", "avi": return .video
            case "mp3", "wav", "m4a", "aac": return .audio
            case "pdf", "doc", "docx", "pages", "rtf", "txt", "md", "odt": return .document
            case "xlsx", "numbers", "csv": return .spreadsheet
            case "key", "ppt", "pptx": return .presentation
            case "dmg", "pkg": return .installer
            case "zip": return .archive
            case "epub": return .ebook
            case "swift", "py", "js", "sh": return .code
            default: return .other
            }
        }()
        // the title: what it printed, what it shows, what it says, or its plain noun
        var title = ""
        var settled = false
        let firstLine = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).first.map(String.init) ?? ""
        let printed = formTitle(content.documentTitle ?? "") ?? formTitle(content.headings.first ?? firstLine)
        // A bill or ticket is named by who sent it and what it is — "Amazon Web
        // Services invoice" (describe 0x1003640ec-0x10036411c: Letterhead.sender,
        // Letterhead.kindHeading, Letterhead.title(sender:kind:)); a plain
        // document by the first line that has a subject (TextClues.topic(of:
        // content.said), 0x100363e74-0x100363e7c).
        if Letterhead.namedBySender.contains(category) {
            let who = Letterhead.sender(content).map(Letterhead.clean) ?? ""
            let what = Letterhead.kindHeading(content)?.lowercased() ?? category.label.lowercased()
            title = Letterhead.title(sender: who, kind: what)
            settled = true
        } else if category == .document, let topic = TextClues.topic(of: content.said) {
            title = topic
            settled = true
        } else if let printed {
            title = printed
            settled = true
        }
        if title.isEmpty, category == .photo || category == .screenshot || category == .graphic {
            // What the picture shows, read by the picture rules first (describe
            // 0x100363cc4-0x100363d44: PictureTitle.kind(from:screenshot:screenLike:),
            // PictureTitle.forRules(heading:content:screenshot:screenLike:)).
            let screen = facts.isScreenshot
            if let shown = PictureTitle.forRules(heading: content.headings.first, content: content,
                                                 screenshot: screen, screenLike: screen) {
                let kind = PictureTitle.kind(from: content, screenshot: screen, screenLike: screen)
                title = kind == "screenshot" ? PictureTitle.compose(what: shown, which: "screenshot") : shown
                settled = true
            }
        }
        if title.isEmpty, category == .photo || category == .screenshot || category == .graphic {
            // a label worth keeping: not menu bar, not a bare number
            let keepable: (String) -> String? = { label in
                let plain = label.lowercased().trimmingCharacters(in: .whitespaces)
                if plain.isEmpty || menuBarWords.contains(plain) { return nil }
                return label
            }
            let seen = (content.imageHints + content.imageLabels).compactMap(keepable).joined(separator: " ")
            title = pictureTitle(seen, category: category, facts: facts)
            settled = !seen.isEmpty
        }
        if title.isEmpty, category == .audio || category == .video {
            if let artist = content.artist, !artist.isEmpty {
                title = artist
                settled = true
            } else if content.heard, !content.spoken.isEmpty {
                // the first words that could name it, minus the little filler
                let heard = content.spoken.map(\.text).joined(separator: " ")
                let naming: (Substring) -> String? = { word in word.count >= 3 ? String(word) : nil }
                title = shorten(heard.split(whereSeparator: \.isWhitespace).compactMap(naming).joined(separator: " "))
                settled = true
            }
            if title.isEmpty, let duration = content.duration {
                title = "\(kindWords[category]?.noun ?? "Recording") \(durationText(duration))"
            }
        }
        if title.isEmpty {
            title = kindWords[category]?.noun ?? ""
        }
        guard !title.isEmpty else { return nil }
        // one plain line about it: what it says, what it shows, or its name
        let summary = NameDetails.logName([
            content.text.split(whereSeparator: \.isNewline).first.map(String.init) ?? "",
            content.imageLabels.first ?? "",
            title
        ]) ?? title
        // The date and the amount, by kind (describe 0x10036482c-0x100364918):
        // a kind dated by its creation keeps the moment it was taken (or the
        // date in its name); any other takes the first date its words print
        // (TextClues.firstDate(in:now:), now = Date.now); a kind that carries
        // an amount gets the total its words print (TextClues.totalAmount(in:)).
        let date = category.datedByCreation
            ? (content.taken ?? Capture.inName(facts.baseName) ?? BasicNamer.dayIn(facts.baseName))
            : TextClues.firstDate(in: content.text, now: .now)
        let amount = category.carriesAmount ? TextClues.totalAmount(in: content.text) : nil
        return FileDescription(
            title: title,
            date: date,
            amount: amount,
            category: category,
            summary: summary,
            undated: date == nil,
            settled: settled,
            theme: nil
        )
    }

    /// A title for a picture, from what was shown, each word taken once.
    static func pictureTitle(_ seen: String, category: FileCategory, facts: FileFacts) -> String {
        // nothing shown: the kind's plain noun, a screenshot stays a screenshot
        guard !seen.isEmpty else {
            return facts.isScreenshot ? "Screenshot" : (kindWords[category]?.noun ?? "Picture")
        }
        // the words that could name it: menu bar out, filler out, onlookers out
        let onlookers = ["person", "people", "man", "woman", "child", "girl", "boy"]
        let words = seen.lowercased()
            .split(whereSeparator: { !$0.isLetter })
            .map(String.init)
            .filter { !menuBarWords.contains($0) && !joiningWords.contains($0) && !onlookers.contains($0) }
        // each word once, commonest order kept
        var once: [String] = []
        for word in words where !once.contains(word) { once.append(word) }
        guard !once.isEmpty else { return kindWords[category]?.noun ?? "Picture" }
        return NameDetails.sentenceCase(shorten(once.prefix(4).joined(separator: " ")))
    }

    /// A title trimmed to name length: four words, none of the filler at the ends.
    static func shorten(_ title: String) -> String {
        var words = title.split(whereSeparator: \.isWhitespace).map(String.init)
        words = Array(words.prefix(4))
        while let first = words.first, joiningWords.contains(first.lowercased()) { words.removeFirst() }
        while let last = words.last, joiningWords.contains(last.lowercased()) { words.removeLast() }
        return words.joined(separator: " ")
    }

    /// A title from a printed line, cut where the attribution begins.
    static func formTitle(_ line: String) -> String? {
        var kept: [String] = []
        for word in line.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation }) {
            if breakWords.contains(word.lowercased()) { break }
            kept.append(String(word))
            if kept.count == 5 { break }
        }
        let title = NameDetails.sentenceCase(kept.joined(separator: " "))
        return title.isEmpty ? nil : title
    }

    /// The day a name stamps anywhere in it ("Screenshot 2026-10-21 at …"):
    /// the first yyyy-mm-dd, read as a calendar date.
    static func dayIn(_ name: String) -> Date? {
        guard let spot = name.range(of: #"(?:19|20)\d{2}-\d{2}-\d{2}"#, options: .regularExpression) else { return nil }
        let parts = name[spot].split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return Calendar.current.date(from: DateComponents(calendar: .current, timeZone: .current,
                                                         year: parts[0], month: parts[1], day: parts[2]))
    }

    /// A length as it reads in a name: "45 s", "12 min", "1 h 05".
    static func durationText(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        if total < 60 { return "\(total) s" }
        if total < 3_600 { return "\(total / 60) min" }
        return "\(total / 3_600) h \(String(format: "%02d", (total % 3_600) / 60))"
    }
}
