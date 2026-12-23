// Tidy/ProView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct ProOffer: Equatable {
    let feature: String
    init(feature: String) {
        feature = feature
    }
}

struct ProPane: View {
    var body: some View {
        VStack { }
    }
}

struct ProSheet: View {
    let offer: ProOffer
    init(offer: ProOffer) {
        offer = offer
    }
    var body: some View {
        VStack { }
    }
}

struct SplitOffer: Equatable {
    let id: UUID
    let url: URL
    let parts: String
    init(id: UUID, url: URL, parts: String) {
        id = id
        url = url
        parts = parts
    }
}

struct StoreLicence: Equatable {
    let key: String
    let instance: String
    let product: String?
    let name: String?
    let email: String?
    let activated: String
    let checked: String
    init(key: String, instance: String, product: String?, name: String?, email: String?, activated: String, checked: String) {
        key = key
        instance = instance
        product = product
        name = name
        email = email
        activated = activated
        checked = checked
    }
}

struct HistoryStore: Equatable {
    let fileURL: URL
    let database: String
    init(fileURL: URL, database: String) {
        fileURL = fileURL
        database = database
    }
}

struct Proposal: Equatable {
    let original: URL
    let newName: String
    let destinationFolder: Foundation.URL?
    let category: String
    let summary: String
    let source: Source
    let sure: Bool
    let why: String
    let doubts: String
    let sharpens: Bool
    let videoKind: String
    let amount: String?
    let rule: String?
    let moment: String
    let occasion: String?
}


enum Pro {
    static let price = "$19"
}

