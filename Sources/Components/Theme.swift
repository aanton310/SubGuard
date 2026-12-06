import SwiftUI

enum SubGuardTheme {
    static func pageBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark ? .black : Color(hex: "#F4F5F9")
    }

    static func cardBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "#111318") : .white
    }

    static func secondarySurface(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "#1A1D24") : Color(hex: "#ECEEF5")
    }

    static func cardBorder(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.09) : Color.black.opacity(0.06)
    }

    static let accent = Color(hex: "#38BDF8")
    static let indigo = Color(hex: "#6366F1")
}
