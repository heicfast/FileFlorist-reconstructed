import SwiftUI
import AppKit
import EventKit
import Contacts
import TidyCore

// Tidy/PersonalContext.swift — the events and birthdays around an occasion, from
// Calendar and Contacts, and (per the original .o symbol map) the whole licence
// machinery: StoreLicence, LicenceServer, LicenceField, ProPane, ProSheet,
// ProOffer, LicenceProblem, BuyChoices.
// Evidence (session 10, disassembly + strings):
//   LicenceServer.post(_:_:) [String:String] → (Int, Data) via the Dodo server;
//   activate posts ["license_key": key, "name": macName] to licenses/activate,
//   maps 400/404 → notFound, 403 → turnedOff, 422 → tooManyMacs, other → server;
//   macName = sysctlbyname("hw.model"); Activation{ id, product{name}?,
//   customer{name?, email?} } decoded with JSONDecoder; validate/deactivate
//   post license_key_instance_id and read Answer{valid}.

/// What the personal side of things looks like while sorting: the calendar events
/// in flight, and the birthdays Contacts knows about.
enum PersonalContext {

    struct Snapshot: Equatable, Sendable {
        var events: [TidyCore.CalendarEvent] = []
        var birthdays: [TidyCore.Birthday] = []
    }

    /// Ask for Calendar (and Contacts) access. Calendar is what naming needs;
    /// Contacts only sweetens it with birthdays. False if the calendar says no.
    static func requestAccess() async -> Bool {
        let store = EKEventStore()
        guard (try? await store.requestFullAccessToEvents()) ?? false else { return false }
        _ = try? await CNContactStore().requestAccess(for: .contacts)
        return true
    }

    /// Load the events and birthdays around the given occasions.
    static func load(around occasions: [Occasion]) async -> Snapshot {
        await Task.detached(priority: .utility) { () async -> Snapshot in
            await gather(around: occasions)
        }.value
    }

    /// The events and birthdays themselves — kept apart from the detached hop
    /// so each line type-checks on its own.
    private static func gather(around occasions: [Occasion]) async -> Snapshot {
        var snapshot = Snapshot()
        guard !occasions.isEmpty else { return snapshot }

        // The events that overlap any of the occasions, from their first start to their last end.
        let start = occasions.map(\.start).min() ?? .now
        let end = occasions.map(\.end).max() ?? start
        let store = EKEventStore()
        let span = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        snapshot.events = store.events(matching: span).map { event in
            CalendarEvent(title: event.title ?? "", start: event.startDate,
                          end: event.endDate, allDay: event.isAllDay)
        }

        // The birthdays Contacts knows, so occasion names can mention whose they are.
        let contacts = CNContactStore()
        guard (try? await contacts.requestAccess(for: .contacts)) ?? false else { return snapshot }
        let request = CNContactFetchRequest(keysToFetch: [CNContactGivenNameKey as NSString,
                                                           CNContactFamilyNameKey as NSString,
                                                           CNContactBirthdayKey as NSString])
        try? contacts.enumerateContacts(with: request) { contact, stop in
            guard let birthday = contact.birthday,
                  let month = birthday.month, let day = birthday.day,
                  month > 0, day > 0 else { return }
            let name = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
            snapshot.birthdays.append(TidyCore.Birthday(name: name, month: month, day: day))
        }
        return snapshot
    }
}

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

    /// Where licences live.
    static let server = URL(string: "https://live.dodopayments.com")!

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
            var name: String?
        }
        struct Customer: Codable {
            var name: String?
            var email: String?
        }
        var id: String
        var product: Product?
        var customer: Customer?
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
        var request = URLRequest(url: server.appendingPathComponent(path))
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
struct ProOffer: Equatable {
    let feature: Pro.Feature?
}

/// The sheet that offers Pro: the prices, and the key field.
struct ProSheet: View {
    let offer: ProOffer
    @Environment(AppModel.self) private var _model

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 12) {
                CapsLabel(text: "File Florist Pro", color: Color(Studio.serif))
                MixedTitle(before: "What Pro adds", accent: "Pro", after: "",
                           size: 24, localizesAccent: true, translated: false)
            }
            BuyChoices()
            Divider()
            LicenceField()
        }
        .padding(24)
        .frame(maxWidth: 420)
    }
}

/// The Settings page the licence lives on.
struct KeyPage: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        ProPane()
    }
}

/// The two ways to pay, at their prices.
struct BuyChoices: View {
    var body: some View {
        VStack(spacing: 16) {
            buy(price: Pro.launchPrice, regular: Pro.price,
                title: "File Florist", forWhom: "For you, on up to 2 Macs")
            buy(price: Pro.familyPrice, regular: nil,
                title: "File Florist Family", forWhom: "For a household, on up to 5 Macs")
        }
    }

    private func buy(price: String, regular: String?, title: String, forWhom: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(forWhom).font(.subheadline).foregroundStyle(.secondary)
                Text("Once, for 1 Mac. No subscription.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(price).font(.title2).fontWeight(.semibold)
                if let regular {
                    Text(regular).font(.caption).strikethrough().foregroundStyle(.secondary)
                }
            }
            Button("Buy") { NSWorkspace.shared.open(URL(string: "https://checkout.dodopayments.com/buy/pdt_0NrsZ6BsZKMaFW6f7Nb0L?quantity=1")!) }
                .buttonStyle(PillButtonStyle(prominent: true, large: false))
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.gray.opacity(0.15)))
    }
}

/// The field the licence key is pasted into, and what happens when it is.
struct LicenceField: View {
    @Environment(AppModel.self) private var _model
    @State private var __key = ""
    @State private var __problem: LicenceProblem?
    @State private var __checking = false
    @State private var __moving = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Enter your licence key, or buy File Florist.").font(.headline)
            HStack {
                SecureField("Paste the key from your receipt email", text: $__key)
                    .textFieldStyle(.roundedBorder)
                Button(__checking ? "Checking…" : "Unlock") {
                    Task { await check() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(__key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || __checking)
            }
            if let problem = __problem {
                Text(problem.explanation).font(.callout).foregroundStyle(.red)
            }
            Text("(all sales are final, so try the demo first).")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func check() async {
        __checking = true
        __problem = nil
        __problem = await _model.enterLicence(__key)
        __checking = false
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
