import SwiftUI
import AppKit
import Intents
import ServiceManagement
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
private struct RulesPane: View {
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
            LearnedSection()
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

/// What File Florist learned from your changes, under the rules.
/// Evidence: body 0x100295a30 `Section { if !model.lessons.taught.isEmpty {
/// … } } header: { Text("Learned from your changes") } footer: { Text(closure #3
/// 0x1002976bc "Followed only when a file is what you said by its name…") }`;
/// closure #1 0x100295d4c: `ForEach(model.lessons.taught.reversed(), id: \.word)` rows
/// (closure #1 (Taught) 0x1002969b0: `Text("You said so once")`, the kind's
/// label) then `ForEach(Array(model.lessons.placed.enumerated()), id: \.offset)`
/// rows (closure #2 (Int, Placed) 0x100296e30: "You moved one there yourself"),
/// `Text(count == 1 ? "1 name you chose, followed as your style" : "\(count)
/// names you chose, followed as your style")`, `Button("Forget Everything
/// Learned…").buttonStyle(.borderless).confirmationDialog("Forget everything
/// File Florist learned from your changes?", isPresented:, titleVisibility:,
/// actions: { Button("Forget Everything", role: .destructive) { … } }, message:
/// { Text("Your rules stay. Sorting goes back to File Florist's own judgement.")
/// })` (closures #4 0x1002972fc, #5 0x1002975cc).
private struct LearnedSection: View {
    @Environment(AppModel.self) private var model
    @State private var confirming = false

