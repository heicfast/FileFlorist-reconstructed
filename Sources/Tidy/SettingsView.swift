import SwiftUI
import AppKit
import TidyCore

// Tidy/SettingsView.swift — reconstructed from demangled symbols + fieldmd
// + the cstring cluster 0x6cb400-0x6cb900 + the ja strings table.
// Evidence map:
//   SettingsView.Pane — an enum, rawValue String, CaseIterable, Hashable
//   (init?(rawValue:) + Pane.allCases + outlined allCases objects); the nine
//   case strings sit in order at 0x6cb418-0x6cb464: general, naming,
//   sorting, folders, search, browser, notifications, about, privacy.
//   AppModel.showSettings(at:) (our 0x10004d768 decode) writes
//   requestedSettingsPane + ticks settingsRequest; SettingsView's task
//   reads the requested pane and selects it (the StatusPill opens at
//   "naming", the ProView at "about").
//   SettingsForm (struct, generic content: A) — the Form wrapper the panes
//   pour into; per the _symbolic at the SettingsForm cluster it carries
//   Section/Text/ForEach/Toggle/FolderRow children (the folders pane uses
//   the same rows the sidebar does).
//   GeneralPane (file-private, hash 91AA5A13…) — body closure #1 = a Form of
//   Sections: (1) Section{Text header padded} — the login section; (2) an
//   empty-header Section holding a Picker<Season> (ForEach tagged Season
//   cases, pickerStyle), a second pickerStyle'd picker (appearance), a
//   Toggle<(Text,Text)> (two-line toggle), an optional
//   onChange+accessibilityElement pair, another two-line Toggle; (3) an
//   empty-header Section{UpdatesToggle, Toggle<(Text,Text)>,
//   Optional<HStack<(Text, Spacer, Button<Text>)>>} — the updates section.
//   UpdatesToggle (file-private) — @LazyState __on; renders the
//   "Check for updates automatically" line; the HStack<Text, Spacer,
//   Button> is the "Check for Updates…" row.

