// TidyCore/BasicNamer.swift — naming without any model, from the file alone

import Foundation

/// The no-AI fallback: what a file can be called from its own facts and words.
enum BasicNamer {

    /// Words a title is cut at: the attribution begins.
    static let breakWords: Set<String> = [
        "between", "for", "with", "from", "by", "regarding"
    ]

    /// Small words that may sit inside a title but never at its ends.
    static let joiningWords: Set<String> = [
        "and", "or", "at", "in", "of", "with", "to", "for"
    ]

    /// Words the menu bar puts into a screenshot, saying nothing.
    static let menuBarWords: Set<String> = [
        "file", "edit", "view", "window", "help", "history", "bookmarks", "go", "format", "insert",
        "tools"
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
        // Letterhead.kindHeading, Letterhead.title(sender:kind:)). TextClues.
        // topic(of: content.said) is asked only of a recording and a film
        // (0x100363e7c, 0x10036405c), never of a document: a document's title
        // is its printed one (formTitle 0x1003651f4 at 0x1003643d8 for the
        // document kind, tag 9 at 0x1003643c0) or NameDetails.plainKind
        // (0x100364400), and with neither there is no description (0x10036442c
        // → 0x100364864) — which is how "Lorem Ipsum" and "document.pdf" keep
        // their names in the original (run 53104855337).
        if Letterhead.namedBySender.contains(category) {
            let who = Letterhead.sender(content).map(Letterhead.clean) ?? ""
            let what = Letterhead.kindHeading(content)?.lowercased() ?? category.label.lowercased()
            title = Letterhead.title(sender: who, kind: what)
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
        // What the picture shows (describe 0x1003633f8-0x1003634d0): Vision's
        // first specific label (PictureWords.subject(content.imageLabels),
        // the labels at content +0x20); a screen-like picture — a screenshot,
        // the screenshot kind, or a png/gif/webp/tif/tiff/bmp (0x10072d5d8,
        // 0x1003633b0-0x1003633cc) — does not take "screenshot", "screen" or
        // "text" for its subject (0x10072d658, lowercased at 0x100363458, the
        // test 0x100363468; dropped at 0x100363488 / 0x1003634ac).
        var shown = PictureWords.subject(content.imageLabels)
        let screenLike = facts.isScreenshot || category == .screenshot
            || ["png", "gif", "webp", "tif", "tiff", "bmp"].contains(facts.fileExtension.lowercased())
        if screenLike, let subject = shown, ["screenshot", "screen", "text"].contains(subject.lowercased()) {
            shown = nil
        }
        if title.isEmpty, category == .photo || category == .screenshot || category == .graphic {
            if let seen = shown {
                title = pictureTitle(seen, category: category, facts: facts)
                settled = true
            } else {
                // Nothing says what the picture is: no description at all
                // (describe 0x1003641c4 → 0x100364af8 → 0x100364864-0x100364888,
                // the optional written empty through storeEnumTagSinglePayload).
                return nil
            }
        }
        // Sound and film (describe 0x100363d48-0x100363e94, 0x10036403c-0x1003640e0,
        // 0x100364ab4-0x100364b34): a recording is named by the topic of what
        // was said, or has no description (tag 0x12); a film by the site it
        // came from + " video" (SiteNames.site(from: facts.origins), the origins
        // at the field offset 0x30, 0x100363d70), else the topic of what was
        // said, else the printed title + " video" (0x1003640b8), else "Video of
        // " + the subject (0x1003642e4), else "Video " + durationText(duration)
        // (0x100364b0c-0x100364b30) when it has a duration, else nothing.
        if category == .audio {
            guard let topic = TextClues.topic(of: content.said) else { return nil }
            title = topic
            settled = false
        }
        if category == .video {
            if let site = SiteNames.site(from: facts.origins) {
                title = "\(site) video"
                settled = true
            } else if let topic = TextClues.topic(of: content.said) {
                title = topic
                settled = false
            } else if !title.isEmpty {
                title += " video"
                settled = false
            } else if let seen = shown {
                title = "Video of \(seen)"
                settled = true
            } else if let duration = content.duration {
                title = "Video \(durationText(duration))"
            } else {
                return nil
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

    /// A title for a picture: the kind of picture, and what it shows — or the
    /// site it came from and the kind.
    /// Evidence: pictureTitle(_:category:facts:) 0x100365744 — the kind is
    /// "Photo" for the photo kind (0x100365770-0x100365778, tag 0xb at
    /// 0x1003657c0), "Video" for a film (tag 0x13, 0x100365794-0x1003657b8),
    /// "Screenshot" for a screen grab (tag 0xa, 0x100365784-0x100365790,
    /// 0x1003657cc) and "Image" otherwise (0x10036579c); SiteNames.site(from:
    /// facts.origins) (0x1003657e0-0x1003657ec, the origins at the field
    /// offset 0x30) comes first: site + " " + kind (0x100365804-0x100365834);
    /// otherwise kind + " of " (0x10036586c, the four bytes 0x20666f20 with
    /// the count 4) + what was seen (0x100365880). Run 53104855337 showed
    /// the rebuilt joining the labels instead ("14 at outdoor photo.jpg",
    /// "Grass animal mammal canine photo.jpg") where the original writes
    /// "Photo of palm tree.jpg" and "Photo of coyote wolf.jpg".
    static func pictureTitle(_ seen: String, category: FileCategory, facts: FileFacts) -> String {
        let kind: String
        switch category {
        case .photo: kind = "Photo"
        case .video: kind = "Video"
        case .screenshot: kind = "Screenshot"
        default: kind = "Image"
        }
        if let site = SiteNames.site(from: facts.origins) {
            return "\(site) \(kind)"
        }
        return "\(kind) of \(seen)"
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
        // a line of digits and marks names nothing ("14" on a photo's date
        // stamp): the original leaves such a picture to its subject —
        // "Photo of palm tree.jpg" for a photo whose only print is "14" (run
        // 53110483522); formTitle 0x1003651f4's own rule for it is still to
        // be decoded
        guard title.contains(where: \.isLetter) else { return nil }
        return title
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
