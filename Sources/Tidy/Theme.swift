// Tidy/Theme.swift — the colour scheme face of the app
// Evidence: Tidy/Theme.o exists in the original build; the pool shows a
// small private view here backed by _scheme: Environment<ColorScheme>.
import SwiftUI
import TidyCore

/// Motion and look switches that flow through the environment. Their
/// getters live in Theme.o (0x1002e2ea0 / 0x1002e2eb4 / 0x1002e2ec8).
extension EnvironmentValues {
    /// Petals and koi hold still — the user asked for calm.
    @Entry var animationsOff = false
    /// A middle gear: quick fades, no long flights.
    @Entry var quickAnimations = false
    /// Numbers without counting-up theatrics.
    @Entry var quietNumbers = false
}

/// Tints that follow the system scheme, for petals and paper alike.
struct SchemeTint: View {
    @Environment(\.colorScheme) private var _scheme

    var body: some View {
        Rectangle()
            .fill(_scheme == .dark ? AnyShapeStyle(Color.black.opacity(0.6)) : AnyShapeStyle(Color.white.opacity(0.6)))
            .ignoresSafeArea()
    }
}
