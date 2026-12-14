import SwiftUI
import TechSeeGuru

/// The host's own screen, with the one button that runs the SDK's flow.
struct NetworkScreen: View {
    @StateObject private var guru = GuruScan()
    @State private var isStarting = false
    @State private var isShowingGuru = false
    /// Set while the Shortcuts app is in front, so coming back opens the scan.
    @State private var isWaitingForShortcut = false
    @State private var hasLeftForShortcut = false
    @State private var guruFloor = 1
    @State private var guruRoom = "Living room"
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    /// The floors and rooms to pick from, edited in Settings > Floors and rooms.
    @ObservedObject private var locations = GuruLocationLists.shared
    @AppStorage("guru.environment") private var guruEnvironment = DemoCredentials.environment
    @AppStorage("guru.apiKey") private var guruAPIKey = DemoCredentials.apiKey
    @AppStorage("guru.apiSecret") private var guruAPISecret = DemoCredentials.apiSecret
    @AppStorage("guru.customerID") private var guruCustomerID = DemoCredentials.customerID

    private var guruCredentials: GuruCredentials {
        let trimmed = { (value: String) in value.trimmingCharacters(in: .whitespacesAndNewlines) }
        return GuruCredentials(apiKey: trimmed(guruAPIKey), apiSecret: trimmed(guruAPISecret),
                               customerID: trimmed(guruCustomerID), environment: trimmed(guruEnvironment))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                RouterPicture()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 30)
                    .padding(.bottom, 14)

                Text("Online")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.online)

                VStack(spacing: 12) {
                    SectionTitle("Wi-Fi Coverage")

                    PrimaryButton(title: "Scan my Wi-Fi coverage", isBusy: isStarting) { startScan() }
                        .disabled(!guruCredentials.isComplete)
                        .opacity(guruCredentials.isComplete ? 1 : 0.5)

                    if let message = guru.message {
                        Text(message)
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.accent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    SectionTitle("Scan location").padding(.top, 10)
                    VStack(spacing: 0) {
                        if locations.usableFloors.isEmpty {
                            Text("No floors. The scan uses the account's default floor.")
                                .font(.system(size: 13)).foregroundStyle(Palette.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 10)
                        } else {
                            HStack {
                                Text("Floor").font(.system(size: 13)).foregroundStyle(Palette.secondary)
                                Spacer()
                                Picker("Floor", selection: $guruFloor) {
                                    ForEach(locations.usableFloors, id: \.self) { Text("\($0)").tag($0) }
                                }
                            }
                        }
                        if !locations.usableRooms.isEmpty {
                            Divider()
                            HStack {
                                Text("Room").font(.system(size: 13)).foregroundStyle(Palette.secondary)
                                Spacer()
                                Picker("Room", selection: $guruRoom) {
                                    ForEach(locations.usableRooms, id: \.self) { Text($0).tag($0) }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 4)
                    .background(Palette.tile, in: RoundedRectangle(cornerRadius: 14))
                    .onAppear(perform: keepLocationInLists)
                    .onChange(of: locations.floors) { keepLocationInLists() }
                    .onChange(of: locations.rooms) { keepLocationInLists() }

                    SectionTitle("Guru account").padding(.top, 10)
                    VStack(spacing: 0) {
                        credentialField("Environment", text: $guruEnvironment)
                        Divider()
                        credentialField("API key", text: $guruAPIKey)
                        Divider()
                        credentialField("API secret", text: $guruAPISecret, isSecret: true)
                        Divider()
                        credentialField("Customer ID", text: $guruCustomerID)
                    }
                    .padding(.horizontal, 14)
                    .background(Palette.tile, in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(16)
                .background(Palette.card)
            }
            .padding(.bottom, 96)
        }
        .background(Palette.page.ignoresSafeArea())
        .onOpenURL { shortcutCameBack(with: $0) }
        .onChange(of: scenePhase) { _, phase in shortcutAppChanged(to: phase) }
        .fullScreenCover(isPresented: $isShowingGuru) {
            if let session = guru.session {
                session.rootView { exit in
                    isShowingGuru = false
                    guru.ended(exit)
                }
            }
        }
    }

    /// The whole start, from one tap: sign in, say where the scan is, start
    /// listening, then run the Shortcut. The scan opens when the Shortcuts
    /// app hands back.
    private func startScan() {
        GuruDiagnosticLog.write("tapped Scan my Wi-Fi coverage")
        isStarting = true
        Task {
            keepLocationInLists()
            let floors = locations.usableFloors
            await guru.prepare(
                credentials: guruCredentials,
                floor: floors.contains(guruFloor) ? guruFloor : nil,
                room: locations.usableRooms.contains(guruRoom) ? guruRoom : nil
            )
            // A replayed scan brings its own readings: no Shortcut to run.
            if guru.session != nil, guru.isReplaying {
                isStarting = false
                GuruDiagnosticLog.write("presenting the replayed scan")
                isShowingGuru = true
                return
            }
            guard guru.session != nil, let url = GuruShortcut.runLink else {
                isStarting = false
                return
            }
            GuruDiagnosticLog.write("opening the Shortcut: \(url.absoluteString)")
            isWaitingForShortcut = true
            hasLeftForShortcut = false
            openURL(url) { accepted in
                guard !accepted else { return }
                GuruDiagnosticLog.write("the Shortcuts app did not open")
                stopWaiting()
                guru.message = "The Shortcuts app could not be opened."
            }
        }
    }

    /// The Shortcut opened this app with a URL: a failed run, or a good one.
    private func shortcutCameBack(with url: URL) {
        let installLink = guru.shortcutReturned(url)
        guard GuruShortcut.failureMessage(for: url) == nil else {
            stopWaiting()
            // The Shortcut is not on the phone: go straight to adding it.
            guard let installLink else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(500))
                openURL(installLink)
            }
            return
        }
        showScan()
    }

    /// Back in front after the Shortcuts app, with no URL: give a failure
    /// URL a moment to arrive, then open the scan.
    private func shortcutAppChanged(to phase: ScenePhase) {
        guard isWaitingForShortcut else { return }
        if phase == .background { hasLeftForShortcut = true }
        guard phase == .active, hasLeftForShortcut else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            showScan()
        }
    }

    /// A floor or room that was edited away gives way to the first one left.
    private func keepLocationInLists() {
        let floors = locations.usableFloors
        if !floors.contains(guruFloor), let first = floors.first { guruFloor = first }
        let rooms = locations.usableRooms
        if !rooms.contains(guruRoom), let first = rooms.first { guruRoom = first }
    }

    private func showScan() {
        guard isWaitingForShortcut, guru.session != nil else { return }
        stopWaiting()
        GuruDiagnosticLog.write("presenting the scan")
        isShowingGuru = true
    }

    private func stopWaiting() {
        isWaitingForShortcut = false
        hasLeftForShortcut = false
        isStarting = false
    }

    private func credentialField(_ name: String, text: Binding<String>, isSecret: Bool = false) -> some View {
        HStack {
            Text(name)
                .font(.system(size: 13))
                .foregroundStyle(Palette.secondary)
                .frame(width: 96, alignment: .leading)
            Group {
                if isSecret {
                    SecureField(name, text: text)
                } else {
                    TextField(name, text: text)
                }
            }
            .font(.system(size: 13, design: .monospaced))
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 12)
    }
}
