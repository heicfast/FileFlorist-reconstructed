import Foundation
import PDFKit

// TidyCore/Cleanup.swift — what Clean Up offers: files you no longer need.
// Evidence: __swift5_fieldmd + demangled symbols (CleanupItem url/reason/size,
// id, explanation; nested Reason installed/untouched/alike/large); the statics'
// getters 0x100383728 ("Old files": small string "Old file"+s, count 9),
// 0x100383750 (90), 0x100383764 (500_000_000), 0x100384b88 (50_000) and the
// one-time init 0x100384a04 ([URL(fileURLWithPath: "/Applications")] +
// FileManager.default.urls(for: .applicationDirectory, in: .userDomainMask)[0]
// — the index-0 trap is the `cbz` before the brk); suggestions 0x1003837b0,
// files 0x100384648 (+ nested walk 0x100384b90), installedApps 0x10039ebc8,
// installedApp 0x10039eea8, squeezed 0x10039eb08.

/// One file Clean Up suggests setting aside.
public struct CleanupItem: Equatable, Hashable, Identifiable, Sendable {
    public let url: URL
    public let reason: Reason
    public let size: Int64

    public init(url: URL, reason: Reason, size: Int64) {
        self.url = url
        self.reason = reason
        self.size = size
    }

    public var id: URL { url }

    /// Why this file is in the list, as the Clean Up pane says it. Evidence:
    /// explanation.getter 0x1003830a4 (608 B) — the Reason tag byte at +0x10 of
    /// the reason field (field offset [meta+0x14]); .installed interpolates the
    /// app before " is already installed" (grow 23, append 0x100383128);
    /// .untouched compares the days with 365 (0x16d, 0x1003831a4) — 365 or more
    /// is "Not opened in over a year", otherwise "Not opened in " + the days
    /// divided by 30 (smulh 0x8888888888888888, asr #4) + " months";
    /// .alike is "Nearly the same as “" + the better shot + "”, which is the
    /// better shot" (22 + 29 characters); .large is "Takes up " +
    /// ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    /// (stringFromByteCount:countStyle: with countStyle 0, 0x100383208).
    public var explanation: String {
        switch reason {
        case .installed(let app): "\(app) is already installed"
        case .untouched(let days): days >= 365 ? "Not opened in over a year" : "Not opened in \(days / 30) months"
        case .alike(let best): "Nearly the same as “\(best)”, which is the better shot"
        case .large: "Takes up \(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))"
        }
    }

    /// Why a file is being suggested.
    public enum Reason: Hashable, Sendable {
        case installed(app: String)
        case untouched(days: Int)
        case alike(best: String)
        case large
    }
}

/// The Clean Up engine: walks the chosen folders for installers, very large
/// files and files nobody has opened in a long while.
public enum Cleanup {
    /// Where "Set Aside" puts things, inside the folder that held them.
    public static let folderName = "Old files"
    /// A file nobody has touched for this many days counts as left alone.
    public static let untouchedDays = 90
    /// This many bytes makes a file "very large".
    public static let largeBytes: Int64 = 500_000_000
    /// The walk stops collecting after this many files.
    public static let mostFiles = 50_000

    /// /Applications and the user's own Applications folder.
    public static let defaultApplicationFolders: [URL] = [
        URL(fileURLWithPath: "/Applications"),
        FileManager.default.urls(for: .applicationDirectory, in: .userDomainMask)[0],
    ]

    /// Disk images and installers (by extension) whose app is already here.
    static let installerExtensions = ["dmg", "pkg", "mpkg"]

    /// Path components that name an architecture or a wrapper, not an app.
    static let noiseComponents = ["macos", "mac", "osx", "universal", "arm", "intel", "x64", "setup", "installer", "latest"]

