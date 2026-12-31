import Foundation

// TidyCore/TextClues.swift — dates, amounts and titles read out of a file's words

/// The clues a text carries: when it was written, when it's due, what it's about,
/// and which lines look like titles.
enum TextClues {

    // MARK: - Months

    /// Month names as they are printed, mapped to their numbers.
    static let monthNames: [String: Int] = {
        var table: [String: Int] = [:]
        let calendar = Calendar(identifier: .gregorian)
        for (index, name) in calendar.monthSymbols.enumerated() {
            table[name.lowercased()] = index + 1
        }
        for (index, name) in calendar.shortMonthSymbols.enumerated() {
            table[name.lowercased()] = index + 1
        }
        table["sept"] = 9
        return table
    }()

    /// Whether dates around here are written with their day first.
    static let dayFirst: Bool = {
        let here = Locale.current.identifier
        let dayFirstPlaces = ["en_GB", "en_AU", "en_IN", "en_NZ", "en_IE", "en_ZA",
                              "de_", "fr_", "es_", "it_", "nl_", "pt_", "sv_", "da_",
                              "fi_", "no_", "ja_", "hi_", "zh_", "ko_", "th_"]
        return dayFirstPlaces.contains { here.hasPrefix($0) }
    }()

    // MARK: - Dates

    /// Every date a text prints, in the order it prints them. When `first` is
    /// set, only the first one is worth the walk.
    static func dates(in text: String, now: Date, first: Bool) -> [Date] {
        var found: [(at: String.Index, date: Date)] = isoDates(in: text) + worldDates(in: text)
        // The detector reads the dates people write out; the fast scans read the rest.
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        let whole = NSRange(text.startIndex..<text.endIndex, in: text)
        var written: [NSTextCheckingResult] = []
        detector?.enumerateMatches(in: text, options: [], range: whole) { result, _, _ in
            guard let result, let date = result.date,
                  let spot = Range(result.range, in: text) else { return }
            written.append(result)
            found.append((at: spot.lowerBound, date: date))
        }
        // Numeric dates are read again in the order this very page writes them.
        let order = paperDayFirst(written, in: text) ?? dayFirst
        for hit in numericDates(in: text) {
            var end = hit.at
            while end < text.endIndex, "0123456789/ .-".contains(text[end]) {
                end = text.index(after: end)
            }
            found.append((at: hit.at, date: reread(text[hit.at..<end], now, dayFirst: order)))
        }
        // A run of digits glued to more digits is an amount or a phone number,
        // not a date.
        func takeNumeric(before index: String.Index) -> Bool {
            guard index > text.startIndex else { return true }
            return !text[text.index(before: index)].isNumber
        }
        found.removeAll { !takeNumeric(before: $0.at) }
        found.sort { $0.at < $1.at }
        var held: [Date] = []
        var seen = Set<Date>()
        for hit in found where !seen.contains(hit.date) {
            seen.insert(hit.date)
            held.append(hit.date)
        }
        return first ? Array(held.prefix(1)) : held
    }

