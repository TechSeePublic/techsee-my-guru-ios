import SwiftUI

/// Settings > Scan log: what the app and the SDK wrote, for a tester to read and
/// send without a cable.
struct DiagnosticLogScreen: View {
    @State private var text = ""
    @State private var askClear = false

    var body: some View {
        Screen("Scan log") {
            HStack(spacing: 12) {
                if let url = GuruDiagnosticLog.fileURL, !text.isEmpty {
                    ShareLink(item: url) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                Button { reload() } label: {
                    Label("Refresh", systemImage: "arrow.clockwise").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                Button(role: .destructive) { askClear = true } label: {
                    Label("Clear", systemImage: "trash").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(text.isEmpty)
            }
            .font(.system(size: 14, weight: .semibold))

            Text("Also in the Files app: On My iPhone > HomeSample > guru-diagnostic.log")
                .font(.system(size: 12)).foregroundStyle(Palette.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(text.isEmpty ? "Nothing logged yet. Run a scan and come back." : tail)
                .font(.system(size: 11, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Palette.tile, in: RoundedRectangle(cornerRadius: 14))
        }
        .onAppear(perform: reload)
        .confirmationDialog("Clear the scan log?", isPresented: $askClear, titleVisibility: .visible) {
            Button("Clear", role: .destructive) {
                GuruDiagnosticLog.clear()
                reload()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    /// The newest lines only: the whole file goes out through Share, and a
    /// long one is slow to lay out.
    private var tail: String {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: true)
        let shown = lines.suffix(300)
        let prefix = lines.count > shown.count
            ? "… \(lines.count - shown.count) earlier lines; Share sends them all\n" : ""
        return prefix + shown.joined(separator: "\n")
    }

    private func reload() {
        text = GuruDiagnosticLog.contents()
    }
}
