import SwiftUI
import AppKit
import UniformTypeIdentifiers
import TidyCore

// Tidy/HistoryView.swift — the shop's ledger: every batch it ever filed, each
// with a way to undo it.
// Evidence: the stab table groups 217 functions under this .o (scripts/fffile.py
// HistoryView.swift): HistoryView (body 0x100179780 + 14 closures), BatchCard
// (private hash _7154C0ABE8E4D579B3BB851200BAE334) and HistoryRow (same hash).
// InsightDetailView is NOT here — it belongs to InsightsView.swift (its
// metadata accessor sits in that .o's function range).
//
// Strings this file uses, in the original's own spelling (every one verified in
// __cstring or as a small-string immediate): "History", "Every change File
// Florist made. Undo puts files back where they were.", "Nothing here ", "yet",
// "When File Florist renames or moves a file, it shows up here, with a way to
// undo it.", "Every file, ", "sorted", "Undo puts files back where they were,
// with their old names.", "Tax Pack", "archivebox", "Receipts for ", "Tax Pack
// ", "Export Receipts…", "tablecells", "Clear History", "clear", "Forget past
// changes. Files stay where they are.", "Undone", "Undo", "arrow.uturn.backward",
// " file", "s", "HiraMinProN-W3", "Show all ", "Every file in the File Map",
// "moved back", "arrow.right", "Put this file back where it was, as “",
// "Look", "eye", "Show in Finder", "folder", "Why This Name?",
// "questionmark.circle", "Copy Name", "doc.on.doc", "Put Back Where It Was",
// "folder.fill", "arrow.uturn.backward.circle.fill", "checkmark.circle.fill",
// ".zip", "Copies of ", "’s invoices, receipts, statements and tax papers, with
// a summary: totals, month by month, and who was paid most. The originals stay
// where they are.", "Receipts ", ".csv", "Every invoice and receipt File
// Florist has filed, with its date and total."

