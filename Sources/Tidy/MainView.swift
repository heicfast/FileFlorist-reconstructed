// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct CapsLabel: View {
    let text: String
    let color: String
    init(text: String, color: String) {
        text = text
        color = color
    }
    var body: some View {
        VStack { }
    }
}

struct CheckForUpdatesButton: View {
    var body: some View {
        VStack { }
    }
}

struct CheckSheet: View {
    let folder: URL
    init(folder: URL) {
        folder = folder
    }
    var body: some View {
        VStack { }
    }
}

struct DockFace: View {
    let count: Int
    init(count: Int) {
        count = count
    }
    var body: some View {
        VStack { }
    }
}

struct DottedRing: View {
    let dots: Int
    let size: String
    let spinning: Bool
    init(dots: Int, size: String, spinning: Bool) {
        dots = dots
        size = size
        spinning = spinning
    }
    var body: some View {
        VStack { }
    }
}

struct Explanation: Equatable {
    let id: UUID
    let url: URL
    let entry: String
    let proposal: String
    init(id: UUID, url: URL, entry: String, proposal: String) {
        id = id
        url = url
        entry = entry
        proposal = proposal
    }
}

struct ExtraPlace: Equatable {
    let id: String
    let title: String
    let detail: String
    let url: URL
    init(id: String, title: String, detail: String, url: URL) {
        id = id
        title = title
        detail = detail
        url = url
    }
}

struct FileMenu: Equatable {
    let url: URL
    let among: String
    init(url: URL, among: String) {
        url = url
        among = among
    }
}

struct Geometry: Equatable {
    let notchWidth: String
    let notchHeight: String
    let hasNotch: Bool
    let capsule: Bool
    let top: String
    init(notchWidth: String, notchHeight: String, hasNotch: Bool, capsule: Bool, top: String) {
        notchWidth = notchWidth
        notchHeight = notchHeight
        hasNotch = hasNotch
        capsule = capsule
        top = top
    }
}

struct HeroFigure: Equatable {
    let label: String
    let value: String
    let change: Change
    init(label: String, value: String, change: Change) {
        label = label
        value = value
        change = change
    }
}

struct KeyPage: Equatable {
}

struct LayerClock: Equatable {
    var layer: So7CALayerCSgXw
    var running: Bool
    init(layer: So7CALayerCSgXw, running: Bool) {
        layer = layer
        running = running
    }
}

struct MainView: View {
    var body: some View {
        VStack { }
    }
}

struct MiniFigure: Equatable {
    let value: String
    let label: String
    init(value: String, label: String) {
        value = value
        label = label
    }
}

struct MiniFigures: Equatable {
    let figures: SaySS5value_SS5labeltG
    init(figures: SaySS5value_SS5labeltG) {
        figures = figures
    }
}

struct MixedTitle: Equatable {
    let before: String
    let accent: String
    let after: String
    let size: String
    let localizesAccent: Bool
    let translated: Bool
    init(before: String, accent: String, after: String, size: String, localizesAccent: Bool, translated: Bool) {
        before = before
        accent = accent
        after = after
        size = size
        localizesAccent = localizesAccent
        translated = translated
    }
}

struct Monogram: Equatable {
    let name: String
    let size: String
    init(name: String, size: String) {
        name = name
        size = size
    }
}

enum Motion: String, CaseIterable {
    case full
    case quick
    case off
}

struct Nudge: Equatable {
    let id: String
    let kind: Kind
    let symbol: String
    let title: String
    let detail: String
    let action: String
    let urgent: Bool
    init(id: String, kind: Kind, symbol: String, title: String, detail: String, action: String, urgent: Bool) {
        id = id
        kind = kind
        symbol = symbol
        title = title
        detail = detail
        action = action
        urgent = urgent
    }
}

enum Order: String, CaseIterable {
    case name
    case modified
    case kind
    case size
}

struct PDFPages: Equatable {
    let url: URL
    init(url: URL) {
        url = url
    }
}

struct PageArrival: Equatable {
    let shown: Double
    init(shown: Double) {
        shown = shown
    }
}

struct PhotoView: View {
    let url: URL
    init(url: URL) {
        url = url
    }
    var body: some View {
        VStack { }
    }
}

struct PillButtonStyle: View {
    let prominent: Bool
    let large: Bool
    init(prominent: Bool, large: Bool) {
        prominent = prominent
        large = large
    }
    var body: some View {
        VStack { }
    }
}

