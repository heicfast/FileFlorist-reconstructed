import SwiftUI
import AppKit
import Intents
import ServiceManagement
import FinderSync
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

/// The rules pane: File Florist's suggestions, a field for a rule in your own
/// words, your rules in their winning order, and what it has learned.
/// fieldmd: RulesPane { _model: Environment<AppModel>, _draft: LazyState<
/// String>, _reading: LazyState<Bool>, _problem: LazyState<String?> }.
/// Evidence (body 0x100280288, content closure 0x1002804d0 on line 556,
/// session 40): a plain Form (no SettingsForm) holding SuggestedRules, the
/// add Section (HStack content 0x100280d2c/0x100281070: TextField "New rule" /
/// prompt "Put Uber receipts in Finance/Rides" with PlainTextFieldStyle and
/// onSubmit; `if reading { ProgressView().controlSize(.small) } else {
/// Button("Add").disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty) }`
/// at 0x100281070-0x1002811c0; footer literal 0x1006cd150 at 0x100281d24),
/// the rules Section (0x100281ecc: `if !model.settings.rules.isEmpty`, header
/// "Your rules", ForEach(model.settings.rules) { RuleRow(rule:) } with
/// onMove 0x100282128/0x1002822b4 → Array.move(fromOffsets:toOffset:)) and
/// LearnedSection(); then .formStyle(.grouped) (GroupedFormStyle
/// 0x100280a04) and .frame(height: 480, alignment: .center) (480.0 at
/// 0x100280b1c, FlexFrameLayout). add() 0x10028197c: the draft trimmed of
/// whitespacesAndNewlines, `guard !text.isEmpty, !reading`, reading = true,
/// problem = nil, Task { let rule = await
/// RuleReader.understand(text); reading = false; if let rule { withAnimation(
/// Studio.snap) { model.settings.rules.append(rule) }; draft = "" } else {
/// problem = "File Florist couldn't turn that into a rule. …" } } (task
/// closure 0x100282508 — mangled `…addyyFyyYacfU_`, no `ScM` marker, so a
/// plain Task inheriting the view's isolation; inner withAnimation closure
/// 0x100282840 `yyXEfU_`; swift_task_reportUnexpectedExecutor line 0x25c = 604).
private struct RulesPane: View {
    @Environment(AppModel.self) private var model
    @State private var draft = ""
    @State private var reading = false
    @State private var problem: String?

