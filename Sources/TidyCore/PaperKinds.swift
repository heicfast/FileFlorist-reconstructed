import Foundation
import NaturalLanguage
import Synchronization

// TidyCore/PaperKinds.swift — what kind of paper a page is, read by the bundled Natural
// Language classifiers — reconstructed from the binary (session 42). The models are the
// bundle's PaperKinds.mlmodelc, PaperWords.mlmodelc and PaperWorld.mlmodelc (Resources/).

/// What kind of paper a page is, by the bundled label models.
public enum PaperKinds {
    /// A label model held for asking.
    private final class Held {
        let model: NLModel

        init(model: NLModel) { self.model = model }
    }

    /// The page-kind model, the word model and the "world" model. Evidence: the one-time
    /// initialisations 0x10053804c / 0x100538080 / 0x1005380b4 build "PaperKinds",
    /// "PaperWords" (0x10053809c) and "PaperWorld" (0x1005380d0) and store to the slots
    /// 0x100773e60 / 0x100773f38 / 0x100773f20.
    private static let held: Held? = load("PaperKinds")
    private static let wordReader: Held? = load("PaperWords")
    private static let worldReader: Held? = load("PaperWorld")
    private static let lock = NSLock()

    /// Where each model was actually read from, by name.
    static let loadedPaths = Mutex<[String: String]>([:])

    /// The models' fine labels mapped onto the file categories (the static array
    /// 0x1007412a8, 72 pairs in this order; the one-time initialisation 0x100538158
    /// inserts them with the duplicate-key trap `brk #1`, i.e. uniqueKeysWithValues).
    static let fineKinds: [String: FileCategory] = [
        "aadhaar": .idDocument, "archive": .archive, "assignment": .studyMaterial,
        "bank_statement": .bankStatement, "blank_form": .document, "book": .ebook,
        "bus_ticket": .ticket, "cafe_receipt": .receipt, "card_statement": .bankStatement,
        "certificate": .document, "chat_export": .document, "course_handbook": .studyMaterial,
        "donation_receipt": .receipt, "driving_licence": .idDocument,
        "employment_contract": .contract, "event_ticket": .ticket, "exam_result": .studyMaterial,
        "fee_receipt": .receipt, "flight_ticket": .ticket, "food_delivery": .receipt,
        "freelance_invoice": .invoice, "fuel_receipt": .receipt, "gst_invoice": .invoice,
        "guide": .document, "hotel_booking": .ticket, "insurance_policy": .document,
        "investment_statement": .bankStatement, "invitation": .document,
        "job_description": .document, "lecture_notes": .studyMaterial, "letter": .document,
        "list": .document, "loan_statement": .bankStatement, "manual": .document,
        "medical_report": .document, "meeting_notes": .document, "nda": .contract,
        "newsletter": .document, "note": .document, "notice": .document,
        "offer_letter": .contract, "online_order": .receipt, "pan_card": .idDocument,
        "passport": .idDocument, "payment_confirmation": .receipt, "payslip": .document,
        "pharmacy_bill": .receipt, "phone_bill": .invoice, "plan": .document,
        "prescription": .document, "property_tax_bill": .invoice, "quotation": .document,
        "release_notes": .document, "rent_agreement": .contract, "rent_receipt": .receipt,
        "report": .document, "research_paper": .studyMaterial, "resume": .resume,
        "ride_receipt": .receipt, "saas_invoice": .invoice, "service_agreement": .contract,
        "service_invoice": .invoice, "sheet": .spreadsheet, "shop_receipt": .receipt,
        "slides": .presentation, "syllabus": .studyMaterial, "tax_form": .taxDocument,
        "tax_notice": .taxDocument, "train_ticket": .ticket, "utility_bill": .invoice,
        "voter_id": .idDocument, "warranty": .document,
    ]

    /// Whether the page-kind model is there at all.
    /// Evidence: PaperKinds.available.getter 0x1005380e8 — `held` initialised on first use,
    /// non-nil (0x100538100).
    public static var available: Bool { held != nil }

    /// Where the models were read from, one "name: path" line each, sorted.
    /// Evidence: PaperKinds.whereLoaded.getter 0x100537ea4 — the three readers and
    /// `loadedPaths` are initialised first (0x100537ebc-0x100537f04); under the mutex,
    /// `map { $0.key + ": " + $0.value }` (0x100537590), `sorted()` on the lines
    /// (0x100537f50, `<String>` _stableSortImpl), `joined(separator: "\n")` (0x100537fb0).
    public static var whereLoaded: String {
        _ = held
        _ = wordReader
        _ = worldReader
        return loadedPaths.withLock { paths in
            paths.map { $0.key + ": " + $0.value }.sorted().joined(separator: "\n")
        }
    }

