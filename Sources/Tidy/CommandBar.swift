import SwiftUI
import TidyCore

// Tidy/CommandBar.swift — the ⌘K command bar: type to run, arrows to choose.
// Evidence (all decoded from the original binary):
//   __swift5_fieldmd: CommandBar { @Environment model, LazyState text: String,
//   LazyState chosen: Int, FocusState _typing: Bool } (file hash 0F0411B53C806689365805ACEE163403).
//   Command { id, title, detail, symbol, keys, run: () -> () } (nested type).
//   Body root (demangled getter + closure #1): TupleView<(field, Divider-overlay,
//   ScrollViewReader{ScrollView{VStack{ForEach[(offset, Command)], String,
//   row(cmd, chosen:).onHover.onTapGesture(1).id(Int)}}.frame(min/ideal/max W&H)
//   .onChange(of: chosen, initial:)}>}>
//   Query field: HStack(Image(systemName:).font.foregroundStyle(Color),
//   TextField<Text>.textFieldStyle(PlainTextFieldStyle()).focused($typing _typing)
//   .onSubmit(.text).onKeyPress(KeyEquivalent, KeyPress.Result)
//   .onExitCommand?.onChange(of:, initial:))
//   .padding(Edge.Set, CGFloat?).background(RoundedRectangle.strokeBorder)
//   Placeholder: "Sort, undo, go to, or find a file…" (string at 0x1006c6…).
//   Search icon: "sparkle.magnifyingglass".
//   commands getter calls AppModel.state(for:) + DiskFacts.displayName(_:)
//   (0x1001e1108 / 0x1000b41b0) per watched folder; run(_: [Command]) is
//   @MainActor @Sendable; close() hides the bar.
//   Command constants (__cstring 0x1006c6600–0x1006c6a20 + small-string
//   mov/movk decodes; the full table is on the commands getter below):
//     per folder: "sort-" "Sort %@" / "1 file ready"·"%lld files ready" "wand.and.sparkles" "⌘↩",
//                 "check-" "Check Not Sure in %@" / "1 file"·"%lld files" "questionmark.circle",
//                 "undo-" "Undo the Last Sort in %@" "Every file back where it was" "arrow.uturn.backward" "⌥⌘Z",
//                 "open-" "Open %@" with the ~-abbreviated path, "folder"
//     fixed: today, insights, history, filemap, cleanup, browse, auto, add,
//            rule, places, lesson, settings — see commands.

struct CommandBar: View {
    @Environment(AppModel.self) private var model
    @State private var text = ""
    @State private var chosen = 0
    @FocusState private var typing: Bool

    var body: some View {
        query
        Divider()
        ScrollViewReader { proxy in
            ScrollView {
                VStack {
                    ForEach(commands.indices, id: \.self) { index in
                        let command = commands[index]
                        row(command, chosen: index == chosen)
                            .onHover { (hovering: Bool) in
                                if hovering { chosen = index }
                            }
                            .onTapGesture(count: 1) {
                                run([command])
                            }
                            .id(index)
                    }
                }
            }
            .frame(minWidth: 320, idealWidth: 360, maxWidth: 480,
                   minHeight: 120, idealHeight: 260, maxHeight: 360)
            .onChange(of: chosen, initial: true) { (old: Int, new: Int) in
                proxy.scrollTo(chosen, anchor: .center)
            }
        }
    }

    // MARK: private helpers (file hash 0F0411B53C806689365805ACEE163403)

    /// The search field at the top of the bar.
    private var query: some View {
        HStack {
            Image(systemName: "sparkle.magnifyingglass")
                .foregroundStyle(Studio.muted)
            TextField("", text: $text, prompt: Text("Sort, undo, go to, or find a file…"))
                .textFieldStyle(PlainTextFieldStyle())
                .focused($typing)
                .onSubmit(of: .text) {
                    if commands.indices.contains(chosen) {
                        run([commands[chosen]])
                    }
                }
                .onKeyPress(.downArrow) {
                    chosen = min(chosen + 1, commands.count - 1)
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    chosen = max(chosen - 1, 0)
                    return .handled
                }
                .onExitCommand {
                    close()
                }
                .onChange(of: text, initial: true) { (old: String, new: String) in
                    chosen = 0
                }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(Studio.cardBorder))
    }

