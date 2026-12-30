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
public enum Classifier {

    /// How surely a file's words name its kind.
    public enum Certainty: String, RawRepresentable, Sendable {
        case weak
        case likely
        case certain
    }

    /// The signs one category leaves in a document's words.
    public struct Signs {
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
    /// Read a file's words and name its kind, with how surely.
    public static func judge(_ facts: FileFacts, _ content: FileContent) -> (category: FileCategory, certainty: Certainty) {
        if let fixed = fixedCategory(facts) { return (fixed, .certain) }
        if let kind = formatKind(facts) { return (kind, .certain) }
        let top = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).prefix(40).map(String.init)
        if callsItselfForm(top) { return (.document, .likely) }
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
        if let best, best.1 >= 2 { return (best.0, .certain) }
        if let best, best.1 + best.2 >= 2 { return (best.0, .likely) }
        if selfDescription(content) != nil { return (fallbackCategory(facts, content), .likely) }
        return (fallbackCategory(facts, content), .weak)
    }

    /// A kind fixed by the file's extension alone, or nil.
    static func fixedCategory(_ facts: FileFacts) -> FileCategory? {
        switch facts.fileExtension.lowercased() {
        case "jpg", "jpeg", "png", "heic", "tiff", "gif", "webp", "raw", "dng", "cr2", "nef", "arw":
            return facts.isScreenshot ? .screenshot : .photo
        case "crdownload", "part", "download": return nil
        case "pdf": return nil
        case "zip", "rar", "7z", "tar", "gz", "bz2", "xz", "iso": return .archive
        case "mp3", "wav", "aac", "flac", "m4a", "ogg", "wma": return .audio
        case "mov", "mp4", "m4v", "avi", "mkv", "webm", "mts", "ts": return .video
        case "xls", "xlsx", "numbers", "csv", "tsv": return .spreadsheet
        case "key", "ppt", "pptx": return .presentation
        case "epub", "mobi", "azw3": return .ebook
        case "app", "dmg", "pkg", "deb", "exe", "msi": return .installer
        default: return codeExtensions.contains(facts.fileExtension.lowercased()) ? .code : nil
        }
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

    /// Whether a document begins with plain writing headings.
    static func plainlyHeaded(_ facts: FileFacts, _ content: FileContent) -> Bool {
        guard let top = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).first else {
            return false
        }
        return plainHeadings.contains(plain(String(top)))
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

    /// Whether a name and a top line both say plain writing.
    static func callsItselfPlain(name: String, top: String) -> Bool {
        plainHeadings.contains(plain(name)) || plainHeadings.contains(plain(top))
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

    /// Whether a category is named from a file's content rather than its shape.
    static func namedFromContent(_ category: FileCategory) -> Bool {
        switch category {
        case .invoice, .receipt, .bankStatement, .taxDocument, .contract, .idDocument,
             .ticket, .resume, .studyMaterial, .document:
            return true
        default:
            return false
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
