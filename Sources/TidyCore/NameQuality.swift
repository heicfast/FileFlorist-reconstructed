// TidyCore/NameQuality.swift — judging whether a name says anything at all

import Foundation

/// Whether a file's name tells you anything about the file.
public enum NameQuality {

    /// Words so broad they could mean anything. Evidence: the one-time
    /// initializer 0x1005246a8 — a 172-element literal (storage 0x10073ee28).
    static let genericWords: Set<String> = [
        "invoice", "receipt", "statement", "report", "resume", "cv", "ticket", "contract",
        "agreement", "presentation", "slides", "notes", "draft", "final", "new", "copy",
        "doc", "docs", "document", "file", "files", "scan", "scanned", "image",
        "img", "photo", "pic", "picture", "screenshot", "untitled", "download", "downloads",
        "attachment", "export", "output", "test", "temp", "tmp", "v", "ver",
        "version", "rev", "edit", "edited", "am", "pm", "at", "x",
        "pdf", "data", "form", "dsc", "dscn", "dcim", "pxl", "mov",
        "vid", "gopr", "mvimg", "wa", "og", "trim", "audio", "message",
        "msg", "voice", "memo", "recording", "sound", "clip", "track", "video",
        "rec", "record", "capture", "cam", "camera", "movie", "footage", "zoom",
        "meet", "gmt", "mail", "fwd", "fw", "re", "no", "subject",
        "invite", "event", "calendar", "contact", "vcard", "card", "pass", "book",
        "sheet", "deck", "print", "archive", "camscanner", "doc", "eml", "ics",
        "vcf", "spreadsheet", "worksheet", "text", "note", "lecture", "inv", "bill",
        "bills", "stmt", "rcpt", "order", "txn", "rechnung", "rechnungen", "beleg",
        "quittung", "kassenbon", "kontoauszug", "lebenslauf", "vertrag", "mietvertrag", "fahrkarte", "bordkarte",
        "dokument", "facture", "factures", "reçu", "recu", "releve", "relevé", "billet",
        "contrat", "factura", "facturas", "recibo", "ticket", "extracto", "billete", "contrato",
        "documento", "fattura", "fatture", "ricevuta", "scontrino", "estratto", "biglietto", "contratto",
        "fatura", "extrato", "bilhete", "factuur", "facturen", "bon", "kwitantie", "afschrift",
        "faktur", "struk", "kwitansi", "tiket", "makbuz", "fiş", "fis", "bilet",
        "sözleşme", "scansione", "escaneo", "digitalizacao"
    ]

    /// Words that name the tool or the operation a file came through. Evidence:
    /// the initializer 0x100524528 — a 56-element literal (storage 0x10073fdf8).
    static let toolWords: Set<String> = [
        "compressed", "merged", "split", "organized", "organised", "cropped", "resized", "rotated",
        "watermarked", "watermark", "removed", "numbered", "encrypted", "decrypted", "protected", "unlocked",
        "repaired", "redacted", "signed", "flattened", "optimized", "optimised", "converted", "cleaned",
        "clean", "workflow", "header", "footer", "alternated", "sepia", "handwritten", "digital",
        "preview", "sample", "page", "pages", "part", "ihatepdf", "ilovepdf", "omnipdf",
        "smallpdf", "pdf24", "sejda", "imresizer", "imagecompressor", "tinypng", "jpegmini", "rpreplay",
        "bettershot", "igexport", "snaptik", "ssstik", "savefrom", "fdownloader", "online", "cutter"
    ]

    /// Words the machine writes when nobody has named anything: payment apps,
    /// chat tools and the months. Evidence: the initializer 0x100524828 — a
    /// 32-element literal (storage 0x100740198).
    static let defaultNameWords: Set<String> = [
        "payment", "aud", "ptt", "saved", "photos", "images", "pictures", "pics",
        "january", "february", "march", "april", "may", "june", "july", "august",
        "september", "october", "november", "december", "jan", "feb", "mar", "apr",
        "jun", "jul", "aug", "sep", "sept", "oct", "nov", "dec"
    ]

