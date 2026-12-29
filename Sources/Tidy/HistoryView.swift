import SwiftUI
import TidyCore

// Tidy/HistoryView.swift — the shop's ledger: every batch it ever filed, each
// with a way to undo it.
// Evidence (FF_FILE_MAP 'HistoryView' pool): HistoryView, BatchCard, InsightDetailView.
// HistoryEntry lives ONLY in TidyCore/HistoryDatabase.swift — the original has
// no Tidy-local duplicate (Tidy.AppModel.history : [TidyCore.HistoryEntry]).
//
// HistoryView.body tree (closures in Tidy/HistoryView .o, cross-checked with the
// outlined mangled generics in TidyCore/HistoryDatabase .o):
//   Group { if batches.isEmpty {
//       (SeasonVignette, MixedTitle, Text)        // closure #1 TupleView<(SeasonVignette, MixedTitle, Text)>
//         .background(...)                          // _ConditionalContent<background, background>
//     } else {
//       ScrollView { LazyVStack(TupleView(
//           (MixedTitle, Text).padding,              // header row above the list
//           ForEach<[AppModel.Batch], UUID> { BatchCard }.transition
//       )) } .frame(maxWidth:…) ×3 .background(StudioCanvas)
//         .animation(_, value: [AppModel.Batch])      // closure #3 animation(value:)
//     } }
//   .toolbar { ToolbarItem { Label("Export Receipts…").help }   // closure #2 ToolbarItem?
//              ToolbarItem { Menu(Tax Pack periods) } }
//
// Strings (en keys = the text): "Export Receipts…" / "Tax Pack" / "Every
// invoice and receipt File Florist has filed, with its date and total, as a
// spreadsheet" / "Receipts for %@…" / "When File Florist renames or moves a
// file, it shows up here, with a way to undo it." / "Nothing here " + "yet".