    /// One row of the command list.
    /// Evidence: row(_: Command, chosen: Bool) -> TupleView<(HStack(Image.tile,
    /// VStack(Text.lineLimit, (Text.truncationMode)?)?, Spacer?, Text?)?,
    /// background(_:alignment:)) — file symbols in CommandBar.o.
    private func row(_ command: Command, chosen: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: command.symbol)
                .foregroundStyle(chosen ? Studio.accent : Studio.ink)
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(chosen ? AnyShapeStyle(Studio.accent.opacity(0.14)) : AnyShapeStyle(Studio.card)))
            VStack(alignment: .leading, spacing: 1) {
                Text(command.title)
                    .lineLimit(1)
                if !command.detail.isEmpty {
                    Text(command.detail)
                        .lineLimit(2)
                        .truncationMode(.middle)
                        .foregroundStyle(Studio.muted)
                }
                Spacer(minLength: 0)
                if !command.keys.isEmpty {
                    Text(command.keys)
                        .foregroundStyle(Studio.muted)
                }
            }
        }
        .padding(8)
        .background(alignment: .leading) {
            if chosen {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Studio.accent.opacity(0.08))
            }
        }
    }

    /// The commands the bar offers right now.
    /// Evidence: commands getter 0x1000d795c (10 KB). A loop over `model.folders`
    /// (Environment getter 0x1001e1108 + key path 0x100605410 → Registrar.access
    /// 0x1005f6af4; back edge 0x1000d8e40 → 0x1000d7dec) builds up to four
    /// commands per folder, each a 0x60-byte Command (mov w8,#0x60; madd at
    /// 0x1000d81dc / 0x1000d8648 / 0x1000d89fc / 0x1000d8dc8) appended through
    /// _ArrayBuffer._consumeAndCreateNew <Command> (0x100070d34):
    ///   • `state(for:)` 0x10001a974; `DiskFacts.displayName` 0x1000b41b0;
    ///     count = state.proposals.count (`ldr x21,[x23]` = FolderState field 0,
    ///     `ldr x8,[x21,#0x10]`; 0 → 0x1000d7f84 skips sort and check).
    ///   • sort: id "sort-" + URL.path (0x1000d7e7c "sor"+"t-", URL.path
    ///     0x1005f6434 + String.append 0x1005f9638); title
    ///     String(localized: "Sort \(name)") (StringInterpolation literalCapacity
    ///     5 / interpolationCount 1 at 0x1000d7ed0, appendLiteral "Sort ",
    ///     appendInterpolation displayName 0x1000d7ef4); detail
    ///     String(localized: "1 file ready") when count == 1 (cmp x8,#1 /
    ///     b.ne 0x1000d7fa0, literal 0x1000d7f60) else String(localized:
    ///     "\(count) files ready") (literalCapacity 12 / interpolationCount 1,
    ///     appendInterpolation(Int) 0x1005f941c, appendLiteral " files ready"
    ///     0x1000d7fec); symbol "wand.and.sparkles" (0x1006c66e0); keys "⌘↩"
    ///     (0xa986e2988ce2 = E2 8C 98 E2 86 A9, count 6 at 0x1000d8220).
    ///   • check: the loop 0x1000d8234–0x1000d8394 filters state.proposals with
    ///     `sure == false` (Proposal metadata 0x1005082ac, field offset 6 at
    ///     +0x28 `ldrsw`, ldrb/tbz 0x1000d82ec); empty → skip (cbz x23 →
    ///     0x1000d84d4). id "check-" + path; title String(localized:
    ///     "Check Not Sure in \(name)") (literalCapacity 18); detail
    ///     String(localized: "1 file") / String(localized: "\(count) files");
    ///     symbol "questionmark.circle" (0x1006c6780); keys "".
    ///   • undo: shown when state.lastBatch is some (FolderState field 11,
    ///     +0x3c, UUID? tag 0/1 via the UUID VWT 0x1005f6458) and the two
    ///     UUID? copies compare unequal (Equatable.== 0x1005f93e0, tbz →
    ///     0x1000d87d0) and state.sorted is not empty (FolderState +0x48,
    ///     cbz 0x1000d87d8). id "undo-" + path; title String(localized:
    ///     "Undo the Last Sort in \(name)"); detail String(localized: "Every
    ///     file back where it was") (0x1006c6720); symbol
    ///     "arrow.uturn.backward" (0x1006c6740); keys "⌥⌘Z"
    ///     (0x5a988ce2a58ce2 = E2 8C A5 E2 8C 98 5A, count 7).
    ///   • open: always. id "open-" + path (0x1000d8b5c); title
    ///     String(localized: "Open \(name)") (literalCapacity 5); detail
    ///     path.replacingOccurrences(of: NSHomeDirectory(), with: "~")
    ///     (URL.path 0x1000d8c30, NSHomeDirectory 0x1005fab08 + bridge
    ///     0x1005f94a0, small "~" 0x1000d8c68, StringProtocol
    ///     replacingOccurrences(of:with:options:range:) 0x1005f9e84);
    ///     symbol "folder" (small 0x1000d8dec); keys "".
    /// The twelve fixed commands are a stack array literal at x19+0x20…+0x4a0
    /// (0x1000d8f28 allocates it; Array.append(contentsOf:) 0x10002710c at
    /// 0x1000da090) — every title/detail goes through String(localized:)
    /// 0x1005f9518 with the LocalizationValue built by stringLiteral 0x1005f9410:
    ///   today    "Go to Today"           "What needs you"                      sun.horizon      ⌘3 → selection = .overview
    ///   insights "Go to Insights"        "Bills, trips, studies, memories"     lightbulb        ⌘4 → selection = .insights
    ///   history  "Go to History"         "Every change, with Undo"             clock.arrow.circlepath ⌘5 → selection = .history
    ///   filemap  "Go to Every File Sorted" "The File Map"                      map              ⌘6 → selection = .fileMap
    ///   cleanup  "Go to Clean Up"        "Installers, copies, old screenshots" sparkles         ⌘7 → selection = .cleanup
    ///   browse   "Go to All Files"       "Browse any folder"                   square.grid.2x2   ⌘2 → selection = .browse
    ///   auto     "Turn On Auto-sort" / "Turn Off Auto-sort" (settings.automatic
    ///            read through key path 0x100605438 + Registrar.access 0x1000d9804)
    ///            "New files sorted as they arrive" / "New files will wait for you"
    ///            bolt; run: withAnimation(Studio.snap 0x10076b810) { automatic.toggle() }
    ///            (closure 0x1000daaf4 → 0x1000dab80: willSet 0x1005f6b0c, strb
    ///            self+0x3a 0x1000dacd0, settingsChanged(from:) 0x10000418c)
    ///   add      "Add a Folder…"         "Choose another folder to look after" plus            → model.addFolder() (0x10005d90c)
    ///   rule     "Write a Rule in Your Own Words…" "Like “bank statements go in Finance, by year”" text.word.spacing → showSettings(at: "rules")
    ///   places   "Watch More Places…"    "Mail attachments, iCloud Drive's Downloads" tray.and.arrow.down → showSettings(at: "folders")
    ///   lesson   "Take the Lesson"      "A minute, with practice files"       graduationcap     → model.startTour() (0x100308e54)
    ///   settings "Open Settings"       ""                                    gearshape        ⌘, → showSettings(at: nil)
    /// Sidebar tags (storeEnumTagSinglePayload with 6 empty cases 0x1000daa50):
    /// 1 browse, 2 insights, 3 overview, 4 history, 5 fileMap, 6 cleanup.
    private var commands: [Command] {
        var commands: [Command] = []
        for folder in model.folders {
            let state = model.state(for: folder)
            let name = DiskFacts.displayName(folder)
            let count = state.proposals.count
            if count > 0 {
                commands.append(Command(id: "sort-" + folder.path,
                                        title: String(localized: "Sort \(name)"),
                                        detail: count == 1
                                            ? String(localized: "1 file ready")
                                            : String(localized: "\(count) files ready"),
                                        symbol: "wand.and.sparkles",
                                        keys: "⌘↩") {
                    // closure #1 0x1000da6f8 (context: self, folder, state):
                    // selection = .folder(folder) (0x1000da7a8) then sort(_:in:).
                    model.selection = .folder(folder)
                    model.sort(state.proposals, in: folder)
                })
                let unsure = state.proposals.filter { !$0.sure }
                if !unsure.isEmpty {
                    commands.append(Command(id: "check-" + folder.path,
                                            title: String(localized: "Check Not Sure in \(name)"),
                                            detail: unsure.count == 1
                                                ? String(localized: "1 file")
                                                : String(localized: "\(unsure.count) files"),
                                            symbol: "questionmark.circle",
                                            keys: "") {
                        // closure #3 0x1000da7f4 (context: self, folder).
                        model.selection = .folder(folder)
                        model.checking = folder
                    })
                }
            }
            if state.lastBatch != nil, !state.sorted.isEmpty {
                commands.append(Command(id: "undo-" + folder.path,
                                        title: String(localized: "Undo the Last Sort in \(name)"),
                                        detail: String(localized: "Every file back where it was"),
                                        symbol: "arrow.uturn.backward",
                                        keys: "⌥⌘Z") {
                    // closure #4 0x1000da950 (context: self, folder).
                    model.undoLastSort(in: folder)
                })
            }
            commands.append(Command(id: "open-" + folder.path,
                                    title: String(localized: "Open \(name)"),
                                    detail: folder.path.replacingOccurrences(of: NSHomeDirectory(), with: "~"),
                                    symbol: "folder",
                                    keys: "") {
                // closure #5 0x1000da98c (context: self, folder).
                model.selection = .folder(folder)
            })
        }
        commands += [
            Command(id: "today", title: String(localized: "Go to Today"),
                    detail: String(localized: "What needs you"),
                    symbol: "sun.horizon", keys: "⌘3") { model.selection = .overview },
            Command(id: "insights", title: String(localized: "Go to Insights"),
                    detail: String(localized: "Bills, trips, studies, memories"),
                    symbol: "lightbulb", keys: "⌘4") { model.selection = .insights },
            Command(id: "history", title: String(localized: "Go to History"),
                    detail: String(localized: "Every change, with Undo"),
                    symbol: "clock.arrow.circlepath", keys: "⌘5") { model.selection = .history },
            Command(id: "filemap", title: String(localized: "Go to Every File Sorted"),
                    detail: String(localized: "The File Map"),
                    symbol: "map", keys: "⌘6") { model.selection = .fileMap },
            Command(id: "cleanup", title: String(localized: "Go to Clean Up"),
                    detail: String(localized: "Installers, copies, old screenshots"),
                    symbol: "sparkles", keys: "⌘7") { model.selection = .cleanup },
            Command(id: "browse", title: String(localized: "Go to All Files"),
                    detail: String(localized: "Browse any folder"),
                    symbol: "square.grid.2x2", keys: "⌘2") { model.selection = .browse },
            Command(id: "auto",
                    title: String(localized: model.settings.automatic
                                  ? "Turn Off Auto-sort" : "Turn On Auto-sort"),
                    detail: String(localized: model.settings.automatic
                                   ? "New files will wait for you" : "New files sorted as they arrive"),
                    symbol: "bolt", keys: "") {
                withAnimation(Studio.snap) { model.settings.automatic.toggle() }
            },
            Command(id: "add", title: String(localized: "Add a Folder…"),
                    detail: String(localized: "Choose another folder to look after"),
                    symbol: "plus", keys: "") { model.addFolder() },
            Command(id: "rule", title: String(localized: "Write a Rule in Your Own Words…"),
                    detail: String(localized: "Like “bank statements go in Finance, by year”"),
                    symbol: "text.word.spacing", keys: "") { model.showSettings(at: "rules") },
            Command(id: "places", title: String(localized: "Watch More Places…"),
                    detail: String(localized: "Mail attachments, iCloud Drive's Downloads"),
                    symbol: "tray.and.arrow.down", keys: "") { model.showSettings(at: "folders") },
            Command(id: "lesson", title: String(localized: "Take the Lesson"),
                    detail: String(localized: "A minute, with practice files"),
                    symbol: "graduationcap", keys: "") { model.startTour() },
            Command(id: "settings", title: String(localized: "Open Settings"),
                    detail: "", symbol: "gearshape", keys: "⌘,") { model.showSettings(at: nil) },
        ]
        return commands
    }

    /// Runs the chosen command(s). Evidence: run in 0F0411B5…(_:) —
    /// @MainActor @Sendable ([Command]) -> ().
    @MainActor
    private func run(_ commands: [Command]) {
        for command in commands {
            command.run()
        }
        close()
    }

    /// Hides the bar. Evidence: close in 0F0411B5…() -> ().
    private func close() {
        model.commandBarShown = false
    }
}