    /// What could go, biggest first; equal sizes keep installers before
    /// large files, then the long-untouched, then near copies.
    public static func suggestions(in folders: [URL], applications: [URL], now: Date) -> [CleanupItem] {
        let installed = installedApps(in: applications)
        var items: [CleanupItem] = []
        var seen = Set<URL>()
        for url in files(in: folders) {
            guard seen.insert(url).inserted else { continue }
            guard let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey, .contentAccessDateKey, .addedToDirectoryDateKey]) else { continue }
            let size = Int64(values.fileSize ?? 0)
            let ext = url.pathExtension.lowercased()
            if installerExtensions.contains(ext), let app = installedApp(for: url, among: installed) {
                items.append(CleanupItem(url: url, reason: .installed(app: app), size: size))
                continue
            }
            if size >= largeBytes, !FileSafety.isPlaceholder(url) {
                items.append(CleanupItem(url: url, reason: .large, size: size))
                continue
            }
            let touched = [values.contentModificationDate, values.contentAccessDate, values.addedToDirectoryDate].compactMap { $0 }.max()
            if let touched, let days = Calendar.current.dateComponents([.day], from: touched, to: now).day, days >= untouchedDays {
                items.append(CleanupItem(url: url, reason: .untouched(days: days), size: size))
            }
        }
        items.sort { a, b in
            a.size == b.size ? rank(a.reason) < rank(b.reason) : a.size > b.size
        }
        return items
    }

    /// Installer before large, before long-untouched, before near copy.
    static func rank(_ reason: CleanupItem.Reason) -> Int {
        switch reason {
        case .installed: 0
        case .large: 1
        case .untouched: 2
        case .alike: 3
        }
    }

    /// Every file under the chosen folders, two levels deep at most, skipping
    /// dotfiles, Finder-hidden items, code projects, packages and our own
    /// "Old files" folders. A package (an app, a bundle) counts as one file.
    public static func files(in folders: [URL]) -> [URL] {
        var found: [URL] = []
        for folder in folders where !FileSafety.isProject(folder) {
            walk(folder, depth: 0)
        }
        return found

        func walk(_ url: URL, depth: Int) {
            guard found.count < mostFiles else { return }
            guard let dir = opendir(url.path) else { return }
            var subfolders: [URL] = []
            while let entry = readdir(dir) {
                guard found.count < mostFiles else { break }
                let name = withUnsafePointer(to: &entry.pointee.d_name) {
                    $0.withMemoryRebound(to: CChar.self, capacity: MemoryLayout.size(ofValue: entry.pointee.d_name)) {
                        String(cString: $0)
                    }
                }
                if name.hasPrefix(".") { continue }
                var full = url.path
                full += "/"
                full += name
                var info = stat()
                guard lstat(full, &info) == 0 else { continue }
                if info.st_flags & UInt32(UF_HIDDEN) != 0 { continue }
                if info.st_mode & S_IFMT == S_IFDIR {
                    let child = URL(fileURLWithPath: full, isDirectory: true)
                    if (try? child.resourceValues(forKeys: [.isPackageKey]))?.isPackage == true {
                        found.append(child)
                    } else if depth < 2, name != folderName, !FileSafety.isCode(child) {
                        subfolders.append(child)
                    }
                } else {
                    found.append(URL(fileURLWithPath: full, isDirectory: false))
                }
            }
            closedir(dir)
            for sub in subfolders { walk(sub, depth: depth + 1) }
        }
    }

    /// App names on disk, keyed by the name squeezed down to its letters:
    /// "Pages" → ["pages": "Pages"].
    static func installedApps(in folders: [URL]) -> [String: String] {
        var apps: [String: String] = [:]
        for folder in folders {
            let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
            for name in names where name.hasSuffix(".app") {
                let app = String(name.dropLast(4))
                apps[squeezed(app)] = app
            }
        }
        return apps
    }

    /// The app a file belongs to, by the letters of its path: tries the
    /// longest join of the components first, then shorter and shorter ones,
    /// and takes the first that names an installed app (3 letters or more).
    static func installedApp(for url: URL, among installed: [String: String]) -> String? {
        let parts = url.deletingPathExtension().lastPathComponent.lowercased()
            .split(maxSplits: .max, omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter })
            .map(String.init)
        var kept: [String] = []
        for part in parts {
            if noiseComponents.contains(part) { continue }
            kept.append(part)
        }
        for length in stride(from: kept.count, to: 0, by: -1) {
            let candidate = kept.prefix(length).joined()
            guard candidate.count >= 3 else { continue }
            if let app = installed[candidate] { return app }
        }
        return nil
    }

    /// The letters of a name, lowercased: "Pixelmator Pro" → "pixelmatorpro".
    static func squeezed(_ name: String) -> String {
        var out = ""
        for letter in name.lowercased() where letter.isLetter { out.append(letter) }
        return out
    }
}