    /// The first date a text prints, with an eye for due dates. Evidence:
    /// firstDate(in:now:) 0x1005a19fc — dates(in:now:first: true) first and an
    /// empty answer returns nil (0x1005a1f00); found[0] is copied out before
    /// anything else (0x1005a1bd0); the text is split on newlines (the merged
    /// Substring.split(maxSplits:omittingEmptySubsequences:whereSeparator:)
    /// 0x1005a1584 with a Character.isNewline predicate: subscript →
    /// unicodeScalars.first where the scalar is one of 4 ASCII, 2 Unicode or
    /// 0x85), each piece lowercased (0x1005a1ca8) and searched, in order, for
    /// the 36 due-date words of the array at 0x100747f98 (w21 = 0x24 at
    /// 0x1005a1ccc); the first hit ends the word loop: the piece from the
    /// word's lowerBound (PartialRangeFrom subscript 0x1005a1d6c) is cut at
    /// index(startIndex, offsetBy: 40, limitedBy: endIndex) ?? endIndex
    /// (0x1005a1da4-0x1005a1db0), made a String and read with
    /// dates(in:now:first: true), the result appended to found (0x1005a1e78).
    /// Then Calendar.current (0x1005a1f5c): the first date in found on the
    /// same day as now, if any, selects the first of dates(in:now:first: false)
    /// that shares no day with anything in found (0x1005a203c-0x1005a2098),
    /// else that same-day date; with no same-day date the copied first wins.
    static func firstDate(in text: String, now: Date = Date()) -> Date? {
        var found = dates(in: text, now: now, first: true)
        guard let first = found.first else { return nil }
        for piece in text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
            let lowered = piece.lowercased()
            for word in ["fällig am", "fällig bis", "zahlbar bis", "zahlungsziel", "échéance",
                         "à payer avant le", "à payer avant", "date limite de paiement", "vencimiento",
                         "pagar antes del", "fecha de vencimiento", "scadenza", "da pagare entro il",
                         "da pagare entro", "data di scadenza", "vencimento", "pagar até",
                         "data de vencimento", "vervaldatum", "te betalen voor", "uiterste betaaldatum",
                         "お支払期限", "支払期限", "お支払い期限", "付款期限", "缴费期限", "到期日",
                         "납부기한", "납부 기한", "оплатить до", "срок оплаты", "تاريخ الاستحقاق",
                         "son ödeme tarihi", "son ödeme", "jatuh tempo", "batas pembayaran"] {
                guard let spot = lowered.range(of: word) else { continue }
                let rest = lowered[spot.lowerBound...]
                let end = rest.index(rest.startIndex, offsetBy: 40, limitedBy: rest.endIndex) ?? rest.endIndex
                found += dates(in: String(rest[..<end]), now: now, first: true)
                break
            }
        }
        let calendar = Calendar.current
        if let sameDay = found.first(where: { calendar.isDate($0, inSameDayAs: now) }) {
            let all = dates(in: text, now: now, first: false)
            if let other = all.first(where: { date in !found.contains { calendar.isDate($0, inSameDayAs: date) } }) {
                return other
            }
            return sameDay
        }
        return first
    }

    /// Dates printed the ISO way — 2026-03-12 — with where they were printed.
    static func isoDates(in text: String) -> [(at: String.Index, date: Date)] {
        let formatter = ISO8601DateFormatter()
        var found: [(at: String.Index, date: Date)] = []
        var rest = Substring(text)
        while let spot = rest.range(of: "[0-9]{4}-[0-9]{2}-[0-9]{2}", options: .regularExpression) {
            if let date = formatter.date(from: String(rest[spot])) {
                found.append((at: spot.lowerBound, date: date))
            }
            rest = rest[spot.upperBound...]
        }
        return found
    }

    /// Dates printed as numbers — 12/03/2026 — with where they were printed.
    static func numericDates(in text: String) -> [(at: String.Index, date: Date)] {
        var found: [(at: String.Index, date: Date)] = []
        var rest = Substring(text)
        while let spot = rest.range(of: "[0-9]{1,2}[/.][0-9]{1,2}[/.][0-9]{2,4}",
                                    options: .regularExpression) {
            let date = reread(rest[spot], Date(), dayFirst: dayFirst)
            found.append((at: spot.lowerBound, date: date))
            rest = rest[spot.upperBound...]
        }
        return found
    }

    /// Dates printed the world's way — 12 March 2026 — with where they were
    /// printed, earliest place first.
    static func worldDates(in text: String) -> [(at: String.Index, date: Date)] {
        var found: [(at: String.Index, date: Date)] = []
        var rest = Substring(text)
        while let spot = rest.range(of: "[0-9]{1,2}[ .-][A-Za-z]+[ .][0-9]{2,4}",
                                    options: .regularExpression) {
            if let date = readWorld(rest[spot]) {
                found.append((at: spot.lowerBound, date: date))
            }
            rest = rest[spot.upperBound...]
        }
        found.sort { $0.at < $1.at }
        return found
    }

    /// A numeric date read again, with day and month in the order given.
    static func reread(_ printed: Substring, _ now: Date, dayFirst: Bool) -> Date {
        let numbers = printed.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        guard numbers.count >= 2 else { return now }
        // The year comes last when it's there, and from now when it's not.
        var held = numbers
        let year: Int
        if held.count >= 3 {
            let raw = held.removeLast()
            year = raw < 100 ? 2000 + raw : raw
        } else {
            year = Calendar.current.component(.year, from: now)
        }
        let left = held[0]
        let right = held.count > 1 ? held[1] : left
        let day = dayFirst ? left : right
        let month = dayFirst ? right : left
        var parts = DateComponents()
        parts.year = min(max(year, 1900), 2100)
        parts.month = min(max(month, 1), 12)
        parts.day = min(max(day, 1), 31)
        return Calendar.current.date(from: parts) ?? now
    }

    /// Whether this page writes its dates day first, told by comparing what the
    /// detector read with what was printed. Nil when the page doesn't say.
    static func paperDayFirst(_ matches: [NSTextCheckingResult], in text: String) -> Bool? {
        var votes = 0
        for match in matches {
            guard let spot = Range(match.range, in: text), let date = match.date else { continue }
            let printed = text[spot.lowerBound...].prefix { $0.isNumber || $0 == "/" || $0 == "." || $0 == "-" }
            let numbers = printed.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
            guard numbers.count >= 2, numbers[0] <= 31 else { continue }
            let read = Calendar.current.dateComponents([.day, .month], from: date)
            guard let day = read.day, let month = read.month else { continue }
            if numbers[0] == day && numbers[1] == month { votes += 1 }
            else if numbers[0] == month && numbers[1] == day { votes -= 1 }
        }
        return votes == 0 ? nil : votes > 0
    }

    /// Dates a text says something is due by — "pay by 12 March", "due 2026-04-01".
    static func dueDates(in text: String, now: Date) -> [Date] {
        let leads = ["due", "pay by", "paid by", "payable", "expires", "deadline", "by"]
        var found: [Date] = []
        for line in text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
            let lowered = line.lowercased()
            let leadsIn = leads.contains { lowered.hasPrefix($0) || lowered.contains(" \($0) ") }
            guard leadsIn else { continue }
            if let date = firstDate(in: String(line), now: now) { found.append(date) }
        }
        return found
    }

    // MARK: - Amounts

    /// A money amount read from the way it was printed.
    static func amount(_ printed: String) -> Double? {
        // Keep the digits and the separators; the last separator is the decimal.
        let kept = printed.filter { $0.isNumber || $0 == "." || $0 == "," }
        guard kept.contains(where: \.isNumber) else { return nil }
        var digits = kept.replacingOccurrences(of: ",", with: ".")
        if let point = digits.lastIndex(of: ".") {
            let whole = digits[..<point].replacingOccurrences(of: ".", with: "")
            let fraction = digits[digits.index(after: point)...].replacingOccurrences(of: ".", with: "")
            digits = whole + "." + fraction
        }
        return Double(digits)
    }

    /// The total a text prints, as it prints it, for amounts that name a file.
    static func totalAmount(in text: String) -> String? {
        // Evidence: totalAmount 0x1005abb58 — one pattern (0x1006d86b0), options
        // 1 (case-insensitive), over the whole text; group 1 is the answer.
        guard let re = try? NSRegularExpression(
            pattern: #"(?:grand total|total due|amount due|balance due|amount paid|total paid|total)\b[^\n\d$€£₹¥]{0,25}((?:[$€£₹¥]|USD|EUR|GBP|INR)\s?\d[\d,]*(?:\.\d{2})?)(?![\d.,]*\d)"#,
            options: .caseInsensitive) else { return nil }
        guard let match = re.firstMatch(in: text, options: [], range: NSRange(text.startIndex..<text.endIndex, in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    /// The total printed the world's way, with a comma for its decimal mark.
    static func worldTotal(in text: String) -> String? {
        for line in text.split(separator: "\n") {
            let lowered = line.lowercased()
            guard lowered.contains("total") || lowered.contains("gesamt") || lowered.contains("montant") else { continue }
            guard let spot = line.range(of: "[0-9]+[.,][0-9]{2}", options: .regularExpression) else { continue }
            let printed = String(line[spot])
            if printed.contains(",") { return printed }
        }
        return nil
    }

    // MARK: - Lines

    /// Lines that look like titles: short, standing alone, starting tall.
    static func titleLikeLines(in text: String, limit: Int) -> [String] {
        let titled: (Substring) -> String? = { line in
            let bare = line.trimmingCharacters(in: .whitespaces)
            guard bare.count >= 3, bare.count <= 64,
                  !bare.hasSuffix("."), !bare.hasSuffix(",") else { return nil }
            guard bare.first?.isUppercase == true || bare == bare.uppercased() else { return nil }
            guard bare.split(separator: " ").count <= 8 else { return nil }
            return bare
        }
        return Array(text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).compactMap(titled).prefix(max(limit, 0)))
    }

    /// What a message is about, from its first line that says so.
    static func topic(of text: String) -> String? {
        let greetings: Set<String> = ["dear", "hello", "hi", "to", "from", "subject",
                                      "thanks", "thank", "regards", "sincerely"]
        for line in text.split(separator: "\n") {
            let bare = line.split(whereSeparator: { $0.isNewline || $0.isWhitespace }).joined(separator: " ")
            guard bare.count >= 3, bare.count <= 70 else { continue }
            let first = bare.split(whereSeparator: { $0 == ":" || $0.isWhitespace }).first?
                .lowercased().trimmingCharacters(in: .punctuationCharacters) ?? ""
            guard !first.isEmpty, !greetings.contains(first) else { continue }
            return String(bare)
        }
        return nil
    }

    /// Whether a word is printed in a text, as a whole word and not inside another.
    static func appears(_ word: String, in text: String) -> Bool {
        let wanted = word.lowercased()
        guard !wanted.isEmpty else { return false }
        var rest = text.lowercased()[...]
        while let spot = rest.range(of: wanted) {
            let before = spot.lowerBound > rest.startIndex
                ? rest[rest.index(before: spot.lowerBound)] : " "
            let after = spot.upperBound < rest.endIndex
                ? rest[rest.index(after: spot.upperBound)] : " "
            if !before.isLetter && !before.isNumber && !after.isLetter && !after.isNumber {
                return true
            }
            rest = rest[spot.upperBound...]
        }
        return false
    }

    // MARK: - Inside

    /// "12 March 2026", "12th March", "March 2026" — read into a real date.
    static func readWorld(_ printed: Substring) -> Date? {
        let words = printed.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
        guard !words.isEmpty else { return nil }
        var day = 1
        var month = 0
        var year = Calendar.current.component(.year, from: Date())
        var sawMonth = false
        for word in words {
            if let whole = Int(word), whole > 31 {
                year = whole < 100 ? 2000 + whole : whole
                continue
            }
            let bare = word.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "0123456789stndrh"))
            if let number = monthNames[bare] {
                month = number
                sawMonth = true
                continue
            }
            if let leading = Int(word.prefix { $0.isNumber }), leading >= 1, leading <= 31 {
                day = leading
            }
        }
        guard sawMonth, month >= 1, month <= 12 else { return nil }
        var parts = DateComponents()
        parts.year = min(max(year, 1900), 2100)
        parts.month = month
        parts.day = day
        return Calendar.current.date(from: parts)
    }
}
