import SwiftUI
import AppKit
import TidyCore

// Tidy/ProView.swift — the licence machinery and the Pro upsell.
// Evidence: #file strings "Tidy/ProView.swift" compiled into LicenceServer.base
// (0x10023db68), AppModel.enterLicence (0x10023b8dc) and KeyPage.content
// (0x1002451d4) — the whole licence group lives in this file, not
// PersonalContext.swift as the earlier .o-order map guessed.
// MARK: - Licence

/// The licence as the store keeps it: what came back from the server, and when.
struct StoreLicence: Codable, Equatable {
    var key: String
    var instance: String
    var product: String?
    var name: String?
    var email: String?
    var activated: Date
    var checked: Date

    /// The licence the app runs on, made from what the store holds.
    var held: Licence? {
        guard let product else { return nil }
        let edition: Licence.Edition = product.localizedCaseInsensitiveContains("Family") ? .family : .pro
        return Licence(name: name ?? "", email: email ?? "", edition: edition, issued: activated)
    }
}

/// The one place File Florist talks to the internet: the licence server.
enum LicenceServer {

    /// Where licences live. The Info.plist key FFLicenceServer points somewhere
    /// else for testing; the Dodo Payments address is the home it falls back to.
    /// Evidence: base getter 0x10023d9fc — Bundle.main.object(forInfoDictionaryKey:
    /// "FFLicenceServer") as? String, flatMap(URL.init), fallback cstring
    /// "https://live.dodopayments.com" at 0x10023dbc4.
    static var base: URL {
        (Bundle.main.object(forInfoDictionaryKey: "FFLicenceServer") as? String)
            .flatMap(URL.init)
            ?? URL(string: "https://live.dodopayments.com")!
    }

    /// This Mac's hardware model, the way the server knows it by.
    static var macName: String {
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        var model = [CChar](repeating: 0, count: max(size, 1))
        sysctlbyname("hw.model", &model, &size, nil, 0)
        return String(cString: model)
    }

    /// What the server says about an activation.
    private struct Activation: Codable {
        struct Product: Codable {
            let name: String?
        }
        struct Customer: Codable {
            let name: String?
            let email: String?
        }
        let id: String
        let product: Product?
        let customer: Customer?
        enum CodingKeys: String, CodingKey {
            case id = "license_key_instance_id"
            case product
            case customer
        }
    }

    /// What the server says when asked whether a licence still holds.
    private struct Answer: Codable {
        var valid: Bool
    }

    /// Send one POST to the licence server, with a JSON body of strings.
    private static func post(_ path: String, _ body: [String: String]) async throws -> (Int, Data) {
        var request = URLRequest(url: base.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        return (status, data)
    }

    /// Put a key to work on this Mac, or say why it wouldn't.
    static func activate(_ key: String) async -> Result<StoreLicence, LicenceProblem> {
        do {
            let (status, data) = try await post("licenses/activate",
                                                 ["license_key": key, "name": macName])
            guard (200...299).contains(status) else {
                return .failure(problem(for: status))
            }
            let activation = try JSONDecoder().decode(Activation.self, from: data)
            let licence = StoreLicence(key: key,
                                       instance: activation.id,
                                       product: activation.product?.name,
                                       name: activation.customer?.name,
                                       email: activation.customer?.email,
                                       activated: .now,
                                       checked: .now)
            return .success(licence)
        } catch {
            return .failure(.offline)
        }
    }

    /// Ask the server whether the licence still holds. Nil when it couldn't be asked.
    static func validate(_ licence: StoreLicence) async -> Bool? {
        do {
            let (status, data) = try await post("licenses/validate",
                                                ["license_key_instance_id": licence.instance])
            guard (200...299).contains(status) else { return false }
            return try JSONDecoder().decode(Answer.self, from: data).valid
        } catch {
            return nil
        }
    }

    /// Free this Mac's seat, so the key can move to another Mac.
    static func deactivate(_ licence: StoreLicence) async -> Bool {
        do {
            let (status, _) = try await post("licenses/deactivate",
                                             ["license_key_instance_id": licence.instance])
            return (200...299).contains(status)
        } catch {
            return false
        }
    }

    /// Which problem a refused status means.
    private static func problem(for status: Int) -> LicenceProblem {
        switch status {
        case 400, 404: .notFound
        case 403: .turnedOff
        case 422: .tooManyMacs
        default: .server
        }
    }
}

/// Why a key wouldn't open File Florist.
enum LicenceProblem: String, CaseIterable, Error {
    case notFound
    case turnedOff
    case tooManyMacs
    case offline
    case server