public enum TaxPack {

    /// The kinds of paper a tax pack gathers: invoices, receipts, bank
    /// statements and tax documents (the four money-paper FileCategory cases).
    public static let kinds: [FileCategory] = [.invoice, .receipt, .bankStatement, .taxDocument]

    /// A span of time a tax pack gathers papers for.
    /// Payload order PROVEN by ABI disassembly: contains() 0x1003870d4 compares
    /// payload0 (x2) with Int(s.prefix(4)) — the YEAR — and payload1 (x3) with
    /// Int(s.dropFirst(5).prefix(2)) — the MONTH; month(ago:from:) 0x100386d50
    /// constructs .month(x0 = components.year, x1 = components.month, tag 2).
    /// So case month's first Int is the year, the second is the month.
    /// Tag order PROVEN by the title getter's switch (0x100386990):
    /// tag 0 → plain String(year), tag 1 → "FY …", tag 2 → month name.
    public enum Period: Equatable, Hashable, Sendable {

        /// A calendar year: everything dated 2024.
        case calendar(Int)

        /// A financial year: everything dated between its start and its end.
        /// April-to-March (UK style) — proven by contains(): year==y && month>3,
        /// or year==y+1 && month<4.
        case financial(Int)

        /// One month of one year: the year, then the month.
        case month(Int, Int)

        /// How the period is written on a menu.
        /// Evidence: Period.title getter (0x100386790), tag switch at 0x100386990:
        ///   tag 0 (.calendar):  String(year) via Int's CustomStringConvertible
        ///       witness — "2024".
        ///   tag 1 (.financial): "FY " + String(year) + "–" (en dash U+2013,
        ///       small-string 0xE2 0x80 0x93) + String(format: "%02d",
        ///       (year + 1) % 100) — the %02d format literal is a small-string at
        ///       0x100386a68, the %100 is the 0x0d70b… magic multiply at
        ///       0x100386a30. → "FY 2024–25".
        ///   tag 2 (.month): DateComponents + Calendar + Date.FormatStyle
        ///       .month(.wide).year() — "March 2024".
        public var title: String {
            switch self {
            case .calendar(let year):
                return "\(year)"
            case .financial(let year):
                return "FY \(year)–\(String(format: "%02d", (year + 1) % 100))"
            case .month(let year, let month):
                var components = DateComponents()
                components.month = month
                components.year = year
                let date = Calendar.current.date(from: components) ?? .now
                return date.formatted(.dateTime.month(.wide).year())
            }
        }

        /// Whether this period is one single month.
        /// Evidence: Period.isMonth.getter (0x1003874xx) — an enum-tag check.
        public var isMonth: Bool {
            if case .month = self { return true }
            return false
        }

        /// The month a given number of months back from a date.
        /// Evidence: Period.month(ago:from:) 0x100386d50 —
        /// Calendar.current.date(byAdding: .month, value: -ago, to: from,
        /// wrappingComponents: false), then dateComponents([.year, .month])
        /// with year ?? 2026 and month ?? 0 (both fallback immediates decoded).
        public static func month(ago: Int, from date: Date) -> Period {
            let shifted = Calendar.current.date(byAdding: .month, value: -ago,
                                                to: date, wrappingComponents: false) ?? date
            let parts = Calendar.current.dateComponents([.year, .month], from: shifted)
            return .month(parts.year ?? 2026, parts.month ?? 0)
        }