    /// Every word that says nothing: the generic words and the machine's own.
    /// Evidence: the initializer 0x1005249ac-0x100524a18 — `genericWords`
    /// (0x1007760a0) `formUnion(defaultNameWords)` (0x1005249fc), the result
    /// stored at 0x1007760a8.
    static let unclearWords: Set<String> = genericWords.union(defaultNameWords)

    /// The starts of the names a machine gives when nobody has named anything:
    /// "screenshot", "img_", "dsc", the WhatsApp/Telegram/Signal prefixes, the
    /// Office and Adobe defaults. Evidence: the static string array at
    /// 0x10073f908 (77 entries, the loop count 0x4d in isUnclear 0x100525838),
    /// read only by isUnclear.
    static let genericStarts: [String] = [
        "screenshot", "screen shot", "cleanshot", "screen recording", "img_", "img-", "img ",
        "dsc", "pxl_", "whatsapp image", "whatsapp video", "whatsapp audio", "telegram",
        "signal-", "mov_", "vid_", "new recording", "photo", "image", "video", "audio",
        "untitled", "document", "download", "file", "scan", "unnamed", "export", "attachment",
        "output", "copy of", "camscanner", "mail", "fwd", "message", "(no subject)", "invite",
        "event", "calendar", "contact", "vcard", "pass", "book", "sheet", "presentation",
        "slides", "deck", "print", "archive", "untitled document", "frame", "artboard", "group",
        "rectangle", "ellipse", "vector", "component", "layer", "slide", "desktop",
        "new text document", "new microsoft word document", "new microsoft excel worksheet",
        "new microsoft powerpoint presentation", "spreadsheet", "untitled spreadsheet", "text",
        "note", "lecture", "adobe scan", "whatsapp document", "whatsapp audio", "aud-", "ptt-",
        "payment_receipt", "payment receipt", "saved page"
    ]

    /// The endings a copy or an export acquires: " (2)", " copy", " copy 3",
    /// " -12", " @2x". Evidence: the literal at 0x1006d66a0, the `of:` of
    /// isUnclear's `replacingOccurrences` (0x100525414).
    static let copySuffixPattern = "(\\s*\\(\\d+\\)|\\s+copy(\\s+\\d+)?|[-_ ]\\d{1,2}|@\\dx)+$"

    /// A name that is only a hash: twelve or more hex digits, dashes and
    /// underscores. Evidence: the literal at 0x1006d66e0, isUnclear's second
    /// `range(of:options:locale:)` (0x1005254b4).
    static let hexDumpPattern = "^[0-9a-f\\-_]{12,}$"

    /// A camera's or a recorder's serial: up to five letters, then eight or
    /// more digits. Evidence: the literal at 0x1006d6810, looksRandom's first
    /// ask (0x100524b80).
    static let serialPattern = "^[A-Za-z]{1,5}\\d{8,}$"

