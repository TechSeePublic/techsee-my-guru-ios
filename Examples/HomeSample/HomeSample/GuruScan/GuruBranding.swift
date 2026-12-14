import SwiftUI
import TechSeeGuru

/// A set of brand colors a host gives the SDK, and uses on its own screens.
///
/// A host has one brand. This sample has three so the effect can be seen:
/// pick one in Settings and both the app and the SDK's screens follow it.
struct GuruBrandPalette: Identifiable, Equatable {
    let id: String
    let name: String
    /// The brand color: main buttons, step numbers and selected chips in the
    /// SDK, and the tab, button and links in this app.
    let accent: GuruColorToken
    /// Text on the brand color.
    let onAccent: GuruColorToken

    /// What to pass as `GuruConfiguration.theme`: the SDK's defaults with the
    /// brand colors changed. Every other color keeps the SDK's default.
    var theme: GuruTheme {
        var theme = GuruTheme.default
        theme.colors.accent = accent
        theme.colors.onAccent = onAccent
        return theme
    }

    /// The SDK's own colors, unchanged.
    static let slate = GuruBrandPalette(
        id: "slate", name: "Slate",
        accent: GuruTheme.default.colors.accent,
        onAccent: GuruTheme.default.colors.onAccent
    )
    // Each brand color has a light and a dark value, so white text stays
    // readable on it in both appearances.
    static let red = GuruBrandPalette(
        id: "red", name: "Red",
        accent: GuruColorToken(light: 0xD52B1E, dark: 0xD93F3F),
        onAccent: GuruColorToken(hex: 0xFFFFFF)
    )
    static let blue = GuruBrandPalette(
        id: "blue", name: "Blue",
        accent: GuruColorToken(light: 0x0B5FD9, dark: 0x2F6FE0),
        onAccent: GuruColorToken(hex: 0xFFFFFF)
    )

    static let all = [slate, red, blue]
}

/// The palette picked in Settings, kept between launches.
@MainActor
final class GuruBranding: ObservableObject {
    static let shared = GuruBranding()

    private static let storageKey = "guru.brandPalette"

    @Published var palette: GuruBrandPalette {
        didSet { UserDefaults.standard.set(palette.id, forKey: Self.storageKey) }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        palette = GuruBrandPalette.all.first { $0.id == saved } ?? .slate
    }

    /// The brand color for this app's own screens, which are always light.
    var accent: Color { palette.accent.light }
}
