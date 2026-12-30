import SwiftUI
import TidyCore

// Tidy/OverviewView.swift — the shop's front desk.
// Evidence (FF_FILE_MAP + session 15 decode of body 0x1001f5c20):
//   OverviewView, Nudge(+Kind), NudgeRow, Reminders.Problem, DetailsCard (the
//   permissions types live in Permissions.swift — session 40 moved them);
//   plus the body tree's own members: firstSteps(wide:) 0x1001f7604 (Optional — Bloom +
//   text + two optional Pill buttons + step rows), needs([Nudge]) 0x1001f8228,
//   hero(_:before:wide:) 0x1001f839c (Digest, Int, Bool), recent (getter
//   0x1001f8b9c — HistoryEntry grouped by day), kinds(of:) 0x1001f93d4 (by
//   FileCategory), origins(of:) (by site hosts + count), DashHeader, DashColumns.
//   Body: onGeometryChange(for:of:action:){ frame(9-param){ padding.padding {
//   VStack { DashHeader<EmptyView>, _ConditionalContent<
//     _ConditionalContent<firstSteps(wide:), needs([Nudge])>,
//     _ConditionalContent<hero(before:wide:), DashColumns<recent, kinds,
//     origins>>> } } } } — the wide/narrow switch drives the layout.
// Strings (de.lproj 519-559, exact): "Overview", "Your week, " + "at a
// glance", "Needs you", "Nothing needs you.", "Every file is in its place,
// and nothing is due.", "Sorted/Renamed/Copies/Waiting this week" with
// captions "given clear names", "gathered, none deleted", "auto-sort is on",
// "for you to sort", "Sorted each day", "Busiest: \(day), \(count) files", "What came
// in", "Nothing yet this week.", "Where they came from", "Downloads say which
// site they came from; they'll be listed here.", "Lately", "All of History",
// "When File Florist sorts files, each day appears here.", "Review",
// "Let new files sort themselves", "With auto-sort, downloads and
// screenshots are filed as they arrive. Undo is always in History."

struct OverviewView: View {
    @Environment(AppModel.self) private var model
    @State private var wide = true

    var body: some View {
        ScrollView {
            let content = mainContent
            VStack(spacing: 18) {
                DashHeader(eyebrow: "Overview", before: "Your week, ",
                           accent: "at a glance",
                           line: "This page fills in as File Florist sorts: what came in, from where, and what needs you.")
                content
            }
            .padding(28)
            .frame(maxWidth: wide ? 900 : 640, alignment: .leading)
        }
        .onGeometryChange(for: Bool.self) { proxy in
            proxy.size.width > 720
        } action: { newValue in
            wide = newValue
        }
        .task {
            await loadOrigins()
        }
        // Session 35: every page sets its OWN window title (navigationTitle
        // call sites: FolderView 0x100112398, HistoryView 0x100179b54 + the
        // subtitle 0x100179be8, FileMapView 0x1000fc3a4 "File Map", InsightsView
        // 0x10018d478 "Insights", OverviewView 0x1001f63f8 "Today", BrowserView
        // 0x1000a3c00 FileManager.displayName(atPath: location.path), KeyPage
        // 0x100244b30 "File Florist", SpendingView 0x1002bf7e8 "Spending",
        // InsightDetailView 0x10019e0f8 insight.title; each preceded by
        // toolbarBackgroundVisibility(.hidden, for: .windowToolbar) [0x100179a38
        // etc., Visibility 2] then toolbar(removing: .title) [0x100179ab8 etc.]).
        // MainView sets no title itself (navscan over all 147k symbols).
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar(removing: .title)
        .navigationTitle("Today")
    }

    /// The desk's body below the header (extracted so the body type-checks in time).
    @ViewBuilder
    private var mainContent: some View {
        if model.folders.isEmpty && model.history.isEmpty {
            firstSteps(wide: wide)
        } else if let nudges = needs, !nudges.isEmpty {
            needsView(nudges)
        } else {
            heroView(digest, before: 7, wide: wide)
            DashColumns(wide: wide, trailingWidth: 260,
                        leading: { latelyColumn(recent: recent) },
                        trailing: {
                            VStack(alignment: .leading, spacing: 14) {
                                cameInColumn(kinds: kinds(of: digest))
                                whereFromColumn(origins: whereFrom)
                            }
                        })
        }
    }

    /// The where-froms panel loads in the view's task (the disk reads are
    /// async — see origins(of:)).
    @State private var whereFrom: [(site: String, hosts: Set<String>, count: Int)] = []

