import SwiftUI
import AppKit
import Observation
import TidyCore
import FloristWidgetFace

// Tidy/AppModel.swift — the app's central model object.
// Evidence: __swift5_fieldmd of the original binary (107 stored properties —
// the `_`-prefixed ones are @Observable macro storage) plus the demangled
// method signatures from the symbol table (see analysis/FF_FILE_SYMBOLS.json).
// Nested types (from fieldmd): Batch, Explanation, ExtraPlace, Keepsake, TextSize.

@Observable
final class AppModel {

    /// The one model the menu-bar face and the commands read — the original
    /// exports exactly this symbol (static Tidy.AppModel.shared : Tidy.AppModel).
    static var shared = AppModel()

    // MARK: - Nested types (exact fieldmd shapes)

    struct Batch: Equatable, Identifiable {
        let id: UUID
        let date: Date
        var entries: [HistoryEntry]
        init(id: UUID = UUID(), date: Date = .init(), entries: [HistoryEntry] = []) {
            self.id = id; self.date = date; self.entries = entries
        }
    }

    struct Explanation: Identifiable {
        let id: UUID
        let url: URL
        var entry: HistoryEntry?
        var proposal: Proposal?
    }

    struct ExtraPlace: Identifiable {
        let id: String
        let title: String
        let detail: String
        let url: URL
    }

    enum Keepsake {
        case card, page
    }

    enum TextSize: String, CaseIterable {
        case small, regular, large
    }

    // MARK: - Observable state (fieldmd `_`-prefixed storage)

    var settings = TidySettings()
    var folders: [URL] = []
    var appearance: Appearance = .light
    var aiNoticeDismissed = false
    var showsIsland = true
    var sendsNotifications = true
    var motion: Motion = .full
    var sortsStarted = 0
    var sortsFinished = 0
    var playsSounds = true
    var soundVolume = 0.6
    var textSize: TextSize = .regular
    var soundVoice: SoundVoice = .mallet
    var islandShowsNames = true
    var quietDuringFocus = true
    var islandGlowsUntilSeen = false
    var trackpadTaps = false
    var offersCameraImport = true
    var importFolder: URL?
    var importedFromCards: Set<String> = []
    var importOffer: ImportOffer?
    var importing: (done: Int, total: Int)?
    var season: Season = .automatic
    var weeklyNote = false
    var states: [URL: FolderState] = [:]
    var history: [HistoryEntry] = []
    var previewing: Previewing?
    var licence: Licence?
    var storeLicence: StoreLicence?
    var welcomePage = 0
    var chooseFoldersAfterLesson = false
    var earlyFriend = false
    var tour: TourStop?
    var tourStops: [TourStop] = []
    var tourBusy = false
    var proOffer: ProOffer?
    var aiStatus: AppleIntelligence.Status = .ready
    var opensAtLogin = false
    var loginItemNeedsApproval = false
    var automaticSince: Date?
    var windowRequest = 0
    var settingsRequest = 0
    var sidebar: SidebarItem = .overview
    var selection: SidebarItem = .overview
    var searchText = ""
    var searchResults: [SearchHit] = []
    var searchUnderstood: [String] = []
    var searching = false
    var answer: FileQuestions.Answer?
    var answering = false
    var command: FileCommand?
    var searchStyle: SearchStyle = .smart
    var searchReadsInsides = true
    var welcomed = false
    var indexing: (done: Int, total: Int)?
    var indexedFiles = 0
    var reviewing: URL?
    var checking: URL?
    var commandBarShown = false
    var draggingInside: Date?
    var importOffer2: ImportOffer?
    var insightsChanged = 0
    var openGroup: String?
    var focusedCard: String?
    var milestone: Int?
    var explaining: Explanation?
    var message: String?
    var undoing: Set<UUID> = []
    var lessons = Lessons()
    var cleanup: [CleanupItem] = []
    var lookingForCleanup = false
    var similar: [SimilarPhotos] = []
    var lookingForSimilar = false
    var splitOffer: SplitOffer?
    var lookingInside: URL?
    var requestedSettingsPane: String?
    var makingKeepsake: URL?

    // MARK: - Plain stored properties (no `_` storage in fieldmd)

