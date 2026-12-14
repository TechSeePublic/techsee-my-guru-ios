import SwiftUI
import TechSeeGuru

/// One color a host can set on the SDK's theme.
struct GuruColorSlot: Identifiable {
    let id: String
    let title: String
    /// What it colors on the SDK's screens.
    let detail: String
    let path: WritableKeyPath<GuruTheme, GuruColorToken>
    var hasOpacity = false
}

/// The colors picked in Settings, kept between launches and turned into the
/// `GuruTheme` the SDK is configured with.
///
/// Every color the SDK lets a host set is here: `GuruTheme.colors` and
/// `GuruTheme.signal`. A slot nobody picked keeps the SDK's default. A picked
/// color is used in both light and dark appearance.
@MainActor
final class GuruColorChoices: ObservableObject {
    static let shared = GuruColorChoices()

    private static let storageKey = "guru.colors"

    /// Slot id to "#RRGGBBAA".
    @Published private var picked: [String: String] {
        didSet { UserDefaults.standard.set(picked, forKey: Self.storageKey) }
    }

    private init() {
        picked = UserDefaults.standard.dictionary(forKey: Self.storageKey) as? [String: String] ?? [:]
    }

    /// What to pass as `GuruConfiguration.theme`.
    var theme: GuruTheme {
        var theme = GuruTheme.default
        for slot in Self.slots {
            guard let hex = picked[slot.id], let color = Color(hexRGBA: hex) else { continue }
            theme[keyPath: slot.path] = GuruColorToken(color)
        }
        return theme
    }

    var hasPicks: Bool { !picked.isEmpty }

    func isPicked(_ slot: GuruColorSlot) -> Bool { picked[slot.id] != nil }

    /// The picked color, or the SDK's default for the appearance on screen.
    func color(for slot: GuruColorSlot, scheme: ColorScheme) -> Color {
        theme[keyPath: slot.path].resolve(scheme)
    }

    func pick(_ color: Color, for slot: GuruColorSlot) { picked[slot.id] = color.hexRGBA }
    func reset(_ slot: GuruColorSlot) { picked[slot.id] = nil }
    func resetAll() { picked = [:] }

    /// The picked colors as they are in `theme`, for the scan log.
    static func describe(_ theme: GuruTheme) -> String {
        let changed = slots.filter { theme[keyPath: $0.path] != GuruTheme.default[keyPath: $0.path] }
        guard !changed.isEmpty else { return "the SDK's defaults" }
        return changed
            .map { "\($0.id) \(theme[keyPath: $0.path].light.hexRGBA)" }
            .joined(separator: ", ")
    }

    struct Group: Identifiable {
        let title: String
        var note: String?
        let slots: [GuruColorSlot]
        var id: String { title }
    }

    static let groups: [Group] = [
        Group(title: "Brand", slots: [
            GuruColorSlot(id: "accent", title: "Accent",
                          detail: "Main buttons, step numbers and selected chips.", path: \.colors.accent),
            GuruColorSlot(id: "onAccent", title: "On accent",
                          detail: "Text on accent buttons, and text over the dimmed camera.",
                          path: \.colors.onAccent),
        ]),
        Group(title: "Backgrounds", slots: [
            GuruColorSlot(id: "surface", title: "Page",
                          detail: "Page, header and results sheet.", path: \.colors.surface),
            GuruColorSlot(id: "surfaceRaised", title: "Cards",
                          detail: "Cards, the details panel and the network card on the scan.",
                          path: \.colors.surfaceRaised),
            GuruColorSlot(id: "surfaceSunken", title: "Wells",
                          detail: "Suggestion chips and the menu arrow disc.", path: \.colors.surfaceSunken),
            GuruColorSlot(id: "surfaceDeep", title: "Behind the map",
                          detail: "Behind the 3D map on the results screen.", path: \.colors.surfaceDeep),
            GuruColorSlot(id: "separator", title: "Lines",
                          detail: "Dividers, borders and the disabled Save button.", path: \.colors.separator),
            GuruColorSlot(id: "scrim", title: "Dimming",
                          detail: "Over the camera while processing or after a scan error.",
                          path: \.colors.scrim, hasOpacity: true),
        ]),
        Group(title: "Text", slots: [
            GuruColorSlot(id: "onSurface", title: "Main text",
                          detail: "Titles, body text, icons and the Cancel outline.", path: \.colors.onSurface),
            GuruColorSlot(id: "onSurfaceMuted", title: "Secondary text",
                          detail: "Captions, placeholders and small icons.", path: \.colors.onSurfaceMuted),
            GuruColorSlot(id: "success", title: "Success",
                          detail: "Check marks and the tracking-restored icon.", path: \.colors.success),
        ]),
        Group(title: "Signal strength",
              note: "The connection badge on the scan, and the rating word and chip in the results. "
                + "Picking any signal color here turns off the gradient set by the account admin. "
                + "The heatmap itself is drawn by the scan engine and does not follow these.",
              slots: [
            GuruColorSlot(id: "signal.excellent", title: "Excellent", detail: "", path: \.signal.excellent),
            GuruColorSlot(id: "signal.good", title: "Good", detail: "", path: \.signal.good),
            GuruColorSlot(id: "signal.fair", title: "Fair", detail: "", path: \.signal.fair),
            GuruColorSlot(id: "signal.weak", title: "Weak", detail: "", path: \.signal.weak),
        ]),
        Group(title: "Signal scale",
              note: "The scale bar under the map in the results, strongest first.",
              slots: (0..<GuruTheme.default.signal.heatStops.count).map { index in
            GuruColorSlot(id: "signal.heat\(index)", title: "Stop \(index + 1)", detail: "",
                          path: \.signal.heatStops[index])
        }),
        Group(title: "Not shown yet",
              note: "The SDK accepts these, but no SDK screen draws them in this version.",
              slots: [
            GuruColorSlot(id: "critical", title: "Error", detail: "Error text under a field.",
                          path: \.colors.critical),
            GuruColorSlot(id: "onCritical", title: "On error", detail: "Text on the error color.",
                          path: \.colors.onCritical),
            GuruColorSlot(id: "scaleFilled", title: "Scale, filled",
                          detail: "The filled part of a scale, like survey stars.", path: \.colors.scaleFilled),
            GuruColorSlot(id: "scaleTrack", title: "Scale, empty",
                          detail: "The empty part of a scale.", path: \.colors.scaleTrack),
        ]),
    ]

    static let slots = groups.flatMap(\.slots)
}

extension Color {
    /// "#RRGGBBAA", in sRGB.
    var hexRGBA: String {
        var (red, green, blue, alpha) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        UIColor(self).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let byte = { (value: CGFloat) in Int((min(max(value, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X%02X", byte(red), byte(green), byte(blue), byte(alpha))
    }

    init?(hexRGBA: String) {
        guard hexRGBA.count == 9, hexRGBA.hasPrefix("#"),
              let value = UInt32(hexRGBA.dropFirst(), radix: 16) else { return nil }
        self.init(.sRGB,
                  red: Double((value >> 24) & 0xFF) / 255,
                  green: Double((value >> 16) & 0xFF) / 255,
                  blue: Double((value >> 8) & 0xFF) / 255,
                  opacity: Double(value & 0xFF) / 255)
    }
}
