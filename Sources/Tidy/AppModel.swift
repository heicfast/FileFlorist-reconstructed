import SwiftUI
import TidyCore

// Tidy/AppModel.swift — the app's central model object
// Evidence: 107 stored properties (ff_fieldmd) + demangled method signatures
// Tidy/Cleanup.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/FloristLink.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/FolderView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/Licence.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/ProView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

final class AppModel {
    var settings: String
    var folders: [URL]
    var chosenSettings: Set<String>
    var appearance: Theme
    var aiNoticeDismissed: Bool
    var showsIsland: Bool
    var sendsNotifications: Bool
    var motion: String
    var sortsStarted: Int
    var sortsFinished: Int
    var playsSounds: Bool
    var soundVolume: Double
    var textSize: TextSize
    var soundVoice: String
    var islandShowsNames: Bool
    var quietDuringFocus: Bool
    var islandGlowsUntilSeen: Bool
    var trackpadTaps: Bool
    var offersCameraImport: Bool
    var importFolder: String
    var importedFromCards: Set<String>
    var importOffer: String
    var importing: Si4done_Si5totaltSg
    var season: String
    var weeklyNote: Bool
    var selection: SidebarItem
    var states: String
    var history: HistoryStore
    var batchCache: String
    var fileMapCache: String
    var previewing: String
    var licence: String
    var storeLicence: String
    var welcomePage: Int
    var chooseFoldersAfterLesson: Bool
    var earlyFriend: Bool
    var tour: String
    var tourStops: String
    var tourBusy: Bool
    var proOffer: String
    var nudgeCache: String
    var detailCache: String
    var kindCache: String
    var aiStatus: String
    var opensAtLogin: Bool
    var loginItemNeedsApproval: Bool
    var automaticSince: String
    var windowRequest: Int
    var settingsRequest: Int
    var searchText: String
    var searchResults: String
    var searchUnderstood: String
    var searching: Bool
    var answer: String
    var answering: Bool
    var command: String
    var meaning: String
    var searchStyle: String
    var searchReadsInsides: Bool
    var welcomed: Bool
    var indexing: Si4done_Si5totaltSg
    var indexedFiles: Int
    var indexTask: String
    var searchTask: String
    var reviewing: String
    var checking: String
    var commandBarShown: Bool
    var draggingInside: String
    var insightsChanged: Int
    var openGroup: String?
    var hoveredFile: String
    var focusedCard: String?
    var milestone: Int?
    var explaining: Explanation
    var decks: String
    var message: String?
    var undoing: String
    var lessons: String
    var closerLooks: String
    var lookingNow: Int
    var closerDone: String
    var closerFlush: String
    var profile: String
    var ignored: Set<String>
    var scans: String
    var lookAgain: String
    var pendingChanges: String
    var changedFiles: String
    var changedEverything: String
    var arrivalRuns: String
    var arrivalsAgain: String
    var handledArrivals: String
    var watcher: String
    var memoryWatch: String
    var indexWaitsForPower: Bool
    var requestedSettingsPane: String?
    var makingKeepsake: String
    var cleanup: String
    var lookingForCleanup: Bool
    var similar: String
    var lookingForSimilar: Bool
    var keptTogether: String
    var splitOffer: SplitOffer
    var lookingInside: String

    init() { }
    // MARK: - Actions (from demangled symbol table)
    func addBillingName(_ addbillingname: String) { }
    func addFolder(_ addfolder: String) { }
    func adopt(_ adopt: String) { }
    func clearHistory(_ clearhistory: String) { }
    func countTowardMilestones(_ counttowardmilestones: String) { }
    func deck(_ deck: deck) -> FlightDeck
    func dismiss(_ dismiss: String) { }
    func endPractice(_ endpractice: String) { }
    func endTour(_ endtour: String) { }
    func entry(_ entry: entry) -> HistoryEntry?
    func explain(_ explain: String) { }
    func findCleanup(_ findcleanup: String) { }
    func findSimilarPhotos(_ findsimilarphotos: String) { }
    func finishWelcome(_ finishwelcome: String) { }
    func importOffered(_ importoffered: String) { }
    func isWaiting(_ iswaiting: isWaiting) -> Bool
    func keepBest(_ keepbest: String) { }
    func keyArrived(_ keyarrived: String) { }
    func learnFromYourChanges(_ learnfromyourchanges: String) { }
    func lookCloser(_ lookcloser: String) { }
    func lookForDocuments(_ lookfordocuments: String) { }
    func make(_ make: String) { }
    func move(_ move: move) -> Bool
    func moveTour(_ movetour: String) { }
    func needsPro(_ needspro: needsPro) -> Bool
    func noteKeptName(_ notekeptname: String) { }
    func offerImport(_ offerimport: String) { }
    func practiseInTour(_ practiseintour: String) { }
    func preview(_ preview: String) { }
    func readRecentPaperwork(_ x: String) { }
    func receive(_ receive: String) { }
    func recheckLicence(_ x: String) { }
    func record(_ record: String) { }
    func refreshAIStatus(_ refreshaistatus: String) { }
    func refreshSearchIndex(_ refreshsearchindex: String) { }
    func removeFolder(_ removefolder: String) { }
    func removeLicence(_ x: String) { }
    func rename(_ rename: String) { }
}

enum SidebarItem: String, CaseIterable {
    case folder
    case browse
    case insights
    case overview
    case history
    case fileMap
    case cleanup
}

struct SortedFile: Equatable {
    let id: UUID
    let original: String
    let group: String
    init(id: UUID, original: String, group: String) {
        id = id
        original = original
        group = group
    }
}

struct SplitOffer: Equatable {
    let id: UUID
    let url: URL
    let parts: String
    init(id: UUID, url: URL, parts: String) {
        id = id
        url = url
        parts = parts
    }
}

struct CleanupItem: Equatable {
    let url: URL
    let reason: Reason
    let size: X9b
    init(url: URL, reason: Reason, size: X9b) {
        url = url
        reason = reason
        size = size
    }
}

enum Action: String, CaseIterable {
    case rename
    case renameNow
    case sort
    case why
    case move
    case leaveAlone
    case keepName
}

struct Licence: Equatable {
    let name: String
    let email: String
    let edition: Edition
    let issued: Date
    init(name: String, email: String, edition: Edition, issued: Date) {
        name = name
        email = email
        edition = edition
        issued = issued
    }
}

enum Edition: String, CaseIterable {
    case pro
    case family
}

