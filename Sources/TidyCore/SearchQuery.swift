import Foundation

// TidyCore/SearchQuery.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct SearchQuery: Codable, Equatable, Sendable {
    public var text: String
    public var words: [String]
    public var kinds: Swift.Set<TidyCore.FileCategory>
    public var looseKinds: Swift.Set<TidyCore.FileCategory>
    public var looseWords: [String]
    public var narrowing: [String]
    public var themes: Swift.Set<TidyCore.Theme>
    public var askedKinds: Swift.Set<TidyCore.FileCategory>
    public var wordsCanAnswer: Bool
    public var extensions: Set<String>
    public var dates: Foundation.DateInterval?
    public var understood: [String]

    /// A query with nothing asked. Evidence: QueryReader.read builds one inline at
    /// 0x10058cbcc-0x10058cc30 — empty array and set literals for every field but dates
    /// (left nil) before the trimmed text is stored at offset 0.
    public init() {
        self.text = ""
        self.words = []
        self.kinds = []
        self.looseKinds = []
        self.looseWords = []
        self.narrowing = []
        self.themes = []
        self.askedKinds = []
        self.wordsCanAnswer = false
        self.extensions = []
        self.dates = nil
        self.understood = []
    }

    /// Nothing left to look for. Evidence: isEmpty.getter 0x10058e030 — the
    /// counts of words (self+0x10), kinds (+0x18), looseKinds (+0x20), themes
    /// (+0x38) and extensions (+0x50) are each tested at 0x10058e11c-0x10058e154
    /// (any element → false); then `dates == nil` through Equatable.== on
    /// DateInterval (0x10058e2d4). text, looseWords, narrowing, askedKinds,
    /// wordsCanAnswer and understood take no part.
    public var isEmpty: Bool {
        words.isEmpty && kinds.isEmpty && looseKinds.isEmpty && themes.isEmpty
            && extensions.isEmpty && dates == nil
    }
    init(text: String, words: [String], kinds: Swift.Set<TidyCore.FileCategory>, looseKinds: Swift.Set<TidyCore.FileCategory>, looseWords: [String], narrowing: [String], themes: Swift.Set<TidyCore.Theme>, askedKinds: Swift.Set<TidyCore.FileCategory>, wordsCanAnswer: Bool, extensions: Set<String>, dates: Foundation.DateInterval?, understood: [String]) {
        self.text = text
        self.words = words
        self.kinds = kinds
        self.looseKinds = looseKinds
        self.looseWords = looseWords
        self.narrowing = narrowing
        self.themes = themes
        self.askedKinds = askedKinds
        self.wordsCanAnswer = wordsCanAnswer
        self.extensions = extensions
        self.dates = dates
        self.understood = understood
    }
}

// TidyCore/SearchQuery.swift — reading a phrase into a query.
// Evidence: demangled symbols — static QueryReader.read(_:now:calendar:) 0x10058ca1c
// (5,652 bytes), dates(in:now:calendar:) 0x10058f020 (6,532 bytes), month #1(of:) 0x100591344,
// the statics ignored 0x100776190 / themeWords 0x100776198 / broadThemeWords 0x1007761b0 /
// paperWords 0x1007761a0 / generalPaperWords 0x1007761a8 with their one-time initializers
// 0x1005909a4 / 0x100590e24 (closure #1 0x100590e40) / 0x1005911c4 / 0x100590b24 / 0x100590ca4.

public enum QueryReader {

    /// Words that carry nothing to look for. Evidence: static ignored : Set<String>, the
    /// 70-element static array 0x1007465a0 (static_set.py on initializer 0x1005909a4).
    static let ignored: Set<String> = [
        "a", "an", "the", "my", "me", "i", "of", "in", "on", "at", "for", "from", "to", "with", "and", "or",
        "that", "this", "find", "show", "search", "where", "is", "was", "were", "are", "file", "files", "folder",
        "some", "all", "any", "please", "which", "what", "taken", "made", "got", "sent", "had", "have", "about",
        "it", "its", "one", "ones", "signed", "sign", "paid", "pay", "bought", "buy", "downloaded", "download",
        "saved", "save", "received", "took", "take", "shared", "uploaded", "scanned", "printed", "opened",
        "edited", "wrote", "created", "get", "need", "looking",
    ]

