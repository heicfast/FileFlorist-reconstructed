import Foundation

// TidyCore/FloristLink.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols + LC_DYLD_EXPORTS_TRIE

/// The deep link that carries a Florist action from one place to another —
/// the Finder services and the menu bar hand files to the app through it.
/// Evidence: make(_:files:) 0x100422ad4 — URLComponents() with
/// scheme = scheme (the static at 0x10061bad8, small string "file-florist"),
/// host = action.rawValue (the enum's raw-value table at 0x100735550: the
/// cstrings 'rename', 'rename-now', 'sort', 'why' at 0x1006d1d04/0b/16/1b),
/// and one URLQueryItem(name: "path", value: url.path) per file (name
/// literal 'path' at 0x100422c20 — 0x6874_6170 + count 0xE4; URL.path getter
/// 0x1005f6434); read(_:) parses the same shape.
public enum FloristLink {

    /// The link's scheme. Evidence: static TidyCore.FloristLink.scheme : String
    /// (exported addressor 0x1004227a0; storage 0x10061bad8, 12-byte small string).
    public static let scheme = "file-florist"

    /// What a link asks for. Evidence: raw-value table above (four cases);
    /// conformances Equatable, Hashable, RawRepresentable only (no Codable,
    /// no CaseIterable: no allCases export).
    public enum Action: String, Hashable {
        case rename
        case renameNow = "rename-now"
        case sort
        case why
    }

    /// The link for one action over some files.
    public static func make(_ action: Action, files: [URL]) -> URL? {
        var components = URLComponents()
        components.scheme = scheme
        components.host = action.rawValue
        components.queryItems = files.map { URLQueryItem(name: "path", value: $0.path) }
        return components.url
    }

    /// The action and files a link carries, or nil if it isn't one of ours.
    public static func read(_ url: URL) -> (action: Action, files: [URL])? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme == scheme,
              let host = components.host,
              let action = Action(rawValue: host) else { return nil }
        let files = (components.queryItems ?? [])
            .filter { $0.name == "path" }
            .compactMap { $0.value }
            .map { URL(fileURLWithPath: $0) }
        return (action, files)
    }
}