    var body: some View {
        Form {
            SuggestedRules()
            Section {
                HStack(alignment: .center, spacing: 10) {
                    TextField("New rule", text: $draft, prompt: Text("Put Uber receipts in Finance/Rides"))
                        .textFieldStyle(.plain)
                        .onSubmit { add() }
                    if reading {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Button("Add") { add() }
                            .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                if let problem = problem {
                    Text(problem)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Tell File Florist what to do, in your own words")
            } footer: {
                Text("“Never touch installers on my Desktop”, “Don't rename screenshots”, “Invoices from Figma go into Work/Bills”. The first rule that fits a file wins over File Florist's own idea.")
            }
            if !model.settings.rules.isEmpty {
                Section {
                    ForEach(model.settings.rules) { rule in
                        RuleRow(rule: rule)
                    }
                    .onMove { source, destination in
                        model.settings.rules.move(fromOffsets: source, toOffset: destination)
                    }
                } header: {
                    Text("Your rules")
                }
            }
            LearnedSection()
        }
        .formStyle(.grouped)
        .frame(height: 480, alignment: .center)
    }

    /// Evidence: add() 0x10028197c — the trimmed draft guarded against empty
    /// and against a read already running; the task 0x100282508 awaits
    /// RuleReader.understand(text) and appends under Studio.snap, or leaves
    /// the problem text (0x1006cd240) for the field.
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
}

/// One of your rules: its sentence, the "when → then" line, and the editor
/// that opens in place.
/// fieldmd: RuleRow { let rule: Rule, _model: Environment<AppModel>,
/// _editing: LazyState<Bool>, _words, _extensions, _places, _folder:
/// LazyState<String> } (initial values false / "" ×4, lines 614–618).
/// Evidence (body 0x100282c54, session 40): VStack(alignment: .leading,
/// spacing: 8) { HStack(alignment: .firstTextBaseline, spacing: 10) { … } ;
/// if editing { Grid… } }.padding(.vertical, 4) (Edge.vertical 0x100282d2c +
/// EdgeInsets(_all: 4.0) 0x100282d34-38, _PaddingLayout).onAppear { load() }
/// (_AppearanceActionModifier, 0x20 bytes: the load() closure + nil, at
/// 0x100282d70-0x100282dc4; load's partial apply 0x1002a48a4). Body type
/// (0x100612290): ModifiedContent<ModifiedContent<ModifiedContent<VStack<
/// TupleView<(HStack<…>, Grid<TupleView<(GridRow<(Text, Menu<Text,
/// ForEach<[FileCategory], FileCategory, Toggle<Text>>>.fixedSize())>>,
/// GridRow<(Text, TextField.onSubmit)>, GridRow<(Text, TextField.onSubmit)>,
/// GridRow<(Text, TextField.onSubmit)>, GridRow<(Text, Picker<Text,
/// Rule.Action, TupleView<(tag×3)>>.labelsHidden().fixedSize())>,
/// Optional<GridRow<(Text, TextField.onSubmit)>>)>>.font(Font?).
/// transition(TransitionTraitKey?)>>, _PaddingLayout>, _AppearanceActionModifier>>.
///  • HStack content 0x10028342c (line 622): VStack(alignment: .leading,
///   spacing: 3) (0x1002837c8-cc) { closure 0x100283ed0, line 623:
///   Text(rule.text).font(.custom("HiraMinProN-W3", fixedSize: 14.5))
///   (0x100284020-0x100284044).foregroundStyle(rule.isOn ? Studio.serif :
///   Studio.muted) (isOn byte 0x100284090-c0; 0x100775cf0 = Studio.serif,
///   0x100775cc8 = Studio.muted); Text("\(rule.when) \(rule.then).") —
///   interpolation capacity 2/count 2 (0x100284148), literals "", " ",
///   "." (0x100284158/0x100284180/0x1002841a8), Rule.when 0x100284160 /
///   Rule.then 0x100284188 — .font(.system(size: 12 * Studio.textScale,
///   design: .serif)) (fmul 0x1002841fc, design raw 1 at 0x10028421c)
///   .foregroundStyle(Studio.muted) (0x1002842b0) }; Spacer(); Button(editing
///   ? "Done" : "Edit") { if editing { save() }; withAnimation(Studio.snap) {
///   editing.toggle() } } (csel "Do","ne"/"Ed","it" 0x100284814-24; action
///   0x10028445c line 632: wrappedValue 0x1002844f8, cmp #1, change 0x10028451c
///   = save inlined, withAnimation 0x100284558; inner 0x100284590 line 634 =
///   toggle only).buttonStyle(.borderless) 0x10028393c;
///   Toggle("On", isOn: Binding(get: { rule.isOn }, set: { on in change {
///   $0.isOn = on } })) (0x100283a70/a98, "On" 0x10028396c; closures lines 637,
///   specialized change 0x1002847bc) .labelsHidden() 0x100283ad0;
///   Button(role: .destructive) { withAnimation(Studio.snap) {
///   model.settings.rules.removeAll { $0.id == rule.id } } } label: {
///   Image(systemName: "trash") } (role 0x100283af0, init 0x100283b8c, action
///   0x1002861e8 line 639, withAnimation body 0x10028625c line 640 = the
///   two-pass removeAll 0x100286460-0x100286840 with UUID == 0x1002864e8,
///   through the settings didSet 0x100286614) .buttonStyle(.borderless)
///   0x100283bf0 .help("Delete this rule") 0x100283c94 (literal 0x1006cd950).
///  • Grid closure 0x100286860 (line 648): Grid(alignment: .leading,
///   horizontalSpacing: 12, verticalSpacing: 8) { rows } .font(.system(size:
///   12.5 * Studio.textScale, design: .serif)) .transition(.move(edge:
///   .top).combined(with: .opacity)) (MoveTransition + OpacityTransition in
///   the body type; w0 = 0 = .top). Rows: kinds 0x100286e7c (line 649:
///   Text("Kinds").foregroundStyle(.secondary); Menu { ForEach(
///   FileCategory.allCases, id: \.self) { kind in Toggle(kind.label, isOn:
///   Binding(get: { rule.kinds.contains(kind) }, set: { on in change { if on
///   { $0.kinds.insert(kind) } else { $0.kinds.remove(kind) } } })) } (0x
///   100287328/0x1002874b4/0x1002875a4/0x100287698, closures 652/654/655,
///   _Variant.insert 0x100285100 / remove 0x100285120) } label: {
///   Text(rule.kinds.isEmpty ? "Any kind" : rule.kinds.map(\.label).sorted().
///   joined(separator: ", ")) } (map 0x10028702c, stable sort 0x10028706c,
///   ", " 0x1002870c0) .fixedSize()); words 0x10028784c (661: Text
///   "Mentioning"); extensions 0x100287da8 (665: Text("Ending in"),
///   TextField("Any type", text: $extensions, prompt: Text("pdf, dmg")).onSubmit
///   { save() }); places 0x100288300 (669: Text("Only in"), TextField("Any
///   folder", …, prompt: Text("Desktop"))); action 0x100288858 (673: Text
///   ("Then"); Picker("Then", selection: Binding(get: { rule.action }, set: {
///   on in change { $0.action = on } })) { Text("Move to").tag(Rule.Action.
///   moveTo); Text("Leave alone").tag(.leaveAlone); Text("Keep name").tag(
///   .keepName) }.labelsHidden().fixedSize() — three explicit Texts with
///   tag bytes 0/1/2 at 0x100288f18-0x1002890ec, no ForEach; closures 675);
///   then `if rule.action == .moveTo { GridRow { Text("Folder"); TextField
///   ("Finance/Rides", text: $folder, prompt: Text("Folder")).onSubmit { save
///   () } } }` (cbnz on the action tag 0x100286ba0 → 0x10028927c line 684;
///   else branch empty). The five onSubmit actions all reach the inlined
///   save() 0x1002a4ec0 through the partial applies 0x1002a4f1c/f10/eb4/8a4/
///   af4 → change(closure 0x100289ce4).
///  • load() 0x1002897d0: words = rule.words.joined(separator: ", "), the
///   same for extensions and places, folder = rule.folder. list(_:) 0x100289948
///   (line 708): s.split(separator: ",") (maxSplits .max, omitting true,
///   0x1002899d4-d8).map { $0.trimmingCharacters(in: .whitespaces) } (0x
///   100289a98-0x100289ab4).filter { !$0.isEmpty } (0x100289bd0-c04). save()
///   = change { closure 0x100289ce4: words = list(words); extensions =
///   list(extensions).map { $0.lowercased() (0x100289e84).trimmingCharacters(
///   in: CharacterSet(charactersIn: ".")) (0x100289e9c-0x100289eb8, line
///   712) }; places = list(places); folder = folder.trimmingCharacters(in:
///   .whitespaces) (0x100289fc8-fe4) }. change(_:) 0x100285b1c (line 718):
///   guard let index = model.settings.rules.firstIndex(where: { $0.id ==
///   rule.id }) (closure line 719, UUID == 0x100285cd4) else { return }; var
///   copy = model.settings.rules[index]; body(&copy); guard copy !=
///   model.settings.rules[index] (Rule.== 0x100285e78) else { return };
///   model.settings.rules[index] = copy (willSet 0x100285f14).
private struct RuleRow: View {
    let rule: Rule
    @Environment(AppModel.self) private var model
    @State private var editing = false
    @State private var words = ""
    @State private var extensions = ""
    @State private var places = ""
    @State private var folder = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(rule.text)
                        .font(.custom("HiraMinProN-W3", fixedSize: 14.5))
                        .foregroundStyle(rule.isOn ? Studio.serif : Studio.muted)
                    Text("\(rule.when) \(rule.then).")
                        .font(.system(size: 12 * Studio.textScale, design: .serif))
                        .foregroundStyle(Studio.muted)
                }
                Spacer()
                Button(editing ? "Done" : "Edit") {
                    if editing { save() }
                    withAnimation(Studio.snap) { editing.toggle() }
                }
                .buttonStyle(.borderless)
                Toggle("On", isOn: Binding(get: { rule.isOn },
                                          set: { on in change { $0.isOn = on } }))
                    .labelsHidden()
                Button(role: .destructive) {
                    withAnimation(Studio.snap) {
                        model.settings.rules.removeAll { $0.id == rule.id }
                    }
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .help("Delete this rule")
            }
            if editing {
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                    GridRow {
                        Text("Kinds")
                            .foregroundStyle(.secondary)
                        Menu {
                            ForEach(FileCategory.allCases, id: \.self) { kind in
                                Toggle(kind.label, isOn: Binding(get: { rule.kinds.contains(kind) },
                                                               set: { on in change {
                                    if on { $0.kinds.insert(kind) } else { $0.kinds.remove(kind) }
                                } }))
                            }
                        } label: {
                            Text(rule.kinds.isEmpty ? "Any kind" : rule.kinds.map(\.label).sorted().joined(separator: ", "))
                        }
                        .fixedSize()
                    }
                    GridRow {
                        Text("Mentioning")
                            .foregroundStyle(.secondary)
                        TextField("Any words", text: $words, prompt: Text("Uber, Ola"))
                            .onSubmit { save() }
                    }
                    GridRow {
                        Text("Ending in")
                            .foregroundStyle(.secondary)
                        TextField("Any type", text: $extensions, prompt: Text("pdf, dmg"))
                            .onSubmit { save() }
                    }
                    GridRow {
                        Text("Only in")
                            .foregroundStyle(.secondary)
                        TextField("Any folder", text: $places, prompt: Text("Desktop"))
                            .onSubmit { save() }
                    }
                    GridRow {
                        Text("Then")
                            .foregroundStyle(.secondary)
                        Picker("Then", selection: Binding(get: { rule.action },
                                                         set: { on in change { $0.action = on } })) {
                            Text("Move to").tag(Rule.Action.moveTo)
                            Text("Leave alone").tag(Rule.Action.leaveAlone)
                            Text("Keep name").tag(Rule.Action.keepName)
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                    if rule.action == .moveTo {
                        GridRow {
                            Text("Folder")
                                .foregroundStyle(.secondary)
                            TextField("Finance/Rides", text: $folder, prompt: Text("Folder"))
                                .onSubmit { save() }
                        }
                    }
                }
                .font(.system(size: 12.5 * Studio.textScale, design: .serif))
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.vertical, 4)
        .onAppear { load() }
    }

    private func load() {
        words = rule.words.joined(separator: ", ")
        extensions = rule.extensions.joined(separator: ", ")
        places = rule.places.joined(separator: ", ")
        folder = rule.folder
    }

    private func save() {
        change { rule in
            rule.words = list(words)
            rule.extensions = list(extensions).map { $0.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")) }
            rule.places = list(places)
            rule.folder = folder.trimmingCharacters(in: .whitespaces)
        }
    }

    private func list(_ s: String) -> [String] {
        s.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    private func change(_ body: (inout Rule) -> ()) {
        guard let index = model.settings.rules.firstIndex(where: { $0.id == rule.id }) else { return }
        var copy = model.settings.rules[index]
        body(&copy)
        guard copy != model.settings.rules[index] else { return }
        model.settings.rules[index] = copy
    }
}

/// What File Florist learned from your changes — the words you taught, where
/// you moved things, the names you chose — each with a way to forget it.
/// fieldmd: LearnedSection { _model: Environment<AppModel>, _confirming:
/// LazyState<Bool> }.
/// Evidence (body 0x100295a30; content closure 0x100295d4c on line 1048,
/// session 40): `if !model.lessons.renamed.isEmpty || !model.lessons.taught.
/// isEmpty || !model.lessons.placed.isEmpty { Section { … } header: { Text(
/// "Learned from your changes") } footer: { Text("Followed only when …") } }`
/// — body type: Section<TupleView<(ForEach<ReversedCollection<[Taught]>,
/// String, row>, ForEach<Array<(offset: Int, element: Placed)>, Int, row>,
/// Text?, ModifiedContent<Button<Text>, BorderlessButtonStyle>?…)>. The rows:
/// ForEach(model.lessons.taught.reversed(), id: \.word) { taught in row(title:
/// taught.word, detail: "“\(taught.word.capitalized)” files are \(taught.
/// category.plural.lowercased())" + ((taught.times ?? 0) >= 2 ? " You said so
/// \(taught.times!) times" : " You said so once"), forget: { withAnimation(
/// Studio.snap) { model.forgetKind(taught.word) } }) } (closure 0x1002969b0
/// line 1049: "“" + capitalized 0x100296ac4 + "” files are " 0x100296adc-fc +
/// plural.lowercased() 0x100296d20-0x100296d68; times tag/value 0x100296b64-
/// b78 → "You said so once" 0x1006cd930 (count 0x10) or " You said so " +
/// String(times) 0x100296bcc + " times" 0x100296be4; forget closure
/// 0x100296d7c → withAnimation(Studio.snap) { model.forgetKind }, partial
/// apply 0x1002a4884); ForEach(Array(model.lessons.placed.reversed().
/// enumerated()), id: \.offset) { _, placed in row(title: "“\(placed.word.
/// capitalized)” \(placed.category.plural.lowercased()) go in \(placed.
/// folder)", detail: "You moved one there yourself", forget: { withAnimation(
/// Studio.snap) { model.forgetPlace(placed.word, folder: placed.folder) } }) }
/// (closure 0x100296e30 line 1055: "” " 0x100296f5c, plural 0x100296f90-fbc,
/// " go in " 0x100296fc8, folder +0x18 0x100296fe0, literal 0x1006cd910 count
/// 28 0x1002970b8-c4; forget 0x100297170 → partial apply 0x1002a4720); `if
/// !model.lessons.renamed.isEmpty { Text(renamed.count == 1 ? "1 name you
/// chose, followed as your style" : "\(renamed.count) names you chose,
/// followed as your style") (0x1006cd870 / interpolation 0x1006cd7e0, capacity
/// 40, specifier append 0x100296344) .font(.system(size: 12.5 * Studio.
/// textScale, design: .serif)) .foregroundStyle(Studio.muted) }` (cmp #1
/// 0x1002962b4); Button("Forget Everything Learned…", role: .destructive)
/// { confirming = true } (literal 0x1006cd810 count 0x1c with the ellipsis,
/// 0x1002964fc-0x100296514; init 0x1002965d4; action = closure #3 0x100297234,
/// the confirming LazyState setter 0x1002972dc with 1) .buttonStyle(
/// .borderless) (0x1002965e4/0x10029665c) .confirmationDialog("Forget
/// everything File Florist learned from your changes?", isPresented:
/// $confirming, titleVisibility: .automatic, actions: { Button("Forget
/// Everything", role: .destructive) { withAnimation(Studio.snap) {
/// model.forgetAllLessons() } } }, message: { Text("Your rules stay. Sorting
/// goes back to File Florist's own judgement.") }) (title literal
/// 0x1006cd830 count 0x28 at 0x100296690, projectedValue 0x1002966e8,
/// confirmationDialog 0x10029678c; the Button<Text> closure #4 0x1002972fc,
/// its action 0x1002974dc → withAnimation partial apply 0x1002a45f8 =
/// AppModel.forgetAllLessons's closure; message Text 0x1002975cc, literal
/// 0x1006cd8a0; label Text 0x1002976bc "Forget Everything" 0x1006cd8f0).
/// row(title:detail:forget:) 0x100297864 (line 1084) = HStack(alignment:
/// .firstTextBaseline, spacing: 10) { VStack(alignment: .leading, spacing: 3)
/// (0x100297ad8-dc, closure 0x100297ef0 line 1085) { Text(title).font(.custom(
/// "HiraMinProN-W3", fixedSize: 14)) (0x100297fe8-0x100298020).
/// foregroundStyle(Studio.serif) (0x10029807c-0x1002980a4); Text(detail).font(
/// .system(size: 12 * Studio.textScale, design: .serif)).foregroundStyle(
/// Studio.muted) (0x1002980e8-0x1002981e4) }; Spacer(); Button(role:
/// .destructive) { forget() } label: { Image(systemName: "xmark.circle") }
/// (role 0x100297b00, init 0x100297b5c, Image closure 0x100298350 "xmark.ci"
/// + "rcle" count 12) .buttonStyle(.borderless) (0x100297b64/0x100297bd0)
/// .help("Forget this") (0x100297bf8-0x100297c14/0x100297c6c).accessibilityLabel
/// ("Forget: \(title)") (capacity 8 / count 1 0x100297c9c, "Forget:" 0x
/// 100297ca8, title +0x78 0x100297cc0, accessibilityLabel 0x100297d2c) }.
struct LearnedSection: View {
    @Environment(AppModel.self) private var model
    @State private var confirming = false

    var body: some View {
        if !model.lessons.renamed.isEmpty || !model.lessons.taught.isEmpty || !model.lessons.placed.isEmpty {
            Section {
                ForEach(model.lessons.taught.reversed(), id: \.word) { taught in
                    row(title: taught.word,
                        detail: "“\(taught.word.capitalized)” files are \(taught.category.plural.lowercased())"
                            + ((taught.times ?? 0) >= 2 ? " You said so \(taught.times ?? 0) times" : " You said so once"),
                        forget: { withAnimation(Studio.snap) { model.forgetKind(taught.word) } })
                }
                ForEach(Array(model.lessons.placed.enumerated().reversed()), id: \.offset) { _, placed in
                    row(title: "“\(placed.word.capitalized)” \(placed.category.plural.lowercased()) go in \(placed.folder)",
                        detail: "You moved one there yourself",
                        forget: { withAnimation(Studio.snap) { model.forgetPlace(placed.word, folder: placed.folder) } })
                }
                if !model.lessons.renamed.isEmpty {
                    Text(model.lessons.renamed.count == 1
                         ? "1 name you chose, followed as your style"
                         : "\(model.lessons.renamed.count) names you chose, followed as your style")
                        .font(.system(size: 12.5 * Studio.textScale, design: .serif))
                        .foregroundStyle(Studio.muted)
                }
                Button("Forget Everything Learned…", role: .destructive) {
                    confirming = true
                }
                .buttonStyle(.borderless)
                .confirmationDialog("Forget everything File Florist learned from your changes?",
                                    isPresented: $confirming,
                                    titleVisibility: .automatic) {
                    Button("Forget Everything", role: .destructive) {
                        withAnimation(Studio.snap) { model.forgetAllLessons() }
                    }
                } message: {
                    Text("Your rules stay. Sorting goes back to File Florist's own judgement.")
                }
            } header: {
                Text("Learned from your changes")
            } footer: {
                Text("Followed only when a file is what you said by its name, sender or heading, never by a word it mentions, and never against what a paper clearly is: then it waits for you. Said twice, a lesson is offered as a rule above.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// One learned thing: what was learned, and the button that forgets it.
    private func row(title: String, detail: String, forget: @escaping () -> Void) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.custom("HiraMinProN-W3", fixedSize: 14))
                    .foregroundStyle(Studio.serif)
                Text(detail)
                    .font(.system(size: 12 * Studio.textScale, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
            Spacer()
            Button(role: .destructive) {
                forget()
            } label: {
                Image(systemName: "xmark.circle")
            }
            .buttonStyle(.borderless)
            .help("Forget this")
            .accessibilityLabel("Forget: \(title)")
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
                        if season == .automatic {
                        Text("Follow the calendar (now \(model.season.resolved(on: Date(), region: Locale.current.region?.identifier).pickerTitle.lowercased()))").tag(season)
                    } else {
                        Text(season.pickerTitle).tag(season)
                    }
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
                    Text("Two notes rising as a sort starts, a soft note as each file lands (every folder its own), a warm low chord as a folder is stamped 済, and a gentle rising chime when it's done. Made for File Florist, and quiet.")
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
                        Slider(value: Bindable(model).soundVolume, in: 0.1...1) { }
                        Image(systemName: "speaker.wave.3.fill")
                            .font(.system(size: 10 * Studio.textScale, weight: .regular, design: .default))
                            .foregroundStyle(.secondary)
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
/// One of the three look tiles (Light / Dark / Auto).
/// Evidence (body 0x100273188 = `VStack { … }.contentShape(Rectangle()).
/// onTapGesture(perform: choose)` -- closure 0x100273658; the VStack content
/// 0x1002737ac = `TupleView<(shadow(color: Color, radius: CGFloat, x: CGFloat,
/// y: CGFloat), Text)>`: `MiniWindow(dark: appearance != .light).preview.
/// shadow(…radius: 10, x: 1, y: 2.5).overlay(RoundedRectangle(cornerRadius:
/// 10, style: .continuous).stroke(…, lineWidth: …))` (StrokeStyle,
/// constants 12 / 0.5 / 10 / 1 / 2.5), then `Text(appearance.rawValue.localized)
/// .font(.system(size: 12, weight: selected ? .semibold : .regular)).
/// foregroundStyle(…)` ((extension in Tidy): String.localized at the
/// 0x1002737ac call list).  The exact shadow colour and stroke are OPEN.
private struct AppearanceTile: View {
    let appearance: Appearance
    let selected: Bool
    let choose: () -> ()

    var body: some View {
        VStack(spacing: 10) {
            MiniWindow(dark: appearance != .light)
                .preview
                .shadow(color: Studio.ink.opacity(0.25), radius: 10, x: 1, y: 2.5)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Studio.accentText, lineWidth: selected ? 1.5 : 0.5)
                )
            Text(appearance.rawValue.localized)
                .font(.system(size: 12, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Studio.accentText : Studio.muted)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: choose)
    }
}

/// A miniature File Florist window used as a look preview.
/// Evidence (fieldmd `dark: Bool`): body 0x100274324 = `TupleView<(frame(
/// width: CGFloat?, height: CGFloat?, alignment: Alignment), background<A
/// where A1: ShapeStyle>(_: A1, ignoresSafeAreaEdges: Edge.Set))>` -- a
/// VStack(alignment: .leading, spacing: …) { card.frame(…).background(
/// RoundedRectangle(cornerRadius: 9, style: …).fill(Color(red:green:blue:
/// opacity:))); LinearGradient(gradient: Gradient(colors: […]), startPoint:
/// .top, endPoint: .bottom).frame(minWidth: nil, idealWidth: nil, maxWidth: …,
/// alignment: .topLeading) }.padding(…).background(…) (EdgeInsets(all: 1));
/// `card` 0x100274c40 = `HStack(alignment: .center, spacing: …) { card bits
/// .environment(\.animationsOff…); … }`; `preview` = `MiniWindow(dark:).mask(
/// GeometryReader { proxy in Path { … } })` (closures 0x100274118/0x1002741dc
/// round the top corners like a window).  The drawing itself is OPEN; the
/// shape below follows the modifier list and constants only.
private struct MiniWindow: View {
    let dark: Bool

    private var card: some View {
        HStack(alignment: .center, spacing: 3) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(Color(white: dark ? 0.35 : 0.85))
                .frame(width: 10, height: 10)
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(Color(white: dark ? 0.25 : 0.75))
                .frame(width: 26, height: 8)
        }
        .padding(3)
        .frame(maxWidth: .infinity, alignment: .center)
        .environment(\.animationsOff, true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            card
                .frame(width: 72, height: 26, alignment: .center)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color(white: dark ? 0.16 : 0.96))
                )
            LinearGradient(gradient: Gradient(colors: [Color(white: dark ? 0.3 : 0.8), Color(white: dark ? 0.2 : 0.9)]),
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 18, alignment: .topLeading)
                .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
        }
        .padding(1)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color(white: dark ? 0.1 : 1).opacity(0.001))
    }

    /// The window shape with rounded top corners, for masking.
    var preview: some View {
        mask {
            GeometryReader { proxy in
                Path { path in
                    path.addRoundedRect(in: proxy.frame(in: .local),
                                        cornerSize: CGSize(width: 10, height: 10),
                                        style: .continuous,
                                        transform: CGAffineTransform.identity)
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
                    "Once a day, File Florist asks fileflorist.com whether there's a newer version. Nothing else is sent.")
        }
        .onChange(of: __on) { _, on in
            model.setAutoUpdates(on)
        }
    }
}

// MARK: - The other panes (first pass: the strings each owns)

/// The naming pane -- the preview and the naming switches.
/// Evidence (closures of `Tidy.(NamingPane in _91AA5A13…)`; every binding here
/// is `Bindable(model).settings.<field>` -- keypath descriptors rooted at
/// `TidyCore.TidySettings` 0x100611138/0x100611158/0x1006111a8, Bool-valued,
/// with 0x100610fa0 `\AppModel.settings`): body closure 0x10027542c =
/// `TupleView<(Section<EmptyView, TupleView<(NamePreview, Toggle<(Text,
/// Text)>>>, EmptyView>, disabled(Bool), disabled(Bool))>`: Section 1 =
/// `NamePreview(example: (before:…, after:…), renaming: …)` + the "Use Apple
/// Intelligence" toggle (0x100275a00, kp 0x1006111a8); two further Sections
/// each `.disabled(…)` -- Section 2 (0x10027607c): Toggle("File Florist names
/// each file from what's inside it. Turn this off and File Florist only sorts
/// files into folders; every name stays as it is.") [renameFiles] and
/// Toggle("Only rename files with unclear names", "Leaves names like “Lease
/// agreement 2026” alone and renames ones like “IMG_2834” or “document (3)”.")
/// [onlyUnclearNames]; Section 3 (0x100276afc): Picker("Date", selection:
/// settings.dateStyle) { "No date"; "Day (2026-10-14)"; … } (tags 0x1002777d4:
/// DateStyle), Picker { "First"; "Last" } (tags 0x100277bbc: DatePosition),
/// Picker { "Spaces"; "Dashes"; … } (tags 0x100277e80: Separator), and
/// Toggle("Add the total to invoices and receipts") [includeAmount].  The
/// toggle's second text (0x10027676c) follows `model.aiStatus` (kp
/// 0x100611180): "Apple Intelligence is naming your files on this Mac." /
/// "Turn on Apple Intelligence in System Settings for smarter names. Until
/// then File Florist uses basic rules." (with Image(systemName:
/// "exclamationmark.triangle.fill")) / "Apple Intelligence hasn’t finished
/// downloading its model on this Mac. Until it does, File Florist names files
/// with basic rules." / "This Mac can’t run Apple Intelligence, so File
/// Florist names files with basic rules." / "Apple Intelligence isn’t
/// available right now, so File Florist uses basic rules."  The exact
/// per-status branch, the picker labels beyond "Date", and the two
/// `.disabled` conditions are OPEN.
private struct NamingPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        SettingsForm {
            Section {
                NamePreview(example: (before: "IMG_2834.jpg", after: "Lease agreement 2026.pdf"), renaming: model.settings.useAppleIntelligence)
                Toggle(isOn: Bindable(model).settings.useAppleIntelligence) {
                    Text("Use Apple Intelligence")
                    intelligenceStatus
                }
            }
            Section {
                Toggle(isOn: Bindable(model).settings.renameFiles) {
                    Text("Names each file")
                    Text("File Florist names each file from what's inside it. Turn this off and File Florist only sorts files into folders; every name stays as it is.")
                }
                Toggle(isOn: Bindable(model).settings.onlyUnclearNames) {
                    Text("Only rename files with unclear names")
                    Text("Leaves names like “Lease agreement 2026” alone and renames ones like “IMG_2834” or “document (3)”.")
                }
            }
            .disabled(!model.settings.useAppleIntelligence)
            Section {
                Picker("Date", selection: Bindable(model).settings.dateStyle) {
                    Text("No date").tag(TidySettings.DateStyle.none)
                    Text("Day (2026-10-14)").tag(TidySettings.DateStyle.day)
                    Text("Month (2026-10)").tag(TidySettings.DateStyle.month)
                }
                Picker("Where", selection: Bindable(model).settings.datePosition) {
                    Text("First").tag(TidySettings.DatePosition.start)
                    Text("Last").tag(TidySettings.DatePosition.end)
                }
                Picker("Separator", selection: Bindable(model).settings.separator) {
                    Text("Spaces").tag(TidySettings.Separator.space)
                    Text("Dashes").tag(TidySettings.Separator.dash)
                    Text("Underscores").tag(TidySettings.Separator.underscore)
                }
                Toggle(isOn: Bindable(model).settings.includeAmount) {
                    Text("Add the total to invoices and receipts")
                }
            }
            .disabled(!model.settings.useAppleIntelligence)
        }
    }

    @ViewBuilder
    private var intelligenceStatus: some View {
        switch model.aiStatus {
        case .ready:
            Text("Apple Intelligence is naming your files on this Mac.")
        case .notEnabled:
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                Text("Turn on Apple Intelligence in System Settings for smarter names. Until then File Florist uses basic rules.")
            }
        case .preparing:
            Text("Apple Intelligence hasn’t finished downloading its model on this Mac. Until it does, File Florist names files with basic rules.")
        case .notSupported:
            Text("This Mac can’t run Apple Intelligence, so File Florist names files with basic rules.")
        case .unavailable:
            Text("Apple Intelligence isn’t available right now, so File Florist uses basic rules.")
        }
    }
}

/// The little preview card over the naming switches: the old name struck
/// through, the new one beside a Bloom.
/// Evidence (`Tidy.(NamePreview in _91AA5A13…)`; fields `example: (before:
/// String, after: String)`, `renaming: Bool`; body 0x100278264 =
/// `TupleView<(Text, Text, animation<A>(_: Animation?, value: A1))>`:
/// `Text("PREVIEW").font(.custom(…, fixedSize: 9.5)).tracking(…)…` (small
/// string), `Text(example.before).font(.system(size: 12 …)).strikethrough(_:
/// true, color: ….opacity(…))`, and `HStack(alignment: .center) { Bloom(size:
/// 7, open: renaming); Text(example.after).font(.system(size: 14, weight:
/// .semibold)).foregroundStyle(…).contentTransition(.numericText(countsDown:
/// …)).truncationMode(.tail) }.animation(animationsOff ? nil : …, value:
/// renaming)` (closure 0x100278938 reads `\.animationsOff`, kp 0x1006114d8;
/// "Name kept, sorted into Finance" is the sample after-name).  The custom
/// font name, tracking value and the animation are OPEN.
private struct NamePreview: View {
    let example: (before: String, after: String)
    let renaming: Bool
    @Environment(\.animationsOff) private var animationsOff

    var body: some View {
        Text("PREVIEW")
            .font(.custom("HiraginoSans-W6", fixedSize: 9.5))
            .tracking(1)
            .foregroundStyle(Studio.muted)
        Text(example.before)
            .font(.system(size: 12))
            .strikethrough(true, color: Studio.muted.opacity(0.6))
            .foregroundStyle(Studio.muted)
        HStack(alignment: .center) {
            Bloom(size: 7, open: renaming)
            Text(example.after)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Studio.accentText)
                .contentTransition(.numericText(countsDown: false))
                .truncationMode(.tail)
        }
        .animation(animationsOff ? nil : Studio.snap, value: renaming)
    }
}

/// The sorting pane -- what File Florist does to a file.
/// Evidence (body closure 0x100279008: `TupleView<(Section<EmptyView,
/// TupleView<(Toggle<(Text, Text)>, disabled(Bool) ×5, Toggle<(Text, Text)>>,
/// EmptyView>, Section<Text, TupleView<(FinderBadgesRow, Toggle<(Text, Text)>,
/// Toggle<(Text, Text)>>>, EmptyView>, Section<EmptyView, TupleView<(Toggle<(Text,
/// Text)>, disabled(Bool)>, EmptyView>)>`; labels 0x10027a580…0x10027b4d8):
/// Section 1: Toggle("Sort files into folders", "Finance, Documents,
/// Screenshots, Images, Video, Installers, Archives and more, made inside the
/// folder being sorted when they're needed.") then, each `.disabled(…)`:
/// Toggle("Sort photos and videos by what they show", "Images/Food & drinks,
/// Images/Travel & places, Video/Selfies & people and more, worked out on this
/// Mac."), Toggle("Gather occasions", "Photos and videos from one occasion (a
/// wedding, a birthday, a concert, Diwali, a trip) go together into Events,
/// named for it. Only with clear signs, like a cake with candles or a bride;
/// never from file dates."), Toggle("Name occasions from Calendar and
/// Contacts", "Names photos after the day, like “Sam & Aisha’s wedding” or a
/// birthday. Read on this Mac while sorting, never kept."), Toggle("Give each
/// occasion a cover", "Its best photo becomes the folder's icon in Finder, and
/// a note says when it was: “4 photos · Wed 14 Oct, 6:12 – 8:45 pm”."),
/// Toggle("Gather duplicates", "Copies of the same file go into a Duplicates
/// folder. The oldest stays where it is, and nothing is deleted."), then
/// Toggle("Offer to import from camera cards", "When a card or camera with a
/// DCIM folder is plugged in, its new photos and videos can be copied to
/// \(model.importFolder…) and sorted. The card is never changed.") (kp
/// 0x1006118d8 `offersCameraImport`, 0x100611908 `importFolder: URL?`).
/// Section 2 "In Finder" (small string at 0x10027928c): FinderBadgesRow(),
/// Toggle("Tag files with their folder", "A “Finance” or “Screenshots” tag on
/// each file File Florist sorts, so Finder's sidebar can gather them."),
/// Toggle("Make files findable by what they are", "Each file's one-line summary
/// goes where Spotlight searches, so “Uber receipt” finds it. Your own
/// comments are never replaced, and Undo takes both off.").
/// Section 3 (0x10027c514): Toggle("Sort new files by themselves", "New files
/// are named and sorted without you, even with the window closed. Files
/// already there wait for you. Every change is in History and can be undone.")
/// and Picker("When", selection: settings.timing) { Text("As soon as they
/// arrive").tag(.arrival); Text("Every evening at six").tag(.evening); … }
/// (0x10027cdb0, three tags) `.disabled(…)` (0x100610ff8 `\AppModel.settings`).
/// Which settings bool each of the five `.disabled` toggles reads and the
/// conditions are OPEN (the descriptors 0x1006111xx are TidySettings-rooted).
private struct SortingPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        SettingsForm {
            Section {
                Toggle(isOn: Bindable(model).settings.sortIntoFolders) {
                    Text("Sort files into folders")
                    Text("Finance, Documents, Screenshots, Images, Video, Installers, Archives and more, made inside the folder being sorted when they're needed.")
                }
                Toggle(isOn: Bindable(model).settings.sortByTheme) {
                    Text("Sort photos and videos by what they show")
                    Text("Images/Food & drinks, Images/Travel & places, Video/Selfies & people and more, worked out on this Mac.")
                }
                .disabled(!model.settings.sortIntoFolders)
                Toggle(isOn: Bindable(model).settings.gathersEvents) {
                    Text("Gather occasions")
                    Text("Photos and videos from one occasion (a wedding, a birthday, a concert, Diwali, a trip) go together into Events, named for it. Only with clear signs, like a cake with candles or a bride; never from file dates.")
                }
                .disabled(!model.settings.sortIntoFolders)
                Toggle(isOn: Bindable(model).settings.namesFromCalendar) {
                    Text("Name occasions from Calendar and Contacts")
                    Text("“Sam & Aisha’s wedding” when it’s on your calendar then; “Riya’s birthday” when it is Riya’s birthday in Contacts. Read on this Mac, only while sorting, never kept.")
                }
                .disabled(!model.settings.gathersEvents)
                Toggle(isOn: Bindable(model).settings.coversEvents) {
                    Text("Give each occasion a cover")
                    Text("Its best photo becomes the folder's icon in Finder, and a note says when it was: “4 photos · Wed 14 Oct, 6:12 – 8:45 pm”.")
                }
                .disabled(!model.settings.gathersEvents)
                Toggle(isOn: Bindable(model).settings.gatherDuplicates) {
                    Text("Gather duplicates")
                    Text("Copies of the same file go into a Duplicates folder. The oldest stays where it is, and nothing is deleted.")
                }
                .disabled(!model.settings.sortIntoFolders)
                Toggle(isOn: Bindable(model).offersCameraImport) {
                    Text("Offer to import from camera cards")
                    Text("When a card or camera with a DCIM folder is plugged in, its new photos and videos can be copied to \(model.importFolder?.appendingPathComponent("File Florist Imports").path ?? "~/Pictures/File Florist Imports") and sorted. The card is never changed.")
                }
            }
            Section {
                FinderBadgesRow()
                Toggle(isOn: Bindable(model).settings.tagsFiles) {
                    Text("Tag files with their folder")
                    Text("A “Finance” or “Screenshots” tag on each file File Florist sorts, so Finder's sidebar can gather them.")
                }
                Toggle(isOn: Bindable(model).settings.notesForSpotlight) {
                    Text("Make files findable by what they are")
                    Text("Each file's one-line summary goes where Spotlight searches, so “Uber receipt” finds it. Your own comments are never replaced, and Undo takes both off.")
                }
            } header: {
                Text("In Finder")
            }
            Section {
                Toggle(isOn: Bindable(model).settings.automatic) {
                    Text("Sort new files by themselves")
                    Text("New files are named and sorted without you, even with the window closed. Files already there wait for you. Every change is in History and can be undone.")
                }
                Picker("When", selection: Bindable(model).settings.timing) {
                    Text("As soon as they arrive").tag(TidySettings.Timing.arrival)
                    Text("Hourly").tag(TidySettings.Timing.hourly)
                    Text("Every evening at six").tag(TidySettings.Timing.evening)
                }
                .disabled(!model.settings.automatic)
            }
        }
    }
}

