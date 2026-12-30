import SwiftUI
import AppKit
import TidyCore

// Tidy/Commands.swift — the menu-bar commands hung off the app's scenes
// (Finder's "Sort with File Florist" / "Smart Rename with File Florist" are
// Info.plist NSServices — sortWithTidy / smartRenameWithFlorist — and arrive
// through FinderService, not through this menu.)

/// The menu-bar commands: updates in the app menu, undo, the help links, and
/// the Go menu. All four groups decoded from the original's TidyApp body
/// (CommandGroup closures 0x1002efd68-0x1002f0fe0 + the CommandMenu content
/// builder 0x1002f1230).
struct FloristCommands: Commands {
    // The original reads the model through the AppModel.shared singleton here
    // (menus don't inherit the window's environment — its symbol exists in
    // the original binary: static Tidy.AppModel.shared).
    var _model = AppModel.shared

    var body: some Commands {
        // Placements locked by disassembly of the original's CommandsBuilder
        // closure (~0x1002f0000): appInfo -> init(after:) for the updates group;
        // help -> init(replacing:) for the links group; undoRedo -> init(after:)
        // for the put-back group. (The SDK has no .checkForUpdates placement.)
        CommandGroup(after: .appInfo) {
            CheckForUpdatesButton()
        }
        // The help links: "Open File Florist" (0x1006cdfb0), Divider,
        // "File Florist Website" (0x1006cdf70) — https://fileflorist.com —
        // "Email Support…" (0x1006cdf90) with the real mailto target
        // (0x1006cc350), and "Take the Tour" (small string at 0x1002f06b0,
        // "Ta ke th"/"e Tour", count 0xED) — the lesson's home, per the
        // finish card: "This lesson is under Help › Take the Tour whenever
        // you want it again." (0x1006ce3a0).
        CommandGroup(replacing: .help) {
            Button("Open File Florist") { _model.windowRequest += 1 }
            Divider()
            Button("File Florist Website") {
                NSWorkspace.shared.open(URL(string: "https://fileflorist.com")!)
            }
            Button("Email Support…") {
                NSWorkspace.shared.open(URL(string: "mailto:pranavpawar2442@gmail.com?subject=File%20Florist")!)
            }
            Button("Take the Tour") { _model.startTour() }
        }
        CommandGroup(after: .undoRedo) {
            Button("Put Back Where It Was") { _model.undoLastSort(in: _model.folders.first ?? URL(fileURLWithPath: "/")) }
                .keyboardShortcut("z", modifiers: [.command])
        }
        // The Go menu — the ORIGINAL's custom menu (the VLM read the menu
        // bar as Apple/File Florist/Edit/View/Go/Window/Help; our old build
        // wrongly called it "File Florist"). Content = TupleView of eight
        // shortcut items + two dividers (closure #4, 0x1002f1230-0x1002f21f8):
        //   "Command Bar…" ⌘K   (small string 0x1002f167c, key 0x6b at 0x1002f1740)
        //   Divider
        //   "First Folder" ⌘1  (0x1002f17d4, key 0x31 at 0x1002f1884)
        //   "All Files" ⌘2     (0x1002f18d8, key 0x32 at 0x1002f1998)
        //   Divider
        //   "Today" ⌘3         (0x1002f19e4, key 0x33 at 0x1002f1a88)
        //   "Insights" ⌘4     (0x1002f1adc, key 0x34 at 0x1002f1ba0)
        //   "History" ⌘5       (0x1002f1be8, key 0x35 at 0x1002f1c98)
        //   "Every File Sorted" ⌘6 (0x1006cdf50, key 0x36 at 0x1002f1d98)
        //   "Clean Up…" ⌘7      (0x1002f1de0, key 0x37 at 0x1002f1e7c)
        CommandMenu("Go") {
            Button("Command Bar…") { _model.commandBarShown = true }
                .keyboardShortcut("k")
            Divider()
            Button("First Folder") {
                if let first = _model.folders.first {
                    _model.selection = .folder(first)
                }
            }
            .keyboardShortcut("1")
            Button("All Files") { _model.selection = .browse }
                .keyboardShortcut("2")
            Divider()
            Button("Today") { _model.selection = .overview }
                .keyboardShortcut("3")
            Button("Insights") { _model.selection = .insights }
                .keyboardShortcut("4")
            Button("History") { _model.selection = .history }
                .keyboardShortcut("5")
            Button("Every File Sorted") { _model.selection = .fileMap }
                .keyboardShortcut("6")
            Button("Clean Up…") { _model.findCleanup() }
                .keyboardShortcut("7")
        }
    }
}

