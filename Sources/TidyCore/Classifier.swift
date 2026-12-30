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

    /// Words that say a document is a form, in any language the words come in.
    static let formPhrases: [String] = [
        "application form", "registration form", "order form", "claim form",
        "application for", "formular", "formulaire", "antrag", "申請書", "フォーム",
    ]

    /// The signs each category leaves, in English.
    static let englishSigns: [Signs] = [
        Signs(category: .invoice, settling: ["invoice", "bill to", "amount due", "payment due"],
              pointing: ["vat", "tax invoice", "purchase order"],
              headings: ["invoice", "tax invoice", "receipt of payment"]),
        Signs(category: .receipt, settling: ["receipt", "total paid", "change due", "thank you for your purchase"],
              pointing: ["cashier", "subtotal", "sales tax"],
              headings: ["receipt", "sales receipt"]),
        Signs(category: .bankStatement, settling: ["statement of account", "opening balance", "closing balance"],
              pointing: ["iban", "account number", "transaction history"],
              headings: ["account statement", "bank statement"]),
        Signs(category: .taxDocument, settling: ["tax return", "tax year", "assessment year"],
              pointing: ["pan", "tin", "ein", "withholding"],
              headings: ["tax return", "notice of assessment"]),
        Signs(category: .contract, settling: ["agreement", "hereby", "party of the first part", "terms and conditions"],
              pointing: ["effective date", "signature", "witness whereof"],
              headings: ["agreement", "contract", "terms"]),
        Signs(category: .idDocument, settling: ["date of birth", "nationality", "passport no"],
              pointing: ["driving licence", "identity card", "aadhaar"],
              headings: ["identity card", "passport", "driver licence"]),
        Signs(category: .ticket, settling: ["boarding pass", "seat", "gate", "flight"],
              pointing: ["confirmation code", "booking reference", "eticket"],
              headings: ["boarding pass", "ticket", "itinerary"]),
        Signs(category: .resume, settling: ["work experience", "education", "skills", "references"],
              pointing: ["curriculum vitae", "objective"],
              headings: ["curriculum vitae", "resume"]),
        Signs(category: .studyMaterial, settling: ["chapter", "exercise", "syllabus", "question paper"],
              pointing: ["marks", "lecture", "homework"],
              headings: ["notes", "assignment", "question paper"]),
    ]

    /// All the signs, every language that came with the build.
    static var signs: [Signs] { englishSigns }

    /// Headings that mean a document is plain writing, not a form of any kind.
    static let plainHeadings: Set<String> = [
        "note", "notes", "readme", "todo", "letter", "diary", "journal", "minutes",
    ]

    /// Extensions that make a file source code.
    static let codeExtensions: Set<String> = [
        "swift", "py", "rb", "rs", "go", "js", "ts", "tsx", "jsx", "c", "h", "cpp",
        "hpp", "m", "mm", "java", "kt", "sh", "pl", "php", "css", "html", "sql",
    ]

    /// The shape of a working name a machine gave a file: "Untitled 3", "IMG_0421".
    static let numberedWorkPattern: String = { () -> String in
        "^(untitled|document|note|scan|image|img|photo|screenshot|video|recording|dsc|pict|mov|win|capture)[ _-]?[0-9]*$"
    }()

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
