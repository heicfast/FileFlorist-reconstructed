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

    /// Whether a name is too unclear to be worth keeping. Evidence:
    /// isUnclear 0x100524524 → specialization 0x1005252d0: closure #1
    /// (0x100523db0) splits the lowercased name where a character is neither a
    /// letter (`isLetter` 0x100523e8c) nor a number (`isNumber` 0x100523e9c);
    /// closure #3 (0x10052416c) keeps the words no list claims —
    /// `unclearWords` (the union above) and `toolWords` — and a telling word
    /// counts only when `looksRandom` (0x100524a4c) says it is a real word; no
    /// such word → unclear.
    public static func isUnclear(_ name: String) -> Bool {
        // the name's words without digits or punctuation: "IMG_4832" is "img"
        let words = name.lowercased()
            .split(whereSeparator: { !($0.isLetter || $0.isNumber) })
            .map(String.init)
        guard !words.isEmpty else { return true }
        // a word tells you something when no list claims it
        let tells: (String) -> Bool = { word in
            !unclearWords.contains(word) && !toolWords.contains(word)
        }
        // and at least one telling word must be a real word, not noise
        let real: (String) -> Bool = { $0.count >= 3 && !looksRandom($0[...]) }
        return words.filter(tells).first(where: real) == nil
    }

    /// Whether a word reads like keyboard noise.
    static func looksRandom(_ word: Substring) -> Bool {
        let letters = word.filter(\.isLetter).lowercased()
        guard letters.count >= 3 else { return false }
        // no vowel at all, or one unbroken run of consonants: neither gets typed on purpose
        if !letters.contains(where: { "aeiouy".contains($0) }) { return true }
        var run = 0
        for letter in letters {
            run = "aeiouy".contains(letter) ? 0 : run + 1
            if run >= 4 { return true }
        }
        return false
    }
}