/// The Finder extension row of the sorting pane.
/// Evidence (`Tidy.(FinderBadgesRow in _91AA5A13…)`; field `_enabled`;
/// initial value closure 0x100294efc = `FIFinderSyncController.
/// isExtensionEnabled`; body 0x100294f98 = `HStack { VStack { Text("Smart
/// Rename and blossoms in Finder"); Text(enabled ? "On. Right-click any file
/// in Finder for “Smart Rename with File Florist”, and sorted files wear a
/// small gold plum blossom." : "“Smart Rename with File Florist” in Finder’s
/// right-click menu, and a small gold plum blossom on sorted files. Turn on
/// “File Florist” under Finder extensions.") }; Spacer(); Button("Manage…") {
/// FIFinderSyncController.showExtensionManagementInterface() } }.onReceive(
/// NotificationCenter…publisher) { _ in enabled = FIFinderSyncController.
/// isExtensionEnabled }` (closures 0x1002951a4/0x10029547c/0x10029583c/
/// 0x1002958c8; the observed notification name is OPEN).
private struct FinderBadgesRow: View {
    @State private var enabled = FIFinderSyncController.isExtensionEnabled

    var body: some View {
        HStack {
            VStack {
                Text("Smart Rename and blossoms in Finder")
                Text(enabled
                     ? "On. Right-click any file in Finder for “Smart Rename with File Florist”, and sorted files wear a small gold plum blossom."
                     : "“Smart Rename with File Florist” in Finder’s right-click menu, and a small gold plum blossom on sorted files. Turn on “File Florist” under Finder extensions.")
            }
            Spacer()
            Button("Manage…") {
                FIFinderSyncController.showExtensionManagementInterface()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            enabled = FIFinderSyncController.isExtensionEnabled
        }
    }
}

/// The folders pane -- extra places and the folders File Florist makes.
/// Evidence (body closure 0x10027d324: `TupleView<(Section<Text, ForEach<
/// [AppModel.ExtraPlace], String, Toggle<(Text, Text)>>, EmptyView>?, Section<
/// Text, ForEach<[String], String, FolderRow>, Text>)>`): Section 1 (an
/// Optional -- `if !model.extraPlaces.isEmpty`) "More places to watch": ForEach
/// (model.extraPlaces) { place in Toggle(isOn: Binding(get: model.folders.
/// contains(place.url) [kp 0x100611a98], set: …)) { Text(place.title); Text(
/// place.detail) } } (closures 0x10027d9a0/0x10027dc04/0x10027dde0/0x10027deb8);
/// Section 2 "Folders File Florist makes": ForEach(model.settings.folderNames.
/// keys.sorted()) { name in FolderRow(folder: name) } footer: Text("Give a
/// folder your own name, or turn it off to leave those files where they are
/// (they're still renamed). Folders already made keep their old name; new
/// files go to the new one.").
private struct FoldersPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        SettingsForm {
            if !AppModel.extraPlaces.isEmpty {
                Section {
                    ForEach(AppModel.extraPlaces) { place in
                        Toggle(isOn: Binding(get: { model.folders.contains(place.url) },
                                             set: { on in
                                                 if on {
                                                     if !model.folders.contains(place.url) { model.folders.append(place.url) }
                                                 } else {
                                                     model.folders.removeAll { $0 == place.url }
                                                 }
                                             })) {
                            Text(place.title)
                            Text(place.detail)
                        }
                    }
                } header: {
                    Text("More places to watch")
                }
            }
            Section {
                ForEach(model.settings.folderNames.keys.sorted(), id: \.self) { name in
                    FolderRow(folder: name)
                }
            } header: {
                Text("Folders File Florist makes")
            } footer: {
                Text("Give a folder your own name, or turn it off to leave those files where they are (they're still renamed). Folders already made keep their old name; new files go to the new one.")
            }
        }
    }
}

