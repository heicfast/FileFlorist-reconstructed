import AppKit
import Contacts
import CoreGraphics
import EventKit
import FinderSync
import Observation
import SwiftUI
import TidyCore
import UserNotifications

// Tidy/Permissions.swift — what macOS will let the shop see, and the page that
// asks. Evidence (session 40, debug map Tidy/Permissions + lines.py: 14 MainActor
// checks at lines 14–418): every type below is one unit — MacPermissions (the
// @Observable class; its deinit sits at line 14), FinderExtension, the steps,
// PermissionsPage (body at 280, rows at 289, the Calendar card at 316, the
// polling task at 325) and the private PermissionRow (373–418). Nothing here is
// a free function; the older reconstruction's ask*/refresh* helpers were the
// same work split differently.

/// What each permission currently says.
/// Evidence: class Tidy.MacPermissions (fieldmd order _folders, _refusedFolders,
/// _notifications, _finder, _finderOpened, _calendar, _intelligence, model,
/// pretend, _faked; Answer's cases in tag order unasked 0 … unavailable 5).
@MainActor
@Observable
final class MacPermissions {
    enum Answer {
        case unasked, asking, allowed, some, refused, unavailable
    }

    var folders = Answer.unasked
    var refusedFolders: [String] = []
    var notifications = Answer.unasked
    var finder = Answer.unasked
    var finderOpened = false
    var calendar = Answer.unasked
    var intelligence = Answer.unasked
    let model: AppModel
    private let pretend: Bool
    private var faked = false

    /// Evidence: init(model:) 0x10021a60c — pretend = model.profile.isTest.
    init(model: AppModel) {
        self.model = model
        pretend = model.profile.isTest
    }

    /// Re-reads everything. Evidence: refresh(folders:) 0x10021a680 + resumes
    /// 0x10021a6ec/0x10021a880/0x10021a8dc/0x10021a920 — `guard !faked`, then
    /// `if defaults.bool(forKey: "foldersAsked") || profile.isTest { await
    /// look(at:) }` (objc boolForKey:, the small string "foldersAsked"), then
    /// await refreshNotifications(), refreshFinder(), refreshCalendar(),
    /// refreshIntelligence().
    func refresh(folders: [URL]) async {
        guard !faked else { return }
        if model.profile.defaults.bool(forKey: "foldersAsked") || model.profile.isTest {
            await look(at: folders)
        }
        await refreshNotifications()
        refreshFinder()
        refreshCalendar()
        refreshIntelligence()
    }

    /// Counts the folders we can list; names the ones we can't.
    /// Evidence: look(at:) 0x10021a95c + resumes (1)–(5): for url in urls where
    /// FileManager.default.fileExists(atPath: url.path) { if await Self.canRead(url)
    /// { readable += 1 } else { refused.append(FileManager.default.displayName(atPath:
    /// url.path)) } }; then refusedFolders = refused and folders = refused.isEmpty
    /// ? .allowed : (readable == 0 ? .refused : .some) (csel at 0x10021ab78).
    private func look(at urls: [URL]) async {
        var readable = 0
        var refused: [String] = []
        for url in urls where FileManager.default.fileExists(atPath: url.path) {
            if await Self.canRead(url) {
                readable += 1
            } else {
                refused.append(FileManager.default.displayName(atPath: url.path))
            }
        }
        refusedFolders = refused
        folders = refused.isEmpty ? .allowed : (readable == 0 ? .refused : .some)
    }

    /// Listing a folder off the main actor. Evidence: canRead(_:) 0x10021cbf4 —
    /// withCheckedContinuation { Thread.detachNewThread { resume(returning:
    /// (try? FileManager.default.contentsOfDirectory(atPath: url.path)) != nil) } }
    /// (the @Sendable block closure, detachNewThreadWithBlock:).
    private static func canRead(_ url: URL) async -> Bool {
        await withCheckedContinuation { continuation in
            Thread.detachNewThread {
                continuation.resume(returning: (try? FileManager.default.contentsOfDirectory(atPath: url.path)) != nil)
            }
        }
    }

