//
//  GuruIntents.swift
//  MyGuruSample
//
//  Created by Hanoch Mordkovich on 26/11/2026.
//
import AppIntents
import Foundation
import NonLidarSDK
import TechSeeGuru

// MARK: - Called by the Shortcut with every Wi-Fi reading

struct SendWifiDataIntent: AppIntent {

    static var title: LocalizedStringResource = "Send Wi-Fi Data"
    static var description = IntentDescription(
        "Hands one Wi-Fi reading to the app during a coverage scan."
    )
    static var openAppWhenRun = false

    @Parameter(title: "Payload")
    var payload: String

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let defaults: UserDefaults
        do {
            defaults = try GuruAppGroup.defaults()
        } catch {
            GuruDiagnosticLog.write("intent: no App Group (\(error)) -> stop")
            return .result(value: "stop")
        }
        var parsed = false

        if let data = payload.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            typealias Key = GuruStreamContract.ReadingKey
            let reading: [String: Any] = [
                Key.ssid: json["ssid"] as? String ?? "",
                Key.bssid: json["bssid"] as? String ?? "",
                Key.rssi: Self.int(json["rssi"]) ?? 0,
                Key.channel: Self.int(json["channel"]) ?? 0,
                Key.takenAt: Date().timeIntervalSince1970,
            ]
            defaults.set(reading, forKey: GuruStreamContract.latestReading)
            parsed = true
            // The reading as the Shortcut sent it, unmasked: this is the
            // tester's own network, in the tester's own log.
            GuruDiagnosticLog.write(
                "reading: ssid \"\(json["ssid"] as? String ?? "")\", "
                    + "bssid \(json["bssid"] as? String ?? ""), "
                    + "rssi \(Self.int(json["rssi"]) ?? 0), channel \(Self.int(json["channel"]) ?? 0)"
            )
        }

        let keepGoing = GuruStreamContract.shouldKeepStreamingFromIntent(in: defaults)
        let flag = defaults.bool(forKey: GuruStreamContract.keepStreaming)
        let age = Date().timeIntervalSince1970 - defaults.double(forKey: GuruStreamContract.hostLastSeenAt)
        GuruDiagnosticLog.write(
            "intent: payload \(payload.count) chars, parsed \(parsed), flag \(flag), "
                + "host seen \(String(format: "%.1f", age)) s ago, "
                + "flow watching here \(GuruStreamPresence.isFlowWatchingHere) "
                + "-> \(keepGoing ? "continue" : "stop")"
        )
        return .result(value: keepGoing ? "continue" : "stop")
    }

    private static func int(_ value: Any?) -> Int? {
        if let int = value as? Int { return int }
        if let string = value as? String { return Int(string) }
        return nil
    }
}

// MARK: - Polled by the Shortcut after every reading

struct GetRefreshWiFiStateIntent: AppIntent {

    static var title: LocalizedStringResource = "Get Refresh WiFi State"
    static var description = IntentDescription(
        "Tells the Shortcut whether to turn Wi-Fi off and on again."
    )
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let shouldRefresh = RefreshWiFiState.shouldRefresh
        if shouldRefresh {
            RefreshWiFiState.shouldRefresh = false
        }
        return .result(value: shouldRefresh ? "refresh" : "no")
    }
}