/// One folder of the "Folders File Florist makes" list.
/// Evidence (`Tidy.(FolderRow in _91AA5A13…)`; fields `folder: String`,
/// `_model`, `_draft: String`, `_editing: FocusState<Bool>`): body 0x10027e394 =
/// `HStack { Image(systemName: symbol).frame(width: 20, alignment: .center);
/// Text(folder)…; Spacer(); TextField(…, text: $draft).textFieldStyle(
/// .roundedBorder).onSubmit { save() }.disabled(…).labelsHidden(); Button(…)
/// { save() }.disabled(…) }` (closure 0x10027e664; closures #2 0x10028000c
/// sets the draft from `model.settings.folderNames[folder]`, #3 0x10028018c
/// `if editing { save() }`); `symbol` 0x10027f5a4 = `FileCategory.allCases.
/// first { $0.folderName == folder }?.symbol ?? "folder"` (extension symbol
/// getter in Tidy, "dollarsign.circle.fill" for Finance); `save()` 0x10027f7c4
/// = `let clean = NameBuilder.sanitize(draft); model.settings.folderNames[
/// folder] = clean.isEmpty ? nil : clean` through the inlined settings didSet.
/// The text field prompt and button label are OPEN.
private struct FolderRow: View {
    let folder: String
    @Environment(AppModel.self) private var model
    @State private var draft = ""
    @FocusState private var editing: Bool