    /// What to tell the person who tried the key.
    var explanation: String {
        switch self {
        case .notFound:
            "That key isn't one File Florist knows. Check it's the whole key from your receipt email."
        case .turnedOff:
            "That key has been turned off. Write to support if that's a mistake."
        case .tooManyMacs:
            "That key is already on as many Macs as it allows. On a Mac you no longer use, choose Move to Another Mac in Settings › Licence."
        case .offline:
            "File Florist couldn't reach the licence server. It needs the internet once, to check a new key."
        case .server:
            "The licence server had a problem. Try again in a minute."
        }
    }
}

/// What the app runs as: a licence held, or not yet.
enum Access: String, CaseIterable {
    case licensed
    case unlicensed
}

// MARK: - Pro and the licence sheet

/// What Pro is being offered for, if anything in particular.
struct ProOffer: Equatable, Identifiable {
    let feature: Pro.Feature?

    /// Identified by the feature on offer (nil = the general offer).
    var id: String { feature?.rawValue ?? "general" }
}

/// The sheet that offers Pro: the prices, and the key field.
/// Evidence: _symbolic 0x100240038 + 0x10571d7 — TupleView(
/// HStack{Bloom, VStack{CapsLabel, MixedTitle|Text.fixedSize}},
/// Text.fixedSize(horizontal:vertical:), BuyChoices?, LicenceField,
/// HStack{Spacer, Button(Label).keyboardShortcut(...).buttonStyle(Pill)}),
/// wrapped in .onChange(of: <Access>, initial:).
struct ProSheet: View {
    let offer: ProOffer
    @Environment(AppModel.self) private var _model
    @Environment(\.dismiss) private var _dismiss

