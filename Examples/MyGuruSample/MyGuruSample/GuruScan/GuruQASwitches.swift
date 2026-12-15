import Foundation

/// Failures and recordings a tester can ask for, because nothing on a real
/// phone produces them on demand. The app has no screen for them: each is a
/// launch argument (`-qa.replayScan YES`) or a `defaults write` on the
/// simulator. Read when a scan is prepared, so a change takes effect on the
/// next scan.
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