/// One runnable thing the bar knows. Evidence: nested type
/// Tidy.CommandBar.Command { id, title, detail, symbol, keys, run: () -> () }
/// conforming to Identifiable (witness table
/// _$s4Tidy10CommandBarV0B0Vs12IdentifiableAAsAFP2id2IDQzvgTW — `id: String`
/// is the ID), so the ForEach can diff rows by identity.
struct Command: Identifiable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    var keys: String
    let run: () -> Void
}

/// The card the command bar shows when a file search matched things: what
/// would move, where to, and the button that does it.
/// Evidence: fieldmd 'Tidy.CommandCard' (0x1006bbb58): _model:
/// Environment<AppModel>, command: TidyCore.FileCommand, hits: [SearchHit];
/// built by SearchView as CommandCard(command:, hits: results)
/// (0x100253b2c-0x100253b70). The original's file pool is Tidy/Commands.swift
/// (the executor checks in every closure cite it, e.g. line 84 at 0x1000dfbb4).
struct CommandCard: View {
    @Environment(AppModel.self) private var model
    let command: FileCommand
    let hits: [SearchHit]

    /// The folder a hit would be moved under, by name: the deepest watched
    /// folder holding it, else the file's own folder.
    /// Evidence: closure #1 (SearchHit) -> String 0x1000df360 — model.folders
    /// read under Observation (keypath 0x100605740), filtered by
    /// `hit.item.id.path.hasPrefix($0.path + "/")` (URL.path 0x1000df5c0/0x1000df5d0,
    /// the "/" append 0x1000df5f0, hasPrefix 0x1000df60c), the longest path kept
    /// (path counts 0x1000df874/0x1000df890, replace when less 0x1000df8ac);
    /// the fallback deletingLastPathComponent 0x1000df794; lastPathComponent
    /// 0x1000df7a0 on the result.
    private func destination(_ hit: SearchHit) -> String {
        let home = model.folders
            .filter { hit.item.id.path.hasPrefix($0.path + "/") }
            .max { $0.path.count < $1.path.count }
        return (home ?? hit.item.id.deletingLastPathComponent()).lastPathComponent
    }