    private var symbol: String {
        FileCategory.allCases.first { $0.folderName == folder }?.symbol ?? "folder"
    }

    var body: some View {
        HStack {
            Image(systemName: symbol)
                .frame(width: 20, alignment: .center)
            Text(folder)
                .foregroundStyle(.primary)
            Spacer()
            TextField("Name", text: $draft)
                .textFieldStyle(.roundedBorder)
                .onSubmit(of: .text) { save() }
                .disabled(false)
                .labelsHidden()
            Button("Save") {
                save()
            }
            .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .onAppear {
            draft = model.settings.folderNames[folder] ?? ""
        }
    }

    private func save() {
        let clean = NameBuilder.sanitize(draft)
        model.settings.folderNames[folder] = clean.isEmpty ? nil : clean
        editing = false
    }
}

/// The search pane -- how File Florist searches, what it can hear, and the
/// index.  Evidence (body closure 0x10028e904: `TupleView<(Section<EmptyView,
/// pickerStyle<…>, Text>, HearingSection, Section<EmptyView, TupleView<(Toggle<
/// (Text, Text)>, HStack<TupleView<(Text, Spacer, disabled(Bool))>>>, EmptyView>)>`
/// inside SettingsForm):
///   Section { Picker("How File Florist searches", selection: Bindable(model).
///   searchStyle [kp 0x1006116c8]) { Text("Smart").tag(SearchStyle.smart);
///   Text("Like Finder").tag(SearchStyle.classic) }.pickerStyle(.segmented)
///   (0x10028ef54, tag closure 0x10028f2c8) } footer: { Text("Either way,
///   “Search in Finder” on the results page runs the same search in Finder.") }
///   -- the picker label (0x10028f59c) is `Text("How File Florist searches");
///   Text(model.searchStyle == .smart ? "Understands what you ask: “selfies
///   from March” is photos of people, dated March. Only files that really match
///   are shown, each with why." : "Like Finder's search: every word in a file's
///   name, or in the text Spotlight knows. Nothing more clever.")`;
///   HearingSection();
///   Section { Toggle(isOn: Bindable(model).searchReadsInsides [kp
///   0x100611610]) { Text("Look inside pictures and documents"); Text("What
///   each photo shows, the faces in it, and the words in pictures and PDFs,
///   read on this Mac and kept in a small index there. Off, search knows names
///   and what Spotlight has.") }; HStack { Text(status); Spacer(); Button("Read
///   Everything Again") { … } }.disabled(model.indexing != nil) } (0x10028fa84,
///   0x100290050: kp 0x100611650 `indexing: (done: Int, total: Int)?`).
/// `status` (0x100290488): `if let indexing = model.indexing { "Reading
/// \(indexing.done) of \(indexing.total) files…" } … "\(model.indexedFiles)
/// files in the index."` with "The index fills in while File Florist is
/// open." when nothing is indexed.  The action (0x100290750) reads
/// `model.searchIndex` and spawns a Task (the awaited call is OPEN; the
/// index's own entry point is `SearchIndex.update(folders:insides:progress:)`).
private struct SearchPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        SettingsForm {
            Section {
                Picker(selection: Bindable(model).searchStyle) {
                    Text("Smart").tag(SearchStyle.smart)
                    Text("Like Finder").tag(SearchStyle.classic)
                } label: {
                    Text("How File Florist searches")
                    Text(model.searchStyle == .smart
                         ? "Understands what you ask: “selfies from March” is photos of people, dated March. Only files that really match are shown, each with why."
                         : "Like Finder's search: every word in a file's name, or in the text Spotlight knows. Nothing more clever.")
                }
                .pickerStyle(.segmented)
            } footer: {
                Text("Either way, “Search in Finder” on the results page runs the same search in Finder.")
            }
            HearingSection()
            Section {
                Toggle(isOn: Bindable(model).searchReadsInsides) {
                    Text("Look inside pictures and documents")
                    Text("What each photo shows, the faces in it, and the words in pictures and PDFs, read on this Mac and kept in a small index there. Off, search knows names and what Spotlight has.")
                }
                HStack {
                    Text(status)
                    Spacer()
                    Button("Read Everything Again") {
                        Task {
                            await model.searchIndex.update(folders: model.folders, insides: model.searchReadsInsides) { done, total in
                                Task { @MainActor in
                                    model.indexing = (done, total)
                                }
                            }
                        }
                    }
                    .disabled(model.indexing != nil)
                }
            }
        }
    }

    private var status: String {
        if let indexing = model.indexing {
            return "Reading \(indexing.done) of \(indexing.total) files…"
        }
        if model.indexedFiles == 0 {
            return "The index fills in while File Florist is open."
        }
        return "\(model.indexedFiles) files in the index."
    }
}