struct PlaceholderCard: View {
    let saying: String
    let figure: Bool
    let lines: Int
    init(saying: String, figure: Bool, lines: Int) {
        saying = saying
        figure = figure
        lines = lines
    }
    var body: some View {
        VStack { }
    }
}

struct Previewing: Equatable {
    let url: URL
    let among: String
    let at: Double?
    init(url: URL, among: String, at: Double?) {
        url = url
        among = among
        at = at
    }
}

struct QuickLookView: View {
    let url: URL
    init(url: URL) {
        url = url
    }
    var body: some View {
        VStack { }
    }
}

struct RehearsalFeed: Equatable {
    var url: String
    init(url: String) {
        url = url
    }
}

struct RevealText: Equatable {
    let text: String
    let delay: Double
    init(text: String, delay: Double) {
        text = text
        delay = delay
    }
}

struct ReviewSheet: View {
    let proposals: String
    let apply: String
    init(proposals: String, apply: String) {
        proposals = proposals
        apply = apply
    }
    var body: some View {
        VStack { }
    }
}

struct RollingNumber: Equatable {
    let value: Int
    let quiet: Bool
    init(value: Int, quiet: Bool) {
        value = value
        quiet = quiet
    }
}

struct RowButtonStyle: View {
    let lit: Bool
    init(lit: Bool) {
        lit = lit
    }
    var body: some View {
        VStack { }
    }
}

struct RowRule: View {
    let inset: String
    init(inset: String) {
        inset = inset
    }
    var body: some View {
        VStack { }
    }
}

