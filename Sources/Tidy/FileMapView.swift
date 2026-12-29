import SwiftUI
import AppKit
import Observation
import UniformTypeIdentifiers
import TidyCore

// Tidy/FileMapView.swift — "Every File Sorted": every file the florist has
// sorted, as a table with its key details, and the put-back.
//
// Evidence base (this session — body mangle 0x1000fcaa8, fieldmd, cstrings):
//   • Fields (fieldmd): _model: Environment<AppModel>, __search/
//     __folder/__showsPutBack/__selection/__order/__details — six
//     LazyState (only @State exists on the CI toolchain).
//   • FileMapRow (fieldmd): entry: HistoryEntry, name, was, from, nowIn —
//     five fields, a VALUE type (the Table's row ID is entry.id: UUID).
//   • body = TupleView<(VStack<(MixedTitle, Text)>, ScrollView<
//     studioCard{frame{padding{HStack<(FolderPick, ForEach<[key:String,
//     val:Int]>)>}} toggle .checkbox, Spacer, help{disabled{Button<
//     Label>{Pill}}}}.overlay{contextMenu{Table}}.clipShape(
//     RoundedRectangle).background.strokeBorder.scrollContentBackground(
//     .hidden)>)> — the sheet of controls sits on ONE studio card whose
//     overlay carries the whole Table (the mangle's overlay → clipShape →
//     background → strokeBorder chain).
//   • The Table: Table<FileMapRow, TableForEachContent<[FileMapRow]>> with
//     TableColumnContent of FIVE TableColumn kinds:
//       1. TableColumn<FileMapRow, FileTile .truncationMode(.middle)
//          .lineLimit(1)> — the file (tile + name),
//       2. TableColumn<FileMapRow, Button<Label<Text,Image>> .font .buttonStyle(
//          .plain).borderless> — "Put Back Where It Was" (cstring 0x6c6ea0,
//          arrow.uturn.backward at 0x6c6728+),
//       3. TableColumn<UUID, optional<Divider>> — the disclosure column,
//       4. TableColumn<FileMapRow, Text> — When (localized key "When" in
//          the de/ja tables),
//     plus KeyPathComparator<FileMapRow> (the sort) and the UUID row-id
//     column pair (the '_ UUID' fragments).
//   • Strings (cstring cluster 0x6c6700-0x6c7100): the header MixedTitle
//     "Where every file " + accent "went" (the de table's split keys
//     "Wo jede Datei " / "gelandet ist"); the subtitle " folders. Search,
//     pick a folder, and put any file back where it was, one at a time or
//     several at once."; empty "Nothing matches."; fresh "Files appear
//     here once File Florist has sorted some."; the CSV header
//     "File,Was,From,Now in,When,Vendor,Number,Amount,Value,Currency,
//     Dated,Due,Runs out" (0x6c6f??, the export button "Every file shown,
//     with its key details, as a spreadsheet (CSV)" + square.and.arrow.up
//     + "File Florist file map.csv"); the toggle "Show files put back"
//     ("Each goes back where it was, with its old name").

// MARK: - one row

/// One sorted file: what it was, where it is now.
/// Fields (fieldmd): entry, name, was, from, nowIn.
struct FileMapRow: Identifiable, Hashable {
    let entry: HistoryEntry
    let name: String
    let was: String
    let from: String
    let nowIn: String

    var id: UUID { entry.id }

    init(entry: HistoryEntry) {
        self.entry = entry
        self.name = entry.to.lastPathComponent
        self.was = entry.from.lastPathComponent
        self.from = entry.from.deletingLastPathComponent().lastPathComponent
        self.nowIn = entry.to.deletingLastPathComponent().lastPathComponent
    }
}

// MARK: - the page

struct FileMapView: View {
    @Environment(AppModel.self) private var _model
    // Six @LazyState in the original (fieldmd); @State stands in on this
    // toolchain (the LazyState attribute is macOS-26-SDK-only there).
    @State private var __search = ""
    @State private var __folder: String?
    @State private var __showsPutBack = false
    @State private var __selection = Set<UUID>()
    @State private var __order: [KeyPathComparator<FileMapRow>] = [
        KeyPathComparator(\.name)
    ]
    @State private var __details: [URL: KeyDetails] = [:]