    var body: some View {
        Section {
            if !model.lessons.taught.isEmpty {
                ForEach(model.lessons.taught.reversed(), id: \.word) { taught in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(taught.word)
                            Text("You said so once")
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(taught.category.label)
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(Array(model.lessons.placed.enumerated()), id: \.offset) { _, placed in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(placed.word)
                            Text("You moved one there yourself")
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(placed.folder)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(model.lessons.taught.count == 1
                     ? "1 name you chose, followed as your style"
                     : "\(model.lessons.taught.count) names you chose, followed as your style")
                Button("Forget Everything Learned…") {
                    confirming = true
                }
                .buttonStyle(.borderless)
                .confirmationDialog("Forget everything File Florist learned from your changes?",
                                    isPresented: $confirming, titleVisibility: .visible) {
                    Button("Forget Everything", role: .destructive) {
                        model.forgetEverythingLearned()
                    }
                } message: {
                    Text("Your rules stay. Sorting goes back to File Florist's own judgement.")
                }
            }
        } header: {
            Text("Learned from your changes")
        } footer: {
            Text("Followed only when a file is what you said by its name, sender or heading, never by a word it mentions, and never against what a paper clearly is: then it waits for a clearer sign.")
        }
    }
}

/// One rule of yours, with its details and a way to delete it.
/// Evidence: fieldmd — `rule`, `_model`, `@State editing: Bool`, `@State
/// words/extensions/places/folder: String`; body 0x100282c54 -> closure #1
/// 0x100282e20 (`HStack<(VStack<(Text, Text)>, Spacer, Button.help)>`),
/// the detail pair 0x100283ed0 ("You said so once" / "You moved one there
/// yourself" 0x1002969b0/0x100296e30), the editing Grid closure #2
/// x100286860 (GridRow<(Text, fixedSize)>, kinds ForEach<Toggle<Text>> — OPEN).
private struct RuleRow: View {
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
private struct SettingsForm<A: View>: View {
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

/// The general pane: the look, motion, the year, text, sound, updates, login.
/// Evidence: fieldmd `_model`; body -> closure #1 0x10026e0d0 `TupleView<(
/// Section<Text, padding, EmptyView>, Section<EmptyView, TupleView<(…7 rows…),
/// EmptyView>, Section<EmptyView, TupleView<(UpdatesToggle, Toggle<(Text, Text)>,
/// HStack<(Text, Spacer, Button<Text>)>?), EmptyView>)>` inside SettingsForm.
/// Section 1 (0x10026e614): `HStack(alignment: .center, spacing: 18) { ForEach(
/// Appearance.allCases, id: \.self) { AppearanceTile(…) } }.frame(maxWidth:
/// .infinity, alignment: .center).padding(.vertical, 6)` under the header
/// Text("General"). Section 2 (0x10026ec4c) — every binding is
/// `Bindable(model).<property>` (keypaths 0x100610d48…e38: motion, season,
/// textSize, playsSounds, trackpadTaps, soundVoice): the Animation picker
/// (label #2 0x1002705dc: "Animation" + the motion's own sentence;
/// .segmented), the Season picker (label #4 0x100270e94 "Season" + "The branch
/// through the year…"; rows 0x100270960 — `.automatic` reads "Follow the
/// calendar (now <Season.resolved(on: .now, region: Locale.current.region?
/// .identifier)>)", the rest `name.localized`), the Text size picker (#6
/// 0x1002712b8, .segmented), Toggle playsSounds (#7 0x1002714cc "Sounds"),
/// the Voice picker (#9 0x1002718ec "Voice" + the voice's sentence,
/// .segmented, `.onChange(of: model.soundVoice)` #10), `if model.playsSounds
/// { HStack(alignment: .center, spacing: 10) { Image(systemImage:
/// "speaker.wave.3.fill").font(.system(size: 10 * Studio.textScale))
/// .foregroundStyle(.secondary); Slider(value: Bindable(model).soundVolume,
/// in: 0.1...1); Image…; Text; Button("Play")… } .accessibilityElement(
/// children: .contain) }` (#11 0x100271c34), Toggle trackpadTaps (#12
/// 0x1002722b8 "Trackpad taps"). Section 3 (0x1002724d4): UpdatesToggle(),
/// the open-at-login Toggle(label #3 0x100272c04 "Open File Florist at login",
/// Binding(get:set:) over model.opensAtLogin / setOpensAtLogin), and
/// `if model.loginItemNeedsApproval { HStack { Text("macOS needs you to allow
/// File Florist in Login Items."); Spacer(); Button("Open Login Items") } }`
/// (#4 0x100272e1c). Labels are bare `Text; Text` builders (TupleView<(Text,
/// Text)>, no modifiers in their closures).
private struct GeneralPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        SettingsForm {
            Section {
                HStack(alignment: .center, spacing: 18) {
                    ForEach(Appearance.allCases, id: \.self) { appearance in
                        AppearanceTile(appearance: appearance,
                                        selected: model.appearance == appearance) {
                            model.appearance = appearance
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 6)
            } header: {
                Text("General")
            }
            Section {
                Picker(selection: Bindable(model).motion) {
                    ForEach(Motion.allCases, id: \.self) { motion in
                        Text(motion.rawValue.localized).tag(motion)
                    }
                } label: {
                    Text("Animation")
                    switch model.motion {
                    case .full: Text("Files lift off the pond and fly into their folders, about three seconds in all.")
                    case .quick: Text("The same, in about a second.")
                    case .off: Text("Nothing flies or turns. Files simply appear in their folders.")
                    }
                }
                .pickerStyle(.segmented)
                Picker(selection: Bindable(model).season) {
                    ForEach(Season.allCases, id: \.self) { season in
                        Text(season.pickerTitle).tag(season)
                    }
                } label: {
                    Text("Season")
                    Text("The branch through the year: white plum blossom, green leaves, gold ginkgo leaves or snow, and what falls from it when a sort is done.")
                }
                Picker(selection: Bindable(model).textSize) {
                    ForEach(AppModel.TextSize.allCases, id: \.self) { size in
                        Text(size.rawValue.localized).tag(size)
                    }
                } label: {
                    Text("Text size")
                    Text("Everything but the headlines, for long reading.")
                }
                .pickerStyle(.segmented)
                Toggle(isOn: Bindable(model).playsSounds) {
                    Text("Sounds")
                    Text("Two notes rising as a sort starts, a soft note as each file lands (every folder its own), a warm low chord as a folder is stamped 済, and a gentle rising chime when it's done. Made for File Florist, an")
                }
                Picker(selection: Bindable(model).soundVoice) {
                    ForEach(SoundVoice.allCases, id: \.self) { voice in
                        Text(voice.rawValue.localized).tag(voice)
                    }
                } label: {
                    Text("Voice")
                    switch model.soundVoice {
                    case .mallet: Text("Warm wood, like a marimba.")
                    case .glass: Text("A soft celesta, bell-like and clear.")
                    case .water: Text("Droplets on a still pond.")
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: model.soundVoice) {
                    Sounds.preview()
                }
                if model.playsSounds {
                    HStack(alignment: .center, spacing: 10) {
                        Image(systemName: "speaker.wave.3.fill")
                            .font(.system(size: 10 * Studio.textScale, weight: .regular, design: .default))
                            .foregroundStyle(.secondary)
                        Slider(value: Bindable(model).soundVolume, in: 0.1...1)
                        Image(systemName: "speaker.wave.3.fill")
                            .font(.system(size: 10 * Studio.textScale, weight: .regular, design: .default))
                            .foregroundStyle(.secondary)
                        Text("\(Int(model.soundVolume * 100)) %")
                        Button("Play") {
                            Sounds.preview()
                        }
                    }
                    .accessibilityElement(children: .contain)
                }
                Toggle(isOn: Bindable(model).trackpadTaps) {
                    Text("Trackpad taps")
                    Text("A light tap under your finger as files land, and a firmer one as a folder is sealed 済.")
                }
            }
            Section {
                UpdatesToggle()
                Toggle(isOn: Binding(get: { model.opensAtLogin },
                                    set: { model.setOpensAtLogin($0) })) {
                    Text("Open File Florist at login")
                    Text("Starts quietly in the menu bar, so new files keep being sorted after a restart.")
                }
                if model.loginItemNeedsApproval {
                    HStack {
                        Text("macOS needs you to allow File Florist in Login Items.")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Open Login Items") {
                            // closure 0x100273158: objc_opt_self on the SMAppService
                            // class, then openSystemSettingsLoginItems — a class method
                            // of ServiceManagement, not an NSWorkspace call.
                            SMAppService.openSystemSettingsLoginItems()
                        }
                    }
                }
            }
        }
    }
}

/// One look in the appearance row: a miniature window on a card.
/// Evidence: fieldmd `appearance: Appearance`, `selected: Bool`,
/// `choose: () -> ()`; body 0x100273188 (contentShape 0x100273658,
/// preview 0x100273e70 with a GeometryProxy -> Path mask 0x100274118/0x1002741dc,
/// card 0x100274894/0x100274c40). The drawing is OPEN (not yet decoded).
private struct AppearanceTile: View {
    let appearance: Appearance
    let selected: Bool
    let choose: () -> ()

    var body: some View {
        MiniWindow(dark: appearance != .light)
            .onTapGesture(perform: choose)
    }
}

/// A miniature File Florist window used as a look preview.
/// Evidence: fieldmd `dark: Bool`; `card: some View` and `preview: some View`
/// getters (closures 0x100274118-0x100274c40). Body OPEN.
private struct MiniWindow: View {
    let dark: Bool

    var body: some View {
        card
    }

    private var card: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Studio.card)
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
private struct NamingPane: View {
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
private struct SortingPane: View {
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
private struct FoldersPane: View {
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
private struct SearchPane: View {
    var body: some View {
        Section {
            Text("Search")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
    }
}

/// The browser pane.
private struct BrowserPane: View {
    var body: some View {
        Section {
            Text("Browser")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
    }
}

/// The notifications pane -- the notch and the sounds.
/// Evidence (unit SettingsView, all `in Tidy.(NotificationsPane in _91AA…)`;
/// every type of this file but SettingsView and SettingsView.Parts is a
/// `private struct` at file scope).  Body closure 0x100290b04 returns
/// `TupleView<(Section<EmptyView, TupleView<(Toggle<(Text, Text)>,
/// onAppear(…)…, disabled(Bool)…, disabled(Bool)…, disabled(Bool)…>, EmptyView>,
/// Section<EmptyView, Toggle<(Text, Text)>, EmptyView>,
/// Section<EmptyView, Toggle<(Text, Text)>, EmptyView>,
/// Section<EmptyView, HStack<…>, EmptyView>?)>`.
/// Section 1 (closure 0x100291200, five statements):
///   Toggle(isOn: \AppModel.showsIsland [kp 0x1006112d8]) { "Show updates at
///   the notch"; "When a new file is sorted, a small pop-up opens from the
///   notch (or the top of the screen) for a moment." } (label 0x100291c9c);
///   Toggle(isOn: \quietDuringFocus [0x100611300]) { "Quiet during Focus";
///   "While Do Not Disturb or another Focus is on: …"; `if model.
///   quietDuringFocus, INFocusStatusCenter.defaultCenter().authorizationStatus
///   == 3 { Text("macOS hasn't let File Florist know when a Focus is on yet,
///   so this can't work for now.").foregroundStyle(Studio.accentText) }` }
///   (label 0x100291eb4: ldrb +0x7b, objc authorizationStatus, cmp #3)
///   .onAppear { if model.quietDuringFocus { FocusWatch.ask() } }
///   (closure #3 0x100292384: ldrb +0x7b, bl 0x10011094c);
///   Toggle(isOn: \islandGlowsUntilSeen [0x100611330]) { "Glow until you
///   look"; "When files are sorted while you're away, a soft gold glow stays
///   round the notch until you move the pointer to it, and it opens with
///   everything you missed." } (label 0x100292510)
///   .disabled(!model.showsIsland) (access kp 0x1006112d8, ldrb +0x52, bic);
///   Toggle(isOn: \islandShowsNames [0x100611358]) { "Show file names at the
///   notch"; "Off, it says only how many files and which folder, for when
///   someone can see your screen. File Florist also asks macOS to leave it
///   out of screen recordings." } (label 0x100292728)
///   .disabled(!model.showsIsland);
///   HStack { Spacer(); Button("Show a Sample") { Island.shared.
///   showSample() } } (closure #6 0x100292940, action 0x100292ad8: one-time
///   `Island.shared` then 0x1001abfd8) .disabled(!model.showsIsland)
///   (HStackLayout: alignment .center, spacing nil).
/// Section 2: Toggle(isOn: \weeklyNote [0x100611298]) { "A note once a
///   week"; "What File Florist sorted that week, at the notch: files, copies
///   gathered, receipts filed. Only when there's something to say." }
///   (merged closure 0x100292da4, label 0x100292b8c).
/// Section 3: Toggle(isOn: \sendsNotifications [0x100611270]) { "Send
///   notifications"; "A macOS notification when new files have been sorted in
///   the background. Click it to see them in History." } (label 0x100292f88).
/// Section 4 (Optional, so the Section sits in an `if`; ldrb +0x3a of
///   settings = automatic): `if !model.settings.automatic { Section {
///   HStack(alignment: .center, spacing: 8) { Image(systemName: "bolt").
///   foregroundStyle(Studio.accentText); Text("Both appear when File Florist
///   sorts new files as they arrive, which is off.").foregroundStyle(
///   .secondary); Spacer(); Button("Turn On") { model.settings.automatic =
///   true } } } }` (row 0x1002931a0; action 0x100293524: access/willSet on
///   \AppModel.settings, strb at +0x3a, then the inlined `didSet {
///   settingsChanged(from: oldValue) }` of AppModel.settings -- 0x10000418c
///   -- and the registrar didSet).
private struct NotificationsPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        SettingsForm {
            Section {
                Toggle(isOn: Bindable(model).showsIsland) {
                    Text("Show updates at the notch")
                    Text("When a new file is sorted, a small pop-up opens from the notch (or the top of the screen) for a moment.")
                }
                Toggle(isOn: Bindable(model).quietDuringFocus) {
                    Text("Quiet during Focus")
                    Text("While Do Not Disturb or another Focus is on: no pop-ups at the notch and no sounds. Sorting goes on, and the notch glows for what you missed.")
                    // closure #2 0x100291eb4: the class property (objc_opt_self on the
                    // INFocusStatusCenter class + defaultCenter), and cmp x22, #3 at
                    // 0x1002920f4 — the note is for the *authorized* status: the user
                    // said yes, and macOS still reports no Focus.
                    if model.quietDuringFocus, INFocusStatusCenter.default.authorizationStatus == .authorized {
                        Text("macOS hasn't let File Florist know when a Focus is on yet, so this can't work for now.")
                            .foregroundStyle(Studio.accentText)
                    }
                }
                .onAppear {
                    if model.quietDuringFocus {
                        FocusWatch.ask()
                    }
                }
                Toggle(isOn: Bindable(model).islandGlowsUntilSeen) {
                    Text("Glow until you look")
                    Text("When files are sorted while you're away, a soft gold glow stays round the notch until you move the pointer to it, and it opens with everything you missed.")
                }
                .disabled(!model.showsIsland)
                Toggle(isOn: Bindable(model).islandShowsNames) {
                    Text("Show file names at the notch")
                    Text("Off, it says only how many files and which folder, for when someone can see your screen. File Florist also asks macOS to leave it out of screen recordings.")
                }
                .disabled(!model.showsIsland)
                HStack {
                    Spacer()
                    Button("Show a Sample") {
                        Island.shared.showSample()
                    }
                }
                .disabled(!model.showsIsland)
            }
            Section {
                Toggle(isOn: Bindable(model).weeklyNote) {
                    Text("A note once a week")
                    Text("What File Florist sorted that week, at the notch: files, copies gathered, receipts filed. Only when there's something to say.")
                }
            }
            Section {
                Toggle(isOn: Bindable(model).sendsNotifications) {
                    Text("Send notifications")
                    Text("A macOS notification when new files have been sorted in the background. Click it to see them in History.")
                }
            }
            if !model.settings.automatic {
                Section {
                    HStack(alignment: .center, spacing: 8) {
                        Image(systemName: "bolt")
                            .foregroundStyle(Studio.accentText)
                        Text("Both appear when File Florist sorts new files as they arrive, which is off.")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Turn On") {
                            model.settings.automatic = true
                        }
                    }
                }
            }
        }
    }
}

/// The about pane.
private struct AboutPane: View {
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
private struct PrivacyPane: View {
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