/// The settings window: six tabs over the panes, opened at the requested pane.
/// Evidence: body 0x10026b4a0 — `TabView(selection:)` of six
/// `Tab(_:systemImage:value:content:)` (TabContentBuilder.buildBlock<A…F>,
/// closure #3 0x10026b9e4: the titles/icons are mov/movk small strings),
/// `.frame(width: 700, height: nil, alignment: .center)` (0x10026b6a4) and
/// `.onChange(of: model.settingsRequest, initial: true)` (closure #4
/// 0x10026cd28: requestedSettingsPane -> Pane(rawValue:) -> pane, then
/// requestedSettingsPane = nil).  Selection is `Binding(get: { pane }, set:
/// { pane = $0 })` (closures #1/#2, @Sendable).  Pane has eleven cases
/// (fieldmd): general, naming, sorting, folders, rules, search, browser,
/// notifications, pro, about, privacy — the Parts pickers store 2/3/4, 6/5
/// and 8/10/9 beside their titles.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var pane: Pane = .general

    /// The eleven panes, in the binary's case order.
    /// Evidence: fieldmd cases + Pane.init?(rawValue:) (the cstrings at
    /// 0x6cb418+).
    enum Pane: String, CaseIterable, Hashable {
        case general
        case naming
        case sorting
        case folders
        case rules
        case search
        case browser
        case notifications
        case pro
        case about
        case privacy
    }

    /// A tab that holds several panes behind a segmented picker.
    /// Evidence: fieldmd — `Parts { _pane: Binding<Pane>, parts: [(title:
    /// LocalizedStringKey, pane: Pane)], content: (Pane) -> Content }`; body
    /// 0x10026cf50: `parts.first { $0.pane == pane } ?? parts[0]` (closure #1
    /// 0x10026d0f0), `VStack(alignment: .center, spacing: nil)` (closure #2
    /// 0x10026d1f0: `Picker("Part", selection: Binding(get: { current.pane },
    /// set: { pane = $0 })) { ForEach(parts, id: \.pane) { Text($0.title).tag(
    /// $0.pane) } }.pickerStyle(.segmented).labelsHidden()` over
    /// `content(current.pane).padding(.top, 14)` — EdgeInsets(_all: 14) at
    /// 0x10026d728, Edge.Set.top).
    struct Parts<Content: View>: View {
        @Binding var pane: Pane
        let parts: [(title: LocalizedStringKey, pane: Pane)]
        let content: (Pane) -> Content

        init(parts: [(title: LocalizedStringKey, pane: Pane)], pane: Binding<Pane>,
             @ViewBuilder content: @escaping (Pane) -> Content) {
            self.parts = parts
            self._pane = pane
            self.content = content
        }

        var body: some View {
            let current = parts.first { $0.pane == pane } ?? parts[0]
            VStack(alignment: .center, spacing: nil) {
                Picker("Part", selection: Binding(get: { current.pane }, set: { pane = $0 })) {
                    ForEach(parts, id: \.pane) { part in
                        Text(part.title).tag(part.pane)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                content(current.pane)
                    .padding(.top, 14)
            }
        }
    }

    var body: some View {
        TabView(selection: Binding(get: { pane }, set: { pane = $0 })) {
            Tab("General", systemImage: "gearshape", value: .general) {
                GeneralPane()
            }
            Tab("Naming", systemImage: "character.cursor.ibeam", value: .naming) {
                NamingPane()
            }
            Tab("Sorting", systemImage: "tray.2", value: .sorting) {
                Parts(parts: [("How", pane: .sorting), ("Folders", pane: .folders),
                              ("Your Rules", pane: .rules)], pane: $pane) { pane in
                    switch pane {
                    case .sorting: SortingPane()
                    case .folders: FoldersPane()
                    default: RulesPane()
                    }
                }
            }
            Tab("Search", systemImage: "magnifyingglass", value: .search) {
                Parts(parts: [("All Files Browser", pane: .browser),
                              ("Finding Files", pane: .search)], pane: $pane) { pane in
                    switch pane {
                    case .browser: BrowserPane()
                    default: SearchPane()
                    }
                }
            }
            Tab("Notifications", systemImage: "bell.badge", value: .notifications) {
                NotificationsPane()
            }
            Tab("Licence & About", systemImage: "seal", value: .about) {
                Parts(parts: [("Licence", pane: .pro), ("Privacy", pane: .privacy),
                              ("About", pane: .about)], pane: $pane) { pane in
                    switch pane {
                    case .pro: ProPane()
                    case .privacy: PrivacyPane()
                    default: AboutPane()
                    }
                }
            }
        }
        .frame(width: 700, height: nil, alignment: .center)
        .onChange(of: model.settingsRequest, initial: true) {
            if let name = model.requestedSettingsPane, let target = Pane(rawValue: name) {
                pane = target
            }
            model.requestedSettingsPane = nil
        }
    }
}

/// Your rules, in your own words.
/// Evidence: fieldmd — `_model`, `@State draft: String`, `@State reading: Bool`,
/// `@State problem: String?`; body 0x100280288 -> closure #1 0x1002804d0
/// (`TupleView<(SuggestedRules, Section<Text, TupleView<(HStack<…>, Text?)>>,
/// Section<Text, ForEach<[Rule], UUID, …onMove…>>>)`), the HStack 0x100281070
/// (`TextField<Text>("New rule", text: $draft, prompt: Text("Put Uber
/// receipts in Finance/Rides")).textFieldStyle(.plain).onSubmit(of: .text)`,
/// `if reading { ProgressView().controlSize(.small) } else { Button("Add") },
/// .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)`), the
/// footer/help Text 0x100281d24, `Section("Your rules")` with the onMove
/// 0x100281ecc; add() 0x10028197c -> closure #1 0x100282508 ->
/// `RuleReader.understand(text)` (0x10055e638), resumes (1)/(2) 0x1002825e4/
/// 0x100282648: reading = false, nil -> problem = "File Florist couldn't
/// turn that into a rule…", rule -> `withAnimation(Studio.snap) {
/// model.settings.rules.append(rule) }` + draft = "".
struct RulesPane: View {
    @Environment(AppModel.self) private var model
    @State private var draft = ""
    @State private var reading = false
    @State private var problem: String?

    var body: some View {
        VStack {
            SuggestedRules()
            Section {
                HStack(alignment: .center, spacing: 10) {
                    TextField("New rule", text: $draft,
                              prompt: Text("Put Uber receipts in Finance/Rides"))
                        .textFieldStyle(.plain)
                        .onSubmit(of: .text) { add() }
                    if reading {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Button("Add") { add() }
                            .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                if let problem {
                    Text(problem)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Tell File Florist what to do, in your own words")
            } footer: {
                Text("“Never touch installers on my Desktop”, “Don't rename screenshots”, “Invoices from Figma go into Work/Bills”. The first rule that fits a file wins over File Florist's own idea.")
            }
            Section("Your rules") {
                ForEach(model.settings.rules) { rule in
                    RuleRow(rule: rule)
                }
                .onMove(perform: model.settings.rules.count > 1 ? moveRules : nil)
            }
        }
    }

    private func add() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !reading else { return }
        reading = true
        problem = nil
        Task {
            let rule = await RuleReader.understand(text)
            reading = false
            if let rule {
                withAnimation(Studio.snap) {
                    model.settings.rules.append(rule)
                }
                draft = ""
            } else {
                problem = "File Florist couldn't turn that into a rule. Try saying which files and what to do: “Put tax documents in Finance/Tax”."
            }
        }
    }

    private func moveRules(from source: IndexSet, to destination: Int) {
        model.settings.rules.move(fromOffsets: source, toOffset: destination)
    }
}

/// One rule of yours, with its details and a way to delete it.
/// Evidence: fieldmd — `rule`, `_model`, `@State editing: Bool`, `@State
/// words/extensions/places/folder: String`; body 0x100282c54 -> closure #1
/// 0x100282e20 (`HStack<(VStack<(Text, Text)>, Spacer, Button.help)>`),
/// the detail pair 0x100283ed0 ("You said so once" / "You moved one there
/// yourself" 0x1002969b0/0x100296e30), the editing Grid closure #2
/// x100286860 (GridRow<(Text, fixedSize)>, kinds ForEach<Toggle<Text>> — OPEN).
struct RuleRow: View {
    @Environment(AppModel.self) private var model
    let rule: Rule
    @State private var editing = false
    @State private var words = ""
    @State private var extensions = ""
    @State private var places = ""
    @State private var folder = ""

    var body: some View {
        Toggle(isOn: Binding(get: { rule.isOn },
                            set: { on in change { $0.isOn = on } })) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(rule.text)
                        .font(.custom("HiraMinProN-W3", fixedSize: 14.5))
                    Text("\(rule.when) \(rule.then).")
                        .foregroundStyle(Studio.muted)
                }
                Spacer()
                Button {
                    withAnimation(Studio.snap) {
                        model.settings.rules.removeAll { $0.id == rule.id }
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .labelsHidden()
                .help("Delete this rule")
            }
        }
        .toggleStyle(.checkbox)
    }

    private func change(_ edit: (inout Rule) -> Void) {
        if let index = model.settings.rules.firstIndex(where: { $0.id == rule.id }) {
            edit(&model.settings.rules[index])
        }
    }
}

/// The Form every pane pours into — the studio's settings paper.
/// Evidence: struct SettingsForm<A> { content: A } — a plain generic
/// wrapper whose body lays the content in a Form on the card paper.
/// The settings body feeds it a nine-case switch over the panes, so the
/// memberwise init must be a @ViewBuilder (CI 52269328446: the synthesized
/// init left the switch closure un-built — "type '() -> ()' cannot conform
/// to 'View'").
struct SettingsForm<A: View>: View {
    let content: A

    init(@ViewBuilder content: () -> A) {
        self.content = content()
    }

    var body: some View {
        Form {
            content
        }
    }
}

/// The row label pair the two-line toggles carry.
/// Evidence: Toggle<TupleView<(Text, Text)>> — the title Text over the
/// description Text inside the toggle's label.
private func setting(_ title: String, _ detail: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
        Text(title)
        Text(detail)
            .font(.system(size: 11 * Studio.textScale))
            .foregroundStyle(Studio.muted)
    }
}

// MARK: - General

/// The general pane: login, the year's look, motion, and updates.
/// Evidence: GeneralPane.body's three Sections (the demangled closure #1
/// tree); the strings 0x6cb510-0x6cb8f0 (login, seasons, motion) plus the
/// updates strings ('Check for Updates…' 0x6c8d80-region decode,
/// 'Check for updates automatically', 'Show updates at the notch').
struct GeneralPane: View {
    @Environment(AppModel.self) private var model
    @Environment(\.season) private var _season

    var body: some View {
        Section {
            Text("General")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        // Login: the two-line toggle plus the Login-Items notice row.
        Section {
            Toggle(isOn: Binding(get: { model.opensAtLogin },
                                 set: { model.setOpensAtLogin($0) })) {
                setting("Open File Florist at login",
                        "Starts quietly in the menu bar, so new files keep being sorted after a restart.")
            }
            if model.loginItemNeedsApproval {
                VStack(alignment: .leading, spacing: 6) {
                    Text("macOS needs you to allow File Florist in Login Items.")
                        .font(.system(size: 11 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                    Button("Open Login Items") {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension")!)
                    }
                    .buttonStyle(.link)
                }
            }
        }
        // The year's look and the pace.
        Section {
            Picker("Season", selection: Binding(get: { model.season },
                                                 set: { model.season = $0 })) {
                ForEach(Season.allCases, id: \.self) { season in
                    Text(season.pickerTitle).tag(season)
                }
            }
            .pickerStyle(.menu)
            Toggle(isOn: Binding(get: { model.playsSounds },
                                 set: { model.playsSounds = $0 })) {
                setting("Sounds",
                        "Two notes rising as a sort starts, a soft note as each file lands (every folder its own), a warm low chord as a folder is sealed.")
            }
            Toggle(isOn: Binding(get: { model.quietDuringFocus },
                                 set: { model.quietDuringFocus = $0 })) {
                setting("Quiet during Focus",
                        "While Do Not Disturb or another Focus is on: no pop-ups at the notch and no sounds. Sorting goes on, and the next day's note still arrives.")
            }
        }
        // Updates: the automatic check, the notch notices, the manual button.
        Section {
            UpdatesToggle()
            Toggle(isOn: Binding(get: { model.islandGlowsUntilSeen },
                                 set: { model.islandGlowsUntilSeen = $0 })) {
                setting("Show updates at the notch",
                        "Any file in three points, recordings in titled parts, other languages in yours.")
            }
            HStack {
                Text("Version 1.0.0")
                    .foregroundStyle(Studio.muted)
                Spacer()
                Button("Check for Updates…") {
                    model.checkForUpdates()
                }
            }
        }
    }
}

/// The Sparkle toggle: automatic update checks.
/// Evidence: UpdatesToggle (file-private, @LazyState __on) — the
/// "Check for updates automatically" two-line toggle; the Sparkle updater
/// feeds the state (Updater.standard config).
private struct UpdatesToggle: View {
    @Environment(AppModel.self) private var model
    @State private var __on = true

    var body: some View {
        Toggle(isOn: $__on) {
            setting("Check for updates automatically",
                    "One payment, no subscription. Every feature, and every update to this version and the next ones.")
        }
        .onChange(of: __on) { _, on in
            model.setAutoUpdates(on)
        }
    }
}

// MARK: - The other panes (first pass: the strings each owns)

/// The naming pane — how files are named.
/// Strings: 'Naming with Apple Intelligence' / 'Naming by rules' (the
/// statusPill pair), 'No switch? Set your Mac and Siri to the same
/// language, one Apple Intelligence supports.' and the More Languages row.
struct NamingPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            Text("Naming")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        Section {
            Picker("Names by", selection: Binding(
                get: { model.settings.useAppleIntelligence },
                set: { model.settings.useAppleIntelligence = $0 })) {
                Text("Naming with Apple Intelligence").tag(true)
                Text("Naming by rules").tag(false)
            }
            .pickerStyle(.radioGroup)
            if model.aiStatus == .notSupported {
                Text("No switch? Set your Mac and Siri to the same language, one Apple Intelligence supports.")
                    .font(.system(size: 11 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
        }
    }
}

/// The sorting pane — what auto-sort does.
/// Strings: 'Turn on auto-sort and new downloads and screenshots are filed
/// as they arrive. Closing the window keeps them being sorted…'.
struct SortingPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            Text("Sorting")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        Section {
            Toggle(isOn: Binding(get: { model.automaticSince != nil },
                                 set: { model.setAutoSort($0) })) {
                setting("Sort as files arrive",
                        "Turn on auto-sort and new downloads and screenshots are filed as they arrive. Closing the window keeps them being sorted; opening it again shows History.")
            }
        }
    }
}

/// The folders pane — the watched folders as rows (the SettingsForm
/// _symbolic carries ForEach<[URL]> + FolderRow — the same rows as the
/// sidebar's).
struct FoldersPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            Text("Folders")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        Section {
            ForEach(model.folders, id: \.self) { folder in
                HStack {
                    Label(folder.lastPathComponent,
                          systemImage: Sidebar.icon(for: folder))
                    Spacer()
                }
            }
        } header: {
            Text("The folders File Florist looks after. Each is read when you open it, and you can add more with Add Folder at the foot of the sidebar.")
                .font(.system(size: 11 * Studio.textScale))
        }
    }
}

/// The search pane.
struct SearchPane: View {
    var body: some View {
        Section {
            Text("Search")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
    }
}

/// The browser pane.
struct BrowserPane: View {
    var body: some View {
        Section {
            Text("Browser")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
    }
}

/// The notifications pane — the notch and the sounds.
/// Strings: 'Send notifications' / 'A macOS notification when new files
/// have been sorted in the background. Click it to see them in History.',
/// 'Show file names at the notch', 'When a new file is sorted, a small
/// pop-up opens from the notch (or the top of the screen) for a moment.',
/// the sounds quartet, 'Quiet during Focus', "What File Florist sorted
/// that week, at the notch…".
struct NotificationsPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            Text("Notifications")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        Section {
            Toggle(isOn: Binding(get: { model.sendsNotifications },
                                 set: { model.sendsNotifications = $0 })) {
                setting("Send notifications",
                        "A macOS notification when new files have been sorted in the background. Click it to see them in History.")
            }
            Toggle(isOn: Binding(get: { model.islandShowsNames },
                                 set: { model.islandShowsNames = $0 })) {
                setting("Show file names at the notch",
                        "When a new file is sorted, a small pop-up opens from the notch (or the top of the screen) for a moment.")
            }
        }
    }
}

/// The about pane.
struct AboutPane: View {
    var body: some View {
        Section {
            Text("About")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
    }
}

/// The privacy pane.
/// String: "Your files, their names and what's in them never leave this
/// Mac. File Florist goes online only to look…" (the privacy line).
struct PrivacyPane: View {
    var body: some View {
        Section {
            Text("Privacy")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        Section {
            Text("Your files, their names and what’s in them never leave this Mac. File Florist goes online only to look for updates, and to check a licence key when you enter one.")
                .font(.system(size: 12 * Studio.textScale))
                .foregroundStyle(Studio.muted)
        }
    }
}
