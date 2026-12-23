// Tidy/Permissions.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

enum Access: String, CaseIterable {
    case licensed
    case unlicensed
}

struct PermissionsPage: Equatable {
    let access: MacPermissions
    let folders: String
    init(access: MacPermissions, folders: String) {
        access = access
        folders = folders
    }
}


enum FinderService {
    static func enabled() -> Bool { false }
    static func open() {}
}
enum FinderSteps {
    static func guide() -> [String] { [] }
}

