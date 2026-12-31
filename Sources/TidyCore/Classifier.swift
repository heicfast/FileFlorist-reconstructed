import Foundation

// TidyCore/Classifier.swift — the reading of a file's own words: which kind of
// document it says it is, and how surely.
// Evidence (demangled): statics formPhrases: [String], englishSigns: [Signs],
// signs: [Signs], plainHeadings: Set<String>, codeExtensions: Set<String>,
// numberedWorkPattern: String (closure-initialized); methods judge(_:_) ->
// (category: FileCategory, certainty: Certainty), formatKind(_:), joinsWords(_:),
// fixedCategory(_:), formatSubject(_:_:), plainlyHeaded(_:_:),
// callsItselfForm(_:), selfDescription(_:), callsItselfPlain(name:top:),
// callsItselfPlain(_:_:), fallbackCategory(_:_:), namedFromContent(_:),
// isTransportStream(_:), has(_:in:), plain(_:), isLetter(_:_:).
// Certainty: weak/likely/certain, RawRepresentable (associated-type descriptor
// in the binary). Signs: category + settling + pointing + headings (fieldmd).

/// The reading of a file's own words.
enum Classifier {

    /// How surely a file's words name its kind.
    enum Certainty: String, RawRepresentable, Sendable {
        case weak
        case likely
        case certain
    }

    /// The signs one category leaves in a document's words.
    struct Signs {
        let category: FileCategory
        let settling: [String]
        let pointing: [String]
        var headings: [String]
    }

