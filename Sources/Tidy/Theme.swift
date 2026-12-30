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

/// The small capsule naming the folder a proposal moves into.
/// Evidence: fieldmd FolderChip { let name: String; let category: FileCategory }
/// (ReviewSheet's row builds it as `FolderChip?` from proposal.destinationFolder's
/// last path component and the proposal's category — closure 0x10014ab28,
/// 0x10014b24c-0x10014b374; a nil destination or a non-move gives nil). Body
/// 0x1002e4648 (Tidy/Theme): HStack(alignment: .center, spacing: 5) { Image(
/// systemName: "folder.fill").foregroundStyle(Studio.accentText); Text(name).foregroundStyle(
/// Studio.ink) }.font(.system(size: textScale * 11.5, weight: .semibold)).padding(.horizontal,
/// 9).frame(height: 22, alignment: .center).background(Capsule().fill(Studio.card)).overlay(
/// Capsule().strokeBorder(Studio.cardBorder, lineWidth: 1)) — StrokeStyle(lineWidth 1,
/// miterLimit 10) at 0x1002e4bb0, the circular/continuous corner comparison at
/// 0x1002e4c0c. The category is carried but not drawn.
struct FolderChip: View {
    let name: String
    let category: FileCategory

    var body: some View {
        HStack(alignment: .center, spacing: 5) {
            Image(systemName: "folder.fill")
                .foregroundStyle(Studio.accentText)
            Text(name)
                .foregroundStyle(Studio.ink)
        }
        .font(.system(size: Studio.textScale * 11.5, weight: .semibold))
        .padding(.horizontal, 9)
        .frame(height: 22, alignment: .center)
        .background(Capsule().fill(Studio.card))
        .overlay(Capsule().strokeBorder(Studio.cardBorder, lineWidth: 1))
    }
}