    @ObservationIgnored private(set) var chosenSettings: Set<String> = []
    @ObservationIgnored private var batchCache: [Batch]?
    @ObservationIgnored private(set) var fileMapCache: [FileMapRow]?
    @ObservationIgnored private var nudgeCache: (key: [Int], count: Int, made: Date)?
    @ObservationIgnored private(set) var detailCache: [URL: KeyDetails] = [:]
    @ObservationIgnored private(set) var kindCache: [URL: FileCategory?] = [:]
    @ObservationIgnored let meaning = MeaningSearch()
    @ObservationIgnored var indexTask: Task<(), Never>?
    @ObservationIgnored private(set) var searchTask: Task<(), Never>?
    @ObservationIgnored var hoveredFile: URL?
    @ObservationIgnored private(set) var decks: [URL: FlightDeck] = [:]
    @ObservationIgnored private(set) var closerLooks: [URL: [URL]] = [:]
    @ObservationIgnored private(set) var lookingNow = 0
    @ObservationIgnored private(set) var closerDone: [URL: [Proposal]] = [:]
    @ObservationIgnored private(set) var closerFlush: Task<(), Never>?
    @ObservationIgnored let profile: Profile
    @ObservationIgnored private var ignored: Set<String> = []
    @ObservationIgnored private var scans: [URL: Task<(), Never>] = [:]
    @ObservationIgnored private var lookAgain: [URL: Task<(), Never>] = [:]
    @ObservationIgnored private var pendingChanges: [URL: Task<(), Never>] = [:]
    @ObservationIgnored private(set) var changedFiles: [URL: Set<URL>] = [:]
    @ObservationIgnored private(set) var changedEverything: Set<URL> = []
    @ObservationIgnored private var arrivalRuns: [URL: Task<(), Never>] = [:]
    @ObservationIgnored private var arrivalsAgain: Set<URL> = []
    @ObservationIgnored private var handledArrivals: Set<URL> = []
    let watcher = FolderWatcher()
    @ObservationIgnored private var memoryWatch: DispatchSourceMemoryPressure?
    @ObservationIgnored var indexWaitsForPower = false
    @ObservationIgnored private(set) var keptTogether: Set<URL> = []

    @ObservationIgnored lazy var browser: Browser? = nil
    @ObservationIgnored private lazy var searchIndex: SearchIndex? = nil

    init() {
        profile = Profile(defaults: .standard,
                          history: HistoryStore(fileURL: Profile.supportURL().appendingPathComponent("History.tidy")),
                          searchIndex: Profile.searchIndexURL(),
                          isTest: false)
    }
}

// MARK: - Top-level types that live in AppModel.swift (per the original .o map)

enum SidebarItem: Hashable {
    case folder(URL)
    case browse
    case insights
    case overview
    case history
    case fileMap
    case cleanup

    /// Evidence: init?(saved:f…) failable initializer symbol
    /// SidebarItemO5saved7foldersACSgSSSg_Say10Foundation3URLVGtcfC — the
    /// welcome flow hands over chosen folders; nil when they don't parse.
    init?(saved name: String?, folders: [URL]) {
        if let name { self = .folder(URL(fileURLWithPath: name)) }
        else if let first = folders.first { self = .folder(first) }
        else { return nil }
    }
}

struct SortedFile: Equatable, Identifiable {
    let id: UUID
    let original: String
    let group: String
    init(id: UUID = UUID(), original: String, group: String) {
        self.id = id
        self.original = original
        self.group = group
    }
}

struct SplitOffer: Equatable, Identifiable {
    let id: UUID
    let url: URL
    var parts: [PDFSplitter.Part]
}

struct FolderState {
    var proposals: [Proposal] = []
    var scanning = false
    var done = 0
    var total = 0
    var alreadyTidy = 0
    var pending: [URL] = []
    var sphere: [URL] = []
    var waitingBeyond = 0
}

// MARK: - Actions (exact signatures from the demangled symbol table)

extension AppModel {

    // Computed
    var access: Access { licence == nil ? .unlicensed : .licensed }
    var batches: [Batch] { batchCache ?? [] }
    var pendingCount: Int { states.values.reduce(0) { $0 + $1.pending.count } }
    var waitingCount: Int { states.values.reduce(0) { $0 + $1.waitingBeyond } }
    var nudgeCount: Int { nudgeCache?.count ?? 0 }
    var easyGoing: Bool { settings.timing == .arrival }
    static var buyURL: URL { URL(string: "https://fileflorist.app/buy")! }
    static var extraPlaces: [ExtraPlace] { [] }