    /// The signs each category leaves, in English.
    static let englishSigns: [Signs] = [
        Signs(category: .invoice,
            settling: [
                "tax invoice", "invoice number", "invoice no", "invoice date", "amount due", "total due", "balance due",
                "bill to", "amount payable", "total payable", "net bill amount", "bill no", "last date of payment", "बिजली बिल",
                "देय राशि"
            ],
            pointing: [
                "invoice", "gstin", "pay by", "billing period", "account number", "due date", "bill date"
            ],
            headings: [
                "invoice"
            ]
        ),
        Signs(category: .receipt,
            settling: [
                "invoice cum receipt", "cash memo", "thank you for shopping", "thank you for your order", "thank you for your purchase", "thanks for riding", "order confirmation",
                "payment received", "payment successful", "amount paid", "total paid", "paid with", "paid via", "paid by",
                "order total", "card ending", "has been delivered", "has shipped", "trip receipt", "paid in cash", "payment successful",
                "paid to", "mode cash", "your receipt from", "thank you visit again", "payment received", "upi ref", "upi transaction",
                "transaction successful", "money sent", "credited to your", "rent receipt", "received with thanks"
            ],
            pointing: [
                "receipt", "subtotal", "cashier", "order number", "order id", "item total", "grand total",
                "cgst", "sgst", "रसीद", "कुल", "धन्यवाद"
            ],
            headings: [
                "receipt"
            ]
        ),
        Signs(category: .bankStatement,
            settling: [
                "bank statement", "account statement", "statement period", "opening balance", "closing balance", "statement of account", "credit card statement",
                "statement date", "minimum amount due", "passbook", "stock plan", "account value", "investment statement", "portfolio statement",
                "demat statement", "mutual fund statement", "capital account statement", "investment report", "year end investment", "portfolio value", "holdings statement",
                "brokerage statement", "consolidated account statement"
            ],
            pointing: [
                "withdrawal", "deposit", "narration", "ifsc"
            ],
            headings: []
        ),
        Signs(category: .taxDocument,
            settling: [
                "tax return", "income tax return", "form 16", "form 1040", "form 26as", "itr 1", "itr 2",
                "itr 3", "itr 4", "w 2", "1099 misc", "assessment year", "wage and tax statement", "gstr 3b",
                "gstr 1", "form no 16a", "form 16a", "challan 280", "annual tax statement", "annual information statement", "show cause notice",
                "1099 nec", "form 1099", "form w 2", "nonemployee compensation", "form gst", "gst apl", "tax computation",
                "computation of total income"
            ],
            pointing: [
                "income tax", "tax year", "tds", "section 203", "tax deducted"
            ],
            headings: []
        ),
        Signs(category: .contract,
            settling: [
                "किरायानामा", "hereinafter", "this agreement", "agreement is made", "rental agreement", "lease agreement", "employment agreement",
                "non disclosure agreement", "service agreement", "offer letter", "offer of employment", "letter of appointment", "appointment letter", "pleased to offer you the position",
                "this contract", "delighted to offer you", "pleased to offer you", "happy to offer you", "offer you the role", "offer you the position", "accept this offer",
                "accept the offer", "services agreement", "master services agreement", "loan agreement", "the parties agree", "both parties", "governing law",
                "leave and license", "memorandum of understanding", "independent contractor agreement", "licensor", "licensee"
            ],
            pointing: [
                "agreement", "contract", "landlord", "tenant", "terms and conditions", "signature", "signed by"
            ],
            headings: [
                "agreement", "contract"
            ]
        ),
        Signs(category: .idDocument,
            settling: [
                "aadhaar", "permanent account number", "passport no", "passport number", "driving licence", "driver license", "drivers license",
                "voter id", "national id", "residence permit", "identity card", "republic of india", "elector photo identity", "dl no",
                "epic no"
            ],
            pointing: [
                "date of birth", "govt of india", "government of india", "nationality"
            ],
            headings: [
                "passport"
            ]
        ),
        Signs(category: .ticket,
            settling: [
                "boarding pass", "e ticket", "eticket", "pnr", "booking confirmation", "booking reference", "itinerary",
                "check in", "seat number", "electronic reservation slip", "reservation slip", "ticket no", "ticket number", "your tickets",
                "reservation is confirmed", "boarding point", "booking id"
            ],
            pointing: [
                "flight", "gate", "seat", "seats", "venue", "qr code", "boarding",
                "departure", "arrival", "train", "coach", "passenger", "reservation number", "check out"
            ],
            headings: [
                "ticket"
            ]
        ),
        Signs(category: .resume,
            settling: [
                "curriculum vitae"
            ],
            pointing: [],
            headings: [
                "resume", "résumé", "cv", "work experience", "professional experience", "experience", "employment history",
                "academic qualifications", "education", "skills", "technical skills", "projects", "certifications", "summary",
                "objective", "publications", "awards"
            ]
        ),
        Signs(category: .studyMaterial,
            settling: [
                "syllabus", "problem set", "lecture notes", "statement of marks", "grade card", "marksheet", "mark sheet",
                "course handbook", "transcript of records", "course outline", "learning objectives", "question paper", "max marks", "mid semester",
                "end semester", "worked examples", "thesis defence", "thesis defense", "dissertation", "maximum marks", "time allowed",
                "science project", "school project", "lab report"
            ],
            pointing: [
                "lecture", "homework", "assignment", "exam", "examination", "chapter", "exercises",
                "semester", "textbook", "due friday", "submit your code"
            ],
            headings: [
                "abstract", "references", "bibliography", "introduction"
            ]
        )
    ]

    /// All the signs, every language that came with the build: the English signs,
    /// then the world's words made plain, each once.
    static let signs: [Signs] = englishSigns.map { sign in
        guard let world = WorldWords.signs[sign.category] else { return sign }
        var seen = Set(sign.settling)
        let settling = sign.settling + world.settling.map { plain($0).trimmingCharacters(in: .whitespaces) }.filter { seen.insert($0).inserted }
        seen = Set(sign.pointing)
        let pointing = sign.pointing + world.pointing.map { plain($0).trimmingCharacters(in: .whitespaces) }.filter { seen.insert($0).inserted }
        seen = Set(sign.headings)
        let headings = sign.headings + world.headings.map { plain($0).trimmingCharacters(in: .whitespaces) }.filter { seen.insert($0).inserted }
        return Signs(category: sign.category, settling: settling, pointing: pointing, headings: headings)
    }

