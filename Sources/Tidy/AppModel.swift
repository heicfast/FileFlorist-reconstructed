import SwiftUI
import AppKit
import Observation
import TidyCore
import UserNotifications
import ServiceManagement
import IOKit.ps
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
        let entries: [HistoryEntry]
        init(id: UUID = UUID(), date: Date = .init(), entries: [HistoryEntry] = []) {
            self.id = id; self.date = date; self.entries = entries
        }
    }

    struct Explanation: Identifiable {
        let id: UUID
        let url: URL
        let entry: HistoryEntry?
        var proposal: Proposal?
    }

    struct ExtraPlace: Identifiable {
        let id: String
        let title: String
        let detail: String
        let url: URL
    }

    /// fieldmd 0x1006bb5c4: two plain cases, reel (tag 0) and journal (tag 1);
    /// KeepsakeButton switches on the tag byte (`cmp w8, #1` → "journal", the
    /// PDF; else "reel", the Highlight Reel film).
    enum Keepsake {
        case reel, journal
    }

    /// fieldmd: a plain three-case enum (small / standard / large). Each
    /// case maps to a text scale through `textScales` — the original's table
    /// at 0x1006034f8 reads [0.92, 1.0, 1.12] (three doubles) and is indexed
    /// by the case's raw value in init() (0x100013e20-e30) and in
    /// _textSize.didSet (0x100007b44-b54); an unset or out-of-range stored
    /// value lands on .standard (the `cmp w8, #3 / mov w8, #1` clamp).
    /// Raw values are the case names (TextSize.init(rawValue: String) does a
    /// string switch on "small" / "standard" / "large" at 0x10008a58c).
    enum TextSize: String, CaseIterable {
        case small, standard, large

        /// The scale each size applies to every Studio text size.
        var scale: CGFloat {
            switch self {
            case .small: AppModel.textScales[0]
            case .standard: AppModel.textScales[1]
            case .large: AppModel.textScales[2]
            }
        }

        /// The picker's segment titles — the three neighbouring keys in the
        /// Localizable table (de.lproj lines 146-148: "Small", "Default",
        /// "Large", under "Text size" with the caption "Everything but the
        /// headlines, for long reading.").
        var title: LocalizedStringKey {
            switch self {
            case .small: "Small"
            case .standard: "Default"
            case .large: "Large"
            }
        }
    }

    /// 0.92 / 1.0 / 1.12 — the three doubles at 0x1006034f8.
    static let textScales: [CGFloat] = [0.92, 1.0, 1.12]

    // MARK: - Observable state (fieldmd `_`-prefixed storage)

    /// `settings` is the @Observable accessor over `_settings` (fieldmd
    /// `_settings : TidyCore.TidySettings`, static offset 0x10, size 0x30).
    /// The whole-struct setter 0x100004e2c compares `__derived_struct_equals`
    /// then assigns inside `withMutation(\.settings)`; the in-place mutation
    /// path (settingsChanged's own revert at 0x1000049dc) runs willSet(\.settings)
    /// → copy oldValue → the byte store → settingsChanged(from: oldValue) →
    /// didSet(\.settings): i.e. `didSet { settingsChanged(from: oldValue) }`.
    var settings = TidySettings() {
        didSet { settingsChanged(from: oldValue) }
    }
    var folders: [URL] = [] {
        // Evidence: (_folders in _8EE52FBD…).didset 0x100004ffc (332 B):
        // fileMapCache = nil (str xzr at 0x100005024), saveFolders()
        // (0x10000502c), watcher.watch(folders) { … } (0x1000050f0), then
        // `if easyGoing { indexWaitsForPower = true } else {
        // refreshSearchIndex(after: 2.0) }` (the getter 0x100005108, tbz at
        // 0x10000510c, the store 0x10000511c, fmov 2.0 at 0x100005124).
        didSet {
            fileMapCache = nil
            saveFolders()
            watchFolders(in: folders)
            if easyGoing {
                indexWaitsForPower = true
            } else {
                refreshSearchIndex(after: 2.0)
            }
        }
    }
    var appearance: Appearance = .light
    var aiNoticeDismissed = false
    var showsIsland = true
    var sendsNotifications = true
    var motion: Motion = .full
    var sortsStarted = 0
    var sortsFinished = 0
    var playsSounds = true
    /// AppModel.init() stores 0.7 (0x3fe6666666666666 at 0x100013d88) into
    /// the model's only Double field.
    var soundVolume = 0.7
    var textSize: TextSize = .standard {
        // _textSize.didSet (0x100007aa8-b54): the raw value is written back
        // as a one-character string under "textSize" (the csel'd small
        // strings bridged to NSString, `setObject:forKey:` at 0x100007afc),
        // then the scale table is published into Studio.textScale.
        didSet {
            profile.defaults.set(textSize.rawValue, forKey: "textSize")
            Studio.textScale = textSize.scale
        }
    }
    var soundVoice: SoundVoice = .mallet
    var islandShowsNames = true
    // Evidence (session 22): the original's _quietDuringFocus (private, hash
    // 8EE52FBDAE984CEEAA6CC2EB11118D6C, AppModel.swift) carries a willSet
    // observer (symbol …LLSbvW at 0x1000083e8) that calls FocusWatch.ask() —
    // asking for Focus permission only when the setting flips, never at
    // launch. (The other caller is NotificationsPane.body @0x1002924e8.)
    var quietDuringFocus = true {
        willSet { FocusWatch.ask() }
    }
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
    /// Starts from the real availability (AppleIntelligence.status reads the
    /// SystemLanguageModel): on a Mac that can't run Apple Intelligence the
    /// driven run showed "Naming by rules" from the first frame — a .ready
    /// default would have shown "Naming with Apple Intelligence" instead.
    var aiStatus: AppleIntelligence.Status = AppleIntelligence.status
    /// Login item state as macOS has it right now (AppModel.init 0x100012c78:
    /// objc mainAppService → status, `cmp x25, #1; cset` = .enabled → this
    /// field; the second read `cmp x22, #2` = .requiresApproval → the next).
    var opensAtLogin = SMAppService.mainApp.status == .enabled
    var loginItemNeedsApproval = SMAppService.mainApp.status == .requiresApproval
    /// Whether this launch came from the login item (AppDelegate's flag,
    /// consulted by showWindow before activating — 0x100046454).
    var launchedAtLogin = false
    var _automaticSince: Date?
    var windowRequest = 0
    var settingsRequest = 0
    /// The default page is History: the driven run's very first window (the
    /// welcome still up, nothing unlocked yet) carries the history page's
    /// title "History – Every change File Florist made. Undo puts files back
    /// where they were." — so the fresh-install sidebar selection is
    /// `.history`, not the first folder (that only comes after the welcome's
    /// Start Sorting: stage 08 shows the Downloads folder page).
    /// The selected page. Fieldmd: `_selection` (SidebarItem) — the
    /// original's ONLY selection property (no `sidebar` field exists in
    /// FF_FIELDS); the tour's page-walking and startPractice both write it
    /// (setter 0x10000a14c), and every view reads it.
    var selection: SidebarItem = .history {
        didSet {
            if selection != oldValue {
                if openGroup != nil { openGroup = nil }
                if focusedCard != nil { focusedCard = nil }
            }
            let name: String
            switch selection {
            case .folder(let url): name = "folder:" + url.path
            case .browse: name = "browse"
            case .insights: name = "insights"
            case .overview: name = "overview"
            case .history: name = "history"
            case .fileMap: name = "fileMap"
            case .cleanup: name = "cleanup"
            }
            profile.defaults.set(name, forKey: "lastPage")
        }
    }
    /// Evidence: the macro-generated storage setter _searchText.setter 0x10000ce64
    /// stores the new value (0x10000ce90), then the didSet compares it with the
    /// old one (_stringCompareWithSmolCheck 0x10000cf04; the `searchText` read is
    /// the access at 0x10000cedc) and calls search() only when they differ
    /// (0x10000cf10) — assigning the same text does not search again.
    var searchText = "" { didSet { if oldValue != searchText { search() } } }
    var searchResults: [SearchHit] = []
    var searchUnderstood: [String] = []
    var searching = false
    var answer: FileQuestions.Answer?
    var answering = false
    var command: FileCommand?
    var searchStyle: SearchStyle = .smart {
        didSet {
            profile.defaults.set(searchStyle.rawValue, forKey: "searchStyle")
            search()
        }
    }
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
    /// Every change to the lessons is written straight out: the three forget
    /// methods (0x10002a53c / 0x10002a6dc / 0x10002a884) each run access →
    /// willSet(\.lessons) → Lessons.forgetKind/forgetPlace/forgetAll →
    /// saveLessons (0x100011abc) → didSet(\.lessons): a didSet observer
    /// (AppModel.lessons.vpACTk / vsyyXEfU_ 0x100011f24 / _TA 0x10009161c).
    var lessons = Lessons() {
        didSet { saveLessons() }
    }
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
    // The original's property is `ignored` (key-path getter 0x100600bf8: AppModel.(ignored
    // in _8EE52…).getter); `_ignored` is only its Observation backing storage.
    var ignored: Set<String> = []
    @ObservationIgnored private var _scans: [URL: Task<(), Never>] = [:]
    @ObservationIgnored private var lookAgain: [URL: Task<(), Never>] = [:]
    @ObservationIgnored private var _pendingChanges: [URL: Task<(), Never>] = [:]
    @ObservationIgnored private(set) var changedFiles: [URL: Set<URL>] = [:]
    @ObservationIgnored private(set) var changedEverything: Set<URL> = []
    @ObservationIgnored private var _arrivalRuns: [URL: Task<(), Never>] = [:]
    @ObservationIgnored private var _arrivalsAgain: Set<URL> = []
    /// Observed in the original (keypath getter/setter symbols for
    /// `handledArrivals`; undo's insert is wrapped in access/willSet/didSet).
    private var handledArrivals: Set<URL> = []
    let watcher = FolderWatcher()
    /// The naming engine, rebuilt when settings change. Evidence: AppModel
    /// owns no Tidier field in fieldmd — the original passes a fresh Tidier
    /// per read (Tidier.init(settings:lessons:) at the read call sites);
    /// one lazily-refreshed instance carries the same behaviour.
    @ObservationIgnored private var tidierStore: Tidier?
    var tidier: Tidier {
        if let tidierStore, tidierStore.settings == settings { return tidierStore }
        let made = Tidier(settings: settings, lessons: lessons)
        tidierStore = made
        return made
    }
    @ObservationIgnored private var memoryWatch: DispatchSourceMemoryPressure?
    @ObservationIgnored var indexWaitsForPower = false
    @ObservationIgnored private(set) var keptTogether: Set<URL> = []

    /// `Tidy.AppModel.browser.getter : Tidy.Browser` (non-optional): the Files
    /// page model, built on first use with the profile's defaults.
    @MainActor @ObservationIgnored lazy var browser = Browser(
        location: FileManager.default.homeDirectoryForCurrentUser,
        defaults: profile.defaults)
    /// `AppModel.(searchIndex in _8EE5…).getter : TidyCore.SearchIndex` (non-optional,
    /// 0x10000e990) -- `SearchIndex(store: profile.searchIndex, meaning: …)`.
    @ObservationIgnored lazy var searchIndex = SearchIndex(store: profile.searchIndex, meaning: nil)

    /// Launch, in the original's order (AppModel.init 0x1000133d0-0x1000166a0,
    /// AppModel.swift: closure #1 at line 444, the MainActor checks at 447,
    /// 474, 502 and 512). Every defaults key, fallback and side effect below
    /// was read off that function.
    init() {
        profile = Profile(defaults: .standard,
                          history: HistoryStore(fileURL: Profile.supportURL().appendingPathComponent("History.tidy")),
                          searchIndex: Profile.searchIndexURL(),
                          isTest: false)
        let defaults = profile.defaults
        let support = profile.searchIndex.deletingLastPathComponent()

        // 1. settings (0x1000133e4): the stored JSON decoded by closure #1
        //    (0x100017340), else the defaults.
        let restored: TidySettings? = defaults.data(forKey: "settings")
            .flatMap { try? JSONDecoder().decode(TidySettings.self, from: $0) }
        var restoredSettings = restored ?? TidySettings()
        // 2. chosenSettings (0x100013560): the stored names, else — when
        //    settings were stored at all — every key the stored settings
        //    differ in from the defaults (differing(TidySettings(), restored),
        //    line 447).
        let chosen: Set<String> = defaults.stringArray(forKey: "chosenSettings").map(Set.init)
            ?? (restored == nil ? [] : TidySettings.differing(TidySettings(), restoredSettings))
        chosenSettings = chosen
        // 3. keeping(_:) (0x100013814): unchosen keys fall back to the
        //    defaults; the result is stored straight into settings (no didSet).
        restoredSettings = restoredSettings.keeping(chosen)
        settings = restoredSettings

        // 4. appearance (0x100013840): -appearance on the command line, else
        //    the stored string, else the raw-value-1 case (.light).
        appearance = Appearance(rawValue: LaunchArguments.string("appearance") ?? defaults.string(forKey: "appearance") ?? "") ?? .light
        // 5. aiNoticeDismissed is the one bool(forKey:) read (0x100013920); every
        //    other flag below is `object(forKey:) as? Bool ?? true`.
        aiNoticeDismissed = defaults.bool(forKey: "aiNoticeDismissed")
        // 6. islandOnByDefault was written exactly once (0x100013974): a launch
        //    with no value sets both island flags true.
        if defaults.object(forKey: "islandOnByDefault") == nil {
            defaults.set(true, forKey: "islandOnByDefault")
            defaults.set(true, forKey: "showsIsland")
        }
        showsIsland = defaults.object(forKey: "showsIsland") as? Bool ?? true
        sendsNotifications = defaults.object(forKey: "sendsNotifications") as? Bool ?? true
        motion = Motion(rawValue: defaults.string(forKey: "motion") ?? "") ?? .full
        playsSounds = defaults.object(forKey: "playsSounds") as? Bool ?? true
        soundVolume = defaults.object(forKey: "soundVolume") as? Double ?? 0.7   // 0x3fe6666666666666 at 0x100013d88
        // 7. textSize (0x100013d98): the stored STRING is the case name; the
        //    scale table (0.92 / 1.0 / 1.12 at 0x1006034f8) is published into
        //    Studio.textScale right here (1.0 for the nil case). The original
        //    leaves the nil case's optional tag (3) in the byte; we store the
        //    default case instead, which reads the same (scale 1.0).
        if let stored = defaults.string(forKey: "textSize"), let size = TextSize(rawValue: stored) {
            textSize = size
        }
        Studio.textScale = textSize.scale
        // 8. soundVoice (0x100013e34): the raw-value-2 case (.water) when unset.
        soundVoice = SoundVoice(rawValue: defaults.string(forKey: "soundVoice") ?? "") ?? .water
        islandShowsNames = defaults.object(forKey: "islandShowsNames") as? Bool ?? true
        islandGlowsUntilSeen = defaults.object(forKey: "islandGlowsUntilSeen") as? Bool ?? true
        // Stored straight into the backing field: the original's init writes
        // the byte itself (`strb w8, [x27, #0x7b]` at 0x100014100) and never
        // calls the setter (0x10000848c, whose withMutation closure 0x1000912c4
        // runs the willSet → FocusWatch.ask()). Going through the setter here
        // fired that willSet at launch and put the system's "Allow … to share
        // that you have notifications silenced when using Focus" prompt on the
        // rebuilt's first window (run 53077475090, stage 01) — the original
        // only asks when the setting flips or from the Notifications pane.
        _quietDuringFocus = defaults.object(forKey: "quietDuringFocus") as? Bool ?? true
        trackpadTaps = defaults.object(forKey: "trackpadTaps") as? Bool ?? true
        offersCameraImport = defaults.object(forKey: "offersCameraImport") as? Bool ?? true
        importFolder = defaults.string(forKey: "importFolder").map { URL(fileURLWithPath: $0, isDirectory: true) }   // closure at line 474
        importedFromCards = Set(defaults.stringArray(forKey: "importedFromCards") ?? [])
        season = Season(rawValue: LaunchArguments.string("season") ?? defaults.string(forKey: "season") ?? "") ?? .automatic
        weeklyNote = defaults.object(forKey: "weeklyNote") as? Bool ?? true
        searchStyle = SearchStyle(rawValue: defaults.string(forKey: "searchStyle") ?? "") ?? .smart
        searchReadsInsides = defaults.object(forKey: "searchReadsInsides") as? Bool ?? true
        ignored = Set(defaults.stringArray(forKey: "ignored") ?? [])
        var filesThatCrashed = Set(defaults.stringArray(forKey: "filesThatCrashed") ?? [])

        // 9. The reading guard (0x100014854): its log is "reading-now.log" next
        //    to the search index, seeded with the paths remembered under
        //    "filesThatCrashed"; what it then suspects goes back to the defaults.
        ReadingGuard.shared = ReadingGuard(log: support.appendingPathComponent("reading-now.log"),
                                           remembered: filesThatCrashed)
        if let suspects = ReadingGuard.shared?.suspects, suspects != filesThatCrashed {
            filesThatCrashed = Set(suspects.sorted())
            defaults.set(suspects.sorted(), forKey: "filesThatCrashed")
        }

        // 10. History (0x1000149d4): the store, plus whatever the moves
        //     journal (moves-journal.jsonl, next to the index) still holds:
        //     moves not yet saved become history (flagged undone when a later
        //     line undid them), everything is saved again, the journal cleared.
        MoveJournal.current = MoveJournal(url: support.appendingPathComponent("moves-journal.jsonl"))
        var restoredHistory = profile.history.load()
        if let journal = MoveJournal.current {
            var pending = journal.unsaved(knownTo: restoredHistory)
            for index in pending.moves.indices where pending.undone.contains(pending.moves[index].id) {
                pending.moves[index].undone = true
            }
            restoredHistory += pending.moves
        }
        history = restoredHistory
        try? profile.history.save(history)
        MoveJournal.current?.clear()

        // 11. licence (0x100014e44) and the two first-launch flags.
        licence = defaults.string(forKey: "licenceKey").flatMap { Licence.read($0, publicKey: Licence.publicKey) }
        if defaults.object(forKey: "proIntroduced") == nil {
            defaults.set(true, forKey: "proIntroduced")
            if !history.isEmpty || defaults.object(forKey: "folders") != nil {
                defaults.set(true, forKey: "earlyFriend")
            }
        }
        earlyFriend = defaults.bool(forKey: "earlyFriend")
        storeLicence = AppModel.loadStoreLicence(from: defaults)
        welcomed = defaults.bool(forKey: "welcomed") || defaults.object(forKey: "folders") != nil
            || !history.isEmpty || profile.isTest

        // 12. folders (0x100015220): -folders (a list, or one string), else the
        //     stored array, else — once welcomed, on a real profile — the
        //     default Downloads/Desktop pair.
        if let names = LaunchArguments.strings("folders") {
            folders = names.map { URL(fileURLWithPath: $0, isDirectory: true) }
        } else if let one = LaunchArguments.string("folders") {
            folders = [URL(fileURLWithPath: one, isDirectory: true)]
        } else if let stored = defaults.stringArray(forKey: "folders") {
            folders = stored.map { URL(fileURLWithPath: $0, isDirectory: true) }
        } else {
            folders = welcomed && !profile.isTest ? AppModel.defaultFolders() : []
        }
        // 13. the page shown last time (0x1000154bc): -lastPage, else the stored
        //     name, else the first folder, else History.
        selection = SidebarItem(saved: LaunchArguments.string("lastPage") ?? defaults.string(forKey: "lastPage"),
                                folders: folders) ?? .history
        // 14. _automaticSince (0x100015798): only with automatic sorting on;
        //     a missing date becomes now and is stored at once.
        if settings.automatic {
            _automaticSince = defaults.object(forKey: "automaticSince") as? Date
            if _automaticSince == nil {
                _automaticSince = .now
                defaults.set(_automaticSince, forKey: "automaticSince")
            }
        }
        // 15. the watcher (watchFolders(in:), inlined at 0x100015b90) and the
        //     camera-card check.
        watchFolders(in: folders)
        watchForCameraCards()
        if settings.timing == .arrival {
            for folder in folders { tidyArrivals(in: folder, changed: nil) }
        }
        // 16. the background tick (closure #8, 0x100017f28; its resumes
        //     0x100017fe4 / 0x1000181dc / 0x100018358 repeat the body three
        //     times — the loop unrolled). After the four housekeeping calls:
        //     `if !easyGoing { if indexWaitsForPower { indexWaitsForPower =
        //     false; if easyGoing { indexWaitsForPower = true } else {
        //     refreshSearchIndex(after: 2.0) } }; pumpCloserLooks() }` — the
        //     getter at 0x10001807c, tbnz to the sleep at 0x100018080, the
        //     ldrb/strb pair 0x10001808c/0x100018094, the second getter
        //     0x100018098, the store back 0x1000180a4 and fmov 2.0 at
        //     0x1000180e4; pumpCloserLooks (0x1000180ec) sits on the powered
        //     path only.
        Task { [weak self] in
            while let self {
                self.runScheduledTidy(now: .now)
                self.showWeeklyNoteIfDue(now: .now, force: false)
                self.updateWidgets()
                self.learnFromYourChanges()
                if !self.easyGoing {
                    if self.indexWaitsForPower {
                        self.indexWaitsForPower = false
                        if self.easyGoing {
                            self.indexWaitsForPower = true
                        } else {
                            self.refreshSearchIndex(after: 2.0)
                        }
                    }
                    self.pumpCloserLooks()
                }
                try? await Task.sleep(for: .seconds(10), tolerance: .milliseconds(10), clock: .continuous)
            }
        }
        watchMemory()
        // 17. lessons.json next to the index (0x100015f58); a missing or
        //     broken file leaves the empty Lessons.
        if let data = try? Data(contentsOf: support.appendingPathComponent("lessons.json")),
           let stored = try? JSONDecoder().decode(Lessons.self, from: data) {
            lessons = stored
        }
        // 18. the search index (0x100016264): waits for power when easy-going,
        //     refreshed four seconds in otherwise.
        if easyGoing {
            indexWaitsForPower = true
        } else {
            refreshSearchIndex(after: 4.0)
        }
        // 19. the three caches (closure #9, 0x100019ab0) and the Apple
        //     Intelligence status poll (closure #11, 0x10001a208).
        let contentCache = support.appendingPathComponent("content-cache.plist")
        let answers = support.appendingPathComponent("answers.plist")
        let photoLooks = support.appendingPathComponent("photo-looks.plist")
        let usesAI = settings.useAppleIntelligence
        Task(priority: .utility) {
            // Closure #9 (0x100019ab0 + resumes 0x100019b1c…0x100019e84) points
            // the three caches at their files off the main actor — each through
            // its vtable `use(_:)` — and prewarms the model when it is used.
            await ContentCache.shared.use(contentCache)
            await AnswerBook.shared.use(answers)
            await PhotoLooks.shared.use(photoLooks)
            if usesAI { AppleIntelligence.prewarm() }
        }
        Task { [weak self] in
            while let self, self.settings.useAppleIntelligence {
                try? await Task.sleep(for: .seconds(5), tolerance: .milliseconds(50), clock: .continuous)
                let status = AppleIntelligence.status
                if status != self.aiStatus { self.aiStatus = status }
            }
        }
    }
}

// MARK: - Top-level types that live in AppModel.swift (per the original .o map)

/// Values the app was launched with, the way `open -a "File Florist" --args
/// -key value` delivers them: the argument domain of the standard defaults
/// (static Tidy.LaunchArguments, hash 84B20C20A7F21C533EB539C05826E79A).
/// `values` is built once (0x10024ef2c) from
/// UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain) bridged to
/// [String: Any]; string (0x10024f128) and strings (0x10024f1f0) are
/// `values[key] as? T`, number (0x10024f460) is `as? String` → Double($0).
enum LaunchArguments {
    private static let values: [String: Any] = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)

    static func string(_ key: String) -> String? { values[key] as? String }
    static func strings(_ key: String) -> [String]? { values[key] as? [String] }
    static func number(_ key: String) -> Double? { (values[key] as? String).flatMap { Double($0) } }
}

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
    /// Evidence: the body 0x100002868 — nil → the first folder, else nil
    /// (0x100002ae4); "folder:" (the hasPrefix at 0x100002964, the prefix word
    /// x0/x1 and the string x2/x3) → the text past it (dropFirst(7) 0x100002984)
    /// matched against every folder's path (0x100002a64–0x100002aa4) or made
    /// into a URL (0x100002ac4); then the names "browse" (0x100002af8),
    /// "insights" (0x100002b4c), "overview" (0x100002c68), "history"
    /// (0x100002cb4), "fileMap" (0x100002d00) and "cleanup" (0x100002d4c);
    /// anything else is nil (0x100002d9c).
    init?(saved name: String?, folders: [URL]) {
        guard let name else {
            guard let first = folders.first else { return nil }
            self = .folder(first)
            return
        }
        if name.hasPrefix("folder:") {
            let path = String(name.dropFirst("folder:".count))
            self = .folder(folders.first { $0.path == path } ?? URL(fileURLWithPath: path))
        } else if name == "browse" { self = .browse }
        else if name == "insights" { self = .insights }
        else if name == "overview" { self = .overview }
        else if name == "history" { self = .history }
        else if name == "fileMap" { self = .fileMap }
        else if name == "cleanup" { self = .cleanup }
        else { return nil }
    }
}

/// One landed card of a sorted folder. Evidence: Tidy.SortedFile in
/// __swift5_fieldmd — `id: Foundation.URL`, `original: Foundation.URL`,
/// `group: Swift.String` (no explicit init is exported: memberwise).
struct SortedFile: Equatable, Identifiable {
    let id: URL
    let original: URL
    let group: String
}

struct SplitOffer: Equatable, Identifiable {
    let id: UUID
    let url: URL
    let parts: [PDFSplitter.Part]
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
    // The remaining stored properties in fieldmd order (19 fields in the
    // original — there is no "last sorted" date here; the header's "Nothing
    // waiting · last sorted %@" reads the newest history entry of the folder,
    // TopBar.idleLine 0x10011d8b0).
    var listedCount = 0
    var sorted: [SortedFile] = []
    var sorting = false
    var lastBatch: UUID?
    var duplicates = 0
    var groups: [URL: String] = [:]
    var seen: Set<URL> = []
    var error: String?
    var celebrating: Set<URL> = []
    var closerLeft = 0
    var edited: [URL: String] = [:]
}

// MARK: - Actions (exact signatures from the demangled symbol table)

extension AppModel {

