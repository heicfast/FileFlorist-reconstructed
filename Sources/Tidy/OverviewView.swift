import SwiftUI
import TidyCore

// Tidy/OverviewView.swift — the shop's front desk.
// Evidence (FF_FILE_MAP): OverviewView, Nudge(+Kind), NudgeRow, Reminders.Problem,
// DetailsCard, MacPermissions(+Answer), PermissionsPage, PermissionRow.
// MacPermissions is a VALUE type (@State in WelcomeView: State<MacPermissions>).

struct OverviewView: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                MixedTitle(before: "Your ", accent: "florist", after: "", size: 26,
                           localizesAccent: true, translated: true)
                if _model.folders.isEmpty {
                    Text("Choose a folder to watch, then drop files anywhere.")
                        .font(.system(size: 12.5, design: .serif))
                        .foregroundStyle(Studio.muted)
                } else {
                    ForEach(_model.folders, id: \.self) { folder in
                        WatchedFolderCard(folder: folder)
                    }
                }
            }
            .padding(28)
            .frame(maxWidth: 720)
        }
    }
}

/// One watched folder's summary.
struct WatchedFolderCard: View {
    @Environment(AppModel.self) private var _model
    let folder: URL

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "folder")
                    .foregroundStyle(Studio.serif)
                Text(folder.lastPathComponent)
                    .font(.custom("HiraginoSans-W6", fixedSize: 14 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Spacer()
                Text(_model.state(for: folder).pending.count, format: .number)
                    .font(.system(size: 11.5, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
            NudgeRow(nudges: _model.nudges(for: folder))
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Studio.card))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
    }
}

/// The little suggestions under a folder.
struct NudgeRow: View {
    let nudges: [Nudge]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(nudges) { nudge in
                HStack(spacing: 8) {
                    Image(systemName: nudge.symbol)
                        .foregroundStyle(Studio.serif)
                    Text(nudge.title)
                        .font(.system(size: 11.5, design: .serif))
                        .foregroundStyle(Studio.muted)
                }
            }
        }
    }
}

/// What the shop knows about the permissions it needs.
/// Evidence: value type with nested Answer (.some = "some folders allowed").
struct MacPermissions: Equatable {
    var folders: Answer = .none
    var notifications: Bool = false
    var calendar: Bool = false

    enum Answer: Equatable {
        case none
        case some
        case all
    }
}

/// The welcome's permissions page.
struct PermissionsPage: View {
    @Binding var access: MacPermissions
    @Environment(AppModel.self) private var _model

    var body: some View {
        VStack(spacing: 18) {
            MixedTitle(before: "A few keys, ", accent: "first", after: "", size: 24,
                       localizesAccent: true, translated: true)
            Text("File Florist needs to see the folders it arranges.")
                .font(.system(size: 12.5, design: .serif))
                .foregroundStyle(Studio.muted)
            VStack(spacing: 10) {
                PermissionRow(icon: "folder",
                              title: "Folders",
                              detail: "Watch the folders you choose.",
                              granted: access.folders != .none) {
                    askFolders { answer in
                        access.folders = answer
                    }
                }
                PermissionRow(icon: "bell",
                              title: "Notifications",
                              detail: "Tell you when a bundle is tied.",
                              granted: access.notifications) {
                    askNotifications { granted in
                        access.notifications = granted
                    }
                }
                PermissionRow(icon: "calendar",
                              title: "Birthdays",
                              detail: "Remember cards for people you know.",
                              granted: access.calendar) {
                    askCalendar { granted in
                        access.calendar = granted
                    }
                }
            }
        }
    }
}

/// One permission's row on the page.
struct PermissionRow: View {
    let icon: String
    let title: String
    let detail: String
    let granted: Bool
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(Studio.serif)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.custom("HiraginoSans-W6", fixedSize: 12.5 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Text(detail)
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(Studio.muted)
            }
            Spacer()
            if granted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Studio.done)
            } else {
                Button("Allow", action: action)
                    .buttonStyle(PillButtonStyle())
            }
        }
        .padding(14)
        .frame(maxWidth: 420)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Studio.card))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
    }
}

struct Nudge: Equatable, Identifiable {
    let id: String
    let kind: Kind
    let symbol: String
    let title: String
    let detail: String
    let action: String
    let urgent: Bool
    init(id: String, kind: Kind, symbol: String, title: String, detail: String, action: String, urgent: Bool) {
        self.id = id
        self.kind = kind
        self.symbol = symbol
        self.title = title
        self.detail = detail
        self.action = action
        self.urgent = urgent
    }

    enum Kind: Equatable {
        case folder
        case reminder
        case suggestion
    }
}