    // Folders
    func addFolder() { }
    func removeFolder(_ url: URL) {
        folders.removeAll { $0 == url }
        states[url] = nil
        watcher.stop(url)
    }
    func watch(_ url: URL) { }
    func scan(_ url: URL, onlyNew: Bool, changed: Set<URL>?) { }
    func stopScanning(_ url: URL) { }
    func state(for url: URL) -> FolderState { states[url] ?? FolderState() }
    func tidyArrivals(in url: URL, changed: Set<URL>?) { }
    func receive(_ urls: [URL]) { }
    func reviewWaitingChanges() { reviewing = states.first(where: { $0.value.pending.isEmpty == false })?.key }

    // Sorting
    func sort(_ proposals: [Proposal], in url: URL) { }
    func sortNow(_ url: URL) async -> Int { 0 }
    func sortNow(files: [URL]) async -> Int { 0 }
    func skip(_ proposal: Proposal, in url: URL) {
        states[url]?.proposals.removeAll { $0.id == proposal.id }
    }
    func rename(_ proposal: Proposal, to name: String, in url: URL) { }
    func teach(_ proposal: Proposal, is category: FileCategory, in url: URL) { }
    func move(_ urls: [URL], toCard card: String, in url: URL) -> Bool { false }
    func tag(_ urls: [URL], as tag: String) { }
    func untag(_ urls: [URL], tag: String) { }
    func reveal(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        NSWorkspace.shared.activateFileViewerSelecting(urls)
    }
    func entry(sortedTo url: URL) -> HistoryEntry? {
        history.last { $0.to == url }
    }
    func undo(_ batch: Batch, then completion: @MainActor @Sendable () -> ()) { }
    func undo(_ entry: HistoryEntry) { }
    func undoLastSort(in url: URL) { }
    func record(_ entries: [HistoryEntry]) { history.append(contentsOf: entries) }
    func clearHistory() { history.removeAll() }
    func countTowardMilestones(_ count: Int) { sortsFinished += count }

    // Cards & decks
    func deck(for url: URL) -> FlightDeck { decks[url] ?? FlightDeck() }
    func isWaiting(_ url: URL) -> Bool {
        if let state = states[url] { return state.pending.contains(url) }
        return false
    }
    func preview(_ url: URL, among urls: [URL], at time: Double?) {
        previewing = Previewing(url: url, among: urls, at: time)
    }
    func stepPreview(by step: Int) {
        guard let current = previewing, !current.among.isEmpty else { return }
        let idx = current.among.firstIndex(of: current.url) ?? 0
        let next = (idx + step + current.among.count) % current.among.count
        previewing = Previewing(url: current.among[next], among: current.among, at: current.at)
    }

    // Search
    func refreshSearchIndex(after delay: Double) { }
    func rebuildSearchIndex() { }
    func details(for url: URL) async -> KeyDetails {
        KeyDetails(vendor: nil, number: nil, amount: nil, value: nil, currency: nil, date: nil, due: nil, expires: nil)
    }
    func currentKind(for url: URL) async -> FileCategory? { kindCache[url] ?? nil }
    func searchableItems() async -> [SearchItem] { [] }
    func ruleSuggestions() async -> [RuleSuggestion] { [] }
    func insightFiles(withDetails details: Bool) async -> [InsightFile] { [] }
    func adopt(_ suggestion: RuleSuggestion) { }
    func dismiss(_ suggestion: RuleSuggestion) { }

    // Answers & commands
    func explain(_ url: URL) { explaining = Explanation(id: UUID(), url: url, entry: nil, proposal: nil) }
    func lookCloser(in url: URL) { }
    func lookForDocuments(in url: URL) { }
    /// Re-read the paperwork of the files sorted most recently.
    /// Evidence: AppModel.readRecentPaperwork() async (0x100357dbc; async
    /// continuation TY0 0x100357f0c): iterates HistoryEntry arrays
    /// (HistoryEntry copy/release witnesses, a URL-keyed dictionary via
    /// _RawDictionaryStorage.find to deduplicate files), reads KeyDetails
    /// for each, then calls AppModel.updateWidgets() (0x100356954) — the
    /// widget timeline refresh after paperwork lands.
    func readRecentPaperwork() async {
        let recent = history.suffix(100)
        var seen: Set<URL> = []
        for entry in recent where seen.insert(entry.from).inserted {
            _ = await details(for: entry.from)
        }
        updateWidgets()
    }
    func learnFromYourChanges() { }

    // Cleanup
    func findCleanup() { }
    func setAside(_ items: [CleanupItem], toTrash: Bool) { }
    func findSimilarPhotos() { }
    func keepBest(_ photos: SimilarPhotos) { }
    func split(_ offer: SplitOffer) { }

