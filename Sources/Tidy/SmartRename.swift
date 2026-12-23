import SwiftUI

// Tidy/SmartRename.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct RenameSession: Equatable {
}

struct SmartRename: Equatable {
    var panel: So7NSPanelCSg
    var reading: String
    var session: RenameSession
    init(panel: So7NSPanelCSg, reading: String, session: RenameSession) {
        panel = panel
        reading = reading
        session = session
    }
}

struct RenameWindow: Equatable {
    let session: RenameSession
    init(session: RenameSession) {
        session = session
    }
}

struct RenameItem: Equatable {
    let original: String
    let suggestion: String?
    let name: String
    let proposal: String
    init(original: String, suggestion: String?, name: String, proposal: String) {
        original = original
        suggestion = suggestion
        name = name
        proposal = proposal
    }
}

struct AIOccasionName: Equatable {
    let name: String
    init(name: String) {
        name = name
    }
}
