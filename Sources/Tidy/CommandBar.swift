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
//   Command constants (strings in __cstring 0x1006c6600–0x1006c6a00 +
//   small-string mov/movk decodes):
//     "sort-",  "Sort N files ready", "Files by what they are, in everything File Florist knows", "wand.and.sparkles"
//     "check-", "Check Not Sure in <folder>", …, "questionmark.circle"
//     "undo-",  "Undo the Last Sort in <folder>", "Every file back where it was", "arrow.uturn.backward"
//     "open-",  "Open the folder, to see where everything went", …, "folder"
//     "today",  "Go to Today", "Bills, trips, studies, memories", "sun.horizon"
//     "watch",  "What Needs you", "Mail attachments, iCloud Drive's Downloads", "tray.and.arrow.down"
//     auto-sort pair: "Turn On Auto-sort" / "Turn Off Auto-sort",
//                     "New files sorted as they arrive" / "New files will wait for you"
//     practice: "A minute, with practice files", "New files will wait for you"

struct CommandBar: View {
    @Environment(AppModel.self) private var model
    @State private var text = ""
    @State private var chosen = 0
    @FocusState private var _typing: Bool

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
                .focused($_typing)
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
    /// Evidence: commands getter — builds from model folder states and
    /// DiskFacts.displayName; the strings table above.
    private var commands: [Command] {
        let folder = model.folders.first ?? DiskFacts.downloads
        let name = DiskFacts.displayName(folder)
        let count = model.state(for: folder).waitingBeyond
        return [
            Command(id: "sort-",
                    title: count == 1 ? "Sort 1 file ready" : "Sort \(count) files ready",
                    detail: "Files by what they are, in everything File Florist knows",
                    symbol: "wand.and.sparkles",
                    keys: "⌘S") {
            },
            Command(id: "check-",
                    title: "Check Not Sure in \(name)",
                    detail: "",
                    symbol: "questionmark.circle",
                    keys: "") {
            },
            Command(id: "undo-",
                    title: "Undo the Last Sort in \(name)",
                    detail: "Every file back where it was",
                    symbol: "arrow.uturn.backward",
                    keys: "⌘Z") {
            },
            Command(id: "open-",
                    title: "Open the folder, to see where everything went",
                    detail: name,
                    symbol: "folder",
                    keys: "") {
            },
            Command(id: "today",
                    title: "Go to Today",
                    detail: "Bills, trips, studies, memories",
                    symbol: "sun.horizon",
                    keys: "") {
            },
            Command(id: "watch",
                    title: "What Needs you",
                    detail: "Mail attachments, iCloud Drive's Downloads",
                    symbol: "tray.and.arrow.down",
                    keys: "") {
            },
            Command(id: "autosort",
                    title: model.settings.automatic ? "Turn Off Auto-sort" : "Turn On Auto-sort",
                    detail: model.settings.automatic
                        ? "New files will wait for you"
                        : "New files sorted as they arrive",
                    symbol: "wand.and.rays",
                    keys: "") {
            },
            Command(id: "practice",
                    title: "A minute, with practice files",
                    detail: "New files will wait for you",
                    symbol: "graduationcap",
                    keys: "") {
            },
        ]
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

/// The card the command bar shows when a file search matched things.
struct CommandCard: View {
    // fieldmd: _model, command, hits (an array); the private
    // destination(_:) -> String takes a TidyCore.SearchHit (0x1000df0a8 / closure
    // 0x1000df360) — so hits is [SearchHit]. body 0x1000df8e0 still a stub.
    @Environment(AppModel.self) private var model
    let command: String
    let hits: [SearchHit]

    private func destination(_ hit: SearchHit) -> String { "" }

    var body: some View {
        VStack { }
    }
}

/// Rules the florist suggests, in the sheet's own words.
/// Evidence: SuggestedRules { @Environment model, LazyState suggestions:
/// [RuleSuggestion] } — Section(Text, TupleView<(HStack(TextField<Text>
/// .onSubmit(.text).textFieldStyle(PlainTextFieldStyle()), _ConditionalContent(
/// ProgressView.controlSize?, Button.disabled)), Text?),
/// ForEach<[Rule], UUID, RuleRow>.onMove + Optional<LearnedRules>)).
struct SuggestedRules: View {
    @Environment(AppModel.self) private var model
    @State private var suggestions: [RuleSuggestion] = []

    // Evidence: body closure #1 = TupleView<(Text?, ForEach<[RuleSuggestion],
    // String, HStack<(foregroundStyle, VStack<(Text, Text)>, Spacer,
    // Button<Text>, buttonStyle<PrimitiveButtonStyle>)>)>; suggestions is
    // LazyState; the empty text is the "Nothing yet. When you keep putting
    // back a kind of file…" string at 0x1006c6c00; #file "Tidy/Commands.swift".
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if suggestions.isEmpty {
                Text("Nothing yet. When you keep putting back a kind of file, or keep its old name, File Florist suggests a rule here.")
                    .font(.system(size: 12.5, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
            ForEach(suggestions) { suggestion in
                HStack(spacing: 10) {
                    Image(systemName: "wand.and.sparkles")
                        .foregroundStyle(Studio.accent)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(suggestion.rule.text)
                            .font(.custom("HiraginoSans-W6", fixedSize: 12.5 * Studio.textScale))
                            .foregroundStyle(Studio.ink)
                        Text(suggestion.because)
                            .font(.system(size: 11, design: .serif))
                            .foregroundStyle(Studio.muted)
                    }
                    Spacer()
                    Button("Make it a rule") {
                        model.settings.rules.append(suggestion.rule)
                    }
                    .buttonStyle(PillButtonStyle())
                }
            }
        }
        .task {
            suggestions = Habits.suggestions(history: model.history,
                                             keptNames: [:],
                                             details: [:],
                                             rules: model.settings.rules,
                                             dismissed: [],
                                             lessons: Lessons(),
                                             folderFor: { _ in nil })
        }
    }
}

// MARK: - DashHeader (the page title block)
// Evidence: FF_FIELDS 'Tidy.DashHeader' = { eyebrow: String, before: String,
// accent: String, line: String, trailing: A } — five fields, the last the
// generic slot; file pool = Tidy/CommandBar.swift. The header renders its own
// CapsLabel eyebrow + MixedTitle(before:accent:) so callers pass strings,
// not views (the body _symbolic shows DashHeader<EmptyView> — trailing empty
// in the Overview and Insights pages).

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
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 6) {
                CapsLabel(text: eyebrow, color: Studio.muted)
                MixedTitle(before: before, accent: accent, after: "", size: 36,
                           localizesAccent: true, translated: true)
                if !line.isEmpty {
                    Text(line)
                        .font(.system(size: 11 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                }
            }
            Spacer()
            trailing
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