    /// Evidence: refreshNotifications() 0x10021b1e0 + resumes (1)–(3):
    /// `guard !pretend`, getNotificationSettingsWithCompletionHandler: wrapped in a
    /// continuation; switch on authorizationStatus (objc_msgSend$authorizationStatus
    /// at 0x10021b464): .denied → .refused, .notDetermined → .unasked, default → .allowed.
    private func refreshNotifications() async {
        guard !pretend else { return }
        #if canImport(Darwin)
        // The SDK imports only the completion-handler form here; the original wraps it the same way.
        let settings = await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getNotificationSettings { continuation.resume(returning: $0) }
        }
        #else
        let settings = await UNUserNotificationCenter.current().getNotificationSettings()
        #endif
        switch settings.authorizationStatus {
        case .denied: notifications = .refused
        case .notDetermined: notifications = .unasked
        default: notifications = .allowed
        }
    }

    /// Evidence: refreshFinder() 0x10021b614 — guard !faked; `on = AppModel.shared.profile.isTest
    /// ? FinderExtension.pretendedOn : FIFinderSyncController.isExtensionEnabled`
    /// (objc_msgSend$isExtensionEnabled at 0x10021b6e8); finder = on ? .allowed : .unasked.
    func refreshFinder() {
        guard !faked else { return }
        let on = AppModel.shared.profile.isTest ? FinderExtension.pretendedOn : FIFinderSyncController.isExtensionEnabled
        finder = on ? .allowed : .unasked
    }

    /// Evidence: refreshCalendar() 0x10021b788 — guard !pretend; events = EKEventStore
    /// .authorizationStatus(for: .event), contacts = CNContactStore.authorizationStatus(for:
    /// .contacts) (authorizationStatusForEntityType: ×4); authorized (3) on either →
    /// calendar = model.settings.namesFromCalendar ? .allowed : .unasked (csel 0x10021b870);
    /// else if both != .notDetermined → .refused; else → .unasked.
    private func refreshCalendar() {
        guard !pretend else { return }
        let events = EKEventStore.authorizationStatus(for: .event)
        let contacts = CNContactStore.authorizationStatus(for: .contacts)
        if EKEventStore.authorizationStatus(for: .event) == .authorized
            || CNContactStore.authorizationStatus(for: .contacts) == .authorized {
            calendar = model.settings.namesFromCalendar ? .allowed : .unasked
        } else if events != .notDetermined, contacts != .notDetermined {
            calendar = .refused
        } else {
            calendar = .unasked
        }
    }

    /// Evidence: refreshIntelligence() 0x10021b9dc — guard !faked; AppleIntelligence.status
    /// (0x10021ba58) read through the byte table 0x000401050002 (0x10021ba60): ready →
    /// .allowed, notEnabled → .unasked, notSupported → .unavailable, preparing → .asking,
    /// unavailable → .refused; the setter skips an unchanged value.
    func refreshIntelligence() {
        guard !faked else { return }
        switch AppleIntelligence.status {
        case .ready: intelligence = .allowed
        case .notEnabled: intelligence = .unasked
        case .notSupported: intelligence = .unavailable
        case .preparing: intelligence = .asking
        case .unavailable: intelligence = .refused
        }
    }

    /// Evidence: openIntelligenceSettings() 0x10021baec — `if faked { Task { try? await
    /// Task.sleep(for: .seconds(0.6)); intelligence = .asking; try? await Task.sleep(for:
    /// .seconds(1.5)); intelligence = .allowed }; return }` (closure #1 async 0x10021bdfc
    /// and its seven resume points), `guard !model.profile.isTest else { return }`,
    /// NSWorkspace.shared.open(AppleIntelligence.settingsURL).
    func openIntelligenceSettings() {
        if faked {
            Task {
                try? await Task.sleep(for: .seconds(0.6))
                intelligence = .asking
                try? await Task.sleep(for: .seconds(1.5))
                intelligence = .allowed
            }
            return
        }
        guard !model.profile.isTest else { return }
        NSWorkspace.shared.open(AppleIntelligence.settingsURL)
    }

    /// Evidence: askFolders([Foundation.URL]) 0x10021c4ec + resumes (1)–(8):
    /// folders = .asking (setter 0x100219888, skipped when already .asking);
    /// `if pretend { try? await Task.sleep(for: .seconds(0.6)) }` (0.6 = 0x3ff3333333333333);
    /// `if faked { folders = .allowed; refusedFolders = [] } else { await look(at: urls) }`
    /// (the withMutation at 0x10021c878 and the empty-array store 0x10021c890);
    /// model.profile.defaults.set(true, forKey: "foldersAsked") (setBool:forKey: 0x10021cbc4).
    func askFolders(at urls: [URL]) async {
        folders = .asking
        if pretend {
            try? await Task.sleep(for: .seconds(0.6))
        }
        if faked {
            folders = .allowed
            refusedFolders = []
        } else {
            await look(at: urls)
        }
        model.profile.defaults.set(true, forKey: "foldersAsked")
    }

    /// Evidence: askNotifications() 0x10021cd34 + resumes (1)–(9): notifications = .asking;
    /// if pretend → sleep 0.6 then .allowed; else `_ = try? await UNUserNotificationCenter.current()
    /// .requestAuthorization(options: [.alert, .sound])` (requestAuthorizationWithOptions:
    /// 0x10021d040) then await refreshNotifications().
    func askNotifications() async {
        notifications = .asking
        if pretend {
            try? await Task.sleep(for: .seconds(0.6))
            notifications = .allowed
        } else {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            await refreshNotifications()
        }
    }

    /// Evidence: openFinderSettings() 0x10021d46c — finderOpened = true; `if faked { Task {
    /// try? await Task.sleep(for: .seconds(0.6)); finder = .allowed }; return }` (closure #1
    /// async 0x10021d738); FinderExtension.openSettings().
    func openFinderSettings() {
        finderOpened = true
        if faked {
            Task {
                try? await Task.sleep(for: .seconds(0.6))
                finder = .allowed
            }
            return
        }
        FinderExtension.openSettings()
    }

    /// Evidence: askCalendar() 0x10021dcf0 + resumes (1)–(6): calendar = .asking;
    /// if pretend → sleep 0.6 then .allowed; else if EKEventStore/CNContactStore are
    /// already authorized (authorizationStatusForEntityType: == 3, 0x10021dedc–0x10021df00)
    /// → model.settings.namesFromCalendar = true (the Observable willSet/didSet pair at
    /// 0x10021df90–0x10021e028 carries AppModel's settingsChanged) then refreshCalendar();
    /// else `let granted = await PersonalContext.requestAccess()`
    /// (the error copy at 0x10021e1e4), calendar = .allowed (both copies, stores
    /// 0x10021e160 / 0x10021e240), `if granted { model.settings.namesFromCalendar = true }`
    /// (the flag at +0x29, 0x10021e338), then refreshCalendar().
    func askCalendar() async {
        calendar = .asking
        if pretend {
            try? await Task.sleep(for: .seconds(0.6))
            calendar = .allowed
        } else if EKEventStore.authorizationStatus(for: .event) == .authorized
                    || CNContactStore.authorizationStatus(for: .contacts) == .authorized {
            model.settings.namesFromCalendar = true
            refreshCalendar()
        } else {
            let granted = await PersonalContext.requestAccess()
            calendar = .allowed
            if granted {
                model.settings.namesFromCalendar = true
            }
            refreshCalendar()
        }
    }

    /// Evidence: openSettings(String) 0x100224af0 — URL(string: "x-apple.systempreferences:"
    ///     + pane) → NSWorkspace.shared.open(url).
    static func openSettings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:" + pane) {
            NSWorkspace.shared.open(url)
        }
    }

    /// Evidence: notificationsPane 0x100224ca0 — the small string
    /// "com.apple.Notifications-Settings.extension?id=" (cstrings 0x1006c9db0) +
    /// (Bundle.main.bundleIdentifier ?? "com.fileflorist.app").
    static var notificationsPane: String {
        "com.apple.Notifications-Settings.extension?id=" + (Bundle.main.bundleIdentifier ?? "com.fileflorist.app")
    }
}