        /// Whether an ISO-style date string ("2024-05-01…") falls in this period.
        /// Evidence: Period.contains(String) 0x1003870d4 — full decode:
        ///   year = Int(s.prefix(4)) — _parseInteger radix 10 on prefix(4)
        ///   month = Int(s.dropFirst(5).prefix(2)) — index(offsetBy: 2) + slice
        ///   .calendar(y): year == y
        ///   .financial(y): (year == y && month > 3) || (year == y+1 && month < 4)
        ///     (ccmp/cset pairs at 0x10038743c-0x1003872d4; the +1 adds traps on
        ///     overflow — matches `y + 1` arithmetic)
        ///   .month(y, m): year == y && month == m
        func contains(_ s: String) -> Bool {
            guard let year = Int(s.prefix(4)) else { return false }
            switch self {
            case .calendar(let calendarYear):
                return year == calendarYear
            case .financial(let financialYear):
                guard let month = Int(s.dropFirst(5).prefix(2)) else { return false }
                if year == financialYear, month > 3 { return true }
                if year == financialYear + 1, month < 4 { return true }
                return false
            case .month(let monthYear, let month):
                guard let m = Int(s.dropFirst(5).prefix(2)) else { return false }
                return year == monthYear && m == month
            }
        }
    }

    /// Gather one period's money papers into a folder, then say how many.
    /// Evidence: make(from:period:to:) 0x100388e0c — removeItemAtURL(to) first
    /// (try), then NSRegularExpression(pattern:) built from a Swift String,
    /// then a Set<FileCategory> seeded from `kinds` (Set insert witnesses at
    /// 0x100389014), then the entry walk; returns Int (the count).
    public static func make(from history: [HistoryEntry], period: Period, to destination: URL) throws -> Int {
        try FileManager.default.removeItem(at: destination)
        let kindsOfPaper = Set(kinds)
        var gathered = 0
        for entry in history {
            guard kindsOfPaper.contains(entry.category ?? .other) else { continue }
            let stamp = entry.from.lastPathComponent
            guard period.contains(String(stamp.prefix(10))) else { continue }
            let folder = destination.appendingPathComponent(entry.category?.label ?? "Other", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: entry.from, to: folder.appendingPathComponent(entry.to.lastPathComponent))
            gathered += 1
        }
        return gathered
    }

    /// Gather one calendar year's money papers.
    /// Evidence: make(from:year:to:) — same shape, year: Int.
    public static func make(from history: [HistoryEntry], year: Int, to destination: URL) throws -> Int {
        try make(from: history, period: .calendar(year), to: destination)
    }


    /// The calendar years the money papers span, newest first.
    /// Evidence: years(in:) 0x100387728 — walks the entries filtered by the
    /// kinds Set (the 0x100756a28 Set<FileCategory> cache), Set<Int>,
    /// sorted(by: >) (the (Int, Int) -> Bool comparator closure).
    public static func years(in history: [HistoryEntry]) -> [Int] {
        var years = Set<Int>()
        for entry in history where kinds.contains(entry.category ?? .other) {
            years.insert(Calendar.current.component(.year, from: entry.date))
        }
        return years.sorted(by: >)
    }

    /// The April-to-March financial years the money papers span, newest first.
    /// Evidence: financialYears(in:) 0x100387ebc — same kinds-filtered walk,
    /// Set<Int>, sorted(by: >); January through March count into the year
    /// before (the mirror of Period.contains for .financial).
    public static func financialYears(in history: [HistoryEntry]) -> [Int] {
        var years = Set<Int>()
        for entry in history where kinds.contains(entry.category ?? .other) {
            let parts = Calendar.current.dateComponents([.year, .month], from: entry.date)
            guard let year = parts.year, let month = parts.month else { continue }
            years.insert(month > 3 ? year : year - 1)
        }
        return years.sorted(by: >)
    }

    /// The entries one period holds — its papers.
    /// Evidence: entries(in:period:) 0x10039f7c0 — walks the history against
    /// the period's contains() (the kinds Set is also loaded there).
    public static func entries(in history: [HistoryEntry], period: Period) -> [HistoryEntry] {
        history.filter { entry in
            period.contains(entry.date.formatted(.iso8601.year().month().day()))
        }
    }

