import Foundation
import TechSeeGuru

/// One recorded scan, kept as a file, so it can be played back with no
/// camera and nobody walking (Settings > QA switches).
///
/// `Documents/guru-scan-trace.json`: the Files app lists it under
/// On My iPhone > HomeSample, and a file of that name put there by hand is
/// replayed the same way. It holds the Wi-Fi names of the place it was
/// recorded, so it is for a tester's own network.
enum GuruScanTraces {

    static var fileURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent("guru-scan-trace.json")
    }

    static var hasRecording: Bool {
        fileURL.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
    }

    /// The recording to replay, or `nil` with the reason logged.
    static func load() -> ScanTrace? {
        guard let fileURL, hasRecording else {
            GuruDiagnosticLog.write("replay: no guru-scan-trace.json to play")
            return nil
        }
        do {
            let trace = try ScanTrace(contentsOf: fileURL)
            GuruDiagnosticLog.write(
                "replay: loaded \(trace.entries.count) entries, "
                    + "\(Int(trace.duration)) s (\(trace.about ?? "no description"))"
            )
            return trace
        } catch {
            GuruDiagnosticLog.write("replay: guru-scan-trace.json could not be read: \(error)")
            return nil
        }
    }

    /// Replaces the last recording with this one. An empty one is not kept:
    /// a scan that never opened would wipe a good recording.
    static func save(_ trace: ScanTrace) {
        guard let fileURL, !trace.entries.isEmpty else {
            GuruDiagnosticLog.write("record: nothing was recorded, the last recording is kept")
            return
        }
        do {
            try trace.write(to: fileURL)
            GuruDiagnosticLog.write(
                "record: saved \(trace.entries.count) entries, \(Int(trace.duration)) s, "
                    + "to guru-scan-trace.json"
            )
        } catch {
            GuruDiagnosticLog.write("record: could not save the recording: \(error)")
        }
    }
}
