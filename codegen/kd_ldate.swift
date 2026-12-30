import Foundation

// Probe 3 for KnownDocuments: labelledDate(in:labels:) 0x10049cb64 (3788 bytes)
// in several spellings, and four more spellings of the Arabic range check of
// isDue (the original: `sub w8, w0, #0x620; cmp w8, #0x2b; b.hs`; probes 1-2
// all emitted `cmp #42; b.hi`).

enum TextClues {
    @_optimize(none)
    static func dates(in text: String, now: Date, first: Bool) -> [Date] { [now.addingTimeInterval(first ? 1 : 2)] }
}

enum KD3 {
    static let dueWords = ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"]

    /// A: `Calendar.current` at each use, `?? first`, `hits[0]`.
    static func a(_ text: String, labels: [String]) -> Date? {
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }
        for label in labels {
            for line in lines {
                let lowered = line.lowercased().trimmingCharacters(in: .whitespaces)
                guard lowered.hasPrefix(label) else { continue }
                let now = Date.now
                let hits = TextClues.dates(in: line, now: now, first: true)
                guard !hits.isEmpty else { continue }
                let first = hits[0]
                var found: [Date] = []
                for piece in line.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
                    let loweredPiece = piece.lowercased()
                    for word in ["fällig am", "fällig bis", "zahlbar bis", "zahlungsziel", "échéance", "à payer avant le", "à payer avant", "date limite de paiement", "vencimiento", "pagar antes del", "fecha de vencimiento", "scadenza", "da pagare entro il", "da pagare entro", "data di scadenza", "vencimento", "pagar até", "data de vencimento", "vervaldatum", "te betalen voor", "uiterste betaaldatum", "お支払期限", "支払期限", "お支払い期限", "付款期限", "缴费期限", "到期日", "납부기한", "납부 기한", "оплатить до", "срок оплаты", "تاريخ الاستحقاق", "son ödeme tarihi", "son ödeme", "jatuh tempo", "batas pembayaran"] {
                        guard let range = loweredPiece.range(of: word) else { continue }
                        let head = String(loweredPiece[range.upperBound...].prefix(40))
                        let dates = TextClues.dates(in: head, now: now, first: true)
                        if dates.isEmpty { break }
                        for date in dates { found.append(date) }
                    }
                }
                if found.contains(where: { Calendar.current.isDate($0, inSameDayAs: first) }) {
                    return TextClues.dates(in: line, now: now, first: false)
                        .first(where: { date in !found.contains(where: { Calendar.current.isDate($0, inSameDayAs: date) }) }) ?? first
                }
                return first
            }
        }
        return nil
    }

    /// B: one `let calendar = Calendar.current` before the contains.
    static func b(_ text: String, labels: [String]) -> Date? {
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }
        for label in labels {
            for line in lines {
                let lowered = line.lowercased().trimmingCharacters(in: .whitespaces)
                guard lowered.hasPrefix(label) else { continue }
                let now = Date.now
                let hits = TextClues.dates(in: line, now: now, first: true)
                guard !hits.isEmpty else { continue }
                let first = hits[0]
                var found: [Date] = []
                for piece in line.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
                    let loweredPiece = piece.lowercased()
                    for word in ["fällig am", "fällig bis", "zahlbar bis", "zahlungsziel", "échéance", "à payer avant le", "à payer avant", "date limite de paiement", "vencimiento", "pagar antes del", "fecha de vencimiento", "scadenza", "da pagare entro il", "da pagare entro", "data di scadenza", "vencimento", "pagar até", "data de vencimento", "vervaldatum", "te betalen voor", "uiterste betaaldatum", "お支払期限", "支払期限", "お支払い期限", "付款期限", "缴费期限", "到期日", "납부기한", "납부 기한", "оплатить до", "срок оплаты", "تاريخ الاستحقاق", "son ödeme tarihi", "son ödeme", "jatuh tempo", "batas pembayaran"] {
                        guard let range = loweredPiece.range(of: word) else { continue }
                        let head = String(loweredPiece[range.upperBound...].prefix(40))
                        let dates = TextClues.dates(in: head, now: now, first: true)
                        if dates.isEmpty { break }
                        for date in dates { found.append(date) }
                    }
                }
                let calendar = Calendar.current
                if found.contains(where: { calendar.isDate($0, inSameDayAs: first) }) {
                    return TextClues.dates(in: line, now: now, first: false)
                        .first(where: { date in !found.contains(where: { calendar.isDate($0, inSameDayAs: date) }) }) ?? first
                }
                return first
            }
        }
        return nil
    }

    /// C: `range(of: word, options: .caseInsensitive)`.
    static func c(_ text: String, labels: [String]) -> Date? {
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }
        for label in labels {
            for line in lines {
                let lowered = line.lowercased().trimmingCharacters(in: .whitespaces)
                guard lowered.hasPrefix(label) else { continue }
                let now = Date.now
                let hits = TextClues.dates(in: line, now: now, first: true)
                guard !hits.isEmpty else { continue }
                let first = hits[0]
                var found: [Date] = []
                for piece in line.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
                    let loweredPiece = piece.lowercased()
                    for word in ["fällig am", "fällig bis", "zahlbar bis", "zahlungsziel", "échéance", "à payer avant le", "à payer avant", "date limite de paiement", "vencimiento", "pagar antes del", "fecha de vencimiento", "scadenza", "da pagare entro il", "da pagare entro", "data di scadenza", "vencimento", "pagar até", "data de vencimento", "vervaldatum", "te betalen voor", "uiterste betaaldatum", "お支払期限", "支払期限", "お支払い期限", "付款期限", "缴费期限", "到期日", "납부기한", "납부 기한", "оплатить до", "срок оплаты", "تاريخ الاستحقاق", "son ödeme tarihi", "son ödeme", "jatuh tempo", "batas pembayaran"] {
                        guard let range = loweredPiece.range(of: word, options: .caseInsensitive) else { continue }
                        let head = String(loweredPiece[range.upperBound...].prefix(40))
                        let dates = TextClues.dates(in: head, now: now, first: true)
                        if dates.isEmpty { break }
                        for date in dates { found.append(date) }
                    }
                }
                if found.contains(where: { Calendar.current.isDate($0, inSameDayAs: first) }) {
                    return TextClues.dates(in: line, now: now, first: false)
                        .first(where: { date in !found.contains(where: { Calendar.current.isDate($0, inSameDayAs: date) }) }) ?? first
                }
                return first
            }
        }
        return nil
    }

    /// D: `guard let first = hits.first else { continue }`.
    static func d(_ text: String, labels: [String]) -> Date? {
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }
        for label in labels {
            for line in lines {
                let lowered = line.lowercased().trimmingCharacters(in: .whitespaces)
                guard lowered.hasPrefix(label) else { continue }
                let now = Date.now
                let hits = TextClues.dates(in: line, now: now, first: true)
                guard let first = hits.first else { continue }
                var found: [Date] = []
                for piece in line.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
                    let loweredPiece = piece.lowercased()
                    for word in ["fällig am", "fällig bis", "zahlbar bis", "zahlungsziel", "échéance", "à payer avant le", "à payer avant", "date limite de paiement", "vencimiento", "pagar antes del", "fecha de vencimiento", "scadenza", "da pagare entro il", "da pagare entro", "data di scadenza", "vencimento", "pagar até", "data de vencimento", "vervaldatum", "te betalen voor", "uiterste betaaldatum", "お支払期限", "支払期限", "お支払い期限", "付款期限", "缴费期限", "到期日", "납부기한", "납부 기한", "оплатить до", "срок оплаты", "تاريخ الاستحقاق", "son ödeme tarihi", "son ödeme", "jatuh tempo", "batas pembayaran"] {
                        guard let range = loweredPiece.range(of: word) else { continue }
                        let head = String(loweredPiece[range.upperBound...].prefix(40))
                        let dates = TextClues.dates(in: head, now: now, first: true)
                        if dates.isEmpty { break }
                        for date in dates { found.append(date) }
                    }
                }
                if found.contains(where: { Calendar.current.isDate($0, inSameDayAs: first) }) {
                    let again = TextClues.dates(in: line, now: now, first: false)
                    if let other = again.first(where: { date in !found.contains(where: { Calendar.current.isDate($0, inSameDayAs: date) }) }) {
                        return other
                    }
                    return first
                }
                return first
            }
        }
        return nil
    }
}

