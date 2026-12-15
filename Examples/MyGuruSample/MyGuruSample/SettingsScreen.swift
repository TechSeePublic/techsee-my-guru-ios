import SwiftUI
import TechSeeGuru

/// The host's configuration: the Guru account, the scan locations and the
/// brand colors. Also says which SDK and app build this is.
struct SettingsScreen: View {
    @ObservedObject private var branding = GuruBranding.shared
    @AppStorage("guru.environment") private var guruEnvironment = DemoCredentials.environment
    @AppStorage("guru.apiKey") private var guruAPIKey = DemoCredentials.apiKey
    @AppStorage("guru.apiSecret") private var guruAPISecret = DemoCredentials.apiSecret
    @AppStorage("guru.customerID") private var guruCustomerID = DemoCredentials.customerID

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("Settings")
                    .font(.system(size: 28, weight: .bold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 12)

                SectionTitle("Guru account")
                VStack(spacing: 0) {
                    credentialField("Environment", text: $guruEnvironment)
                    Divider()
                    credentialField("API key", text: $guruAPIKey)
                    Divider()
                    credentialField("API secret", text: $guruAPISecret, isSecret: true)
                    Divider()
                    credentialField("Customer ID", text: $guruCustomerID)
                }
                .card()

                SectionTitle("Scan location").padding(.top, 10)
                NavigationLink(value: Route.locationLists) { row("Floors and rooms", "house") }
                    .buttonStyle(.plain)
                    .card()

                SectionTitle("SDK branding").padding(.top, 10)
                Text("Pick a palette. This app uses it at once, and the SDK's screens "
                     + "use it on the next scan.")
                    .font(.system(size: 13)).foregroundStyle(Palette.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 0) {
                    ForEach(GuruBrandPalette.all) { palette in
                        paletteRow(palette)
                        if palette.id != GuruBrandPalette.all.last?.id { Divider() }
                    }
                }
                .card()

                GuruThemePreview(theme: branding.palette.theme)

                SectionTitle("About").padding(.top, 10)
                VStack(spacing: 0) {
                    // Read from the SDK, so it is always the one linked in.
                    infoRow("SDK version", GuruSDKVersion.current)
                    Divider()
                    infoRow("App version", Self.appVersion)
                    Divider()
                    infoRow("App build", Self.appBuild)
                }
                .card()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 96)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.card.ignoresSafeArea())
    }

    private static let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-"
    private static let appBuild = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "-"

    private func paletteRow(_ palette: GuruBrandPalette) -> some View {
        let isOn = branding.palette == palette
        return Button { branding.palette = palette } label: {
            HStack(spacing: 12) {
                Circle().fill(palette.accent.light).frame(width: 26, height: 26)
                Text(palette.name).font(.system(size: 15, weight: .semibold))
                Spacer()
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isOn ? palette.accent.light : Palette.secondary)
            }
            .foregroundStyle(Color.primary)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func infoRow(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name).foregroundStyle(Palette.secondary)
            Spacer()
            Text(value).fontWeight(.semibold)
        }
        .font(.system(size: 14))
        .padding(.vertical, 14)
    }

    private func credentialField(_ name: String, text: Binding<String>, isSecret: Bool = false) -> some View {
        HStack {
            Text(name)
                .font(.system(size: 13))
                .foregroundStyle(Palette.secondary)
                .frame(width: 96, alignment: .leading)
            Group {
                if isSecret {
                    SecureField(name, text: text)
                } else {
                    TextField(name, text: text)
                }
            }
            .font(.system(size: 13, design: .monospaced))
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 12)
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

/// The SDK's own header and buttons, drawn with the picked palette.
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
