// TidyCore/BasicNamer.swift — naming without any model, from the file alone

import Foundation

/// The no-AI fallback: what a file can be called from its own facts and words.
enum BasicNamer {

    /// Words a title is cut at: the attribution begins.
    static let breakWords: Set<String> = [
        "between", "for", "with", "from", "by", "regarding"
    ]

    /// Words the menu bar puts into a screenshot, saying nothing.
    static let menuBarWords: Set<String> = [
        "file", "edit", "view", "window", "help", "history", "bookmarks", "go", "format", "insert",
        "tools"
    ]

    /// The kinds named by their sender, each with its plain noun and the words
    /// that mean it. Evidence: the one-time initializer 0x100361e78 — five
    /// entries (capacity 5, 0x100361f80) keyed 0, 1, 2, 4 and 6 (invoice,
    /// receipt, bank statement, contract, ticket; the key bytes at
    /// 0x100361ea0-0x100361f50); the nouns "invoice", "receipt", "statement",
    /// "agreement" and "ticket"; the synonym arrays at 0x10072d7e8
    /// (3 entries), 0x10072d838 (4), 0x10072d898 (1), 0x10072d8c8 (7) and
    /// 0x10072d958 (6). A kind that is not here keeps its title as it is.
    static let kindWords: [FileCategory: (noun: String, synonyms: [String])] = [
        .invoice: ("invoice", ["invoice", "bill", "receipt"]),
        .receipt: ("receipt", ["receipt", "order", "bill", "invoice"]),
        .bankStatement: ("statement", ["statement"]),
        .contract: ("agreement", ["agreement", "contract", "lease", "terms", "offer", "appointment", "letter"]),
        .ticket: ("ticket", ["ticket", "boarding", "pass", "booking", "itinerary", "reservation"])
    ]

    /// Small words that may sit inside a title but never at its ends. Evidence:
    /// the one-time initializer 0x100364fe0 — ten literals inserted one by one
    /// (0x100365020-0x10036516c): and, or, of, to, the, a, an, on, in, at.
    static let joiningWords: Set<String> = [
        "and", "or", "of", "to", "the", "a", "an", "on", "in", "at"
    ]

    /// The line a letter or memo prints as its subject. Evidence: the loop at
    /// describe 0x10036350c-0x1003637b8 over the text's lines (the merged split
    /// of content.text at 0x1003634f4): a line is asked for
    /// `^\s*(subject|sub|re)\s*[:.-]\s*` (31 characters at 0x1006cf930,
    /// options 0x401 = regularExpression | caseInsensitive, 0x100363600) and
    /// passed over when nothing is heard (tag 1, 0x10036362c); the matched
    /// piece trimmed of whitespace (0x100363688) must not be empty
    /// (0x1003636c8); closure #3 (0x100364ba8) then reads the line again for
    /// the same pattern, takes what follows the match (the range subscript
    /// 0x100364d30, `upperBound` 0x100364d44), trims it (0x100364d5c) and
    /// answers nothing when that is empty (0x100364e24), otherwise answers it
    /// with `^(request|complaint|application)\s+(for|regarding)\s+` (53
    /// characters at 0x1006cf950) replaced by "$1 $2 " (0x100364e08). The
    /// first line to answer is the title (stored at 0x1003637b0).
    static let subjectHead = try! NSRegularExpression(
        pattern: #"^\s*(subject|sub|re)\s*[:.-]\s*"#, options: [.caseInsensitive])

    static func subjectLine(in text: String) -> String? {
        for line in text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
            let plain = String(line)
            guard let head = subjectHead.firstMatch(in: plain, options: [], range: NSRange(plain.startIndex..., in: plain)),
                  let after = Range(head.range, in: plain) else { continue }
            let rest = plain[after.upperBound...].trimmingCharacters(in: .whitespaces)
            guard !rest.isEmpty else { continue }
            return rest.replacingOccurrences(of: #"^(request|complaint|application)\s+(for|regarding)\s+"#,
                                             with: "$1 $2 ", options: [.regularExpression, .caseInsensitive])
        }
        return nil
    }