    /// Headings that mean a document is a menu, a manual or a quotation — not a form of any kind.
    static let plainHeadings: Set<String> = [
            "menu", "our menu", "food menu", "drinks menu", "lunch menu", "dinner menu", "breakfast menu",
            "set menu", "user manual", "instruction manual", "owner s manual", "owners manual", "user guide", "quick start guide",
            "instructions for use", "quotation", "quote", "estimate", "price quotation", "sales quotation"
        ]

    /// Extensions that make a file source code.
    static let codeExtensions: Set<String> = [
            "py", "js", "mjs", "cjs", "ts", "tsx", "jsx",
            "go", "rs", "rb", "kt", "kts", "java", "swift",
            "c", "h", "cpp", "cc", "hpp", "cs", "php",
            "scala", "dart", "lua", "pl", "sh", "zsh", "bash",
            "sql", "yaml", "yml", "toml", "gradle", "ipynb"
        ]

    /// The shape of a working name a machine gave a file: "(untitled 3)", "(lecture 12)".
    static let numberedWorkPattern: String = { () -> String in
        var words = [
                    "assignment", "lecture", "lab", "tutorial", "practical", "experiment", "worksheet",
                    "exercise", "unit", "chapter", "module"
                ]
        words += WorldWords.numberedWork
        var pattern = " ("
        pattern += words.joined(separator: "|")
        pattern += ") \\d+ "
        return pattern
    }()

