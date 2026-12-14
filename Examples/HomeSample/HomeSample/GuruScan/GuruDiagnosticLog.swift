import Foundation
import TechSeeGuru

/// Writes one line at a time to `Documents/guru-diagnostic.log`.
///
/// The app's own notes and the SDK's log, in one file a tester can get at
/// without a cable: Settings > Scan log shows it and shares it, and the Files app
/// lists it under On My iPhone > HomeSample.
///
/// This is the host's choice, not the SDK's. The SDK writes nothing anywhere
/// until an app hands it a sink; this app's sink is at the bottom of the file.
enum GuruDiagnosticLog {

    private static let queue = DispatchQueue(label: "com.homesample.app.guru-diagnostic")
    private static let stamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()

    private static let day: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static var fileURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent("guru-diagnostic.log")
    }

    /// Past this the oldest half is dropped, so the file cannot grow for ever
    /// on a tester's phone.
    private static let sizeLimit = 2_000_000

    /// Everything written so far. Waits for lines still on their way in.
    static func contents() -> String {
        queue.sync {
            guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return "" }
            return String(decoding: data, as: UTF8.self)
        }
    }

    static func clear() {
        queue.sync {
            guard let fileURL else { return }
            try? FileManager.default.removeItem(at: fileURL)
        }
    }

    private static func trimIfNeeded(_ url: URL) {
        guard let size = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? Int,
              size > sizeLimit, let data = try? Data(contentsOf: url) else { return }
        var tail = data.suffix(sizeLimit / 2)
        if let newline = tail.firstIndex(of: 0x0A) { tail = tail[tail.index(after: newline)...] }
        try? Data(tail).write(to: url, options: .atomic)
    }

    static func write(_ message: String) {
        let now = Date()
        let line = "\(day.string(from: now)) \(stamp.string(from: now)) "
            + "[pid \(ProcessInfo.processInfo.processIdentifier)] \(message)\n"
        queue.async {
            guard let url = fileURL else { return }
            trimIfNeeded(url)
            let data = Data(line.utf8)
            guard let handle = try? FileHandle(forWritingTo: url) else {
                try? data.write(to: url)
                return
            }
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        }
    }
}

/// The SDK's own log, into the same file.
final class GuruDiagnosticSink: GuruLogSink {
    static let shared = GuruDiagnosticSink()

    func log(_ level: GuruLogLevel, message: String, category: String) {
        GuruDiagnosticLog.write("[sdk/\(category)] \(level): \(message)")
    }
}