    /// The word lists of every theme. Evidence: closure #1 0x100590e40 — eleven
    /// `add #1 (Theme, [String])` calls, theme raw value in w0 and the words storage in x1
    /// (0x100745e30 people, 0x100745f20 food, 0x100746010 travel, 0x1007460d0 nature,
    /// 0x1007461b0 animals, 0x100746290 style, 0x100746310 spaces, 0x1007463b0 sport,
    /// 0x100746470 music, 0x100746500 work, 0x100746560 text).
    static let themeWords: [String: Theme] = {
        var words: [String: Theme] = [:]
        func add(_ theme: Theme, _ list: [String]) {
            for word in list { words[word] = theme }
        }
        add(.people, ["selfie", "selfies", "portrait", "portraits", "face", "faces", "people", "person", "friends", "family", "group", "headshot", "headshots"])
        add(.food, ["food", "meal", "meals", "dinner", "lunch", "breakfast", "drink", "drinks", "cake", "pizza", "dessert", "restaurant", "cafe"])
        add(.travel, ["travel", "trip", "trips", "vacation", "holiday", "holidays", "beach", "city", "airport", "landmark"])
        add(.nature, ["nature", "flower", "flowers", "sunset", "sunsets", "sunrise", "mountain", "mountains", "tree", "trees", "garden", "landscape"])
        add(.animals, ["pet", "pets", "dog", "dogs", "puppy", "cat", "cats", "kitten", "animal", "animals", "bird", "birds"])
        add(.style, ["outfit", "outfits", "clothes", "dress", "shoes", "fashion"])
        add(.spaces, ["room", "rooms", "interior", "interiors", "kitchen", "bedroom", "house", "home"])
        add(.sport, ["sport", "sports", "gym", "workout", "football", "soccer", "tennis", "cricket", "basketball", "golf"])
        add(.music, ["music", "guitar", "piano", "concert", "instrument", "painting", "art"])
        add(.work, ["desk", "laptop", "office", "whiteboard"])
        add(.text, ["handwriting", "handwritten"])
        return words
    }()

    /// Theme words that name a whole subject rather than one thing to look at.
    /// Evidence: static broadThemeWords : Set<String>, the 39-element static array 0x1007458d0
    /// (initializer 0x1005911c4 — static_set.py prints it under the next symbol's name).
    static let broadThemeWords: Set<String> = [
        "selfie", "selfies", "portrait", "portraits", "face", "faces", "people", "person", "friends", "family",
        "group", "headshot", "headshots", "food", "meal", "meals", "travel", "trip", "trips", "vacation",
        "holiday", "holidays", "nature", "landscape", "pet", "pets", "animal", "animals", "outfit", "outfits",
        "fashion", "interior", "interiors", "sport", "sports", "music", "art", "handwriting", "handwritten",
    ]

    /// Words that name a kind of paper. Evidence: static paperWords : Set<String>, the
    /// 32-element static array 0x100745c10 (initializer 0x100590b24).
    static let paperWords: Set<String> = [
        "receipt", "receipts", "invoice", "invoices", "bill", "bills", "statement", "statements", "tax", "taxes",
        "contract", "contracts", "agreement", "agreements", "lease", "leases", "passport", "passports", "id", "ids",
        "ticket", "tickets", "boarding", "resume", "resumes", "cv", "cvs", "notes", "assignment", "assignments",
        "lecture", "lectures",
    ]

    /// Paper words that could mean any sheet. Evidence: static generalPaperWords : Set<String>,
    /// the 9-element static array 0x100745b60 (initializer 0x100590ca4).
    static let generalPaperWords: Set<String> = [
        "receipt", "receipts", "invoice", "invoices", "bill", "bills", "contract", "contracts", "notes",
    ]