/// The Finder extension's own switches and the steps to turn it on.
/// Evidence: enum Tidy.FinderExtension — private static var pretendedOn (0x1007682f0,
/// file discriminator _D10FBF…), static let steps (outlined read-only object
/// 0x100725920, read by the Finder row at 0x1002207c0 and by FinderSteps.body),
/// openSettings() 0x10021dab0.
enum FinderExtension {
    /// The steps, in cstring order 0x1006c9d00–0x1006c9db0.
    static let steps = [
        "Press Turn On…, and System Settings opens.",
        "Under Extensions, click ⓘ beside File Florist.",
        "Switch on its Finder extension, then open a new Finder window.",
    ]

    fileprivate static var pretendedOn = false

    /// Evidence: openSettings() 0x10021dab0 — `if AppModel.shared.profile.isTest { Task {
    /// try? await Task.sleep(for: .seconds(0.6)); pretendedOn = true } } else {
    /// FIFinderSyncController.showExtensionManagementInterface() }` (closure #1 async 0x10021ea04).
    static func openSettings() {
        if AppModel.shared.profile.isTest {
            Task {
                try? await Task.sleep(for: .seconds(0.6))
                pretendedOn = true
            }
        } else {
            FIFinderSyncController.showExtensionManagementInterface()
        }
    }
}