    /// Whether a name is too unclear to be worth keeping. Evidence:
    /// isUnclear 0x100524524 → specialization 0x1005252d0 (3212 B): the name
    /// trimmed of whitespace and newlines (0x1005253a0) with every copy suffix
    /// taken off (`replacingOccurrences` 0x100525414, options 0x401 =
    /// .regularExpression | .caseInsensitive, with ""), then lowered
    /// (0x100525434); under four characters it is unclear (0x100525444), and
    /// so is a hash (the `hexDumpPattern` ask 0x1005254b4 — a match, tag ≠ 1,
    /// answers true 0x100525f00). The trimmed name is split where a character
    /// is neither a letter nor a number (closure #1 0x100523db0), the pieces
    /// `looksRandom` keeps are joined and lowered (0x100525678, 0x100525694)
    /// and split again where a character is not a letter (closure #3
    /// 0x10052416c, mapped through `String.init` 0x1005256f8); with no word of
    /// three or more characters the name is unclear (0x1005257e4); otherwise
    /// every `genericStarts` entry is asked of the lowered name (`hasPrefix`
    /// 0x100525858 — the entry in x0/x1, the name in x2/x3: a String method
    /// takes its argument first and `self` last) and a name that starts with
    /// an entry is unclear when what follows the entry is only `unclearWords`
    /// (`dropFirst(entry.count)` 0x100525880, the split on non-letters
    /// 0x1005258f8-0x1005259c8, the Set probes 0x100525bb4-0x100525c68 → true
    /// at 0x100525cc8); else a word that is not one character (0x100525d58)
    /// and that neither `unclearWords` (0x100525d64) nor `toolWords`
    /// (0x100525e0c) claims makes the name clear (false, 0x100525ee4), and the
    /// loop's end answers true.
    public static func isUnclear(_ name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: copySuffixPattern, with: "", options: [.regularExpression, .caseInsensitive])
        let lowered = trimmed.lowercased()
        if lowered.count < 4 { return true }
        if lowered.range(of: hexDumpPattern, options: .regularExpression, locale: nil) != nil { return true }
        let parts = trimmed.split(omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter && !$0.isNumber })
        // The kept pieces are joined by a space (0x100525668 `mov w0, #0x20`
        // into the joined(separator:) at 0x100525678), so "Report final" stays
        // two words; the rebuilt joined them into one until January 2027.
        let words = parts.filter { !looksRandom($0) }.joined(separator: " ").lowercased()
            .split(omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter })
            .map(String.init)
        guard words.contains(where: { $0.count >= 3 }) else { return true }
        for start in genericStarts where lowered.hasPrefix(start) {
            let rest = lowered.dropFirst(start.count)
                .split(omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter })
                .map(String.init)
            if rest.allSatisfy({ unclearWords.contains($0) }) { return true }
        }
        for word in words {
            if word.count == 1 || unclearWords.contains(word) || toolWords.contains(word) { continue }
            return false
        }
        return true
    }

    /// Whether a word reads like keyboard noise. Evidence: looksRandom
    /// 0x100524a4c (2180 B): a camera serial answers true at once (the
    /// `serialPattern` ask 0x100524b80, a match's tag ≠ 1 → 0x10052528c with
    /// 1); the word's letters (`filter(\.isLetter)` 0x100525060, made a String
    /// 0x100524bf4) answer false when five or fewer (0x1005254c04); the
    /// letters' case is walked (`String.Iterator.next` 0x100524c34, the
    /// inlined `Character.isUppercase` over the scalar's properties 0x100524d28,
    /// `_isUppercased` 0x100524d5c, `_isLowercased` 0x100524e0c, the previous
    /// case kept in w26 from 2 = none) and every change from the previous
    /// letter's case counts (0x100524e20) — four or more answer true
    /// (0x100525108); else the letters lowered (0x100525138) keep their
    /// "aeiouy" (0x10052516c, `String.append` 0x100525220) and the share of
    /// vowels under a fifth answers true (`fdiv` 0x100525270 against 0.2,
    /// 0x3fc999999999999a, `cset mi` 0x100525288).
    static func looksRandom(_ word: Substring) -> Bool {
        if word.range(of: serialPattern, options: .regularExpression, locale: nil) != nil { return true }
        let letters = String(word.filter(\.isLetter))
        guard letters.count > 5 else { return false }
        var changes = 0
        var previous: Bool?
        for letter in letters {
            let upper = letter.isUppercase
            if let previous, previous != upper { changes += 1 }
            previous = upper
        }
        if changes >= 4 { return true }
        let lowered = letters.lowercased()
        let vowels = lowered.filter { "aeiouy".contains($0) }
        return Double(vowels.count) / Double(lowered.count) < 0.2
    }
}