    /// Read a phrase into a query: its words lowered and cleaned, a date range, themes,
    /// kinds, extensions, and the words that carry meaning.
    /// Evidence: read 0x10058ca1c —
    /// - the trimmed text (whitespacesAndNewlines) is the query's text (0x10058cb70);
    ///   lowercased with "’" as "'" (0x10058cc48-0x10058cc9c), split on closure #1
    ///   (0x10058c608: String($0) holds no letter or number and is not "'" or "."),
    ///   each piece trimmed of ".'" (CharacterSet(charactersIn:) 0x10058cd28) and the
    ///   empty ones dropped (0x10058cdc0-0x10058ced0);
    /// - dates(in:now:calendar:) 0x10058cef8: the interval becomes dates (0x10058cf74),
    ///   understood starts as [its name] (0x10058cff4-0x10058d034) and its words leave
    ///   the list (0x10058d060-0x10058d16c);
    /// - per word (0x10058d210): ignored drops it (0x10058d22c); themeWords inserts the
    ///   theme (0x10058d314) and a broadThemeWords member sets a flag (0x10058d1d0) while
    ///   any other stays a word (0x10058d3c8); RuleReader.kindWords (0x10058d3f8) with
    ///   paperWords goes to looseKinds (formUnion 0x10058d470), looseWords (0x10058d480)
    ///   and, unless generalPaperWords (0x10058d4d8), narrowing (0x10058d4f0); otherwise
    ///   kinds (formUnion 0x10058d674); a leading "." is dropped (0x10058d53c-0x10058d590)
    ///   and RuleReader.extensionWords (0x10058d5d0) turns the word into an extension
    ///   (insert 0x10058d60c), else the word stays (0x10058d620);
    /// - askedKinds = kinds.union(looseKinds) (0x10058d7f0-0x10058d82c); with a theme and
    ///   no kind, kinds = [.photo, .graphic, .video] (static array 0x100745810, 0x10058d890),
    ///   with a theme and kinds outside pictures the theme goes (isDisjoint 0x10058d84c);
    /// - wordsCanAnswer = !broad && !themes.isEmpty && looseKinds.isEmpty (0x10058d8b8-0x10058d8f8);
    /// - understood gets, at index 0, the themes' search names sorted and joined by " or "
    ///   when a theme is asked and (loose words were asked or every word is a theme word,
    ///   0x10058d8fc-0x10058da18, map 0x10058d918, joined 0x10058d998), otherwise the
    ///   asked kinds' labels (a set holding receipt and invoice loses invoice, one holding
    ///   photo loses graphic: isSuperset 0x10058dbf0, contains 0x10058dc28, subtracting
    ///   0x10058dc4c) sorted and joined by " or " (0x10058dcf8), inserted 0x10058dd28;
    /// - the extensions, sorted, each "." + ext + " files", joined by " or ", are appended
    ///   (0x10058dd2c-0x10058df14).
    public static func read(_ text: String, now: Date, calendar: Calendar) -> SearchQuery {
        var query = SearchQuery()
        query.text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lowered = query.text.lowercased().replacingOccurrences(of: "’", with: "'")
        var words = lowered
            .split(omittingEmptySubsequences: true, whereSeparator: {
                let piece = String($0)
                return !piece.contains(where: { $0.isLetter || $0.isNumber }) && !"'.".contains($0)
            })
            .map { String($0).trimmingCharacters(in: CharacterSet(charactersIn: ".'")) }
            .filter { !$0.isEmpty }
        if let found = dates(in: words, now: now, calendar: calendar) {
            query.dates = found.0
            query.understood = [found.1]
            words = words.filter { !found.2.contains($0) }
        }
        var broad = false
        for word in words {
            if ignored.contains(word) { continue }
            if let theme = themeWords[word] {
                query.themes.insert(theme)
                if broadThemeWords.contains(word) {
                    broad = true
                } else {
                    query.words.append(word)
                }
                continue
            }
            if let kinds = RuleReader.kindWords[word] {
                if paperWords.contains(word) {
                    query.looseKinds.formUnion(kinds)
                    query.looseWords.append(word)
                    if !generalPaperWords.contains(word) { query.narrowing.append(word) }
                } else {
                    query.kinds.formUnion(kinds)
                }
                continue
            }
            let plain = word.hasPrefix(".") ? String(word.dropFirst()) : word
            if let known = RuleReader.extensionWords[plain] {
                query.extensions.insert(known)
                continue
            }
            query.words.append(word)
        }
        let pictures: Set<FileCategory> = [.photo, .graphic, .video]
        query.askedKinds = query.kinds.union(query.looseKinds)
        if !query.themes.isEmpty {
            if query.askedKinds.isEmpty {
                query.kinds = pictures
            } else if pictures.isDisjoint(with: query.askedKinds) {
                query.themes = []
            }
        }
        query.wordsCanAnswer = !broad && !query.themes.isEmpty && query.looseKinds.isEmpty
        if !query.themes.isEmpty,
           !query.looseKinds.isEmpty || query.words.allSatisfy({ themeWords[$0] != nil }) {
            query.understood.insert(query.themes.map(\.searchName).sorted().joined(separator: " or "), at: 0)
        } else if !query.askedKinds.isEmpty {
            let named = query.askedKinds.isSuperset(of: [.receipt, .invoice])
                ? query.askedKinds.subtracting([.invoice]) : query.askedKinds
            let shown = named.subtracting(named.contains(.photo) ? [.graphic] : [])
            query.understood.insert(shown.map(\.label).sorted().joined(separator: " or "), at: 0)
        }
        if !query.extensions.isEmpty {
            query.understood.append(query.extensions.sorted().map { "." + $0 + " files" }.joined(separator: " or "))
        }
        return query
    }

