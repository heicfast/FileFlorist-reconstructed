// Tidy/CommandBar.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct Command: Equatable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let keys: String
    let run: String
    init(id: String, title: String, detail: String, symbol: String, keys: String, run: String) {
        id = id
        title = title
        detail = detail
        symbol = symbol
        keys = keys
        run = run
    }
}

struct CommandBar: View {
    var body: some View {
        VStack { }
    }
}

struct CommandCard: View {
    let command: String
    let hits: String
    init(command: String, hits: String) {
        command = command
        hits = hits
    }
    var body: some View {
        VStack { }
    }
}

struct MenuBarLabel: View {
    var body: some View {
        VStack { }
    }
}

struct PlaceholderBar: View {
    let width: String
    let height: String
    init(width: String, height: String) {
        width = width
        height = height
    }
    var body: some View {
        VStack { }
    }
}

struct RankBar: View {
    let fraction: Double
    init(fraction: Double) {
        fraction = fraction
    }
    var body: some View {
        VStack { }
    }
}