struct Sidebar: Equatable {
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

struct SplitSheet: View {
    let offer: SplitOffer
    init(offer: SplitOffer) {
        offer = offer
    }
    var body: some View {
        VStack { }
    }
}

enum Stage: String, CaseIterable {
    case hidden
    case working
    case open
}

enum Style: String, CaseIterable {
    case shower
    case burst
    case spill
    case grid
    case list
}

struct SuggestedRules: Equatable {
}

enum TextSize: String, CaseIterable {
    case small
    case standard
    case large
}

struct Thumbnails: Equatable {
    var lock: NSLock
    var images: String
    var waiting: String
    var failed: String
    var movedFrom: String
    var baked: String
    var plain: String
    var baking: DispatchQueue
    init(lock: NSLock, images: String, waiting: String, failed: String, movedFrom: String, baked: String, plain: String, baking: DispatchQueue) {
        lock = lock
        images = images
        waiting = waiting
        failed = failed
        movedFrom = movedFrom
        baked = baked
        plain = plain
        baking = baking
    }
}

struct WhyLines: Equatable {
    let reasons: String
    let limit: Int
    init(reasons: String, limit: Int) {
        reasons = reasons
        limit = limit
    }
}

struct AIDocument: Equatable {
    let purpose: String
    let kind: AIKind
    let title: String
    let date: String
    let amount: String
    init(purpose: String, kind: AIKind, title: String, date: String, amount: String) {
        purpose = purpose
        kind = kind
        title = title
        date = date
        amount = amount
    }
}

enum AIKind: String, CaseIterable {
    case invoice
    case receipt
    case bankStatement
    case taxDocument
    case contract
    case idDocument
    case ticket
    case resume
    case studyMaterial
    case otherDocument
}

struct AIOutline: Equatable {
    let title: String
    let parts: String
    init(title: String, parts: String) {
        title = title
        parts = parts
    }
}

struct AIPicture: Equatable {
    let summary: String
    let title: String
    let kind: AIPictureKind
    let theme: AITheme
    init(summary: String, title: String, kind: AIPictureKind, theme: AITheme) {
        summary = summary
        title = title
        kind = kind
        theme = theme
    }
}

struct AIPictureDetail: Equatable {
    let subject: String
    init(subject: String) {
        subject = subject
    }
}

enum AIPictureKind: String, CaseIterable {
    case photo
    case graphic
    case invoice
    case receipt
    case ticket
    case idDocument
    case otherDocument
}

struct AIRecording: Equatable {
    let summary: String
    let title: String
    init(summary: String, title: String) {
        summary = summary
        title = title
    }
}

struct AIRule: Equatable {
    let kinds: String
    let words: String
    let extensions: String
    let places: String
    let action: AIRuleAction
    let folder: String
    init(kinds: String, words: String, extensions: String, places: String, action: AIRuleAction, folder: String) {
        kinds = kinds
        words = words
        extensions = extensions
        places = places
        action = action
        folder = folder
    }
}

enum AIRuleAction: String, CaseIterable {
    case move
    case leaveAlone
    case keepName
}

struct AISummary: Equatable {
    let points: String
    init(points: String) {
        points = points
    }
}

enum AITheme: String, CaseIterable {
    case people
    case food
    case travel
    case nature
    case animals
    case style
    case spaces
    case sport
    case music
    case work
    case text
    case none
}

struct AIVerdict: Equatable {
    let purpose: String
    let kind: AIKind
    init(purpose: String, kind: AIKind) {
        purpose = purpose
        kind = kind
    }
}

struct AIVideo: Equatable {
    let summary: String
    let title: String
    let kind: AIVideoKind
    let theme: AITheme
    init(summary: String, title: String, kind: AIVideoKind, theme: AITheme) {
        summary = summary
        title = title
        kind = kind
        theme = theme
    }
}

enum AIVideoKind: String, CaseIterable {
    case camera
    case screenRecording
    case meeting
    case social
    case music
    case film
    case tutorial
    case gameplay
    case other
}

struct AIWrittenPicture: Equatable {
    let summary: String
    let whatItIs: String
    let whichOne: String
    let title: String
    let kind: AIPictureKind
    let theme: AITheme
    init(summary: String, whatItIs: String, whichOne: String, title: String, kind: AIPictureKind, theme: AITheme) {
        summary = summary
        whatItIs = whatItIs
        whichOne = whichOne
        title = title
        kind = kind
        theme = theme
    }
}

struct Birthday: Equatable {
    let name: String
    let month: Int
    let day: Int
    init(name: String, month: Int, day: Int) {
        name = name
        month = month
        day = day
    }
}

struct CalendarEvent: Equatable {
    let title: String
    let start: Date
    let end: Date
    let allDay: Bool
    init(title: String, start: Date, end: Date, allDay: Bool) {
        title = title
        start = start
        end = end
        allDay = allDay
    }
}

enum Certainty: String, CaseIterable {
    case weak
    case likely
    case certain
}

struct Chapter: Equatable {
    let start: Double
    let title: String
    let text: String
    init(start: Double, title: String, text: String) {
        start = start
        title = title
        text = text
    }
}

enum CodingKeys: String, CaseIterable {
    case key
    case instance
    case product
    case name
    case email
    case activated
    case checked
    case valid
    case id
    case customer
    case kind
    case payee
    case amount
    case currency
    case reference
    case from
    case to
    case flight
    case dayOfYear
    case date
    case engine
    case entries
    case size
    case modified
    case content
    case taken
    case latitude
    case longitude
    case labels
    case faces
    case text
    case vendor
    case number
    case value
    case due
    case expires
    case category
    case suggested
    case chosen
    case word
    case times
    case folder
    case renamed
    case taught
    case placed
    case edition
    case issued
    case summary
    case largestFace
    case tags
    case spoken
    case title
    case theme
    case videoKind
    case saw
    case heard
    case whatItIs
    case whichOne
    case answers
    case documentTitle
    case imageLabels
    case imageHints
    case pageCount
    case duration
    case pictureSize
    case faceCount
    case scanned
    case headings
    case sender
    case locked
    case paper
    case pageKind
    case pageKindProbability
    case codes
    case wordsMissed
    case speechUnclear
    case unopenable
    case heardAll
    case sounds
    case goodFrames
    case stillness
    case chapters
    case subtitles
    case note
    case artist
    case camera
    case software
    case speech
    case music
    case quiet
    case others
    case timing
    case gathersEvents
    case coversEvents
    case namesFromCalendar
    case renameFiles
    case tagsFiles
    case notesForSpotlight
    case folderNames
    case unsortedFolders
    case rules
    case dateStyle
    case datePosition
    case separator
    case includeAmount
    case sortIntoFolders
    case onlyUnclearNames
    case useAppleIntelligence
    case automatic
    case sortByTheme
    case gatherDuplicates
    case made
    case undone
    case batch
    case tag
    case noted
    case fileID
    case device
    case version
    case system
    case print
    case score
    case utility
    case bytes
    case lines
    case heights
    case tops
    case lefts
    case rights
    case confidence
    case error
    case isOn
    case kinds
    case words
    case extensions
    case places
    case action
    case file
    case group
    case nameHas
    case nameAlsoHas
    case nameAvoids
    case copyOf
    case datesInPaper
    case sumsInPaper
    case sure
    case why
    case model
    case seconds
    case signals
    case label
    case groups
    case withModel
    case start
    case judged
    case said
    case waiting
    case sortedToday
    case sortedThisWeek
    case comingUp
}

enum DatePosition: String, CaseIterable {
    case start
    case end
}

enum DateStyle: String, CaseIterable {
    case day
    case month
    case none
}

enum Feature: String, CaseIterable {
    case autoSort
    case askFiles
    case sumUp
    case spending
    case reminders
    case commands
}

struct Field: View {
    let name: String
    let weight: Double
    let words: Set<String>
    let ordered: String
    init(name: String, weight: Double, words: Set<String>, ordered: String) {
        name = name
        weight = weight
        words = words
        ordered = ordered
    }
    var body: some View {
        VStack { }
    }
}

struct FrameLook: Equatable {
    let close: Bool
    let lines: SaySSGSg
    let labels: String
    let faces: String
    init(close: Bool, lines: SaySSGSg, labels: String, faces: String) {
        close = close
        lines = lines
        labels = labels
        faces = faces
    }
}

struct Judgement: Equatable {
    let category: String
    let title: String?
    let date: Foundation.Date?
    let amount: String?
    let summary: String
    let theme: Tt0G5
    let videoKind: String
    let saw: Bool
    let heard: Bool?
    let whatItIs: String?
    let whichOne: String?
    init(category: String, title: String?, date: Foundation.Date?, amount: String?, summary: String, theme: Tt0G5, videoKind: String, saw: Bool, heard: Bool?, whatItIs: String?, whichOne: String?) {
        category = category
        title = title
        date = date
        amount = amount
        summary = summary
        theme = theme
        videoKind = videoKind
        saw = saw
        heard = heard
        whatItIs = whatItIs
        whichOne = whichOne
    }
}

struct Lane: Equatable {
    var free: Int
    var waiting: String
    init(free: Int, waiting: String) {
        free = free
        waiting = waiting
    }
}

struct Language: Equatable {
    let locale: Foundation.Locale
    let name: String
    let installed: Bool
    init(locale: Foundation.Locale, name: String, installed: Bool) {
        locale = locale
        name = name
        installed = installed
    }
}

struct Listed: View {
    let url: URL
    let root: String
    let modified: Date
    let size: X9b
    init(url: URL, root: String, modified: Date, size: X9b) {
        url = url
        root = root
        modified = modified
        size = size
    }
    var body: some View {
        VStack { }
    }
}

struct Mini: Equatable {
    let value: String
    let label: String
    init(value: String, label: String) {
        value = value
        label = label
    }
}

struct ModelHealth: Equatable {
    var missed: Int
    var timeouts: Int
    var restingUntil: String
    var trouble: Int
    var failures: Int
    init(missed: Int, timeouts: Int, restingUntil: String, trouble: Int, failures: Int) {
        missed = missed
        timeouts = timeouts
        restingUntil = restingUntil
        trouble = trouble
        failures = failures
    }
}

struct Moment: Equatable {
    let taken: Foundation.Date?
    let latitude: Double?
    let longitude: Double?
    let labels: String
    let faces: Int
    let text: String
    init(taken: Foundation.Date?, latitude: Double?, longitude: Double?, labels: String, faces: Int, text: String) {
        taken = taken
        latitude = latitude
        longitude = longitude
        labels = labels
        faces = faces
        text = text
    }
}

struct Month: Equatable {
    let start: Date
    let value: Double
    init(start: Date, value: Double) {
        start = start
        value = value
    }
}

enum MonthUnit: String, CaseIterable {
    case money
    case count
    case bytes
}

enum OccasionKind: String, CaseIterable {
    case wedding
    case birthday
    case graduation
    case christmas
    case diwali
    case halloween
    case newYear
    case concert
    case festival
    case sports
    case party
    case trip
}

enum Outcome: String, CaseIterable {
    case translated
    case needsLanguage
    case unsupported
}

struct PartiallyGenerated: Equatable {
    let id: UUID
    let kinds: SaySSGSg
    let words: SaySSGSg
    let extensions: SaySSGSg
    let places: SaySSGSg
    let action: AIRuleAction
    let folder: String?
    let name: String?
    let title: String?
    let parts: SaySSGSg
    let points: SaySSGSg
    let answer: String?
    let files: SaySiGSg
    let purpose: String?
    let kind: AIKind
    let date: String?
    let amount: String?
    let subject: String?
    let summary: String?
    let whatItIs: String?
    let whichOne: String?
    let theme: AITheme
}

enum Period: String, CaseIterable {
    case calendar
    case financial
    case month
}

struct Prepared: Equatable {
    let signature: Int
    let fields: String
    let unit: SaySfGSg
    init(signature: Int, fields: String, unit: SaySfGSg) {
        signature = signature
        fields = fields
        unit = unit
    }
}

struct PrintedCode: Equatable {
    let kind: Kind
    let payee: String?
    let amount: Double?
    let currency: String?
    let reference: String?
    let from: String?
    let to: String?
    let flight: String?
    let dayOfYear: Int?
    let date: String?
    init(kind: Kind, payee: String?, amount: Double?, currency: String?, reference: String?, from: String?, to: String?, flight: String?, dayOfYear: Int?, date: String?) {
        kind = kind
        payee = payee
        amount = amount
        currency = currency
        reference = reference
        from = from
        to = to
        flight = flight
        dayOfYear = dayOfYear
        date = date
    }
}

struct Reason: Equatable {
    let installed: SS3app_t
    let untouched: Si4days_t
    let alike: SS4best_t
    let large: String
    let kind: Kind
    let text: String
    init(installed: SS3app_t, untouched: Si4days_t, alike: SS4best_t, large: String, kind: Kind, text: String) {
        installed = installed
        untouched = untouched
        alike = alike
        large = large
        kind = kind
        text = text
    }
}

struct RecordingOutline: Equatable {
    let title: String?
    let chapters: String
    init(title: String?, chapters: String) {
        title = title
        chapters = chapters
    }
}

struct Row: View {
    let title: String
    let detail: String
    let value: String
    let fraction: Double?
    let date: Foundation.Date?
    let urgent: Bool
    let files: String
    init(title: String, detail: String, value: String, fraction: Double?, date: Foundation.Date?, urgent: Bool, files: String) {
        title = title
        detail = detail
        value = value
        fraction = fraction
        date = date
        urgent = urgent
        files = files
    }
    var body: some View {
        VStack { }
    }
}

struct Sample: Equatable {
    let time: Double
    let brightness: Double
    let contrast: Double
    let detail: Double
    let small: String
    init(time: Double, brightness: Double, contrast: Double, detail: Double, small: String) {
        time = time
        brightness = brightness
        contrast = contrast
        detail = detail
        small = small
    }
}

struct Section: Equatable {
    let title: String
    let note: String?
    let rows: String
    init(title: String, note: String?, rows: String) {
        title = title
        note = note
        rows = rows
    }
}

enum Separator: String, CaseIterable {
    case space
    case dash
    case underscore
}

struct Shown: Equatable {
    let image: String
    init(image: String) {
        image = image
    }
}

struct Signs: Equatable {
    let category: String
    let settling: String
    let pointing: String
    let headings: String
    init(category: String, settling: String, pointing: String, headings: String) {
        category = category
        settling = settling
        pointing = pointing
        headings = headings
    }
}

struct SimilarPhotos: Equatable {
    let best: URL
    let others: String
    init(best: URL, others: String) {
        best = best
        others = others
    }
}

struct SpokenPiece: Equatable {
    let start: Double
    let text: String
    init(start: Double, text: String) {
        start = start
        text = text
    }
}

struct Still: Equatable {
    let url: URL
    let image: String
    let taken: Date
    let latitude: Double?
    let longitude: Double?
    let score: Float
    init(url: URL, image: String, taken: Date, latitude: Double?, longitude: Double?, score: Float) {
        url = url
        image = image
        taken = taken
        latitude = latitude
        longitude = longitude
        score = score
    }
}

enum TidyError: String, CaseIterable {
    case missing
    case timedOut
}

enum Timing: String, CaseIterable {
    case arrival
    case hourly
    case evening
}

struct Turns: Equatable {
    var size: Int
    var taken: Int
    var waiting: String
    init(size: Int, taken: Int, waiting: String) {
        size = size
        taken = taken
        waiting = waiting
    }
}

enum VideoKind: String, CaseIterable {
    case camera
    case screenRecording
    case meeting
    case social
    case music
    case film
    case tutorial
    case gameplay
    case other
}

struct Vigil: Equatable {
    var turns: Turns
    var misses: Int
    var restingUntil: String
    var hasAnswered: Bool
    var silences: Int
    init(turns: Turns, misses: Int, restingUntil: String, hasAnswered: Bool, silences: Int) {
        turns = turns
        misses = misses
        restingUntil = restingUntil
        hasAnswered = hasAnswered
        silences = silences
    }
}

struct Words: Equatable {
    let settling: String
    let pointing: String
    let headings: String
    init(settling: String, pointing: String, headings: String) {
        settling = settling
        pointing = pointing
        headings = headings
    }
}


struct NotSureChip: View {
    var body: some View { VStack { } }
}