/// The languages section of the search pane.
/// Evidence (`Tidy.(HearingSection in _91AA5A13…)`; fields `_languages`,
/// `_fetching: [String: Double]`, `_problem: String?`, `_showsAll: Bool`; body
/// 0x10028c254: `Section { ForEach(shown) { language in HStack {
/// Text(language.name); Spacer(); if language.installed { Label("On this Mac",
/// systemImage: "checkmark.circle.fill").labelStyle(.titleAndIcon).foreground
/// Style(.secondary).frame(width: 90, alignment: .center) } else if let progress
/// = fetching[language.id] { ProgressView(value: progress, total: 1).frame(…) }
/// else { Button("Download") { fetch(language) } } } }; if !showsAll { Button("More
/// Languages…") { withAnimation(Studio.snap) { showsAll.toggle() } } }; if let
/// problem { Text(problem).font(.callout).foregroundStyle(.secondary) } }
/// header: { Text("What File Florist can hear") } footer: { Text("Images/
/// Food & drinks, Images/Travel & places, Video/Selfies & people and more,
/// worked out on this Mac.") }.task { languages = await SpeechLanguages.all() }`
/// (row 0x10028d154, section 0x10028c764, button 0x10028dc30/0x10028dd10,
/// footer 0x10028dde0, task 0x10028df88).  `shown` (0x10028cda4): `if
/// showsAll { languages } else { languages.filter { $0.installed ||
/// fetching[$0.locale.identifier] != nil } }`.  `fetch` (0x10028d8a0):
/// `Task { fetching[language.id] = 0; do { try await SpeechLanguages.
/// download(language.locale) { progress in Task { @MainActor in fetching[
/// language.id] = progress } }; languages = await SpeechLanguages.all() }
/// catch { problem = error.localizedDescription }; fetching[language.id] = nil }`
/// (closures 0x10028e0c0/0x10028e538/0x10028e7c8, resumes (2)-(5)).
private struct HearingSection: View {
    @State private var languages: [SpeechLanguages.Language] = []
    @State private var fetching: [String: Double] = [:]
    @State private var problem: String?
    @State private var showsAll = false

