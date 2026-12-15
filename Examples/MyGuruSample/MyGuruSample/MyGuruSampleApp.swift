import SwiftUI

/// The sample host for the TechSeeGuru SDK: one screen that runs the SDK's
/// flow and one that sets it up. The integration itself is in `GuruScan/`.
@main
struct MyGuruSampleApp: App {
    var body: some Scene {
        WindowGroup { Shell() }
    }
}

enum AppTab { case home, settings }

enum Route: Hashable { case locationLists }

struct Shell: View {
    @State private var tab = AppTab.home
    @ObservedObject private var branding = GuruBranding.shared

    var body: some View {
        ZStack(alignment: .bottom) {
            // Both stay alive so each tab keeps its place.
            page(.home) { HomeScreen() }
            page(.settings) { SettingsScreen() }

            TabBar(tab: $tab).padding(.bottom, 4)
        }
        .background(Palette.page.ignoresSafeArea())
        .tint(branding.accent)
    }

    private func page<Root: View>(_ page: AppTab, @ViewBuilder root: () -> Root) -> some View {
        NavigationStack {
            root()
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .locationLists: LocationListsScreen()
                    }
                }
        }
        .opacity(tab == page ? 1 : 0)
        .allowsHitTesting(tab == page)
    }
}