    // Computed
    /// Evidence: access.getter 0x10023a978 — the Observation access on
    /// \AppModel.licence (keypath 0x10060e7e0, field 0x10075e7b8) and the
    /// Optional<Licence> tag tests against a nil temp (storeEnumTagSinglePayload
    /// 0x10023abd4-0x10023abe8, getEnumTag 0x10023ac1c/0x10023ac58, the payload
    /// compare via Licence.__derived_struct_equals 0x10023ad00): any non-nil
    /// licence returns 0 (.licensed, 0x10023aeb8); the same for
    /// \AppModel.storeLicence (field 0x10075e7c0, 0x10023ad54-0x10023af64,
    /// StoreLicence.__derived_struct_equals 0x10023af14); otherwise
    /// `earlyFriend` (0x10075e7d8) decides — `bic w0, #1, w8` 0x10023afa8:
    /// true → 0 (.licensed), false → 1 (.unlicensed).
    var access: Access {
        if licence != nil || storeLicence != nil { return .licensed }
        return earlyFriend ? .licensed : .unlicensed
    }
    var batches: [Batch] { batchCache ?? [] }
    var pendingCount: Int { states.values.reduce(0) { $0 + $1.pending.count } }
    /// The week count the menu-bar pond card shows. Evidence: the pond's
    /// week: Int parameter (MenuBarPond.pond(pending:week:) 0x1002f7b04) with
    /// the -86400.0s (one day) clamp constant and the 'sorted this week'
    /// strings — history entries within the trailing 7 days.
    var sortedThisWeek: Int {
        let weekAgo = Date().addingTimeInterval(-7 * 86400)
        return history.filter { $0.date >= weekAgo && !$0.undone }.count
    }
    var waitingCount: Int { states.values.reduce(0) { $0 + $1.waitingBeyond } }
    /// The sidebar pill's count: nudges(rules: []) behind a two-second
    /// cache. Evidence: nudgeCount.getter 0x1001f0fdc builds the key array
    /// [history.count, pendingCount, cleanup.count, similar.count,
    /// detailCache.count, settings.automatic, aiStatus is notEnabled or
    /// preparing ((tag − 1) & ~3 == 0, 0x1001f1410), Calendar.component(.day,
    /// from: .now)]; a cache whose key matches is reused while
    /// Date.now.timeIntervalSince(made) < 2 (fmov d0, #2.0 at 0x1001f1694),
    /// otherwise nudges(rules: []) is counted (0x1001f16ec) and the cache is
    /// replaced with (key, count, .now). The only caller is the sidebar row
    /// closure (0x1001dc794) — CountPill(count: model.nudgeCount).
    var nudgeCount: Int {
        let key = [history.count, pendingCount, cleanup.count, similar.count, detailCache.count,
                   settings.automatic ? 1 : 0, aiStatus == .notEnabled || aiStatus == .preparing ? 1 : 0,
                   Calendar.current.component(.day, from: .now)]
        if let cache = nudgeCache, cache.key == key, Date.now.timeIntervalSince(cache.made) < 2 {
            return cache.count
        }
        let count = nudges(rules: []).count
        nudgeCache = (key, count, .now)
        return count
    }
    /// Whether this Mac should take it easy right now (easyGoing.getter, the
    /// Arg[0]-dead specialization 0x10008b438 — `self` is never read): Low
    /// Power Mode (`isLowPowerModeEnabled`, 0x10008b468), a serious (raw 2,
    /// 0x10008b478) or critical (raw 3, 0x10008b488) thermal state
    /// (NSProcessInfoThermalState: nominal 0, fair 1, serious 2, critical 3
    /// — CI 53029387089 quoted the SDK header), or a battery power source —
    /// IOPSGetProvidingPowerSourceType(nil) (x0 = 0 at 0x10008b4b4; the C
    /// function takes the IOPSCopyPowerSourcesInfo snapshot) answers false
    /// (0x10008b4bc), otherwise the retained description is compared with
    /// the small string "Battery Power" (0x10008b4c0-0x10008b4dc,
    /// _stringCompareWithSmolCheck 0x10008b538). The search index waits for
    /// power while this holds (indexWaitsForPower) and the sort task keeps
    /// two readers instead of one per pair of cores (read's closure #6).
    var easyGoing: Bool {
        let info = ProcessInfo.processInfo
        if info.isLowPowerModeEnabled { return true }
        if info.thermalState == .serious || info.thermalState == .critical { return true }
        guard let source = IOPSGetProvidingPowerSourceType(nil) else { return false }
        return (source.takeUnretainedValue() as? String) == "Battery Power"
    }
    static var buyURL: URL { URL(string: "https://fileflorist.app/buy")! }
    static var extraPlaces: [ExtraPlace] { [] }

    // Folders
    /// The sidebar foot's "Add Folder…" — a folder picker. Evidence: the
    /// button is Button<Label<Text, Image>>.borderless with the small-string
    /// "Add Folder…" + systemImage "plus" (0x1001de750/0x1001de780); the
    /// Welcome page 2 reuses the same flow via "Add Another Folder…"
    /// (0x1006cefcc), so the picker is NSOpenPanel-based.
    /// addFolder() 0x10005d90c (1 352 B), decoded whole: `guard access ==
    /// .licensed else { proOffer = ProOffer(feature: nil); return }` (the
    /// access getter 0x10005d9b8, `tst w0, #0xff` / `b.eq` on tag 0 at
    /// 0x10005d9bc-0x10005d9c0; the other way stores tag 6 through
    /// withMutation(\.proOffer) 0x10005da30-0x10005da60); NSOpenPanel()
    /// (alloc/init 0x10005da64-0x10005da6c), canChooseDirectories = true,
    /// canChooseFiles = false, allowsMultipleSelection = false (0x10005da74-
    /// 0x10005da90), `prompt = "Sort This Folder"` (setPrompt: 0x10005dac8,
    /// the literal 0x1006c59c0) — no message, no directoryURL; `guard
    /// panel.runModal() == .OK, let url = panel.url else { return }` (cmp
    /// #1 at 0x10005dadc, URL 0x10005dae8, the nil release 0x10005dd38);
    /// `if !folders.contains(url) { folders.append(url) }` (the == loop
    /// 0x10005dbb0-0x10005dc0c, the append 0x10005dcbc and _folders.didset
    /// 0x10005dcf8); then whether or not it was listed, `selection =
    /// .folder(url)` (storeEnumTagSinglePayload with 6 empty cases at
    /// 0x10005dd88-0x10005dd94, selection.setter 0x10000a14c) and
    /// `scan(url, onlyNew: false, changed: nil)` (0x10005ddb0: w1 = 0, x2 = 0).
    func addFolder() {
        guard access == .licensed else { proOffer = ProOffer(feature: nil); return }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Sort This Folder"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if !folders.contains(url) { folders.append(url) }
        selection = .folder(url)
        scan(url, onlyNew: false, changed: nil)
    }
    /// Evidence: (saveFolders in _8EE52FBD…) 0x100005148 — folders.map(\.path)
    /// into profile.defaults under "folders" (setObject:forKey: 0x1000052f0).
    private func saveFolders() {
        profile.defaults.set(folders.map(\.path), forKey: "folders")
    }
    func removeFolder(_ url: URL) {
        // Evidence: removeFolder(_:) 0x10005e1bc calls stopScanning(_:) and
        // touches folders/states only — the watcher is not told.
        folders.removeAll { $0 == url }
        states[url] = nil
    }
    /// Takes a folder in. Evidence: watch(URL) 0x10005de60 (860 B) — a folder
    /// already listed is left alone (the URL equality 0x10005df5c), else
    /// `folders.append(url)` (the array growth 0x10005e0ac/0x10005e0d0 and the
    /// `_folders.didset` 0x10005e0d0 — the watcher is re-armed there), then
    /// `scan(url, onlyNew: false, changed: nil)` (0x10005e114: w1 = 0, x2 = 0).
    func watch(_ url: URL) {
        guard !folders.contains(url) else { return }
        folders.append(url)
        scan(url, onlyNew: false, changed: nil)
    }
    // MARK: - Scan engine (decoded session 39 continued 13)

    /// A folder counts as big once it has listed more than 5 000 files.
    /// Evidence: (isBig in _8EE52FBD…)(URL) 0x10001d188 — states[url] boxed
    /// as FolderState? (0x10001d2e4/0x10001d30c), a missing state is false
    /// (w20 = 0 at 0x10001d314), else `listedCount > 5000` (mov w9, #0x1388;
    /// cmp x8, x9; cset gt at 0x10001d320-0x10001d328).
    func isBig(_ url: URL) -> Bool {
        (states[url]?.listedCount ?? 0) > 5000
    }

    /// The files history says were tidied (and not undone) — their original
    /// places, standardized. Evidence: (tidiedFiles in _8EE52FBD…).getter
    /// 0x100020880 — history (keypath 0x100601198) filtered on the undone
    /// byte (0x100020a24), mapped through standardizedFileURL (0x100020b4c),
    /// into a Set (0x100020c00).
    var tidiedFiles: Set<URL> {
        Set(history.filter { !$0.undone }.map { $0.from.standardizedFileURL })
    }

    /// The files an undo put back — the undone rows' original places.
    /// Evidence: (putBackFiles in _8EE52FBD…).getter 0x10003e934, same shape
    /// with the undone byte kept (0x10003ea9c).
    var putBackFiles: Set<URL> {
        Set(history.filter { $0.undone }.map { $0.from.standardizedFileURL })
    }

    /// Reads a folder's files into its FolderState — the scan engine.
    /// Evidence: scan(_:onlyNew:changed:) 0x10001c018 (4 336 B), decoded
    /// whole:
    /// - `_scans[url]?.cancel()` (0x10001c444-0x10001c484: the dictionary
    ///   find, Task.cancel);
    /// - `let status = AppleIntelligence.status; if status != _aiStatus {
    ///   _aiStatus = status }` (0x10001c4a4-0x10001c51c, cmp uxtb at
    ///   0x10001c4b4, withMutation on keypath 0x100600d50);
    /// - `if !onlyNew { closerLooks[url] = [] }` (tbnz w25 at 0x10001c520,
    ///   the [URL: [URL]] subscript setter 0x10001c584);
    /// - `if states[url] == nil { states[url] = FolderState() }` (0x10001c598-
    ///   0x10001c6f4);
    /// - `if !(onlyNew && isBig(url)) { if states[url]?.scanning != true {
    ///   states[url]?.scanning = true; states[url]?.total = 0 } }` (tbz w25 at
    ///   0x10001c72c, isBig 0x10001c738, the two states.modify + subscript.modify
    ///   pairs 0x10001c8c4/0x10001c924 writing byte +8 = scanning and word
    ///   +0x18 = total);
    /// - the listing window `newest = (states[url]?.done ?? 0) + 5000 +
    ///   _ignored.count + 1000` (0x10001cb08-0x10001cb88: ldr +0x10 = done,
    ///   adds 0x1388, the Set's count at +0x10, adds 0x3e8);
    /// - `var since: Date? = nil; if settings.automatic, settings.timing ==
    ///   .arrival, access == .licensed || url == PracticeFiles.folder(for:
    ///   profile) { since = _automaticSince }` (ldrb +0x3a/+0x3b at
    ///   0x10001cbc0/0x10001cbf8, access.getter 0x10001d030, URL.== at
    ///   0x10001d060, the Date? copy 0x10001d0f4);
    /// - `_scans[url] = Task { … }` (swift_task_create 0x10001cedc, the
    ///   [URL: Task] setValue 0x10001cfa8, didSets on \_scans).
    /// The Task (closure #1 0x10001d360, resumes 0x10001d46c/0x10001d72c/
    /// 0x10001d778): `let (listed, arriving) = await Task(priority:
    /// .userInitiated) { … }.value` (0x10001d4c0 userInitiated, task_create
    /// 0x10001d6b4, Task.value 0x10001d728); its child (closure #1 in closure
    /// #1, 0x10001d8b4) builds Array(changed) when changed is non-nil
    /// (0x10001d8f8-0x10001d940), a code project answers (nil, [])
    /// (isProject 0x10001d950, w24 = 0 at 0x10001d964), otherwise
    /// `listing(among: Array(changed), now: .now)` (0x10001d9dc) filtered
    /// `dateAdded($0) ?? .distantPast > since` (0x10001db40-0x10001dbc8)
    /// into the arriving Set (0x10001dd3c) and
    /// `try FileInspector.listing(of: url, newest: newest, now: .now)`
    /// (0x10001dd90: ldp x0, x1 = url + the window, tag 0) into a Result
    /// (failure tag 1 at 0x10001ddb8); back in the Task, `guard let self,
    /// !Task.isCancelled` (weakLoadStrong 0x10001d7c4, isCancelled
    /// 0x10001d7d0) then the synchronous `read(…)` (0x10001d838).
    func scan(_ url: URL, onlyNew: Bool, changed: Set<URL>?) {
        _scans[url]?.cancel()
        let status = AppleIntelligence.status
        if status != _aiStatus { _aiStatus = status }
        if !onlyNew { closerLooks[url] = [] }
        if states[url] == nil { states[url] = FolderState() }
        if !(onlyNew && isBig(url)) {
            if states[url]?.scanning != true {
                states[url]?.scanning = true
                states[url]?.total = 0
            }
        }
        let newest = (states[url]?.done ?? 0) + 5000 + ignored.count + 1000
        var since: Date? = nil
        if settings.automatic, settings.timing == .arrival,
           access == .licensed || url == PracticeFiles.folder(for: profile) {
            since = _automaticSince
        }
        _scans[url] = Task { @MainActor [weak self] in
            let (listed, arriving) = await Task(priority: .userInitiated)
                { () -> (Result<FileInspector.Listing, Error>?, Set<URL>) in
                var arriving: Set<URL> = []
                if let changed, let since {
                    arriving = Set(FileInspector.listing(among: Array(changed), now: .now).files
                        .filter { (FileInspector.dateAdded($0) ?? .distantPast) > since })
                }
                if FileSafety.isProject(url) { return (nil, arriving) }
                return (Result { try FileInspector.listing(of: url, newest: newest, now: .now) }, arriving)
            }.value
            guard let self, !Task.isCancelled else { return }
            self.read(url, listed: listed, onlyNew: onlyNew, arriving: arriving)
        }
    }

    /// Folds a listing into the folder's state, then names what is new.
    /// Evidence: (read in _8EE52FBD…)(_:listed:onlyNew:arriving:) 0x10001ddf4
    /// (10 016 B) + its Task (closure #6 0x100021768, resumes (1)…(18) through
    /// 0x100025fa4), the flush closure (flush #1 → closure #1 0x100026520),
    /// the TaskGroup body (closure #4 0x100027798, resume (5) 0x100027ec8) and
    /// the naming child (closure #3 0x1000275e8 / resume 0x100027650).
    /// Decoded to the instruction in the sync body: `var state = onlyNew ?
    /// state(for: url) : FolderState()` (tbz w24 at 0x10001e06c, state(for:)
    /// 0x10001e07c, the blank FolderState stores 0x10001e090-0x10001e0a4);
    /// the Result? tag at +0x20 (0x10001e12c): 1 → state.error = "File
    /// Florist can’t open this folder. …" (0x1006c5820), 0xff → the code
    /// project notice (0x1006c5760), both then `states[url] = state` and
    /// return (the subscript setter 0x10001e29c, ret 0x10001e300); a success
    /// clears state.error (0x10001e318-0x10001e328), reads unfinished/files/
    /// removed/total (0x10001e304-0x10001e310), makes Set(arriving)
    /// (0x10001e388), keeps a proposal only for a file still listed and not
    /// among the arrivals, and sets listedCount from that pass (str +0x40 at
    /// 0x10001e554); `if listing.unfinished { lookAgainSoon(at: url) }`
    /// (0x10001e55c-0x10001e648); a second pass over the files consults
    /// UTType.video/.bundle/.image and the "com.apple.screencapture" xattr
    /// (0x10001e880-0x10001ec6c), `Dictionary(grouping: state.sorted, by:
    /// \.group)` (0x10001e948) feeds the duplicates the naming child consults,
    /// `FileManager.default.fileExists(atPath:)` (0x10001e95c) and
    /// `tidiedFiles` (0x10001ed38) decide pending, writes waitingBeyond
    /// (+0x38 at 0x10001f520), scanning (+8 at 0x10001f650), pending (+0x28 at
    /// 0x10001f670), sphere (+0x30 at 0x10001f804), `deck(for: url).reset(
    /// files:sortedSoFar:)` (0x100332bc4) and `deck.unread` (0x100332eac), and
    /// finally creates `Tidier(settings:lessons:)` (0x10001fc14) and the Task
    /// (0x10001fd00, weak capture). The Task: `[URL: URL]` literals
    /// (0x10008cb7c) and `easyGoing` (twice), then `withTaskGroup(of: (URL,
    /// Proposal).self)` whose children (closure #3) answer a duplicate
    /// through `tidier.duplicate(_:of:in:)` (0x1000276c4) and everything else
    /// through `tidier.firstAnswer(for:in:within: 60)` (0x10002772c:
    /// 0x404e000000000000, resume 0x100027754); the body (resume (5)
    /// 0x100027ec8, 3 316 B) flushes through the local `flush()` (closure
    /// 0x100026520: `Proposal.changesSomething`, the `seen` Set's
    /// insert/remove 0x1000248xx-0x100025xxx) and after every flush runs
    /// `pending.subtract(arriving)` (Set.subtract 0x100027510, 4 sites),
    /// `lookCloser(in:)` (0x1000298ec) and `settleSphere(in:)` (0x10002a1ec)
    /// (resumes (3) 0x100022cac, (12) 0x100024d7c, (15) 0x100025664, (18)
    /// 0x100025fa4); the nested Task (closure #1 async -> [URL: URL]
    /// 0x10002646c) gathers occasions and `gatherOccasions(in:)` is
    /// tail-called at three resumes (0x100023d20, 0x10002519c, 0x100025a88).
    /// The line-by-line split of the Task's 18 resumes is still open; the
    /// shape below is the one those calls fix.
    func read(_ url: URL, listed: Result<FileInspector.Listing, Error>?, onlyNew: Bool, arriving: Set<URL>) {
        var state = onlyNew ? state(for: url) : FolderState()
        let listing: FileInspector.Listing
        switch listed {
        case .none:
            state.scanning = false
            state.error = "This folder is a code project, so File Florist leaves it as it is: moving or renaming a file here could break it. Its downloads and documents are safe to sort in other folders.".localized
            states[url] = state
            return
        case .failure:
            state.scanning = false
            state.error = "File Florist can’t open this folder. Check that it still exists, and that File Florist is allowed to use it in System Settings › Privacy & Security › Files and Folders.".localized
            states[url] = state
            return
        case .success(let found):
            listing = found
        }
        state.error = nil
        let files = listing.files
        let present = Set(files)
        state.proposals.removeAll { !present.contains($0.original) || arriving.contains($0.original) }
        let kept = Set(state.proposals.map(\.original))
        state.listedCount = files.filter { kept.contains($0) }.count
        if listing.unfinished { lookAgainSoon(at: url) }
        // Files the arrival run is about to sort never land on the pond: the
        // recording of the original (run 52531531523, 13:45:20-13:45:35) shows
        // the ten fresh practice files staying off the pond from the first frame
        // with auto-sort on; scan's child task builds the arriving set
        // (0x10001db40-0x10001dd3c) and read only receives it.
        let tidied = tidiedFiles
        // The binary's loop (0x10001edf8-0x10001f3a4) tests each listed file, in
        // order: state.seen (the field-offset entry 14 read at 0x10001eec8 and
        // the Set<URL> probe 0x10001eed0-0x10001efa4, hit -> 0x10001f360), ignored
        // by path (URL.path 0x10001f004, the String hash and compare
        // 0x10001f020-0x10001f0b0, hit -> 0x10001f370), tidiedFiles (0x10001f0c0-
        // 0x10001f190, hit -> 0x10001f38c), then arriving (0x10001f1ac-0x10001f2b0):
        // a file the arrival run is about to handle is kept only when
        // handledArrivals already holds it (0x10001f2b4-0x10001f35c -> appended at
        // 0x10001f3ac), otherwise passed over (0x10001f360); a file not arriving is
        // appended. No putBackFiles, no standardizedFileURL and no fileExists in
        // this loop (the existence check is the arrival task's, 0x100041d4c).
        var pending: [URL] = []
        var already = 0
        for file in files {
            if state.seen.contains(file) || ignored.contains(file.path) || tidied.contains(file) {
                already += 1
                continue
            }
            if arriving.contains(file) && !handledArrivals.contains(file) { continue }
            pending.append(file)
        }
        state.pending = pending
        state.alreadyTidy = already
        // stp xzr, x9, [x23, #0x10] at 0x10001f654: done back to 0, total
        // from the listing; scanning (byte +8, 0x10001f650) is its unfinished flag.
        state.done = 0
        state.total = listing.total
        state.waitingBeyond = max(0, listing.total - files.count)
        state.groups = [:]
        for proposal in state.proposals {
            if let folder = proposal.destinationFolder {
                state.groups[proposal.original] = folder.lastPathComponent
            }
        }
        state.sphere = Set(pending.filter { !kept.contains($0) }).sorted { $0.lastPathComponent < $1.lastPathComponent }
        states[url] = state
        deck(for: url).reset(files: state.sphere,
                             sortedSoFar: Dictionary(grouping: state.sorted, by: \.group).mapValues(\.count))
        deck(for: url).unread = arriving
        // The pond's tiles take their places by name (closure #5 at 0x100020c38:
        // `{ $0.lastPathComponent < $1.lastPathComponent }`, line 723; the sorted
        // array is stored into sphere at 0x10001f804). The [URL: URL] the naming
        // child consults for duplicates (closure #3 at 0x100027680) is an async
        // let inside the naming task: closure #1 () async -> [URL : URL] in
        // closure #6 (0x100026468, 84 B) is a bare tail call to
        // Duplicates.findAll(in:) (0x1005ad264) with the task context's array at
        // +0x680 — the files to read; the child task is created at the top of the
        // naming task (swift_task_create 0x100021f70, the task stored at context
        // +0x760) and each naming child reads the map from context +0x20
        // (0x100027670) before its find (0x100027680): a hit answers
        // Tidier.duplicate(_:of:in:) (0x1000276c4), a miss reads the file. Run
        // 408 showed the cost of an empty map: the original filed document.pdf
        // into Duplicates/ and the rebuilt left it at the top of the demo folder.
        let toRead = state.sphere
        let tidier = Tidier(settings: settings, lessons: lessons)
        // The binary reads easyGoing here (closure #6 resume (1) 0x100022224)
        // for the group's width — 2 when easy-going (tbz 0x100022234, the 2 at
        // 0x100022294), else min(cores / 2, 6) over 2 on fewer than four cores
        // (activeProcessorCount 0x100022268, cmp #4 0x100022278, the csel
        // 0x10002228c) — and hands it to the group body (closure #4 0x100027798,
        // resume (5) 0x100027ec8): the first min(width, count) children are added
        // up front (the counter against the width 0x100027bfc and the count
        // 0x100027c0c), and one more follows each answer.
        let cores = ProcessInfo.processInfo.activeProcessorCount
        let width = easyGoing ? 2 : (cores < 4 ? 2 : min(cores / 2, 6))
        // The naming task is what scan cancels next time: read stores it into
        // _scans[url] (swift_task_create 0x10001fecc, the [URL: Task<(), Never>]
        // setValue 0x10001ff94, the key path 0x100600d10), so the next scan's
        // _scans[url]?.cancel() (0x10001c444-0x10001c484) stops it. The body
        // sees the cancellation at the top of its answer loop (isCancelled
        // 0x100027fd0) and cancels the group (cancelAll 0x100028000); the
        // answers still in flight are drained. Run 408 showed why it matters:
        // with auto-sort filing the practice files, every apply's rescan ended
        // the naming there, so no proposal ever reached the pond ("Nothing
        // waiting" from the first landing frame) and lesson 2 stayed put; the
        // rebuilt, naming everything at once and never cancelled, showed
        // "10 files into 6 folders" and had moved on to lesson 3.
        var started = Date.now
        var next = 0
        _scans[url] = Task { @MainActor [weak self] in
            guard let self else { return }
            // The duplicate pairs are found while the first files are read: the
            // async let's child task (closure #1 0x100026468 -> Duplicates.findAll
            // 0x1005ad264) is created at the top of the naming task
            // (swift_task_create 0x100021f70, the task parked at context +0x760)
            // and runs beside the group; each naming child reads the map from
            // the task context (+0x20, 0x100027670) before its find, which is
            // the compiler's await of the async let at first use. Run 408 showed
            // the cost of the rebuilt's empty map: the original filed
            // document.pdf into Duplicates/ and the rebuilt left it in place.
            async let pairs: [URL: URL] = Duplicates.findAll(in: toRead)
            var fresh: [Proposal] = []
            var seenNow: [URL] = []
            var answered = 0
            var alreadyTidyNow = 0
            // The naming children consult the map synchronously (the find at
            // 0x100027680 runs before any read), so the parent has the map by
            // the time the first child is added: await the async let here.
            let duplicates = await pairs
            await withTaskGroup(of: (URL, Proposal).self) { group in
                while next < min(width, toRead.count) {
                    let file = toRead[next]
                    group.addTask { [tidier] in
                        if let other = duplicates[file] {
                            return (file, tidier.duplicate(file, of: other, in: url))
                        }
                        return (file, await tidier.firstAnswer(for: file, in: url, within: 60))
                    }
                    next += 1
                }
                // The binary's flush (closure #1 0x100026520) touches the
                // state through separate states accesses in a fixed order — the
                // seen union, done, alreadyTidy, then one access per proposal —
                // with no lookCloser and no settleSphere here; both come once the
                // group is drained, where pending.subtract(arriving) also runs at
                // four resumes (0x100023120, 0x100023c54, 0x1000250e0, 0x1000259cc).
                // The rebuild below writes all of it in one access; the order of
                // the observable effects is the same.
                // The flush (closure #1 0x100026520, reported from AppModel.swift
                // line 0x13 col 0x2fb): state.seen.formUnion(seen batch) (0x1000266ac,
                // the field-offset vector entry for field 14), state.done += the
                // answer count (0x100026710, +0x10), state.alreadyTidy += the seen
                // batch's count (0x10002677c, +0x20), then one states access per
                // proposal that passes the caller's test (0x1000268a8-0x1000268b8)
                // writing it into proposals and, when it moves (Proposal.moves
                // 0x1000268dc), its group into state.groups (0x1000268e0-0x1000269e0).
                func flush() {
                    guard !fresh.isEmpty || !seenNow.isEmpty else { return }
                    var state = self.state(for: url)
                    state.seen.formUnion(seenNow)
                    state.done += answered
                    state.alreadyTidy += alreadyTidyNow
                    for proposal in fresh where proposal.moves {
                        state.groups[proposal.original] = proposal.destinationFolder?.lastPathComponent
                    }
                    state.proposals.append(contentsOf: fresh)
                    state.pending.removeAll { arriving.contains($0) }
                    fresh = []
                    seenNow = []
                    answered = 0
                    alreadyTidyNow = 0
                    self.states[url] = state
                }
                // Per answer (resume (5) 0x100027ec8): the answer's count steps
                // (0x100028194), then fileExists(atPath: url.path) (0x1000281e8; a
                // missing file is passed over, 0x10002831c), then
                // Proposal.changesSomething (0x100028208): a proposal that changes
                // nothing adds its file to the seen batch (Set insert 0x1000282d8)
                // and steps its counter (0x100028308); one that changes something is
                // appended to the fresh batch (0x10002827c). A flush follows only
                // when the time since the last one is past min(fresh / 700 + 0.25, 1)
                // seconds (Date.now 0x100028334, timeIntervalSince 0x100028364, the
                // 700.0 divisor 0x1000283a4-0x1000283b0, fadd 0.25 0x1000283b8, the
                // 1.0 cap 0x1000283bc-0x1000283d8); the flush resets the fresh and
                // seen arrays (0x1000284e8/0x100028500) and the counters
                // (0x10002851c/0x100028534), then started = Date.now (0x10002853c),
                // and one more file is added for every answer (0x1000285c8 onwards).
                while let (file, proposal) = await group.next() {
                    if Task.isCancelled { group.cancelAll() }
                    answered += 1
                    if FileManager.default.fileExists(atPath: file.path) {
                        if proposal.changesSomething {
                            fresh.append(proposal)
                        } else {
                            seenNow.append(file)
                            alreadyTidyNow += 1
                        }
                    }
                    if Date.now.timeIntervalSince(started) > min(Double(fresh.count) / 700 + 0.25, 1) {
                        flush()
                        started = .now
                    }
                    if next < toRead.count {
                        let file = toRead[next]
                        group.addTask { [tidier] in
                            if let other = duplicates[file] {
                                return (file, tidier.duplicate(file, of: other, in: url))
                            }
                            return (file, await tidier.firstAnswer(for: file, in: url, within: 60))
                        }
                        next += 1
                    }
                }
                flush()
            }
            var state = self.state(for: url)
            state.pending.removeAll { arriving.contains($0) }
            state.scanning = false
            self.states[url] = state
            // Resume (5) 0x100022cac: gatherOccasions (0x100023d20), then
            // lookCloser inside withAnimation(Studio.settle) (0x100023d44-
            // 0x100023d98), then settleSphere (0x100024060).
            await self.gatherOccasions(in: url)
            withAnimation(Studio.settle) {
                self.lookCloser(in: url)
            }
            self.settleSphere(in: url)
        }
    }