    /// The month a word names, counting from zero; nil for none.
    /// Evidence: month #1(of:) 0x100591344 — the twelve names (static array 0x100746a20)
    /// are compared for equality (0x100591370-0x1005913a4), then, for a word of three or
    /// more letters, word.hasPrefix(name) (0x1005913c4-0x1005913e4); the index is
    /// returned with tag 0 (0x1005913ec), nil after the loops.
    static func month(of word: String) -> Int? {
        let names = ["january", "february", "march", "april", "may", "june", "july", "august",
                     "september", "october", "november", "december"]
        for (index, name) in names.enumerated() where name == word {
            return index
        }
        if word.count >= 3 {
            for (index, name) in names.enumerated() where word.hasPrefix(name) {
                return index
            }
        }
        return nil
    }

    /// The date range a query names, with the words that named it.
    /// Evidence: dates 0x10058f020 —
    /// - text = words.joined(separator: " ") (0x10058f58c); eight (name, offset,
    ///   component) rows built at 0x10058f600-0x10058f9b8: today 0 day, yesterday -1 day,
    ///   this week 0 weekOfYear, last week -1 weekOfYear, this month 0 month, last month
    ///   -1 month, this year 0 year, last year -1 year; a row whose name text.contains
    ///   (0x10058fa6c) gives calendar.date(byAdding: component, value: offset, to: now,
    ///   wrappingComponents: false) (0x10058faa8) and calendar.dateInterval(of: component,
    ///   for:) (0x10058fb3c), answered with the name and Set(name.split(" ")) (0x10058ff0c-
    ///   0x10058ffdc); a failed row continues;
    /// - a word of four letters starting "19" or "20" (0x10058fc60-0x10058fc98) that
    ///   Int(_:) takes is the year (0x10058fca4), the first such;
    /// - the first word month(of:) takes is the month (0x10058fcf8, found 0x10058fec4);
    /// - with a month and no year word: calendar.dateComponents([.year], from: now)
    ///   (0x1005901e4) with month = index + 1, day = 1 (setters 0x100590200/0x10059020c),
    ///   the year only when one was found (0x100590234); calendar.date(from:)
    ///   (0x100590250); a start still ahead of now with no year asked moves back a year
    ///   (Date.< 0x100590544, date(byAdding: .year, value: -1) 0x100590594); the month's
    ///   interval (0x100590674) is answered with date.formatted(.dateTime.month(.wide)
    ///   .year(.defaultDigits)) (0x100590844-0x100590930) and Set([month word] + the
    ///   year's description when asked, 0x100590784-0x100590804);
    /// - with a year and no month: DateComponents(year: year, month: 1) (0x10058fe48),
    ///   calendar.date(from:) (0x10058fe68) and the year's interval (0x1005900b0), answered
    ///   with "\(year)" and Set(["\(year)"]) (0x10059037c-0x1005903d0);
    /// - nothing found answers nil (0x1005902c0, 0x1005904d4).
    static func dates(in words: [String], now: Date, calendar: Calendar) -> (DateInterval, String, Set<String>)? {
        let text = words.joined(separator: " ")
        let ranges: [(name: String, offset: Int, component: Calendar.Component)] = [
            ("today", 0, .day), ("yesterday", -1, .day),
            ("this week", 0, .weekOfYear), ("last week", -1, .weekOfYear),
            ("this month", 0, .month), ("last month", -1, .month),
            ("this year", 0, .year), ("last year", -1, .year),
        ]
        for range in ranges where text.contains(range.name) {
            if let start = calendar.date(byAdding: range.component, value: range.offset, to: now),
               let interval = calendar.dateInterval(of: range.component, for: start) {
                return (interval, range.name, Set(range.name.split(separator: " ").map(String.init)))
            }
        }
        var year: Int?
        for word in words where word.count == 4 && (word.hasPrefix("19") || word.hasPrefix("20")) {
            if let parsed = Int(word) {
                year = parsed
                break
            }
        }
        var monthIndex: Int?
        var monthWord: String?
        for word in words {
            if let found = month(of: word) {
                monthIndex = found
                monthWord = word
                break
            }
        }
        if let monthIndex {
            var parts = calendar.dateComponents([.year], from: now)
            parts.month = monthIndex + 1
            parts.day = 1
            if let year { parts.year = year }
            guard let made = calendar.date(from: parts) else { return nil }
            var start = made
            if year == nil, now < start {
                start = calendar.date(byAdding: .year, value: -1, to: start) ?? start
            }
            guard let interval = calendar.dateInterval(of: .month, for: start) else { return nil }
            let named = start.formatted(.dateTime.month(.wide).year(.defaultDigits))
            var used: Set<String> = [monthWord ?? ""]
            if let year { used.insert("\(year)") }
            return (interval, named, used)
        }
        if let year {
            guard let start = calendar.date(from: DateComponents(year: year, month: 1)),
                  let interval = calendar.dateInterval(of: .year, for: start) else { return nil }
            return (interval, "\(year)", ["\(year)"])
        }
        return nil
    }
}