    /// A page's kind and the model's confidence in it, or nil without the models.
    /// Evidence: 0x10053a35c (2296 B) — `scores: [FileCategory: Double] = [:]`; every
    /// hypothesis's label through `fineKinds[label] ?? FileCategory(rawValue: label)`
    /// (0x10053a42c / 0x10053a45c; a nil skips, 0x10053a464) adds its probability
    /// (`scores[category, default: 0] += probability`, 0x10053a3e0-0x10053a534); empty → nil
    /// (0x10053ab84); the largest wins, ties decided by the raw value: on equal values the
    /// candidate replaces the best when `_stringCompareWithSmolCheck(candidate.rawValue,
    /// best.rawValue, expecting: 1)` (0x10053ab38) holds — 1 is `.less` (a Linux probe: 0 =
    /// equal, 1 = less), with the bits-equal fast path keeping the best (0x10053aadc) — so
    /// the alphabetically first raw value wins. The two 22-entry jump tables (0x100620e58 /
    /// 0x100620e6e) are the inlined `rawValue` switches.
    public static func kind(of text: String) -> (category: FileCategory, probability: Double)? {
        var scores: [FileCategory: Double] = [:]
        for (label, probability) in hypotheses(text) {
            if let category = fineKinds[label] ?? FileCategory(rawValue: label) {
                scores[category, default: 0] += probability
            }
        }
        guard let best = scores.max(by: { $0.value < $1.value || ($0.value == $1.value && $0.key.rawValue > $1.key.rawValue) }) else {
            return nil
        }
        return (best.key, best.value)
    }

    /// The model's label guesses for a page, most likely first.
    /// Evidence: 0x100539c64 (1784 B) — `words = text.split(whereSeparator:)`, the
    /// closure (merged 0x100537814) calls `Character.isWhitespace` (0x1005378bc); and
    /// `head = String(text.prefix(1500))` (0x5dc, 0x100539cc0); with `worldReader` and an
    /// `otherLanguage(text)` (0x100539d30) for a page of more than 7 words or 60 characters
    /// (0x100539d3c-0x100539d54), `worldReader.model.predictedLabelHypotheses(for: head,
    /// maximumCount: 8)` under `lock` (0x100539d74-0x100539d94); from 8 words with `held`
    /// (0x100539dd8-0x100539e2c), plus `wordReader` when present (0x100539e4c-0x100539e74)
    /// each label's probabilities halved and summed (0x100539f18 / 0x100539fcc, `d8 = 0.5`);
    /// `held` alone without `wordReader` (0x10053a230); the dictionary mapped to tuples
    /// (0x100537358) and sorted by probability descending (0x100537bcc); anything shorter or
    /// without models → [] (0x100539ee8). The locks are `lock.withLock { … }`: the binary
    /// names explicit closures #1-#8 here (#1 the split, #2/#5/#6 `() -> [String: Double]`,
    /// #3/#7 the maps, #4/#8 the sorts) and implicit #1-#3 (the `||` right side, the two
    /// `default: 0`), which a raw-SIL probe of this text reproduces exactly — bare
    /// lock()/unlock() would leave the first map at #2, and `\.isWhitespace` takes no number.
    static func hypotheses(_ text: String) -> [(label: String, probability: Double)] {
        let words = text.split(whereSeparator: { $0.isWhitespace })
        let head = String(text.prefix(1500))
        if let world = worldReader, otherLanguage(text) != nil,
           words.count > 7 || text.count >= 60 {
            let guesses = lock.withLock { world.model.predictedLabelHypotheses(for: head, maximumCount: 8) }
            return guesses.map { (label: $0.key, probability: $0.value) }
                .sorted { $0.probability > $1.probability }
        }
        guard words.count >= 8, let held else { return [] }
        let pages = lock.withLock { held.model.predictedLabelHypotheses(for: head, maximumCount: 8) }
        var scores = pages
        if let word = wordReader {
            let words_ = lock.withLock { word.model.predictedLabelHypotheses(for: head, maximumCount: 8) }
            scores = [:]
            for (label, probability) in pages { scores[label, default: 0] += probability * 0.5 }
            for (label, probability) in words_ { scores[label, default: 0] += probability * 0.5 }
        }
        return scores.map { (label: $0.key, probability: $0.value) }
            .sorted { $0.probability > $1.probability }
    }