    private func loadOrigins() async {
        whereFrom = await Self.origins(of: model.history)
    }

    // MARK: the empty desk (first run)

    /// Evidence: 0x1001f7604 — Optional (only before anything is watched):
    /// a framed VStack of Bloom + Text + two optional Pill buttons, then a
    /// VStack of step(_: LocalizedStringKey) rows.
    private func firstSteps(wide: Bool) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                Bloom(size: 40, open: true)
                    .frame(width: 64, height: 64)
                Text("Choose a folder like Downloads or Desktop. Nothing moves until you say.")
                    .font(.system(size: 12.5 * Studio.textScale, design: .serif))
                    .foregroundStyle(Studio.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
                HStack(spacing: 12) {
                    Button {
                        model.addFolder()
                    } label: {
                        Text("Add Folder…")
                    }
                    .buttonStyle(PillButtonStyle(prominent: true))
                    if model.access == .unlicensed {
                        Button {
                            model.welcomed = true
                            model.practiseInTour()
                        } label: {
                            Text("See It Work First")
                        }
                        .buttonStyle(PillButtonStyle())
                    }
                }
            }
            .frame(maxWidth: 480)
            // The original applies StudioCard as a modifier after the
            // content's own padding (session 32): padding → frame → card.
            VStack(alignment: .leading, spacing: 12) {
                // closure #2 0x1001fb6d0: step(icon, title, line) ×3 with the
                // numbered badges "1" "2" "3" — every string a small string.
                step("1", "Sort a folder", "Look the suggestions over, rename anything, then Sort.")
                step("2", "Turn on auto-sort", "New downloads and screenshots are filed as they arrive.")
                step("3", "Find files by what they are", "“the lease”, “coffee receipt”: in the search field.")
            }
                .padding(20)
                .studioCard(radius: 16)
        }
    }

    /// One numbered step of the first-run card.
    /// Evidence: step(_: String, LocalizedStringKey) from the firstSteps tree.
    /// One numbered step (original `step in _56FDA1D2…(String, LocalizedStringKey,
    /// LocalizedStringKey)`): the badge, the title and its line.
    private func step(_ number: String, _ title: LocalizedStringKey, _ line: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Studio.accent)
                .frame(width: 18, height: 18)
                .background(Circle().fill(Studio.accent.opacity(0.12)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5 * Studio.textScale, design: .serif))
                    .foregroundStyle(Studio.ink)
                Text(line)
                    .font(.system(size: 11.5 * Studio.textScale, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
        }
    }

    // MARK: needs you

    /// The nudges the desk has for you this week.
    private var needs: [Nudge]? {
        let nudges = model.nudges(rules: [])
        return nudges.isEmpty ? nil : nudges
    }

    private func needsView(_ nudges: [Nudge]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            CapsLabel(text: "Needs you", color: Studio.muted)
            ForEach(nudges) { nudge in
                NudgeRow(nudges: [nudge])
            }
        }
        .frame(maxWidth: 640, alignment: .leading)
    }

    // MARK: the week's numbers

    /// The week's digest (placeholder shape until the Digest type lands).
    private var digest: Digest {
        Digest(history: model.history, days: 7, now: .now)
    }

    /// The hero (original closure 0x1001f9c78, session 39): one figure and a
    /// caption, not four counters —
    ///   Bloom(size: 44?) .frame(width: 48, height: 48, alignment: .leading);
    ///   Text(count == 1 ? "1 file is ready to sort" : "\(count) files are ready
    ///   to sort" / "Your folders are in order" / "Add a folder to begin")
    ///   .font(.custom("HiraMinProN-W6", fixedSize: 26 * scale)).foregroundStyle(…);
    ///   Text(caption).font(.system(size: 13.5 * scale, design: .serif));
    ///   then the optional pill row (closure 0x1001fab2c, every button
    ///   .buttonStyle(PillButtonStyle()), .padding(.top, 4)):
    ///   "Look Them Over" → selection = .folder(…) (0x1001fb4f8),
    ///   "Add a Folder…" → AppModel.addFolder() (0x10005d90c),
    ///   "Take the Lesson" → refreshAIStatus(); tourStops = TourStop.lesson(model);
    ///   withAnimation { showWindow(nil) } (0x100308e54).
    private func heroView(_ digest: Digest, before days: Int, wide: Bool) -> some View {
        let count = model.waitingCount
        let hasFolders = !model.folders.isEmpty
        let figure: LocalizedStringKey = count == 1 ? "1 file is ready to sort"
            : count > 1 ? "\(count) files are ready to sort"
            : hasFolders ? "Your folders are in order" : "Add a folder to begin"
        let caption: LocalizedStringKey = count > 0
            ? "Each has a new name and a folder waiting. Look them over, then sort them in one go. Undo puts everything back."
            : hasFolders ? "New files that land in your folders will show up here, ready to sort."
            : "Choose a folder like Downloads or Desktop. Nothing moves until you say."
        let waitingFolder = model.folders.first { (model.states[$0]?.waitingBeyond ?? 0) > 0 }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                Bloom(size: 44, open: true)
                    .frame(width: 48, height: 48, alignment: .leading)
                Text(figure)
                    .font(.custom("HiraMinProN-W6", fixedSize: 26 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
            }
            Text(caption)
                .font(.system(size: 13.5 * Studio.textScale, design: .serif))
                .foregroundStyle(Studio.muted)
                .fixedSize(horizontal: false, vertical: true)
            if count > 0 || !hasFolders || !model.welcomed {
                HStack(spacing: 8) {
                    if let waitingFolder {
                        Button("Look Them Over") {
                            model.selection = .folder(waitingFolder)
                        }
                        .buttonStyle(PillButtonStyle(prominent: true))
                    }
                    if !hasFolders {
                        Button("Add a Folder…") {
                            model.addFolder()
                        }
                        .buttonStyle(PillButtonStyle())
                    }
                    if !model.welcomed {
                        Button("Take the Lesson") {
                            model.refreshAIStatus()
                            model.tourStops = TourStop.lesson(model)
                            withAnimation(Studio.snap) {
                                model.showWindow(nil)
                            }
                        }
                        .buttonStyle(PillButtonStyle())
                    }
                }
                .padding(.top, 4)
            }
        }
            .padding(20)
            .studioCard(radius: 16)
    }

    // MARK: the columns

    /// Evidence: recent getter — HistoryEntry values grouped/sorted by day.
    private var recent: [(key: Date, value: [HistoryEntry])] {
        Dictionary(grouping: model.history, by: { Calendar.current.startOfDay(for: $0.date) })
            .sorted { $0.key > $1.key }
    }

    /// Evidence: kinds(of:) — grouped by FileCategory as (kind, count) pairs.
    /// DashColumns' ForEach evidence: ForEach<[(kind: TidyCore.FileCategory,
    /// count: Swift.Int)], TidyCore.FileCategory, …> — the ID type is FileCategory.
    private func kinds(of digest: Digest) -> [(kind: FileCategory, count: Int)] {
        digest.kinds
    }

    /// Where files came from, by site, each with every host seen and a count.
    /// Evidence: static Tidy.OverviewView.origins(of: [TidyCore.HistoryEntry])
    /// async -> [(site: Swift.String, hosts: Swift.Set<Swift.String>, count:
    /// Swift.Int)] — async because each entry's where-froms are read from disk
    /// via TidyCore.FileInspector.origins(of:) (xattr kMDItemWhereFroms →
    /// PropertyListSerialization), grouped with Dictionary(grouping:by:),
    /// then .sorted(by:) on the (key, hosts, count) tuples (stableSortImpl
    /// specializations 0x100208f60/0x100209250).
    static func origins(of entries: [TidyCore.HistoryEntry]) async -> [(site: String, hosts: Set<String>, count: Int)] {
        var groups: [String: (hosts: Set<String>, count: Int)] = [:]
        for entry in entries {
            let whereFroms = FileInspector.origins(of: entry.from)
            guard !whereFroms.isEmpty else { continue }
            let hosts = Set(whereFroms.compactMap { URL(string: $0)?.host ?? $0 })
            let site = hosts.first ?? whereFroms.first ?? ""
            if site.isEmpty { continue }
            groups[site, default: ([], 0)].hosts.formUnion(hosts)
            groups[site]!.count += 1
        }
        return groups
            .map { (site: $0.key, hosts: $0.value.hosts, count: $0.value.count) }
            .sorted { $0.count > $1.count }
    }
}

