import SwiftUI

// Tidy/SpendingView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct Payment: Equatable {
    let file: URL
    let name: String
    let vendor: String
    let amount: String
    let value: Double
    let currency: String
    let date: Date
    init(file: URL, name: String, vendor: String, amount: String, value: Double, currency: String, date: Date) {
        file = file
        name = name
        vendor = vendor
        amount = amount
        value = value
        currency = currency
        date = date
    }
}

struct SpendingView: View {
    let onBack: (() -> ())?
    init(onBack: (() -> ())?) {
        onBack = onBack
    }
    var body: some View {
        VStack { }
    }
}

struct ReceiptExport {
    var rows: [String]
}