enum KD4 {
    // The Arabic range check of the predicates, all with the var/+= probe form
    // the binary shows (two String.append calls on one temporary, no String.+).
    // The original: `sub w8, w0, #0x620; cmp w8, #0x2b; b.hs`.
    static func m(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var surrounded = " "
                surrounded += word
                surrounded += " "
                if text.contains(surrounded) { return true }
                if let first = word.unicodeScalars.first, ("\u{0620}"..."\u{064A}").contains(first), !word.hasPrefix("ال") {
                    var probe = " ال"
                    probe += word
                    probe += " "
                    if text.contains(probe) { return true }
                }
            }
        }
        return false
    }

    static func n(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var surrounded = " "
                surrounded += word
                surrounded += " "
                if text.contains(surrounded) { return true }
                if let first = word.unicodeScalars.first, first.value >= 0x620, first.value < 0x64B, !word.hasPrefix("ال") {
                    var probe = " ال"
                    probe += word
                    probe += " "
                    if text.contains(probe) { return true }
                }
            }
        }
        return false
    }

    static func o(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var surrounded = " "
                surrounded += word
                surrounded += " "
                if text.contains(surrounded) { return true }
                if let first = word.unicodeScalars.first, ("\u{0620}"..<"\u{064B}").contains(first), !word.hasPrefix("ال") {
                    var probe = " ال"
                    probe += word
                    probe += " "
                    if text.contains(probe) { return true }
                }
            }
        }
        return false
    }

    static func p(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var surrounded = " "
                surrounded += word
                surrounded += " "
                if text.contains(surrounded) { return true }
                if let first = word.unicodeScalars.first, first.value - 0x620 < 0x2B, !word.hasPrefix("ال") {
                    var probe = " ال"
                    probe += word
                    probe += " "
                    if text.contains(probe) { return true }
                }
            }
        }
        return false
    }
    static func q(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var surrounded = " "
                surrounded += word
                surrounded += " "
                if text.contains(surrounded) { return true }
                if let first = word.unicodeScalars.first, (0x620..<0x64B).contains(first.value), !word.hasPrefix("ال") {
                    var probe = " ال"
                    probe += word
                    probe += " "
                    if text.contains(probe) { return true }
                }
            }
        }
        return false
    }

    static func r(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var surrounded = " "
                surrounded += word
                surrounded += " "
                if text.contains(surrounded) { return true }
                if let first = word.unicodeScalars.first, case 0x620..<0x64B = first.value, !word.hasPrefix("ال") {
                    var probe = " ال"
                    probe += word
                    probe += " "
                    if text.contains(probe) { return true }
                }
            }
        }
        return false
    }
}
