import SwiftUI
import TechSeeGuru

/// The SDK's version, its colors, and the tester's tools.
struct SettingsScreen: View {
    @ObservedObject private var colors = GuruColorChoices.shared
    @Environment(\.colorScheme) private var scheme
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("Settings")
                    .font(.system(size: 28, weight: .bold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 12)

                SectionTitle("TechSeeGuru SDK")
                HStack {
                    Text("SDK version").foregroundStyle(Palette.secondary)
                    Spacer()
                    // Read from the SDK, so it is always the one linked in.
                    Text(GuruSDKVersion.current).fontWeight(.semibold)
                }
                .font(.system(size: 14))
                .padding(.vertical, 14)
                .card()

                VStack(spacing: 0) {
                    NavigationLink(value: Route.diagnosticLog) { row("Scan log", "doc.text") }
                    Divider()
                    NavigationLink(value: Route.qaSwitches) { row("QA switches", "switch.2") }
                    Divider()
                    NavigationLink(value: Route.locationLists) { row("Floors and rooms", "house") }
                    if let link = GuruShortcut.installLink {
                        Divider()
                        Button { openURL(link) } label: { row("Add the Wi-Fi Shortcut", "square.stack.3d.down.right") }
                    }
                }
                .buttonStyle(.plain)
                .card()

                SectionTitle("SDK colors").padding(.top, 10)
                Text("Each color is passed to the SDK in its theme and used on the next scan. "
                     + "A color you have not picked stays the SDK's default.")
                    .font(.system(size: 13)).foregroundStyle(Palette.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                GuruThemePreview(theme: colors.theme)

                ForEach(GuruColorChoices.groups) { group in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(group.title).font(.system(size: 13, weight: .bold))
                        if let note = group.note { Text(note).font(.system(size: 12)) }
                    }
                    .foregroundStyle(Palette.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 6)
                    VStack(spacing: 0) {
                        ForEach(group.slots) { slot in
                            picker(slot)
                            if slot.id != group.slots.last?.id { Divider() }
                        }
                    }
                    .card()
                }

                Button("Reset all colors") { colors.resetAll() }
                    .font(.system(size: 15, weight: .bold))
                    .disabled(!colors.hasPicks)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 96)
        }
        .background(Palette.card.ignoresSafeArea())
    }

    private func picker(_ slot: GuruColorSlot) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.title).font(.system(size: 15, weight: .semibold))
                if !slot.detail.isEmpty {
                    Text(slot.detail).font(.system(size: 12)).foregroundStyle(Palette.secondary)
                }
            }
            Spacer(minLength: 0)
            if colors.isPicked(slot) {
                Button { colors.reset(slot) } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("Reset \(slot.title)")
            }
            ColorPicker(slot.title, selection: Binding(
                get: { colors.color(for: slot, scheme: scheme) },
                set: { colors.pick($0, for: slot) }
            ), supportsOpacity: slot.hasOpacity)
            .labelsHidden()
        }
        .padding(.vertical, 10)
    }

    private func row(_ title: String, _ symbol: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 15)).frame(width: 24)
            Text(title).font(.system(size: 15, weight: .semibold))
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                .foregroundStyle(Palette.secondary)
        }
        .foregroundStyle(Color.primary)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

/// The SDK's own header, buttons and text field, drawn with the picked theme.
private struct GuruThemePreview: View {
    let theme: GuruTheme
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = GuruPalette(theme: theme, scheme: scheme)
        VStack(spacing: 12) {
            GuruScreenHeader("Preview")
            Text("Main text").foregroundStyle(palette.onSurface)
            Text("Secondary text").font(.footnote).foregroundStyle(palette.onSurfaceMuted)
            Button("Main button") {}.buttonStyle(.guruPrimary)
            HStack(spacing: 12) {
                Button("Pill") {}.buttonStyle(.guruPill)
                Button("Quiet") {}.buttonStyle(.guruQuiet)
            }
            HStack(spacing: 0) {
                ForEach(Array(theme.signal.gradientStops.enumerated()), id: \.offset) { stop in
                    stop.element.resolve(scheme)
                }
            }
            .frame(height: 10)
            .clipShape(Capsule())
        }
        .padding(14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(palette.separator))
        .guruTheme(theme)
    }
}

private extension View {
    func card() -> some View {
        padding(.horizontal, 14)
            .background(Palette.tile, in: RoundedRectangle(cornerRadius: 14))
    }
}