    /// Write the one-page PDF that lists what the pack holds.
    /// Evidence: summaryPDF(_:title:to:) throws — PDFKit/PDF writer path.
    /// A sum per currency as one line, currencies in alphabetical order:
    /// "€12.00 + $3.50" (a "?" currency — none recognised — formats as the
    /// locale's generic currency sign).
    /// Evidence: static TidyCore.TaxPack.money(_) 0x1003a00dc — the entries
    /// sorted with the shared key < comparator (closure #7, _stringCompare
    /// expecting .less), a key equal to "?" replaced by the empty string
    /// (0x1003a02bc-0x1003a02fc), `.currency(code:).locale(.autoupdatingCurrent)
    /// .precision(.fractionLength(2))` (fractionLength(2) at 0x1003a0354), the
    /// parts joined with " + ".
    static func money(_ sums: [String: Double]) -> String {
        sums.sorted { $0.key < $1.key }.map { currency, sum in
            let code = currency == "?" ? "" : currency
            return sum.formatted(.currency(code: code).locale(.autoupdatingCurrent).precision(.fractionLength(2)))
        }.joined(separator: " + ")
    }

    /// The month labels and totals, one currency after another: every invoice
    /// and receipt is put in the month its file name starts with (a
    /// "2026-03-15" / "2026-03" stamp, else its own date), the amounts added up
    /// per month, and each month shown as "Mar 2026".
    /// Evidence: static TidyCore.TaxPack.months(of:) 0x1003a0a70 —
    /// history.filter on the category tag (<= 1: .invoice, .receipt), the
    /// currencies from ReceiptExport.split(entry.amount ?? "") grouped by
    /// themselves with the empty ones dropped (0x1003a0d68-0x1003a0e34),
    /// sorted with closure #5 ($0.key < $1.key); per currency every paper's
    /// amount is taken when its currency matches (0x1003a0f4c-0x1003a0f7c) and
    /// keyed by String(stamp.prefix(7)) — the regular expression at
    /// __const 0x100730c50 (try? NSRegularExpression, firstMatch on
    /// to.deletingPathExtension().lastPathComponent, group 1), or the entry's
    /// date formatted with NameBuilder.dayFormat (the static at 0x100776060)
    /// when there is no stamp; sums[month, default: 0] += value; then
    /// closure #7 (key <) and closure #8 0x1003a0510: the label is
    /// ((try? Date(month + "-01", strategy: .iso8601)) ?? .now).formatted(
    /// .dateTime.month(.abbreviated).year(.defaultDigits)) and the total is
    /// money([currency: total]).
    static func months(of history: [HistoryEntry]) -> [(month: String, total: String)] {
        let papers = history.filter { $0.category == .invoice || $0.category == .receipt }
        let currencies = Dictionary(grouping: papers.map { ReceiptExport.split($0.amount ?? "").1 }.filter { !$0.isEmpty }, by: { $0 })
        var months: [(month: String, total: String)] = []
        for currency in currencies.keys.sorted() {
            var sums: [String: Double] = [:]
            for entry in papers {
                let (amount, paid) = ReceiptExport.split(entry.amount ?? "")
                guard paid == currency, let value = Double(amount) else { continue }
                let name = entry.to.deletingPathExtension().lastPathComponent
                let stamp = try? NSRegularExpression(pattern: #"^(\d{4}-\d{2}(?:-\d{2})?)(?: to (?:\d{4}-\d{2}-\d{2}|\d{2}))?(?!\d)"#)
                if let stamp, let match = stamp.firstMatch(in: name, range: NSRange(name.startIndex..., in: name)),
                   let range = Range(match.range(at: 1), in: name) {
                    sums[String(name[range].prefix(7)), default: 0] += value
                } else {
                    sums[String(entry.date.formatted(NameBuilder.dayFormat).prefix(7)), default: 0] += value
                }
            }
            months += sums.sorted { $0.key < $1.key }.map { month, total in
                let label = ((try? Date(month + "-01", strategy: .iso8601)) ?? .now)
                    .formatted(.dateTime.month(.abbreviated).year(.defaultDigits))
                return (month: label, total: money([currency: total]))
            }
        }
        return months
    }

    /// Who was paid most: every invoice and receipt's name without its stamp,
    /// "ab-c_d" turned into "ab c d" style words, trimmed, the paper words
    /// (invoice, receipt, bill, order, statement, tax, payment, trip, booking)
    /// dropped, and what remains joined with spaces is the payee; each payee's
    /// amounts are added up per currency and the biggest `top` come first.
    /// Evidence: static TidyCore.TaxPack.payees(of:top:) 0x1003a1628 — the
    /// nine-word Set literal at __const 0x100730e60 (arrayDestroy count 9),
    /// the category tag <= 1 filter (0x1003a1860), to.deletingPathExtension().
    /// lastPathComponent, NameBuilder.withoutStamp, replacingOccurrences(of:
    /// "-_", with: " ") (0x1003a1940), trimmingCharacters(in: .whitespaces.
    /// union(CharacterSet(charactersIn: "-_"))) (0x1003a196c-0x1003a19a0), split on " "
    /// with each word lowercased only for the Set lookup (0x1003a1b08) and
    /// the kept words joined with " ", paid[name, default: [:]][currency,
    /// default: 0] += Double(amount) ?? 0 (two nested dictionary updates),
    /// sorted with closure #2 — values.reduce(0, +) compared first (0x100391458)
    /// and the key on a tie (0x100391468) — then prefix(top) (csel gt at
    /// 0x1003a2050) and money(sums) per name.
    static func payees(of history: [HistoryEntry], top: Int) -> [(name: String, total: String)] {
        let paperWords: Set<String> = ["invoice", "receipt", "bill", "order", "statement", "tax", "payment", "trip", "booking"]
        var paid: [String: [String: Double]] = [:]
        for entry in history where entry.category == .invoice || entry.category == .receipt {
            let name = entry.to.deletingPathExtension().lastPathComponent
            let words = NameBuilder.withoutStamp(name)
                .replacingOccurrences(of: "-_", with: " ")
                .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-_")))
                .split(separator: " ")
                .filter { !paperWords.contains($0.lowercased()) }
            let who = words.joined(separator: " ")
            let (amount, currency) = ReceiptExport.split(entry.amount ?? "")
            paid[who, default: [:]][currency, default: 0] += Double(amount) ?? 0
        }
        return paid.sorted {
            let a = $0.value.values.reduce(0, +), b = $1.value.values.reduce(0, +)
            return a > b || (a == b && $0.key < $1.key)
        }.prefix(top).map { (name: $0.key, total: money($0.value)) }
    }

    /// Per kind of paper: how many, and the amounts added up per currency.
    /// Evidence: static TidyCore.TaxPack.totals(of:) 0x1003889b8 → the
    /// kinds.compactMap driver 0x1003a21cc with closure #1 0x1003889bc:
    /// history.filter { $0.category == kind } (the tag byte at field offset
    /// vector +0x34 against the kind, none = 0x16), `[:]` sums, then per entry
    /// ReceiptExport.split(entry.amount ?? "") (field +0x38, nil → the empty
    /// small string) and Double(amount) added to sums[currency, default: 0];
    /// an empty selection yields nil.
    public static func totals(of history: [HistoryEntry]) -> [(kind: FileCategory, count: Int, sums: [String: Double])] {
        kinds.compactMap { kind in
            let papers = history.filter { $0.category == kind }
            guard !papers.isEmpty else { return nil }
            var sums: [String: Double] = [:]
            for entry in papers {
                let (amount, currency) = ReceiptExport.split(entry.amount ?? "")
                if let value = Double(amount) {
                    sums[currency, default: 0] += value
                }
            }
            return (kind, papers.count, sums)
        }
    }

    static func summaryPDF(_ history: [HistoryEntry], title: String, to destination: URL) throws {
        let lines = ["Tax Pack — \(title)", ""] + history.map { entry in
            "\(entry.to.lastPathComponent) — \(entry.category?.label ?? "Paper")"
        }
        let text = lines.joined(separator: "\n")
        try text.data(using: .utf8)?.write(to: destination.appendingPathComponent("Summary.txt"))
    }
}

// ---------------------------------------------------------------------------
// ReceiptExport — every invoice and receipt File Florist has filed, as a
// spreadsheet. Lives in Cleanup.swift (the .o's stab range: scripts/fffile.py
// Cleanup.swift). Was absent from the sources until session 39.
//   static csv(from: [HistoryEntry], kinds: Set<FileCategory>) -> String   0x100385614 (0x10d8)
//   static date(of: HistoryEntry) -> String                               0x10039e714 (Arg[1] = Dead)
//   static split(_ amount: String) -> (String, String)                    0x10039f530 (Arg[1] = Dead)
//   closure #2 (HistoryEntry, HistoryEntry) -> Bool                       0x1003866ec — the sort by date(of:)
// ---------------------------------------------------------------------------
public enum ReceiptExport {
    /// The header row, a static `[String]` of small strings in
    /// __DATA_CONST,__const 0x100730ba0 (count 6): Date, Description, Amount,
    /// Currency, Kind, File — joined with "," and ended with "\n".
    private static let header = ["Date", "Description", "Amount", "Currency", "Kind", "File"]

