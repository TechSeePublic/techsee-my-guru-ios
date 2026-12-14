import SwiftUI

/// The sample host for the TechSeeGuru SDK: one screen that runs the SDK's
/// flow and one that sets it up. The integration itself is in `GuruScan/`.
@main
struct HomeSampleApp: App {
    var body: some Scene {
        WindowGroup {
            Shell().tint(Palette.accent)
        }
    }
}

enum AppTab { case network, settings }

enum Route: Hashable { case diagnosticLog, qaSwitches, locationLists }

struct Shell: View {
    @State private var tab = AppTab.network

    var body: some View {
        ZStack(alignment: .bottom) {
            // Both stay alive so each tab keeps its place.
            page(.network) { NetworkScreen() }
            page(.settings) { SettingsScreen() }

            TabBar(tab: $tab).padding(.bottom, 4)
        }
        .background(Palette.page.ignoresSafeArea())
    }

    private func page<Root: View>(_ page: AppTab, @ViewBuilder root: () -> Root) -> some View {
        NavigationStack {
            root()
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .diagnosticLog: DiagnosticLogScreen()
                    case .qaSwitches: QASwitchesScreen()
                    case .locationLists: LocationListsScreen()
                    }
                }
        }
        .opacity(tab == page ? 1 : 0)
        .allowsHitTesting(tab == page)
    }
}
