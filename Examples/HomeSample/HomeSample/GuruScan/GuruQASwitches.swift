import SwiftUI

/// Failures a tester can ask for, because nothing on a real phone produces
/// them on demand. Read when a scan is prepared, so a change takes effect on
/// the next scan.
struct GuruQASwitches {
    enum Key {
        static let failFirstUpload = "qa.failFirstUpload"
        static let unsupportedDevice = "qa.unsupportedDevice"
        static let noAccountSettings = "qa.noAccountSettings"
        static let noFloor = "qa.noFloor"
        static let recordScan = "qa.recordScan"
        static let replayScan = "qa.replayScan"
    }

    var failFirstUpload = false
    var unsupportedDevice = false
    var noAccountSettings = false
    var noFloor = false
    /// Write the next scan to `guru-scan-trace.json`.
    var recordScan = false
    /// Play `guru-scan-trace.json` in place of the camera and the Shortcut.
    var replayScan = false

    static var current: GuruQASwitches {
        let defaults = UserDefaults.standard
        return GuruQASwitches(
            failFirstUpload: defaults.bool(forKey: Key.failFirstUpload),
            unsupportedDevice: defaults.bool(forKey: Key.unsupportedDevice),
            noAccountSettings: defaults.bool(forKey: Key.noAccountSettings),
            noFloor: defaults.bool(forKey: Key.noFloor),
            recordScan: defaults.bool(forKey: Key.recordScan),
            replayScan: defaults.bool(forKey: Key.replayScan)
        )
    }

    var summary: String {
        let on = [
            failFirstUpload ? "failFirstUpload" : nil,
            unsupportedDevice ? "unsupportedDevice" : nil,
            noAccountSettings ? "noAccountSettings" : nil,
            noFloor ? "noFloor" : nil,
            recordScan ? "recordScan" : nil,
            replayScan ? "replayScan" : nil,
        ].compactMap { $0 }
        return on.isEmpty ? "all off" : on.joined(separator: ", ")
    }
}

/// Settings > QA switches.
struct QASwitchesScreen: View {
    @AppStorage(GuruQASwitches.Key.failFirstUpload) private var failFirstUpload = false
    @AppStorage(GuruQASwitches.Key.unsupportedDevice) private var unsupportedDevice = false
    @AppStorage(GuruQASwitches.Key.noAccountSettings) private var noAccountSettings = false
    @AppStorage(GuruQASwitches.Key.noFloor) private var noFloor = false
    @AppStorage(GuruQASwitches.Key.recordScan) private var recordScan = false
    @AppStorage(GuruQASwitches.Key.replayScan) private var replayScan = false
    @State private var hasRecording = GuruScanTraces.hasRecording

    var body: some View {
        Screen("QA switches") {
            Text("For testing only. A switch takes effect on the next scan. "
                 + "Turn them all off for a normal scan.")
                .font(.system(size: 13)).foregroundStyle(Palette.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 0) {
                toggle("Fail the first upload", "\"Finish and Save\" fails once; \"Try again\" works.",
                       $failFirstUpload)
                toggle("Unsupported device", "The scan opens on the unsupported-device screen.",
                       $unsupportedDevice)
                toggle("No admin settings", "The scan uses the SDK's default colours and labels.",
                       $noAccountSettings)
                toggle("Launch without a floor", "The scan uses the admin default floor, or floor 1 if there is none.",
                       $noFloor)
            }
            .padding(.horizontal, 14)
            .background(Palette.tile, in: RoundedRectangle(cornerRadius: 14))

            SectionTitle("Scan without scanning").padding(.top, 10)
            Text("Record one real scan, then replay it as often as you like: the scan and "
                 + "its results run from the recording, with no camera, no Shortcut and "
                 + "no walking. The recording holds your Wi-Fi's name.")
                .font(.system(size: 13)).foregroundStyle(Palette.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 0) {
                toggle("Record the next scan", "Saved as guru-scan-trace.json when the scan closes.",
                       $recordScan)
                toggle("Replay the recorded scan",
                       hasRecording ? "The scan opens at once and plays the recording."
                                    : "Nothing recorded yet. Record a scan first.",
                       $replayScan)
                    .disabled(!hasRecording)
            }
            .padding(.horizontal, 14)
            .background(Palette.tile, in: RoundedRectangle(cornerRadius: 14))
            // One or the other: a replay recorded over the recording it is
            // playing would leave a copy with nothing new in it.
            .onChange(of: recordScan) { _, isOn in if isOn { replayScan = false } }
            .onChange(of: replayScan) { _, isOn in if isOn { recordScan = false } }
            .onAppear { hasRecording = GuruScanTraces.hasRecording }

            if hasRecording, let url = GuruScanTraces.fileURL {
                ShareLink(item: url) {
                    Label("Share the recording", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .font(.system(size: 14, weight: .semibold))
            }

            Button("Turn all off") {
                failFirstUpload = false
                unsupportedDevice = false
                noAccountSettings = false
                noFloor = false
                recordScan = false
                replayScan = false
            }
            .font(.system(size: 15, weight: .bold))
        }
    }

    private func toggle(_ title: String, _ detail: String, _ value: Binding<Bool>) -> some View {
        Toggle(isOn: value) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .semibold))
                Text(detail).font(.system(size: 12)).foregroundStyle(Palette.secondary)
            }
        }
        .padding(.vertical, 10)
    }
}
