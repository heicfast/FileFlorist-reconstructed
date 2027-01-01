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
    /// Evidence: dates(in:now:first:) 0x1005a2268 — a ClosedRange precondition
    /// (<= 0x1005a2544, trap 0x1005a33f8) over
    /// `Date(timeIntervalSince1970: 631_152_000)...now.addingTimeInterval(34_560_000)`
    /// (the two doubles 0x41c2cf4ec0000000 / 0x41807ac000000000 at 0x1005a24e8,
    /// the addingTimeInterval receiver is the `now` pointer x20); NSDataDetector
    /// through initWithTypes:error: with type 8 (0x1005a24c4); the three passes
    /// numericDates 0x1005a25ec, isoDates 0x1005a2784, worldDates 0x1005a28f8
    /// appended in that order; sort(by:) 0x1005a2aac comparing places; a pass
    /// that marks each hit with a birth flag (the 18 characters before the
    /// place, lowercased, contain one of the 19 birth words at 0x1007481f8 —
    /// dob, birth, born, जन्म, geboren, geb., né le, née le, nacimiento,
    /// nascita, nascimento, geboorte, 生年月日, 出生, 생년월일, doğum, lahir,
    /// الميلاد — and the date lies in the window); the numeric pattern again
    /// with paperDayFirst 0x1005a7984 and reread 0x1005a4b34; the detector's
    /// matches (closure #6 0x1005a3b70: takeNumeric(before:) first, a date
    /// already in the list is skipped through Equatable.== 0x1005a4014, and a
    /// date outside the window is dropped at 0x1005a40f8/0x1005a412c); then
    /// `first` keeps one (ArraySlice copy 0x1005a3280).
    static func dates(in text: String, now: Date, first: Bool) -> [Date] {
        let window = Date(timeIntervalSince1970: 631_152_000)...now.addingTimeInterval(34_560_000)
        var found = numericDates(in: text) + isoDates(in: text) + worldDates(in: text)
        found.sort { $0.at < $1.at }
        // The detector reads the dates people write out; the fast scans read the rest.
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        let whole = NSRange(text.startIndex..<text.endIndex, in: text)
        var written: [NSTextCheckingResult] = []
        detector?.enumerateMatches(in: text, options: [], range: whole) { result, _, _ in
            guard let result, let date = result.date,
                  let spot = Range(result.range, in: text) else { return }
            written.append(result)
            guard window.contains(date) else { return }
            if found.contains(where: { $0.date == date }) { return }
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
        return first ? Array(found.prefix(1).map(\.date)) : found.map(\.date)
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

    /// Dates printed the ISO way — 2026-03-12, 2026.03.12, 2026-03-12 — with
    /// where they were printed.
    /// Evidence: isoDates(in:) 0x1005a8934 — one NSRegularExpression (0x1005a8c04,
    /// `try?`, a failed compile skips the pass 0x1005a8c3c), Calendar(identifier:)
    /// 0x1005a8c98 with timeZone = TimeZone.current (0x1005a8cb0/0x1005a8cb8),
    /// matchesInString:options:range: 0x1005a8d…, per match range(at: 1/2/3) →
    /// number(_) 0x1005a5580 (year, month, day), month 1…12 / day 1…31
    /// (cmp #0/#0xd/#0x20 at 0x1005a8f5c–0x1005a8f84), DateComponents 0x1005a9050,
    /// date(from:) 0x1005a9070, and the rebuilt day must equal the printed day
    /// (Calendar.component 0x1005a9144, b.ne → skip 0x1005a923c).
    static func isoDates(in text: String) -> [(at: String.Index, date: Date)] {
        var found: [(at: String.Index, date: Date)] = []
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        guard let regex = try? NSRegularExpression(
            pattern: #"(?<![\d/.-])((?:19|20)\d{2})[/.-](\d{1,2})[/.-](\d{1,2})(?![\d/.-])"#) else { return found }
        let whole = NSRange(text.startIndex..<text.endIndex, in: text)
        for match in regex.matches(in: text, options: [], range: whole) {
            guard let range = Range(match.range(at: 0), in: text),
                  let year = group(1, of: match, in: text),
                  let month = group(2, of: match, in: text),
                  let day = group(3, of: match, in: text),
                  month >= 1, month <= 12, day >= 1, day <= 31 else { continue }
            let parts = DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: year, month: month, day: day)
            guard let date = calendar.date(from: parts), calendar.component(.day, from: date) == day else { continue }
            found.append((at: range.lowerBound, date: date))
        }
        return found
    }

    /// Dates printed as numbers — 12/03/2026 — with where they were printed.
    /// Evidence: numericDates(in:) 0x1005a7f44 — the pattern at 0x1006d8b00
    /// (`(?<![\d/.-])(\d{1,2})[/.-](\d{1,2})[/.-]((?:19|20)\d{2})(?![\d/.-])`),
    /// gregorian calendar in the current zone, number(_) for the three groups
    /// (0x1005a8474/0x1005a84ec/0x1005a8544); the first number above 12 is the
    /// day and the second the month (cmp #0xc at 0x1005a856c), otherwise when the
    /// second is above 12 it is the day (cmp #0xd at 0x1005a85ac), otherwise the
    /// dayFirst flag picks (tst/csel 0x1005a85d8); month 1…12, day 1…31
    /// (0x1005a85e4–0x1005a8600); DateComponents 0x1005a86c4 and date(from:)
    /// 0x1005a86e0, no rebuilt-day check.
    static func numericDates(in text: String) -> [(at: String.Index, date: Date)] {
        var found: [(at: String.Index, date: Date)] = []
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        guard let regex = try? NSRegularExpression(
            pattern: #"(?<![\d/.-])(\d{1,2})[/.-](\d{1,2})[/.-]((?:19|20)\d{2})(?![\d/.-])"#) else { return found }
        let whole = NSRange(text.startIndex..<text.endIndex, in: text)
        for match in regex.matches(in: text, options: [], range: whole) {
            guard let range = Range(match.range(at: 0), in: text),
                  let first = group(1, of: match, in: text),
                  let second = group(2, of: match, in: text),
                  let year = group(3, of: match, in: text) else { continue }
            let day: Int
            let month: Int
            if first > 12 {
                day = first
                month = second
            } else if second > 12 {
                day = second
                month = first
            } else if dayFirst {
                day = first
                month = second
            } else {
                day = second
                month = first
            }
            guard month >= 1, month <= 12, day >= 1, day <= 31 else { continue }
            let parts = DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: year, month: month, day: day)
            guard let date = calendar.date(from: parts) else { continue }
            found.append((at: range.lowerBound, date: date))
        }
        return found
    }

    /// The digits a capture group prints, read as a whole number.
    /// Evidence: TextClues.number(_: Substring) -> Int? 0x1005a5580 — every
    /// character's wholeNumberValue (Character.wholeNumberValue
    /// $sSJ16wholeNumberValueSiSgvg at 0x1005a5604, the substring walked with
    /// subscript + index(after:) at 0x1005a55d4/0x1005a55f4), kept only while
    /// it is a single digit (unsigned compare with 10 at 0x1005a5628) and
    /// multiplied in (×10 per digit, the overflow checks at 0x1005a5634).
    static func number(_ printed: Substring) -> Int? {
        var value = 0
        for letter in printed {
            guard let digit = letter.wholeNumberValue, (0...9).contains(digit) else { return nil }
            value = value * 10 + digit
        }
        return value
    }

    /// A capture group's digits, when the group matched.
    private static func group(_ index: Int, of match: NSTextCheckingResult, in text: String) -> Int? {
        guard let range = Range(match.range(at: index), in: text) else { return nil }
        return number(text[range])
    }

    /// Dates printed the world's way — 12 March 2026, 12. März 2026, 2026年3月12日,
    /// 2026. 3. 12. — with where they were printed, earliest place first.
    /// Evidence: worldDates(in:) 0x1005a932c — three patterns in this order:
    ///   • 0x1006d8c90 `(?<![\p{L}\d])(\d{1,2})(?:\.|er|º|°)?\s*(?:de\s+)?([\p{L}\p{M}]{3,})\.?,?\s+(?:de\s+|del\s+)?((?:19|20)\d{2})(?!\d)`
    ///     — group 2 lowercased → monthNames (0x1005a9940/0x1005a997c, the
    ///     lazy table 0x1005a5684), group 3 the year, group 1 the day;
    ///   • 0x1006d8d10 `((?:19|20)\d{2})\s*[年년]\s*(\d{1,2})\s*[月월]\s*(\d{1,2})\s*[日일]`
    ///     — year, month, day;
    ///   • 0x1006d8d60 `(?<![\d.])((?:19|20)\d{2})\.\s?(\d{1,2})\.\s?(\d{1,2})\.?(?![\d])`
    ///     — year, month, day.
    /// Every match: month 1…12 and day 1…31, DateComponents in a gregorian
    /// calendar set to the current zone (0x1005a96dc/0x1005a9704), date(from:),
    /// and the rebuilt day must equal the printed day (Calendar.component
    /// 0x1005a9c74, b.ne → drop 0x1005a9d54); the list is sorted by place
    /// (sort(by:) 0x1005aa464, closure #1 of worldDates).
    static func worldDates(in text: String) -> [(at: String.Index, date: Date)] {
        var found: [(at: String.Index, date: Date)] = []
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let patterns = [
            #"(?<![\p{L}\d])(\d{1,2})(?:\.|er|º|°)?\s*(?:de\s+)?([\p{L}\p{M}]{3,})\.?,?\s+(?:de\s+|del\s+)?((?:19|20)\d{2})(?!\d)"#,
            #"((?:19|20)\d{2})\s*[年년]\s*(\d{1,2})\s*[月월]\s*(\d{1,2})\s*[日일]"#,
            #"(?<![\d.])((?:19|20)\d{2})\.\s?(\d{1,2})\.\s?(\d{1,2})\.?(?![\d])"#,
        ]
        for (index, pattern) in patterns.enumerated() {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let whole = NSRange(text.startIndex..<text.endIndex, in: text)
            for match in regex.matches(in: text, options: [], range: whole) {
                guard let range = Range(match.range(at: 0), in: text),
                      let year = group(index == 0 ? 3 : 1, of: match, in: text) else { continue }
                let month: Int
                let day: Int
                if index == 0 {
                    guard let monthRange = Range(match.range(at: 2), in: text),
                          let named = monthNames[text[monthRange].lowercased()],
                          let printedDay = group(1, of: match, in: text) else { continue }
                    month = named
                    day = printedDay
                } else {
                    guard let printedMonth = group(2, of: match, in: text),
                          let printedDay = group(3, of: match, in: text) else { continue }
                    month = printedMonth
                    day = printedDay
                }
                guard month >= 1, month <= 12, day >= 1, day <= 31 else { continue }
                let parts = DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: year, month: month, day: day)
                guard let date = calendar.date(from: parts), calendar.component(.day, from: date) == day else { continue }
                found.append((at: range.lowerBound, date: date))
            }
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

    /// Lines that look like titles: short, mostly letters, saying no date.
    /// Evidence: titleLikeLines(in:limit:) closure #1 0x1005a59a4 —
    /// trimmingCharacters(in: .whitespaces.union(.punctuationCharacters))
    /// (CharacterSet.whitespaces 0x1005a5a90, punctuationCharacters
    /// 0x1005a5a98, union 0x1005a5aa4, the trim 0x1005a5ae0), so "# Ideas"
    /// is "Ideas" — one word, not a title — and "- sort the downloads
    /// folder" is "sort the downloads folder"; a trailing
    /// `\s+[-–—|]\s+[^-–—|]*\d[^-–—|]*$` of six or more characters is cut off
    /// (range(of:) 0x1005a5b84, distance 0x1005a5bd0, cmp #6) and a date
    /// `(19|20)\d\d|\d{1,2}[/.]\d{1,2}[/.]\d{2,4}|jan|feb|…|dec` (options 0x401 =
    /// regularExpression | caseInsensitive, 0x1005a5c60) cuts the line at its
    /// start; then 2…10 words (split on " " 0x1005a5cec, cmp #8 after -2),
    /// 6…70 characters (cmp #0x40 after -6), letters/characters > 0.7
    /// (fdiv 0x1005a5dec, 0x3fe6666666666666), and the lowercased line holds
    /// no "http", "www", "@" and starts with neither "page " nor "dear ".
    static func titleLikeLines(in text: String, limit: Int) -> [String] {
        let titled: (Substring) -> String? = { line in
            var bare = line.trimmingCharacters(in: .whitespaces.union(.punctuationCharacters))
            if let suffix = bare.range(of: #"\s+[-–—|]\s+[^-–—|]*\d[^-–—|]*$"#, options: .regularExpression),
               bare.distance(from: suffix.lowerBound, to: suffix.upperBound) >= 6 {
                bare = String(bare[..<suffix.lowerBound])
            }
            if let date = bare.range(of: #"(19|20)\d\d|\d{1,2}[/.]\d{1,2}[/.]\d{2,4}|jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec"#,
                                     options: [.regularExpression, .caseInsensitive]) {
                bare = String(bare[..<date.lowerBound])
            }
            let words = bare.split(separator: " ", maxSplits: Int.max, omittingEmptySubsequences: true)
            guard words.count >= 2, words.count <= 10 else { return nil }
            guard bare.count >= 6, bare.count <= 70 else { return nil }
            let letters = bare.filter(\.isLetter).count
            guard Double(letters) / Double(bare.count) > 0.7 else { return nil }
            let lowered = bare.lowercased()
            guard !lowered.contains("http"), !lowered.contains("www"), !lowered.contains("@") else { return nil }
            guard !lowered.hasPrefix("page "), !lowered.hasPrefix("dear ") else { return nil }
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