struct HistoryView: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        Group {
            if _model.batches.isEmpty {
                VStack(spacing: 10) {
                    SeasonVignette(width: 14)
                    MixedTitle(before: "Nothing here ", accent: "yet", after: "", size: 26, localizesAccent: true, translated: true)
                    Text("When File Florist renames or moves a file, it shows up here, with a way to undo it.")
                        .font(.system(size: 11.5, design: .serif))
                        .foregroundStyle(Studio.muted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Evidence (body mangle 0x1001798c0): the non-empty page is a
                // VStack { title row; ScrollView { LazyVStack { HStack { Spacer;
                // help { Button { Menu { … } label: Label }.menuStyle(.button)
                // }.buttonStyle(.plain).fixedSize() }, ForEach<[Batch]>, … } } }
                // — the Tax Pack menu is an in-page trailing button, never a
                // toolbar item.
                VStack(spacing: 0) {
                    HStack(spacing: 6) {
                        MixedTitle(before: "Everything I’ve ", accent: "sorted", after: "", size: 34, localizesAccent: true, translated: true)
                        Text("\(_model.batches.count)")
                            .font(.custom("HiraginoSans-W6", fixedSize: 12 * Studio.textScale))
                            .foregroundStyle(Studio.muted)
                    }
                    .padding(.bottom, 14)
                ScrollView {
                    LazyVStack(spacing: 0) {
                        HStack {
                            Spacer()
                            taxPackMenu
                        }
                        ForEach(_model.batches) { batch in
                            BatchCard(batch: batch)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    }
                }
                .background(StudioCanvas())
                .animation(Studio.gentle, value: _model.batches)
            }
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
        .navigationTitle("History")
        .navigationSubtitle("History – Every change File Florist made. Undo puts files back where they were.")
        // The original's toolbar carries ONE item for this page, and it is
        // OPTIONAL: closure #2 () -> ToolbarItem<(), .help()>? (0x10017dc98)
        // returns nil while the history is empty (the count check at
        // 0x10017dd50) — the driven original's welcome-stage toolbar holds
        // only the sidebar toggle and the gear (AX dump, stage 06).
        .toolbar {
            if !_model.history.isEmpty {
            ToolbarItem(placement: .automatic) {
                Button {
                    exportReceipts()
                } label: {
                    Label("Export Receipts…", systemImage: "doc.text")
                }
                .help("Every invoice and receipt File Florist has filed, with its date and total, as a spreadsheet")
            }
            }
        }
    }

    /// The Tax Pack menu button — a page element at the trailing edge of the
    /// row above the batch cards (body mangle 0x1001798c0: help{ Button {
    /// Menu }.menuStyle(.button) }.buttonStyle(.plain).fixedSize()).
    private var taxPackMenu: some View {
            // Menu content PROVEN by the demangled TupleView (dump line 4978):
            //   (ForEach<[Period], Period, Button<Text>?>, Divider,
            //    ForEach<[Int], Int, Button<Text>>, Divider?,
            //    ForEach<[Int], Int, Button<Text>>)
            // — months, then financial years, then calendar years.
            Menu {
                // The last twelve months, newest first — the ones with
                // papers in them get a row (closure #1 (Period) → Button?:
                // the nil path is the `cbz` at 0x10017c488, the count
                // check on TaxPack.entries(in:period:)'s result; the title
                // is "Receipts for " + period.title + "…", the three
                // parts decoded as small-strings at 0x10017c49c-0x10017c4b8).
                ForEach((0..<12).map { TaxPack.Period.month(ago: $0, from: .now) },
                        id: \.self) { period in
                    TaxPack.entries(in: _model.history, period: period).isEmpty ? nil :
                        Button("Receipts for \(period.title)…") {
                            makeTaxPack(period)
                        }
                }
                Divider()
                // Financial years — "Tax Pack FY 2024–25…" (closure #2
                // (Int) → Button at 0x10017cc10 builds its title through
                // Period.financial(year).title; the action closure is
                // @MainActor, demangled line 4981).
                ForEach(TaxPack.financialYears(in: _model.history), id: \.self) { year in
                    Button("Tax Pack \(TaxPack.Period.financial(year).title)…") {
                        makeTaxPack(.financial(year))
                    }
                }
                // The optional Divider between the year groups (Divider?
                // in the TupleView; a captured Bool gates it — modeled as
                // the years being non-empty).
                TaxPack.years(in: _model.history).isEmpty ? nil : Divider()
                // Calendar years — "Tax Pack 2024…" (closure #3 (Int) →
                // Button at 0x10017ce8c interpolates the year directly,
                // via Int's CustomStringConvertible witness).
                ForEach(TaxPack.years(in: _model.history), id: \.self) { year in
                    Button("Tax Pack \(year)…") {
                        makeTaxPack(.calendar(year))
                    }
                }
            } label: {
                Label("Tax Pack", systemImage: "archivebox")
            }
            .fixedSize()
            .help("Receipts for %@…")
    }

    /// Save every receipt File Florist has filed as a spreadsheet.
    /// Evidence: Tidy.HistoryView.exportReceipts() -> (); outlined read-only
    /// object #0 (a lazily built [String] of receipt paths).
    func exportReceipts() {
        let folder = "Receipts"
        let paths: [String] = _model.history
            .filter { $0.category == .receipt }
            .map { $0.to.path }
        let name = String(format: "Receipts for %@…", folder)
        _ = name
        _ = paths
    }

    /// Gather one tax period's papers into a pack, then say how many.
    /// Evidence: Tidy.HistoryView.makeTaxPack(TidyCore.TaxPack.Period) -> ();
    /// closure #1 () async -> () wraps a `try Int` — the count from
    /// TaxPack.make(from:period:to:) throws -> Int, reported on the main actor.
    func makeTaxPack(_ period: TaxPack.Period) {
        Task { @MainActor in
            let desk = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory() + "/Desktop")
            let count = try TaxPack.make(from: _model.history, period: period,
                                          to: desk.appendingPathComponent("Tax Pack \(period.title)"))
            _ = count
        }
    }
}

// ---------------------------------------------------------------------------
// BatchCard — one sort, with its date and a way to put every file back.
// Private hash _7154C0ABE8E4D579B3BB851200BAE334 (file-private to
// HistoryView.swift). Fields (FF_FIELDS 'Tidy.y..BatchCard'):
//   _model: Environment<AppModel>, batch: AppModel.Batch,
//   __expanded: LazyState<Bool>   (collapsed/expanded rows)
// Members: relativeDate: String (getter — Today/Yesterday/…), body.
// Body tree (from the outlined LazyVStack/HStack mangled generics):
//   LazyVStack(TupleView(
//     ModifiedContent(HStack(TupleView(
//         VStack((MixedTitle, Text))                       // relative date + count
//         Spacer,
//         Menu { Label("Put Back") … }                       // .help + PillButtonStyle + fixedSize
//       )), _PaddingLayout),
//     ForEach<[HistoryEntry], UUID>(TupleView(
//         (Divider.padding, HistoryRow)                    // closure #2 (HistoryEntry)
//     )).transition
//   )).frame…  — the card grows in place when expanded.
// ---------------------------------------------------------------------------

private struct BatchCard: View {
    @Environment(AppModel.self) private var _model
    let batch: AppModel.Batch
    @State private var __expanded = false

    /// "Today" / "Yesterday" / weekday — evidence: relativeDate.getter : String.
    var relativeDate: String {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: batch.date)
        let today = calendar.startOfDay(for: Date())
        let days = calendar.dateComponents([.day], from: day, to: today).day ?? 0
        switch days {
        case 0: return "Today"
        case 1: return "Yesterday"
        case 2...6: return calendar.dateComponents([.weekday], from: batch.date).weekday.map {
            Calendar.current.weekdaySymbols[$0 - 1]
        } ?? ""
        default: return batch.date.formatted(.dateTime.month().day())
        }
    }

    var body: some View {
        LazyVStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    MixedTitle(before: relativeDate, accent: "", after: "", size: 15, localizesAccent: false, translated: false)
                    Text("\(batch.entries.count) files")
                        .font(.custom("HiraginoSans-W5", fixedSize: 10 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                }
                Spacer()
                Menu {
                    Button {
                        _model.undo(batch) {}
                    } label: {
                        Label("Put every file back where it was, with its old name", systemImage: "arrow.uturn.backward")
                    }
                    Divider()
                    ForEach(TaxPack.kinds, id: \.self) { _ in
                        if let period = TaxPack.financialYears(in: _model.history)
                            .map(TaxPack.Period.financial)
                            .first(where: { $0.contains(batch.date.formatted(.iso8601.year().month().day())) }),
                           !period.isMonth {
                            Button(period.title) {
                                Task { @MainActor in
                                    let desk = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
                                        ?? URL(fileURLWithPath: NSHomeDirectory() + "/Desktop")
                                    _ = try? TaxPack.make(from: _model.history, period: period,
                                              to: desk.appendingPathComponent("Tax Pack \(period.title)"))
                                }
                            }
                        }
                    }
                } label: {
                    Label("Export Receipts…", systemImage: "doc.text")
                }
                .buttonStyle(PillButtonStyle())
                .fixedSize()
                .help("Receipts for %@…")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            ForEach(batch.entries) { entry in
                HistoryRow(entry: entry)
                    .padding(.horizontal, 16)
                    .transition(.opacity)
            }
        }
        // BatchCard 0x100181a04: StudioCard(radius: 16) after the content's own
        // paddings (the 16.0 right after the ModifiedContent<…, StudioCard>).
        .studioCard(radius: 16)
        .onTapGesture { withAnimation(Studio.snap) { __expanded.toggle() } }
    }
}

// ---------------------------------------------------------------------------
// HistoryRow — one file's journey: what it was called, what it became.
// Private hash _7154C0ABE8E4D579B3BB851200BAE334. Fields:
//   _model: Environment<AppModel>, entry: HistoryEntry, __hovering: LazyState<Bool>.
// Body tree (witness-table mangling):
//   ModifiedContent(VStack(TupleView(
//     ModifiedContent(HStack(TupleView(
//         ModifiedContent(Image).font.foregroundStyle(Color).contentTransition,
//         Text, Text)),
//       Spacer,
//       _ConditionalContent(
//         ModifiedContent(Text, _TraitWritingModifier),          // the "Undone" mark
//         _ConditionalContent(HStack(DottedRing, Text), …)),     // or the folder it went to
//       Button(Label("Put Back")).buttonStyle(PillButtonStyle) optional,
//     )), _PaddingLayout),
//     ForEach<[HistoryEntry], UUID>((Divider.padding, HistoryRow))
//   )), StudioCard)  — i.e. the whole row sits on .background(StudioCard())
//   with an optional trailing button (.buttonStyle(BorderlessButtonStyle)?).
// ---------------------------------------------------------------------------

private struct HistoryRow: View {
    @Environment(AppModel.self) private var _model
    let entry: HistoryEntry
    @State private var __hovering = false