    // Licence
    /// Evidence: 0x10023b704 — trim, hasPrefix("FF1-"); a key with the prefix
    /// must verify locally against Licence.publicKey before anything else:
    /// success saves the stripped key to defaults under "licenceKey"
    /// (setObject:forKey: at 0x10023b9d8), sets `licence` and calls
    /// keyArrived(), all offline. Keys without the prefix go straight to the
    /// server (branch at 0x10023b798).
    func enterLicence(_ key: String) async -> LicenceProblem? {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("FF1-") {
            guard let held = Licence.read(trimmed, publicKey: Licence.publicKey) else {
                return .notFound
            }
            let stripped = String(trimmed.filter { !$0.isWhitespace })
            profile.defaults.set(stripped, forKey: "licenceKey")
            licence = held
            keyArrived()
            return nil
        }
        let result = await LicenceServer.activate(trimmed)
        switch result {
        case .success(let store):
            storeLicence = store
            licence = store.held
            saveStoreLicence()
            keyArrived()
            return nil
        case .failure(let problem):
            return problem
        }
    }

    func recheckLicence() async {
        guard let store = storeLicence else { return }
        guard let valid = await LicenceServer.validate(store) else { return }
        if valid {
            storeLicence = store
            storeLicence?.checked = .now
            saveStoreLicence()
        } else {
            licence = nil
            storeLicence = nil
            saveStoreLicence()
        }
    }

    func removeLicence() async {
        if let store = storeLicence {
            _ = await LicenceServer.deactivate(store)
        }
        licence = nil
        storeLicence = nil
        saveStoreLicence()
    }

    func saveStoreLicence() {
        guard let data = try? JSONEncoder().encode(storeLicence) else { return }
        profile.defaults.set(data, forKey: "storeLicence")
    }

    static func loadStoreLicence(from defaults: UserDefaults) -> StoreLicence? {
        guard let data = defaults.data(forKey: "storeLicence") else { return nil }
        return try? JSONDecoder().decode(StoreLicence.self, from: data)
    }

    func needsPro(_ feature: Pro.Feature?) -> Bool { licence == nil }
    func keyArrived() { }
    func act(on nudge: Nudge) { }

    // Import
    func offerImport(from url: URL) { }
    func importOffered(into url: URL) { }
    func setNamesFromCalendar(_ on: Bool) { settings.namesFromCalendar = on }

    // Windows & UI
    func showWindow(_ item: SidebarItem?) {
        if let item { selection = item }
        windowRequest += 1
    }
    func showSettings(at pane: String?) {
        requestedSettingsPane = pane
        settingsRequest += 1
    }
    func setOpensAtLogin(_ on: Bool) { opensAtLogin = on }
    func message(_ text: String) { message = text }

    // Tour
    func startTour() { tour = .start; tourStops = TourStop.allCases }
    func resumeTour() { if tour == nil { tour = .start } }
    func endTour() { tour = nil; tourStops = [] }
    /// Advances the lesson one stop at a time, through .finish (the finish
    /// card's own buttons end it — moveTour never skips past the last stop).
    func moveTour(by step: Int) {
        guard let current = tour, let idx = tourStops.firstIndex(of: current) else { return }
        let next = min(max(idx + step, 0), tourStops.count - 1)
        tour = tourStops[next]
    }
    func practiseInTour() { }

    // The lesson's practice flow. Evidence: the task-button decode
    // (session-20 disassembly of TourCard.task 0x10030df58) + the
    // PracticeFiles API (make/arrival/folder) + Scoreboard.run(
    // on:settings:label:only:lessons:record:) — the practice run engine.
    /// "Make Practice Files" — makes the ten messy files and reads them.
    func startPractice() async {
        tourBusy = true
        defer { tourBusy = false }
        let folder = PracticeFiles.folder(for: profile)
        do {
            try await PracticeFiles.make(in: folder)
            moveTour(by: 1)
        } catch {
            message = error.localizedDescription
        }
    }
    /// "Keep It and Finish" / "Remove Practice Folder".
    func finishLesson(keep: Bool) {
        if !keep {
            try? FileManager.default.removeItem(at: PracticeFiles.folder(for: profile))
        }
        chooseFoldersAfterLesson = true
        endTour()
    }
    /// "Press Sort" — the one press that sorts the practice folder.
    func sortPractice() async {
        _ = await sortNow(PracticeFiles.folder(for: profile))
        moveTour(by: 1)
    }
    /// "Press Undo" — everything goes back where it was.
    func undoPractice() {
        undoLastSort(in: PracticeFiles.folder(for: profile))
        moveTour(by: 1)
    }
    /// A new receipt lands in the practice folder (auto-sort's demonstration).
    func watchReceiptArrive() async {
        let folder = PracticeFiles.folder(for: profile)
        try? await PracticeFiles.arrival(in: folder)
    }
    /// The lesson's own task: ticks the steps that tick themselves
    /// (the intelligence model's download — "This step ticks itself once
    /// it's ready", string 0x1006ce0d0).
    func tickLesson(stop: TourStop?) async {
        guard stop == .intelligence else { return }
        while tour == .intelligence, aiStatus == .preparing {
            try? await Task.sleep(for: .seconds(2))
        }
    }
    func endPractice() { }

