// Tidy/Theme.swift — the colour scheme face of the app
// Evidence: Tidy/Theme.o exists in the original build; the pool shows a
// small private view here backed by _scheme: Environment<ColorScheme>.
import SwiftUI
import TidyCore

/// Tints that follow the system scheme, for petals and paper alike.
struct SchemeTint: View {
    @Environment(\.colorScheme) private var _scheme

    var body: some View {
        Rectangle()
            .fill(_scheme == .dark ? AnyShapeStyle(Color.black.opacity(0.6)) : AnyShapeStyle(Color.white.opacity(0.6)))
            .ignoresSafeArea()
    }
}