    var body: some View {
        VStack {
            HStack {
                Bloom(size: 36, open: true)
                VStack {
                    CapsLabel(text: "File Florist Pro", color: Color(Studio.serif))
                    Group {
                        if offer.feature == nil {
                            MixedTitle(before: "What Pro adds", accent: "Pro", after: "",
                                       size: 24, localizesAccent: true, translated: false)
                        } else if let feature = offer.feature {
                            Text(feature.title)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("Buy File Florist, or enter your licence key.")
                .fixedSize(horizontal: false, vertical: true)
            if offer.feature == nil {
                BuyChoices()
            }
            LicenceField()
            Spacer()
            HStack {
                Spacer()
                Button {
                    _dismiss()
                } label: {
                    Label("Demo", systemImage: "play.circle")
                }
                .keyboardShortcut(.cancelAction)
                .buttonStyle(PillButtonStyle())
            }
        }
        .padding(24)
        .frame(maxWidth: 460)
        .onChange(of: _model.access, initial: true) { }
    }
}

/// The page the shop shows while it's locked: the licence key field, front
/// and centre, with a way to watch the demo instead.
/// Evidence: MainView.page's first branch (0x1001cbe9c checks `locked` before
/// `searching`); content tree = TupleView<(Spacer, Bloom,
/// VStack{CapsLabel, MixedTitle.multilineTextAlignment}.frame(...),
/// VStack{LicenceField, BuyChoices}.frame(...), HStack{Button(Label).buttonStyle(
/// PillButtonStyle), optional Button}, Text, Spacer)> — _symbolic 0x100245004.
struct KeyPage: View {
    @Environment(AppModel.self) private var _model

    /// Evidence: full body tree (_symbolic 461/483-char variants):
    /// GeometryReader { ScrollView { VStack{…}.padding }.scrollBounceBehavior(
    /// _:axes:) }.toolbar(removing: .title).navigationTitle("File Florist")
    /// — title string decoded from movk pair at 0x100244ac8 = "File Florist".
    var body: some View {
        GeometryReader { _ in
            ScrollView {
                content
            }
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        }
        .toolbar(removing: .title)
        .navigationTitle("File Florist")
    }

    /// The page itself, from the decoded tree. The demo button's label flips
    /// to "Run the Demo Again" when the practice folder is already chosen
    /// (PracticeFiles.folder(for:) URL == compare at 0x100246878); its action
    /// sets welcomed and calls practiseInTour() (0x100246628/0x100246664).
    /// The optional second button is "Open History" (arrow.uturn.backward)
    /// setting the sidebar selection (0x100246a14).
    private var content: some View {
        VStack {
            Spacer()
            Bloom(size: 64, open: true)
            VStack {
                CapsLabel(text: "Your licence key", color: Color(Studio.serif))
                MixedTitle(before: "File Florist", accent: "Pro", after: "",
                           size: 34, localizesAccent: true, translated: false)
                    .multilineTextAlignment(.center)
            }
            .frame(minWidth: 220, idealWidth: 320, maxWidth: 360,
                   minHeight: 60, idealHeight: 90, maxHeight: 120,
                   alignment: .center)
            VStack {
                LicenceField()
                BuyChoices()
            }
            .frame(minWidth: 300, idealWidth: 440, maxWidth: 520,
                   minHeight: 120, idealHeight: 220, maxHeight: 320,
                   alignment: .center)
            HStack {
                Button {
                    _model.welcomed = true
                    _model.practiseInTour()
                } label: {
                    Label(_model.folders.first == PracticeFiles.folder(for: _model.profile)
                          ? "Run the Demo Again" : "See It Work First",
                          systemImage: "play.circle")
                }
                .buttonStyle(PillButtonStyle())
                if !_model.history.isEmpty {
                    Button {
                        _model.selection = .history
                    } label: {
                        Label("Open History", systemImage: "arrow.uturn.backward")
                    }
                    .buttonStyle(PillButtonStyle())
                }
            }
            Text("Enter the licence key from your receipt email to sort your own folders. Not bought yet? Watch it work on practice files first.")
            Spacer()
        }
        .padding()
    }
}

/// The two ways to pay, at their prices.
/// Evidence (body tree, closure mangling): TupleView<(
///   VStack<(Text, HStack<(Text, Text)>, Text)>,  // title; the two prices;
///                                                 // the once-only note
///   Spacer,
///   buttonStyle.0)                                 // the buy button
/// >, plus a padding closure TupleView<(Bloom, Text)> — the launch-offer inset.
/// The buy button opens the FFBuyURL from Info.plist (the same plist-driven
/// pattern as FFLicenceServer — plist: checkout.dodopayments.com/buy/
/// pdt_0NrsZ6BsZKMaFW6f7Nb0L?quantity=1); the binary's own literals hold
/// fileflorist.com and fileflorist.com/#pricing (0x1006ca5a0/0x1006ca780)
/// as the fallback. 'FFBuy' (small-string 0x10023d850) tags the action.
struct BuyChoices: View {
    var body: some View {
        HStack {
        VStack(alignment: .leading, spacing: 5) {
            Text("Not bought yet?")
                .font(.system(size: 11.5 * Studio.textScale, design: .serif))
                .foregroundStyle(Studio.muted)
            HStack(spacing: 14) {
                Text(Pro.launchPrice)
                    .font(.custom("HiraginoSans-W6", fixedSize: 15 * Studio.textScale))
                    .foregroundStyle(Studio.accentText)
                Text(Pro.price)
                    .font(.custom("HiraginoSans-W5", fixedSize: 12 * Studio.textScale))
                    .strikethrough()
                    .foregroundStyle(Studio.muted)
            }
            Text("Once, for 1 Mac. No subscription.")
                .font(.system(size: 10.5 * Studio.textScale, design: .serif))
                .foregroundStyle(Studio.muted)
        }
        Spacer()
        Button {
            /// The buy URL is Info.plist-driven, exactly like the licence
            /// server (FFLicenceServer) — plist key FFBuyURL =
            /// checkout.dodopayments.com/buy/pdt_…?quantity=1; the site's
            /// pricing page is the fallback.
            let buy = (Bundle.main.object(forInfoDictionaryKey: "FFBuyURL") as? String)
                .flatMap(URL.init(string:)) ?? URL(string: "https://fileflorist.com/#pricing")!
            NSWorkspace.shared.open(buy)
        } label: {
            Label("Buy", systemImage: "creditcard")
        }
        .buttonStyle(PillButtonStyle(prominent: true))
        }
    }
}

/// The field the licence key is pasted into, and what happens when it is.
/// Evidence (closure mangling 0x10024… + _symbolic): body = TupleView(
/// HStack{ SecureField.onSubmit(of: .text).font(Font?).textFieldStyle(
/// .roundedBorder).disabled(...), Button<ConditionalContent<ProgressView<
/// EmptyView>.controlSize(...), label>>.disabled(...) }, optional
/// fixedSize(horizontal:vertical:) text). State: key/checking/moving
/// (fieldmd 91C41578 group). Strings from Localizable: "Your licence key",
/// "It's in your receipt email. Not bought yet?", "Unlock ".
struct LicenceField: View {
    @Environment(AppModel.self) private var _model
    @State private var key = ""
    @State private var problem: LicenceProblem?
    @State private var checking = false
    @State private var moving = false

    var body: some View {
        // Evidence: placeholder string "Paste the key from your receipt email"
        // (de.lproj key, line 95); the trailing-space "Unlock " button label is
        // a distinct strings key (line 57) from the Settings "Unlock" (507).
        // Pixel ground truth (stage-01/03 VLM): the field renders PLAIN text
        // (the entered key is visible in the driven stage-03, so not a
        // SecureField) in a MONOSPACE face, ~513px wide.
        HStack {
            // Chain from the body's type (0x1002425bc): TextField(text:
            // prompt:).onSubmit(of: .text).font(Font?).textFieldStyle(
            // RoundedBorderTextFieldStyle()).disabled(Bool) — in that order;
            // the font is Font.system(size: 12 * textScale, design: .mono-
            // spaced) (12.0 at 0x100242ac8, the ×textScale fmul at 0x100242acc).
            TextField("Paste the key from your receipt email", text: $key)
                .onSubmit(of: .text) {
                    Task { await unlock() }
                }
                .font(.system(size: 12 * Studio.textScale, design: .monospaced))
                .textFieldStyle(.roundedBorder)
                .disabled(checking)
            Button {
                Task { await unlock() }
            } label: {
                if checking {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text("Unlock ")
                }
            }
            .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || checking)
        }
        if let problem {
            Text(problem.explanation)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func unlock() async {
        checking = true
        problem = nil
        problem = await _model.enterLicence(key)
        checking = false
    }
}

/// The pane in Settings that shows the licence state, and lets it move.
struct ProPane: View {
    @Environment(AppModel.self) private var _model
    @State private var __moving = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let licence = _model.licence {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("File Florist Pro is on").font(.headline)
                        Text("\(licence.name) · \(licence.edition.name)").foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(__moving ? "Moving…" : "Move to Another Mac…") {
                        Task { await move() }
                    }
                    .disabled(__moving)
                }
            } else {
                Text("Not unlocked yet").font(.headline)
                Text("Without a key, File Florist runs as a demo on its practice folder. History and Undo always work.")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
    }

    private func move() async {
        __moving = true
        await _model.removeLicence()
        __moving = false
    }
}


/// The Pro upsell view, shown as a sheet when a Pro feature is touched.
struct ProView: View {
    let offer: ProOffer

    var body: some View {
        ProSheet(offer: offer)
    }
}