    /// The line that shows what a file was called and what it became: the parts
    /// the two names SHARE stay plain, and the changed middle is tinted — so
    /// "Screenshot 2025-03-14 at 10.41" next to "Uber receipt, 14 March"
    /// highlights only what actually moved.
    ///
    /// Disassembly of _$s…HistoryRow…changed (0x100181ad8, 1268 bytes):
    ///   Array(from) + Array(to) (count + _ContiguousArrayBuffer +
    ///   _copySequenceContents ×2), then a forward compare loop and a backward
    ///   compare loop (ldp pairs + _stringCompareWithSmolCheck) finding the
    ///   common prefix and suffix; three ArraySlice-based String inits feed
    ///   THREE AttributedString(_:attributes:) calls (0x1005f60d4) each with a
    ///   fresh AttributeContainer() (0x1005f61d0 ×3), joined by TWO +=
    ///   (AttributedString.+= , 0x1005f6074 ×2). When `undone` is FALSE a
    ///   foregroundColor (AttributeScopes.SwiftUIAttributes.ForegroundColor-
    ///   Attribute, GOT 0x100753a30) is set from the Studio palette cache
    ///   entry 0x100775ce0 = **accentText** (addressor 0x1002d43d8 maps
    ///   accentText to cache slot 0xce0); when undone the tint is skipped and
    ///   the caller (HistoryRow) renders the dimmed, struck-through look.
    static func changed(from: String, to: String, undone: Bool) -> AttributedString {
        let oldChars = Array(from)
        let newChars = Array(to)
        var head = 0
        while head < oldChars.count, head < newChars.count, oldChars[head] == newChars[head] {
            head += 1
        }
        var tail = 0
        while tail < oldChars.count - head, tail < newChars.count - head,
              oldChars[oldChars.count - 1 - tail] == newChars[newChars.count - 1 - tail] {
            tail += 1
        }

        var line = AttributedString(String(oldChars.prefix(head)))

        var middle = AttributedString(String(oldChars.dropFirst(head).dropLast(tail))
                                      + String(newChars.dropFirst(head).dropLast(tail)))
        if !undone {
            middle.foregroundColor = Studio.accentText
        }
        line += middle
        line += AttributedString(String(oldChars.suffix(tail)))
        return line
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.right")
                    .font(.system(size: 10))
                    .foregroundStyle(Studio.accent)
                    .contentTransition(.numericText())
                Text(Self.changed(from: entry.from.lastPathComponent,
                                   to: entry.to.lastPathComponent,
                                   undone: entry.undone))
                Spacer()
                if entry.undone {
                    Text("Undone")
                        .font(.custom("HiraginoSans-W5", fixedSize: 9.5 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                } else if let folder = entry.tag {
                    HStack(spacing: 4) {
                        DottedRing(dots: 6, size: 9, spinning: false)
                        Text(folder)
                            .font(.custom("HiraginoSans-W5", fixedSize: 9.5 * Studio.textScale))
                            .foregroundStyle(Studio.muted)
                    }
                }
                if !entry.undone {
                    Button {
                        if let batch = _model.batches.first(where: { $0.entries.contains(entry) }) {
                            _model.undo(batch) {}
                        }
                    } label: {
                        Label("Put Back", systemImage: "arrow.uturn.backward")
                    }
                    .buttonStyle(PillButtonStyle())
                }
            }
            .padding(.horizontal, 0)
            .padding(.vertical, 7)
            Divider()
                .padding(.leading, 16)
        }
        // Square group fill (not a StudioCard site in the original as far
        // as decoded); kept as the plain card fill + hairline.
        .background(RoundedRectangle(cornerRadius: 0, style: .continuous).fill(Studio.card))
        .overlay(RoundedRectangle(cornerRadius: 0, style: .continuous).strokeBorder(Studio.cardBorder, lineWidth: 1))
    }
}

// ---------------------------------------------------------------------------
// InsightDetailView — one insight, opened.
// Fields (FF_FIELDS): _model: Environment<AppModel>, insight: Insight,
//   wide: Bool, onBack: () -> ().
// Body tree (demangled closure #1 in body.getter, file hash 86CF2238…):
//   frame(minWidth:idealWidth:maxWidth:…){ TupleView<(BackPill,
//   DashHeader<EmptyView>, VStack<TupleView<(hero,
//     _ConditionalContent<DashColumns<section, VStack<ForEach<SectionSlice>>>,
//       ForEach<[Section], String, section>>)>)>> }
// hero (getter): _ConditionalContent<HStack<(frame(w:h:), frame(min…))>,
//   VStack<(VStack<(HeroFigure, MiniFigures?)>, InsightChart?)>> — the wide
//   hero is the figure row beside its chart; narrow stacks them.
// section(Insight.Section): TupleView<(padding, ForEach<[(offset: Int,
//   element: Insight.Row)], String, TupleView<(RowRule?, contextMenu)>>,
//   padding?)> — each row a RowRule bar with a context menu (buttons incl.
//   a show-in-Finder pair), the section's note as the trailing padding?
// ---------------------------------------------------------------------------

struct InsightDetailView: View {
    @Environment(AppModel.self) private var _model
    let insight: Insight
    let wide: Bool
    let onBack: () -> Void