struct HistoryView: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        // Body tree (0x100179780, closure #1 0x100179cbc):
        //   Group { if batches.isEmpty { A } else { B } }
        //   A = VStack<(SeasonVignette, MixedTitle, Text)>.frame(min…max, center)
        //       .background(StudioCanvas)
        //   B = ScrollView { LazyVStack { HStack{…}.padding(10, .bottom);
        //       ForEach<[Batch], UUID, transition> }.animation(_, value: batches) }
        //       .padding(.horizontal 40, .top 26, .bottom 44).background(StudioCanvas)
        Group {
            if _model.batches.isEmpty {
                VStack(spacing: 0) {
                    SeasonVignette(width: 14)
                    MixedTitle(before: "Nothing here ", accent: "yet", after: "", size: 26, localizesAccent: true, translated: true)
                    Text("When File Florist renames or moves a file, it shows up here, with a way to undo it.")
                        .font(.system(size: 13.5, design: .serif))
                        .foregroundStyle(Studio.muted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                ScrollView(.vertical, showsIndicators: true) {
                    LazyVStack(alignment: .leading, spacing: 14, pinnedViews: []) {
                        HStack(alignment: .bottom, spacing: 8) {
                            VStack(alignment: .leading, spacing: 0) {
                                MixedTitle(before: "Every file, ", accent: "sorted", after: "", size: 26, localizesAccent: true, translated: true)
                                Text("Undo puts files back where they were, with their old names.")
                                    .font(.system(size: 13.5, design: .serif))
                                    .foregroundStyle(Studio.muted)
                            }
                            Spacer()
                            taxPackMenu
                            Button {
                                exportReceipts()
                            } label: {
                                Label("Export Receipts…", systemImage: "tablecells")
                            }
                            .buttonStyle(PillButtonStyle())
                            .help("Every invoice and receipt File Florist has filed, with its date and total, as a spreadsheet")
                        }
                        .padding(.bottom, 10)
                        ForEach(_model.batches) { batch in
                            BatchCard(batch: batch)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .animation(Studio.gentle, value: _model.batches)
                }
                .padding(.horizontal, 40)
                .padding(.top, 26)
                .padding(.bottom, 44)
                .background(StudioCanvas())
            }
        }
        // 0x100179a38 toolbarBackgroundVisibility(.hidden, for: .windowToolbar),
        // 0x100179ab8 toolbar(removing: .title), 0x100179b54 navigationTitle,
        // 0x100179be8 navigationSubtitle — the page's own window title.
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar(removing: .title)
        .navigationTitle("History")
        .navigationSubtitle("Every change File Florist made. Undo puts files back where they were.")
        // The toolbar carries ONE item, and it is optional (closure #2 0x10017dc98
        // -> ToolbarItem<(), help<…>>?): the count check at 0x10017dd50 reads
        // history — an empty ledger offers nothing to clear.
        .toolbar {
            if !_model.history.isEmpty {
                ToolbarItem(placement: .automatic) {
                    Button {
                        withAnimation(.default) {
                            _model.clearHistory()
                        }
                    } label: {
                        Label("Clear History", systemImage: "clear")
                    }
                    .help("Forget past changes. Files stay where they are.")
                }
            }
        }
    }

    /// The Tax Pack menu button — a page element at the trailing edge of the
    /// row above the batch cards (0x10017acdc: Menu → menuStyle(.button) →
    /// buttonStyle(PillButtonStyle) → help; the disabled/fixedSize in the type
    /// are @inlinable and leave no call).
    /// The help text is chosen on the history itself (csel at 0x10017b38c on
    /// the receipt count): nothing filed yet → the longer sentence.
    private var taxPackMenu: some View {
        let hasFiled = !_model.history.contains { $0.category == .receipt }
        let years = TaxPack.years(in: _model.history)
        let financial = TaxPack.financialYears(in: _model.history)
        return Menu {
            // The last twelve months, newest first — the ones with papers in
            // them get a row (closure #1 (Period) -> Button? 0x10017c294: the
            // nil path is TaxPack.entries(in:period:).isEmpty; the title is
            // "Receipts for " + period.title + "…" — the three parts are the
            // appendLiteral calls at 0x10017c4b8-0x10017c4f0).
            ForEach((0..<12).map { TaxPack.Period.month(ago: $0, from: .now) },
                    id: \.self) { period in
                if !TaxPack.entries(in: _model.history, period: period).isEmpty {
                    Button("Receipts for \(period.title)…") {
                        makeTaxPack(period)
                    }
                }
            }
            Divider()
            // Financial years — "Tax Pack " + Period.financial(year).title +
            // "…" (closure #2 (Int) -> Button 0x10017cc10: appendLiteral
            // "Tax Pack ", Period.title.getter, appendLiteral "…").
            ForEach(financial, id: \.self) { year in
                Button("Tax Pack \(TaxPack.Period.financial(year).title)…") {
                    makeTaxPack(.financial(year))
                }
            }
            // The optional Divider between the year groups (Divider? in the
            // TupleView; a captured Bool gates it).
            if !years.isEmpty {
                Divider()
            }
            // Calendar years — "Tax Pack " + year + "…" (closure #3 (Int) ->
            // Button 0x10017ce8c interpolates the Int through
            // CustomStringConvertible.description).
            ForEach(years, id: \.self) { year in
                Button("Tax Pack \(year)…") {
                    makeTaxPack(.calendar(year))
                }
            }
        } label: {
            Label("Tax Pack", systemImage: "archivebox")
        }
        .menuStyle(.button)
        .buttonStyle(PillButtonStyle())
        .fixedSize()
        .disabled(!hasFiled && financial.isEmpty && years.isEmpty)
        .help(hasFiled
              ? "Once File Florist has filed invoices or receipts, you can bundle a year's for your accountant"
              : "A year's invoices, receipts, statements and tax papers in one zip, with a spreadsheet and a summary of the totals")
    }

    /// Ask where to save, then write every receipt as a spreadsheet and show
    /// it in Finder (0x10017d24c, 1572 bytes; selectors resolved through the
    /// __objc_stubs selrefs):
    ///   NSSavePanel() · nameFieldStringValue · allowedContentTypes · message ·
    ///   runModal() == 1 (.OK) · URL (cbz) · ReceiptExport.csv(from:kinds:) →
    ///   String.write(to:atomically:encoding:) · on error
    ///   AppModel.message = error.localizedDescription · then
    ///   NSWorkspace.shared.activateFileViewerSelecting([url]).
    func exportReceipts() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Receipts " + Date.now.formatted(.iso8601.year().month().day()) + ".csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.message = "Every invoice and receipt File Florist has filed, with its date and total."
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try ReceiptExport.csv(from: _model.history, kinds: [.receipt]).write(to: url, atomically: true, encoding: .utf8)
                NSWorkspace.shared.activateFileViewerSelecting([url])
            } catch {
                _model.message = error.localizedDescription
            }
        }
    }

    /// Gather one tax period's papers into a pack, then say how many
    /// (0x10017c5fc, 1556 bytes):
    ///   NSSavePanel() · nameFieldStringValue = period.title + ".zip" ·
    ///   allowedContentTypes = [.zip] · message = "Copies of " + period.title +
    ///   "’s invoices, …" · runModal() == .OK · URL · Task { @MainActor in … }.
    /// The task's closure #1 () async -> () (0x10017e304) wraps a `try Int`
    /// (TaxPack.make(from:period:to:) throws -> Int, closure 0x10017e82c).
    func makeTaxPack(_ period: TaxPack.Period) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = period.title + ".zip"
        panel.allowedContentTypes = [.zip]
        panel.message = "Copies of " + period.title + "’s invoices, receipts, statements and tax papers, with a summary: totals, month by month, and who was paid most. The originals stay where they are."
        if panel.runModal() == .OK, let url = panel.url {
            Task { @MainActor in
                let count = try TaxPack.make(from: _model.history, period: period, to: url)
                _ = count
            }
        }
    }
}

