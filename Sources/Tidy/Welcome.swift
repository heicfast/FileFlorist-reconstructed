import SwiftUI
import TidyCore

// Tidy/Welcome.swift — the first visit: hello, permissions, folders, sorting.
// Evidence: WelcomeView fields (reflection) = @Environment(AppModel) _model,
// @State page: Int, chosen: [URL: Bool], extra: [URL], automatic: Bool,
// loose: [URL: Int], access: MacPermissions. File-mates (discriminator
// 322300D2B320A9128071EE61F9C1CD00): SortChoice, Folder… .
// hello page (prior decode): Bloom + VStack(CapsLabel, MixedTitle) +
// studioCard rows with point icons doc.text.magnifyingglass,
// character.cursor.ibeam, lock, sparkle; MixedTitle "Your files, " +
// "arranged"; footer = Back + page dots + "See It Work First" (play.circle)
// + Begin (PillButtonStyle + keyboardShortcut).
struct WelcomeView: View {
    @Environment(AppModel.self) private var _model
    @State private var page = 0
    @State private var chosen: [URL: Bool] = [:]
    @State private var extra: [URL] = []
    @State private var automatic = false
    @State private var loose: [URL: Int] = [:]
    @State private var access = MacPermissions()

    private let pageCount = 4

    var body: some View {
        ZStack {
            StudioCanvas()
            VStack(spacing: 0) {
                Spacer()
                switch page {
                case 0: hello
                case 1: PermissionsPage(access: $access)
                case 2: folders
                default: howToSort
                }
                Spacer()
                footer
            }
            .padding(24)
        }
        .frame(minWidth: 680, minHeight: 520)
    }

    // MARK: page one — the hello

    private var hello: some View {
        VStack(spacing: 28) {
            Bloom(size: 56, open: true)
            VStack(spacing: 10) {
                CapsLabel(text: "FILE FLORIST", color: .init(Studio.muted))
                MixedTitle(before: "Your files, ", accent: "arranged", after: "", size: 30,
                           localizesAccent: true, translated: true)
            }
            VStack(spacing: 14) {
                StudioCard(radius: 14, highlighted: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        point("doc.text.magnifyingglass", small: false)
                        point("character.cursor.ibeam", small: false)
                    }
                }
                StudioCard(radius: 14, highlighted: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        point("lock", small: false)
                        point("sparkle", small: false)
                    }
                }
            }
        }
    }

    /// One feature row of the hello card.
    private func point(_ icon: String, small: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundStyle(Studio.serif)
                .frame(width: 18)
            Text(pointText(icon))
                .font(.system(size: 12.5 * Studio.textScale, design: .serif))
                .foregroundStyle(Studio.muted)
        }
    }

    private func pointText(_ icon: String) -> String {
        switch icon {
        case "doc.text.magnifyingglass": return "Every file is read, named, and placed by what it is."
        case "character.cursor.ibeam": return "Names you would have typed yourself."
        case "lock": return "Everything happens on this Mac."
        default: return "Apple Intelligence lends a hand when it can."
        }
    }

    // MARK: page two — permissions

    // MARK: page three — folders

    private var folders: some View {
        VStack(spacing: 18) {
            MixedTitle(before: "Where should I tidy?", accent: "", after: "", size: 24,
                       localizesAccent: true, translated: true)
            Text("Pick the folders you want arranged. New files are sorted as they land.")
                .font(.system(size: 12.5, design: .serif))
                .foregroundStyle(Studio.muted)
            FolderPicker(chosen: $chosen, extra: $extra, automatic: $automatic)
        }
    }

    // MARK: page four — how to sort

    private var howToSort: some View {
        VStack(spacing: 18) {
            MixedTitle(before: "How should I sort?", accent: "", after: "", size: 24,
                       localizesAccent: true, translated: true)
            Text("Choose a way to arrange what the florist finds.")
                .font(.system(size: 12.5, design: .serif))
                .foregroundStyle(Studio.muted)
            SortChoice()
        }
    }

    // MARK: the footer

    private var footer: some View {
        HStack {
            if page > 0 {
                Button {
                    withAnimation(Studio.pageIn) { page -= 1 }
                } label: {
                    Label("Back", systemImage: "chevron.left")
                }
                .buttonStyle(PillButtonStyle())
                .padding(.trailing, 12)
            }
            HStack(spacing: 6) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Circle()
                        .fill(index == page ? Studio.accent : Studio.muted.opacity(0.4))
                        .frame(width: 6, height: 6)
                }
            }
            Spacer()
            if page < pageCount - 1 {
                Button {
                    withAnimation(Studio.pageIn) { page += 1 }
                } label: {
                    Label("See It Work First", systemImage: "play.circle")
                }
                .buttonStyle(PillButtonStyle())
            } else {
                Button {
                    _model.welcomed = true
                } label: {
                    Text("Begin")
                }
                .buttonStyle(PillButtonStyle(prominent: true, large: true))
                .keyboardShortcut(.defaultAction)
            }
        }
    }
}

/// The choice of how to arrange files (welcome's last page).
/// Evidence: type SortChoice shares WelcomeView's file discriminator.
/// (The exact rows await the staged screenshots; SidebarItem cases were the
/// wrong source — the original's SidebarItem has payloads, no allCases.)
struct SortChoice: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        VStack(spacing: 12) {
            Label(Pro.Feature.autoSort.title, systemImage: "wand.and.stars")
                .padding(12)
                .frame(maxWidth: 360)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Studio.card))
        }
    }
}

/// The folder picker of the welcome (shares WelcomeView's file).
struct FolderPicker: View {
    @Binding var chosen: [URL: Bool]
    @Binding var extra: [URL]
    @Binding var automatic: Bool
    @Environment(AppModel.self) private var _model

    var body: some View {
        VStack(spacing: 12) {
            ForEach(_model.folders, id: \.self) { folder in
                Button {
                    chosen[folder]?.toggle()
                } label: {
                    HStack {
                        Image(systemName: "folder")
                        Text(folder.lastPathComponent)
                        Spacer()
                        Image(systemName: (chosen[folder] ?? false) ? "checkmark.circle.fill" : "circle")
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Studio.card))
                }
                .buttonStyle(.plain)
            }
            Toggle("Sort automatically", isOn: $automatic)
                .padding(12)
                .frame(maxWidth: 360)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Studio.card))
        }
    }
}