/// The steps to switch Apple Intelligence on.
/// Evidence: enum Tidy.IntelligenceSteps — static let steps (outlined read-only object
/// 0x1007258d0; read by the Intelligence row at 0x100220a48 and by the Overview card);
/// the three strings sit together in __cstring after the Status wording.
enum IntelligenceSteps {
    static let steps = [
        "Press Turn On…, and System Settings opens Apple Intelligence & Siri.",
        "Switch on Apple Intelligence. Its model then downloads: that takes a while, and needs several gigabytes free.",
        "No switch? Set your Mac and Siri to the same language, one Apple Intelligence supports.",
    ]
}

/// A numbered list of short instructions: a filled badge beside each line.
/// Evidence (lines.py: body at 250–252): VStack(alignment: .leading, spacing: 5)
/// (0x10021f420–0x10021f428) { ForEach(Array(steps.enumerated()), id: \.offset)
/// (_copySequenceToContiguousArray<EnumeratedSequence<[String]>> 0x100260c90, keypath
/// 0x10060e3d0) { HStack(alignment: .firstTextBaseline, spacing: 8) (0x10021f344) {
/// Text("\(offset + 1)") (LocalizedStringKey interpolation 0x10021ed6c–0x10021edc0;
/// "%lld" is the key's interpolation format, not text -- the original's
/// accessibility tree reads "1, Press Turn On…", run 53069752046)
///   .font(.custom("HiraginoSans-W6", fixedSize: 10.5).monospacedDigit())
///   .foregroundStyle(Studio.onInk).frame(width: 17, height: 17, alignment: .center)
///   .background(Studio.accent, alignment: .center); Text(element.localized)
///   .font(.system(size: 12 * Studio.textScale, weight: .medium, design: nil))
///   .foregroundStyle(Studio.ink).fixedSize(horizontal: false, vertical: true) } }
/// .accessibilityElement(children: .combine) (0x10021f4e0/0x10021f524).
struct NumberedSteps: View {
    let steps: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(Array(steps.enumerated()), id: \.offset) { offset, element in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(offset + 1)")
                        .font(.custom("HiraginoSans-W6", fixedSize: 10.5).monospacedDigit())
                        .foregroundStyle(Studio.onInk)
                        .frame(width: 17, height: 17, alignment: .center)
                        .background(Studio.accent, alignment: .center)
                    Text(element.localized)
                        .font(.system(size: 12 * Studio.textScale, weight: .medium, design: nil))
                        .foregroundStyle(Studio.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The three steps for switching on the Finder extension.
/// Evidence: Tidy.FinderSteps (no fields; #file "Tidy/Permissions.swift") — its
/// body witness 0x10021ec50 reads the static FinderExtension.steps (0x100725920).
struct FinderSteps: View {
    var body: some View {
        NumberedSteps(steps: FinderExtension.steps)
    }
}

/// The permissions page of the first visit: four cards, then the optional Calendar.
/// Evidence: struct Tidy.PermissionsPage { access: MacPermissions, folders: [URL] }
/// (the row closures capture the two fields at +0x10/+0x18; Welcome passes its
/// `suggested` at 0x1003466e0); body getter 0x10021f568 (line 280) is only the
/// VStack and the .task — the 620-wide frame lives on Welcome's page Group.
struct PermissionsPage: View {
    let access: MacPermissions
    let folders: [URL]

    var body: some View {
        // (spacing 18 at 0x10021f98c) { VStack(alignment: .leading, spacing: 8) {
        // CapsLabel("1 of 3", muted); MixedTitle(before: "A few ", accent: "permissions",
        // after: "", size: 32, localizesAccent: true) (halfword 0x0100 at 0x10022015c);
        // Text("macOS keeps these private until you say so. Allow what you’d like;
        // any of it can be changed later in System Settings.") (LocalizedStringKey
        // 0x10021ffd4).font(.system(size: 13.5 *
        // Studio.textScale, design: nil)).foregroundStyle(Studio.muted).fixedSize(
        // horizontal: false, vertical: true) }; VStack(spacing: 8) { four PermissionRows
        // (closure #2 0x1002202a0, line 289) }; VStack(alignment: .leading, spacing: 8) {
        // CapsLabel("If you like", muted); Calendar card (closure #3 0x1002213f4, line 316) } }
        // .task { … } (line 325: _TaskModifier2 under isOSVersionAtLeast(26, 4), else
        // _TaskModifier).
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                CapsLabel(text: "1 of 3", color: Studio.muted)
                MixedTitle(before: "A few ", accent: "permissions", after: "", size: 32,
                           localizesAccent: true, translated: false)
                Text("macOS keeps these private until you say so. Allow what you’d like; any of it can be changed later in System Settings.")
                    .font(.system(size: 13.5 * Studio.textScale, design: nil))
                    .foregroundStyle(Studio.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 8) {
                PermissionRow(
                    symbol: "folder",
                    title: "Your folders",
                    detail: String(format: "%@, so File Florist can read the loose files there and sort them. macOS asks once for each.".localized, folderNames),
                    answer: access.folders,
                    note: foldersNote,
                    steps: nil,
                    busy: "Asking…", allowed: "Allowed", ask: "Allow…",
                    onAsk: { Task { await access.askFolders(at: folders) } },
                    onSettings: { MacPermissions.openSettings("com.apple.preference.security?Privacy_FilesAndFolders") })
                PermissionRow(
                    symbol: "bell",
                    title: "Notifications",
                    detail: "A short note when new files are sorted as they arrive, with what each one became.".localized,
                    answer: access.notifications,
                    note: access.notifications == .refused ? "Not allowed. You can change that in System Settings.".localized : nil,
                    steps: nil,
                    busy: "Asking…", allowed: "Allowed", ask: "Allow…",
                    onAsk: { Task { await access.askNotifications() } },
                    onSettings: { MacPermissions.openSettings(MacPermissions.notificationsPane) })
                PermissionRow(
                    symbol: "cursorarrow.click.2",
                    title: "Rename in Finder",
                    detail: "Right-click files in Finder and choose Rename with File Florist. Files it sorted wear a small blossom.".localized,
                    answer: access.finder,
                    note: nil,
                    steps: access.finderOpened && access.finder != .allowed ? FinderExtension.steps : nil,
                    busy: "Asking…", allowed: "Allowed", ask: "Turn On…",
                    onAsk: { access.openFinderSettings() },
                    onSettings: { access.openFinderSettings() })
                PermissionRow(
                    symbol: "sparkles",
                    title: "Apple Intelligence",
                    detail: "Reads each file and names it, on this Mac only. Without it, File Florist still sorts and names your files with its own rules.".localized,
                    answer: access.intelligence,
                    note: intelligenceNote,
                    steps: access.intelligence == .unasked ? IntelligenceSteps.steps : nil,
                    busy: "Downloading…", allowed: "Turned on", ask: "Turn On…",
                    onAsk: { access.openIntelligenceSettings() },
                    onSettings: { access.openIntelligenceSettings() })
            }
            VStack(alignment: .leading, spacing: 8) {
                CapsLabel(text: "If you like", color: Studio.muted)
                PermissionRow(
                    symbol: "calendar",
                    title: "Calendar and Contacts",
                    detail: "Names photos after the day, like “Sam & Aisha’s wedding” or a birthday. Read on this Mac while sorting, never kept.".localized,
                    answer: access.calendar,
                    note: access.calendar == .refused ? "Not allowed. You can change that in System Settings.".localized : nil,
                    steps: nil,
                    busy: "Asking…", allowed: "Allowed", ask: "Allow…",
                    onAsk: { Task { await access.askCalendar() } },
                    onSettings: { MacPermissions.openSettings("com.apple.preference.security?Privacy_Calendars") })
            }
        }
        .task {
            // Closure #2 async 0x1002218cc + resumes (1)–(7): one refresh, then
            // `while !Task.isCancelled { try? await Task.sleep(for: .seconds(1.5));
            // refreshFinder(); refreshIntelligence() }` (isCancelled 0x100221a24,
            // 1.5 at 0x100221a80, the two try? copies 0x100221c64 / 0x10022202c).
            await access.refresh(folders: folders)
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.5))
                access.refreshFinder()
                access.refreshIntelligence()
            }
        }
    }

    /// The folder names the first card interpolates, joined the macOS way.
    /// Evidence: folderNames 0x100224d84 — folders.map { FileManager.default.displayName(atPath:
    /// $0.path) } (displayNameAtPath: 0x100224e98), then NSListFormatter
    /// localizedStringByJoiningStrings: (objc_msgSend at 0x10022511c in foldersNote; the same
    /// class and selector on the folder path).
    private var folderNames: String {
        let names = folders.map { FileManager.default.displayName(atPath: $0.path) }
        return ListFormatter.localizedString(byJoining: names)
    }

    /// Evidence: foldersNote 0x100224fb4 — `if (folders == .some || folders == .refused),
    /// !refusedFolders.isEmpty { String(format: "Not allowed: %@. File Florist can’t sort
    /// there until it is.".localized, ListFormatter.localizedString(byJoining: refusedFolders)) }`.
    private var foldersNote: String? {
        if access.folders == .some || access.folders == .refused, !access.refusedFolders.isEmpty {
            return String(format: "Not allowed: %@. File Florist can’t sort there until it is.".localized,
                          ListFormatter.localizedString(byJoining: access.refusedFolders))
        }
        return nil
    }

    /// Evidence: closure #2 0x100220990–0x100220a10 — switch over access.intelligence:
    /// .asking → "Its model is downloading. The tick appears once it’s ready." (count
    /// 0x1000_3d), .unavailable → "This Mac can’t run Apple Intelligence. File Florist
    /// names your files with its own rules instead.", .refused → "Apple Intelligence isn’t
    /// available right now. File Florist uses its own rules until it is.", else nil.
    private var intelligenceNote: String? {
        switch access.intelligence {
        case .asking: "Its model is downloading. The tick appears once it’s ready.".localized
        case .unavailable: "This Mac can’t run Apple Intelligence. File Florist names your files with its own rules instead.".localized
        case .refused: "Apple Intelligence isn’t available right now. File Florist uses its own rules until it is.".localized
        default: nil
        }
    }
}