// ---------------------------------------------------------------------------
// BatchCard — one sort, with its date and a way to put every file back.
// Private hash _7154C0ABE8E4D579B3BB851200BAE334 (file-private to
// HistoryView.swift). Fields (FF_FIELDS 'Tidy.y..BatchCard'):
//   _model: Environment<AppModel>, batch: AppModel.Batch,
//   __expanded: LazyState<Bool>.
// Body tree (0x10017e8b8): TupleView<(HStack{…}.padding(CGFloat),
//   ForEach<[HistoryEntry], UUID, TupleView<(Divider.padding(.leading), HistoryRow)>>,
//   HStack{…}.padding(.horizontal).padding(.vertical)?)>.
// ---------------------------------------------------------------------------

private struct BatchCard: View {
    @Environment(AppModel.self) private var _model
    let batch: AppModel.Batch
    @State private var __expanded = false

    /// "Today" / "Yesterday" / weekday — relativeDate.getter (0x1001805dc).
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
        LazyVStack(alignment: .leading, spacing: 12) {
            header
                .padding(16)
            // 0x10017ec4c-0x10017ec54: the limit is 100 when the card is
            // expanded and 12 otherwise, taken through Array(…prefix(limit))
            // (_copyCollectionToContiguousArray<ArraySlice> at 0x10017ec88).
            ForEach(Array(batch.entries.prefix(__expanded ? 100 : 12))) { entry in
                Divider()
                    .padding(.leading, 16)
                HistoryRow(entry: entry)
            }
            // 0x10017efc0-0x10017efd8: the footer shows while collapsed, or
            // expanded with a batch the card could show in full (< 101 rows).
            if !__expanded || batch.entries.count < 101 {
                footer
            }
        }
    }

    /// The header row (0x10017f17c): TupleView<(Image.contentTransition(.symbolEffect(.replace)).font(.title2).padding(1),
    ///   VStack<(Text, Text)>, Spacer, ConditionalContent<ConditionalContent<transition,
    ///   transition>, transition>)> — the trailing group swaps between the
    ///   "Undone" mark, the working ring and the Undo button, each with
    ///   .blurReplace(.downUp).
    private var header: some View {
        HStack(alignment: .center, spacing: 0) {
            Image(systemName: batch.entries.contains { !$0.undone }
                  ? "arrow.uturn.backward.circle.fill" : "checkmark.circle.fill")
                .font(.title2)
                .contentTransition(.symbolEffect(.replace))
                .padding(1)
            VStack(alignment: .leading, spacing: 0) {
                Text(relativeDate)
                    .font(.custom("HiraMinProN-W3", fixedSize: 18 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Text("\(batch.entries.count) file\(batch.entries.count == 1 ? "" : "s") · \(batch.date.formatted(date: .abbreviated, time: .shortened))")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if batch.entries.allSatisfy(\.undone) {
                Text("Undone")
                    .foregroundStyle(.secondary)
                    .transition(.blurReplace(.downUp))
            } else {
                // 0x1001808f0-0x10018090c: the 15-byte non-ASCII small string
                // "Putting back…" (x0 "Putting ", x1 "back…" + 0xAF discriminator).
                HStack(spacing: 7) {
                    DottedRing(dots: 6, size: 12.5, spinning: true)
                    Text("Putting back…")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Studio.muted)
                }
                .transition(.blurReplace(.downUp))
                Button {
                    withAnimation(.default) {
                        _model.undo(batch) {}
                    }
                } label: {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                }
                .buttonStyle(PillButtonStyle())
                .transition(.blurReplace(.downUp))
            }
        }
    }

    /// The footer (0x100180f7c): TupleView<(buttonStyle?<Button>, buttonStyle?<Button>, Spacer)>
    /// — "Show all N" while collapsed (the LazyState read at 0x1001811b0 is
    /// `tbz`), then the way to the File Map, offered only while rows are
    /// hidden (0x100181410-0x10018142c: more than 100 when expanded, 12
    /// otherwise). Its action (closure #2 @MainActor 0x100181868) is the
    /// selection setter with storeEnumTagSinglePayload(whichCase: 5,
    /// emptyCases: 6) = SidebarItem.fileMap.
    private var footer: some View {
        HStack(spacing: 14) {
            if !__expanded {
                Button("Show all \(batch.entries.count)") {
                    withAnimation(.default) {
                        __expanded = true
                    }
                }
                .buttonStyle(.borderless)
            }
            if batch.entries.count > (__expanded ? 100 : 12) {
                Button("Every file in the File Map") {
                    _model.selection = .fileMap
                }
                .buttonStyle(.borderless)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// ---------------------------------------------------------------------------
// HistoryRow — one file's journey: what it was called, what it became.
// Private hash _7154C0ABE8E4D579B3BB851200BAE334. Fields:
//   _model: Environment<AppModel>, entry: HistoryEntry, __hovering: LazyState<Bool>.
// Body tree (0x10018251c): TupleView<(FileTile(28),
//   ConditionalContent<TupleView<(truncationMode, Text?)>,
//     TupleView<(truncationMode, foregroundStyle, truncationMode)>>, Spacer,
//   fixedSize?, ModifiedContent<help, AccessibilityAttachmentModifier>?)>,
//   then contentShape + onHover + contextMenu.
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
        HStack(spacing: 0) {
            FileTile(url: entry.from, size: 28)
            if entry.from.lastPathComponent == entry.to.lastPathComponent {
                // Not renamed: the folder it went to, when it moved.
                Text(entry.to.deletingLastPathComponent().lastPathComponent)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else if entry.undone {
                Text("moved back")
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else {
                Image(systemName: "arrow.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
                Text(entry.to.lastPathComponent)
                    .fontWeight(.medium)
                    .foregroundStyle(entry.undone ? .secondary : .primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(Self.changed(from: entry.from.lastPathComponent,
                                   to: entry.to.lastPathComponent,
                                   undone: entry.undone))
                    .fontWeight(.medium)
                    .foregroundStyle(entry.undone ? .secondary : .primary)
                    .strikethrough(entry.undone, color: .secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            if !entry.undone {
                Button {
                    _model.undo(entry)
                } label: {
                    Label {
                        Text(entry.from.lastPathComponent)
                    } icon: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 11, weight: .semibold))
                            .frame(width: 24, height: 22)
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                    .padding(.horizontal, 9)
                }
                .buttonStyle(.borderless)
                .help("Put this file back where it was, as “\(entry.from.lastPathComponent)”")
                .accessibilityLabel("Undo")
                .opacity(__hovering ? 1 : 0)
            }
        }
        .contentShape(Rectangle())
        .onHover { __hovering = $0 }
        .contextMenu {
            // 0x100184700: TupleView<(Button.keyboardShortcut(" ", …), Button,
            //   Button, Button, TupleView<(Divider, Button)>?)> — Look, Show in
            //   Finder, Why This Name?, Copy Name, then the way back.
            Button {
                _model.preview(entry.to, among: [], at: nil)
            } label: {
                Label("Look", systemImage: "eye")
            }
            .keyboardShortcut(" ", modifiers: [])
            Button {
                NSWorkspace.shared.activateFileViewerSelecting([entry.to])
            } label: {
                Label("Show in Finder", systemImage: "folder")
            }
            Button {
                _model.explain(entry.to)
            } label: {
                Label("Why This Name?", systemImage: "questionmark.circle")
            }
            Button {
                NSPasteboard.general.clearContents()
                _ = NSPasteboard.general.setString(entry.to.lastPathComponent, forType: .string)
            } label: {
                Label("Copy Name", systemImage: "doc.on.doc")
            }
            if !entry.undone {
                Divider()
                // closure #9 → merged closure #3 (0x1001858b4) → AppModel.undo(_:)
                Button {
                    _model.undo(entry)
                } label: {
                    Label("Put Back Where It Was", systemImage: "arrow.uturn.backward")
                }
            }
        }
    }
}