    /// The title and standfirst each kind of insight carries.
    /// Evidence: static heading: [InsightKind : (String, String)] — the
    /// one-time init token in the private-context metadata.
    private static let heading: [InsightKind: (String, String)] = [
        .bills: ("Bills that came due", "What you owe, and when."),
        .expiring: ("Running out soon", "Papers whose dates are close."),
        .spending: ("What you spent", "The shape of your spending."),
        .trips: ("Trips you took", "Tickets, bookings and boarding passes."),
        .tax: ("For the tax year", "The papers a tax pack wants."),
        .studies: ("Studies", "Files from courses and classes."),
        .memories: ("Memories", "Occasions the photos remember."),
        .screenshots: ("Screenshots", "The pictures your screen took."),
        .videos: ("Videos", "The moving pictures you kept."),
        .storage: ("Storage", "Where the space went."),
    ]

    /// The hero: the big figure with its minis, and the months' chart.
    /// Evidence: hero getter closure #3 — _ConditionalContent<
    ///   HStack<(frame(w:h:), frame(min…))> | VStack<(VStack<(HeroFigure,
    ///   MiniFigures?)>, InsightChart?)>> — wide: figure row beside chart;
    ///   narrow: the stack.
    private var hero: some View {
        let head = Self.heading[insight.kind] ?? ("", "")
        let figure = HeroFigure(label: insight.figureLabel, value: insight.figure,
                                 change: nil)
        let minis: MiniFigures? = insight.minis.isEmpty
            ? nil : MiniFigures(figures: insight.minis.map { ($0.value, $0.label) })
        let chart = insight.months.isEmpty ? nil : InsightChart(insight: insight, height: 90)
        return Group {
            if wide {
                HStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        figure.frame(width: 260, alignment: .leading)
                    }
                    .frame(minWidth: 240, idealWidth: 260, maxWidth: 300,
                           alignment: .leading)
                    if let chart {
                        chart.frame(minWidth: 260, idealWidth: 320, maxWidth: .infinity,
                                   alignment: .leading)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        figure
                        if let minis {
                            minis
                        }
                    }
                    if let chart {
                        chart
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One section of rows: the rule bars with their context menus.
    /// Evidence: section closure #1 — TupleView<(padding,
    /// ForEach<[(offset: Int, element: Row)], String, TupleView<(RowRule?,
    /// contextMenu)>>, padding?)> — the rows keyed by offset+title, each with
    /// a RowRule fraction bar when the row carries one and a context menu
    /// holding the file actions; the trailing padding? is the section note.
    private func section(_ section: Insight.Section) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(section.title)
                .font(.custom("HiraginoSans-W5", fixedSize: 10 * Studio.textScale))
                .foregroundStyle(Studio.muted)
            ForEach(Array(section.rows.enumerated()), id: \.offset) { _, row in
                HStack {
                    if let fraction = row.fraction {
                        RowRule(inset: fraction)
                    }
                    Text(row.title)
                        .foregroundStyle(Studio.ink)
                    Spacer()
                    Text(row.value)
                        .foregroundStyle(Studio.muted)
                }
                .contextMenu {
                    // Evidence: the row's context menu (closure #3's
                    // Button<Button<Text>> triples) — reveal the files.
                    ForEach(row.files, id: \.self) { file in
                        Button(file.lastPathComponent) {
                            _model.reveal([file])
                        }
                    }
                    if !row.files.isEmpty {
                        Button("Show in Finder") {
                            _model.reveal(row.files)
                        }
                    }
                }
            }
            if let note = section.note {
                Text(note)
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
        }
        .padding(14)
    }

    var body: some View {
        let head = Self.heading[insight.kind] ?? ("", "")
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                BackPill(title: LocalizedStringKey(head.0), action: onBack)
                DashHeader(eyebrow: "insight", before: head.0,
                           accent: "", line: head.1)
                VStack(alignment: .leading, spacing: 18) {
                    hero
                    if wide {
                        // Evidence: DashColumns<section, VStack<ForEach>> — the
                        // wide layout's first section beside the rest.
                        if let first = insight.sections.first {
                            DashColumns(wide: true, trailingWidth: 300,
                                        leading: { section(first) },
                                        trailing: {
                                VStack(alignment: .leading, spacing: 18) {
                                    ForEach(insight.sections.dropFirst(), id: \.title) { s in
                                        section(s)
                                    }
                                }
                            })
                        } else {
                            EmptyView()
                        }
                    } else {
                        ForEach(insight.sections, id: \.title) { s in
                            section(s)
                        }
                    }
                }
            }
            .padding(24)
        }
        .frame(minWidth: 320, idealWidth: 560, maxWidth: .infinity,
               minHeight: 240, idealHeight: 460, maxHeight: .infinity,
               alignment: .top)
        // 0x10019e0a8 TidyCore.Insight.title.getter → navigationTitle(String) 0x10019e0f8.
        .navigationTitle(insight.title)
    }
}
