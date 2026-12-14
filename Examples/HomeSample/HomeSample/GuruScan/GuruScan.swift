import SwiftUI
import TechSeeGuru

/// What TechSee issues to the app.
struct GuruCredentials: Equatable {
    var apiKey = ""
    var apiSecret = ""
    var customerID = ""
    var environment = ""

    var isComplete: Bool {
        ![apiKey, apiSecret, customerID, environment].contains { $0.isEmpty }
    }
}

/// The Shortcut that reads Wi-Fi signal strength and hands it to this app.
///
/// A Shortcut can only call the App Intents of the app it was edited for,
/// so this app has its own copy, with its own name and install link.
enum GuruShortcut {

    /// The name the Shortcut has on the customer's phone.
    static let name = "HomeSample"

    /// The Shortcut's iCloud link, where the customer adds it.
    static let installLink = URL(string: "https://www.icloud.com/shortcuts/2641b1f856ad40b3ab8d95136ac647ba")

    /// This app's URL scheme, registered under URL Types. The Shortcuts app
    /// uses it to come back here when a run fails.
    static let callbackScheme = "homesample"

    /// Opens the Shortcuts app and runs the Shortcut.
    static var runLink: URL? {
        GuruShortcutLink.run(shortcutName: name, callbackScheme: callbackScheme)
    }

    /// What to tell the customer when `url` reports a failed run, or `nil`
    /// when `url` is not that.
    static func failureMessage(for url: URL) -> String? {
        guard GuruShortcutLink.callback(for: url, scheme: callbackScheme) == .error else {
            return nil
        }
        switch GuruShortcutLink.failure(for: url) {
        case .shortcutNotFound:
            return "The Wi-Fi Shortcut is not on this phone. Add it, then run it again."
        case .couldNotReturnToApp:
            return "The Wi-Fi Shortcut ran but could not open this app. It was made for a different app."
        case .unknown:
            return "The Wi-Fi Shortcut could not run. Try again."
        }
    }
}

/// One Wi-Fi coverage scan, from sign-in to the SDK's exit.
///
/// The app owns everything in front of the camera: where the scan is, and
/// getting the Shortcut running. The SDK shows the scan and its results.
@MainActor
final class GuruScan: ObservableObject {

    /// Set once `prepare` has succeeded. Present `session.rootView` from it.
    @Published private(set) var session: GuruSession?

    /// Why the scan could not start or stopped, in words for the customer.
    @Published var message: String?

    /// Whether the prepared scan plays a recording (Settings > QA switches).
    /// It needs no Shortcut: present it straight away.
    private(set) var isReplaying = false

    /// Set while the scan is being written down, and saved when it ends.
    private var recorder: ScanTraceRecorder?

    /// Signs in, says where the scan is, and starts listening for readings.
    /// Call this before running the Shortcut.
    init() { GuruDiagnosticLog.write("GuruScan created") }
    deinit { GuruDiagnosticLog.write("GuruScan released") }