    func stopScanning(_ url: URL) {
        states[url]?.scanning = false
    }
    func state(for url: URL) -> FolderState { states[url] ?? FolderState() }

    /// A download still under way: look again in 3.1 s, then every half
    /// second while the folder still has unfinished files.
    /// Evidence: (lookAgainSoon in _8EE52FBD…)(at:) 0x100020514 —
    /// `lookAgain[url]?.cancel()` (0x100020620), `lookAgain[url] = Task {
    /// … }` (0x1000207e0, the dictionary setter after); the closure
    /// (0x10004452c) sleeps `Duration.seconds(3.1)` (0x400999999999999a at
    /// 0x10004464c, ContinuousClock 0x100044668), then at each resume checks
    /// the task is still the folder's, sleeps 0.5 s (fmov 0.5 at 0x100044920/
    /// 0x100044c9c/0x100045198/0x100045548), honours isCancelled (0x1000449a0)
    /// and rescans (0x100044a58, 0x100044dd4, 0x1000452d0, 0x100045680).
    func lookAgainSoon(at url: URL) {
        lookAgain[url]?.cancel()
        lookAgain[url] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(3.1))
            guard let self else { return }
            guard await self.checkAgainIfUnfinished(url) else { return }
            self.scan(url, onlyNew: true, changed: nil)
            for _ in 0..<3 {
                try? await Task.sleep(for: .seconds(0.5))
                guard await self.checkAgainIfUnfinished(url) else { return }
                self.scan(url, onlyNew: true, changed: nil)
            }
        }
    }

    /// Whether the folder still has a download or copy-in under way, asked
    /// off the main actor. Evidence: (checkAgainIfUnfinished in _8EE52FBD…)(URL)
    /// 0x1000456a4 — `Task(priority: .utility) { FileInspector.
    /// hasUnfinishedFiles(in: url) }` (0x1000457d4 utility, closure #1
    /// 0x100045a84) awaited for its value (0x1000458bc).
    func checkAgainIfUnfinished(_ url: URL) async -> Bool {
        await Task(priority: .utility) { FileInspector.hasUnfinishedFiles(in: url) }.value
    }

    /// New arrivals in a folder (tidyArrivals(in:changed:) 0x100017520, 2 568 B,
    /// decoded whole): `guard settings.automatic` (ldrb +0x3a at 0x100017730),
    /// `access == .licensed || url == PracticeFiles.folder(for: profile)`
    /// (0x100017740-0x100017788: `tst w0, #0xff; b.eq` on tag 0 = .licensed), `let since = _automaticSince` (the Date? is
    /// nil → return at 0x100017820-0x100017840); a run already going means
    /// `_arrivalsAgain.insert(url)` and return (`_arrivalRuns[url]` find
    /// 0x1000178dc → 0x100017a6c, the Set insert 0x100017b20), the same when
    /// the folder's state is sorting (ldrb +0x50 at 0x100017a4c); otherwise
    /// `_arrivalRuns[url] = Task { … }` (isBig 0x100017b78 picks the
    /// priority, task_create 0x100017de0). The Task (closure #1 0x10003ec8c):
    /// `let arrived = await Task(priority: .userInitiated) { changed.map {
    /// FileInspector.arrivals(among: Array($0), since: since, now: .now) } ??
    /// (try? FileInspector.arrivals(in: url, since: since, now: .now)) ?? []
    /// }.value` (0x10003edd4, closures 0x10003f254: _copySequenceContents +
    /// arrivals(among:) 0x10003f39c / isOSVersionAtLeast + Date.now +
    /// arrivals(in:) 0x10003f3d0 with the error released 0x10003f3f0), then
    /// `guard let self`, `_arrivalRuns[url] = nil` (0x10003f198, x0 = 0) and
    /// `sortArrivals(arrived, in: url, since: since)` (0x10003f1e0).
    func tidyArrivals(in url: URL, changed: Set<URL>?) {
        guard settings.automatic else { return }
        // access tag 0 is .licensed (the same compare as sort's guard at
        // 0x10002ba18): run 52912626984 showed the rebuilt, licensed by the
        // harness, ignoring the demo folder's arrivals through the .unlicensed
        // reading while the original filed them.
        guard access == .licensed || url == PracticeFiles.folder(for: profile) else { return }
        guard let since = _automaticSince else { return }
        if _arrivalRuns[url] != nil {
            SortLog.note("arrivals in \(url.lastPathComponent) deferred: a run is active")
            _arrivalsAgain.insert(url)
            return
        }
        if states[url]?.sorting == true {
            SortLog.note("arrivals in \(url.lastPathComponent) deferred: the folder is sorting")
            _arrivalsAgain.insert(url)
            return
        }
        SortLog.note("arrivals in \(url.lastPathComponent): looking (\(changed?.count ?? -1) changed paths, since \(since))")
        _arrivalRuns[url] = Task { @MainActor [weak self] in
            let arrived = await Task(priority: .userInitiated) { () -> [URL] in
                if let changed {
                    return FileInspector.arrivals(among: Array(changed), since: since, now: .now)
                }
                return (try? FileInspector.arrivals(in: url, since: since, now: .now)) ?? []
            }.value
            guard let self else { return }
            self._arrivalRuns[url] = nil
            SortLog.note("arrived in \(url.lastPathComponent): \(arrived.map(\.lastPathComponent).joined(separator: ", "))")
            self.sortArrivals(arrived, in: url, since: since)
        }
    }

    /// True while a file still counts as an arrival: automatic sorting on,
    /// the run's moment not after the moment automatic sorting began, the
    /// file added since then, and neither tidied, put back nor _ignored.
    /// Evidence: (stillAnArrival in _8EE52FBD…)(_:since:) 0x10003e4dc —
    /// ldrb +0x3a at 0x10003e64c (false when off, w19 = 0 at 0x10003e7a8),
    /// `_automaticSince` (keypath 0x100600ab8 at 0x10003e660, nil → false at
    /// 0x10003e6dc), `since <= automatic` (Date.<= 0x10003e740, false →
    /// 0x10003e798 → false), `dateAdded(url)` (0x10003e750, nil → the same
    /// distantPast as 0x10003e76c) `> since` (0x10003e7ec), then
    /// `tidiedFiles.contains(url.standardizedFileURL)` (0x10003e800-0x10003e828,
    /// true → false), `putBackFiles.contains(…)` (0x10003e830-0x10003e850),
    /// `!_ignored.contains(url.path)` (keypath 0x100600bf8 at 0x10003e884,
    /// path 0x10003e8d8, Set<String>.contains 0x10003e8e4).
    func stillAnArrival(_ url: URL, since: Date) -> Bool {
        guard settings.automatic, let automatic = _automaticSince, since <= automatic else { return false }
        guard (FileInspector.dateAdded(url) ?? .distantPast) > since else { return false }
        let standard = url.standardizedFileURL
        if tidiedFiles.contains(standard) || putBackFiles.contains(standard) { return false }
        return !ignored.contains(url.path)
    }

    /// Takes the files that now have a proposal out of the pond, animated.
    /// Evidence: (settleSphere in _8EE52FBD…)(in:) 0x10002a1ec (848 B) —
    /// `deck(for: url)` (0x10002a26c), a walk over the deck's sphere files
    /// (count at 0x10002a2d0, the element stride 0x10002a310) testing each
    /// against a Set<URL> (the raw-hash lookup 0x10002a3f0-0x10002a468); a
    /// file the set does not hold is settled inside `withAnimation(
    /// Studio.settle) { … }` (0x10002a4c4-0x10002a4e4). The closure's
    /// writes are still to be decoded; the shape below keeps the pond in step
    /// with the proposals.
    func settleSphere(in url: URL) {
        var state = self.state(for: url)
        let proposed = Set(state.proposals.map(\.original))
        let settled = state.sphere.filter { !proposed.contains($0) }
        guard settled != state.sphere else { return }
        withAnimation(Studio.settle) {
            state.sphere = settled
            states[url] = state
        }
    }

    /// Automatic sorting's run for one folder (sortArrivals(in:since:)
    /// 0x10003f428, 5 256 B). Decoded whole in its sync part: the arrived
    /// files are standardized (0x10003f774) and dropped when history tidied
    /// or put them back (tidiedFiles 0x10003f624, putBackFiles 0x10003f62c,
    /// the URL equality 0x10003f8a0/0x10003faa0), when the run already
    /// handled them (`handledArrivals`, 0x10003f64c, the equality at
    /// 0x10003eac0) or when `_ignored` holds their path (path 0x10003f938,
    /// the string compare 0x10003f9bc); nothing left → return (0x10003fcf0);
    /// 10 001 or more at once is left for the user with a notice (mov w8,
    /// #0x2711 at 0x10003fcf4; the text: count.formatted() 0x10003fe40 +
    /// " files arrived in “" + lastPathComponent 0x10003fe80 + "” at once.
    /// Auto-sort leaves a batch this big for you: open the folder to sort
    /// it." 0x10003feac, into `openGroup` 0x10003fed0); `_arrivalsAgain.
    /// remove(url)` (0x10003ff88), a fresh `Tidier(settings:lessons:)`
    /// (0x1000401a4), `if showsIsland { Island.shared.working(on: kept.count) }`
    /// (ldrb +0x52 at 0x1000401dc, working 0x100040204), then `Task {
    /// @MainActor in … }` (the executor check at line 1394, 0x10003f73c).
    /// The Task (closure #2 0x1000408b0, resumes (1) 0x100040b3c, (3)
    /// 0x1000417f0, (5) 0x100043460): `let batch = UUID()` (0x100040b6c),
    /// `_arrivalRuns[url] = nil` (0x100040d48), then one rescan when the folder
    /// already has a state (`states` find 0x100040de8, `scan(url, onlyNew: true,
    /// changed: nil)` 0x100040e0c) — before any file is read; per file `await
    /// tidier.proposal(for:in:within: 180)` (0x4066… at 0x100040c08 and
    /// 0x10004262c), `handledArrivals.insert(file)` (0x100041e4c, before the
    /// tests), `Proposal.changesSomething` (0x100041ea8), `stillAnArrival`
    /// (0x100041ef0), `Organizer.apply(_:batch:settings:)` (0x10052a428,
    /// throwing); after the loop `if showsIsland, _arrivalRuns.isEmpty {
    /// Island.shared.working(on: 0) }` (0x100040e40-0x100040ea8),
    /// `saveHistory()` (0x100040ec0), `Island.shared.show([(entry, category)])`
    /// (0x100040f20, gated on showsIsland +0x52 and sendsNotifications +0x53)
    /// and `if _arrivalsAgain.remove(url) != nil { tidyArrivals(in: url,
    /// changed: nil) }` (the remove 0x100041040, the nil test 0x1000411a0, the
    /// call 0x10004120c).
    /// The kept filter has no folder test: the binary's sortArrivals
    /// (0x10003f428, 5 256 B) calls no stat — directories never arrive
    /// because both listings record regular files only (FileInspector's
    /// isFolder guards).
    private func sortArrivals(_ arrived: [URL], in url: URL, since: Date) {
        let tidied = tidiedFiles, putBack = putBackFiles
        let kept = arrived.filter { file in
            let standard = file.standardizedFileURL
            if tidied.contains(standard) || putBack.contains(standard) { return false }
            if handledArrivals.contains(file) { return false }
            return !ignored.contains(file.path)
        }
        guard !kept.isEmpty else { return }
        if kept.count >= 10_001 {
            openGroup = "\(kept.count.formatted()) files arrived in “\(url.lastPathComponent)” at once. Auto-sort leaves a batch this big for you: open the folder to sort it.".localized
            return
        }
        _arrivalsAgain.remove(url)
        let tidier = Tidier(settings: settings, lessons: lessons)
        if showsIsland { Island.shared.working(on: kept.count) }
        Task { @MainActor [weak self] in
            guard let self else { return }
            let batch = UUID()
            // The rescan comes first, once (closure #2 0x100040b3c: `_arrivalRuns[url] = nil`
            // 0x100040d48, then `states` find 0x100040de8 — the folder must already have a
            // state — and `scan(url, onlyNew: true, changed: nil)` 0x100040e0c, before
            // Island.working 0x100040ea8 and the per-file loop at resume (3) 0x1000417f0).
            // That scan stores its listing task over the folder's naming task, ending the
            // naming's reads, so the arrival run's own reads are not queued behind them;
            // the rebuilt rescanned after its applies instead (run 408: one apply per
            // arrival cycle, ~25 s apart, where the original filed all ten within seconds).
            if states[url] != nil { scan(url, onlyNew: true, changed: nil) }
            var shown: [(entry: HistoryEntry, category: FileCategory)] = []
            for file in kept {
                SortLog.note("arrival read \(file.lastPathComponent) in \(url.lastPathComponent)")
                let proposal = await tidier.proposal(for: file, in: url, within: 180)
                SortLog.note("arrival answered \(file.lastPathComponent): \(proposal.map { "\($0.newName) | \($0.category) sure=\($0.sure)" } ?? "nil")")
                // handledArrivals.insert(file) comes before the tests (0x100041e4c,
                // the Observation willSet/didSet 0x100041e0c/0x100041e88), so a run
                // started meanwhile through _arrivalsAgain skips this file; then
                // changesSomething (0x100041ea8, false → the next file at 0x100042020)
                // and stillAnArrival (0x100041ef0, false → 0x10004201c).
                handledArrivals.insert(file)
                guard let proposal, proposal.changesSomething, stillAnArrival(file, since: since) else { continue }
                let entry: HistoryEntry
                do {
                    entry = try Organizer.apply(proposal, batch: batch, settings: settings)
                } catch {
                    // A failed apply's reason goes to `message` when it differs from
                    // what is showing (0x100041f98 localizedDescription, the String
                    // compare with the message field's word at model+0x908
                    // 0x100041fa4-0x100041fd8, the store 0x100042000), then the run
                    // goes on to the next file (the error released 0x100041fe8).
                    let reason = error.localizedDescription
                    if message != reason { message = reason }
                    continue
                }
                // The entry joins the history newest first (the inlined store
                // between apply's error release at 0x100041fe8 and the weak
                // load at 0x100042090): the original's Lately list and its
                // "Nothing waiting · last sorted …" line show the auto-sorted
                // practice files, ours showed neither (run 52865325893).
                history.insert(entry, at: 0)
                shown.append((entry, proposal.category))
            }
            // The run's counter closes when no run is left (0x100040e40: showsIsland
            // ldrb +0x52; arrivalRuns.count == 0 through the key path 0x100600b00 at
            // 0x100040e74-0x100040e88; Island.shared.working(on: 0) 0x100040ea8), then
            // saveHistory (0x100040ec0).
            if showsIsland, _arrivalRuns.isEmpty { Island.shared.working(on: 0) }
            saveHistory()
            // The island is cleared with an empty list (Island.shared.show([]) at
            // 0x100040f20: the argument is __swiftEmptyArrayStorage through the
            // GOT slot 0x100756a28; gated on showsIsland +0x52 at 0x100040efc),
            // then the run's entries go on when notifications are on and the
            // profile is not a test (sendsNotifications +0x53 at 0x100040f54,
            // profile.isTest at 0x100040f78, the shown array copied at
            // 0x1000414c4-0x100041578 and handed to the relative function
            // pointer at 0x10060d048 — not yet resolved to a symbol).
            if showsIsland { Island.shared.show([]) }
            // The entries are announced, not shown on the island: the copied array
            // (0x1000414c4-0x100041578) goes to Tidy/Notifier's async closure
            // (the relative function pointer at 0x10060d048 resolves to 0x1001ee1d4,
            // between UNNotificationAttachment's init and the notification completion
            // handlers; setTitle: 0x1001ee490, setBody: 0x1001ee58c, the attachment
            // 0x1001ee5d0) — awaited in the run (the `br x1` tail at 0x1000415f8
            // is a direct async call), the rebuilt's Notifier.tidied([HistoryEntry]).
            if sendsNotifications, !profile.isTest {
                await Notifier.tidied(shown.map(\.entry))
            }
            // The run closes on its removal from _arrivalsAgain (0x100041040, the
            // key path 0x100600b68); the removal's answer is tested at 0x1000411a0
            // (`cmp w0, #1` — nil), and a folder queued again while this run was
            // busy is sorted once more (tidyArrivals(in:changed: nil) 0x10004120c).
            if _arrivalsAgain.remove(url) != nil { tidyArrivals(in: url, changed: nil) }
        }
    }

    func receive(_ urls: [URL]) {
        for url in urls where !folders.contains(url) {
            watch(url)
        }
    }
    func reviewWaitingChanges() { reviewing = states.first(where: { $0.value.pending.isEmpty == false })?.key }

    // Sorting
    /// The lessons a sort's renames teach, one per edited proposal. Evidence:
    /// (noteEdits in _8EE52FBD…)(_: [TidyCore.Proposal], in: URL) 0x10002ce1c
    /// (1592 B): `states` is read (key path 0x100600b28), `find(url)`
    /// (0x10002cf7c) and the state's `edited` dictionary (field offset
    /// vector +0x58, 0x10002d038) is walked — an empty one returns at
    /// 0x10002d064; per proposal `edited[proposal.original]` (0x10002d17c,
    /// the URL key at the proposal's start) feeds `lessons.noteRename(
    /// category: proposal.category, suggested: proposal.newName, chosen:
    /// chosen, old: proposal.original.lastPathComponent)` (0x10002d27c);
    /// the `lessons` didSet's saveLessons is inlined after it (JSONEncoder
    /// 0x10002d2b0, encode 0x10002d334, profile.searchIndex
    /// .deletingLastPathComponent().appendingPathComponent("lessons.json")
    /// 0x10002d388-0x10002d3b8, write with 0x1 = atomic 0x10002d3ec).
    func noteEdits(_ proposals: [Proposal], in url: URL) {
        guard let state = states[url], !state.edited.isEmpty else { return }
        for proposal in proposals {
            guard let chosen = state.edited[proposal.original] else { continue }
            lessons.noteRename(category: proposal.category, suggested: proposal.newName,
                               chosen: chosen, old: proposal.original.lastPathComponent)
        }
    }

    /// Applies the chosen proposals — the Sort button's whole flight. Evidence:
    /// Tidy.AppModel.sort(_: [TidyCore.Proposal], in: URL) 0x10002b6f0 (5932 B):
    ///  - `guard access == .licensed || url == PracticeFiles.folder(for:
    ///    profile) else { proOffer = ProOffer(feature: nil); return }` —
    ///    access.getter 0x10002ba18 (tag 0 = licensed → on), the practice
    ///    folder 0x10002ba34 / URL == 0x10002ba40, and the other way out
    ///    stores tag 6 into _proOffer through withMutation(\.proOffer)
    ///    (0x10002baa0-0x10002bb28; 6 is the first spare value of the
    ///    six-case Pro.Feature?, i.e. nil).
    ///  - `if let problem = Organizer.preflight(url) { message = problem;
    ///    return }` (0x10002ba70; the merged setter is fed the `message`
    ///    key path 0x100601168 at 0x10002ba80).
    ///  - `let live = proposals.filter { current.contains($0.original) }`
    ///    where `current = Set((states[url] ?? FolderState()).proposals.map(\.original))`
    ///    (the FolderState? read 0x10002bb2c-0x10002bd04, the URL copies by
    ///    Proposal stride 0x10002bd40-0x10002bd90, Set(sequence:) 0x10002be00,
    ///    the membership loop 0x10002be48-0x10002c118); `guard !live.isEmpty,
    ///    states[url]?.sorting != true` (0x10002c15c, 0x10002c1c8-0x10002c2c8).
    ///  - noteEdits(live, in: url) 0x10002c2e4; `UUID()` 0x10002c2f4;
    ///    `deck(for: url)` 0x10002c2fc; `withAnimation(Studio.settle)
    ///    { sortsStarted += 1 }` (0x10002c344, the checked + 1 on
    ///    sortsStarted at 0x10002c3bc); `Sounds.play(.brush, note: 0)`
    ///    (cue 0, 0x10002c404).
    ///  - the flight cadence from `motion` (0x10002c438-0x10002c508):
    ///    full → min(max(0.018, 2.8 / count), 0.075), quick →
    ///    min(max(0.006, 1 / count), 0.0257), off → 0; and
    ///    `deck.flightTime = motion == .full ? 0.95 : 0.55` (0x10002c528).
    ///  - `var groups = states[url]?.groups ?? [:]` (0x10002c5c4-0x10002c650,
    ///    the group dictionary at the field offset vector +0x44); for each
    ///    live proposal without a group yet: `groups[proposal.original] =
    ///    proposal.group(of: proposal.moves ? proposal.destinationFolder :
    ///    nil)` (find 0x10002c75c, moves 0x10002c780, the nil tag store
    ///    0x10002c7d0, group(of:) 0x10002c7e4, insert 0x10002c864).
    ///  - `AsyncStream<(Proposal, String, Result<HistoryEntry, Error>)>
    ///    (bufferingPolicy: .unbounded) { continuation in Task(priority:
    ///    .userInitiated) { … } }` (0x10002c9a8-0x10002ca08; closure #3
    ///    0x10002d628 with its async closure #1 0x10002d9d8 / resume
    ///    0x10002daf8): per proposal `newName = NameBuilder.sanitize(newName)`
    ///    (0x10002dbc8, an empty result skips), `guard FileManager.default.
    ///    fileExists(atPath: original.path)` else yield `(proposal, label,
    ///    .failure(TidyError.missing(original)))` (0x10002dbf0-0x10002ddbc,
    ///    TidyError metadata 0x10050934c), otherwise yield `(proposal,
    ///    groups[original] ?? "Renamed in place", Result { try Organizer.
    ///    apply(proposal, batch: batch, settings: settings) })` (0x10002de00,
    ///    the multi-payload tag stores 0x10002de1c/0x10002de34);
    ///    `continuation.finish()` 0x10002df14.
    ///  - the consumer `Task { @MainActor [weak self] in … }` (closure #4
    ///    0x10002df74; resume (1) 0x10002e2e8, (2) 0x10002e454 → next(),
    ///    (3) 0x10002e4a8 = the body and the loop exit; (4)-(11) the sleeps;
    ///    (12)-(14) the tail after 2.5 s): `pause = count < 81 ? 0.09 :
    ///    min(0.09 + count / 948, 0.3)` (0x10002e320-0x10002e37c); the
    ///    flush closure (0x100031cf8) under withAnimation(Studio.snap) drops
    ///    the landed files from `states[url]?.proposals` (0x100031e90-0x100032170)
    ///    and appends to `sorted` (0x100032240); a success appends its
    ///    entry (0x10002ed74), moves the thumbnail (Thumbnails.shared under
    ///    its NSLock 0x10002ee18-0x10002f040, closure 0x1002dbdd8) and
    ///    launches the card (`deck.launch(_, to: label)` 0x10002f054, Set
    ///    insert 0x10002f080); a failure with TidyError.missing inserts the
    ///    file into the same set (0x10002f180) and every failure is collected
    ///    as (file: proposal.original, error:) (0x10002f7c0-0x10002f0cc);
    ///    when `Date.now().timeIntervalSince(started) > pause` and entries
    ///    are waiting they go to `history` (append(contentsOf:) 0x10002f324,
    ///    batchCache = nil, fileMapCache = nil) and — count ≤ 80 — through
    ///    the snap flush (0x10002f3b8); then `if pace > 0 { try? await
    ///    Task.sleep(for: .seconds(pace)) }` (0x10002f47c-0x10002f4e0).
    ///    Exit: the rest goes to history (0x10002e53c), the ≤ 80 flush
    ///    (0x10002e868), `saveHistory()` (0x10002e968),
    ///    `coverOccasions(history.filter { $0.batch == batch && !$0.undone
    ///    })` (0x10002ea00-0x10002ee74), `if let report = UndoReport.
    ///    notSorted(failed) { message = report; Sounds.play(.attention,
    ///    note: 0) }` (0x10002ee84-0x10002eeb0); motion full → sleep 0.95 s,
    ///    quick → 0.55 s, off → none (0x10002eeb4-0x10002eee4); `if
    ///    states[url] != nil { settleSphere(in: url) }` (0x10002f5c0-0x10002f64c);
    ///    `withAnimation(Studio.settle) { states[url]?.sorting = false }`
    ///    (closure #2 0x100032bd0, the sorting byte store 0x100032cac);
    ///    `sortsFinished += 1` (0x10002f6b0-0x10002f754);
    ///    `countTowardMilestones(entries.count)` (0x10002f988);
    ///    `_arrivalsAgain.remove(url)` (0x10002fa14) then `tidyArrivals(in:
    ///    url, changed: nil)` (0x10002fba4) and `pumpCloserLooks()`
    ///    (0x10002fbb4); `Task { try? await Task.sleep(for: .seconds(0.35));
    ///    Sounds.play(.chime, note: 0) }` (closure #4 0x100032cf4, resumes
    ///    0x100032d84 / 0x100032e90); `try? await Task.sleep(for:
    ///    .seconds(2.5))` (0x10002fd14); `scan(url, onlyNew: true, changed:
    ///    nil)` (0x100031904), `if easyGoing { indexWaitsForPower = true }`
    ///    (0x100031908-0x10003194c), `refreshSearchIndex(after: 6)` (0x100031960).
    ///    OPEN: the exact loop-local arrays (five are declared at
    ///    0x10002e3d8-0x10002e3ec and reset per iteration at 0x100030338), the
    ///    flushed `sorted` mapping closure (0x100090b5c), and what the
    ///    launched Set holds for a success (entry.to is assumed).
    func sort(_ proposals: [Proposal], in url: URL) {
        guard access == .licensed || url == PracticeFiles.folder(for: profile) else {
            proOffer = ProOffer(feature: nil)
            return
        }
        if let problem = Organizer.preflight(url) {
            message = problem
            return
        }
        let current = Set((states[url] ?? FolderState()).proposals.map(\.original))
        let live = proposals.filter { current.contains($0.original) }
        guard !live.isEmpty, states[url]?.sorting != true else { return }
        noteEdits(live, in: url)
        let batch = UUID()
        let deck = deck(for: url)
        withAnimation(Studio.settle) { sortsStarted += 1 }
        Sounds.play(.brush, note: 0)
        let count = live.count
        let pace: Double
        switch motion {
        case .full: pace = min(max(0.018, 2.8 / Double(count)), 0.075)
        case .quick: pace = min(max(0.006, 1 / Double(count)), 0.0257)
        case .off: pace = 0
        }
        deck.flightTime = motion == .full ? 0.95 : 0.55
        var groups = states[url]?.groups ?? [:]
        for proposal in live where groups[proposal.original] == nil {
            groups[proposal.original] = Proposal.group(of: proposal.moves ? proposal.destinationFolder : nil)
        }
        let settings = settings
        let stream = AsyncStream<(Proposal, String, Result<HistoryEntry, Error>)>(bufferingPolicy: .unbounded) { continuation in
            Task(priority: .userInitiated) {
                var renamed = live
                renamed = renamed.map { proposal in
                    var proposal = proposal
                    proposal.newName = NameBuilder.sanitize(proposal.newName)
                    return proposal
                }
                for proposal in renamed where !proposal.newName.isEmpty {
                    guard FileManager.default.fileExists(atPath: proposal.original.path) else {
                        continuation.yield((proposal, groups[proposal.original] ?? "Renamed in place",
                                           .failure(TidyError.missing(proposal.original))))
                        continue
                    }
                    continuation.yield((proposal, groups[proposal.original] ?? "Renamed in place",
                                       Result { try Organizer.apply(proposal, batch: batch, settings: settings) }))
                }
                continuation.finish()
            }
        }
        let motion = motion
        Task { @MainActor [weak self] in
            let pause = count < 81 ? 0.09 : min(0.09 + Double(count) / 948, 0.3)
            var waiting: [HistoryEntry] = []
            var failed: [(file: URL, error: Error)] = []
            var landed: Set<URL> = []
            var started = Date.now
            func flush() {
                withAnimation(Studio.snap) {
                    self?.states[url]?.proposals.removeAll { landed.contains($0.original) }
                    landed = []
                }
            }
            for await (proposal, label, result) in stream {
                switch result {
                case .success(let entry):
                    waiting.append(entry)
                    Thumbnails.shared.moved(from: entry.from, to: entry.to)
                    deck.launch(entry.to, to: label)
                    landed.insert(entry.from)
                case .failure(let error):
                    if let tidy = error as? TidyError, case .missing = tidy { landed.insert(proposal.original) }
                    failed.append((file: proposal.original, error: error))
                }
                let elapsed = Date.now.timeIntervalSince(started)
                if elapsed > pause, !waiting.isEmpty {
                    self?.history.append(contentsOf: waiting)
                    waiting = []
                    self?.batchCache = nil
                    self?.fileMapCache = nil
                }
                if count <= 80 {
                    flush()
                    started = Date.now
                }
                if pace > 0 { try? await Task.sleep(for: .seconds(pace)) }
            }
            if !waiting.isEmpty {
                self?.history.append(contentsOf: waiting)
                self?.batchCache = nil
                self?.fileMapCache = nil
            }
            if count <= 80 { flush() }
            let entries = self?.history.filter { $0.batch == batch && !$0.undone } ?? []
            if let self {
                saveHistory()
                coverOccasions(entries)
            }
            if let report = UndoReport.notSorted(failed) {
                self?.message = report
                Sounds.play(.attention, note: 0)
            }
            switch motion {
            case .full: try? await Task.sleep(for: .seconds(0.95))
            case .quick: try? await Task.sleep(for: .seconds(0.55))
            case .off: break
            }
            if self?.states[url] != nil { self?.settleSphere(in: url) }
            withAnimation(Studio.settle) { self?.states[url]?.sorting = false }
            self?.sortsFinished += 1
            self?.countTowardMilestones(entries.count)
            self?._arrivalsAgain.remove(url)
            self?.tidyArrivals(in: url, changed: nil)
            self?.pumpCloserLooks()
            Task {
                try? await Task.sleep(for: .seconds(0.35))
                Sounds.play(.chime, note: 0)
            }
            try? await Task.sleep(for: .seconds(2.5))
            self?.scan(url, onlyNew: true, changed: nil)
            // sort's closure #4 resume (13) 0x1000318c4: the getter 0x100031908,
            // tbz 0x100031928, the store 0x10003194c, fmov 6.0 0x10003195c.
            if self?.easyGoing == true {
                self?.indexWaitsForPower = true
            } else {
                self?.refreshSearchIndex(after: 6)
            }
        }
    }

    /// History to disk, then let the journal forget what is now saved
    /// ((saveHistory in _) 0x10002b384; called from sort, sortArrivals,
    /// record, undo, setAside, split and followed). A save error becomes the
    /// message shown in the sidebar's notice.
    func saveHistory() {
        do { try profile.history.save(history) }
        catch {
            message = "File Florist couldn’t save its history: " + error.localizedDescription
            return
        }
        MoveJournal.current?.forget(savedIn: history)
        if !profile.isTest {
            CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                CFNotificationName("com.fileflorist.app.historyChanged" as CFString), nil, nil, true)
        }
    }

    /// Watch the folders (watchFolders(in:), inlined into init at 0x100015b90;
    /// its changes closure is 0x10005eb34): every event starts a main-actor
    /// Task that hands the folder and changed files to tidyArrivals.
    func watchFolders(in folders: [URL]) {
        watcher.watch(folders) { [weak self] url, changed in
            Task { @MainActor in self?.folderChanged(url, changed) }
        }
    }

    /// A watcher event: the change is folded into the folder's pending set and
    /// a two-second quiet period is awaited before anything is read, so a
    /// download that lands in pieces counts as one arrival.
    /// Evidence: (folderChanged in _8EE52FBD…)(URL, Set<URL>?) 0x100045bac
    /// (1 812 B) + closure #1 0x10005eecc (entry; resumes (1) 0x10005f020,
    /// (3) 0x10005f118, (4) 0x10005f6d8, (5) 0x10005fca4, (7) 0x10005fe38,
    /// (8), (9) 0x100060430): the `changedEverything` membership
    /// (0x100045cac), a nil change marks the folder for a full rescan
    /// (`changedEverything.insert` 0x100045d08), otherwise
    /// `changedFiles[url, default: []].formUnion(changed)` (the setter
    /// 0x100045d6c, formUnion 0x100045e7c); `_pendingChanges[url]?.cancel()`
    /// (0x100045f64) and `_pendingChanges[url] = Task { … }` (task_create
    /// 0x100046148); the closure sleeps Duration.seconds(2)
    /// (0x1bc16d674ec80000 at 0x10005f06c). Resume (3) then runs the loop the
    /// optimizer unrolled through (4), (5), (7), (8) and (9): while the
    /// folder's state is sorting (states[url] copied, `ldrb w20, [x21, #0x50]`
    /// at 0x10005f2e8) and the task is not cancelled (isCancelled 0x10005f308,
    /// tbz to the second sleep 0x10005f30c), sleep Duration.seconds(16)
    /// (0xde0b6b3a7640000 at 0x10005f568 — `ContinuousClock.now` then
    /// `advanced(by:)` at 0x10005fd00); resume (9) switches back to (5) at
    /// 0x1000608ac. Then `guard let self, !Task.isCancelled` (weakLoadStrong
    /// 0x10005f33c, isCancelled 0x10005f348), `changedEverything.contains(url)`
    /// (0x10005f390), `changes = everything ? nil : changedFiles[url]` (the
    /// retained dictionary read 0x10005f3ac-0x10005f3e8, x21 = 0 on the
    /// everything path), `changedEverything.remove(url)` (0x10005f428) and
    /// `changedFiles[url] = nil` (the subscript setter 0x10005f498); `if
    /// settings.automatic, settings.timing == .arrival { tidyArrivals(in: url,
    /// changed: changes) }` (the two \.settings accesses 0x10005f4f0/0x10005f52c,
    /// `ldrb w8, [x19, #0x3a]` / `#0x3b`, the call 0x10005f5b8); `if easyGoing
    /// { indexWaitsForPower = true } else { refreshSearchIndex(after: 15) }`
    /// (the getter 0x10005f540/0x10005f5bc, the store 0x10005f550, fmov 15.0 at
    /// 0x10005f5c4); and when `states[url] != nil` (0x10005f600-0x10005f648),
    /// `scan(url, onlyNew: true, changed: changes)` (0x10005f65c).
    func folderChanged(_ url: URL, _ changed: Set<URL>?) {
        // The watcher reports the path it was given; a folder picked in the
        // open panel can carry that path in another form (a trailing slash),
        // so folders are matched by path.
        guard folders.contains(where: { $0.path == url.path }) else {
            SortLog.note("changed \(url.path): not a watched folder (watched: \(folders.map(\.path).joined(separator: ", ")))")
            return
        }
        SortLog.note("changed \(url.lastPathComponent): \(changed?.count ?? -1) paths, everything=\(changed == nil), sorting=\(states[url]?.sorting == true), arrivalRun=\(_arrivalRuns[url] != nil)")
        if let changed {
            changedFiles[url, default: []].formUnion(changed)
        } else {
            changedEverything.insert(url)
        }
        _pendingChanges[url]?.cancel()
        _pendingChanges[url] = Task { @MainActor [weak self] in
            SortLog.note("quiet period for \(url.lastPathComponent) begins")
            try? await Task.sleep(for: .seconds(2))
            SortLog.note("quiet period for \(url.lastPathComponent) over, cancelled=\(Task.isCancelled), model=\(self != nil)")
            // A sort under way in this folder gets sixteen seconds at a time.
            while self?.states[url]?.sorting == true, !Task.isCancelled {
                SortLog.note("waiting for the sort in \(url.lastPathComponent)")
                try? await Task.sleep(for: .seconds(16))
            }
            guard let self, !Task.isCancelled else { return }
            let everything = changedEverything.contains(url)
            let changes: Set<URL>? = everything ? nil : changedFiles[url]
            changedEverything.remove(url)
            changedFiles[url] = nil
            if settings.automatic, settings.timing == .arrival {
                tidyArrivals(in: url, changed: changes)
            }
            if easyGoing {
                indexWaitsForPower = true
            } else {
                refreshSearchIndex(after: 15)
            }
            if states[url] != nil {
                SortLog.note("scanned \(url.lastPathComponent) after the change: \(changes?.count ?? -1) paths")
                scan(url, onlyNew: true, changed: changes)
            }
        }
    }

    /// Memory pressure (watchMemory 0x1000197c0): a .warning/.critical memory
    /// source on the main queue whose handler (0x10003a92c) drops the
    /// thumbnail cache (Thumbnails.release) — nothing else is released.
    func watchMemory() {
        let source = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        source.setEventHandler { Thumbnails.shared.release() }
        source.resume()
        memoryWatch = source
    }

    /// (watchForCameraCards 0x1000c1d58) two observers on the workspace's
    /// notification centre, both on the main queue: a volume mounting offers
    /// a card import (closure #1 0x1000c1f20 reads importFolder, sets
    /// importOffer, offersCameraImport and importedFromCards), unmounting
    /// (closure #2 0x1000bb65c) withdraws it. The bodies still need decoding;
    /// only the folder is recorded for now.
    func watchForCameraCards() {
        let center = NSWorkspace.shared.notificationCenter
        _ = center.addObserver(forName: NSWorkspace.didMountNotification, object: nil, queue: .main) { [weak self] note in
            MainActor.assumeIsolated {
                if let url = note.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL { self?.importFolder = url }
            }
        }
        _ = center.addObserver(forName: NSWorkspace.didUnmountNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.importFolder = nil }
        }
    }

    /// The hourly/evening runs (runScheduledTidy 0x1000184ec): only with
    /// automatic sorting on and a timing other than arrival. Hourly runs
    /// again once an hour (3600 s) has passed since "lastScheduledRun";
    /// evening runs once today's 18:00 (nextTime / first / forward) has
    /// come. A run stores the time and tidies every folder's arrivals.
    func runScheduledTidy(now: Date) {
        guard settings.automatic, settings.timing != .arrival else { return }
        let last = profile.defaults.object(forKey: "lastScheduledRun") as? Date
        let due: Date?
        if settings.timing == .hourly {
            due = last?.addingTimeInterval(3600) ?? .distantPast
        } else {
            due = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: now,
                                        matchingPolicy: .nextTime, repeatedTimePolicy: .first, direction: .forward)
        }
        guard let due, now >= due else { return }
        profile.defaults.set(now, forKey: "lastScheduledRun")
        for folder in folders { tidyArrivals(in: folder, changed: nil) }
    }

    /// One closer look per tick at a proposal that deserves it
    /// (pumpCloserLooks 0x10000ae40): with easyGoing on, nextCloserLook()
    /// hands over a (folder, proposal) to a detached .utility task running a
    /// fresh Tidier. Not decoded yet.
    func pumpCloserLooks() {}
    func sortNow(_ url: URL) async -> Int {
        let proposals = states[url]?.proposals ?? []
        sort(proposals, in: url)
        return proposals.count
    }
    func sortNow(files: [URL]) async -> Int { files.count }

    /// Where a proposal's file lands: its destination folder when the
    /// proposal names one, else the same folder under the new name.
    private static func destination(for proposal: Proposal, in url: URL) -> URL {
        let name = proposal.newName.isEmpty
            ? proposal.original.lastPathComponent
            : proposal.newName
        if let folder = proposal.destinationFolder {
            return folder.appendingPathComponent(name)
        }
        return proposal.original.deletingLastPathComponent().appendingPathComponent(name)
    }
    /// `skip(_:in:)` (0x100035d00; closure 0x100035fbc at lines 0x44a/0x44b = 1098/1099):
    /// `ignored.insert(proposal.original.path)` (path 0x100035d30; access/willSet/
    /// modify 0x100035d8c–0x100035ddc, `_Variant.insert` 0x100035df0, didSet
    /// 0x100035e1c), `profile.defaults.set(Array(ignored), forKey: "ignored")`
    /// (Array(ignored) = count + `_uninitializedCount` 0x100035e94 +
    /// `_copySequenceContents` 0x100035eac; the key is the small string "ignored" at
    /// 0x100035ef4; NSArray bridge 0x100035ee4, setObject:forKey: 0x100035f1c), then
    /// `withAnimation { states[url]?.proposals.removeAll { $0.original ==
    /// proposal.original } }` (states modify 0x10000a494, subscript modify 0x1000360e0,
    /// URL == 0x1000361a4, replaceSubrange 0x100036244).
    func skip(_ proposal: Proposal, in url: URL) {
        ignored.insert(proposal.original.path)
        profile.defaults.set(Array(ignored), forKey: "ignored")
        withAnimation { states[url]?.proposals.removeAll { $0.original == proposal.original } }
    }
    /// `rename(_:to:in:)` (0x100036438; executor check at line 0x450 = 1104): `guard let
    /// state = states[url]` (0x100036554), `let index = state.proposals.firstIndex {
    /// $0.original == proposal.original }` (URL == 0x100036710; none → return
    /// 0x100036a8c), `let found = state.proposals[index]` (copy 0x100036594);
    /// `if name == proposal.original.lastPathComponent (0x10003674c/0x100036798),
    /// found.newName != proposal.original.lastPathComponent (0x1000367cc/0x100036800)
    /// { noteKeptName(found.category) }` (0x100036824/0x10003682c); then `states` is
    /// read again (access 0x10003685c, find 0x100036884, FolderState copy 0x1000368ac)
    /// for `if states[url]?.edited[found.original] == nil` (field 18 at offset entry
    /// 0x58, find 0x100036ac0, Optional store 0x1000368e8 / tag 0x1000368fc) `{
    /// states[url]?.edited[found.original] = found.newName }` (states modify
    /// 0x100036924, subscript modify 0x100036938, newName words 0x100036970,
    /// setValue 0x1000369b4); finally `states[url]?.proposals[index].newName = name`
    /// (states modify 0x1000369f0, subscript modify 0x100036a04, the unique-buffer
    /// path 0x100036a28–0x100036a70 / `_consumeAndCreateNew` 0x100036ae8).
    func rename(_ proposal: Proposal, to name: String, in url: URL) {
        guard let state = states[url],
              let index = state.proposals.firstIndex(where: { $0.original == proposal.original }) else { return }
        let found = state.proposals[index]
        if name == proposal.original.lastPathComponent, found.newName != proposal.original.lastPathComponent {
            noteKeptName(found.category)
        }
        if states[url]?.edited[found.original] == nil {
            states[url]?.edited[found.original] = found.newName
        }
        states[url]?.proposals[index].newName = name
    }
    /// Evidence (0x100038158; the executor check names AppModel.swift line 0x477 =
    /// 1143): `lessons.noteKind(of: proposal, is: category)` 0x100038368 (the lessons
    /// didSet saves); then `_states[url]` 0x100038400 (field-offset global
    /// AppModel._states.vpWvd 0x10075e798 — private in the original) and a search of
    /// its `proposals` for `$0.original == proposal.original` (URL == 0x10003851c; none
    /// → return 0x100038540); a copy of that proposal (0x100038594) gets `category =
    /// category` (field-3 store 0x1000385a4), `destinationFolder = Tidier(settings:
    /// settings, lessons: lessons).destination(for: category, in: url, theme: nil,
    /// kind: nil)` (0x100038680 / 0x1000386b0 — w2 = 0xb and w3 = 9 are the two nil
    /// tags), `sure = true` (field 6, 0x1000386ec), `sharpens = false` (field 9,
    /// 0x1000386f4), `why = why.filter { $0.kind != .learned } + [Reason(kind:
    /// .learned, text: category.label)]` (kind-5 byte test 0x100038838, the one-element
    /// literal 0x100038714–0x100038738 with FileCategory.label, append(contentsOf:)
    /// 0x100026eac, stored into field 7 at 0x100038970); the corrected proposal is
    /// written back with assign-with-copy at the found index (0x1000389a4: src = the
    /// corrected copy, dest = &proposals[index]; the outlined routine takes (src, dest)).
    /// The tail: `state.groups[fixed.original] = Proposal.group(of: fixed.moves ?
    /// fixed.destinationFolder : nil)` — `moves` 0x1000389b8 picks between a copy of
    /// field 2 (0x1000389e8) and a `nil` store into a URL? temp (storeEnumTag
    /// 0x100038a18), `group(of:)` 0x10008c0fc, `_NativeDictionary.setValue` 0x100038a80
    /// (key = &fixed.original, value = the group) on the local state copy's `groups`
    /// (field 13, offset entry 0x44) — then `withAnimation { states[url] = state }`
    /// (closure #3 at line 0x480 = 1152; thunk 0x10009691c → the merged body
    /// 0x100038b68 shared with move's closure #4). The state is a local `var` copy
    /// (read access 0x100038400, FolderState copy 0x100038590); every edit lands on
    /// the copy and the one write-back is the animated store.
    func teach(_ proposal: Proposal, is category: FileCategory, in url: URL) {
        lessons.noteKind(of: proposal, is: category)
        guard var state = states[url],
              let index = state.proposals.firstIndex(where: { $0.original == proposal.original }) else { return }
        var fixed = state.proposals[index]
        fixed.category = category
        fixed.destinationFolder = Tidier(settings: settings, lessons: lessons)
            .destination(for: category, in: url, theme: nil, kind: nil)
        fixed.sure = true
        fixed.sharpens = false
        fixed.why = fixed.why.filter { $0.kind != .learned } + [Reason(kind: .learned, text: category.label)]
        state.proposals[index] = fixed
        state.groups[fixed.original] = Proposal.group(of: fixed.moves ? fixed.destinationFolder : nil)
        withAnimation { states[url] = state }
    }
    /// `move(_:toCard:in:) -> Bool` (0x100036afc–0x100037d2c; FolderView.swift's
    /// FolderCard drop action is its only caller). In order: `draggingInside = nil`
    /// (setter 0x10000f058); `guard card != Proposal.duplicatesFolder` (word compare
    /// 0x100036dd4 + _stringCompare 0x100036dfc → 0x100037110 returns false);
    /// `guard var state = states[url]` (read access 0x100036e88, find 0x100036ea8);
    /// `guard state.proposals.contains { (state.groups[$0.original] ??
    /// Proposal.group(of: $0.moves ? $0.destinationFolder : nil)) == card }` (closure
    /// at line 0x45c = 1116: groups find 0x100036ff0, moves 0x10003701c, group(of:)
    /// 0x100037068, compare 0x1000370a8; none matching → false at 0x1000370f4);
    /// `let wanted = Set(urls.map { $0.standardizedFileURL.path })` (closure line
    /// 0x45d = 1117: standardizedFileURL 0x100037234, path 0x10003723c, Set.init
    /// 0x1000372b8); then a loop over `state.proposals` (hash lookup 0x100037448–
    /// 0x1000374ec, path compare 0x1000374d0) that skips proposals not in `wanted`
    /// and those whose group already equals `card` (0x1000376b0), and for the rest
    /// does teach's edits with the proposal's own category — `lessons.noteKind(of:
    /// proposal, is: proposal.category)` 0x1000377ac (lessons willSet/didSet →
    /// saveLessons), `sure = true` 0x100037880, `sharpens = false` 0x100037888, `why
    /// = why.filter { $0.kind != .learned } + [Reason(kind: .learned, text:
    /// category.label)]` (0x10003788c–0x100037ae0), the write-back 0x100037b34,
    /// `state.groups[fixed.original] = card` 0x100037ba8 — setting a `moved` flag
    /// (0x100037bd0). `moved ? { withAnimation { states[url] = state } (closure #4
    /// at line 0x46a = 1130, thunk 0x1000969cc); true } : false` (0x100037c1c).
    func move(_ urls: [URL], toCard card: String, in url: URL) -> Bool {
        draggingInside = nil
        guard card != Proposal.duplicatesFolder else { return false }
        guard var state = states[url] else { return false }
        guard state.proposals.contains(where: { proposal in
            (state.groups[proposal.original]
                ?? Proposal.group(of: proposal.moves ? proposal.destinationFolder : nil)) == card
        }) else { return false }
        let wanted = Set(urls.map { $0.standardizedFileURL.path })
        var moved = false
        for index in state.proposals.indices {
            let proposal = state.proposals[index]
            guard wanted.contains(proposal.original.standardizedFileURL.path) else { continue }
            if (state.groups[proposal.original]
                ?? Proposal.group(of: proposal.moves ? proposal.destinationFolder : nil)) == card { continue }
            let category = proposal.category
            var fixed = proposal
            lessons.noteKind(of: fixed, is: category)
            fixed.sure = true
            fixed.sharpens = false
            fixed.why = fixed.why.filter { $0.kind != .learned } + [Reason(kind: .learned, text: category.label)]
            state.proposals[index] = fixed
            state.groups[fixed.original] = card
            moved = true
        }
        guard moved else { return false }
        withAnimation { states[url] = state }
        return true
    }
    /// Tags the files that exist, and says how many. Evidence 0x10002aa14:
    /// the loop over urls checks `FileManager.default.fileExists(atPath:)`
    /// (0x10002ac0c) before `FinderMarks.addTag(_:to:)` (0x10002ac30) and
    /// keeps only the ones it answered true for (the append 0x10002aca8);
    /// then message = count == 1 ? "1 file tagged “\(tag)” in Finder."
    /// (cstr 0x1006c5ca0 + "” in Finder." small string 0x10002ada4) :
    /// "\(count) files tagged “\(tag)” in Finder." (cstr 0x1006c5c80), both
    /// String(localized:) (0x10002adfc) into `message` (keyPath 0x100601168).
    func tag(_ urls: [URL], as tag: String) {
        let tagged = urls.filter {
            FileManager.default.fileExists(atPath: $0.path) && FinderMarks.addTag(tag, to: $0)
        }
        message = tagged.count == 1
            ? String(localized: "1 file tagged “\(tag)” in Finder.")
            : String(localized: "\(tagged.count) files tagged “\(tag)” in Finder.")
    }
    /// Evidence 0x10002ae44: `FinderMarks.removeTag(_:from:)` for every url
    /// (0x10002af40), then message = String(localized: "The tag “\(tag)” is
    /// off those files.") — small string "The tag “" 0x10002af60 + cstr
    /// 0x1006c5c60 (0x10002afdc).
    func untag(_ urls: [URL], tag: String) {
        for url in urls { FinderMarks.removeTag(tag, from: url) }
        message = String(localized: "The tag “\(tag)” is off those files.")
    }
    func entry(sortedTo url: URL) -> HistoryEntry? {
        history.last { $0.to == url }
    }
    // Evidence: "closure #1 @Swift.MainActor @Sendable () -> () in default
    // argument 1 of Tidy.AppModel.undo(_: Batch, then:)" (merged symbol at
    // 0x100180bf4) — `then` is an escaping closure with a default, so the
    // HistoryView BatchCard's Undo calls undo(batch) bare.
    /// Puts a batch back. Evidence: undo(_:then:) 0x100035004 (3324 B).
    ///  - `Sounds.play(.undo, note: 0)` (w0 = 4, 0x1000351e0);
    ///  - `stored = profile.history.entries(inBatch: batch.id)` (0x100035220;
    ///    the receiver is profile.history at field #1, 0x100035204);
    ///  - the count test 0x10003522c: when the store lists MORE entries than
    ///    `batch.entries`, `byID = Dictionary(uniqueKeysWithValues: batch.entries.map
    ///    { ($0.id, $0) })` (pairs 0x10003526c, storage allocate 0x1000335e4) and
    ///    `entries = stored.filter { byID[$0.id] != nil }` (subscript 0x100035678,
    ///    keep on the some tag); otherwise `entries = batch.entries` (0x1000353ac);
    ///  - `pending = entries.reversed().filter { !$0.undone && !undoing.contains($0.id) }`
    ///    (the backward loop 0x1000357d4-0x100035960: undone byte at field #5
    ///    0x100035870, the observed `undoing` read 0x1000358bc, Set.contains 0x1000358e4);
    ///  - `ids = pending.map(\.id)` (0x10003599c-0x100035a68), `undoing.formUnion(ids)`
    ///    (access 0x100035ae4, willSet 0x100035b10, formUnion 0x100035b4c, didSet 0x100035b80);
    ///  - `Task { @MainActor in … }` (Task.init(name:priority:operation:) 0x100035c90
    ///    with closure #5 0x10004fcc0 — it hops to the main executor first):
    ///      - `results = await Task.detached { pending.map { ($0, Result { try
    ///        Organizer.undo($0) }) } }.value` (the detached operation closure #1
    ///        0x1000508ec hops to the generic executor, its resume 0x100050988 builds
    ///        the pairs with Organizer.undo 0x100050a2c and the Result tags 0x100050a44/58;
    ///        Task.value awaited from 0x10004ffa4, back on main at resume (3) 0x10004fff4);
    ///      - per result (0x1000500c4-0x1000503ac): `.success(url)` → `restoredBatches.insert(
    ///        entry.batch)` (0x10005017c) and the observed `handledArrivals.insert(url)`
    ///        (willSet 0x100050228, insert 0x10005025c, didSet 0x100050288 — the keypath
    ///        is handledArrivals, 0x100600bd0); `.failure(error)` → `missing.append(entry.from)`
    ///        when the error casts to TidyError and is `.missing` (dynamicCast 0x1000502fc,
    ///        tag test 0x100050320), else `failed.append((file: entry.from, error: error))`;
    ///      - `undoing.subtract(ids)` (0x100050730, observed);
    ///      - `if !results.isEmpty { withAnimation(results.count <= 40 ? Studio.float : nil)
    ///        { … } }` (cmp #0x28 @0x100050780, Studio.float 0x100775c98, withAnimation
    ///        0x1000507e0 with closure #2 0x100050b30): for every history entry whose id is
    ///        in ids `history[index].undone = true` (the strb at 0x10005106c inside the
    ///        observed subscript setter) and `batchCache = nil; fileMapCache = nil` on
    ///        each hit (0x100051088-0x1000510a0); then `alive = Set(history.map(\.id))`
    ///        (0x10005120c), `lost = results.filter { !alive.contains($0.0.id) }`
    ///        (0x100051258-0x1000515e8) and, when non-empty, `profile.history.write(lost.map
    ///        { var e = $0; e.undone = true; return e }, alsoTo: nil, wait: false)` on
    ///        `profile.history.database?` (the nil check 0x1000517bc, write 0x1000517f8);
    ///      - `saveHistory()` (0x1000507f0), `uncoverOccasions(batch.entries)` (0x100050804),
    ///        `message = UndoReport.summary(missing: missing, failed: failed)` (0x10005080c,
    ///        the merged String? setter 0x100016d24 called with message's willSet thunk
    ///        0x100090c44), `completion()` (0x100050850).
    func undo(_ batch: Batch, then completion: @escaping @MainActor @Sendable () -> () = {}) {
        Sounds.play(.undo, note: 0)
        let stored = profile.history.entries(inBatch: batch.id)
        let entries: [HistoryEntry]
        if stored.count > batch.entries.count {
            let byID = Dictionary(uniqueKeysWithValues: batch.entries.map { ($0.id, $0) })
            entries = stored.filter { byID[$0.id] != nil }
        } else {
            entries = batch.entries
        }
        let pending = entries.reversed().filter { !$0.undone && !undoing.contains($0.id) }
        let ids = pending.map(\.id)
        undoing.formUnion(ids)
        Task { @MainActor [self] in
            let results = await Task.detached {
                pending.map { entry in (entry, Result { try Organizer.undo(entry) }) }
            }.value
            var restored = Set<UUID>()
            var missing: [URL] = []
            var failed: [(file: URL, error: Error)] = []
            for (entry, result) in results {
                switch result {
                case .success(let url):
                    restored.insert(entry.batch)
                    handledArrivals.insert(url)
                case .failure(let error):
                    if let tidy = error as? TidyError, case .missing = tidy {
                        missing.append(entry.from)
                    } else {
                        failed.append((file: entry.from, error: error))
                    }
                }
            }
            undoing.subtract(ids)
            if !results.isEmpty {
                withAnimation(results.count <= 40 ? Studio.float : nil as Animation?) {
                    for index in history.indices where ids.contains(history[index].id) {
                        history[index].undone = true
                        batchCache = nil
                        fileMapCache = nil
                    }
                    let alive = Set(history.map(\.id))
                    let lost = results.filter { !alive.contains($0.0.id) }.map(\.0)
                    if !lost.isEmpty {
                        profile.history.database?.write(lost.map { var entry = $0; entry.undone = true; return entry },
                                                     alsoTo: nil, wait: false)
                    }
                }
            }
            saveHistory()
            uncoverOccasions(batch.entries)
            message = UndoReport.summary(missing: missing, failed: failed)
            completion()
        }
    }
    /// One history row's Undo (HistoryView's closure #3 0x1000ffb74 and the
    /// selection's closure #6 0x100107578 call it). Evidence: undo(_:)
    /// 0x10004e530 (524 B) — `guard !entry.undone else { return }` (the byte
    /// read 0x10004e5c4, tbnz to the return), then `undo(Batch(id:
    /// entry.batch, date: entry.date, entries: [entry])) { … }` (the UUID
    /// and Date copied at 0x10004e5ec/0x10004e614, a one-element
    /// _ContiguousArrayStorage<HistoryEntry> 0x10004e644, the call
    /// 0x10004e6f8). Closure #1 0x10004e73c (1 916 B), after a weak self:
    /// `for folder in folders` (the loop 0x10004e9b8-0x10004e994): `guard
    /// states[folder] != nil` (find 0x10004ea30), and the folder is where
    /// the file came from — `entry.from.deletingLastPathComponent() ==
    /// folder` (0x10004ed24/0x10004ed30, else next); when a landed card of
    /// that folder is the file (`sorted.contains { $0.id == entry.to }`, the
    /// loop 0x10004ebd0-0x10004ec50 comparing HistoryEntry field 4), it
    /// leaves with `withAnimation(Studio.settle) { states[folder]?
    /// .sorted.removeAll { $0.id == entry.to } }` (closure #2 0x10004eeb8,
    /// the once token 0x10076b818 = settle); then `states[folder]?.seen.
    /// remove(entry.from)` (the modify 0x10004ed54, Set._Variant.remove
    /// 0x10004ee08) and `scan(folder, onlyNew: false, changed: nil)`
    /// (0x10004ee64).
    func undo(_ entry: HistoryEntry) {
        guard !entry.undone else { return }
        undo(Batch(id: entry.batch, date: entry.date, entries: [entry])) { [weak self] in
            guard let self else { return }
            for folder in self.folders {
                guard self.states[folder] != nil,
                      entry.from.deletingLastPathComponent() == folder else { continue }
                if self.states[folder]?.sorted.contains(where: { $0.id == entry.to }) == true {
                    withAnimation(Studio.settle) { self.states[folder]?.sorted.removeAll { $0.id == entry.to } }
                }
                self.states[folder]?.seen.remove(entry.from)
                self.scan(folder, onlyNew: false, changed: nil)
            }
        }
    }
    /// The Undo pill's action (TopBar.action closure #4 0x10011e658).
    /// Evidence: undoLastSort(in:) 0x100032f3c (2948 B).
    ///  - `states[url]` (dict find 0x100033248), `lastBatch` tag 1 → return
    ///    (getEnumTagSinglePayload 0x100033318, cmp #1 @0x1000333b8);
    ///  - `batches.first { $0.id == last }` (batches.getter 0x100033430, the
    ///    loop 0x100033454-0x100033510 calls UUID.== 0x1000334e8; exhaustion
    ///    returns at 0x100033514);
    ///  - `states[url]?.sorted` is read a second time (find 0x1000335c4, the
    ///    +0x48 word 0x10003368c) and `Set(batch.entries.map(\.to))` built
    ///    (HistoryEntry field #4, the copy loop 0x10003370c, Set.init 0x1000337ac);
    ///  - `var slots: [String: Int] = [:]` (Dictionary<String, Int>.
    ///    dictionaryLiteral over the empty storage 0x1000337c8);
    ///  - compactMap closure #2 0x100033ecc (line 1074): slot = slots[group,
    ///    default: 0], slots[group] = slot + 1 (setValue 0x100034014), nil unless
    ///    the set contains file.original (0x100034030), else (url: file.original,
    ///    group: file.group, slot: slot) — the pre-increment slot;
    ///  - `deck(for: url).flyHome(flights)` (0x10003394c / 0x100033958);
    ///  - `undo(batch) { … }` (0x100033a78) with closure #3 0x100034138, a
    ///    @MainActor @Sendable closure on a weak self: for every entry of the
    ///    batch `states[url]?.seen.remove(entry.from)` (weakLoadStrong per
    ///    iteration 0x100034260, states.modify 0x100034274, the +0x48 field
    ///    0x1000342c4, Set._Variant.remove 0x1000342d4), then
    ///    `scan(url, onlyNew: false, changed: nil)` (0x10003432c).
    func undoLastSort(in url: URL) {
        guard let state = states[url], let last = state.lastBatch,
              let batch = batches.first(where: { $0.id == last }) else { return }
        let moved = Set(batch.entries.map(\.to))
        var slots: [String: Int] = [:]
        let flights = (states[url]?.sorted ?? []).compactMap { file -> (url: URL, group: String, slot: Int)? in
            let slot = slots[file.group, default: 0]
            slots[file.group] = slot + 1
            guard moved.contains(file.original) else { return nil }
            return (url: file.original, group: file.group, slot: slot)
        }
        deck(for: url).flyHome(flights)
        undo(batch) { [weak self] in
            for entry in batch.entries {
                self?.states[url]?.seen.remove(entry.from)
            }
            self?.scan(url, onlyNew: false, changed: nil)
        }
    }
    func record(_ entries: [HistoryEntry]) { history.append(contentsOf: entries) }

    /// Runs a command from the command bar: every hit moves, named as it is,
    /// into the command's folder under the watched folder holding it (or under
    /// the file's own folder when none does). Files already in place are left
    /// alone; whatever fails is reported, one line per file.
    /// Evidence: function signature specialization <Arg[0] = Exploded> of
    /// AppModel.run(_:on:) 0x1000e2aec (Tidy/Commands.swift pool). One UUID()
    /// before the loop (0x1005f6890 at 0x1000e2de4). Per hit: folders read
    /// under Observation (keypath 0x100605740), filtered by
    /// `hit.item.id.path.hasPrefix($0.path + "/")` (0x1000e2ffc-0x1000e3048,
    /// appended 0x1000e3088-0x1000e30ec), the longest path kept (path counts
    /// 0x1000e3498/0x1000e34b4, replaced when less 0x1000e34cc); the base is
    /// that folder or hit.item.id.deletingLastPathComponent() (0x1000e32b4);
    /// appendingPathComponent(command.folder, isDirectory: true) 0x1000e3324,
    /// standardizedFileURL 0x1000e3370; skipped when it equals the file's own
    /// folder standardized (0x1000e334c, Optional.== 0x1000e33a4, equal →
    /// 0x1000e33c8 continues the loop). Proposal(original: hit.item.id,
    /// newName: lastPathComponent 0x1000e3544, destinationFolder: the target
    /// (some, 0x1000e3580), category: category ?? .other (tag 22 → 21,
    /// 0x1000e3594-0x1000e359c), summary: hit.item.summary (field offset 1,
    /// 0x1000e35a4), source: .unchanged (w7 = 2, 0x1000e35e0), amount: nil)
    /// 0x1000e35e4; Organizer.apply(_:batch:settings:) (settings through the
    /// keypath 0x1006054f0) 0x1000e366c; on success Thumbnails.shared.moved(
    /// from: hit.item.id, to: entry.to) (the closure body called with &entry.to
    /// 0x1000e3794 and the hit 0x1000e379c; movedFrom[to] = movedFrom[from] ??
    /// from, 0x1002dbfc8) and the entry appended (0x1000e37b4-0x1000e3920); on
    /// error localizedDescription (0x1005fa340) appended to a [String]
    /// (0x1000e3688-0x1000e36ec). After the loop record([HistoryEntry])
    /// 0x1000e3938; message = failed.isEmpty ? nil : failed.joined(separator:
    /// "\n") (count zero → nil 0x1000e393c-0x1000e39a0, joined 0x1000e3994
    /// with "\n" = 0xa, message.setter 0x1000e39a8); searchText = "" (the
    /// macro setter's shouldNotifyObservers branch 0x1000e39c8-0x1000e39f0 and
    /// withMutation 0x1000e3a7c); showWindow(.history) (SidebarItem tag 4 of
    /// folder/browse/insights/overview/history/fileMap/cleanup, storeEnumTag
    /// 0x1000e3aa4, wrapped in some 0x1000e3ac8, 0x1000e3ad4).
    func run(_ command: FileCommand, on hits: [SearchHit]) {
        let batch = UUID()
        var moved: [HistoryEntry] = []
        var failed: [String] = []
        for hit in hits {
            let home = folders
                .filter { hit.item.id.path.hasPrefix($0.path + "/") }
                .max { $0.path.count < $1.path.count }
            let target = (home ?? hit.item.id.deletingLastPathComponent())
                .appendingPathComponent(command.folder, isDirectory: true)
                .standardizedFileURL
            guard target != hit.item.id.deletingLastPathComponent().standardizedFileURL else { continue }
            let proposal = Proposal(original: hit.item.id,
                                    newName: hit.item.id.lastPathComponent,
                                    destinationFolder: target,
                                    category: hit.item.category ?? .other,
                                    summary: hit.item.summary,
                                    source: .unchanged,
                                    amount: nil)
            do {
                let entry = try Organizer.apply(proposal, batch: batch, settings: settings)
                Thumbnails.shared.moved(from: hit.item.id, to: entry.to)
                moved.append(entry)
            } catch {
                failed.append(error.localizedDescription)
            }
        }
        record(moved)
        message = failed.isEmpty ? nil : failed.joined(separator: "\n")
        searchText = ""
        showWindow(.history)
    }
    func clearHistory() { history.removeAll() }
    /// The sorted-file counts that earn a celebration: the six-element
    /// static array at 0x10071d5f0 (elements 0x10071d610-0x10071d638), walked
    /// from the last to the first by countTowardMilestones.
    static let milestones = [100, 500, 1000, 5000, 10000, 50000]

    /// Counts a sort's files toward the next celebration. Evidence:
    /// countTowardMilestones(_:) 0x10000f6c4 (1988 B): `guard count >= 1`
    /// (0x10000f72c); in a test profile the launch argument "milestone" in
    /// ["yes", "true", "1"] (0x10000f774-0x10000f7ec) forces the picture:
    /// `Int(exactly: LaunchArguments.number("milestone"))` (0x10000f7fc, the
    /// range check 0x10000fe1c-0x10000fe50) becomes the total from a zero
    /// base; otherwise `before = profile.defaults.object(forKey: "sorted")
    /// as? Int ?? 0` (the dynamic cast 0x10000f898, 0x10000f82c) and
    /// `total = before + count`; `profile.defaults.set(total, forKey:
    /// "sorted")` (setInteger:forKey: 0x10000fb34); then the milestones from
    /// the last (0x48) down to the first (0x20): the first one with `before <
    /// milestone && total >= milestone` (the ccmp at 0x10000fbb8) is
    /// celebrated and the function returns (0x10000fdb4):
    /// `withAnimation(Studio.settle) { milestone = n }` (closure #4
    /// 0x10000fe88, the _milestone store 0x10000ffac, key path 0x100602b70)
    /// and `Task { @MainActor [weak self] in try? await Task.sleep(for:
    /// .seconds(3.1)); withAnimation(Studio.gentle) { self?.milestone = nil
    /// } }` (closure #5 0x10000ffd8; resume (1) 0x10001006c with 3.1 s,
    /// resumes (3)/(4) 0x100010180 / 0x100010234 both reaching closure #1
    /// 0x1000102f4 — nil already → nothing, else withMutation(\.milestone) {
    /// _milestone = nil }).
    func countTowardMilestones(_ count: Int) {
        guard count >= 1 else { return }
        var before = 0
        var total = count
        if profile.isTest,
           ["yes", "true", "1"].contains(LaunchArguments.string("milestone")?.lowercased() ?? ""),
           let forced = LaunchArguments.number("milestone"), let exact = Int(exactly: forced) {
            total = exact
        } else {
            before = profile.defaults.object(forKey: "sorted") as? Int ?? 0
            total = before + count
        }
        profile.defaults.set(total, forKey: "sorted")
        for milestone in Self.milestones.reversed() where before < milestone && total >= milestone {
            withAnimation(Studio.settle) { self.milestone = milestone }
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(3.1))
                withAnimation(Studio.gentle) { self?.milestone = nil }
            }
            return
        }
    }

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
    /// Re-indexes the folders a moment from now, replacing any refresh already
    /// waiting. Evidence 0x10004c6c0: indexTask?.cancel() (0x10004c760); the
    /// task reads searchReadsInsides (0x10004c818) and the folders (the
    /// beginAccess at 0x10004c7d4) before `Task(priority: .utility)` (0x10004c834,
    /// 0x10004c9c0). The closure (0x10004ca1c, resumes 0x10004cae8…0x10004d118):
    /// `try? await Task.sleep(for: .seconds(delay))` (Duration.seconds 0x10004cb10,
    /// the error release 0x10004cc5c), `guard !Task.isCancelled` (0x10004cb88);
    /// `await searchIndex.update(folders:insides:progress:)` — called twice,
    /// each after its own isCancelled check (0x10004ccb8 / 0x10004cd78, the
    /// vtable entry at +0xe0, the same arguments 0x10004cd20 / 0x10004cde0),
    /// with a context-free progress closure (async pointer 0x100601448 →
    /// 0x10004d29c) that hops to the main actor (0x10004d38c) and sets
    /// `indexing = done >= total ? nil : (done, total)` from a weak self
    /// (0x10004d43c–0x10004d4bc); back on the main actor (resume 7
    /// 0x10004cea8): `indexing = nil` (keyPath 0x100601450), `let count =
    /// searchIndex.count` (the vtable entry at +0xd8, 0x10004ce84) and
    /// `if indexedFiles != count { indexedFiles = count }` (0x10004cf94–
    /// 0x10004cfe0), `if !searchText.isEmpty { search() }` (0x10004d034–
    /// 0x10004d044), `let items = await searchableItems()` (tail 0x10004d088),
    /// then `Task(priority: .utility) { meaning.prepare(items) }` (0x10004d234,
    /// the prepare call 0x10004d544).
    func refreshSearchIndex(after delay: Double) {
        indexTask?.cancel()
        let readsInsides = searchReadsInsides
        let folders = folders
        let index = searchIndex
        indexTask = Task(priority: .utility) { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled, let self else { return }
            await index.update(folders: folders, insides: readsInsides) { done, total in
                await MainActor.run { self.indexing = done >= total ? nil : (done, total) }
            }
            guard !Task.isCancelled else { return }
            await index.update(folders: folders, insides: readsInsides) { done, total in
                await MainActor.run { self.indexing = done >= total ? nil : (done, total) }
            }
            let count = await index.count
            self.indexing = nil
            if indexedFiles != count { indexedFiles = count }
            if !searchText.isEmpty { search() }
            let items = await searchableItems()
            Task(priority: .utility) { self.meaning.prepare(items) }
        }
    }
    /// Forgets the index and indexes again at once. Evidence: closure #1
    /// 0x10004d55c (no priority argument) runs searchIndex.clear() (the vtable
    /// entry at +0xe8, 0x10004d594 / 0x10004d5e0) off the main actor, then
    /// hops to MainActor.shared (0x10004d5f4) and calls
    /// refreshSearchIndex(after: 0) (the zero double 0x10004d644, 0x10004d648).
    func rebuildSearchIndex() {
        let index = searchIndex
        Task.detached {
            await index.clear()
            await MainActor.run { self.refreshSearchIndex(after: 0) }
        }
    }
    /// The paperwork of one file, read once and kept. Evidence: entry 0x1002133f8
    /// hops to the main actor (swift_task_switch → (1) 0x100213514); the cache
    /// lookup 0x10021355c–0x100213574 (detailCache.beginAccess + find; a hit
    /// copies the value and returns at 0x1002135a0–0x10021360c); a miss runs
    /// Task.detached(priority: .utility) 0x10021362c–0x100213788 whose closure
    /// #1 0x100214064 is `FileInspector.facts(for: url)` 0x1002140f4 →
    /// `await ContentReader.read(facts)` (tail branch to 0x1003c84cc) →
    /// `DetailReader.read(content.text, name: url.lastPathComponent)` 0x1002141d0–
    /// 0x1002141ec; `.value` is awaited ((2) 0x100213800 hops back), then
    /// (3) 0x10021384c stores `detailCache[url] = details` (subscript setter
    /// 0x1002138f0) and returns it.
    @MainActor
    func details(for url: URL) async -> KeyDetails {
        if let cached = detailCache[url] { return cached }
        let details = await Task.detached(priority: .utility) {
            let facts = FileInspector.facts(for: url)
            let content = await ContentReader.read(facts)
            return DetailReader.read(content.text, name: url.lastPathComponent)
        }.value
        detailCache[url] = details
        return details
    }
    /// What a file certainly is, read off the file itself and kept. Evidence:
    /// currentKind(for:) 0x10018b51c — a hop to the main actor (the switch at
    /// 0x10018b5dc, resume (1) 0x10018b5e0); the cache lookup
    /// 0x10018b618–0x10018b654 (kindCache.beginAccess + find<URL>; a hit
    /// answers the stored byte, 0x16 = nil included, 0x10018b64c); a miss runs
    /// Task.detached(priority: .utility) (0x10018b6b4–0x10018b828) whose closure
    /// #1 0x10018bc8c is `FileInspector.facts(for: url)` (0x10018bd20) →
    /// `await ContentReader.read(facts)` (tail branch to 0x1003c84cc) →
    /// (3) 0x10018bda8: an empty content.text answers nil (String.isEmpty at
    /// 0x10018dc0–0x10018bdd4, 0x16 at 0x10018bdf4), otherwise
    /// `Tidier.certainKind(facts, content)` (0x10018bde4); the main actor then
    /// stores `kindCache[url] = kind` (setValue(_:forKey:) 0x10018b958) and
    /// answers it (resume (3) 0x10018b8ec).
    func currentKind(for url: URL) async -> FileCategory? {
        if let cached = kindCache[url] { return cached }
        let kind = await Task.detached(priority: .utility) {
            let facts = FileInspector.facts(for: url)
            let content = await ContentReader.read(facts)
            return content.text.isEmpty ? nil : Tidier.certainKind(facts, content)
        }.value
        kindCache[url] = kind
        return kind
    }
    /// The synchronous half of a search. Evidence 0x10000c52c: searchTask?
    /// .cancel() (0x10000c640); the text trimmed of whitespacesAndNewlines
    /// (0x10000c6c4–0x10000c6e0); `answer = nil` (keyPath 0x100601588, 0x10000c71c);
    /// `command = CommandReader.read(text)` (0x10000c78c, the setter 0x10000c794).
    /// Empty text (0x10000c7f4–0x10000c804): searchResults = [] and searchUnderstood
    /// = [] (the merged array setters 0x10000c870 / 0x10000c878), searching = false
    /// (0x10000c87c–0x10000cabc), answering = false (0x10000cac4–0x10000cb20), done.
    /// Else searching = true (0x10000c808–0x10000c930). A question — no command
    /// (0x10000c968–0x10000c9bc), FileQuestions.isQuestion (0x10000cac4),
    /// settings.useAppleIntelligence (the byte at self+0x39 = settings+0x29,
    /// 0x10000c9fc) and aiStatus == .ready (the byte 0, 0x10000ca3c–0x10000ca44) — sets answering
    /// when licensed (access at 0x10000cb2c → 0x10000ce48, w20 = 1) or, otherwise,
    /// when the practice folder is among the folders (the contains 0x10000cb70–
    /// 0x10000cc1c); any other text leaves answering false (0x10000ca48); the flag
    /// is stored with or without mutation at 0x10000cc64 / 0x10000ca60. Then
    /// `searchTask = Task { … }` with a weak self (0x10000cc6c–0x10000cdf8; the
    /// nil priority → flags 0x1c00). The task body (closure #1 0x100046490 and its
    /// thirteen resumes, the rank(_:) local 0x100049c88, FileQuestions.ask in
    /// closure #2 0x100049a30, answer = … in closure #3 0x100049b14) — OPEN.
    private func search() {
        searchTask?.cancel()
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        answer = nil
        command = CommandReader.read(text)
        guard !text.isEmpty else {
            searchResults = []
            searchUnderstood = []
            searching = false
            answering = false
            return
        }
        searching = true
        if let command {
            searchUnderstood = [command.files, command.folder].filter { !$0.isEmpty }
        } else {
            searchUnderstood = []
        }
        let asks = command == nil && FileQuestions.isQuestion(text)
            && settings.useAppleIntelligence && aiStatus == .ready
        answering = asks && (access == .licensed
            || folders.contains(PracticeFiles.folder(for: profile)))
        searchTask = Task { [weak self] in
            guard let self else { return }
            let items = await self.searchableItems()
            guard !Task.isCancelled else { return }
            if self.answering {
                self.answer = await FileQuestions.ask(text, among: items, meaning: self.meaning)
            } else {
                self.searchResults = await self.rank(text, in: items)
            }
            if !Task.isCancelled { self.searching = false }
        }
    }
    /// The ranking itself. Evidence: the original's search is `find(_:show:)`
    /// async (specialization 0x100046e74 + 13 resumes; QueryReader.read(text,
    /// now: .now, calendar: .current) in resume (1) 0x100046ee8, the items
    /// fetched in a Task(priority: .userInitiated) 0x100047278, the ranking
    /// in another 0x10004849c, the `show` closure inlined as the two setters
    /// 0x10000d1c4 / 0x10000d440 in every resume). Its local `rank #1
    /// (Set<URL>)` (closure 0x100049c88, resume 0x100049cb8): the style byte
    /// at +0x48 picks `meaning.classic(items, for: text, contentMatches:,
    /// limit: 200)` (0x100049cfc, w4 = 0xc8) or `meaning.rank(items, for:
    /// query, contentMatches:, limit: 60)` (0x100049d10, w3 = 0x3c), and the
    /// hits keep only files still on disk (`FileManager.default.fileExists(
    /// atPath: hit.item.id.path)`, 0x100049d7c-0x100049db0). The content
    /// set is Spotlight's: resume (6) 0x1000475d8 stores query.understood
    /// (the searchUnderstood setter 0x1000476b8), splits the raw text on
    /// " " (0x100047704, omitting empty, map String.init 0x100047744) and
    /// awaits SpotlightSearch.files(containing:in: folders) (0x100047844 ->
    /// 0x10026188c; empty words skip the call, 0x1000477e4-0x100047848).
    private func rank(_ text: String, in items: [SearchItem]) async -> [SearchHit] {
        let query = QueryReader.read(text, now: .now, calendar: .current)
        self.searchUnderstood = query.understood
        let content = await SpotlightSearch.files(containing: text.split(separator: " ", omittingEmptySubsequences: true).map(String.init), in: folders)
        let hits = searchStyle == .classic
            ? meaning.classic(items, for: text, contentMatches: content, limit: 200)
            : meaning.rank(items, for: query, contentMatches: content, limit: 60)
        return hits.filter { FileManager.default.fileExists(atPath: $0.item.id.path) }
    }
    /// Everything a search or a question may look at. Evidence:
    /// searchableItems() 0x100048930 + resume (1) 0x100048a98 (2 316 B),
    /// (2) 0x1000493a4, (3) 0x1000493e8 (1 608 B). (1): `var known:
    /// [String: (summary: String, category: FileCategory?)] = [:]`
    /// (dictionaryLiteral 0x100048ad4); from the history, every entry not
    /// undone (field 5 at metadata+0x24, 0x100048bac) keyed by
    /// `entry.to.standardizedFileURL.path` (0x100048bec-0x100048bf4) with
    /// `summary ?? ""` (0x100048c14) and `category` (0x100048c38); then for
    /// every state's proposals (the states.values loop 0x100048e88-0x100048e64,
    /// Proposal fields 0 / 3 / 4): the same key (0x100048f0c) overwrites
    /// `known`, and an item is made per proposal — `SearchItem(url:
    /// proposal.original.standardizedFileURL, summary: url.lastPathComponent
    /// == proposal.summary ? "" : (proposal.summary as NSString).
    /// deletingPathExtension, category: proposal.category, date:
    /// FileInspector.dateAdded(url) ?? .now (0x100049090, the nil branch
    /// Date.now 0x1000490c4), folder: "", labels: [], faces: 0,
    /// largestFace: 0, text: "", tags: [], modified: .distantPast
    /// (0x1000491bc), size: 0)` (the init 0x100049200, the name test
    /// 0x10004911c-0x100049160, stringByDeletingPathExtension 0x10004917c)
    /// appended to `items` (0x10004920c-0x100049268). Then `await
    /// searchIndex.all` (the getter 0x100049324, the hop 0x100049364). (3):
    /// `let paths = Set(indexed.map(\.id.path))` (0x100049478-0x1000494f8);
    /// `items = items.filter { !paths.contains($0.id.path) }` (the loop
    /// 0x100049528-0x100049720 into a fresh array); `items += indexed`
    /// (0x100049754); then over every item (0x1000497a0-0x100049978): `if
    /// let info = known[item.id.path]` (the find 0x100049800) — a non-empty
    /// summary replaces the item's (0x100049848-0x100049898, the store
    /// 0x1000498d4) and a non-nil category its category (the 0x16 test
    /// 0x10004991c, the store 0x100049954).
    func searchableItems() async -> [SearchItem] {
        var known: [String: (summary: String, category: FileCategory?)] = [:]
        for entry in history where !entry.undone {
            known[entry.to.standardizedFileURL.path] = (entry.summary ?? "", entry.category)
        }
        var items: [SearchItem] = []
        for state in states.values {
            for proposal in state.proposals {
                known[proposal.original.standardizedFileURL.path] = (proposal.summary, proposal.category)
                let url = proposal.original.standardizedFileURL
                let summary = url.lastPathComponent == proposal.summary
                    ? "" : (proposal.summary as NSString).deletingPathExtension
                items.append(SearchItem(url: url, summary: summary, category: proposal.category,
                                        date: FileInspector.dateAdded(url) ?? .now, folder: "", labels: [], faces: 0,
                                        largestFace: 0, text: "", tags: [], modified: .distantPast, size: 0))
            }
        }
        let indexed = await searchIndex.all
        let paths = Set(indexed.map(\.id.path))
        items.removeAll { paths.contains($0.id.path) }
        items += indexed
        for index in items.indices {
            guard let info = known[items[index].id.path] else { continue }
            if !info.summary.isEmpty, info.summary != items[index].summary { items[index].summary = info.summary }
            if let category = info.category { items[index].category = category }
        }
        return items
    }
    /// The files the insights are read from, newest first. Evidence:
    /// insightFiles(withDetails:) 0x1001894d8 (320 B) + resumes (2) 0x10018968c
    /// (3236 B), (4) 0x10018a37c (2176 B), (6) 0x10018ac40 (2268 B).
    /// (2): `var items = await searchableItems()` (tail call at 0x100189930)
    /// sorted by date, newest first (closure #1: SearchItem.date > date,
    /// Date.> 0x1001a0360); `var names: [String: String] = [:]`
    /// (dictionaryLiteral 0x100189724) filled from every state's proposals,
    /// `names[proposal.original.standardizedFileURL.path] = proposal.summary`
    /// (0x1001898d0–0x1001899fc); the static set 0x100722848 = [0, 1, 2, 3, 4,
    /// 5, 6, 8] = invoice, receipt, bankStatement, taxDocument, contract,
    /// idDocument, ticket, studyMaterial (Set literal 0x100189a4c) and two
    /// empty [FileCategory: Int] budgets (0x100189a60 / 0x100189a6c); an empty
    /// answer array with reserveCapacity(items.count) (0x100189a88). Per item
    /// (0x100189b3c–0x100189b94): with details on and a category (byte 0x16 is
    /// nil) in the set or .document (9), the first budget lets at most 400
    /// kinds be read (`cmp #0x18f; b.gt` 0x100189b8c); the budget is stepped
    /// (0x10018a0f4–0x10018a14c) and `category = await currentKind(for:
    /// item.url) ?? item.category` (0x10018a194, `csel` on 0x16 at
    /// 0x10018a3a8). A category in the set (0x100189bbc / 0x10018a3d0, the
    /// `== .document` arm is gone) then takes `detailCache[item.url]`
    /// (0x100189ca8 / 0x10018a4c0; a hit copies the KeyDetails out); on a miss
    /// only a details-on pass with the second budget under 400 reads the file
    /// (0x100189d28–0x100189d60, 0x10018a81c–0x10018a858, the step
    /// 0x10018a198–0x10018a27c, `await details(for: item.url)` 0x10018a2e8).
    /// Each item becomes `InsightFile(url: item.id, category: category, date:
    /// item.date, size: item.size, folder: item.folder, details: read,
    /// suggestedName: names[item.id.path])` (0x100189d84–0x100189ed0,
    /// 0x10018a558–0x10018a698); the result is the array (0x10018a04c).
    func insightFiles(withDetails details: Bool) async -> [InsightFile] {
        var items = await searchableItems()
        items.sort { $0.date > $1.date }
        var names: [String: String] = [:]
        for state in states.values {
            for proposal in state.proposals {
                names[proposal.original.standardizedFileURL.path] = proposal.summary
            }
        }
        let papers: Set<FileCategory> = [.invoice, .receipt, .bankStatement, .taxDocument,
                                         .contract, .idDocument, .ticket, .studyMaterial]
        var kinds: [FileCategory: Int] = [:]
        var reads: [FileCategory: Int] = [:]
        var files: [InsightFile] = []
        files.reserveCapacity(items.count)
        for item in items {
            var category = item.category
            if details, let kind = category, papers.contains(kind) || kind == .document,
               kinds[kind, default: 0] < 400 {
                kinds[kind, default: 0] += 1
                category = await currentKind(for: item.id) ?? kind
            }
            var read: KeyDetails?
            if let kind = category, papers.contains(kind) {
                read = detailCache[item.id]
                if read == nil, details, reads[kind, default: 0] < 400 {
                    reads[kind, default: 0] += 1
                    read = await self.details(for: item.id)
                }
            }
            files.append(InsightFile(url: item.id, category: category, date: item.date,
                                    size: item.size, folder: item.folder, details: read,
                                    suggestedName: names[item.id.path]))
        }
        return files
    }
    /// Evidence 0x1000dec6c: access(\.settings) → willSet(\.settings) → the 46-byte
    /// settings copy's rules buffer grown and `suggestion.rule` copied in at
    /// index count (0x1000dedb4–0x1000dedf8) → stored back → settingsChanged()
    /// 0x10000418c → didSet(\.settings) 0x1000deecc. Nothing else.
    func adopt(_ suggestion: RuleSuggestion) {
        settings.rules.append(suggestion.rule)
    }
    /// Evidence 0x1000def38: `profile.defaults` (field-offset global
    /// AppModel.profile.vpWvd 0x100775b28, first field) stringArray(forKey:
    /// "dismissedRules") (0x1000defa0) bridged or [] 0x100756a28, the one-element
    /// literal [suggestion.rule.text] appended (swift_initStackObject 0x1000def fc,
    /// append(contentsOf:) 0x1000df038), bridged to NSArray and written back with
    /// setObject(_:forKey:) 0x1000df078 under the same key.
    func dismiss(_ suggestion: RuleSuggestion) {
        var dismissed = profile.defaults.stringArray(forKey: "dismissedRules") ?? []
        dismissed += [suggestion.rule.text]
        profile.defaults.set(dismissed, forKey: "dismissedRules")
    }

    // Answers & commands
    func explain(_ url: URL) { explaining = Explanation(id: UUID(), url: url, entry: nil, proposal: nil) }
    func lookCloser(in url: URL) { }
    /// SearchView's "Look for Separate Documents…". Evidence: lookForDocuments(in:)
    /// 0x100057b10 (1 464 B) + closure #1 0x1000580c8 + resume (2) 0x1000581f8:
    /// `if let inside = lookingInside, inside != url { return }` (the two
    /// Optional<URL> tag reads 0x100057d44/0x100057d74, URL == 0x100057e50,
    /// the return at 0x100057de8 — a second look at another file is refused,
    /// the same file goes on); `lookingInside = url` (setter 0x100057ee0);
    /// `Task { let parts = await PDFSplitter.parts(of: url); lookingInside =
    /// nil; if parts.count >= 2 { splitOffer = SplitOffer(id: UUID(), url:
    /// url, parts: parts) } else { message = "“\(url.lastPathComponent)”
    /// looks like one document." } }` — the await is a tail call at
    /// 0x100058188, the count test `cmp x8, #2; b.lo` at 0x100058260, the
    /// SplitOffer store (UUID at +0, url at field 1, parts at field 2,
    /// 0x10005827c-0x1000582ac) through withMutation(\.splitOffer)
    /// (0x1006027a8), the message through the merged setter 0x100016d24 fed
    /// the \.message key path (0x100601168) with "“" (the small string at
    /// 0x100058394), lastPathComponent and "” looks like one document."
    /// (0x1006c5cc0).
    func lookForDocuments(in url: URL) {
        if let inside = lookingInside, inside != url { return }
        lookingInside = url
        Task {
            let parts = await PDFSplitter.parts(of: url)
            lookingInside = nil
            if parts.count >= 2 {
                splitOffer = SplitOffer(id: UUID(), url: url, parts: parts)
            } else {
                message = "“\(url.lastPathComponent)” looks like one document."
            }
        }
    }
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
    /// True while any folder is sorting, an undo is running or an arrival
    /// batch is being tidied. Evidence: the getter 0x100038dcc — `!undoing
    /// .isEmpty` (keyPath 0x100601718, 0x100038e9c), `|| !_arrivalRuns.isEmpty`
    /// (0x100038ef0), `|| states.values.contains { $0.sorting }` (the value
    /// loop 0x100038fc0–0x100038fe4, the byte at +0x50 of FolderState).
    private var busyMoving: Bool {
        !undoing.isEmpty || !_arrivalRuns.isEmpty || states.values.contains { $0.sorting }
    }
    /// The background tick's lesson from the user's own Finder moves. Evidence
    /// 0x1000192e0: `guard !busyMoving` (0x1000193cc); the cutoff is
    /// Date.now − 30 days (0xc143c68000000000 = −2592000, 0x1000193e0–0x1000193f8);
    /// `history.suffix(600).filter { $0.date > cutoff && !$0.undone && $0.fileID
    /// != nil }` (the 600 at 0x10001958c, the date test 0x100019650, undone =
    /// field #5 at metadata+0x24 0x100019658, fileID's nil tag = the byte at
    /// entry + 8 + field #11 0x100019664–0x100019674); empty → return
    /// (0x1000194c4); `Task.detached(priority: .utility)` (0x1000194d0 — its
    /// closure captures no MainActor.shared, unlike refreshSearchIndex's, and
    /// the task flags 0x1000 lack the 0x0c00 of an actor-isolated task) with a
    /// weak self (0x10001951c). Its closure #2 (0x1000390b8, resume 0x100039178) walks
    /// the entries: skip when the file still sits at `to` (fileExistsAtPath:
    /// 0x100039288), else `Organizer.whereIsNow(entry)` (0x1000392b0) and skip
    /// when nil or when `now.path.contains("/.Trash/")` (the small string
    /// 0x1000392f0, 0x10003932c); the rest collect as (id: entry.id, now:)
    /// (0x10003936c–0x10003941c) and go to followed(_:) on the main actor
    /// (0x100039578) when non-empty and self is alive (0x100039478–0x100039498).
    func learnFromYourChanges() {
        guard !busyMoving else { return }
        let cutoff = Date.now.addingTimeInterval(-30 * 24 * 60 * 60)
        let recent = history.suffix(600).filter { $0.date > cutoff && !$0.undone && $0.fileID != nil }
        guard !recent.isEmpty else { return }
        Task.detached(priority: .utility) { [weak self] in
            var moved: [(id: UUID, now: URL)] = []
            for entry in recent {
                guard !FileManager.default.fileExists(atPath: entry.to.path),
                      let now = Organizer.whereIsNow(entry), !now.path.contains("/.Trash/") else {
                    continue
                }
                moved.append((id: entry.id, now: now))
            }
            guard !moved.isEmpty, let self else { return }
            // The original hops to the main actor here (0x100039504); the rebuilt
            // package has no default main-actor isolation, so the call is plain.
            self.followed(moved)
        }
    }
    /// What each hand move teaches. Evidence 0x1000395f0: `guard !busyMoving`
    /// (0x100039808); a local copy of lessons (the stack copy 0x100039810–
    /// 0x100039934); for every move the history entry with that id
    /// (`history.firstIndex { $0.id == move.id }`, UUID == 0x100039a9c; none →
    /// next), skipped when undone (0x100039b28) or when the file still sits at
    /// `to` (fileExistsAtPath: 0x100039bdc). Back where it came from
    /// (`now.deletingLastPathComponent().standardizedFileURL ==
    /// entry.from.…`, field #3 at metadata+0x1c, 0x100039c70–0x100039cd8) →
    /// `history[index].undone = true` (0x100039da4) and on. Else
    /// `history[index].to = now` (0x100039e14–0x100039ed8); `let category =
    /// entry.category ?? .other` (the nil payload 0x16 → 0x15, 0x100039f2c–
    /// 0x100039f38); a renamed file (`deletingPathExtension().lastPathComponent`
    /// differs, 0x100039f54–0x100039fec) → `learned.noteRename(category:suggested:
    /// old.lastPathComponent, chosen: now.lastPathComponent, old:
    /// entry.from.lastPathComponent)` (0x10003a04c); a different folder
    /// (0x10003a068–0x10003a114) → the first watched folder holding it
    /// (`now's parent hasPrefix(folder.path + "/")`, 0x10003a1b0–0x10003a2ac;
    /// none → next), the folder's name being the parent path past the watched
    /// folder's (`dropFirst(count + 1)` 0x10003a370, split on "/" 0x10003a3f0,
    /// first or ""), then: the category whose settings.folderName(for:) equals
    /// that name (the allCases loop 0x10003a470–0x10003a598) — if it is another
    /// category than the entry's (0x10003a5d8) `noteKind(of: Proposal(original:
    /// now, newName: now.lastPathComponent, destinationFolder: parent, category:
    /// placed, source: .unchanged), is: placed)` (0x10003a790 / 0x10003a7a4);
    /// otherwise, when the name is not the entry category's own folder
    /// (0x10003a634–0x10003a6a4), `notePlace(of: now, category: category,
    /// folder: name)` (0x10003a6c4). After the loop `if learned != lessons {
    /// lessons = learned }` (the compare 0x10003a884, the setter 0x10003a8d0)
    /// and saveHistory() (0x10003a8d8).
    private func followed(_ moved: [(id: UUID, now: URL)]) {
        guard !busyMoving else { return }
        var learned = lessons
        for move in moved {
            guard let index = history.firstIndex(where: { $0.id == move.id }) else { continue }
            let entry = history[index]
            guard !entry.undone, !FileManager.default.fileExists(atPath: entry.to.path) else { continue }
            let parent = move.now.deletingLastPathComponent().standardizedFileURL
            if parent == entry.from.deletingLastPathComponent().standardizedFileURL {
                history[index].undone = true
                continue
            }
            history[index].to = move.now
            let category = entry.category ?? .other
            let old = entry.to
            if old.deletingPathExtension().lastPathComponent != move.now.deletingPathExtension().lastPathComponent {
                learned.noteRename(category: category, suggested: old.lastPathComponent,
                                   chosen: move.now.lastPathComponent, old: entry.from.lastPathComponent)
            }
            guard parent != old.deletingLastPathComponent().standardizedFileURL,
                  let folder = folders.first(where: { parent.path.hasPrefix($0.standardizedFileURL.path + "/") }) else {
                continue
            }
            let root = folder.standardizedFileURL.path
            let name = String(parent.path.dropFirst(root.count + 1))
                .split(separator: "/", omittingEmptySubsequences: true).first.map(String.init) ?? ""
            if let placed = FileCategory.allCases.first(where: { settings.folderName(for: $0) == name }),
               placed != category {
                let proposal = Proposal(original: move.now, newName: move.now.lastPathComponent,
                                        destinationFolder: parent, category: placed, source: .unchanged)
                learned.noteKind(of: proposal, is: placed)
            } else if settings.folderName(for: category) != name {
                learned.notePlace(of: move.now, category: category, folder: name)
            }
        }
        if learned != lessons { lessons = learned }
        saveHistory()
    }

    // Cleanup
    /// Evidence 0x100054100: `guard !lookingForCleanup` (ldrb/tbnz on the
    /// _lookingForCleanup offset 0x10075e9b8), the flag set through the
    /// registrar (0x10075e9e8), then Task { } (closure #1 0x1000543f0) with an
    /// inner Task.detached (0x100054718) that reads defaultApplicationFolders
    /// (0x100383770), makes Date() and calls suggestions(in:applications:now:)
    /// 0x1003837b0; the result lands in `cleanup` (closure #2 0x1000547f0) and
    /// the flag drops.
    func findCleanup() {
        guard !lookingForCleanup else { return }
        lookingForCleanup = true
        Task {
            let items = await Task.detached {
                Cleanup.suggestions(in: self.folders, applications: Cleanup.defaultApplicationFolders, now: Date())
            }.value
            self.cleanup = items
            lookingForCleanup = false
        }
    }
    /// Evidence 0x100055c4c: a UUID for the batch, then per item — toTrash:
    /// FileManager.default.trashItem(at:resultingItemURL:) (0x1000560d0) and
    /// the bridged resulting URL (0x100056104); otherwise the holding folder
    /// (`folders.first { item.url.path.hasPrefix($0.path + "/") } ?? item.url.
    /// deletingLastPathComponent()`, 0x10005623c-0x100056320) + "Old files"
    /// (0x10038371c) made with createDirectory(…withIntermediateDirectories:),
    /// NameBuilder.uniqueURL(for:ignoring:) (0x100514124) on the moved name
    /// and moveItem(at:to:) (0x100056564). Each move appends a HistoryEntry
    /// with `summary: item.explanation` (0x1003830a4 → 0x100528f40); the rows
    /// go to the top of `history` and the items leave `cleanup`.
    func setAside(_ items: [CleanupItem], toTrash: Bool) {
        let batch = UUID()
        var rows: [HistoryEntry] = []
        for item in items {
            var destination = item.url
            if toTrash {
                // macOS signature: resultingItemURL: AutoreleasingUnsafeMutablePointer<NSURL?>
                // (CI 52464133249 rejected a URL pointer).
                var trashed: NSURL?
                guard (try? FileManager.default.trashItem(at: item.url, resultingItemURL: &trashed)) != nil else { continue }
                destination = trashed as URL? ?? destination
            } else {
                let home = folders.first { item.url.path.hasPrefix($0.path + "/") } ?? item.url.deletingLastPathComponent()
                let folder = home.appendingPathComponent(Cleanup.folderName, isDirectory: true)
                try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let target = NameBuilder.uniqueURL(for: folder.appendingPathComponent(item.url.lastPathComponent), ignoring: nil)
                guard (try? FileManager.default.moveItem(at: item.url, to: target)) != nil else { continue }
                destination = target
            }
            rows.append(HistoryEntry(batch: batch, date: .now, from: item.url, to: destination, summary: item.explanation))
        }
        history.insert(contentsOf: rows, at: 0)
        cleanup.removeAll { items.contains($0) }
    }
    /// Same shape as findCleanup (0x100055330): the detached part keeps the
    /// photos (`BestShot.isPhoto` 0x1000553e8, `!FileSafety.isPlaceholder`
    /// 0x1000553f4) out of Cleanup.files(in:) and groups them with
    /// BestShot.sets(among:limit:) at limit 800 (mov w1, #0x320 @0x1000554e8).
    func findSimilarPhotos() {
        guard !lookingForSimilar else { return }
        lookingForSimilar = true
        Task {
            let groups = await Task.detached {
                let photos = Cleanup.files(in: self.folders).filter { BestShot.isPhoto($0) && !FileSafety.isPlaceholder($0) }
                return await BestShot.sets(among: photos, limit: 800)
            }.value
            self.similar = groups
            lookingForSimilar = false
        }
    }
    /// Evidence 0x1000559dc: the others become CleanupItems with
    /// `.alike(best: photos.best.lastPathComponent)` and size 0 (str xzr),
    /// go through setAside(_:toTrash: true) (0x100055bc8) and the group leaves
    /// `similar` inside withAnimation (0x100055c10).
    func keepBest(_ photos: SimilarPhotos) {
        let best = photos.best.lastPathComponent
        setAside(photos.others.map { CleanupItem(url: $0, reason: .alike(best: best), size: 0) }, toTrash: true)
        withAnimation { similar.removeAll { $0 == photos } }
    }
    /// Closure #1 at 0x100056d2c: withAnimation { similar.removeAll { $0 == photos } }.
    /// Evidence: no keepAll symbol survives (fully inlined into SimilarRow's
    /// button action 0x1000ccf58): the best shot joins `keptTogether`
    /// (keyPath read 0x10075e9d0, one _Variant.insert of the set's first URL),
    /// then withAnimation(Studio.settle, 0x100775c90) around
    /// `similar.removeAll { $0 == photos }` — the one closure that kept its
    /// symbol (0x100056d2c, partial apply forwarder 0x1000d17ec).
    func keepAll(_ photos: SimilarPhotos) {
        keptTogether.insert(photos.best)
        withAnimation(Studio.settle) { similar.removeAll { $0 == photos } }
    }
    /// The split sheet's confirm. Evidence: split(_:) 0x100058434 (3 800 B):
    /// `splitOffer = nil` first (withMutation(\.splitOffer) 0x100058780); `let
    /// made = try PDFSplitter.split(offer.url, into: offer.parts)` (0x1000587b4,
    /// the error path at 0x100059118 → `message = error.localizedDescription`
    /// through the merged setter 0x100016d24); the parts stay where they were
    /// written — what moves is the ORIGINAL: its folder is the watched folder
    /// containing it (`offer.url.path.hasPrefix(folder.path + "/")` over
    /// folders, 0x100058844-0x10005897c) or else its own parent
    /// (deletingLastPathComponent 0x1000589c4), `<that>/Cleanup.folderName`
    /// (0x100058a90-0x100058ab4, isDirectory: true) is created
    /// (createDirectoryAtURL:withIntermediateDirectories: 0x100058b04) and
    /// the PDF moves to `NameBuilder.uniqueURL(for: cleanup.appendingPathComponent(
    /// offer.url.lastPathComponent), ignoring: nil)` (0x100058b44-0x100058b90,
    /// moveItemAtURL:toURL: 0x100058c04) — one move, no loop over `made` (the
    /// only back-edges in the function are the folders loop and the scan
    /// loop); `history.append(HistoryEntry(id: UUID(), batch: UUID(), date:
    /// .now, from: offer.url, to: to, summary: "Split into \(made.count)
    /// documents"))` (UUIDs 0x100058c44/0x100058c54, Date.now 0x100058c64,
    /// the small strings 0x100058cdc/0x100058d1c, the init 0x100058d80 with
    /// every optional nil: noted tag 2, category 0x16, amount/fileID/device
    /// zero), saveHistory() 0x100058ed8; `for folder in folders where states
    /// [folder] != nil && offer.url.path.hasPrefix(folder.path + "/") { scan(
    /// folder, onlyNew: false, changed: nil) }` (0x100058f3c-0x10005905c);
    /// `NSWorkspace.shared.activateFileViewerSelecting(made)` (0x1000591dc);
    /// `if easyGoing { indexWaitsForPower = true } else { refreshSearchIndex(
    /// after: 2.0) }` (0x1000591f0-0x100059248).
    func split(_ offer: SplitOffer) {
        splitOffer = nil
        do {
            let made = try PDFSplitter.split(offer.url, into: offer.parts)
            let base = folders.first { offer.url.path.hasPrefix($0.path + "/") }
                ?? offer.url.deletingLastPathComponent()
            let cleanup = base.appendingPathComponent(Cleanup.folderName, isDirectory: true)
            try FileManager.default.createDirectory(at: cleanup, withIntermediateDirectories: true)
            let to = NameBuilder.uniqueURL(for: cleanup.appendingPathComponent(offer.url.lastPathComponent),
                                           ignoring: nil)
            try FileManager.default.moveItem(at: offer.url, to: to)
            history.append(HistoryEntry(id: UUID(), batch: UUID(), date: .now, from: offer.url, to: to,
                                        summary: "Split into \(made.count) documents"))
            saveHistory()
            for folder in folders where states[folder] != nil && offer.url.path.hasPrefix(folder.path + "/") {
                scan(folder, onlyNew: false, changed: nil)
            }
            NSWorkspace.shared.activateFileViewerSelecting(made)
            if easyGoing { indexWaitsForPower = true } else { refreshSearchIndex(after: 2.0) }
        } catch {
            message = error.localizedDescription
        }
    }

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

    /// Evidence (0x100239ed4): true when the feature is AVAILABLE — licensed
    /// (access tag 0 → `mov w0,#1`), or unlicensed while the Practice folder
    /// (PracticeFiles.folder(for: profile), 0x1002359f4) is among `folders`
    /// (the == loop 0x10023a010-34); otherwise it posts the offer —
    /// `withMutation(\.proOffer) { proOffer = ProOffer(feature: feature) }`
    /// (closure #1 in proOffer.setter 0x10000be10) — and returns false.
    func needsPro(_ feature: Pro.Feature?) -> Bool {
        if access == .licensed { return true }
        let practice = PracticeFiles.folder(for: profile)
        if folders.contains(practice) { return true }
        proOffer = ProOffer(feature: feature)
        return false
    }

    /// Evidence (0x10000418c-0x100004d34), in order:
    ///  1. `if let data = try? JSONEncoder().encode(settings) { profile.defaults
    ///     .set(data, forKey: "settings") }` (small string "settings",
    ///     setObject:forKey: at 0x1000043f4).
    ///  2. `let changed = TidySettings.differing(from, settings)`; `if
    ///     !changed.isSubset(of: chosenSettings)` (0x1000044a8) →
    ///     `chosenSettings.formUnion(changed)` + `profile.defaults.set(
    ///     chosenSettings.sorted(), forKey: "chosenSettings")` (0x10000462c).
    ///  3. `if settings.automatic, !from.automatic, !needsPro(.autoSort)` (the ldrb
    ///     [self+0x3a] / [from+0x2a] pair, needsPro with w0 = 0 at 0x10000468c/0x100004694 —
    ///     `.autoSort`, since `Pro.Feature?` encodes `.none` as 6, its first spare value) →
    ///     `settings.automatic = false` (strb wzr at 0x100004a60 inside
    ///     willSet/didSet(\.settings)) and return.
    ///  4. `if settings.automatic != from.automatic` (0x1000046d8) →
    ///     `_automaticSince = settings.automatic ? Date.now : nil` (Date.now
    ///     0x10000472c, setter 0x100004770) + `profile.defaults.set(…, forKey:
    ///     "_automaticSince")` (0x100004864; nil → setObject:nil).
    ///  5. `if settings.automatic, sendsNotifications ([self+0x53]), !profile.
    ///     isTest (Profile+0x1c)` → `Task { try? await
    ///     UNUserNotificationCenter.current().requestAuthorization(options:
    ///     [.alert, .sound]) }` (closure #1 () async 0x100060bc4, AppModel.swift
    ///     line 121; options 6 at 0x100060d80).
    ///  6. a copy of settings with automatic/timing/tagsFiles/notesForSpotlight
    ///     taken back from `from` (0x100004bb4-0x100004bc4); if it still !=
    ///     from (0x100004bec) → `for folder in states.keys { scan(folder,
    ///     onlyNew: false, changed: nil) }` (0x100004cd0).
    private func settingsChanged(from oldValue: TidySettings) {
        if let data = try? JSONEncoder().encode(settings) {
            profile.defaults.set(data, forKey: "settings")
        }
        let changed = TidySettings.differing(oldValue, settings)
        if !changed.isSubset(of: chosenSettings) {
            chosenSettings.formUnion(changed)
            profile.defaults.set(chosenSettings.sorted(), forKey: "chosenSettings")
        }
        if settings.automatic, !oldValue.automatic, !needsPro(.autoSort) {
            settings.automatic = false
            return
        }
        if settings.automatic != oldValue.automatic {
            _automaticSince = settings.automatic ? Date.now : nil
            if let since = _automaticSince {
                profile.defaults.set(since as NSDate, forKey: "automaticSince")
            } else {
                profile.defaults.set(nil, forKey: "automaticSince")
            }
        }
        if settings.automatic, sendsNotifications, !profile.isTest {
            Task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) }
        }
        var rest = settings
        rest.automatic = oldValue.automatic
        rest.timing = oldValue.timing
        rest.tagsFiles = oldValue.tagsFiles
        rest.notesForSpotlight = oldValue.notesForSpotlight
        if rest != oldValue {
            for folder in states.keys { scan(folder, onlyNew: false, changed: nil) }
        }
    }
    /// A key arrived: when the practice folder is not among the folders, the
    /// welcome shows again — on page 1 if a tour is running (so the lesson
    /// ends into "choose folders"), else back from page 1 to page 0. Evidence
    /// 0x10023b054: folders.filter { $0 == PracticeFiles.folder(for: profile) }
    /// (the inlined folder(for:) 0x10023b1ac–0x10023b2b8, the == 0x10023b314,
    /// appends 0x10023b3c0 — no early exit, a filter) with .isEmpty at
    /// 0x10023b41c; then `tour == nil` (tag 0xb, 0x10023b46c): `if
    /// welcomePage == 1 { welcomePage = 0; welcomed = false }` (0x10023b474,
    /// 0x10023b4d0, 0x10023b4e4); else chooseFoldersAfterLesson = true
    /// (0x10023b4f4–0x10023b554).
    func keyArrived() {
        if folders.filter({ $0 == PracticeFiles.folder(for: profile) }).isEmpty {
            if tour == nil {
                if welcomePage == 1 {
                    welcomePage = 0
                    welcomed = false
                }
            } else {
                chooseFoldersAfterLesson = true
            }
        }
    }
    /// What a nudge's button does, by kind. Evidence 0x1001f488c — the
    /// multi-payload tag (0x1001f4954): waiting → selection = .folder(file)
    /// (storeEnumTagSinglePayload whichCase 0 at 0x1001f49f4, the selection
    /// setter 0x10000a14c); due / expires → preview(file, among: [], at: nil)
    /// (0x1001f4994, the empty storage 0x1001f4984 and the nil tag w3 = 1);
    /// rule → adopt(rule) (tail call 0x1001f4b48); cleanup / similar →
    /// selection = .cleanup (whichCase 6 of 6 empty cases, 0x1001f49ec);
    /// autoSort → settings.automatic = true (the byte at settings+0x2a,
    /// 0x1001f4abc, inside willSet/didSet of `settings` 0x1001f4a8c/0x1001f4b18
    /// with settingsChanged(from:) 0x1001f4ae8); intelligence →
    /// NSWorkspace.shared.open(AppleIntelligence.settingsURL) (0x1001f4b4c–
    /// 0x1001f4ba4).
    func act(on nudge: Nudge) {
        switch nudge.kind {
        case .waiting(let url):
            selection = .folder(url)
        case .due(let url), .expires(let url):
            preview(url, among: [], at: nil)
        case .rule(let rule):
            adopt(rule)
        case .cleanup, .similar:
            selection = .cleanup
        case .autoSort:
            settings.automatic = true
        case .intelligence:
            NSWorkspace.shared.open(AppleIntelligence.settingsURL)
        }
    }

    // Import
    func offerImport(from url: URL) { }
    func importOffered(into url: URL) { }
    func setNamesFromCalendar(_ on: Bool) { settings.namesFromCalendar = on }

    // Windows & UI
    /// Opens (and un-hides) the main window, walking it to the page.
    /// Evidence (showWindow 0x1000462c0): if an item came in, selection is set
    /// first (the SidebarItem store at 0x10000a14c); then
    /// NSApp.setActivationPolicy(.regular) (objc_msgSend$setActivationPolicy:
    /// 0x1005fdcc0 — the app comes back from its accessory menu-bar-only
    /// state), windowRequest ticks (the LazyState +1 dance at 0x1000463f4-8),
    /// and when NOT launchedAtLogin (byte load + tbnz at 0x100046454) it calls
    /// NSApp.activate (0x1005fb580) — the original re-activates itself so the
    /// window fronts.
    func showWindow(_ item: SidebarItem?) {
        if let item { selection = item }
        windowRequest += 1
        NSApp.setActivationPolicy(.regular)
        if !launchedAtLogin {
            NSApp.activate(ignoringOtherApps: true)
        }
    }
    func showSettings(at pane: String?) {
        requestedSettingsPane = pane
        settingsRequest += 1
    }
    /// Turn the login item on or off through ServiceManagement
    /// (0x10004df0c: objc mainAppService, `tbz w20` → registerAndReturnError: /
    /// unregisterAndReturnError:; on error "File Florist couldn’t change its
    /// login setting: " + error.localizedDescription → message; then both flags
    /// are re-read from mainAppService.status, .enabled → opensAtLogin,
    /// .requiresApproval → loginItemNeedsApproval, via the observable setters).
    func setOpensAtLogin(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            message = "File Florist couldn’t change its login setting: " + error.localizedDescription
        }
        opensAtLogin = SMAppService.mainApp.status == .enabled
        loginItemNeedsApproval = SMAppService.mainApp.status == .requiresApproval
    }
    func message(_ text: String) { message = text }

    // Updates (Sparkle): the manual check + the automatic checks toggle.
    // Evidence: the GeneralPane's updates Section (demangled closure #3):
    // UpdatesToggle + Toggle<(Text,Text)> + Optional<HStack<(Text, Spacer,
    // Button)> — the HStack's Button closure #1 @MainActor calls the updater
    // (Updates.shared.updater.checkForUpdates()), the closure #1 @Sendable
    // () -> Bool reads updater.automaticallyChecksForUpdates and #2 writes
    // it (the toggle's binding pair).
    func checkForUpdates() {
        Updates.shared.updater.checkForUpdates()
    }
    func setAutoUpdates(_ on: Bool) {
        Updates.shared.updater.automaticallyChecksForUpdates = on
    }

    // Tour
    /// The lesson begins at the start; the numbered stops run to ten (the
    /// finish card is the unnumbered eleventh). Evidence: the driven run's AX
    /// label "LESSON · 1 OF 10" against the eleven fieldmd cases, and the
    /// lessonLabel interpolation's tourStops.count (session 20 decode).
    func startTour() {
        tour = .start
        tourStops = TourStop.lesson(self)
    }
    /// Called from the window's `.task` (MainView body closure #19 0x1001cf698 →
    /// 0x1001cf730). Evidence (0x1003090c0–0x100309444): returns at once unless
    /// `tour == nil` (tag 0xb at +0x30c) AND `welcomed` (0x100309184); then
    /// `profile.defaults.bool(forKey: "tourSeen")` (0x1003091a4–0x1003091d8,
    /// "tourSeen" 0x6f74/0x7275/0x6553/0x6e65) ends it, and
    /// `object(forKey: "tourAt") as? Int` ("tourAt" 0x6f74/0x7275/0x7441) must
    /// be in 1...10 (`sub x28, x8, #1; cmp x28, #9; b.hi` 0x100309274). Then
    /// refreshAIStatus(), `tourStops = TourStop.lesson(self)`, and
    /// withAnimation(Studio.settle) { closure #1 0x10030b2ac } which compares
    /// the practice folder with `folders` and stores .start when it is there
    /// or the list is non-empty, else nil (csel 0x10030b4c0). If a tour is set,
    /// the first index whose stop's raw value is ≥ `at` (0x1003093c0 `cmp w24,
    /// w28; b.hi`, w28 = at-1) — or 0 — goes to moveTour(by:).
    func resumeTour() {
        guard tour == nil, welcomed else { return }
        if profile.defaults.bool(forKey: "tourSeen") { return }
        let at = (profile.defaults.object(forKey: "tourAt") as? Int) ?? 0
        guard (1...10).contains(at) else { return }
        refreshAIStatus()
        tourStops = TourStop.lesson(self)
        withAnimation(Studio.settle) {
            let practice = PracticeFiles.folder(for: profile)
            tour = folders.contains(practice) || !folders.isEmpty ? .start : nil
        }
        if tour != nil {
            let index = tourStops.firstIndex { $0.rawValue >= at } ?? 0
            moveTour(by: index)
        }
    }
    /// Evidence (0x10000c068, 252 bytes): reads AppleIntelligence.status, and
    /// writes it to aiStatus only when it differs (`cmp w8, w21; b.eq` 0x1003090f0,
    /// then withMutation(\.aiStatus) — the stored property's setter inlined).
    func refreshAIStatus() {
        let status = AppleIntelligence.status
        if aiStatus != status { aiStatus = status }
    }
    /// Evidence 0x100309cc8 (session 40): withAnimation(Studio.settle) {
    /// tour = nil } (closure #1 0x100318e6c → 0x100309f04); then
    /// profile.defaults.set(true, forKey: "tourSeen") (small string
    /// 0x100309d30, setBool:forKey: 0x100309d58) and removeObject(forKey:
    /// "tourAt") (0x100309d64, 0x100309d84); then `if chooseFoldersAfterLesson,
    /// access == .licensed` (0x100309df0–0x100309e08): chooseFoldersAfterLesson
    /// = false (0x100309e54 / 0x100309e64), welcomePage = 1 (keyPath
    /// 0x1006159b0, 0x100309eb8), welcomed = false (0x100309ecc).
    func endTour() {
        withAnimation(Studio.settle) { tour = nil }
        profile.defaults.set(true, forKey: "tourSeen")
        profile.defaults.removeObject(forKey: "tourAt")
        if chooseFoldersAfterLesson, access == .licensed {
            chooseFoldersAfterLesson = false
            welcomePage = 1
            welcomed = false
        }
    }
    /// Moves the lesson along its stops. Evidence (moveTour 0x10030a040,
    /// session 35 re-decode):
    ///   • the next index comes from the stop's own raw value + step
    ///     (0x10030a424 `adds` — overflow is a trap, a negative index calls
    ///     endTour() at 0x10030a8c4-8c8); `next >= tourStops.count` ends
    ///     the lesson too (0x10030a488-48c) — it does not clamp.
    ///   • the stop's raw value then steers the stage (0x10030a494-4a8:
    ///     `sub w8, w27, #1; cmp w8, #3; b.hi`): pond/card/sort/undo walk the
    ///     sidebar to the practice folder's page; insights selects .insights
    ///     (storeEnumTagSinglePayload whichCase 2, 0x10030ac70); finish does
    ///     the same walk (0x10030ad04-0x10030af28, whichCase 0 = .folder);
    ///     every other stop (undo, search, autoSort, intelligence, finder,
    ///     start) leaves the page alone — the old `case .search:
    ///     selection = .browse` was a misread (the driven original shows
    ///     "File Florist Practice" through stops 6 and 7, g28 stages 17/18).
    ///   • no receive(): the practice folder is appended by startDemo, not
    ///     here (moveTour calls only selection.setter, PracticeFiles.folder
    ///     and endTour — its whole `bl` list).
    ///   • the walk (0x10030a4b4-0x10030ac4c): a `.folder(url)` selection
    ///     whose url is no longer among `folders` goes to `folders.first`
    ///     (0x10030a8d0-0x10030aa44); otherwise the common block —
    ///     `folders.contains(PracticeFiles.folder(for: profile))` picks the
    ///     practice page (0x10030ae90-0x10030af28), else `folders.first`
    ///     (0x10030ade4-0x10030ae8c), else nothing (an empty list,
    ///     0x10030aae0 stores the nil Optional).
    ///   • then lookingInside = nil (0x10030af40), the stop's RAW VALUE goes
    ///     to the "tourAt" default (setInteger:forKey: on profile.defaults at
    ///     0x10030afe4 — not the index), and the stop itself is assigned
    ///     inside withAnimation(Studio.settle) (closure #2 0x10030b048 →
    ///     tour.setter) — the card animates onto the stage AFTER the page
    ///     has been walked.
    func moveTour(by step: Int) {
        guard let current = tour, let idx = tourStops.firstIndex(of: current) else { return }
        let next = idx + step
        guard next >= 0, next < tourStops.count else { endTour(); return }
        let stop = tourStops[next]
        switch stop {
        case .pond, .card, .sort, .undo:
            stagePractice()
        case .insights:
            selection = .insights
        case .finish:
            showPracticePage()
        default:
            break
        }
        lookingInside = nil
        profile.defaults.set(stop.rawValue, forKey: "tourAt")
        withAnimation(Studio.settle) { tour = stop }
    }
    /// A `.folder(url)` selection whose folder is gone falls back to the first
    /// folder; anything else walks to the practice page.
    private func stagePractice() {
        if case .folder(let url) = selection, !folders.contains(url) {
            if let first = folders.first { selection = .folder(first) }
            return
        }
        showPracticePage()
    }
    /// The lesson's stage: the practice folder's page when it is one of the
    /// folders, else the first folder's, else nothing.
    private func showPracticePage() {
        let practice = PracticeFiles.folder(for: profile)
        if folders.contains(practice) {
            selection = .folder(practice)
        } else if let first = folders.first {
            selection = .folder(first)
        }
    }
    func advanceTour(by step: Int = 1) { moveTour(by: step) }
    /// The welcome's "See It Work First": the demo practice run.
    /// Evidence: practiseInTour 0x1003094c0 spawns an async closure
    /// (its TaskModifier witness pair at 0x100309508/0x100309690).
    func practiseInTour() {
        Task { await startPractice() }
    }
    /// Evidence (session 34, closure #1 in AppModel.startDemo() @0x10023afb0,
    /// called inside withAnimation(settle) from the welcome's "See It Work
    /// First" action @0x10034f334-0x10034f370): tour = TourStop(rawValue: 0)
    /// (the tour setter @0x10023b030 with w0 = 0), then the practice folder
    /// (home/"File Florist Practice", 0x10023b164) is appended to `folders`
    /// when missing (membership loop + _createNewBuffer @0x10023b3f8).
    func startDemo() {
        tour = .start
        let folder = PracticeFiles.folder(for: profile)
        if !folders.contains(folder) { folders.append(folder) }
    }
    /// Makes the practice folder with its ten messy files and starts reading
    /// them. Evidence (startPractice 0x1002362xx): PracticeFiles.folder(for:)
    /// → append to _folders if missing (array buffer grow at 0x100236658) →
    /// PracticeFiles.make → selection = .folder(practice) (setter
    /// 0x10000a14c) → scan(folder, onlyNew: false, changed: nil)
    /// (0x10001c018) — the practice folder becomes the shown page while its
    /// files are read.
    /// Evidence (startPractice 0x1002362e4 + resume partials 0x100236498/
    /// 0x1002367dc): folder = PracticeFiles.folder(for: profile); the
    /// await make(in:) runs FIRST; only on success does the folder join
    /// `folders` (the contains check + append at 0x100236640-0x1002366a8),
    /// then selection = .folder(folder) (0x100236728) and scan(_:onlyNew:
    /// false, changed: nil) (0x100236738). A thrown error sets `message`
    /// (0x100236854) to the localized "There's already a folder called
    /// “File Florist Practice” …" line (0x1006c9f40) — nothing else runs.
    func startPractice() async {
        let folder = PracticeFiles.folder(for: profile)
        do {
            try await PracticeFiles.make(in: folder)
            // Evidence: startPractice 0x1002362e4, resume (3) 0x100236498:
            // folders.append (the `_folders.didset` call) → selection =
            // .folder(folder) (0x100236728) → scan(folder, onlyNew: false,
            // changed: nil) (0x100236738: w1 = 0, x2 = 0); the catch sets
            // `message` (resume (4) 0x1002367dc).
            if !folders.contains(folder) { folders.append(folder) }
            selection = .folder(folder)
            scan(folder, onlyNew: false, changed: nil)
        } catch {
            message = NSLocalizedString("There's already a folder called “File Florist Practice” in your home folder that File Florist didn't make. Rename or move it, then try again.", comment: "")
        }
    }
    /// Ends the practice: the practice folder leaves the sidebar, and its
    /// marker file goes — to the Trash on a real profile, deleted outright in
    /// tests. Evidence 0x1002368b8: PracticeFiles.folder(for: profile)
    /// (0x1002359f4); `if folders.contains(folder) { removeFolder(folder) }`
    /// (the == loop 0x100236a14–0x100236a38, 0x100236a58); the marker
    /// ".file-florist-practice" (cstr 0x1006c9fe0) under it, when
    /// FileManager.default.fileExists(atPath:) says so (0x100236ad8); then
    /// `try?` removeItem(at:) (0x100236b40) or trashItem(at:resultingItemURL:)
    /// (0x100236b5c) by profile.isTest (field #3 at metadata+0x1c, 0x100236b28).
    func endPractice() {
        let folder = PracticeFiles.folder(for: profile)
        if folders.contains(folder) { removeFolder(folder) }
        let marker = folder.appendingPathComponent(".file-florist-practice")
        guard FileManager.default.fileExists(atPath: marker.path) else { return }
        if profile.isTest {
            try? FileManager.default.removeItem(at: marker)
        } else {
            try? FileManager.default.trashItem(at: marker, resultingItemURL: nil)
        }
    }

    /// Evidence (session 40): the closures 0x10002a53c/0x10002a6dc/0x10002a884
    /// (AppModel.forgetKind(_:) / forgetPlace(_:folder:) / forgetAllLessons(),
    /// partial applies 0x1002a4884/0x1002a4720/0x1002a45f8) call
    /// Lessons.forgetKind(_:) 0x1004a47dc, Lessons.forgetPlace(_:folder:)
    /// 0x1004a49d8 and Lessons.forgetAll() 0x1004a4c40 on `lessons`; the
    /// lessons didSet then runs saveLessons(). Nothing else happens in them.
    func forgetKind(_ word: String) {
        lessons.forgetKind(word)
    }
    func forgetPlace(_ word: String, folder: String) {
        lessons.forgetPlace(word, folder: folder)
    }
    func forgetAllLessons() {
        lessons.forgetAll()
    }

    /// Writes lessons.json beside the index.
    /// Evidence: (saveLessons in _8EE52…) 0x100011abc — `if let data = try?
    /// JSONEncoder().encode(lessons) { try? data.write(to: profile.
    /// searchIndex.deletingLastPathComponent().appendingPathComponent(
    /// "lessons.json"), options: [.atomic]) }` (w1 = 1 = NSDataWritingAtomic).
    private func saveLessons() {
        guard let data = try? JSONEncoder().encode(lessons) else { return }
        try? data.write(to: profile.searchIndex.deletingLastPathComponent()
            .appendingPathComponent("lessons.json"), options: [.atomic])
    }

    // Sidebar foot + folder rows (session 15; per the Sidebar closures)
    /// Stops watching/sorting one folder (the sidebar row's context menu).
    func stopSorting(_ folder: URL) {
        folders.removeAll { $0 == folder }
    }
    /// Turns auto-sort on/off: the switch binds `$model.settings.automatic`
    /// (AutoSortSwitch 0x1001df954-0x1001dfa80) and settings' didSet keeps
    /// `_automaticSince` (settingsChanged step 4).
    func setAutoSort(_ on: Bool) {
        settings.automatic = on
    }
    /// The one-line state pill in the sidebar foot (nil hides it).
    /// Evidence: the pill's text is the naming mode — the small string
    /// "Naming by rules" (15 bytes, mov/movk 0x1001de9a0) or "Naming with
    /// Apple Intelligence" (0x1006c8bd0) — and the click opens Settings at
    /// the "naming" pane (small string "naming" feeding
    /// AppModel.showSettings(at:) at 0x1001de8ac).
    var statusPill: String? {
        switch aiStatus {
        case .ready:
            return "Naming with Apple Intelligence"
        case .notEnabled, .notSupported, .preparing, .unavailable:
            return "Naming by rules"
        }
    }

    /// The pill's tooltip (inlined in the sidebar foot's VStack closure,
    /// 0x1001de1f4-0x1001de328). The gate comes first: observe \.settings
    /// (0x10060c6b8), read settings.useAppleIntelligence (ldrb [x21,#0x39]
    /// = TidySettings+0x29); when it is off the sentence is "Apple
    /// Intelligence is off in Settings." (0x1006c8b70, count 0x25+1 = 38).
    /// When it is on, observe \.aiStatus (0x10060c6e0) and switch: ready →
    /// "Apple Intelligence is naming your files on this Mac." (0x1006c7390,
    /// 52); notEnabled → "Turn on Apple Intelligence in System Settings for
    /// smarter names. Until then, File Florist uses basic rules."
    /// (0x1006c7320, x23(37)+0x45 = 106); notSupported → 0x1006c72c0 (86);
    /// preparing → 0x1006c7230 (129); unavailable → 0x1006c71b0 (81) — i.e.
    /// aiStatus.explanation. Then String.append of " Click to choose how
    /// files are named." (0x1006c8ba0, 37) and .help(String) (0x1001de3a8).
    var namingStatusHelp: String {
        let state: String
        if settings.useAppleIntelligence {
            state = aiStatus.explanation
        } else {
            state = "Apple Intelligence is off in Settings."
        }
        return state + " Click to choose how files are named."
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
    /// _automaticSince, lastPage, lessons.lesson) — and the "Free trial · …"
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
    /// Evidence (session 34, static Tidy.AppModel.defaultFolders() @0x10008aa38):
    /// the original is a STATIC function reading
    /// FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)
    /// and the desktop search path (two NSArray→[URL] bridges at
    /// 0x10008ab4c/0x10008aba8; directory 0xf = NSDownloadsDirectory at
    /// 0x10008ab30), then the screenshot location from the
    /// com.apple.screencapture defaults domain. The plain home-relative
    /// paths are what those resolve to on a standard account.
    static func defaultFolders() -> [URL] {
        [URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Downloads"),
         URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Desktop")]
    }

    /// Evidence (0x10035031c): PracticeFiles.folder(for: profile) first; when
    /// self.folders already shows the Practice folder (loop 1, 0x1003504c8-
    /// 0x100350524) it stays with the user's own folders — loop 2 over the new
    /// list (0x100350590-0x1003505b4) then Array.append(contentsOf:) of the
    /// one-element [practice] (0x1003505d8-0x100350620, `list += [practice]`)
    /// — and folders.setter takes the list (0x10035062c). Then `settings.
    /// automatic = automatic` in place (strb 0x1003506c0 + settingsChanged
    /// 0x1003506ec: the didSet keeps _automaticSince) and welcomed = true.
    func finishWelcome(folders: [URL], automatic: Bool) {
        var list = folders
        let practice = PracticeFiles.folder(for: profile)
        if self.folders.contains(practice), !list.contains(practice) { list += [practice] }
        self.folders = list
        settings.automatic = automatic
        welcomed = true
        // Watch and scan the chosen folders right away (stage-08's sidebar
        // shows Downloads + Desktop with real counts under the lesson card).
        for folder in folders {
            scan(folder, onlyNew: false, changed: nil)
        }
        // Finishing the welcome lands on the FIRST folder's page with the
        // lesson already up. Evidence: the driven run's stage 08 — the
        // window title flips from History's long title to "Downloads" at
        // the same moment the "LESSON · 1 OF 10" card appears.
        if let first = folders.first {
            selection = .folder(first)
        }
        // The lesson begins with the main window. Evidence: the driven run's
        // stage-08 AX dump shows the lesson card ("A one-minute lesson") over
        // the freshly-welcomed window; the tour persists under the _tour key.
        if tourStops.isEmpty {
            startTour()
        }
    }
    /// The desk's "Needs you" cards, in the binary's order (nudges(rules:)
    /// 0x1001f1784, 11 464 B): due/expiry cards from the last 400 history
    /// entries, a waiting card per watched folder, the auto-sort card, the
    /// cleanup and similar-photo cards, one card per rule suggestion, the
    /// Apple Intelligence card, then a stable sort that floats `urgent` cards
    /// to the top (closure #3: `$0.urgent && !$1.urgent`, 0x100207548).
    /// Evidence: the history walk starts at max(0, count − 0x190) (0x1001f1d44)
    /// and skips undone entries (field 5 byte test 0x1001f260c); each entry's
    /// `to` URL is looked up in detailCache (find at 0x1001f2648 — an
    /// ObservationIgnored dictionary, read with plain beginAccess); the due
    /// test is `(days + 3) <= 17` unsigned (0x1001f293c), the expiry test
    /// `days <= 0x3c` unsigned (0x1001f3004); the waiting card counts
    /// state.proposals (the temp FolderState's first word, 0x1001f1f3c) for
    /// every folder in `folders` with a state; the auto-sort card needs
    /// !settings.automatic (self+0x3a) and pendingCount >= 10 (0x1001f234c);
    /// the cleanup card sums size with a reduce whose closure is
    /// MainActor-checked (OverviewView.swift:65), the similar card counts
    /// `similar`; rule cards carry '"' + rule.text + '"' as the title and
    /// `because` as the detail; the intelligence card needs useAppleIntelligence
    /// and a status of notEnabled(1) or preparing(3) (0x1001f4000).
    func nudges(rules: [RuleSuggestion]) -> [Nudge] {
        var nudges: [Nudge] = []
        for entry in history.suffix(400) where !entry.undone {
            guard let details = detailCache[entry.to] else { continue }
            let name = details.vendor ?? entry.to.deletingPathExtension().lastPathComponent
            if let due = details.due, (-3...14).contains(days(until: due)) {
                let when = String(localized: "Due \(when(due))")
                nudges.append(Nudge(id: "due-" + entry.to.path, kind: .due(entry.to), symbol: "creditcard",
                                    title: String(localized: "Pay \(name)"),
                                    detail: [details.amount, when].compactMap { $0 }.joined(separator: " · "),
                                    action: String(localized: "Look"), urgent: days(until: due) < 4))
            }
            if let expires = details.expires, (0...60).contains(days(until: expires)) {
                nudges.append(Nudge(id: "expires-" + entry.to.path, kind: .expires(entry.to), symbol: "hourglass",
                                    title: String(localized: "\(name) runs out"),
                                    detail: String(localized: "On \(expires.formatted(date: .abbreviated, time: .omitted)), \(when(expires))"),
                                    action: String(localized: "Look"), urgent: days(until: expires) < 15))
            }
        }
        for folder in folders {
            guard let state = states[folder] else { continue }
            let waiting = state.proposals.count
            guard waiting > 0 else { continue }
            let count = waiting == 1
                ? String(localized: "1 file waiting in ")
                : String(localized: "\(waiting) files waiting in ")
            nudges.append(Nudge(id: "waiting-" + folder.path, kind: .waiting(folder), symbol: "tray.full",
                                title: String(localized: "\(count)\(DiskFacts.displayName(folder))"),
                                detail: String(localized: "Named and ready to go into their folders here, with a way to undo it."),
                                action: String(localized: "Review"), urgent: false))
        }
        if !settings.automatic && pendingCount >= 10 {
            nudges.append(Nudge(id: "autosort", kind: .autoSort, symbol: "bolt",
                                title: String(localized: "Let new files sort themselves"),
                                detail: String(localized: "With auto-sort, downloads and screenshots are filed as they arrive. Undo is always in History."),
                                action: String(localized: "Turn On"), urgent: false))
        }
        if !cleanup.isEmpty {
            let total = cleanup.reduce(Int64(0)) { $0 + $1.size }
            let count = cleanup.count == 1
                ? String(localized: "1 file you may not need")
                : String(localized: "\(cleanup.count) files you may not need")
            nudges.append(Nudge(id: "cleanup", kind: .cleanup, symbol: "sparkles", title: String(localized: "\(count)"),
                                detail: String(localized: "\(ByteCountFormatter.string(fromByteCount: total, countStyle: .file)) of installers already installed, and old or large files"),
                                action: String(localized: "Clean Up"), urgent: false))
        }
        if !similar.isEmpty {
            nudges.append(Nudge(id: "similar", kind: .similar, symbol: "photo.stack",
                                title: String(localized: "\(similar.count) sets of nearly the same photo"),
                                detail: String(localized: "Keep the best of each; the rest are set aside, never deleted"),
                                action: String(localized: "Choose"), urgent: false))
        }
        for suggestion in rules {
            let rule = suggestion.rule
            nudges.append(Nudge(id: "rule-" + rule.text, kind: .rule(suggestion), symbol: "lightbulb",
                                title: String(localized: "\u{201C}\(rule.text)\u{201D}"),
                                detail: String(localized: "\(suggestion.because)"),
                                action: String(localized: "Add Rule"), urgent: false))
        }
        if settings.useAppleIntelligence, aiStatus == .notEnabled || aiStatus == .preparing {
            let detail: String = switch aiStatus {
            case .ready: "Apple Intelligence is naming your files on this Mac."
            case .notEnabled: "Turn on Apple Intelligence in System Settings for smarter names. Until then File Florist uses basic rules."
            case .notSupported: "This Mac can’t run Apple Intelligence, so File Florist names files with basic rules."
            case .preparing: "Apple Intelligence hasn’t finished downloading its model on this Mac. Until it does, File Florist names files with basic rules."
            case .unavailable: "Apple Intelligence isn’t available right now, so File Florist uses basic rules."
            }
            nudges.append(Nudge(id: "apple.intelligence", kind: .intelligence, symbol: "ai",
                                title: String(localized: "Apple Intelligence is off"),
                                detail: String(localized: "\(detail)"), action: String(localized: "Open Settings"), urgent: false))
        }
        return nudges.sorted { $0.urgent && !$1.urgent }
    }

    /// Whole days from today's midnight to the date's midnight; 0 when the
    /// calendar cannot say. Evidence: days #1 (until:) 0x1001f444c —
    /// dateComponents([.day], from: startOfDay(now), to: startOfDay(date)).day
    /// with `csel x0, xzr, x19, eq` on the nil tag (0x1001f4638).
    private func days(until date: Date) -> Int {
        let calendar = Calendar.current
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: calendar.startOfDay(for: date)).day ?? 0
    }

    /// "today", "tomorrow", "in N days" or "N days" when the date has passed.
    /// Evidence: when #1 0x1001f465c — the sign test first (negs + overflow
    /// trap at 0x1001f4770), then == 1 ("tomorrow"), then == 0 ("today"),
    /// else "in " + days + " days".
    private func when(_ date: Date) -> String {
        let left = days(until: date)
        if left < 0 { return String(localized: "\(-left) days") }
        if left == 1 { return String(localized: "tomorrow") }
        if left == 0 { return String(localized: "today") }
        return String(localized: "in \(left) days")
    }
    /// Once a week, with the setting on: the last showing is remembered under
    /// "weeklyNoteShown" (a Date), and seven days must pass (604800 s, the
    /// double 0x4122750000000000 compared at 0x1000191b0–0x1000191c4). Evidence
    /// 0x100018f80: force → showWeeklyNote(now:) at once (0x100019040); else
    /// `guard weeklyNote` (keyPath 0x100601740, 0x1000190b0); `object(forKey:)`
    /// 0x1000190f4 as? Date (0x10001915c); nil or a cast failure shows; else
    /// `now.timeIntervalSince(last) < 604800` returns (0x1000191b0–0x1000191c4);
    /// the showing records now (set(_:forKey:) 0x1000191fc / 0x1000192ac).
    func showWeeklyNoteIfDue(now: Date, force: Bool) {
        if force {
            showWeeklyNote(now: now)
            return
        }
        guard weeklyNote else { return }
        if let last = profile.defaults.object(forKey: "weeklyNoteShown") as? Date,
           now.timeIntervalSince(last) < 7 * 24 * 60 * 60 {
            return
        }
        profile.defaults.set(now, forKey: "weeklyNoteShown")
        showWeeklyNote(now: now)
    }
    /// "Your week with File Florist" as a menu-bar note: the week's history
    /// (not undone, dated within the last 7 days — `date > now - 604800`,
    /// 0x100043d28–0x100043d54) and nothing to say if it is empty (0x100043e0c);
    /// the lines are "N files sorted" (week.count, " file" 0x1000441ec + "s" +
    /// " sorted" 0x100044230), "N copies gathered" when any entry was gathered
    /// into the Duplicates folder (`to.deletingLastPathComponent()
    /// .lastPathComponent == Proposal.duplicatesFolder` — field #4 at
    /// metadata+0x20, 0x100043ec4–0x100043f18;
    /// " cop" + "y"/"ies" + " gathered" 0x1000442a0–0x1000442f4), and "N
    /// receipts filed" when any entry's category is invoice or receipt (the
    /// payload byte < 2 at 0x1000440ac–0x1000440c0; " receipt" + "s" + " filed"
    /// 0x100044368–0x1000443b8); joined with " · " (0x100044448) and given to
    /// Island.shared.showNote (0x100044478, the title cstr 0x1006c5980).
    private func showWeeklyNote(now: Date) {
        let week = history.filter { !$0.undone && $0.date > now.addingTimeInterval(-7 * 24 * 60 * 60) }
        guard !week.isEmpty else { return }
        let copies = week.filter {
            $0.to.deletingLastPathComponent().lastPathComponent == Proposal.duplicatesFolder
        }
        let receipts = week.filter { $0.category == .invoice || $0.category == .receipt }
        var parts = ["\(week.count) file\(week.count == 1 ? "" : "s") sorted"]
        if !copies.isEmpty {
            parts.append("\(copies.count) cop\(copies.count == 1 ? "y" : "ies") gathered")
        }
        if !receipts.isEmpty {
            parts.append("\(receipts.count) receipt\(receipts.count == 1 ? "" : "s") filed")
        }
        Island.shared.showNote("Your week with File Florist", parts.joined(separator: " · "))
    }
    /// Remembers a name the Insights page's billing rows were asked about, lower-
    /// cased, unique and in order, under "billingNames". Evidence 0x10018b99c:
    /// stringArray(forKey: "billingNames") 0x10018ba0c (nil → []), Set 0x10018ba54,
    /// name.lowercased() 0x10018ba70 inserted 0x10018ba8c, Array(set) 0x10018bab4
    /// sorted with `<` (0x10008752c) 0x10018bb38, setObject:forKey: 0x10018bb7c;
    /// then insightsChanged += 1 (keyPath 0x100609cc8, 0x10018bc24).
    func addBillingName(_ name: String) {
        var names = Set(profile.defaults.stringArray(forKey: "billingNames") ?? [])
        names.insert(name.lowercased())
        profile.defaults.set(names.sorted(), forKey: "billingNames")
        insightsChanged += 1
    }
    /// Evidence 0x1000dd21c: profile.defaults.dictionary(forKey: "keptNames") 0x1000dd278
    /// (the 9-byte key built at 0x1000dd23c–0x1000dd264), bridged and `as? [String: Int]`
    /// 0x1000dd2c8 ?? [:] 0x1000dd2e4; `kept[category.rawValue, default: 0] += 1`
    /// (rawValue getter 0x1004f7870, find 0x1000dd314 / insert 0x1000dd398 with the
    /// overflow-checked + 1 at 0x1000dd3b4); bridged to NSDictionary 0x1000dd3e0 and
    /// written back with setObject(_:forKey:) 0x1000dd408 under the same key.
    func noteKeptName(_ category: FileCategory) {
        var kept = profile.defaults.dictionary(forKey: "keptNames") as? [String: Int] ?? [:]
        kept[category.rawValue, default: 0] += 1
        profile.defaults.set(kept, forKey: "keptNames")
    }
    /// 0x1000521cc (lines from the executor checks: closure #1's resumes report
    /// Tidy/AppModel.swift). Decoded whole:
    ///   • guard makingKeepsake == nil — the inlined Optional == against a nil
    ///     stored through storeEnumTagSinglePayload (0x1000523b8, tag 1); a
    ///     non-nil value returns at 0x10005247c/0x1000524ac.
    ///   • makingKeepsake = url.appendingPathComponent(keepsake == .journal ?
    ///     "journal" : "reel") (0x100052570-0x1000525e0; "reel" 0x6C65_6572/0xE4,
    ///     "journal" 0x6C6F…/0xE7) — a marker path, the one KeepsakeButton compares.
    ///   • Task { … } (swift_task_create 0x1000527b4) running closure #1:
    ///     contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options:
    ///     4 = .skipsHiddenFiles) (0x1000529bc) then the loop 0x100052a74-0x100052bfc
    ///     keeps the entries whose lastPathComponent does NOT hasSuffix(
    ///     " highlights.mp4") (tbz w28 → the append at 0x100052b60); the
    ///     destination is url.appendingPathComponent(title + (keepsake == .journal
    ///     ? " journal.pdf" : " highlights.mp4")) (0x100052c08-0x100052cd0);
    ///     Task.detached(priority: .userInitiated) { } (0x100052ce0-0x100052e58)
    ///     runs closure #2 () async throws -> URL: Journal.make(from: title: to:
    ///     calendar: .current) (0x100053404) or, for a reel, EventCover.note(for:
    ///     calendar: .current) (0x100053424) then HighlightReel.make(from: title:
    ///     subtitle: to: seconds: 30) (0x100053474, 0x100053498).
    ///   • resume 3 (0x100052f60): if !profile.isTest (Profile field offset
    ///     [metadata+0x1c], tbnz 0x100052fbc) NSWorkspace.shared.
    ///     activateFileViewerSelectingURLs([made]) (0x100053058); resume 4
    ///     (0x100053128): message = "File Florist couldn’t make the " (0x1006c5ce0)
    ///     + (keepsake == .reel ? "Highlight reel" : "journal") + ": " + error.
    ///     localizedDescription; both end with makingKeepsake = nil (0x1000530ac /
    ///     0x100053298).
    func make(_ keepsake: Keepsake, from url: URL, title: String) {
        guard makingKeepsake == nil else { return }
        makingKeepsake = url.appendingPathComponent(keepsake == .journal ? "journal" : "reel")
        Task {
            do {
                let files = try FileManager.default
                    .contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
                    .filter { !$0.lastPathComponent.hasSuffix(" highlights.mp4") }
                let made = try await Task.detached(priority: .userInitiated) {
                    let destination = url.appendingPathComponent(
                        title + (keepsake == .journal ? " journal.pdf" : " highlights.mp4"))
                    if keepsake == .journal {
                        return try await Journal.make(from: files, title: title, to: destination, calendar: .current)
                    } else {
                        let note = EventCover.note(for: files, calendar: .current)
                        return try await HighlightReel.make(from: files, title: title, subtitle: note,
                                                           to: destination, seconds: 30)
                    }
                }.value
                if !profile.isTest {
                    NSWorkspace.shared.activateFileViewerSelecting([made])
                }
                makingKeepsake = nil
            } catch {
                message = "File Florist couldn’t make the " + (keepsake == .reel ? "Highlight reel" : "journal")
                        + ": " + error.localizedDescription
                makingKeepsake = nil
            }
        }
    }

    /// The occasion folder each of the proposed photos belongs in — a per-file
    /// map of folder names; empty when occasions are off or the batch is too
    /// small to bother with. Evidence: AppModel.(occasions in _8EE52FBD…)
    /// (among:) async -> [URL: String] 0x100049ef4-0x10004bd44 plus its
    /// addTask closure 0x10004c5e8 (Calendar.current →
    /// EventFinder.occasions(in:calendar:)), decoded session 35 (3):
    /// - the entry hops to MainActor (swift_task_switch 0x10004a0dc) and reads
    ///   two observable Bools of `settings` (access(self, \.settings) ×2,
    ///   bytes 0x30 / 0x37 = gathersEvents / sortIntoFolders); either false
    ///   → the `[:]` built at 0x10004a3e8;
    /// - filter 0x10004a234-0x10004a3e4: `rule == nil` (the String?'s second
    ///   word of field 12 is 0) and `destinationFolder?.lastPathComponent !=
    ///   Proposal.duplicatesFolder` (getEnumTag on field 2,
    ///   URL.lastPathComponent + _stringCompareWithSmolCheck
    ///   0x10004a32c; a nil folder keeps the proposal);
    /// - compactMap 0x10004a4b8-0x10004a718 into [(url: URL, moment: Moment)]
    ///   through an Optional pair (storeEnumTagSinglePayload 0/1 at 0x10004a640);
    ///   count ≤ 2 → `[:]` (0x10004a734-0x10004a7c0);
    /// - withTaskGroup(of: [Occasion].self) { @MainActor group in … }: the
    ///   Optional<TaskPriority> gets .userInitiated at 0x10004a744 (storeEnumTag
    ///   0x10004a760) and the task flags 0x1000 | raw (0x10004a7d8-0x10004a7e0)
    ///   feed the function's SINGLE _swift_task_create at 0x10004a83c — the
    ///   child of group.addTask(priority: .userInitiated) { … } (a
    ///   withTaskGroup(priority:) would have created a second task);
    ///   ONE group.next() (resume TY1_ 0x10004a8b8 → hop → TY2_), `?? []` for nil;
    /// - moments = [URL: Moment] from `files` (allocate(capacity:) 0x10004aad4,
    ///   then the find/insert loop 0x10004ab00-0x10004acb8);
    /// - settings.namesFromCalendar (byte 0x32, access 0x10004acf0) and a
    ///   non-empty batch → PersonalContext.load(around: found) (the async
    ///   function descriptor 0x10060e400, resume TY3_ 0x10004b538);
    /// - per occasion: members.compactMap { moments[$0] } (find<URL> on every
    ///   member 0x10004ae68 / 0x10004b6d4, the Moment copied out of the
    ///   bucket), dates = compactMap(\.taken) ([Date] storage 0x100601098),
    ///   OccasionContext.name(for:moments:events:birthdays:calendar: .current)
    ///   0x10004b194 / 0x10004ba00 → a named copy of the occasion, otherwise
    ///   await EventFinder.named(_:moments:) (tail calls 0x10004b51c / 0x10004bd98,
    ///   resume TY5_ / TY6_);
    /// - then per member: names[url] = named.folderName(datePosition:
    ///   settings.datePosition) (access + byte 0x34 read 0x10004bae0-0x10004bb04,
    ///   folderName 0x10004bb0c, find/insert 0x10004bb30-0x10004bbfc);
    /// - the result is `names` (returned in x20 at 0x10004bd00).
    /// OPEN: the closure's isolation spelling (every resume in the binary's
    /// loop bodies is MainActor-checked — written here as a @MainActor body),
    /// and uniquingKeysWith: vs uniqueKeysWithValues: for the moments dictionary
    /// (the binary's insert loop resizes rather than trapping).
    func occasions(among proposals: [Proposal]) async -> [URL: String] {
        guard settings.gathersEvents, settings.sortIntoFolders else { return [:] }
        let movers = proposals.filter { proposal in
            proposal.rule == nil
                && proposal.destinationFolder?.lastPathComponent != Proposal.duplicatesFolder
        }
        let files = movers.compactMap { proposal -> (url: URL, moment: Moment)? in
            proposal.moment.map { (url: proposal.original, moment: $0) }
        }
        guard files.count > 2 else { return [:] }
        return await withTaskGroup(of: [Occasion].self) { @MainActor group in
            group.addTask(priority: .userInitiated) { EventFinder.occasions(in: files, calendar: .current) }
            let found = await group.next() ?? []
            let moments = Dictionary(files.map { ($0.url, $0.moment) },
                                      uniquingKeysWith: { first, _ in first })
            var snapshot: PersonalContext.Snapshot? = nil
            if settings.namesFromCalendar, !found.isEmpty {
                snapshot = await PersonalContext.load(around: found)
            }
            var names: [URL: String] = [:]
            for occasion in found {
                let known = occasion.members.compactMap { moments[$0] }
                let dates = known.compactMap(\.taken)
                // 0x10004b1d4-0x10004b1e8: a copy of the occasion, the old name
                // released and the new String stored straight into its `name`
                // field (stp at +8) — no memberwise init (none is exported).
                var named = occasion
                if let name = OccasionContext.name(for: occasion, moments: dates,
                                                   events: snapshot?.events ?? [],
                                                   birthdays: snapshot?.birthdays ?? [],
                                                   calendar: .current) {
                    named.name = name
                } else {
                    named = await EventFinder.named(occasion, moments: known)
                }
                for url in named.members {
                    names[url] = named.folderName(datePosition: settings.datePosition)
                }
            }
            return names
        }
    }

    /// Name the occasions of one folder's proposals and fold them into the
    /// folder's state. Evidence: AppModel.(gatherOccasions in _8EE52FBD…)(in:)
    /// async 0x100028dd8-0x1000296fc (two resume points), decoded session 35 (4):
    /// - entry hop to MainActor (0x100028f0c); resume TY0_: access(self, \.states)
    ///   + beginAccess, find<URL>(url) in `states` (0x100028fd0) — a miss or a
    ///   nil state returns; the found FolderState is copied out (0x100028ff4) and
    ///   its `proposals` buffer (retained at 0x1000290e0) is the `among:` of the
    ///   tail call to occasions(among:) at 0x100029138 (resume TY1_ 0x10002913c);
    /// - resume TY1_: hop back (0x10002918c), empty `names` returns; `states[url]`
    ///   is read again (access 0x1000291f8, find 0x100029220) and copied
    ///   (0x100029250/0x100029268); an empty proposals list returns (0x10002927c);
    /// - per proposal (copy 0x100029310, index loop 0x1000292c0-0x100029528):
    ///   names[proposal.original] (find<URL> 0x100029324) — a miss continues;
    ///   destinationFolder = url.appendingPathComponent(Proposal.eventsFolder)
    ///   .appendingPathComponent(name) (0x100029398, 0x1000293bc; the assign-with-
    ///   take of the URL? into field 2 at 0x100029430); occasion = name (the two
    ///   words stored into field 14 at 0x100029454); groups[original] =
    ///   Proposal.eventsFolder + "/" + name (String.append("/") 0x1000294b4 with
    ///   w0 = 0x2f, append(name) 0x1000294c0, setValue 0x100029500 into FolderState
    ///   field 13, offset 0x44); copy-on-write via _consumeAndCreateNew<Proposal>
    ///   (0x100029530);
    /// - states[url] = state (access/willSet/beginAccess/setter/endAccess/didSet
    ///   0x10002964c-0x1000296d0). Callers: read(_:listed:onlyNew:arriving:) ×3.
    func gatherOccasions(in url: URL) async {
        guard let held = states[url] else { return }
        let names = await occasions(among: held.proposals)
        guard !names.isEmpty, var state = states[url], !state.proposals.isEmpty else { return }
        for index in state.proposals.indices {
            let original = state.proposals[index].original
            guard let name = names[original] else { continue }
            state.proposals[index].destinationFolder =
                url.appendingPathComponent(Proposal.eventsFolder).appendingPathComponent(name)
            state.proposals[index].occasion = name
            state.groups[original] = Proposal.eventsFolder + "/" + name
        }
        states[url] = state
    }

    /// Pick each occasion folder's cover photo in the background. Evidence:
    /// AppModel.(coverOccasions in _8EE52FBD…)(_: [HistoryEntry]) 0x1000325a4-
    /// 0x100032bcc + the Task closure 0x1000535cc (resumes TY0_ 0x1000536b8,
    /// TQ1_ 0x100053908, TY2_ 0x10005397c, TY3_ 0x100053cf0), decoded session
    /// 35 (8):
    /// - `guard settings.coversEvents` (byte 0x31, access 0x1000326ac; clear →
    ///   return 0x100032bac); `if profile.isTest` (Profile field 4, offset 0x1c)
    ///   and `["yes", "true", "1"]` (static list 0x10071d178, count 3 / cap 6)
    ///   contains `LaunchArguments.string("covers")` lowercased — or "" when
    ///   nil (0x10003271c: (0, -0x2000…)) — → return (0x100032738, 0x10003275c);
    /// - parents = entries.map { $0.to.deletingLastPathComponent() } (HistoryEntry
    ///   `to` is a plain URL; the map loop 0x1000327bc-0x100032874, call 0x10003281c);
    ///   a second pass (0x1000328c0-0x100032a40) keeps parents whose
    ///   deletingLastPathComponent().lastPathComponent == Proposal.eventsFolder
    ///   (0x10003294c-0x100032994) and appends to a [URL] only when
    ///   !folders.contains(folder) (merged contains 0x100032aa0); empty → return
    ///   (0x100032ab4);
    /// - Task(priority: .utility) (0x100032ac0-0x100032b8c); the closure, per
    ///   folder: `try FileManager.default.contentsOfDirectory(at:
    ///   includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])` (the
    ///   msgSend with x3 = 0, w4 = 4, 0x100053a84; a throw ends the loop),
    ///   `EventCover.note(for: files, calendar: .current)` (0x100053bfc),
    ///   `await BestShot.best(of: files)` (0x100053900; nil → next), then back on
    ///   MainActor `EventCover.apply(to: folder, photo: best, note: note)`
    ///   (0x100053d78, result discarded).
    /// The code laid out after it (states[…].sorting write 0x100032c58, the 0.35 s
    /// ContinuousClock sleep, two Cue-3 sounds, a Batch + UUID) belongs to a
    /// closure of sort(_:in:), not here.
    /// Takes the cover off an event folder that undo has emptied.
    /// Evidence: uncoverOccasions 0x100092db0 (2720 B, the specialization undo calls).
    /// Same folder list as coverOccasions but from `entry.to` (field #4, 0x100092f0c),
    /// no `coversEvents` guard; `Set(folders)` (0x1000931a4); per folder
    /// `try FileManager.default.contentsOfDirectory(atPath:)` (0x1000932a8) and
    /// `contents.filter { $0 != ".DS_Store" && $0 != "Icon\r" }` (the small strings at
    /// 0x1000933b8 / 0x10009340c); a non-empty remainder moves on (0x100093570),
    /// otherwise `EventCover.remove(from: folder)` (0x10009357c), a second listing,
    /// and `try FileManager.default.removeItem(at: folder)` when only ".DS_Store"
    /// is left (0x100093760-0x100093798); each throw is caught and the loop goes on.
    func uncoverOccasions(_ entries: [HistoryEntry]) {
        let parents = entries.map { $0.to.deletingLastPathComponent() }
        var folders: [URL] = []
        for parent in parents
        where parent.deletingLastPathComponent().lastPathComponent == Proposal.eventsFolder {
            if !folders.contains(parent) { folders.append(parent) }
        }
        for folder in Set(folders) {
            let contents = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
            let real = contents.filter { $0 != ".DS_Store" && $0 != "Icon\r" }
            guard real.isEmpty else { continue }
            EventCover.remove(from: folder)
            let after = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
            if after.allSatisfy({ $0 == ".DS_Store" }) {
                try? FileManager.default.removeItem(at: folder)
            }
        }
    }

    func coverOccasions(_ entries: [HistoryEntry]) {
        guard settings.coversEvents else { return }
        if profile.isTest, ["yes", "true", "1"].contains(LaunchArguments.string("covers")?.lowercased() ?? "") {
            return
        }
        let parents = entries.map { $0.to.deletingLastPathComponent() }
        var folders: [URL] = []
        for parent in parents
        where parent.deletingLastPathComponent().lastPathComponent == Proposal.eventsFolder {
            if !folders.contains(parent) { folders.append(parent) }
        }
        guard !folders.isEmpty else { return }
        Task(priority: .utility) {
            for folder in folders {
                guard let files = try? FileManager.default.contentsOfDirectory(
                                  at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]),
                      let best = await BestShot.best(of: files) else { continue }
                let note = EventCover.note(for: files, calendar: .current)
                _ = EventCover.apply(to: folder, photo: best, note: note)
            }
        }
    }
}