    /// Words that say a document is a form, in any language the words come in.
    static let formPhrases: [String] = WorldWords.formWords.map { plain($0).trimmingCharacters(in: .whitespaces) }
    /// Read a file's words and name its kind, with how surely. Evidence: judge
    /// 0x10037eee4 (9244 B): fixedCategory (0x10037f010) and the content's
    /// printed codes (`PrintedCode.settles`, 0x10037f078) answer first, certain;
    /// the name is `plain(facts.name + " " + content.title)` (0x10037f09c-
    /// 0x10037f130), the lines the first 60 of the text flattened (0x10037f16c),
    /// the bag the first 4000 letters of the text plus that name (0x10037f5a0-
    /// 0x10037f644); `callsItselfPlain(name, lines.joined())` sets the plain
    /// flag (0x10037f7e4, or after `callsItselfForm` when fewer than four lines,
    /// 0x10037fb6c); a sign whose settling word is in the bag (or a heading
    /// equal to a line) answers (sign.category, .certain) at once (the signs
    /// loop 0x10037faa4-0x10037fb14 → 0x10037fc38); an image answers
    /// fallbackCategory with .likely when no line was read, else .weak
    /// (0x100380f20-0x100380fe8); the plain flag answers (.document, .certain)
    /// (0x1003811bc → 0x10037fca0); otherwise .likely / the final (.document,
    /// .weak) (0x1003811c0-0x1003811f0, 0x10037fca0).
    static func judge(_ facts: FileFacts, _ content: FileContent) -> (category: FileCategory, certainty: Certainty) {
        if let fixed = fixedCategory(facts) { return (fixed, .certain) }
        if let kind = formatKind(facts) { return (kind, .certain) }
        let lines = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).prefix(60).map(String.init)
        let top = Array(lines.prefix(40))
        var best: (FileCategory, Int, Int)?
        for sign in signs {
            var settled = 0
            var pointed = 0
            for word in sign.settling where has(word, in: content.text) { settled += 1 }
            for word in sign.pointing where has(word, in: content.text) { pointed += 1 }
            for heading in sign.headings {
                if content.headings.contains(where: { plain($0) == plain(heading) }) { settled += 2 }
            }
            if settled + pointed > 0, best == nil || settled > best!.1 {
                best = (sign.category, settled, pointed)
            }
        }
        // One settling word in the bag settles it (the signs loop answers on
        // the first sign whose settling word is found, 0x10037fae0-0x10037fb04).
        if let best, best.1 >= 1 { return (best.0, .certain) }
        if callsItselfPlain(name: facts.baseName, top: lines.map(plain).joined(separator: "")) { return (.document, .certain) }
        if callsItselfForm(top) { return (.document, .likely) }
        if let best, best.1 + best.2 >= 2 { return (best.0, .likely) }
        if selfDescription(content) != nil { return (fallbackCategory(facts, content), .likely) }
        return (fallbackCategory(facts, content), .weak)
    }

    /// A kind fixed by the file's format alone, or nil when the words inside
    /// must decide. Evidence: fixedCategory 0x10037d1c4 (1352 B) — the extension
    /// lowercased (0x10037d27c); `codeExtensions.contains` (0x10037d2a8) with
    /// "ts" (0x7374, 0x10037d2b0) kept for the type tests when
    /// `isTransportStream(facts.url)` (0x10037d2e0; `tbz` → .code 0x10037d3c4);
    /// `facts.type` (entry +0x20) non-nil and `conforms(to: .movie)` (0x10037d368-
    /// 0x10037d390) → .video 0x13; `facts.isScreenshot` (entry +0x34, 0x10037d3a4)
    /// → .screenshot 0xa; then four static extension arrays — 0x10072e7f0 (8:
    /// dmg pkg mpkg exe msi appimage deb rpm) → .installer 0x10, 0x10072e890 (9:
    /// zip rar 7z tar gz tgz bz2 xz zst) → .archive 0x11, 0x10072e940 (5: epub
    /// mobi azw azw3 ibooks) → .ebook 0xf, `Formats.readable.contains` (0x10037d4cc)
    /// → nil 0x16, 0x10072e9b0 (6: xlsx xls numbers ods csv tsv) → .spreadsheet
    /// 0xd, 0x10072ea30 (4: pptx ppt key odp) → .presentation 0xe; a nil type →
    /// .other 0x15 (0x10037d594); `conforms(to: .audio)` → .audio 0x12 (0x10037d5d0);
    /// .sourceCode / .json / .shellScript → .code 0x14 (0x10037d5fc-0x10037d650);
    /// else `ContentReader.canRead(type)` (0x10037d6c4) — true → nil, false →
    /// .other (0x10037d6e4-0x10037ec). Pictures are therefore NOT a fixed kind:
    /// a photograph is read like a document (its words can make it a receipt,
    /// a ticket, a form), and only a screen capture is fixed by its marker.
    static func fixedCategory(_ facts: FileFacts) -> FileCategory? {
        let ext = facts.fileExtension.lowercased()
        if codeExtensions.contains(ext) {
            if ext == "ts", isTransportStream(facts.url) {
                // a transport stream goes on to the type tests (it is a movie)
            } else {
                return .code
            }
        }
        if let type = facts.type, type.conforms(to: .movie) { return .video }
        if facts.isScreenshot { return .screenshot }
        if ["dmg", "pkg", "mpkg", "exe", "msi", "appimage", "deb", "rpm"].contains(ext) { return .installer }
        if ["zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz", "zst"].contains(ext) { return .archive }
        if ["epub", "mobi", "azw", "azw3", "ibooks"].contains(ext) { return .ebook }
        if Formats.readable.contains(ext) { return nil }
        if ["xlsx", "xls", "numbers", "ods", "csv", "tsv"].contains(ext) { return .spreadsheet }
        if ["pptx", "ppt", "key", "odp"].contains(ext) { return .presentation }
        guard let type = facts.type else { return .other }
        if type.conforms(to: .audio) { return .audio }
        if type.conforms(to: .sourceCode) || type.conforms(to: .json) || type.conforms(to: .shellScript) { return .code }
        return ContentReader.canRead(type) ? nil : .other
    }

    /// Whether a file is one of Apple's own working formats, by extension.
    static func formatKind(_ facts: FileFacts) -> FileCategory? {
        switch facts.fileExtension.lowercased() {
        case "sketch": return .graphic
        case "psd", "ai", "indd", "fig": return .graphic
        case "tif", "tiff": return .photo
        default: return nil
        }
    }

    /// Whether a name runs its words together, machine-style.
    static func joinsWords(_ name: String) -> Bool {
        let pattern = try? NSRegularExpression(pattern: "([a-z])([A-Z])")
        let range = NSRange(name.startIndex..., in: name)
        if pattern?.firstMatch(in: name, range: range) != nil { return true }
        return name.contains("_") || name.contains("-")
    }

    /// Whether a document's words announce a fixed format of their own.
    static func formatSubject(_ facts: FileFacts, _ content: FileContent) -> Bool {
        let lines = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map(String.init)
        guard let top = lines.first else { return false }
        if callsItselfForm(lines) { return true }
        return plainHeadings.contains(plain(top))
    }

    /// The subjects that make a document plain writing however it is titled.
    /// Evidence: the static string array at 0x10072e520 (31 entries, header
    /// count 0x1f), read by plainlyHeaded 0x10037e9b0 (x23 = 0x10072e000) and
    /// by judge's name check 0x10037f8a8 (x27 = 0x10072e548, w26 = 0x1f).
    static let plainSubjects: [String] = [
        "how to", "guide", "beginner s guide", "press release", "blog", "article", "newsletter", "invitation",
        "invite you", "recipe", "minutes of", "job description", "cover letter", "tips for", "what is",
        "explained", "handbook", "packing list", "shopping list", "to do list", "checklist", "trip plan",
        "travel plan", "release notes", "changelog", "meeting notes", "quotation", "annual report",
        "application form", "admission form", "सूचना"
    ]

    /// Whether a document begins with plain writing headings. Evidence:
    /// plainlyHeaded 0x10037e5dc (1640 B): a picture is plain-headed only when
    /// it is paper (`conforms(to: .image)` 0x10037e6a4-0x10037e6c8, then
    /// FileContent field 16 = paper, 0x10037e6d8, clear → false 0x10037e960);
    /// otherwise the first four lines of the text (`csel … #4` 0x10037e710),
    /// each `plain` (0x10037e770) and trimmed of whitespace (0x10037e7a8), and
    /// the answer is true when a line is in `plainHeadings` (the Set probe
    /// 0x10037e884-0x10037e908 → 0x10037ec08) or, padded with a space on
    /// either side (0x20, 0x10037e988/0x10037e9f8), contains one of the 31
    /// plain subjects padded the same way (0x10037e9b0-0x10037ebdc).
    static func plainlyHeaded(_ facts: FileFacts, _ content: FileContent) -> Bool {
        if let type = facts.type, type.conforms(to: .image), content.paper != true { return false }
        let lines = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).prefix(4)
            .map { plain(String($0)).trimmingCharacters(in: .whitespaces) }
        return lines.contains { line in
            if plainHeadings.contains(line) { return true }
            let padded = " " + line + " "
            return plainSubjects.contains { padded.contains(" " + $0 + " ") }
        }
    }

    /// Whether a document's first lines call themselves a form.
    static func callsItselfForm(_ lines: [String]) -> Bool {
        let head = lines.prefix(12).map(plain).joined(separator: " ")
        return formPhrases.contains { has($0, in: head) }
    }

    /// The line where a document says what it is, or nil.
    static func selfDescription(_ content: FileContent) -> String? {
        for line in content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).prefix(20) {
            let said = plain(String(line))
            if said.isEmpty { continue }
            for sign in signs {
                if sign.headings.contains(where: { said == plain($0) }) { return String(line) }
            }
        }
        return nil
    }

    /// Words that make a document plain writing — a note, a letter, a report.
    /// Evidence: the static string array at 0x10072de00 (21 entries, the loop
    /// count 0x15 in callsItselfPlain 0x10037e1bc): unsubscribe, meeting notes,
    /// minutes of, newsletter, blog, draft, recipe, ideas, guide, notes, plan,
    /// requirements, report, proposal, job description, cover letter, dear,
    /// agenda, update, article, available.
    static let plainWords: [String] = [
        "unsubscribe", "meeting notes", "minutes of", "newsletter", "blog", "draft", "recipe", "ideas", "guide",
        "notes", "plan", "requirements", "report", "proposal", "job description", "cover letter", "dear",
        "agenda", "update", "article", "available"
    ]

    /// Whether a name and a top line both say plain writing.
    /// Evidence: callsItselfPlain(name:top:) 0x10037e1bc (1056 B): the 21 plain
    /// words above, each tested with `String.contains` against the name and the
    /// top line (0x10037e2ec, 0x10037e2fc / 0x10037e338), a phrase's first scalar
    /// routed through a Latin-range test (the SIMD compare at 0x10037e254) and a
    /// leading "*" (0x2a, 0x10037e31c) handled apart; judge sets its "plain"
    /// flag from the answer (0x10037f7e4-0x10037f7f0) and returns (.document,
    /// .certain) for it at the end (0x1003811bc → 0x10037fca0) when no sign
    /// settled the kind first — which is how "Team sync notes" and "Quarterly
    /// report" come out as documents in the original's practice folder.
    static func callsItselfPlain(name: String, top: String) -> Bool {
        let saidName = plain(name)
        let saidTop = plain(top)
        return plainWords.contains { has($0, in: saidName) || has($0, in: saidTop) }
    }

    /// Whether a file's name and first words both call themselves plain writing.
    static func callsItselfPlain(_ facts: FileFacts, _ content: FileContent) -> Bool {
        let top = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).first.map(String.init) ?? ""
        return callsItselfPlain(name: facts.baseName, top: top)
    }

    /// The kind a file falls back to when its words say nothing.
    static func fallbackCategory(_ facts: FileFacts, _ content: FileContent?) -> FileCategory {
        let extension_ = facts.fileExtension.lowercased()
        if codeExtensions.contains(extension_) { return .code }
        if let content {
            if !content.imageLabels.isEmpty { return .photo }
            if content.pageCount ?? 0 > 1 { return .document }
            if content.duration ?? 0 > 0 { return .audio }
        }
        return .document
    }

    /// Whether a fixed kind is still named from what is inside the file. Evidence:
    /// namedFromContent 0x100381300 (32 B) — `category.rawValue < 0x14` (`cmp
    /// w8, #0x14; cset lo`) and bit `rawValue` of the mask 0xe8400 (`mov w9,
    /// #0x8400; movk w9, #0xe, lsl #16; lsr w9, w9, w0`): bits 10, 15, 17, 18,
    /// 19 — screenshot, ebook, archive, audio and video. Those are read (and so
    /// named from their words, title, contents or transcript) even though their
    /// kind is fixed; a picture's kind is not fixed at all (see fixedCategory).
    static func namedFromContent(_ category: FileCategory) -> Bool {
        switch category {
        case .screenshot, .ebook, .archive, .audio, .video: return true
        default: return false
        }
    }

    /// Whether a file is an MPEG transport stream, by its sync bytes.
    static func isTransportStream(_ url: URL) -> Bool {
        guard let handle = FileHandle(forReadingAtPath: url.path) else { return false }
        defer { try? handle.close() }
        guard url.pathExtension.lowercased() == "ts" else { return false }
        guard let head = try? handle.read(upToCount: 1) else { return false }
        return head.first == 0x47
    }

    /// Whether one string sits in another, case-insensitively.
    static func has(_ needle: String, in haystack: String) -> Bool {
        haystack.range(of: needle, options: .caseInsensitive) != nil
    }

    /// A string flattened for comparing: lowercase, punctuation to spaces.
    static func plain(_ s: String) -> String {
        let flattened = s.lowercased().map { ($0.isLetter || $0.isNumber) ? String($0) : " " }.joined()
        return flattened.split(separator: " ").joined(separator: " ")
    }

    /// Whether a word is one people write in letters and diaries.
    static func isLetter(_ lines: [String], _ word: String) -> Bool {
        guard word.count > 3 else { return false }
        return lines.contains { has(word, in: $0) }
    }
}