/// Rules File Florist suggests from what you do, listed above the rule
/// editor in the Sorting > Your Rules pane.
/// Evidence (Tidy/Commands.swift 122-150): body.getter 0x1000e0d5c —
/// Section.create (0x1000e0f04) with header Text("Suggested from what to
/// do")… header closure inlined at line 147 ("Suggested from what you do",
/// 26 chars at 0x1006c6bb0); .task → _TaskModifier2 (priority
/// TaskPriority.userInitiated 0x1005f986c, name "View.task @
/// Tidy/Commands.swift:" line 150); content closure #1 0x1000e1254 (line
/// 122): `if suggestions.isEmpty { Text("Nothing yet. …") .font(.callout)
/// .foregroundStyle(.secondary) }` then ForEach(suggestions) (Identifiable
/// init 0x1002a7248) → row closure 0x1000e1664 → HStack { … } content
/// closure #1 0x1000e172c (line 129): Image(systemName: "lightbulb")
/// .foregroundStyle(Studio.accentText) (static 0x100775ce0);
/// VStack(alignment: .leading, spacing: 3) (0x4008…) content 0x1000e1e0c
/// (line 131): Text(“…”) (literal 0xE2 80 9C +
/// String interpolation + "”"), Text(suggestion.because) .font(.callout)
/// .foregroundStyle(.secondary); Spacer(); Button("No Thanks") { … }
/// (action = closure #2, line 136: model.dismiss(suggestion) then
/// withAnimation(.default) { suggestions.removeAll { $0.rule.text ==
/// suggestion.rule.text } } — merged bodies 0x1000e2150 / 0x1000e2250 with
/// the action function pointer passed in x3: AppModel.dismiss 0x1000def38
/// via PAF 0x1000e48c0); Button("Add Rule") { … } (closure #3, line 140,
/// same shape with AppModel.adopt 0x1000dec6c via PAF 0x1000e4a44)
/// .buttonStyle(.borderedProminent) (0x1000e1b34/0x1000e1ba4). The task
/// closure 0x1000e2718 → resume #1 0x1000e2784 reads Environment.wrappedValue
/// and awaits AppModel.ruleSuggestions() (0x1000dd460); resume #3 0x1000e2834
/// stores the result into the suggestions state (LazyState.wrappedValue.set).
struct SuggestedRules: View {
    @Environment(AppModel.self) private var model
    @State private var suggestions: [RuleSuggestion] = []

    var body: some View {
        Section {
            if suggestions.isEmpty {
                Text("Nothing yet. When you keep putting back a kind of file, or keep its old name, File Florist suggests a rule here.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            ForEach(suggestions) { suggestion in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "lightbulb")
                        .foregroundStyle(Studio.accentText)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("“\(suggestion.rule.text)”")
                        Text(suggestion.because)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("No Thanks") {
                        model.dismiss(suggestion)
                        withAnimation(.default) { suggestions.removeAll { $0.rule.text == suggestion.rule.text } }
                    }
                    Button("Add Rule") {
                        model.adopt(suggestion)
                        withAnimation(.default) { suggestions.removeAll { $0.rule.text == suggestion.rule.text } }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        } header: {
            Text("Suggested from what you do")
        }
        .task {
            suggestions = await model.ruleSuggestions()
        }
    }
}

/// AppModel.ruleSuggestions() async -> [RuleSuggestion] (unit Commands; 0x1000dd460,
/// resumes (1) 0x1000dd584 and (5) 0x1000de298): `Habits.suggestions(history:
/// [HistoryEntry], keptNames: [FileCategory: Int], details: [URL: KeyDetails],
/// rules: [Rule], dismissed: Set<String>, lessons: Lessons, folderFor:
/// (FileCategory) -> String?)` 0x1003b1294 with `details` = `detailCache` and
/// the profile's defaults at hand (`dictionaryForKey:` / `stringArrayForKey:`
/// bridged and downcast: the dismissed set), after an await on a
/// `.utility`-priority task (`ScP.utility`) so the 8.6 KB habit pass stays off
/// the main actor; `folderFor` is a closure over FileCategory (partial apply
/// 0x1000e2acc).  The defaults keys and the keptNames grouping are OPEN.
extension AppModel {
    func ruleSuggestions() async -> [RuleSuggestion] {
        let history = history
        let rules = settings.rules
        let lessons = lessons
        let details = detailCache
        let dismissed = Set(profile.defaults.stringArray(forKey: "dismissedRules") ?? [])
        let keptNames = Dictionary(history.compactMap { entry in entry.category.map { ($0, 1) } },
                                   uniquingKeysWith: +)
        return await Task.detached(priority: .utility) {
            Habits.suggestions(history: history, keptNames: keptNames, details: details,
                               rules: rules, dismissed: dismissed, lessons: lessons,
                               folderFor: { $0.folderName })
        }.value
    }
}