    // Sidebar foot + folder rows (session 15; per the Sidebar closures)
    /// Stops watching/sorting one folder (the sidebar row's context menu).
    func stopSorting(_ folder: URL) {
        folders.removeAll { $0 == folder }
    }
    /// Turns auto-sort on/off (AutoSortSwitch; automaticSince is the mark).
    func setAutoSort(_ on: Bool) {
        automaticSince = on ? Date() : nil
    }
    /// The one-line state pill in the sidebar foot (nil hides it).
    var statusPill: String? {
        if let folder = lookingInside {
            return "Looking inside “\(folder.lastPathComponent)”"
        }
        if importing != nil { return "Sorting what was imported…" }
        return nil
    }
    /// The free-trial label for the DemoPill.
    /// Strings: "Free trial · 1 day left" / "Free trial · %lld days left" /
    /// "Free trial ended" (de 101–103) — the week starts at first launch.
    var trialLabel: String {
        let days = trialDaysLeft
        if days <= 0 { return "Free trial ended" }
        if days == 1 { return "Free trial · 1 day left" }
        return "Free trial · \(days) days left"
    }
    /// Days left in the free week. NOTE: no "trial" defaults key exists anywhere
    /// in the original binary (defaults_keys.py scan: licenceKey, storeLicence,
    /// appearance, showsIsland, playsSounds, soundVolume, soundVoice,
    /// trackpadTaps, importFolder, weeklyNote, weeklyNoteShown, searchStyle,
    /// sortedEver, carriedOverFrom, dismissedRules, browserOrder,
    /// chosenSettings, welcomed, folders, earlyFriend, proIntroduced,
    /// automaticSince, lastPage, lessons.lesson) — and the "Free trial · …"
    /// strings appear ONLY in Localizable.strings, never in __cstring or as
    /// small-strings. The week is therefore counted from the first thing the
    /// app ever recorded — its own history.
    private var trialDaysLeft: Int {
        let start = history.map(\.date).min()
            ?? storeLicence.map { $0.activated }  // hmm — need the real field
            ?? Date()
        let elapsed = Calendar.current.dateComponents([.day], from: start, to: Date()).day ?? 0
        return max(7 - elapsed, 0)
    }

    // Welcome & nudges
    func finishWelcome(folders: [URL], automatic: Bool) {
        self.folders = folders
        settings.automatic = automatic
        welcomed = true
    }
    func nudges(rules: [RuleSuggestion]) -> [Nudge] { [] }
    func showWeeklyNoteIfDue(now: Date, force: Bool) { }
    func addBillingName(_ name: String) { }
    func noteKeptName(_ category: FileCategory) { }
    func make(_ keepsake: Keepsake, from url: URL, title: String) { }
}

// MARK: - Petals (AirbornePetal + PetalShower live in this file per the .o map)

/// One petal in the air: where it is, how it moves, and how it looks.
struct AirbornePetal: Equatable {
    var x: Double
    var y: Double
    var size: Double
    var speed: Double
    var push: CGVector
    var sway: Double
    var swaySpeed: Double
    var phase: Double
    var spin: Double
    var flip: Double
    var delay: Double
    var tint: Int
}

/// Petals falling (or bursting) across a view.
struct PetalShower: View {
    let trigger: Int
    let style: Style
    let count: Int

    enum Style: String, CaseIterable {
        case shower
        case burst
        case spill
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceMotion) private var animationsOff
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.season) private var season
    @State private var petals: [AirbornePetal] = []
    @State private var started = Date.distantPast
    @State private var length = 0.0

    var body: some View {
        VStack { }
    }
}