    /// `floor` is the floor's number, given to the SDK as it is. With none
    /// the SDK takes the account admin's default floor. The room is only
    /// ever the one given here: the SDK takes none from the admin.
    func prepare(credentials: GuruCredentials, floor: Int?, room: String?) async {
        GuruDiagnosticLog.write("prepare: start (had a session: \(session != nil))")
        message = nil
        session?.end()
        session = nil
        isReplaying = false
        recorder = nil
        do {
            var configuration = GuruConfiguration.hostAuthenticated(
                apiKey: credentials.apiKey,
                apiSecret: credentials.apiSecret,
                customerID: credentials.customerID,
                environment: GuruEnvironment(subdomain: credentials.environment),
                // The colors picked in Settings. See `GuruColorChoices`.
                theme: GuruColorChoices.shared.theme
            )
            configuration.core.uploadsEnabled = true
            configuration.core.upload = GuruUploadSettings(room: .sdkCreated, consent: .given())
            configuration.core.sinks.log = GuruDiagnosticSink.shared
            configuration.core.sinks.minimumLogLevel = .debug

            // Every text the SDK's screens show, from `GuruTexts.json` next
            // to this file. Change a text there and it replaces the SDK's
            // default; a key left out keeps the default. A file the SDK
            // cannot read is logged and the defaults are used.
            do {
                configuration.content = try GuruScreenContent(jsonResource: "GuruTexts")
            } catch {
                GuruDiagnosticLog.write("prepare: GuruTexts.json was not used: \(error)")
            }

            // The tester's switches (Settings > QA switches). All off unless
            // somebody turned one on.
            let qa = GuruQASwitches.current

            // A recorded scan in place of the camera. The recording feeds
            // the Wi-Fi readings too, so the SDK is told not to wait for the
            // Shortcut's before it opens.
            if qa.replayScan, let trace = GuruScanTraces.load() {
                configuration.scanEngine = ReplayScanEngine(trace: trace)
                configuration.content.requiresWiFi = false
                isReplaying = true
            }

            let session = try TechSeeGuru.session(configuration)
            GuruDiagnosticLog.write(
                "prepare: theme colors \(GuruColorChoices.describe(session.configuration.theme))"
            )
            session.debug.forcedUploadFailure = qa.failFirstUpload
                ? .server(status: 500, reason: "forced by the QA switch") : nil
            session.debug.forcesUnsupportedDevice = qa.unsupportedDevice
            session.debug.forcesAccountSettingsUnavailable = qa.noAccountSettings
            if qa.recordScan, !isReplaying {
                let recorder = ScanTraceRecorder(
                    about: "HomeSample, SDK \(GuruSDKVersion.current), "
                        + "floor \(floor.map(String.init) ?? "none"), "
                        + "room \(room ?? "none")"
                )
                session.debug.scanTraceRecorder = recorder
                self.recorder = recorder
            }
            GuruDiagnosticLog.write("prepare: QA switches \(qa.summary)")
            listen(to: session)

            _ = try await session.authenticate()
            // The account admin's default floor is what a scan given no
            // floor is saved under. The admin's default room is never used.
            let scan = session.accountSettings?.scan
            let given = qa.noFloor ? nil : floor
            session.setScanLocation(floor: given, room: room)
            GuruDiagnosticLog.write(
                "prepare: floor \(given.map(String.init) ?? "none given"), "
                    + "room \(room.map { "\"\($0)\"" } ?? "none given"); "
                    + "account default floor \(scan?.defaultFloor.map(String.init) ?? "none")"
                    + (qa.noFloor ? " (no floor: QA switch)" : "")
            )
            session.beginSignalFeed()
            self.session = session
            GuruDiagnosticLog.write(
                "prepare: listening (stream active: \(session.isStreamActive), "
                    + "app group: \(session.diagnoseIntegration()))"
            )
        } catch {
            GuruDiagnosticLog.write("prepare: failed \(error)")
            message = Self.describe(error)
        }
    }

    private var eventLog: Task<Void, Never>?

    /// Writes every callback the SDK sends to the scan log, which is how a
    /// tester sees "opened", "uploaded" and the rest.
    private func listen(to session: GuruSession) {
        eventLog?.cancel()
        eventLog = Task { [weak session] in
            guard let events = session?.events else { return }
            for await event in events {
                switch event {
                case .uploaded(let result):
                    GuruDiagnosticLog.write(
                        "callback: uploaded, floor \(result.floor), room \"\(result.room)\", "
                            + "session \(result.sessionID)"
                    )
                case .uploadFailed(let error):
                    GuruDiagnosticLog.write("callback: uploadFailed \(error.code)")
                    // Once is enough: "Try again" then sends it for real.
                    session?.debug.forcedUploadFailure = nil
                case .failed(let error):
                    GuruDiagnosticLog.write("callback: failed \(error.code)")
                default:
                    GuruDiagnosticLog.write("callback: \(event)")
                }
            }
        }
    }

    /// Call from `onOpenURL`. Shows why a Shortcut run failed.
    ///
    /// Returns the Shortcut's install link when the Shortcut is missing from
    /// the phone, for the caller to open. `nil` otherwise.
    func shortcutReturned(_ url: URL) -> URL? {
        GuruDiagnosticLog.write("opened by URL: \(url.absoluteString)")
        guard let failure = GuruShortcut.failureMessage(for: url) else { return nil }
        message = failure
        guard GuruShortcutLink.failure(for: url) == .shortcutNotFound else { return nil }
        return GuruShortcut.installLink
    }

    /// Call from the flow's `onExit`.
    func ended(_ exit: GuruExit) {
        GuruDiagnosticLog.write("flow ended: \(exit)")
        if let recorder {
            GuruScanTraces.save(recorder.trace())
            self.recorder = nil
        }
        if case .failed(let error) = exit {
            // From 0.1.0-alpha.5 the SDK says these two on a screen of its
            // own before it exits, so they are not said a second time here.
            let alreadySaid = error == .cameraDenied || error == .unsupportedDevice
            message = alreadySaid ? nil : Self.describe(error)
        }
        session?.end()
        session = nil
    }

    private static func describe(_ error: Error) -> String {
        guard let error = error as? GuruError else { return error.localizedDescription }
        switch error {
        case .cameraDenied:
            return "Allow the camera for this app in Settings, then try again."
        case .wifiUnavailable:
            return "Turn Wi-Fi on and join the network you want to test."
        case .stream:
            return "No Wi-Fi readings are arriving. Run the Shortcut again."
        default:
            return error.errorDescription ?? error.localizedDescription
        }
    }
}
