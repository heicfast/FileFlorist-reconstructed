import Foundation

// TidyCore/PaperFields.swift — the sender, dates, total and reference a paper prints.
// Evidence: __swift5_fieldmd (five optional fields) + the symbols of(PaperFields) 0x100535cf8,
// summary 0x100536628, reference(in:) 0x100536e14, the derived == 0x1005369c0.

/// What an invoice, bill or receipt says: who sent it, when it was issued and is due,
/// the total and the reference number — each read from the printed code first and
/// from the text otherwise.
struct PaperFields: Equatable {
    var sender: String?
    var issued: Date?
    var due: Date?
    var total: String?
    var reference: String?
    init(sender: String? = nil, issued: Date? = nil, due: Date? = nil, total: String? = nil, reference: String? = nil) {
        self.sender = sender
        self.issued = issued
        self.due = due
        self.total = total
        self.reference = reference
    }

    /// The fields of a page: the sender, total and reference come from the first
    /// printed code that carries each, and from the text when no code does; the
    /// issue date is the first date the text prints, the due date the first date
    /// on a line that says something is due (read from where the due word was
    /// found, for 40 characters on); an issue date on the same day as the due
    /// date is dropped.
    /// Evidence: of 0x100535cf8 (1792 B) — the three `first(where:)` scans over
    /// `codes` (elements of 0x98 bytes at buffer + 0x20): the payee tag at +0x10
    /// (0x100535f58-0x100535f70, the hit's value re-read 0x100535f8c) with
    /// `Letterhead.sender` 0x1004ae0bc as the fallback; `writtenAmount` 0x1003a6fe8
    /// called per code (0x100535ff8) and again on the hit (0x100536070), falling
    /// back to `TextClues.totalAmount(in:)` 0x1005abb58; the reference tag at +0x40
    /// (0x1005360b0-0x1005360c0) with `reference(in: text)` 0x100536e14 (specialized
    /// 0x1005360d4) as the fallback; `TextClues.firstDate(in:now:)` 0x1005a19fc with
    /// `Date.now` (0x100536110-0x100536128) into `issued`; the lines split on
    /// newlines (0x1005a1570, `\.isNewline`), each `lowercased` (0x1005361e8) and
    /// searched with `range(of:options:locale:)` (0x100536260, options 1 =
    /// caseInsensitive, locale nil) for the first of the 36 due words (the loop
    /// 0x100536218-0x100536298), the text from the hit for 40 characters
    /// (`index(_:offsetBy:limitedBy:)` 0x1005362f0 with 0x28, the range 0x100536320),
    /// `TextClues.dates(in:now:first:)` with first = true (0x100536374), the first
    /// date appended (0x1005363a0-0x100536410); `due` = the array's first element
    /// (0x1005364b0-0x1005364d8) or nil (0x1005364e0); `Calendar.current.isDate(
    /// inSameDayAs:)` (0x100536590) and `issued = nil` (0x1005365e0-0x1005365f0).
    static func of(_ content: FileContent) -> PaperFields {
        var fields = PaperFields()
        // The words a line uses to say when something is due (the static array 0x100747f98,
        // 36 strings): eleven languages plus Japanese, Chinese, Korean and Hindi scripts.
        let dueWords = [
            "fällig am", "fällig bis", "zahlbar bis", "zahlungsziel", "échéance",
            "à payer avant le", "à payer avant", "date limite de paiement", "vencimiento",
            "pagar antes del", "fecha de vencimiento", "scadenza", "da pagare entro il",
            "da pagare entro", "data di scadenza", "vencimento", "pagar até",
            "data de vencimento", "vervaldatum", "te betalen voor", "uiterste betaaldatum",
            "お支払期限", "支払期限", "お支払い期限", "付款期限", "缴费期限", "到期日",
            "납부기한", "납부 기한", "оплатить до", "срок оплаты", "تاريخ الاستحقاق",
            "son ödeme tarihi", "son ödeme", "jatuh tempo", "batas pembayaran",
        ]
        let codes = content.codes ?? []
        fields.sender = codes.first { $0.payee != nil }?.payee ?? Letterhead.sender(content)
        fields.total = codes.first { $0.writtenAmount != nil }?.writtenAmount
            ?? TextClues.totalAmount(in: content.text)
        fields.reference = codes.first { $0.reference != nil }?.reference ?? reference(in: content.text)
        fields.issued = TextClues.firstDate(in: content.text, now: .now)
        var dues: [Date] = []
        let now = Date.now
        for line in content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
            let lowered = line.lowercased()
            guard let hit = dueWords.lazy.compactMap({ lowered.range(of: $0, options: .caseInsensitive) }).first else {
                continue
            }
            let piece = String(lowered[hit.lowerBound...].prefix(40))
            if let date = TextClues.dates(in: piece, now: now, first: true).first { dues.append(date) }
        }
        fields.due = dues.first
        if let issued = fields.issued, let due = fields.due,
           Calendar.current.isDate(issued, inSameDayAs: due) {
            fields.issued = nil
        }
        return fields
    }

    /// The fields on one line: "sender … | issued … | due … | total … | reference …",
    /// a dash for each that is missing and the dates as year and month.
    /// Evidence: summary 0x100536628 (916 B) — the interpolation's literal capacity
    /// 0x38 = 56 (46 literal bytes + 2 × 5 interpolations; `grow` 0x100536694), the
    /// literals "sender " (0x1005366b0), " | issued " (0x100536700), " | due "
    /// (0x10053680c), " | total " (0x1005368f4), " | reference " (0x100536954), a nil
    /// field as "-" (0x1005366cc, 0x100536750, 0x100536830, 0x100536918, 0x100536978);
    /// the dates through the class method `ISO8601DateFormatter.string(from:timeZone:
    /// formatOptions:)` (the metatype from GOT 0x100752228 through `objc_opt_self`
    /// 0x100536760, the call 0x1005367ac / 0x100536890) with `TimeZone.current` and
    /// the options 0x113 = withYear | withMonth | withTimeZone | withTimeZoneColonSeparator
    /// (a bare local `let` the interpolation closes over, so it is built once).
    var summary: String {
        let options: ISO8601DateFormatter.Options = [.withYear, .withMonth, .withTimeZone, .withTimeZoneColonSeparator]
        func month(_ date: Date?) -> String {
            date.map {
                ISO8601DateFormatter.string(from: $0, timeZone: .current, formatOptions: options)
            } ?? "-"
        }
        return "sender \(sender ?? "-") | issued \(month(issued)) | due \(month(due)) | total \(total ?? "-") | reference \(reference ?? "-")"
    }

    /// The reference number a text prints: on each of its first 40 lines, after the
    /// first of thirty words that introduce one, the first token of 3 to 25 letters,
    /// digits, slashes, dots, underscores or hyphens within 15 characters.
    /// Evidence: reference(in:) 0x100536e14 (768 B) — the split (0x10053591c) and the
    /// minimum of the count and 0x28 = 40 (0x100536ea0-0x100536ea8), `lowercased`
    /// (0x100536f48), the thirty words at 0x100741058 + 0x20 (0x100536fc8-0x100536fd4,
    /// `cmp x25, #0x1e`), `range(of:options:locale:)` with options 1 (0x100537024),
    /// `distance(from:to:)` and `index(_:offsetBy:)` with 15 (0x100537054-0x100537094),
    /// the range subscript (0x1005370bc), the pattern (32 characters, 0x100536ebc)
    /// with options 0x400 = regularExpression (0x100537158), a hit returned as a
    /// String (0x1005371a0), a miss trying the next word (0x100537180).
    static func reference(in text: String) -> String? {
        // The words that introduce a reference number (the static array 0x100741078,
        // 30 strings) and a token shaped like one (0x1006d6d00: 32 characters).
        let words = [
            "invoice number", "invoice no", "bill number", "bill no", "receipt no", "receipt number",
            "reference", "ref no", "rechnungsnummer", "rechnungsnr", "rechnung nr",
            "numéro de facture", "n° de facture", "facture n°", "número de factura",
            "n.º de factura", "numero fattura", "fattura n", "número da fatura", "factuurnummer",
            "請求書番号", "発票号码", "发票号码", "청구서 번호", "номер счета", "номер счёта",
            "رقم الفاتورة", "fatura no", "nomor faktur", "बिल संख्या",
        ]
        let token = "[A-Za-z0-9][A-Za-z0-9/._-]{2,24}"
        for line in text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).prefix(40) {
            let lowered = line.lowercased()
            for word in words {
                guard let hit = lowered.range(of: word, options: .caseInsensitive) else { continue }
                let end = lowered.index(hit.upperBound, offsetBy: 15)
                let window = lowered[hit.upperBound..<end]
                if let found = window.range(of: token, options: .regularExpression) {
                    return String(window[found])
                }
            }
        }
        return nil
    }
}

#if !canImport(Darwin)
// The Linux Foundation lacks the time-zone colon option the summary asks for (Darwin:
// 1 << 8); the local gate only needs it to exist.
extension ISO8601DateFormatter.Options {
    static var withTimeZoneColonSeparator: ISO8601DateFormatter.Options { .init(rawValue: 1 << 8) }
}
#endif
