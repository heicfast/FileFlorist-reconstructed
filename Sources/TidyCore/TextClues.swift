import Foundation

// TidyCore/TextClues.swift — dates, amounts and titles read out of a file's words

/// The clues a text carries: when it was written, when it's due, what it's about,
/// and which lines look like titles.
public enum TextClues {

    // MARK: - Months

    /// Month names as they are printed, mapped to their numbers.
    public static let monthNames: [String: Int] = {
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
    public static let dayFirst: Bool = {
        let here = Locale.current.identifier
        let dayFirstPlaces = ["en_GB", "en_AU", "en_IN", "en_NZ", "en_IE", "en_ZA",
                              "de_", "fr_", "es_", "it_", "nl_", "pt_", "sv_", "da_",
                              "fi_", "no_", "ja_", "hi_", "zh_", "ko_", "th_"]
        return dayFirstPlaces.contains { here.hasPrefix($0) }
    }()

    // MARK: - Dates

    /// Every date a text prints, in the order it prints them. When `first` is
    /// set, only the first one is worth the walk.
    public static func dates(in text: String, now: Date, first: Bool) -> [Date] {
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

    /// The first date a text prints, if it prints one at all.
    public static func firstDate(in text: String, now: Date = Date()) -> Date? {
        dates(in: text, now: now, first: true).first
    }

    /// Dates printed the ISO way — 2026-03-12 — with where they were printed.
    public static func isoDates(in text: String) -> [(at: String.Index, date: Date)] {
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
    public static func numericDates(in text: String) -> [(at: String.Index, date: Date)] {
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
    public static func worldDates(in text: String) -> [(at: String.Index, date: Date)] {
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
    public static func reread(_ printed: Substring, _ now: Date, dayFirst: Bool) -> Date {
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
    public static func paperDayFirst(_ matches: [NSTextCheckingResult], in text: String) -> Bool? {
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
    public static func dueDates(in text: String, now: Date) -> [Date] {
        let leads = ["due", "pay by", "paid by", "payable", "expires", "deadline", "by"]
        var found: [Date] = []
        for line in text.split(separator: "\n") {
            let lowered = line.lowercased()
            let leadsIn = leads.contains { lowered.hasPrefix($0) || lowered.contains(" \($0) ") }
            guard leadsIn else { continue }
            if let date = firstDate(in: String(line), now: now) { found.append(date) }
        }
        return found
    }

    // MARK: - Amounts

    /// A money amount read from the way it was printed.
    public static func amount(_ printed: String) -> Double? {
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
    public static func totalAmount(in text: String) -> String? {
        for line in text.split(separator: "\n") {
            let lowered = line.lowercased()
            guard lowered.contains("total") || lowered.contains("amount due") || lowered.contains("balance due") else { continue }
            guard !lowered.contains("subtotal") else { continue }
            guard let spot = line.range(of: "[0-9][0-9.,]*", options: .regularExpression) else { continue }
            let printed = String(line[spot])
            if amount(printed) != nil { return printed }
        }
        return nil
    }

    /// The total printed the world's way, with a comma for its decimal mark.
    public static func worldTotal(in text: String) -> String? {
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
    public static func titleLikeLines(in text: String, limit: Int) -> [String] {
        let titled: (Substring) -> String? = { line in
            let bare = line.trimmingCharacters(in: .whitespaces)
            guard bare.count >= 3, bare.count <= 64,
                  !bare.hasSuffix("."), !bare.hasSuffix(",") else { return nil }
            guard bare.first?.isUppercase == true || bare == bare.uppercased() else { return nil }
            guard bare.split(separator: " ").count <= 8 else { return nil }
            return bare
        }
        return Array(text.split(separator: "\n").compactMap(titled).prefix(max(limit, 0)))
    }

    /// What a message is about, from its first line that says so.
    public static func topic(of text: String) -> String? {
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
    public static func appears(_ word: String, in text: String) -> Bool {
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
