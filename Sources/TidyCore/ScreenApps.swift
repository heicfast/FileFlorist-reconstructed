import Foundation

// TidyCore/ScreenApps.swift — the app a screenshot shows, named from its text.
// Evidence: `static TidyCore.ScreenApps.name(for: Swift.String, title: Swift.String?) -> Swift.String?`
// — the specialization <Arg[2] = Dead> at 0x1005d449c (2768 B), the only member
// the debug map lists for the type.

enum ScreenApps {
    /// The app a screenshot shows, for a name that already names it.
    /// OPEN: body not decoded (0x1005d449c) — caller: Tidier.build 0x1005c0d6c.
    static func name(for text: String, title: String?) -> String? {
        nil
    }
}