    /// The page's language when it is one the English models do not serve — recognised with
    /// at least 0.8 confidence among fourteen languages; the scripts written without
    /// spaces (Japanese, Simplified and Traditional Chinese) qualify at once, the rest
    /// only when at least half of their words carry three letters or more.
    /// Evidence: 0x1005394bc (1960 B) — `NLLanguageRecognizer()` (0x1005394f0),
    /// `processString(String(text.prefix(1500)))` (0x10053957c), the fourteen constants
    /// (GOT 0x100753648…6b8; stored 0x1005395b8-0x100539690) into a Set (0x100539714),
    /// `languageHypotheses(withMaximum: 1).first` (0x100539744), confidence 0.8
    /// (0x3fe999999999999a, 0x100539778) and `Set.contains` (0x1005397a8), else nil
    /// (0x100539790 / 0x100539a4c); the split words (0x1005397f0, isWhitespace) filtered by
    /// `String($0.filter(\.isLetter)).count > 2` (0x1005398a8-0x1005398c4, 0x100539934);
    /// the three direct comparisons against Japanese, Simplified Chinese and Traditional
    /// Chinese (x28/x26/x21 from GOT 0x680/0x6a0/0x6b0, saved at 0x1005397c4 and compared
    /// 0x100539ad4-0x100539c2c) return the language (0x100539afc, x0 = x24); otherwise the
    /// half-way test `words * 0.5 > wordy → nil` (0x100539c34-0x100539c58).
    static func otherLanguage(_ text: String) -> NLLanguage? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(String(text.prefix(1500)))
        let others: Set<NLLanguage> = [.german, .french, .spanish, .italian, .portuguese, .dutch,
                                       .japanese, .simplifiedChinese, .traditionalChinese, .korean,
                                       .russian, .arabic, .turkish, .indonesian]
        guard let (language, probability) = recognizer.languageHypotheses(withMaximum: 1).first,
              probability >= 0.8, others.contains(language) else { return nil }
        let words = text.split(whereSeparator: { $0.isWhitespace })
        let wordy = words.filter { String($0.filter(\.isLetter)).count > 2 }
        guard language == .japanese || language == .simplifiedChinese || language == .traditionalChinese
                || Double(words.count) * 0.5 <= Double(wordy.count) else { return nil }
        return language
    }

    /// The page's fine label when the model knows it: `hypotheses(text).first`, kept when
    /// `fineKinds` has the label (0x100538268: 0x100539c64, the count 0x10053827c, the
    /// `fineKinds` lookup 0x1005382d0, nil otherwise 0x1005382ec).
    public static func fineKind(of text: String) -> (label: String, probability: Double)? {
        guard let (label, probability) = hypotheses(text).first, fineKinds[label] != nil else { return nil }
        return (label, probability)
    }

    /// Reads a model by name: from the bundle, then from "Resources/<name>.mlmodelc" beside
    /// the working directory, then up to six levels above the executable (both
    /// "Resources/<name>.mlmodelc" and "<name>.mlmodelc"), the first file that loads.
    /// Evidence: 0x100538c38 (2180 B) — `Bundle.main.url(forResource:withExtension:)` with
    /// "mlmodelc" (0x100538dfc-0x100538e48); `FileManager.default.currentDirectoryPath`
    /// (0x100538f2c) → `URL(fileURLWithPath:)` → "Resources/" + name + ".mlmodelc"
    /// (0x100538fa4-0x100538fd8); `CommandLine.arguments` element 0 only (0x100539044,
    /// ldp at +0x20 — not a loop) → `resolvingSymlinksInPath().deletingLastPathComponent()`
    /// (0x1005390a4-0x1005390c0), the six passes (w28 = 6, 0x1005390d4-0x1005391f8) each
    /// adding "Resources/<name>.mlmodelc" and "<name>.mlmodelc" under the folder and stepping
    /// up with `deleteLastPathComponent`; `fileExists(atPath:)` (0x100539280), `try?
    /// NLModel(contentsOf:)` (0x100539314, the error released 0x100539320 — a failed
    /// open ends the search with nil, 0x100539324), `loadedPaths[name] = candidate.path`
    /// under the mutex (0x100539390-0x100539400), `Held(model)` (0x10053942c).
    private static func load(_ name: String) -> Held? {
        var candidates: [URL] = []
        if let bundled = Bundle.main.url(forResource: name, withExtension: "mlmodelc") {
            candidates.append(bundled)
        }
        let working = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        candidates.append(working.appendingPathComponent("Resources/\(name).mlmodelc"))
        if let first = CommandLine.arguments.first {
            var folder = URL(fileURLWithPath: first).resolvingSymlinksInPath().deletingLastPathComponent()
            for _ in 0..<6 {
                candidates.append(folder.appendingPathComponent("Resources/\(name).mlmodelc"))
                candidates.append(folder.appendingPathComponent("\(name).mlmodelc"))
                folder.deleteLastPathComponent()
            }
        }
        for candidate in candidates where FileManager.default.fileExists(atPath: candidate.path) {
            guard let model = try? NLModel(contentsOf: candidate) else { return nil }
            loadedPaths.withLock { $0[name] = candidate.path }
            return Held(model: model)
        }
        return nil
    }
}