/// One permission's card on the page (the binary declares it private: the
/// `Tidy.(PermissionRow in _D10FBF4EC236157AA3E43F557267C36B)` mangling).
/// Evidence: fields in order symbol, title, detail, answer, note: String?, steps:
/// [String]?, busy, allowed, ask, onAsk, onSettings (the memberwise stores at
/// 0x1002204ac–0x100220530); lines 373–418.
private struct PermissionRow: View {
    let symbol: String
    let title: String
    let detail: String
    let answer: MacPermissions.Answer
    var note: String?
    var steps: [String]?
    var busy: String
    var allowed: String
    let ask: String
    let onAsk: @MainActor () -> Void
    let onSettings: @MainActor () -> Void

    var body: some View {
        // HStack(alignment: .center, spacing: 14) (0x1002225b0). Icon (closure 0x100222ef8):
        // ZStack { Circle().fill(answer == .allowed ? Studio.accent.opacity(0.16) : Studio.slot)
        // (cmp #2 at 0x100222fb0; 0.16 = 0x3fc47ae147ae147b); Image(systemName: symbol)
        // .font(.system(size: 15 * Studio.textScale, weight: .medium, design: nil))
        // .foregroundStyle(Studio.accentText).padding(12) (0x100222dc0) }.frame(width: 38, height: 38,
        // alignment: .center) (0x100222a28). Texts (closure #2 0x100223160): VStack(alignment:
        // .leading, spacing: 3) { title; detail; note?; steps? }. Then Spacer, trailing.
        // .frame(minWidth: 104, alignment: .trailing) (0x100222aec).transition(.blurReplace(.downUp))
        // (0x100222b40). Then .padding(.horizontal, 16) (0x1002225e8), .padding(.vertical, 12)
        // (0x100222634), .studioCard(radius: 16, highlighted: answer == .allowed) (16.0 at
        // 0x1002226a0, cset at 0x100222680), .animation(Studio.snap, value: answer)
        // (0x1002226b0), .animation(Studio.settle, value: steps) ([x22+0x48] at 0x10022274c),
        // .accessibilityElement(children: .contain) (0x100222788).
        HStack(alignment: .center, spacing: 14) {
            ZStack(alignment: .center) {
                Circle()
                    .fill(answer == .allowed ? Studio.accent.opacity(0.16) : Studio.slot)
                Image(systemName: symbol)
                    .font(.system(size: 15 * Studio.textScale, weight: .medium, design: nil))
                    .foregroundStyle(Studio.accentText)
                    .padding(12)
            }
            .frame(width: 38, height: 38, alignment: .center)
            VStack(alignment: .leading, spacing: 3) {
                Text(title.localized)
                    .font(.custom("HiraginoSans-W6", fixedSize: 14 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
                Text(detail.localized)
                    .font(.system(size: 12 * Studio.textScale, design: nil))
                    .foregroundStyle(Studio.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if let note {
                    Text(note)
                        .font(.system(size: 11.5 * Studio.textScale, weight: .medium, design: nil))
                        .foregroundStyle(Studio.accentText)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.opacity)
                }
                if let steps {
                    NumberedSteps(steps: steps)
                        .padding(.top, 6)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            Spacer()
            trailing
                .frame(minWidth: 104, alignment: .trailing)
                .transition(.blurReplace(.downUp))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .studioCard(radius: 16, highlighted: answer == .allowed)
        .animation(Studio.snap, value: answer)
        .animation(Studio.settle, value: steps)
        .accessibilityElement(children: .contain)
    }

    /// The row's right-hand state.
    /// Evidence: trailing getter 0x100223bfc (line 413) — a switch over answer whose five
    /// leaves the ViewBuilder folds pairwise (Storage<buttonStyle(Button<Text>), HStack<
    /// TupleView<(DottedRing, Text)>>> 0x100768440, then Storage<HStack<TupleView<(Image, Text)>>,
    /// buttonStyle(Button<…>)> 0x100768430, the outer storages 0x100768438/0x100768428):
    /// .unasked → Button(ask.localized, action: onAsk).buttonStyle(PillButtonStyle())
    /// (String.localized 0x100223e30, Button(_:action:) 0x100223e68); .asking → HStack(alignment:
    /// .center, spacing: 7) (0x100223cbc) { DottedRing(dots: 10, size: 13, spinning: true) (stores
    /// 0x1002243ec–0x1002243fc); Text(busy.localized).font(.system(size: 12 * Studio.textScale,
    /// weight: .medium, design: nil)).foregroundStyle(Studio.muted) } (closure #1 0x1002241c8);
    /// .allowed → HStack(alignment: .center, spacing: 6) (0x10022410c) { Image(systemName:
    /// "checkmark.circle.fill").font(.system(size: 17 * Studio.textScale, design: nil))
    /// .foregroundStyle(Studio.accent); Text(allowed.localized).font(.custom("HiraginoSans-W6",
    /// fixedSize: 12.5 * Studio.textScale)).foregroundStyle(Studio.ink) } (closure #2 0x1002244e4);
    /// .some, .refused → Button("Open Settings…", action: onSettings).buttonStyle(PillButtonStyle())
    /// (LocalizedStringKey 0x1006c9ee0, action from +0x90); .unavailable → Text("Not on this Mac")
    /// (small string 0x100223f3c).font(.system(size: 12 * Studio.textScale, weight: .medium,
    /// design: nil)).foregroundStyle(Studio.muted) (0x100223f84–0x100224088).
    @ViewBuilder
    private var trailing: some View {
        switch answer {
        case .unasked:
            Button(ask.localized, action: onAsk)
                .buttonStyle(PillButtonStyle())
        case .asking:
            HStack(alignment: .center, spacing: 7) {
                DottedRing(dots: 10, size: 13, spinning: true)
                Text(busy.localized)
                    .font(.system(size: 12 * Studio.textScale, weight: .medium, design: nil))
                    .foregroundStyle(Studio.muted)
            }
        case .allowed:
            HStack(alignment: .center, spacing: 6) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 17 * Studio.textScale, design: nil))
                    .foregroundStyle(Studio.accent)
                Text(allowed.localized)
                    .font(.custom("HiraginoSans-W6", fixedSize: 12.5 * Studio.textScale))
                    .foregroundStyle(Studio.ink)
            }
        case .some, .refused:
            Button("Open Settings…", action: onSettings)
                .buttonStyle(PillButtonStyle())
        case .unavailable:
            Text("Not on this Mac")
                .font(.system(size: 12 * Studio.textScale, weight: .medium, design: nil))
                .foregroundStyle(Studio.muted)
        }
    }
}
