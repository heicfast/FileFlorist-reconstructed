// Tidy/Licence.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct LicenceField: View {
    var body: some View {
        VStack { }
    }
}

enum LicenceProblem: String, CaseIterable {
    case notFound
    case turnedOff
    case tooManyMacs
    case offline
    case server
}

enum Edition: String, CaseIterable {
    case pro
    case family
}

struct Licence: Equatable {
    let name: String
    let email: String
    let edition: Edition
    let issued: Date
    init(name: String, email: String, edition: Edition, issued: Date) {
        name = name
        email = email
        edition = edition
        issued = issued
    }
}
