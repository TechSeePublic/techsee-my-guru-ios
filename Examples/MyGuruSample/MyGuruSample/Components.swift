import SwiftUI

enum Palette {
    static let page = Color(red: 0.965, green: 0.965, blue: 0.965)
    static let card = Color.white
    static let tile = Color(red: 0.955, green: 0.955, blue: 0.955)
    /// The brand color of the palette picked in Settings.
    @MainActor static var accent: Color { GuruBranding.shared.accent }
    static let online = Color(red: 0.0, green: 0.55, blue: 0.24)
    static let secondary = Color(red: 0.42, green: 0.42, blue: 0.42)
}

struct TabBar: View {
    @Binding var tab: AppTab
    @ObservedObject private var branding = GuruBranding.shared

    var body: some View {
        HStack(spacing: 0) {
            item("Home", "house", .home)
            item("Settings", "gearshape", .settings)
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        .padding(.horizontal, 72)
    }

    private func item(_ title: String, _ symbol: String, _ page: AppTab) -> some View {
        let isOn = tab == page
        return Button {
            withAnimation(.snappy(duration: 0.2)) { tab = page }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: symbol).font(.system(size: 18))
                Text(title).font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(isOn ? branding.accent : Color.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(isOn ? Color.black.opacity(0.07) : .clear, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.system(size: 19, weight: .bold))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A pushed screen: back arrow, centred title, scrolling content.
struct Screen<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text(title).font(.system(size: 16, weight: .bold))
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.primary)
                            .frame(width: 38, height: 38)
                            .background(Palette.tile, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Back")
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 52)

            ScrollView {
                VStack(spacing: 14) { content }
                    .padding(16)
                    .padding(.bottom, 96)
            }
        }
        .background(Palette.card.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct PrimaryButton: View {
    let title: String
    var isBusy = false
    let action: () -> Void
    @ObservedObject private var branding = GuruBranding.shared

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isBusy { ProgressView().tint(.white) }
                Text(title).font(.system(size: 15, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(branding.accent, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
    }
}

/// A drawing of a router, not a photograph of anybody's.
struct RouterPicture: View {
    var isBlinking = false
    @State private var isDim = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse().fill(Color.black.opacity(0.08)).frame(width: 120, height: 14).offset(y: 6)
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(colors: [.white, Color(white: 0.86)],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(width: 84, height: 116)
                .overlay {
                    Circle().fill(isBlinking ? Color.orange : Palette.online)
                        .frame(width: 6, height: 6)
                        .opacity(isBlinking && isDim ? 0.15 : 1)
                }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5).repeatForever()) { isDim = true }
        }
    }
}