    /// A date stamped at the end of a name — "… 2025-03-14", "… 2025-03",
    /// "… 2025-03-14 to 03-20" — never the digits inside an invoice number
    /// (the look-behind at 0x1006d0b50, 68 bytes).
    private static let stamp = try! NSRegularExpression(pattern: "(?<!\\d)(\\d{4}-\\d{2}(?:-\\d{2})?)(?: to (?:\\d{4}-\\d{2}-\\d{2}|\\d{2}))?$")

    /// Every filed paper of the given kinds, oldest first, as CSV text.
    ///
    /// Decoded from 0x100385614: the loop at 0x100385878 skips undone entries
    /// (field 0x24 == 1) and kinds-membership through the FileCategory rawValue
    /// hash (0x1003858e4-0x100385928); FileManager.default.fileExists(atPath:)
    /// keeps only what is still on disk (0x100385a34); the sort is the
    /// date(of:) compare in closure #2; each row is joined with "," and quoted
    /// when it holds a comma or a quote (0x100386394-0x1003864a4).
    public static func csv(from history: [HistoryEntry], kinds: Set<FileCategory>) -> String {
        let manager = FileManager.default
        let rows = history
            .filter { entry in
                guard !entry.undone, let kind = entry.category, kinds.contains(kind) else { return false }
                return manager.fileExists(atPath: entry.to.path)
            }
            .sorted { date(of: $0) < date(of: $1) }
        var lines: [[String]] = [header]
        for entry in rows {
            let (amount, currency) = split(entry.amount ?? "")
            let description = NameBuilder.withoutStamp(entry.to.deletingPathExtension().lastPathComponent)
                .replacingOccurrences(of: "_", with: " ")
                .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-_")))
            lines.append([
                date(of: entry),
                description,
                amount,
                currency,
                entry.category?.label ?? "",
                entry.to.path,
            ])
        }
        return lines.map { row in
            row.map { field in
                field.contains(",") || field.contains("\"")
                    ? "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
                    : field
            }.joined(separator: ",")
        }.joined(separator: "\n") + "\n"
    }