    private var shown: [SpeechLanguages.Language] {
        if showsAll {
            return languages
        }
        return languages.filter { $0.installed || fetching[$0.locale.identifier] != nil }
    }

    var body: some View {
        Section {
            ForEach(shown, id: \.id) { language in
                HStack {
                    Text(language.name)
                    Spacer()
                    if language.installed {
                        Label("On this Mac", systemImage: "checkmark.circle.fill")
                            .labelStyle(.titleAndIcon)
                            .foregroundStyle(.secondary)
                            .frame(width: 90, alignment: .center)
                    } else if let progress = fetching[language.id] {
                        ProgressView(value: progress, total: 1)
                            .frame(width: 90, alignment: .center)
                    } else {
                        Button("Download") {
                            fetch(language)
                        }
                    }
                }
            }
            if !showsAll {
                Button("More Languages…") {
                    withAnimation(Studio.snap) {
                        showsAll.toggle()
                    }
                }
            }
            if let problem {
                Text(problem)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("What File Florist can hear")
        } footer: {
            Text("For naming and finding videos and recordings by what's said in them. A language comes from Apple when you ask for it, then works on this Mac with nothing sent anywhere.")
        }
        .task {
            languages = await SpeechLanguages.all()
        }
    }

    private func fetch(_ language: SpeechLanguages.Language) {
        Task {
            fetching[language.id] = 0
            do {
                try await SpeechLanguages.download(language.locale) { progress in
                    Task { @MainActor in
                        fetching[language.id] = progress
                    }
                }
                languages = await SpeechLanguages.all()
            } catch {
                problem = error.localizedDescription
            }
            fetching[language.id] = nil
        }
    }
}

/// The browser pane -- whether File Florist answers "Show in Finder".
/// Evidence (closures of `Tidy.(BrowserPane in _91AA5A13…)`, 0x10028a34c):
/// `SettingsForm { Section { HStack(alignment: .center, spacing: 12) {
/// Image(systemName: answering ? "checkmark.seal.fill" : "macwindow").font(
/// .system(size: 22 * Studio.textScale, design: nil)).foregroundStyle(Studio.
/// accentText); VStack(alignment: .leading, spacing: 3) { Text(answering ?
/// "File Florist opens “Show in Finder”" : "Finder opens “Show in Finder”")
/// .font(.headline); Text(answering ? "When an app shows you a file, it opens
/// in File Florist's browser." : "You can have File Florist's browser open
/// instead, from any app.").foregroundStyle(.secondary) } } } footer: {
/// Text("Finder still looks after the Desktop, the Trash, and Open and Save
/// windows; no app can take those over.") } (the literal strings are the
/// shared-string tails at 0x1006cc810 / 0x1006cc8d0, counts 33 and 39);
/// Section { CommandRow("Use File Florist", "defaults write -g NSFileViewer
/// -string <bundle id>"); CommandRow("Go back to Finder", "defaults delete
/// -g NSFileViewer") } header: { Text("How to switch") } footer: { Text("This
/// is a system setting, so it's yours to change: paste a line into Terminal and
/// press Return, then log out and back in (or restart the apps you use).") }
/// }.onReceive(Timer.publish(every: 2, tolerance: nil, on: .main,
/// in: .common).autoconnect()) { _ in answering = FileViewer.isFileFlorist }`
/// (body 0x10028a0d4: NSTimer.publish(every: 2.0 …, RunLoop.main, .common),
/// Combine.autoconnect, SubscriptionView; closure #2 0x10028b494 → 0x1000b6610
/// FileViewer.isFileFlorist.getter → LazyState<Bool>.setter).  The first
/// CommandRow's command is interpolated: "defaults write -g NSFileViewer
/// -string " + FileViewer.identifier (closure #3 0x10028b040; FileViewer lives
/// in Browser.swift).
private struct BrowserPane: View {
    @State private var answering = false

    var body: some View {
        SettingsForm {
            Section {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: answering ? "checkmark.seal.fill" : "macwindow")
                        .font(.system(size: 22 * Studio.textScale))
                        .foregroundStyle(Studio.accentText)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(answering ? "File Florist opens “Show in Finder”" : "Finder opens “Show in Finder”")
                            .font(.headline)
                        Text(answering ? "When an app shows you a file, it opens in File Florist's browser." : "You can have File Florist's browser open instead, from any app.")
                            .foregroundStyle(.secondary)
                    }
                }
            } footer: {
                Text("Finder still looks after the Desktop, the Trash, and Open and Save windows; no app can take those over.")
            }
            Section {
                CommandRow("Use File Florist", "defaults write -g NSFileViewer -string \(FileViewer.identifier)")
                CommandRow("Go back to Finder", "defaults delete -g NSFileViewer")
            } header: {
                Text("How to switch")
            } footer: {
                Text("This is a system setting, so it's yours to change: paste a line into Terminal and press Return, then log out and back in (or restart the apps you use). File Florist never changes it for you.")
            }
        }
        .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in
            answering = FileViewer.isFileFlorist
        }
    }
}

