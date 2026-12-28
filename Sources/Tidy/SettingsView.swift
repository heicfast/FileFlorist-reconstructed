import SwiftUI
import AppKit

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

/// The settings window: a Form of panes, opened at the requested pane.
struct SettingsView: View {
    @Environment(AppModel.self) private var _model
    @State private var pane: Pane = .general

    /// The nine panes, in the binary's case order.
    /// Evidence: Pane.init?(rawValue:) with the cstrings at 0x6cb418+.
    enum Pane: String, CaseIterable, Hashable {
        case general
        case naming
        case sorting
        case folders
        case search
        case browser
        case notifications
        case about
        case privacy
    }

    var body: some View {
        SettingsForm {
            switch pane {
            case .general: GeneralPane()
            case .naming: NamingPane()
            case .sorting: SortingPane()
            case .folders: FoldersPane()
            case .search: SearchPane()
            case .browser: BrowserPane()
            case .notifications: NotificationsPane()
            case .about: AboutPane()
            case .privacy: PrivacyPane()
            }
        }
        .task(id: _model.settingsRequest) {
            if let requested = _model.requestedSettingsPane,
               let target = Pane(rawValue: requested) {
                pane = target
            }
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
    @Environment(AppModel.self) private var _model
    @Environment(\.season) private var _season

    var body: some View {
        Section {
            Text("General")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        // Login: the two-line toggle plus the Login-Items notice row.
        Section {
            Toggle(isOn: Binding(get: { _model.opensAtLogin },
                                 set: { _model.setOpensAtLogin($0) })) {
                setting("Open File Florist at login",
                        "Starts quietly in the menu bar, so new files keep being sorted after a restart.")
            }
            if _model.loginItemNeedsApproval {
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
            Picker("Season", selection: Binding(get: { _model.season },
                                                 set: { _model.season = $0 })) {
                ForEach(Season.allCases, id: \.self) { season in
                    Text(season.pickerTitle).tag(season)
                }
            }
            .pickerStyle(.menu)
            Toggle(isOn: Binding(get: { _model.playsSounds },
                                 set: { _model.playsSounds = $0 })) {
                setting("Sounds",
                        "Two notes rising as a sort starts, a soft note as each file lands (every folder its own), a warm low chord as a folder is sealed.")
            }
            Toggle(isOn: Binding(get: { _model.quietDuringFocus },
                                 set: { _model.quietDuringFocus = $0 })) {
                setting("Quiet during Focus",
                        "While Do Not Disturb or another Focus is on: no pop-ups at the notch and no sounds. Sorting goes on, and the next day's note still arrives.")
            }
        }
        // Updates: the automatic check, the notch notices, the manual button.
        Section {
            UpdatesToggle()
            Toggle(isOn: Binding(get: { _model.islandGlowsUntilSeen },
                                 set: { _model.islandGlowsUntilSeen = $0 })) {
                setting("Show updates at the notch",
                        "Any file in three points, recordings in titled parts, other languages in yours.")
            }
            HStack {
                Text("Version 1.0.0")
                    .foregroundStyle(Studio.muted)
                Spacer()
                Button("Check for Updates…") {
                    _model.checkForUpdates()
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
    @Environment(AppModel.self) private var _model
    @State private var __on = true

    var body: some View {
        Toggle(isOn: $__on) {
            setting("Check for updates automatically",
                    "One payment, no subscription. Every feature, and every update to this version and the next ones.")
        }
        .onChange(of: __on) { _, on in
            _model.setAutoUpdates(on)
        }
    }
}

// MARK: - The other panes (first pass: the strings each owns)

/// The naming pane — how files are named.
/// Strings: 'Naming with Apple Intelligence' / 'Naming by rules' (the
/// statusPill pair), 'No switch? Set your Mac and Siri to the same
/// language, one Apple Intelligence supports.' and the More Languages row.
struct NamingPane: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        Section {
            Text("Naming")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        Section {
            Picker("Names by", selection: Binding(
                get: { _model.settings.useAppleIntelligence },
                set: { _model.settings.useAppleIntelligence = $0 })) {
                Text("Naming with Apple Intelligence").tag(true)
                Text("Naming by rules").tag(false)
            }
            .pickerStyle(.radioGroup)
            if _model.aiStatus == .notSupported {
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
    @Environment(AppModel.self) private var _model

    var body: some View {
        Section {
            Text("Sorting")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        Section {
            Toggle(isOn: Binding(get: { _model.automaticSince != nil },
                                 set: { _model.setAutoSort($0) })) {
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
    @Environment(AppModel.self) private var _model

    var body: some View {
        Section {
            Text("Folders")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        Section {
            ForEach(_model.folders, id: \.self) { folder in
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
    @Environment(AppModel.self) private var _model

    var body: some View {
        Section {
            Text("Notifications")
                .font(.custom("HiraginoSans-W6", fixedSize: 16 * Studio.textScale))
                .padding(.top, 6)
        }
        Section {
            Toggle(isOn: Binding(get: { _model.sendsNotifications },
                                 set: { _model.sendsNotifications = $0 })) {
                setting("Send notifications",
                        "A macOS notification when new files have been sorted in the background. Click it to see them in History.")
            }
            Toggle(isOn: Binding(get: { _model.islandShowsNames },
                                 set: { _model.islandShowsNames = $0 })) {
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