    /// The paper's date: the stamp in its name when it carries one, else the
    /// day it was filed (0x10039e714: deletingPathExtension → lastPathComponent
    /// → the stamp regex's group 1 → ISO 8601 year-month-day otherwise).
    static func date(of entry: HistoryEntry) -> String {
        let name = entry.to.deletingPathExtension().lastPathComponent
        if let match = stamp.firstMatch(in: name, range: NSRange(name.startIndex..., in: name)),
           let range = Range(match.range(at: 1), in: name) {
            return String(name[range])
        }
        return entry.date.formatted(.iso8601.year().month().day())
    }

    /// "€12.40" → ("12.40", "€"); "1,5" → ("1.50", ""). The digits, dot and
    /// comma form the number (0x10039f57c-0x10039f604), what follows minus its
    /// whitespace is the currency (0x10039f634-0x10039f6fc), and the number is
    /// printed with "%.2f" (0x10039f784).
    static func split(_ text: String) -> (String, String) {
        var digits = ""
        var currency = ""
        var inDigits = true
        for char in text {
            if inDigits {
                if char.isNumber || char == "." || char == "," {
                    digits.append(char)
                    continue
                }
                inDigits = false
            }
            if char.isWhitespace { continue }
            if char == "." || char == "," { break }
            currency.append(char)
        }
        let value = Double(digits.replacingOccurrences(of: ",", with: ".")) ?? 0
        return (String(format: "%.2f", value), currency)
    }
}