/// One Terminal line with a Copy button.
/// Evidence (`Tidy.(CommandRow in _91AA5A13…)`; fields title, command, and the
/// `@State copied` LazyState<Bool> 0x10028b558): body 0x10028b560 =
/// `HStack(alignment: .center) { Text(title); HStack { Text(command).font(
/// .system(size: 11.5 * Studio.textScale, weight: nil, design: .monospaced))
/// .textSelection(.enabled).padding(.horizontal, 8).padding(.vertical, 5)
/// .frame(maxWidth: .infinity, alignment: .leading).background(
/// RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.05)));
/// Button(copied ? "Copied" : "Copy") { … } } }` (inner closure 0x10028b7b0:
/// Text.init(_ content: S), Font.system(size:weight:design:), Enabled
/// TextSelectability, EdgeInsets(all: 8) [.horizontal] and (all: 5)
/// [.vertical], _FlexFrameLayout(maxWidth .infinity, alignment .leading),
/// RoundedRectangle + RoundedCornerStyle, Color.primary.opacity(0.05)).
/// Action 0x10028bf98: `NSPasteboard.general.clearContents();
/// NSPasteboard.general.setString(command, forType: .string); copied = true`.
private struct CommandRow: View {
    let title: String
    let command: String
    @State private var copied = false

    init(_ title: String, _ command: String) {
        self.title = title
        self.command = command
    }

    var body: some View {
        HStack(alignment: .center) {
            Text(title)
            HStack {
                Text(command)
                    .font(.system(size: 11.5 * Studio.textScale, design: .monospaced))
                    .textSelection(.enabled)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.primary.opacity(0.05))
                    )
                Button(copied ? "Copied" : "Copy") {
                    NSPasteboard.general.clearContents()
                    _ = NSPasteboard.general.setString(command, forType: .string)
                    copied = true
                }
            }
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
                    Text("Off, it says only how many files and which folder, for when someone can see your screen. File Florist also asks macOS to leave it out of screen recordings and shares, though some recording apps don't listen.")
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

/// The Licence & About tab's About pane.
/// Evidence (`Tidy.(AboutPane in _91AA5A13…)`; `version.getter` specialization
/// reads the bundle's short version): body 0x100293824 / closure 0x1002939d4 =
/// `VStack(spacing: …) { Bloom(size: 16, open: …).padding(.top, 8); VStack {
/// Text("File Florist").font(.custom(…)); Text("Version \(version)").font(
/// .callout?).foregroundStyle(.secondary); HStack { Link("Email Support",
/// destination: URL(string: "mailto:pranavpawar2442@gmail.com?subject=File%20
/// Florist")!); Link("fileflorist.com", destination: …) }.padding(.bottom, 10) };
/// Text("Your files are read on this Mac and never uploaded, and Apple
/// Intelligence runs on-device. File Florist never deletes a file, and every
/// change can be undone.").font(.callout).foregroundStyle(.secondary).frame(
/// maxWidth: …, alignment: .center) }.padding(…)` (closures 0x10029439c /
/// 0x100294b2c; constants 30 / 93 / 18 / 4 / 10 / 16 / 2 / 8 / 11).  The
/// exact fonts and paddings are OPEN.
private struct AboutPane: View {
    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    var body: some View {
        VStack(spacing: 30) {
            Bloom(size: 16, open: true)
                .padding(.top, 8)
            VStack(spacing: 11) {
                Text("File Florist")
                    .font(.custom("HiraMinProN-W3", fixedSize: 30))
                    .tracking(2)
                Text("Every file in its place.")
                    .font(.custom("HiraMinProN-W3", fixedSize: 16))
                Text("Version \(version)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                HStack {
                    Link("Email Support", destination: URL(string: "mailto:pranavpawar2442@gmail.com?subject=File%20Florist")!)
                    Link("fileflorist.com", destination: URL(string: "https://fileflorist.com")!)
                }
                .padding(.bottom, 10)
            }
            Text("Your files are read on this Mac and never uploaded, and Apple Intelligence runs on-device. File Florist never deletes a file, and every change can be undone.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 320, alignment: .center)
                .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.top, 18)
    }
}

/// The Licence & About tab's Privacy pane.
/// Evidence (`Tidy.(PrivacyPane in _91AA5A13…)`; body 0x10029842c reads
/// `model.history` (kp 0x1006113a8: counts of entries whose names / parents
/// changed, through URL.lastPathComponent / deletingLastPathComponent) and is
/// `SettingsForm { … }` (GroupedFormStyle); content closure 0x100298db4 =
/// `TupleView<(Section<EmptyView, padding(Edge.Set, CGFloat?), EmptyView>,
/// Section<Text, TupleView<(row(String, String, String) ×4)>, EmptyView>,
/// Section<EmptyView, HStack<TupleView<(VStack<TupleView<(Text, fixedSize(horizontal:
/// Bool, vertical: Bool))>>, Spacer, Button<Text>)>>, Text>)>`:
///   Section 1: `HStack(alignment: .firstTextBaseline, spacing: 6) {
///   figure(<renamed>, "renamed"); figure(<moved>, "moved"); figure(0, "sent
///   anywhere") }.padding(…)` (small strings 0x100298db4);
///   Section 2 "What happens where": `row("doc.text.magnifyingglass", "Read
///   here", "Text, pictures and sound are read by Apple's frameworks on this
///   Mac.")`, `row("sparkles", "Named here", "Apple Intelligence runs on this
///   Mac. No file, name or word is sent to a server.")`, `row("wifi.slate",
///   "Files go nowhere", "Your files, their names and what's in them never
///   leave this Mac. File Florist goes online only to look for updates (if
///   you let it) and to check a licence key.")`, `row("arrow.uturn.backward",
///   "Never deleted", "Every change can be undone; Clean Up only moves to Old
///   files or the Trash.")` (0x100299bcc; `row` 0x10029b538 = `HStack {
/// Image(systemName:).font(.system(size: 14 …)).frame(width: 22, alignment:
/// .center); VStack(alignment: .leading) { Text(title); Text(detail).
/// fixedSize(horizontal: false, vertical: true) } }`, fonts HiraginoSans-W5);
///   Section 3: `HStack(alignment: .leading, spacing: 3) { VStack { Text("What
///   File Florist keeps"); Text("History, the search index, what it learned
///   from you, and readings, so files aren't read twice.").fixedSize(…) };
///   Spacer(); Button("Show in Finder") { NSWorkspace.shared.
///   activateFileViewerSelecting([profile.searchIndex.
///   deletingLastPathComponent()]) } }` (0x10029a550, action 0x10029acd4) and
///   footer Text("Forget what was learned under Sorting › Your Rules. Remove a
///   folder and File Florist stops reading it.") (0x10029aefc); "changes, all on
///   this Mac" is the cstring at 0x1006cc9d0 referenced by this closure.
/// `figure(_ count: Int, _ label: String)` 0x10029b0a4 = `VStack { Text("\(count)");
/// Text(label).font(.custom("HiraMinProN-W3"…)) }`.
private struct PrivacyPane: View {
    @Environment(AppModel.self) private var model

    private var renamed: Int {
        model.history.filter { $0.to.lastPathComponent != $0.from.lastPathComponent }.count
    }

    private var moved: Int {
        model.history.filter { $0.to.deletingLastPathComponent() != $0.from.deletingLastPathComponent() }.count
    }

    var body: some View {
        SettingsForm {
            Section {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    figure(renamed, "renamed")
                    figure(moved, "moved")
                    figure(0, "sent anywhere")
                }
                .padding(.top, 4)
            } footer: {
                Text("changes, all on this Mac")
            }
            Section {
                row("doc.text.magnifyingglass", "Read here",
                    "Text, pictures and sound are read by Apple's frameworks on this Mac.")
                row("sparkles", "Named here",
                    "Apple Intelligence runs on this Mac. No file, name or word is sent to a server.")
                row("wifi.slate", "Files go nowhere",
                    "Your files, their names and what's in them never leave this Mac. File Florist goes online only to look for updates (if you let it) and to check a licence key.")
                row("arrow.uturn.backward", "Never deleted",
                    "Every change can be undone; Clean Up only moves to Old files or the Trash.")
            } header: {
                Text("What happens where")
            }
            Section {
                HStack(alignment: .top, spacing: 3) {
                    VStack {
                        Text("What File Florist keeps")
                        Text("History, the search index, what it learned from you, and readings, so files aren't read twice.")
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Button("Show in Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([model.profile.searchIndex.deletingLastPathComponent()])
                    }
                }
            } footer: {
                Text("Forget what was learned under Sorting › Your Rules. Remove a folder and File Florist stops reading it.")
            }
        }
    }

    private func figure(_ count: Int, _ label: String) -> some View {
        VStack {
            Text("\(count)")
            Text(label)
                .font(.custom("HiraMinProN-W3", fixedSize: 14))
        }
    }

    private func row(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .frame(width: 22, alignment: .center)
            VStack(alignment: .leading) {
                Text(title)
                    .font(.custom("HiraginoSans-W5", fixedSize: 12))
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