/// The desk's title band.
/// Evidence: DashHeader<EmptyView> generic (an optional leading slot).
// DashHeader lives in CommandBar.swift (file-pool evidence: Tidy/CommandBar owns Tidy.DashHeader)

/// The three column bodies of the desk (lately / what came in / where from),
/// kept as functions so DashColumns' leading/trailing slots type-check fast.
/// Column strings: "Lately", "What came in", "Where they came from" +
/// empty states ("When File Florist sorts files, each day appears here.",
/// "Nothing yet this week.", "Downloads say which site they came from; they'll be listed here.").
func latelyColumn(recent: [(key: Date, value: [HistoryEntry])]) -> some View {
    // The original applies StudioCard as a modifier after the
    // content's own padding (session 32): padding → frame → card.
    VStack(alignment: .leading, spacing: 10) {
        CardTitle(title: "Lately", note: nil)
        if recent.isEmpty {
            Text("When File Florist sorts files, each day appears here.")
                .font(.system(size: 11.5, design: .serif))
                .foregroundStyle(Studio.muted)
        } else {
            ForEach(recent.prefix(5), id: \.key) { day in
                HStack {
                    Text(day.key, format: .dateTime.month().day())
                        .font(.system(size: 11.5, design: .serif))
                        .foregroundStyle(Studio.muted)
                    Spacer()
                    Text("\(day.value.count)")
                        .font(.custom("HiraginoSans-W6", fixedSize: 12 * Studio.textScale))
                        .foregroundStyle(Studio.ink)
                }
            }
        }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .studioCard(radius: 16)
}

private func cameInColumn(kinds: [(kind: FileCategory, count: Int)]) -> some View {
    // The original applies StudioCard as a modifier after the
    // content's own padding (session 32): padding → frame → card.
    VStack(alignment: .leading, spacing: 10) {
        CardTitle(title: "What came in", note: nil)
        if kinds.isEmpty {
            Text("Nothing yet this week.")
                .font(.system(size: 11.5, design: .serif))
                .foregroundStyle(Studio.muted)
        } else {
            ForEach(kinds.prefix(6), id: \.kind) { entry in
                HStack {
                    Text(entry.kind.label)
                        .font(.system(size: 11.5, design: .serif))
                        .foregroundStyle(Studio.muted)
                    Spacer()
                    Text("\(entry.count)")
                        .font(.custom("HiraginoSans-W6", fixedSize: 12 * Studio.textScale))
                        .foregroundStyle(Studio.ink)
                }
            }
        }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .studioCard(radius: 16)
}

private func whereFromColumn(origins: [(site: String, hosts: Set<String>, count: Int)]) -> some View {
    // The original applies StudioCard as a modifier after the
    // content's own padding (session 32): padding → frame → card.
    VStack(alignment: .leading, spacing: 10) {
        CardTitle(title: "Where they came from", note: nil)
        if origins.isEmpty {
            Text("Downloads say which site they came from; they'll be listed here.")
                .font(.system(size: 11.5, design: .serif))
                .foregroundStyle(Studio.muted)
        } else {
            ForEach(origins.prefix(6), id: \.site) { origin in
                HStack {
                    Text(origin.site)
                        .font(.system(size: 11.5, design: .serif))
                        .foregroundStyle(Studio.muted)
                    Spacer()
                    Text("\(origin.count)")
                        .font(.custom("HiraginoSans-W6", fixedSize: 12 * Studio.textScale))
                        .foregroundStyle(Studio.ink)
                }
            }
        }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .studioCard(radius: 16)
}

/// The three columns of the desk: lately, what came in, where from.
/// Evidence: DashColumns<_ConditionalContent<(recent, kinds, origins)>> —
/// each column optional (empty states have their own strings).
struct DashColumns<Leading: View, Trailing: View>: View {
    let wide: Bool
    var trailingWidth: CGFloat
    var leading: Leading
    var trailing: Trailing

    init(wide: Bool, trailingWidth: CGFloat,
         @ViewBuilder leading: () -> Leading,
         @ViewBuilder trailing: () -> Trailing) {
        self.wide = wide
        self.trailingWidth = trailingWidth
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        if wide {
            HStack(alignment: .top, spacing: 14) {
                leading
                    .frame(maxWidth: .infinity, alignment: .leading)
                trailing
                    .frame(width: trailingWidth, alignment: .leading)
            }
        } else {
            VStack(alignment: .leading, spacing: 14) {
                leading
                trailing
            }
        }
    }
}

/// The week's shape (placeholder until the Digest type is decoded).
/// The week's digest: what was sorted, how that compares with the week
/// before, and what kind led.
/// Evidence: Tidy.Digest.init(history: [TidyCore.HistoryEntry], days: Int,
/// now: Date) -> Tidy.Digest (0x10020bef4; the init maps + groups entries
/// by FileCategory into (kind, count) tuples and sorts them —
/// stableSortImpl specializations) and Tidy.Digest.sentence.getter : String
/// (0x10020d56c — composes the localized sentence via String.localized).
/// Sentence strings (de 340–344): "%lld files sorted this week" /
/// "%lld more than the week before" / "%lld fewer than the week before" /
/// "Busiest: \(day), \(count) files" / "Nothing sorted this week yet. New files
/// will show up here as File Florist sorts them.".
struct Digest: Equatable {
    var history: [TidyCore.HistoryEntry] = []
    var days: Int = 7
    var now: Date = .now

    init(history: [TidyCore.HistoryEntry], days: Int, now: Date) {
        self.history = history
        self.days = days
        self.now = now
    }

    init() { }

    /// The entries inside the digest's window.
    var window: [TidyCore.HistoryEntry] {
        let start = Calendar.current.date(byAdding: .day, value: -days, to: now) ?? now
        return history.filter { $0.date > start }
    }

    /// The kinds the window sorted, most first.
    /// Evidence: the init's Dictionary(grouping: FileCategory) →
    /// (kind, count) tuples, .sorted(by:) — the same tuples the kinds
    /// column's ForEach takes.
    var kinds: [(kind: FileCategory, count: Int)] {
        var counts: [FileCategory: Int] = [:]
        for entry in window {
            if let kind = entry.category {
                counts[kind, default: 0] += 1
            }
        }
        return counts
            .map { (kind: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    /// The one line the hero shows under the figures.
    /// Evidence: sentence.getter : String — localized composition.
    var sentence: String {
        let sorted = window.count
        if sorted == 0 {
            return "Nothing sorted this week yet. New files will show up here as File Florist files them.".localized
        }
        // 0x100204a9c: "1 file sorted this week" / "%lld files sorted this
        // week" + ", mostly " + kind + " and " + kind + "." + "%lld copies
        // gathered." / "1 copy gathered."
        var line = (sorted == 1 ? "1 file sorted this week" : "\(sorted) files sorted this week").localized
        if let top = kinds.first {
            line += ", mostly ".localized + top.kind.label
            if kinds.count > 1 {
                line += " and ".localized + kinds[1].kind.label
            }
            line += "."
        }
        let copies = window.filter { ($0.tag ?? "").lowercased().contains("copy") }.count
        if copies == 1 {
            line += " " + "1 copy gathered.".localized
        } else if copies > 1 {
            line += " \(copies) copies gathered.".localized
        }
        return line
    }
}

/// One watched folder's summary.
struct WatchedFolderCard: View {
    @Environment(AppModel.self) private var model
    let folder: URL

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "folder")
                    .foregroundStyle(Studio.serif)
                Text(folder.lastPathComponent)
                    .font(.custom("HiraginoSans-W6", fixedSize: 14 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Spacer()
                Text(model.state(for: folder).pending.count, format: .number)
                    .font(.system(size: 11.5, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
            NudgeRow(nudges: model.nudges(rules: []))
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Studio.card))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
    }
}

/// The little suggestions under a folder.
private struct NudgeRow: View {
    let nudges: [Nudge]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(nudges) { nudge in
                HStack(spacing: 8) {
                    Image(systemName: nudge.symbol)
                        .foregroundStyle(Studio.serif)
                    Text(nudge.title)
                        .font(.system(size: 11.5, design: .serif))
                        .foregroundStyle(Studio.muted)
                }
            }
        }
    }
}

struct Nudge: Equatable, Identifiable {
    let id: String
    let kind: Kind
    let symbol: String
    let title: String
    let detail: String
    let action: String
    var urgent: Bool
    init(id: String, kind: Kind, symbol: String, title: String, detail: String, action: String, urgent: Bool) {
        self.id = id
        self.kind = kind
        self.symbol = symbol
        self.title = title
        self.detail = detail
        self.action = action
        self.urgent = urgent
    }

    /// Evidence: __swift5_fieldmd "enum Tidy.Nudge.Kind" — eight cases in this
    /// order (waiting/due/expires carry the file, rule the suggestion); the
    /// switch in AppModel.act(on:) 0x1001f488c walks the same tags.
    enum Kind: Equatable {
        case waiting(URL)
        case due(URL)
        case expires(URL)
        case rule(RuleSuggestion)
        case cleanup
        case similar
        case autoSort
        case intelligence
    }
}