    var body: some View {
        VStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                MixedTitle(before: "Where every file ", accent: "went", after: "",
                           size: 34, localizesAccent: true, translated: true)
                Text(" folders. Search, pick a folder, and put any file back where it was, one at a time or several at once.")
                    .font(.custom("HiraginoSans-W5", fixedSize: 12.5 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 640, alignment: .leading)
            }
            sheet
        }
        .padding(.horizontal, 4)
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
        .navigationTitle("File Map")
    }

    /// The whole sheet of controls and the table, one studio card.
    /// Evidence: the body mangle's studioCard{frame{padding{HStack<(
    /// FolderPick, ForEach<[String:Int]>)>}}, …}.overlay{Table} chain.
    private var sheet: some View {
        controlsCard
            .overlay(alignment: .bottom) {
                table
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .background(Studio.card)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Studio.cardBorder, lineWidth: 1))
            .padding(.horizontal, 4)
    }

    /// The head controls: the folder pick, the put-back toggle, the export.
    private var controlsCard: some View {
        HStack(spacing: 14) {
            // The folder pick: a menu over the folders the rows landed in
            // (ForEach<[key: String, value: Int]> in the body mangle — the
            // folder names with their counts).
            Menu {
                ForEach(folders, id: \.key) { folder in
                    Button(folder.key) {
                        __folder = folder.key
                    }
                }
                if __folder != nil {
                    Divider()
                    Button("Any") { __folder = nil }
                }
            } label: {
                Label(__folder ?? "Any folder", systemImage: "folder")
                    .font(.custom("HiraginoSans-W5", fixedSize: 11.5 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
            .buttonStyle(.plain)
            Toggle(isOn: Binding(get: { __showsPutBack }, set: { __showsPutBack = $0 })) {
                Text("Show files put back")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Studio.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .help("Each goes back where it was, with its old name")
            }
            .toggleStyle(.checkbox)
            Spacer()
            Button {
                exportCSV()
            } label: {
                Label("Every File Sorted", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(PillButtonStyle())
            .help("Every file shown, with its key details, as a spreadsheet (CSV)")
        }
        .padding(14)
        .studioCard(radius: 14, highlighted: false)
        .padding(.bottom, 420)
    }

    /// The folders the rows landed in, with counts.
    private var folders: [(key: String, value: Int)] {
        var counts: [String: Int] = [:]
        for entry in _model.history where !entry.undone {
            counts[entry.to.deletingLastPathComponent().lastPathComponent, default: 0] += 1
        }
        return counts.sorted { $0.key < $1.key }
    }

    /// The table of every sorted file.
    /// Evidence: the contextMenu-wrapped Table in the overlay branch of the
    /// body mangle: Table<FileMapRow, TableForEachContent> with the
    /// FileTile/put-back/divider/when columns and KeyPathComparator.
    private var table: some View {
        Table(rows, selection: $__selection, sortOrder: $__order) {
            // The file itself: tile + name, truncating in the middle.
            TableColumn("New name") { (row: FileMapRow) in
                FileTile(url: row.entry.to, size: 18)
                    .truncationMode(.middle)
                    .lineLimit(1)
            }
            // Where it is now.
            TableColumn("Now in") { (row: FileMapRow) in
                Text(row.nowIn)
            }
            // What it was, before.
            TableColumn("Was") { (row: FileMapRow) in
                Text(row.was)
                    .truncationMode(.middle)
                    .lineLimit(1)
            }
            // The put-back.
            TableColumn("") { (row: FileMapRow) in
                Button {
                    putBack(row)
                } label: {
                    Label("Put Back Where It Was", systemImage: "arrow.uturn.backward")
                        .font(.system(size: 11))
                }
                .buttonStyle(.borderless)
                .disabled(false)
            }
            .width(min: 140)
            // When it was sorted (localized key "When").
            TableColumn("When") { (row: FileMapRow) in
                Text(row.entry.date.formatted(.dateTime.month().day()))
            }
        }
        .tableStyle(.inset)
        .scrollContentBackground(.hidden)
        .contextMenu(forSelectionType: UUID.self) { ids in
            if !ids.isEmpty {
                Button("Put Back Where It Was") {
                    putBackIDs(ids)
                }
            }
        } primaryAction: { _ in
            EmptyView()
        }
        .frame(minHeight: 320)
    }

    /// All the rows the map shows: the sorted files, plus the put-back ones
    /// when the toggle is on.
    private var rows: [FileMapRow] {
        var rows: [FileMapRow] = []
        for entry in _model.history where !entry.undone {
            let row = FileMapRow(entry: entry)
            if let folder = __folder, row.nowIn != folder { continue }
            if !__search.isEmpty,
               !row.name.localizedCaseInsensitiveContains(__search),
               !row.was.localizedCaseInsensitiveContains(__search) { continue }
            rows.append(row)
        }
        if __showsPutBack {
            for entry in _model.history where entry.undone {
                rows.append(FileMapRow(entry: entry))
            }
        }
        return rows
    }

    /// Puts one file back where it was.
    private func putBack(_ row: FileMapRow) {
        _model.undo(row.entry)
    }

    /// Puts a set of table selections back.
    private func putBackIDs(_ ids: Set<UUID>) {
        let entries = _model.history.filter { ids.contains($0.id) }
        for entry in entries {
            _model.undo(entry)
        }
    }

    /// Exports the whole map as a spreadsheet.
    /// Evidence: the CSV header cstring (0x6c6f??) and the save panel's
    /// "File Florist file map.csv".
    private func exportCSV() {
        let header = "File,Was,From,Now in,When,Vendor,Number,Amount,Value,Currency,Dated,Due,Runs out"
        let lines = rows.map { row -> String in
            let fields = [
                row.name, row.was, row.from, row.nowIn,
                row.entry.date.formatted(.dateTime.year().month().day()),
                "", "", "", "", "", "", "", ""
            ]
            return fields.map { field in
                "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
            }.joined(separator: ",")
        }
        let csv = ([header] + lines).joined(separator: "\n")
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "File Florist file map.csv"
        panel.allowedContentTypes = [UTType.commaSeparatedText]
        if panel.runModal() == .OK, let url = panel.url {
            try? csv.data(using: .utf8)?.write(to: url)
        }
    }
}