    /// Where the files go, as the title says it: the one folder they sit in
    /// followed by the command's folder path, or the command's folder "in each
    /// of N folders" when they sit in several.
    /// Evidence: the private destination getter 0x1000df0a8 — Set(hits.map(...))
    /// (0x10008a4f8), command.folder.replacingOccurrences(of: "/", with: " › ")
    /// (0x1005f9e84; " › " = E2 80 BA at 0x1000df184, "/" at 0x1000df1ac), count
    /// == 1 → first! + " › " + path (Collection.first 0x1000e4f48, appends
    /// 0x1000df23c-0x1000df264; the nil case traps 0x1000df35c); otherwise
    /// "“" + path + "” in each of " + count + " folders" (0x1000df290-0x1000df334;
    /// the count through CustomStringConvertible.description 0x1005fa298).
    private var destination: String {
        let names = Set(hits.map(destination))
        let path = command.folder.replacingOccurrences(of: "/", with: " › ")
        if names.count == 1 {
            return "\(names.first!) › \(path)"
        }
        return "“\(path)” in each of \(names.count) folders"
    }

    /// Evidence: body 0x1000df8e0 — VStack(alignment: .leading 0x1000df944,
    /// spacing: 10.0 0x1000df948) { header row; title; footer row }
    /// .padding(18) (EdgeInsets._all 0x1000df984) .frame(maxWidth: .infinity,
    /// alignment: .leading) (_FlexFrameLayout 0x1000dfa08, leading 0x1000df9c4)
    /// .studioCard(radius: 16.0 0x1000dfa54, highlighted: true 0x1000dfa5c).
    /// Header row (closure #1 0x1000e0030): HStack(alignment: .center 0x1000dfbc4,
    /// spacing: 8.0 0x1000dfbc8) { Image(systemName: "arrow.turn.down.right")
    /// (0x1006c6b90, 0x1000e00b4).foregroundStyle(accentText 0x100775ce0),
    /// CapsLabel(text: "A command", color: serif 0x100775cf0) }. Title (closure
    /// #1 0x1000dfa88): the empty case interpolates command.folder into the
    /// 18-char literal at 0x1006c6af0 and the 27-char one at 0x1006c6b10
    /// (0x1000dfcc0-0x1000dfd18); otherwise "Move " + count + " file" +
    /// (count == 1 ? "" : "s") + " into " + destination + "." (0x1000dfbf4-
    /// 0x1000dfcb4); .font(.custom("HiraMinProN-W3", fixedSize: 19.0))
    /// (0x1000dfd60-0x1000dfd84) .foregroundStyle(ink 0x100775cd0). Footer
    /// (closure #2 0x1000e01a4): HStack(alignment: .center 0x1000dfe34, default
    /// spacing) { Text(0x1006c6b30, 87 chars).font(.system(size: 12.0 ×
    /// textScale)) (0x1000e0380).foregroundStyle(muted), Spacer, Button {
    /// needsPro(.commands) (w0 = 5, 0x1000e0824) then run(_:on:) 0x1000e0850 }
    /// label: HStack(spacing: 7.0 0x1000e08f0) { Bloom(size: 15.0, open: true)
    /// (0x1000e0a44-0x1000e0a50), Text(count == 1 ? "Move 1 File" (0x1000e0ac4) :
    /// "Move \(count) Files") } .buttonStyle(PillButtonStyle()).disabled(count == 0)
    /// (0x1000e0614) }.
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                Image(systemName: "arrow.turn.down.right")
                    .foregroundStyle(Studio.accentText)
                CapsLabel(text: "A command", color: Studio.serif)
            }
            Text(hits.isEmpty
                 ? "No files match “\(command.folder)”, so nothing would move."
                 : "Move \(hits.count) file\(hits.count == 1 ? "" : "s") into \(destination).")
                .font(.custom("HiraMinProN-W3", fixedSize: 19))
                .foregroundStyle(Studio.ink)
            HStack(alignment: .center) {
                Text("They're listed below. Nothing moves until you press the button, and Undo is in History.")
                    .font(.system(size: 12 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                Spacer()
                Button {
                    if model.needsPro(.commands) { model.run(command, on: hits) }
                } label: {
                    HStack(spacing: 7) {
                        Bloom(size: 15, open: true)
                        Text(hits.count == 1 ? "Move 1 File" : "Move \(hits.count) Files")
                    }
                }
                .buttonStyle(PillButtonStyle())
                .disabled(hits.isEmpty)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .studioCard(radius: 16, highlighted: true)
    }
}

// MARK: - DashHeader (the page title block)
// Evidence: FF_FIELDS 'Tidy.DashHeader' = { eyebrow: String, before: String,
// accent: String, line: String, trailing: A } — five fields, the last the
// generic slot; file pool = Tidy/CommandBar.swift. The header renders its own
// CapsLabel eyebrow + MixedTitle(before:accent:) so callers pass strings,
// not views (the body _symbolic shows DashHeader<EmptyView> — trailing empty
// in the Overview and Insights pages).
// body 0x1000e5000 (in Dashboard.swift's pool): HStack(alignment: .bottom
// 0x1000e501c, spacing: 20.0 0x1000e50a4) { VStack(alignment: .leading
// 0x1000e51e0, spacing: 10.0 0x1000e51e4) { closure #1 0x1000e5334 }, Spacer,
// trailing } — the instantiated type is HStack<TupleView<(VStack<TupleView<(
// CapsLabel, MixedTitle, ModifiedContent<ModifiedContent<ModifiedContent<Text,
// _EnvironmentKeyWritingModifier<CGFloat?>>, _FlexFrameLayout>, _FixedSizeLayout>)>>,
// Spacer, A)>>. Closure #1: CapsLabel(text: eyebrow [x25+0], color: serif
// 0x100775cf0 0x1000e5420); MixedTitle(before: [x25+0x10], accent: [x25+0x20],
// after: "", size: 36.0 0x1000e543c, localizesAccent: true, translated: false
// — the flag halfword 1 at 0x1000e5448); Text(line [x25+0x30] 0x1000e544c)
// .font(.system(size: 14.0 × textScale, weight: nil, design: .default)
// 0x1000e54ac-0x1000e54ec).foregroundStyle(muted 0x100775cc8 0x1000e5568)
// .lineSpacing(2) (keypath 0x1006062e8 + 2.0 some at 0x1000e5624) .frame(
// maxWidth: 620.0 0x1000e55fc, alignment: .leading 0x1000e55c8; the other five
// _FlexFrameLayout arguments nil) .fixedSize(horizontal: false, vertical: true)
// (0x1000e56bc).

struct DashHeader<Trailing: View>: View {
    let eyebrow: String
    let before: String
    let accent: String
    let line: String
    var trailing: Trailing

    init(eyebrow: String, before: String, accent: String, line: String,
         @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.eyebrow = eyebrow
        self.before = before
        self.accent = accent
        self.line = line
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                CapsLabel(text: eyebrow, color: Studio.serif)
                MixedTitle(before: before, accent: accent, after: "", size: 36,
                           localizesAccent: true, translated: false)
                Text(line)
                    .font(.system(size: 14 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
                    .lineSpacing(2)
                    .frame(maxWidth: 620, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            trailing
        }
    }
}