    /// The lines of a text that look like titles, minus the ones explained
    /// otherwise. Evidence: describe 0x100362e28-0x10036335c —
    /// `TextClues.titleLikeLines(in: content.text, limit: 25)` (0x100362e28);
    /// per line, the lowercased words (0x100362ea8, split on " " 0x100362ed8)
    /// found in `menuBarWords` (0x100775df0) are collected (0x10036302c) and a
    /// line holding three or more is passed over (0x1003630f8 `cmp #3`); a
    /// picture that did not read as paper (the settled byte, 0x10036310c)
    /// also loses a line that opens with "©" (0x100363170), "@" (0x100363188)
    /// or "(c)" (0x1003631b4, lowercased) and one where
    /// `^(photo|photos|shot|image|picture)\s+by\b|\b(photography|studio|pictures)\b.*\b(19|20)\d{2}\b|\bnot for sale\b|\bwatermark\b`
    /// (124 characters at 0x1006cf8b0, options 0x401, 0x100363214-0x100363288)
    /// is heard; the rest are kept (0x1003632c4-0x100363328).
    static let watermark = try! NSRegularExpression(
        pattern: #"^(photo|photos|shot|image|picture)\s+by\b|\b(photography|studio|pictures)\b.*\b(19|20)\d{2}\b|\bnot for sale\b|\bwatermark\b"#,
        options: [.caseInsensitive])

    static func keptTitleLines(in text: String, picture: Bool) -> [String] {
        var kept: [String] = []
        for line in TextClues.titleLikeLines(in: text, limit: 25) {
            let said = line.lowercased().split(separator: " ", omittingEmptySubsequences: true)
            if said.filter({ menuBarWords.contains(String($0)) }).count >= 3 { continue }
            if picture {
                let bare = line.trimmingCharacters(in: .whitespaces)
                if bare.hasPrefix("©") || bare.hasPrefix("@") || bare.lowercased().hasPrefix("(c)") { continue }
                let plain = bare
                if watermark.firstMatch(in: plain, options: [], range: NSRange(plain.startIndex..., in: plain)) != nil { continue }
            }
            kept.append(line)
        }
        return kept
    }

    /// The fields of a letter that name someone else, not its subject.
    /// Evidence: the 146-character literal at 0x1006cf990, options 0x401,
    /// asked of every kept line at describe 0x100363858-0x1003638f0; a line
    /// where nothing is heard (tag 1, 0x1003638ec) is a candidate
    /// (0x100363924).
    static let letterField = try! NSRegularExpression(
        pattern: #"^(billed to|bill to|ship to|to|from|dear|date|invoice to|payment due|payment terms|amount due|balance due|due date|due within|pay by|please pay)\b"#,
        options: [.caseInsensitive])

    /// What the file is, from its own facts and words, without any model.
    static func describe(_ facts: FileFacts, _ content: FileContent) -> FileDescription? {
        // The kind is the reading's: Classifier.judge(facts, content) is the
        // first call of describe (0x100362d20) and its category is the one
        // described (stored at 0x100362d28, read by the dispatch at
        // 0x100363c84 and by the sender check at 0x100364368; nothing else
        // writes the slot). The settled flag starts false — without a type
        // (0x100362d90) and for anything but a picture, or for a picture that
        // read as paper (0x100362de4); a picture that did not starts as the
        // opposite of its "scanned" byte (0x100362dfc).
        let category = Classifier.judge(facts, content).category
        var settled = false
        let picture = facts.type?.conforms(to: .image) == true && content.paper != true
        if picture { settled = !content.scanned }
        // The title before the kind is asked (0x100362e08-0x100363c78), in
        // order: the subject line a letter prints (subjectLine, 0x1003634dc-
        // 0x1003637b8, kept in the slot read at 0x1003637a0); the first
        // heading that is also one of the kept title-like lines (0x100363afc-
        // 0x100363b9c) and is not the sender's own name (Letterhead.sender
        // 0x100363bbc against Letterhead.clean of the heading 0x100363bd0 —
        // equal goes on to the next heading 0x100363bf0, different stops
        // with it 0x100363c2c); else, when the headings run out (0x100363c08
        // → 0x100363c60), the first kept line that is not a letter field and
        // has fewer than seven words (0x100363f24-0x100363f6c), else the
        // first of those (0x100363f84), else the first kept line when there
        // are no candidates at all (0x100364148-0x100364180); else nothing.
        let kept = keptTitleLines(in: content.text, picture: picture)
        let subject = subjectLine(in: content.text)
        var title = ""
        if let subject {
            title = subject
        } else if let heading = content.headings.first(where: { heading in
            kept.contains(heading.trimmingCharacters(in: .whitespaces))
                && Letterhead.sender(content) != Letterhead.clean(heading)
        }) {
            title = heading
        } else {
            let plain = kept.map { line -> String in
                let bare = line
                return letterField.firstMatch(in: bare, options: [], range: NSRange(bare.startIndex..., in: bare)) == nil ? line : ""
            }
            let candidates = plain.filter { !$0.isEmpty }
            if let short = candidates.first(where: { $0.split(separator: " ", omittingEmptySubsequences: true).count < 7 }) {
                title = short
            } else if let first = candidates.first {
                title = first
            } else if kept.count > 0, let first = kept.first {
                title = first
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
        // The picture kinds (photo, graphic, screenshot) and the sound and
        // film kinds take their own arms of the dispatch at 0x100363c8c-
        // 0x100363e94 and never reach the sender, the printed title, the
        // plain kind or the kind word; every other kind does.
        let ownArm = [.photo, .graphic, .screenshot, .audio, .video].contains(category)
        if !ownArm {
            // The printed document title wins when it has two or more words
            // (0x100363ea8-0x100363f14: content.documentTitle split on " ",
            // `cmp #2` at 0x100363efc), and stands in when there is no title
            // at all (0x100363fd4-0x100363fec).
            if let printed = content.documentTitle,
               printed.split(separator: " ", omittingEmptySubsequences: true).count >= 2 {
                title = printed
            } else if title.isEmpty {
                title = content.documentTitle ?? ""
            }
            // A bill or ticket is named by who sent it and what it is — "Amazon Web
            // Services invoice" (0x100363ff0 → 0x1003640e8-0x10036411c: Letterhead.sender,
            // Letterhead.kindHeading, Letterhead.title(sender:kind:)), unless
            // the subject line already named it (the subject's word at
            // 0x100363c34 is tested at 0x100363ff0). TextClues.topic(of:
            // content.said) is asked only of a recording and a film
            // (0x100363e7c, 0x10036405c), never of a document: a document's
            // printed form title (formTitle 0x1003651f4 at 0x1003643d8 for the
            // document kind, tag 9 at 0x1003643c0) or NameDetails.plainKind
            // (0x100364400) may still replace it, and with neither there is
            // no description when the title is empty (0x10036442c
            // → 0x100364864) — which is how "Lorem Ipsum" and "document.pdf"
            // keep their names in the original (run 53104855337).
            if subject == nil {
                if let sender = Letterhead.sender(content), let kind = Letterhead.kindHeading(content) {
                    title = Letterhead.title(sender: sender, kind: kind)
                }
                if category == .document, let form = formTitle(content.text) {
                    title = form
                }
                if let plain = NameDetails.plainKind(content) {
                    title = plain.name
                }
            }
            guard !title.isEmpty else { return nil }
            // The kind's own word (0x100364438-0x1003647b8): the title lowercased,
            // cut into runs of letters (split(whereSeparator:) with the closure
            // `!$0.isLetter`, 0x10036275c) and made a set; when no synonym of the
            // kind (kindWords[category].synonyms, 0x100364470) is in it, plain or
            // with an "s" (0x1003646c4), the kind's noun is appended after a space
            // ("Ideas" → "Ideas document", 0x100364774-0x10036479c). The settled
            // flag is cleared on this path (0x100364a50, 0x100364a9c, 0x100364578).
            settled = false
            if let plain = kindWords[category] {
                let words = Set(title.lowercased()
                    .split(omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter })
                    .map(String.init))
                if !plain.synonyms.contains(where: { words.contains($0) || words.contains($0 + "s") }) {
                    title += " \(plain.noun)"
                }
            }
        }
        if category == .photo || category == .screenshot || category == .graphic {
            // What the picture shows, read by the picture rules first (describe
            // 0x100363cc4-0x100363d44: PictureTitle.kind(from:screenshot:screenLike:),
            // PictureTitle.forRules(heading:content:screenshot:screenLike:)); the
            // heading handed in is the title read above (x27/x23 at
            // 0x100363ca4-0x100363ca8), whatever the kind.
            let screen = facts.isScreenshot
            let heading = title.isEmpty ? nil : title
            if let read = PictureTitle.forRules(heading: heading, content: content,
                                                screenshot: screen, screenLike: screen) {
                let kind = PictureTitle.kind(from: content, screenshot: screen, screenLike: screen)
                title = kind == "screenshot" ? PictureTitle.compose(what: read, which: "screenshot") : read
                settled = true
            } else if title.isEmpty {
                if let seen = shown {
                    title = pictureTitle(seen, category: category, facts: facts)
                    settled = true
                } else {
                    // Nothing says what the picture is: no description at all
                    // (describe 0x1003641c4 → 0x100364af8 → 0x100364864-0x100364888,
                    // the optional written empty through storeEnumTagSinglePayload).
                    return nil
                }
            } else {
                settled = false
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
        // Every title is cut to name length before it is described (0x100364804
        // → shorten 0x100365aa4); nothing left is no description (0x10036481c
        // → 0x100364864).
        title = shorten(title)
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
            // describe never marks a description undated: the byte is written
            // zero whatever the date search found (strb wzr at 0x1003649cc),
            // so NameBuilder.fileName falls back to the day in the name or
            // the file's creation — "Saved page 2027-01-01.html".
            undated: false,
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

    /// A title trimmed to name length. Evidence: shorten 0x100365aa4 — the
    /// title split on " " (0x100365aec) into words; with fewer than eight
    /// words nothing is cut (0x100365bc0 `cmp #8`); with eight or more, a
    /// "from" at the second word or later (lowercased compare 0x100365bf4,
    /// from index 1) sends the search on from two words past it
    /// (`dropFirst(i + 2)` 0x100363c4c... 0x100365c4c-0x100365c60) for a
    /// "to" (0x100365ca8) at index k ≤ 8 (0x100365cfc), and the words before
    /// it are kept (the slice end 2k + 1 at 0x100365d14, read as `>> 1` by
    /// the copy at 0x100418378); without such a "to", a break word
    /// (`breakWords`, 0x100775e00) at index j ≥ 2 (0x100365d74-0x100365e34)
    /// and j ≤ 8 (0x100365e3c) cuts before it (0x100365e54), and with nine
    /// or more words and neither (0x100365e60 `cmp #9`) the first eight stay
    /// (the end 0x11 = 2 × 8 + 1, 0x100365e6c); lastly a trailing joining
    /// word (`joiningWords`, 0x100775e08) comes off while more than two words
    /// remain (0x100365ea0-0x100365fd8); the words are joined by " "
    /// (0x100366034).
    static func shorten(_ title: String) -> String {
        var words = title.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        if words.count >= 8 {
            var cut: Int? = nil
            if let from = words.dropFirst().firstIndex(where: { $0.lowercased() == "from" }) {
                if let to = words[(from + 2)...].firstIndex(where: { $0.lowercased() == "to" }), to <= 8 {
                    cut = to
                }
            }
            if cut == nil {
                if let j = words.indices.dropFirst(2).first(where: { breakWords.contains(words[$0].lowercased()) }), j <= 8 {
                    cut = j
                } else if words.count >= 9 {
                    cut = 8
                }
            }
            if let cut { words = Array(words.prefix(cut)) }
        }
        while words.count > 2, let last = words.last, joiningWords.contains(last.lowercased()) {
            words.removeLast()
        }
        return words.joined(separator: " ")
    }

    /// A title from what a document prints, read from its first ten lines.
    /// Evidence: formTitle 0x1003651f4 — the text is cut at newlines with the
    /// empty pieces dropped (the merged split at 0x1003652b4) and the first
    /// ten pieces (0x1003652c0) are kept trimmed of whitespace (0x100365334);
    /// a piece in which any of Classifier.formPhrases is heard
    /// (Classifier.has(phrase, in: Classifier.plain(line)), 0x10036543c-
    /// 0x10036548c) is the one read — `tbnz w23, #0, 0x100365494` takes the
    /// matched piece on to the words, and a piece no phrase is heard in is
    /// passed over (0x100365490 → 0x1003653f4, the next piece; the rebuilt
    /// had the two outcomes swapped until January 2027); the first such
    /// piece is the title when it has two or more words (0x1003654e8) or is
    /// the last line (0x1003654f8); a single word takes the line after it when that has
    /// one to six words (0x100365550-0x100365558) and a letter (0x10036558c),
    /// and holds no year-like number, address or link
    /// (\d{4,5}\s+\p{L}|@|www\.|https?: with the regular-expression
    /// option at 0x1003655a8-0x100365620; a found range's tag byte is not 1,
    /// and `b.ne 0x1003656b0` then keeps the word alone), it is joined with
    /// a space (0x10036564c-0x100365678); whatever is chosen must have four
    /// characters (0x1003656c8). Run 53110483522 showed the rebuilt reading
    /// the document title and the headings instead, where the original
    /// reads the text itself: "Sort the downloads folder" for a note whose
    /// only heading is "Ideas", "Hex Description Hex Description" for the
    /// W3C character table, nothing for a page of Lorem Ipsum.
    static func formTitle(_ text: String) -> String? {
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)
            .prefix(10)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        for (index, line) in lines.enumerated() {
            let said = Classifier.plain(line)
            guard Classifier.formPhrases.contains(where: { Classifier.has($0, in: said) }) else { continue }
            let words = line.split(separator: " ", omittingEmptySubsequences: true)
            if words.count != 1 || index + 1 >= lines.count {
                return line.count >= 4 ? line : nil
            }
            let next = lines[index + 1]
            let nextWords = next.split(separator: " ", omittingEmptySubsequences: true)
            if !nextWords.isEmpty, nextWords.count < 7, next.contains(where: \.isLetter),
               next.range(of: #"\d{4,5}\s+\p{L}|@|www\.|https?:"#, options: .regularExpression) == nil {
                let joined = line + " " + next
                return joined.count >= 4 ? joined : nil
            }
            return line.count >= 4 ? line : nil
        }
        return nil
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
