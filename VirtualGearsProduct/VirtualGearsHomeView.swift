import SwiftUI
import UIKit
import VirtualGearsCore

struct VirtualGearsHomeView: View {
    @Bindable var store: ConfigurationStore
    @Bindable var kickr: KickrCentralService
    @Bindable var click: ClickCentralService
    @Bindable var headwind: HeadwindCentralService
    @Bindable var coordinator: ProxyCoordinator
    @Binding var isDemoMode: Bool
    /// Whether demo entry took the trainer service away from a still-connected
    /// riding app, so exit knows to put it back.
    @State private var demoInterruptedAdvertising = false

    var body: some View {
        Group {
            if isDemoMode {
                DemoModeView {
                    exitDemoMode()
                }
            } else if coordinator.isShiftingPresented {
                ShiftingView(
                    store: store,
                    kickr: kickr,
                    click: click,
                    headwind: headwind,
                    coordinator: coordinator,
                    onRiderStop: {}
                )
            } else {
                StartupView(
                    store: store,
                    kickr: kickr,
                    click: click,
                    headwind: headwind,
                    coordinator: coordinator,
                    onTryDemo: enterDemoMode
                )
            }
        }
        .task(id: "\(isDemoMode)-\(store.configuration.shiftingMode.rawValue)") {
            guard !isDemoMode else { return }
            await discoverOptionalEquipment()
        }
        .task(id: store.configuration) {
            guard !isDemoMode, !coordinator.isShiftingPresented else { return }
            await coordinator.updateConfiguration(store.configuration)
        }
        .onChange(of: click.state) { _, state in
            guard state == .ready,
                  click.identificationCandidateID == nil,
                  let id = click.selectedID,
                  let name = click.selectedName,
                  store.configuration.clickUUID != id.uuidString
                    || store.configuration.clickName != name else { return }
            store.configuration.rememberClick(named: name, id: id)
        }
        .onChange(of: click.hasSavedDevice) { _, saved in
            if !saved, store.configuration.usesClick {
                store.configuration.forgetClick()
            }
        }
    }

    private func enterDemoMode() {
        guard !coordinator.isShiftingPresented else { return }
        // Disconnect without changing saved identities or resetting equipment.
        // The interrupted-ride record stays in place for the real startup flow.
        coordinator.suspendInterruptedWheelSizeRecovery()
        // Stop parks the proxy with the riding app still connected, so demo
        // entry can take the trainer service away from it. Remember that so
        // exit can hand it straight back.
        demoInterruptedAdvertising = coordinator.peripheral.isAdvertising
        coordinator.peripheral.stopAcceptingCommands()
        coordinator.peripheral.stopAdvertising()
        kickr.suspendForDemo()
        click.suspendForDemo()
        headwind.suspendForDemo()
        isDemoMode = true
    }

    private func exitDemoMode() {
        isDemoMode = false
        kickr.resumeAfterDemo()
        click.resumeAfterDemo(reconnectSavedDevice: store.configuration.connectsClick)
        headwind.resumeAfterDemo()
        if demoInterruptedAdvertising {
            demoInterruptedAdvertising = false
            coordinator.peripheral.startAdvertising()
        }
        coordinator.resetInterruptedWheelSizeIfNeeded()
    }

    private func discoverOptionalEquipment() async {
        if store.configuration.shiftingMode != .independent {
            click.disconnect()
        } else if store.configuration.usesClick {
            click.autoConnectSavedDevice()
        } else {
            click.startScanning()
        }
        await discoverHeadwind(ifNeeded: !store.configuration.usesHeadwind)
    }

    private func waitUntilScanning(
        _ isScanning: @escaping () -> Bool
    ) async -> Bool {
        for _ in 0..<300 {
            if isScanning() { return true }
            do {
                try await Task.sleep(for: .milliseconds(100))
            } catch {
                return false
            }
        }
        return false
    }

    private func discoverHeadwind(ifNeeded needed: Bool) async {
        guard needed else {
            headwind.autoConnectSavedDevice()
            return
        }
        headwind.startScanning()
        guard await waitUntilScanning({ headwind.state == .scanning }) else { return }
        let generation = headwind.scanGeneration
        do {
            try await Task.sleep(for: DeviceDiscoveryPolicy.searchDuration)
        } catch {
            return
        }
        guard !store.configuration.usesHeadwind,
              headwind.scanGeneration == generation else { return }
        let seen = headwind.candidates.map { DiscoveredTrainer(id: $0.id) }
        guard case let .connect(id) = TrainerPicker.choice(from: seen),
              let candidate = headwind.candidates.first(where: { $0.id == id })
        else {
            headwind.stopScanning(reconnectSavedDevice: false)
            return
        }
        store.configuration.rememberHeadwind(named: candidate.name, id: candidate.id)
        headwind.selectAndConnect(candidate.id)
    }
}

/// What a rider sees before the ride screen: the app looking for their trainer
/// and getting on with it. There is no setup to complete. A trainer worth
/// remembering and gears the trainer can copy are all a ride needs, and the
/// only question ever asked is which trainer, only when that is genuinely
/// unclear.
struct StartupView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Bindable var store: ConfigurationStore
    @Bindable var kickr: KickrCentralService
    @Bindable var click: ClickCentralService
    @Bindable var headwind: HeadwindCentralService
    @Bindable var coordinator: ProxyCoordinator
    var beginsDiscovery = true
    var startsWithTrainerChoice = false
    var onTryDemo: () -> Void = {}
    @State private var showsSettings = false
    @State private var showsChainPosition = false
    /// Set when more than one trainer is found, which is the one situation
    /// where the rider has to say which is theirs.
    @State private var mustChoose = false
    @State private var trainerScanSettled = false
    @State private var showsSetupWizard = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if let failureMessage {
                        failureCard(failureMessage)
                    } else if mustChoose {
                        chooser
                    } else if let chainSuggestion {
                        chainCard(chainSuggestion)
                    } else if canStart {
                        readyCard
                    } else {
                        searching
                    }
                    if !mustChoose {
                        equipmentCard
                    }
                    // Start comes before the mode list so it stays on screen
                    // on short displays such as a folded iPhone.
                    if failureMessage != nil || (!mustChoose && chainSuggestion == nil) {
                        retryButton
                    }
                    shiftingModeSelection
                    demoEntry
                }
                .frame(maxWidth: 560)
                .padding(24)
                .frame(maxWidth: .infinity)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Virtual Gears")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") {
                        showsSettings = true
                    }
                    .accessibilityHint("Review your equipment and gears")
                }
            }
            .sheet(isPresented: $showsSettings) {
                NavigationStack {
                    SetupView(
                        store: store,
                        kickr: kickr,
                        click: click,
                        headwind: headwind,
                        onFinish: { showsSettings = false },
                        trainerSelectionLocked: coordinator.hasPendingWheelSizeReset
                    )
                }
            }
            .sheet(isPresented: $showsChainPosition) {
                NavigationStack {
                    ParkedGearView(store: store)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showsChainPosition = false }
                                    .fontWeight(.semibold)
                            }
                        }
                }
            }
            .sheet(isPresented: $showsSetupWizard) {
                NavigationStack {
                    SetupWizardView(
                        store: store,
                        onTryDemo: {
                            showsSetupWizard = false
                            onTryDemo()
                        },
                        onFinish: { showsSetupWizard = false }
                    )
                }
            }
            .task {
                if startsWithTrainerChoice {
                    trainerScanSettled = true
                    mustChoose = true
                }
                if !store.configuration.setupWizardCompleted {
                    showsSetupWizard = true
                }
                if beginsDiscovery {
                    await begin()
                }
            }
            .onChange(of: canStart) { _, _ in makeProxyAvailableIfReady() }
            .onChange(of: kickr.candidates) { _, _ in considerCandidates() }
            .onDisappear {
                kickr.stopScanning(reconnectSavedDevice: false)
            }
        }
        .accessibilityIdentifier("screen.startup")
    }

    // MARK: - Finding a trainer

    private func begin() async {
        if store.configuration.hasValidKickr {
            kickr.autoConnectSavedDevice()
            makeProxyAvailableIfReady()
        } else {
            trainerScanSettled = false
            kickr.startScanning()
        }
        // Give every device one advertising interval before deciding whether
        // there is one result or a real choice.
        try? await Task.sleep(for: DeviceDiscoveryPolicy.searchDuration)
        guard !Task.isCancelled else { return }
        trainerScanSettled = true
        considerCandidates()
        makeProxyAvailableIfReady()
    }

    /// Never interrupts a connection already under way.
    private func considerCandidates() {
        guard trainerScanSettled,
              !store.configuration.hasValidKickr,
              kickr.selectedID == nil, !mustChoose else { return }
        let seen = eligibleTrainerCandidates.map { DiscoveredTrainer(id: $0.id) }
        guard !seen.isEmpty else { return }
        switch TrainerPicker.choice(from: seen) {
        case let .connect(id): adopt(id)
        case .ask: mustChoose = true
        }
    }

    /// Connecting is not enough on its own. Everything that lets a ride start
    /// asks whether a trainer has been *chosen*, so a trainer found
    /// automatically has to be recorded exactly as one picked in Settings is.
    /// Without this a new rider watches their trainer connect and then waits
    /// forever, because nothing ever agreed which trainer it was.
    private func adopt(_ id: UUID) {
        guard coordinator.canSelectTrainer(id) else { return }
        let name = kickr.candidates.first { $0.id == id }?.name
            ?? store.configuration.kickrName
        store.configuration.rememberKickr(named: name, id: id)
        kickr.selectAndConnect(id)
    }

    /// The gear to ask for when the chain is all that needs sorting out. Nil when
    /// something else has to come first.
    private var chainSuggestion: ParkedGear? {
        guard needsParkedGear,
              store.configuration.setupWizardCompleted,
              store.configuration.hasSafeGearing,
              !coordinator.hasPendingWheelSizeReset
        else { return nil }
        return store.configuration.suggestedParkedGear
    }

    private func chainCard(_ gear: ParkedGear) -> some View {
        VStack(spacing: 16) {
            Text("Put your chain on \(gear.name)")
                .font(.title2.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Text(
                (store.configuration.parkedGear == nil
                    ? "" : "Where it is now, some gears cannot reach the trainer. ")
                    + "Use the \(gear.chainringTeeth)-tooth ring at the front and the "
                    + "\(gear.cogTeeth)-tooth cog at the back, and leave it there "
                    + "for the whole ride."
            )
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            Button {
                store.park(in: gear)
            } label: {
                Text("My chain is there")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("startup.chainIsThere")
            Button {
                showsChainPosition = true
            } label: {
                Text("Use a different gear")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .accessibilityIdentifier("startup.differentGear")
        }
        .multilineTextAlignment(.center)
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .contain)
    }

    private var searching: some View {
        VStack(spacing: 16) {
            ProgressView().controlSize(.large)
            Text(searchingTitle)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
            Text(
                "Turn the pedals if your trainer is asleep. Your riding app can "
                    + "find Virtual Gears as soon as the trainer is connected."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            if coordinator.hasPendingWheelSizeReset, !kickr.isReady {
                Text("Reconnect the trainer used for the interrupted ride so its "
                    + "normal wheel size can be restored.")
                    .font(.subheadline)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }

    private var searchingTitle: String {
        if coordinator.hasPendingWheelSizeReset { return "Restoring trainer" }
        return store.configuration.hasValidKickr
            ? "Getting Virtual Gears ready"
            : "Looking for your trainer"
    }

    private var chooser: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Which one is yours?")
                .font(.title3.weight(.semibold))
            Text(
                coordinator.hasPendingWheelSizeReset
                    ? "Reconnect the trainer used for the interrupted ride so "
                        + "Virtual Gears can restore its normal wheel size."
                    : "Virtual Gears found more than one trainer. Pick yours "
                        + "and Virtual Gears will remember it."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            ForEach(eligibleTrainerCandidates) { candidate in
                Button {
                    mustChoose = false
                    adopt(candidate.id)
                } label: {
                    Text(candidate.name)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var eligibleTrainerCandidates: [BluetoothCandidate] {
        kickr.candidates.filter { coordinator.canSelectTrainer($0.id) }
    }

    private var demoEntry: some View {
        VStack(spacing: 8) {
            Divider()
            Button(action: onTryDemo) {
                Label("Try Demo", systemImage: "play.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.bordered)
            .accessibilityHint(
                "Opens a simulated ride without connecting to a trainer"
            )
            Text(
                "No trainer nearby? Try the same large shift buttons and gear "
                    + "display used during a real ride. Demo Mode does not use "
                    + "Bluetooth."
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
        .padding(.top, 4)
    }

    // MARK: - Stopping and failing

    private var shiftingModeSelection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Where do you want to shift?")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            VStack(spacing: 0) {
                ForEach(ShiftingMode.allCases, id: \.self) { mode in
                    let selected = store.configuration.shiftingMode == mode
                    Button {
                        store.configuration.shiftingMode = mode
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(mode.name)
                                    .font(.headline)
                                if !dynamicTypeSize.isAccessibilitySize {
                                    Text(mode.explanation)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 8)
                            Image(systemName: "checkmark")
                                .fontWeight(.semibold)
                                .foregroundStyle(.tint)
                                .opacity(selected ? 1 : 0)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(.rect)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("startup.mode.\(mode.rawValue)")
                    .accessibilityLabel(mode.name)
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                    .accessibilityHint(mode.explanation)
                    if dynamicTypeSize.isAccessibilitySize {
                        Text(mode.explanation)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)
                            .accessibilityHidden(true) // Already the button's hint.
                    }
                    if mode != ShiftingMode.allCases.last {
                        Divider().padding(.horizontal, 16)
                    }
                }
            }
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 12))
            if store.configuration.shiftingMode == .zwiftCompatible {
                Text("After changing modes, reconnect Virtual Gears in your riding app.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var readyCard: some View {
        VStack(spacing: 16) {
            Text("Ready to shift")
                .font(.title3.weight(.semibold))
            if store.configuration.shiftingMode == .zwiftCompatible {
                Text("Connect to Virtual Gears as a trainer in your riding app. Tap Start Shifting here, then shift in that app.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var equipmentCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Your equipment")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            VStack(spacing: 0) {
                EquipmentRows(
                    store: store, kickr: kickr, click: click, headwind: headwind,
                    trainerSelectionLocked: coordinator.hasPendingWheelSizeReset,
                    onStartup: true
                )
                if canStart {
                    Divider()
                    let connected = coordinator.peripheral.subscribedAppCount > 0
                    let steering = coordinator.peripheral.controllingAppID != nil
                    let detail = steering ? "Connected and steering"
                        : (connected ? "Connected" : "Waiting for connection")
                    LabeledContent("Riding app", value: detail)
                        .padding(.vertical, 12)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Riding app, \(detail)")
                        .accessibilityIdentifier("status.riding-app")
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 14)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
        }
    }

    private func failureCard(_ message: String) -> some View {
        let failure =
            coordinator.failure ?? .starting(trainerNeedsWheelSizeReset: false)
        let heading = failure.happenedWhileStopping
            ? "Virtual shifting stopped"
            : "Shifting could not start"
        let detail: String
        if failure.trainerNeedsWheelSizeReset {
            detail = "Your trainer may still have a virtual wheel size. Keep it "
                + "connected and restore its normal wheel size before riding "
                + "with another app."
        } else if failure.happenedWhileStopping {
            detail = "Your trainer stopped responding before Virtual Gears finished."
        } else {
            detail = plainEnglish(message)
        }
        return VStack(alignment: .leading, spacing: 10) {
            Label(heading, systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
            Text(detail)
            if !Self.setupFailures.contains(message) {
                Text("Check that Bluetooth is on and your trainer is awake.")
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.14), in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }

    /// Failures that come from the rider's setup, not the connection.
    private static let setupFailures: Set = [
        "These gears are outside the trainer's safe range",
        "Setup is incomplete",
    ]

    /// The messages behind a failure are written for whoever is reading the
    /// diagnostic log, and they name parts of the Bluetooth standard a rider has
    /// no reason to have heard of. The ones that can actually reach this card
    /// are given a sentence that says what happened instead.
    private func plainEnglish(_ message: String) -> String {
        switch message {
        case "KICKR denied FTMS control":
            "Your trainer would not hand over control. Something else may still "
                + "be connected to it."
        case "Initial virtual gear is unavailable",
             "KICKR did not confirm the initial virtual gear":
            "Your trainer did not take the first gear."
        case "These gears are outside the trainer's safe range":
            "These gears go further than your trainer can be set to. Pick a "
                + "different gear set in Settings."
        case "Setup is incomplete":
            "Your setup is not finished yet."
        default:
            message
        }
    }

    /// The same control starts shifting and tries again after a failure. After a
    /// failure "Start Shifting" reads as though nothing had been attempted,
    /// which is exactly the doubt the card above it has just resolved.
    ///
    /// When the only missing piece is the parked gear, this button used to sit
    /// there greyed out, naming exactly what to do while giving no way to do
    /// it — the rider had to notice the unrelated Settings gear icon on their
    /// own. Now it opens Settings itself, so the instruction it gives is also
    /// the thing tapping it does.
    private var retryButton: some View {
        Button {
            if coordinator.hasPendingWheelSizeReset {
                coordinator.resetInterruptedWheelSizeIfNeeded()
            } else if needsParkedGear {
                if store.configuration.setupWizardCompleted {
                    showsSettings = true
                } else {
                    showsSetupWizard = true
                }
            } else {
                headwind.applySavedControlPreference()
                coordinator.startShifting(configuration: store.configuration)
            }
        } label: {
            Label(
                retryTitle,
                systemImage: canStart
                    ? (failureMessage == nil ? "bicycle" : "arrow.clockwise")
                    : (needsParkedGear ? "gearshape" : "hourglass")
            )
                .font(.title2.bold())
                .frame(maxWidth: .infinity, minHeight: 64)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(
            !canStart && !needsParkedGear
                && !coordinator.hasPendingWheelSizeReset
        )
        .accessibilityHint(canStart ? "Starts virtual shifting" : blockedHint)
    }

    /// True when the parked gear is the only thing standing between here and
    /// starting, regardless of whether the trainer has connected yet — so the
    /// button stays actionable even before the trainer is found.
    private var needsParkedGear: Bool {
        store.configuration.needsChainPosition
    }

    private var retryTitle: String {
        guard canStart else { return waitingTitle }
        return failureMessage == nil ? "Start Shifting" : "Try Again"
    }

    /// Naming the actual blocker matters: a rider told to wait for a trainer
    /// that is sitting there connected has no way to discover that the missing
    /// thing is which gear the bike is parked in.
    private var waitingTitle: String {
        if coordinator.hasPendingWheelSizeReset { return "Restore trainer" }
        return needsParkedGear ? "Set your chain position" : "Waiting for trainer"
    }

    private var blockedHint: String {
        if coordinator.hasPendingWheelSizeReset {
            return "Reconnect the trainer so its normal wheel size can be restored"
        }
        return needsParkedGear
            ? (store.configuration.setupWizardCompleted
                ? "Opens Settings so you can say where your chain is"
                : "Opens the setup guide so you can say where your chain is")
            : "Your trainer is not connected yet"
    }

    // MARK: - Starting

    /// Readiness means actually connected, not merely remembered.
    private var canStart: Bool {
        store.configuration.canFinishSetup
            && kickr.isReady
            && kickr.selectedID?.uuidString == store.configuration.kickrUUID
            && !coordinator.hasPendingWheelSizeReset
    }

    private var failureMessage: String? {
        if case let .failed(message) = coordinator.state { return message }
        return nil
    }

    private func makeProxyAvailableIfReady() {
        guard canStart else { return }
        kickr.stopScanning()
        mustChoose = false
        coordinator.makeTrainerProxyAvailable()
    }
}

struct DemoModeView: View {
    @State private var store: ConfigurationStore
    @State private var ride: DemoRideState
    @State private var showsSettings = false
    @State private var showsGears = false
    @State private var showsFan = false
    @State private var fanIsManual = false
    @State private var fanSpeed = 50
    @State private var sweepTask: Task<Void, Never>?
    @State private var sweepGeneration: UUID?
    // Short screens such as the folded iPhone Duo need a compact layout so the
    // shift buttons stay on screen without scrolling.
    @State private var isShortScreen = false
    let onExit: () -> Void

    init(onExit: @escaping () -> Void) {
        let configuration = AppConfiguration.demo
        _store = State(initialValue: ConfigurationStore(configuration: configuration))
        _ride = State(initialValue: DemoRideState(configuration: configuration))
        self.onExit = onExit
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    simulationNotice
                    gearsMenu
                    gearReadout
                    HStack(spacing: 12) {
                        shiftButton(.easier)
                        shiftButton(.harder)
                    }
                    .frame(minHeight: 180)
                    mechanismPanel
                    simulatedStatus
                }
                .frame(maxWidth: 700)
                .padding(.horizontal, 14)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity)
            }
            .background(Color(.systemGroupedBackground))
            .onGeometryChange(for: Bool.self) { $0.size.height < 720 } action: {
                isShortScreen = $0
            }
            .navigationTitle("Demo Ride")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") {
                        showsSettings = true
                    }
                    Button("Fan", systemImage: "fan.fill") {
                        showsFan = true
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Exit Demo", action: onExit)
                        .fontWeight(.semibold)
                }
            }
        }
        .sheet(isPresented: $showsSettings) {
            NavigationStack {
                DemoSettingsView(store: store) {
                    showsSettings = false
                }
            }
        }
        .sheet(isPresented: $showsGears) {
            NavigationStack {
                GearChoiceView(store: store, isRiding: true)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showsGears = false }
                                .fontWeight(.semibold)
                        }
                    }
            }
        }
        .sheet(isPresented: $showsFan) {
            NavigationStack {
                DemoHeadwindControlView(
                    isManual: $fanIsManual,
                    speed: $fanSpeed
                ) {
                    showsFan = false
                }
            }
            .presentationDetents(
                isShortScreen ? [.large] : [.fraction(0.66), .large]
            )
        }
        .onChange(of: store.configuration) { _, configuration in
            stopSweep()
            ride.use(configuration)
        }
        .task { await runSimulatedTrainer() }
        .task { await runSimulatedRidingApp() }
        .onDisappear(perform: stopSweep)
        .accessibilityIdentifier("screen.demo")
    }

    private var simulationNotice: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Demo Mode · Simulated", systemImage: "testtube.2")
                .font(.title3.weight(.bold))
            if !isShortScreen {
                Text(
                    "Try the same large shift buttons and gear display used "
                        + "during a real ride."
                )
                .font(.subheadline)
                Text(
                    "No trainer is connected and Bluetooth stays off. The "
                        + "details below explain what a confirmed shift changes."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.blue.opacity(0.12), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private var gearsMenu: some View {
        Menu {
            Picker("Gears", selection: gearKind) {
                Text("Virtual gears").tag(true)
                Text("Copy a real bike").tag(false)
            }
            Button("All Gear Settings…", systemImage: "slider.horizontal.3") {
                showsGears = true
            }
        } label: {
            Label(
                "\(store.configuration.drivetrainName) · "
                    + "\(store.configuration.gearCount) gears",
                systemImage: "chevron.up.chevron.down"
            )
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityHint("Change the simulated gears")
    }

    private var gearKind: Binding<Bool> {
        Binding(
            get: { store.configuration.usesVirtualGears },
            set: { store.configuration.usesVirtualGears = $0 }
        )
    }

    private var gearReadout: some View {
        VStack(spacing: 4) {
            Text("\(ride.selectedIndex + 1)")
                .font(.system(
                    size: isShortScreen ? 88 : 128,
                    weight: .black,
                    design: .rounded
                ).monospacedDigit())
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .contentTransition(.numericText())
            Text(secondaryGearText)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityHidden(true)
            GearPositionRail(
                gears: ride.gearSequence,
                selectedIndex: ride.selectedIndex,
                requestedIndex: ride.requestedIndex
            )
            .padding(.top, 10)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, isShortScreen ? 12 : 18)
        .frame(maxWidth: .infinity, minHeight: isShortScreen ? 0 : 230)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: 24)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Simulated gear")
        .accessibilityValue(gearAccessibilityValue)
        .accessibilityHint(
            "Swipe up for a harder gear or down for an easier gear."
        )
        .accessibilityAdjustableAction(adjustGear)
    }

    private var secondaryGearText: String {
        guard let gear = ride.displayedGear,
              !store.configuration.usesVirtualGears else {
            return "of \(ride.gearSequence.count)"
        }
        return "of \(ride.gearSequence.count) · \(gear.chainring)×\(gear.cog)"
    }

    private var gearAccessibilityValue: String {
        let position = "\(ride.selectedIndex + 1) of \(ride.gearSequence.count)"
        guard let gear = ride.displayedGear,
              !store.configuration.usesVirtualGears else { return position }
        return position + ", \(gear.chainring) tooth chainring by "
            + "\(gear.cog) tooth cog"
    }

    private func adjustGear(_ direction: AccessibilityAdjustmentDirection) {
        switch direction {
        case .increment:
            guard ride.canShiftHarder else { return }
            ride.shift(.harder)
        case .decrement:
            guard ride.canShiftEasier else { return }
            ride.shift(.easier)
        @unknown default:
            break
        }
    }

    private func shiftButton(_ direction: ShiftDirection) -> some View {
        let easier = direction == .easier
        return ShiftButton(
            title: easier ? "Easier" : "Harder",
            symbol: easier ? "minus" : "plus",
            hint: easier
                ? "Moves to the next easier simulated gear. Hold to keep shifting."
                : "Moves to the next harder simulated gear. Hold to keep shifting.",
            disabled: easier ? !ride.canShiftEasier : !ride.canShiftHarder,
            isProminent: !easier
        ) {
            ride.shift(direction)
        } repeatAction: {
            beginSweep(direction)
        } releaseAction: {
            stopSweep()
        }
    }

    private var simulatedStatus: some View {
        VStack(spacing: 4) {
            Label("Simulated status only", systemImage: "info.circle")
                .font(.headline)
            Text("Trainer, Click, Headwind and riding app: no devices connected")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .combine)
    }

    /// The part of the demo that shows the actual mechanism: a riding app
    /// working the terrain on one channel while shifting rewrites the trainer's
    /// wheel size on another.
    private var mechanismPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What Virtual Gears is doing")
                .font(.headline)

            mechanismRow(
                symbol: "mountain.2.fill",
                title: "Riding app",
                value: ride.route.terrainDescription,
                detail: "The riding app sets the hills. Shifting never "
                    + "changes them."
            )

            Divider()

            mechanismRow(
                symbol: "circle.dashed",
                title: "Wheel size sent to trainer",
                value: wheelSizeText,
                detail: wheelSizeDetail
            )

            if let command = ride.commandDescription {
                Divider()
                mechanismRow(
                    symbol: "chevron.left.forwardslash.chevron.right",
                    title: "Command",
                    value: command,
                    detail: "The real bytes the app would send over Bluetooth."
                )
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: 20)
        )
    }

    private func mechanismRow(
        symbol: String,
        title: String,
        value: String,
        detail: String
    ) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundStyle(.tint)
                .frame(width: 26)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .contentTransition(.numericText())
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(value)")
    }

    private var wheelSizeText: String {
        guard let value = ride.pendingCircumferenceMillimeters
            ?? ride.circumferenceMillimeters
        else {
            return "—"
        }
        return String(format: "%.1f mm", value)
    }

    private var wheelSizeDetail: String {
        if ride.isAwaitingTrainer {
            return "Asking the trainer. The gear changes on screen only once "
                + "it says yes."
        }
        return "Confirmed. A bigger wheel is a harder gear — this is how a "
            + "gear is made."
    }

    /// The simulated trainer answering, at about the speed a real KICKR does.
    private func runSimulatedTrainer() async {
        while !Task.isCancelled {
            if ride.isAwaitingTrainer {
                try? await Task.sleep(for: .milliseconds(120))
                guard !Task.isCancelled else { return }
                withAnimation(.snappy) {
                    _ = ride.confirmPendingChange()
                }
            } else {
                try? await Task.sleep(for: .milliseconds(40))
            }
        }
    }

    /// The simulated riding app moving along its route.
    private func runSimulatedRidingApp() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation(.snappy) {
                ride.advanceRoute()
            }
        }
    }

    private func beginSweep(_ direction: ShiftDirection) {
        stopSweep()
        let generation = UUID()
        sweepGeneration = generation
        sweepTask = Task { @MainActor in
            while !Task.isCancelled {
                let canShift = direction == .easier
                    ? ride.canShiftEasier : ride.canShiftHarder
                guard canShift else { break }
                ride.shift(direction)
                try? await Task.sleep(for: .milliseconds(250))
                // A hold asks for gears at the trainer's pace, exactly as a
                // real ride does.
                while !Task.isCancelled, !ride.isSettled {
                    try? await Task.sleep(for: .milliseconds(20))
                }
            }
            guard sweepGeneration == generation else { return }
            sweepTask = nil
            sweepGeneration = nil
        }
    }

    private func stopSweep() {
        sweepGeneration = nil
        sweepTask?.cancel()
        sweepTask = nil
    }
}

private struct DemoSettingsView: View {
    @Bindable var store: ConfigurationStore
    let onDone: () -> Void

    var body: some View {
        Form {
            Section {
                Label(
                    "These are examples only. No Bluetooth equipment is connected.",
                    systemImage: "testtube.2"
                )
            } header: {
                Text("Demo Mode · Simulated")
            }

            Section("Equipment status") {
                LabeledContent("Trainer", value: "Not connected · simulated")
                LabeledContent("Zwift Click", value: "Not connected · simulated")
                LabeledContent("Wahoo Headwind", value: "Not connected · simulated")
                LabeledContent("Riding app", value: "Not connected · simulated")
            }

            Section {
                NavigationLink {
                    GearChoiceView(store: store, isRiding: true)
                } label: {
                    LabeledContent {
                        Text(store.configuration.drivetrainName)
                    } label: {
                        Text("Gears")
                        Text(store.configuration.gearSummary)
                    }
                }
            } footer: {
                Text(store.configuration.setupDescription)
            }

            Section("On the bike") {
                Label(
                    "In a real ride, leave the chain in a straight line. The demo "
                        + "does not control exercise equipment.",
                    systemImage: "link"
                )
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", action: onDone)
                    .fontWeight(.semibold)
            }
        }
        .accessibilityIdentifier("screen.demo-settings")
    }
}

private struct DemoHeadwindControlView: View {
    @Binding var isManual: Bool
    @Binding var speed: Int
    let onDone: () -> Void
    private let quickSpeeds = [0, 25, 50, 75, 100]

    var body: some View {
        Form {
            Section {
                Label(
                    "Simulated controls only. No Headwind is connected.",
                    systemImage: "testtube.2"
                )
            } header: {
                Text("Demo Mode")
            }

            Section("Fan control") {
                Picker("Fan control", selection: $isManual) {
                    Text("Automatic").tag(false)
                    Text("Manual").tag(true)
                }
                .pickerStyle(.segmented)

                if isManual {
                    LabeledContent("Fan speed", value: "\(speed)%")
                        .font(.headline)
                    Slider(
                        value: Binding(
                            get: { Double(speed) },
                            set: { speed = Int($0.rounded()) }
                        ),
                        in: 0...100,
                        step: 5
                    )
                    HStack(spacing: 8) {
                        ForEach(quickSpeeds, id: \.self) { value in
                            Button(value == 0 ? "Off" : "\(value)") {
                                speed = value
                            }
                            .buttonStyle(.bordered)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel(
                                value == 0 ? "Fan off" : "\(value) percent"
                            )
                            .accessibilityAddTraits(
                                speed == value ? .isSelected : []
                            )
                        }
                    }
                }
            }
        }
        .navigationTitle("Simulated Headwind")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", action: onDone)
                    .fontWeight(.semibold)
            }
        }
        .accessibilityIdentifier("screen.demo-headwind")
    }
}


struct ShiftingView: View {
    @Bindable var store: ConfigurationStore
    @Bindable var kickr: KickrCentralService
    @Bindable var click: ClickCentralService
    @Bindable var headwind: HeadwindCentralService
    @Bindable var coordinator: ProxyCoordinator
    /// Called only when the rider chooses to stop, so a ride that ends by
    /// itself is never mistaken for one they meant to end.
    let onRiderStop: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverRunning
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var confirmsStop = false
    @State private var appShift: AppShift?
    @State private var reconnectIsTakingLong = false
    @State private var showsSettings = false
    @State private var showsGears = false
    @State private var showsFan = false
    /// Remembers the gears the ride started with, so the session is only rebuilt
    /// when the rider actually changed them.
    @State private var gearsWhenOpened: Drivetrain?
    /// The whole setup as it was before the rider changed gears, so it can be
    /// put back if the change does not take.
    @State private var setupWhenOpened: AppConfiguration?
    /// True while new gears are being applied.
    @State private var isChangingGears = false

    private var configuration: AppConfiguration { store.configuration }

    private func rememberOrRestartGears(isOpen: Bool) {
        if isOpen {
            gearsWhenOpened = configuration.drivetrain
            setupWhenOpened = configuration
        } else {
            applyGearChange(from: gearsWhenOpened, revertingTo: setupWhenOpened)
            gearsWhenOpened = nil
            setupWhenOpened = nil
        }
    }

    /// Changing gears mid-ride rebuilds the gear ladder in place. It deliberately
    /// does not stop and restart the ride: that removes the fitness machine
    /// service and disconnects the riding app, which is a long walk back to the
    /// PC in the middle of a session.
    private func applyGearChange(
        from previous: Drivetrain?,
        revertingTo original: AppConfiguration?
    ) {
        guard configuration.shiftingMode == .independent else { return }
        guard previous?.gears != configuration.drivetrain?.gears else { return }
        let updated = store.configuration
        Task {
            isChangingGears = true
            let applied = await coordinator.changeDrivetrain(updated)
            // Settings left showing gears the ride is not using is a quiet lie
            // the rider has no way to spot, and nothing tries again. The choice
            // goes back to the gears they are actually riding.
            if !applied, let original {
                var restored = store.configuration
                restored.usesVirtualGears = original.usesVirtualGears
                restored.gearLadderID = original.gearLadderID
                restored.customLadder = original.customLadder
                restored.chainringID = original.chainringID
                restored.cassetteID = original.cassetteID
                store.configuration = restored
            }
            isChangingGears = false
        }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let landscape = geometry.size.width > geometry.size.height
                    && !dynamicTypeSize.isAccessibilitySize
                VStack(spacing: landscape ? 10 : 14) {
                    if configuration.shiftingMode == .zwiftCompatible {
                        appRatioControls
                    } else if landscape {
                        landscapeControls(geometry)
                    } else {
                        portraitControls(geometry)
                    }
                    equipmentFooter
                }
                .padding(.horizontal, landscape ? 18 : 14)
                .padding(.bottom, 4)
                .frame(maxWidth: 1_100, maxHeight: .infinity)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle(
                configuration.shiftingMode == .zwiftCompatible
                    ? "Virtual Gears" : configuration.drivetrainName
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Stopping is deliberate and still asks for confirmation. It
                // sits alone, far from the settings control, so a sweaty thumb
                // cannot hit both.
                ToolbarItemGroup(placement: .topBarLeading) {
                    // Everything on this screen is aimed at while pedalling, so
                    // the bar's controls are grown well past the size a phone
                    // held in a calm hand would need. The symbol is drawn
                    // explicitly because a Label leaves the toolbar free to pick
                    // its own size and ignore the one asked for.
                    Button {
                        showsSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.title2.weight(.semibold))
                            // A phone on handlebars is usually on its side, and
                            // iOS shrinks the bar in landscape. Without a floor
                            // the target drops under the 44pt minimum in exactly
                            // the orientation it is aimed at while moving.
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(.rect)
                    }
                    .controlSize(.large)
                    .accessibilityLabel("Settings")
                    .accessibilityHint(
                        "Change your gears, trainer, Click, or Headwind"
                    )
                    if configuration.usesHeadwind {
                        Button {
                            showsFan = true
                        } label: {
                            Image(systemName: "fan.fill")
                                .font(.title2.weight(.semibold))
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(.rect)
                        }
                        .controlSize(.large)
                        .accessibilityLabel("Headwind controls")
                    }
                }
                // What the ride is doing is said in words next to the gear, not
                // here. The middle of the bar is squeezed between the controls
                // on either side, and a status put here loses its text long
                // before it loses its icon, leaving a bare warning glyph with
                // nothing to explain it.
                ToolbarItem(placement: .principal) {
                    if configuration.shiftingMode == .independent,
                       coordinator.state == .active && !isChangingGears {
                        gearsMenu
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        confirmsStop = true
                    } label: {
                        Text(coordinator.state == .stopping && !isChangingGears
                            ? "Stopping" : "Stop")
                            .font(.title3.weight(.bold))
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(.rect)
                    }
                    .controlSize(.large)
                    .tint(.red)
                    .disabled(coordinator.state == .stopping)
                    .accessibilityLabel("Stop virtual shifting")
                }
            }
        }
        .sheet(isPresented: $showsSettings) {
            NavigationStack {
                SetupView(
                    store: store,
                    kickr: kickr,
                    click: click,
                    headwind: headwind,
                    onFinish: { showsSettings = false },
                    shiftingIsActive: true
                )
            }
        }
        .sheet(isPresented: $showsFan) {
            NavigationStack {
                HeadwindControlView(headwind: headwind) {
                    showsFan = false
                }
            }
            .presentationDetents([.fraction(0.66)])
        }
        // Asking for gears lands on the gears, not on a screen the rider then
        // has to navigate. Anything else would be a longer way round mid-ride.
        .sheet(isPresented: $showsGears) {
            NavigationStack {
                GearChoiceView(store: store, isRiding: true)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showsGears = false }
                                .fontWeight(.semibold)
                        }
                    }
            }
        }
        .onChange(of: showsSettings) { _, isOpen in
            rememberOrRestartGears(isOpen: isOpen)
        }
        .onChange(of: showsGears) { _, isOpen in
            rememberOrRestartGears(isOpen: isOpen)
        }
        .onChange(of: hasEquipmentProblem) { _, hasProblem in
            guard !hasProblem else {
                // A rider not looking at the screen needs telling, because the
                // next shift will not work until this is dealt with.
                announce(equipmentProblem ?? "Check your equipment")
                return
            }
            announce("Equipment reconnected")
        }
        .onChange(of: coordinator.confirmedAppRatio) { old, new in
            guard let old, let new, abs(new - old) >= 0.005 else { return }
            let direction: ShiftDirection = new > old ? .harder : .easier
            appShift = AppShift(direction: direction)
            announce(
                (direction == .harder ? "Harder, " : "Easier, ")
                    + new.formatted(.number.precision(.fractionLength(2)))
            )
        }
        .task(id: appShift) {
            guard appShift != nil else { return }
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            appShift = nil
        }
        .task(id: coordinator.state == .reconnecting) {
            reconnectIsTakingLong = false
            guard coordinator.state == .reconnecting else { return }
            try? await Task.sleep(for: Self.normalReconnectTime)
            guard !Task.isCancelled else { return }
            reconnectIsTakingLong = true
            announce(statusText)
        }
        .onChange(of: coordinator.shiftConfirmation) {
            performFeedback(coordinator.lastShiftFeedback)
            announce("Gear \(gearAccessibilityValue)")
        }
        // An alert rather than a confirmation dialog, because the dialog renders
        // as a compact card that drops its cancel button entirely, leaving a
        // rider mid-ride with a destructive choice and no visible way out.
        .alert("Stop virtual shifting?", isPresented: $confirmsStop) {
            Button("Cancel", role: .cancel) {}
            Button("Stop Shifting", role: .destructive) {
                onRiderStop()
                headwind.releaseFanControl()
                Task { await coordinator.stopShifting() }
            }
        } message: {
            Text(
                "The trainer goes back to its own gearing. "
                    + "Your riding app stays connected."
            )
        }
        .accessibilityIdentifier("screen.ride")
    }

    /// The gear is the one thing the rider looks at, so it owns the screen and
    /// carries the visual weight on its own. It is a read-out, never a control:
    /// anything tappable has to look tappable, so all shifting lives in the two
    /// buttons below and nothing else on this screen reacts to a tap.
    /// The drivetrain used to sit in the title bar as plain text, which said
    /// nothing about being changeable and invited a tap that did nothing. It is
    /// a control now: it names the gears, says how many there are, and offers
    /// the only two changes worth making mid-ride without opening Settings.
    private var gearsMenu: some View {
        Menu {
            Section("\(configuration.gearCount) gears") {
                Picker("Gears", selection: gearKind) {
                    Text("Virtual gears").tag(true)
                    Text("Copy a real bike").tag(false)
                }
            }
            Button("All Gear Settings…", systemImage: "slider.horizontal.3") {
                showsGears = true
            }
        } label: {
            HStack(spacing: 4) {
                Text(
                    dynamicTypeSize.isAccessibilitySize
                        ? "Gears" : configuration.drivetrainName
                )
                    .font(.headline)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityLabel(
            "\(configuration.drivetrainName), \(configuration.gearCount) gears"
        )
        .accessibilityHint("Change your gears")
    }

    /// Writing through a binding keeps the restart in one place, so gears that
    /// change from the menu are put back safely exactly like gears that change
    /// in Settings.
    private var gearKind: Binding<Bool> {
        Binding(
            get: { configuration.usesVirtualGears },
            set: { newValue in
                let previous = configuration.drivetrain
                let original = configuration
                store.configuration.usesVirtualGears = newValue
                applyGearChange(from: previous, revertingTo: original)
            }
        )
    }

    private func portraitControls(_ geometry: GeometryProxy) -> some View {
        VStack(spacing: 14) {
            gearHero(
                fontSize: min(
                    geometry.size.width * 0.61,
                    geometry.size.height * 0.38,
                    320
                )
            )
            HStack(spacing: 12) {
                shiftButton(easier: true)
                shiftButton(easier: false)
            }

            .frame(
                height: min(
                    max(160, geometry.size.height * 0.32),
                    geometry.size.height * 0.36,
                    300
                )
            )
            .accessibilityElement(children: .contain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var appRatioControls: some View {
        ScrollView {
            VStack(spacing: 24) {
                if showsRideStatus { rideStatus }
                appRatioReadout
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .padding(.vertical, 28)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var appRatioReadout: some View {
        if let ratio = coordinator.confirmedAppRatio {
            VStack(spacing: 14) {
                Text("Gear ratio")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(ratio, format: .number.precision(.fractionLength(2)))
                    .font(.system(size: 128, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .animation(reduceMotion ? nil : .snappy, value: ratio)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .accessibilityLabel("Confirmed gear ratio")
                    .accessibilityValue(
                        ratio.formatted(.number.precision(.fractionLength(2)))
                    )
                    .accessibilityIdentifier("ride.appRatio")
                appShiftNote
                AppRatioBar(ratio: ratio)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 28)
            .frame(maxWidth: 560)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 28, style: .continuous)
            )
            .accessibilityElement(children: .contain)
        } else {
            VStack(spacing: 18) {
                ProgressView()
                    .controlSize(.large)
                let isConnected = coordinator.peripheral.subscribedAppCount > 0
                VStack(spacing: 8) {
                    Text(isConnected
                        ? "Waiting for your riding app" : "Connect your riding app")
                        .font(.title2.weight(.semibold))
                    Text(isConnected
                        ? "Your gear shows here as soon as the app sends it."
                        : "In the app, choose Virtual Gears as your trainer.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: 320)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("ride.appRatioWaiting")
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 40)
            .frame(maxWidth: 560)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 28, style: .continuous)
            )
        }
    }

    /// Keeps its space while empty so the ratio never jumps when a shift lands.
    private var appShiftNote: some View {
        let isHarder = appShift?.direction != .easier
        return Label(
            isHarder ? "Shifted harder" : "Shifted easier",
            systemImage: isHarder ? "arrow.up" : "arrow.down"
        )
        .font(.title2.weight(.semibold))
        .foregroundStyle(.tint)
        .opacity(appShift == nil ? 0 : 1)
        .accessibilityHidden(true)
    }

    private func landscapeControls(_ geometry: GeometryProxy) -> some View {
        let buttonWidth = min(320, max(150, geometry.size.width * 0.28))
        return HStack(spacing: 12) {
            shiftButton(easier: true)
                .frame(width: buttonWidth)
            gearHero(
                fontSize: min(
                    geometry.size.width * 0.18,
                    geometry.size.height * 0.46,
                    300
                )
            )
            shiftButton(easier: false)
                .frame(width: buttonWidth)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
    }

    private func gearHero(fontSize: CGFloat) -> some View {
        VStack(spacing: 12) {
            if showsRideStatus {
                rideStatus
            }
            gearReadout(
                fontSize: fontSize
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// True whenever the ride is doing something other than simply running, and
    /// so has something to say to the rider.
    private var showsRideStatus: Bool {
        coordinator.state != .active || isChangingGears
    }

    /// Says what the ride is doing, in words, at a size that survives being read
    /// from a bike. The icon carries no meaning on its own, so it is hidden from
    /// VoiceOver and never allowed to appear without its text.
    private var rideStatus: some View {
        HStack(spacing: 8) {
            Image(systemName: statusSymbol)
                .font(.title3.weight(.semibold))
                .accessibilityHidden(true)
            Text(statusText)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.leading)
                .lineLimit(4)
                .minimumScaleFactor(0.7)
        }
        // The gear and both buttons have to stay on screen under this, so the
        // largest text sizes stop growing before the sentence is cut short.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .foregroundStyle(statusColor)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(statusColor.opacity(0.14), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("ride.status")
    }

    private var hasEquipmentProblem: Bool {
        equipmentItems.contains { !$0.isOptional && $0.state != .ok }
    }

    /// The one thing worth telling the rider about, if anything is wrong.
    private var equipmentProblem: String? {
        guard let problem = equipmentItems.first(where: {
            !$0.isOptional && $0.state != .ok
        }) else { return nil }
        return "\(problem.title), \(problem.detail)"
    }

    /// Every device keeps its own status element. Accessibility sizes use two
    /// columns rather than breaking short equipment names in the middle.
    private var equipmentFooter: some View {
        Group {
            // While reconnecting, the message at the top already says this.
            if coordinator.state != .reconnecting,
               let problem = equipmentItems.first(where: {
                   !$0.isOptional && $0.state != .ok
               }) {
                HStack(spacing: 6) {
                    Image(systemName: problem.state.symbol)
                        .foregroundStyle(problem.state.tint)
                    Text("\(problem.title) · \(problem.detail)")
                }
                .font(.body.weight(.semibold))
                .lineLimit(2)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: Capsule()
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(equipmentProblem ?? "")
                .accessibilityIdentifier("status.\(problem.id)")
            } else {
                VStack(spacing: 6) {
                    if dynamicTypeSize.isAccessibilitySize {
                        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                            ForEach(
                                Array(statusRows.enumerated()),
                                id: \.offset
                            ) { _, row in
                                GridRow {
                                    ForEach(row) { item in
                                        equipmentStatus(item, expands: true)
                                    }
                                }
                            }
                        }
                    } else {
                        // One row for everything. Splitting three across the top
                        // and one underneath left the riding app looking like a
                        // different kind of thing to the equipment above it.
                        ViewThatFits(in: .horizontal) {
                            equipmentRow(shortNames: false)
                            equipmentRow(shortNames: true)
                        }
                        equipmentNotes
                    }
                    if dynamicTypeSize.isAccessibilitySize {
                        equipmentNotes
                    }
                }
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        // Beyond this the names no longer fit two to a row and lose their ends.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .accessibilityElement(children: .contain)
    }

    private func equipmentRow(shortNames: Bool) -> some View {
        HStack(spacing: 10) {
            ForEach(equipmentItems) { item in
                equipmentStatus(item, shortName: shortNames)
            }
        }
    }

    private var statusRows: [[EquipmentItem]] {
        stride(from: 0, to: equipmentItems.count, by: 2).map { start in
            Array(equipmentItems[start..<min(start + 2, equipmentItems.count)])
        }
    }

    private func equipmentStatus(
        _ item: EquipmentItem,
        expands: Bool = false,
        shortName: Bool = false
    ) -> some View {
        HStack(spacing: 8) {
            Image(systemName: item.state.symbol)
                .font(.title.weight(.bold))
                .foregroundStyle(item.state.tint)
                .accessibilityIdentifier("status.\(item.id).icon")
            Text(
                (expands || shortName) && item.id == "ridingapp"
                    ? "App" : item.title
            )
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .accessibilityIdentifier("status.\(item.id).label")
        }
        .font(.headline.weight(.semibold))
        .foregroundStyle(.secondary)
        .padding(.vertical, expands ? 6 : 4)
        .frame(maxWidth: expands ? .infinity : nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.title), \(item.detail)")
        .accessibilityIdentifier("status.\(item.id)")
    }

    @ViewBuilder
    private var equipmentNotes: some View {
        HStack(spacing: 12) {
            if configuration.connectsClick, click.isReady, click.batteryIsLow,
               let battery = click.batteryLevel {
                // A shifter about to go flat mid-ride is not a footnote. It is
                // the one thing on this screen a rider can still do something
                // about, so it is drawn as the warning it is.
                HStack(spacing: 5) {
                    Image(systemName: "battery.25percent")
                    Text("Click battery \(battery)%")
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.orange)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.16), in: Capsule())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Click battery low, \(battery) percent")
                .accessibilityIdentifier("note.clickBattery")
            }
            if coordinator.ridingAppSetWheelSize {
                Text("Wheel size from your app")
                    .accessibilityLabel(
                        "Your riding app set the wheel size. "
                            + "Your gears are built around it."
                    )
                    .accessibilityIdentifier("note.ridingAppWheelSize")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private var equipmentItems: [EquipmentItem] {
        ownedEquipment + [ridingAppEquipment]
    }

    /// Everything Virtual Gears connects out to.
    private var ownedEquipment: [EquipmentItem] {
        var items = [
            EquipmentItem(
                id: "kickr",
                title: "KICKR",
                state: kickr.isReady
                    ? .ok : (kickr.state.isConnectionInProgress ? .pending : .warn),
                detail: coordinator.state == .reconnecting
                    ? "Reconnecting" : kickr.state.label
            )
        ]
        if configuration.connectsClick {
            items.append(
                EquipmentItem(
                    isOptional: true,
                    id: "click",
                    title: "Click",
                    state: click.isReady ? .ok : .pending,
                    detail: click.state.label
                )
            )
        }
        if configuration.usesHeadwind {
            items.append(
                EquipmentItem(
                    isOptional: true,
                    id: "headwind",
                    title: "Fan",
                    state: headwind.isReady ? .ok : .pending,
                    detail: headwind.state.label
                )
            )
        }
        return items
    }

    /// The riding app connects in to Virtual Gears, so it is reported apart.
    private var ridingAppEquipment: EquipmentItem {
        let isConnected = coordinator.peripheral.subscribedAppCount > 0
        let isSteering = coordinator.peripheral.controllingAppID != nil
        let isAdvertising = coordinator.peripheral.isAdvertising
        let detail: String
        if isSteering {
            detail = "Connected and steering"
        } else if isConnected {
            detail = "Connected"
        } else if isAdvertising {
            detail = "Waiting for connection"
        } else {
            detail = "Not advertising"
        }
        return EquipmentItem(
            isOptional: true,
            id: "ridingapp",
            title: "Riding app",
            state: isConnected ? .ok : (isAdvertising ? .pending : .warn),
            detail: detail
        )
    }

    private func gearReadout(fontSize: CGFloat) -> some View {
        VStack(spacing: 4) {
            Text(primaryGearText)
                .font(.system(
                    size: max(44, fontSize),
                    weight: .black,
                    design: .rounded
                ).monospacedDigit())
                .minimumScaleFactor(0.3)
                .lineLimit(1)
                .contentTransition(reduceMotion ? .identity : .numericText())
                .foregroundStyle(
                    coordinator.state == .active ? Color.primary : Color.secondary
                )
                .accessibilityLabel("Gear")
                .accessibilityValue(gearAccessibilityValue)
            Text(secondaryGearText)
                .font(
                    .system(
                        size: GearReadoutMetrics.secondaryPointSize(
                            forPrimary: max(44, fontSize)
                        ),
                        weight: .semibold,
                        design: .rounded
                    )
                )
                .foregroundStyle(isShiftPending ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityHidden(true)
            GearPositionRail(
                gears: coordinator.gearSequence,
                selectedIndex: coordinator.confirmedGearIndex,
                requestedIndex: coordinator.requestedGearIndex
            )
            .padding(.top, 10)
            .padding(.horizontal, 6)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Gear")
        .accessibilityValue(gearAccessibilityValue)
        .accessibilityHint(
            "Swipe up for a harder gear or down for an easier gear."
        )
        .accessibilityAdjustableAction(adjustGear)
    }

    private func shiftButton(easier: Bool) -> some View {
        let direction: ShiftDirection = easier ? .easier : .harder
        return ShiftButton(
            title: easier ? "Easier" : "Harder",
            symbol: easier ? "minus" : "plus",
            hint: easier
                ? "Requests the next easier gear. Hold to keep shifting easier."
                : "Requests the next harder gear. Hold to keep shifting harder.",
            disabled: easier ? !coordinator.canShiftEasier : !coordinator.canShiftHarder,
            externallyPressed: click.pressedButton
                == (easier ? .minus : .plus),
            isProminent: !easier
        ) {
            coordinator.shift(direction)
        } repeatAction: {
            coordinator.beginHold(direction)
        } releaseAction: {
            coordinator.endHold()
        }
    }

    /// True while the rider has asked for a gear the trainer has not confirmed.
    private var isShiftPending: Bool {
        guard let requested = coordinator.requestedGearIndex,
              let confirmed = coordinator.confirmedGearIndex else { return false }
        return requested != confirmed
    }

    /// Shifting is sequential, so the position is the only number worth reading
    /// at arm's length. The real chainring and cog go underneath, small.
    private var primaryGearText: String {
        guard let index = coordinator.confirmedGearIndex else { return "—" }
        return "\(index + 1)"
    }

    private var secondaryGearText: String {
        guard coordinator.confirmedGearIndex != nil else {
            // Any other state is already spelled out above the gear.
            return coordinator.state == .active ? "Waiting for the trainer" : " "
        }
        if isShiftPending { return "Shifting…" }
        let total = coordinator.gearSequence.count
        guard let gear = coordinator.displayedGear,
              !configuration.usesVirtualGears else {
            return "of \(total)"
        }
        return "of \(total) · \(gear.chainring)×\(gear.cog)"
    }

    private var gearAccessibilityLabel: String {
        guard let gear = coordinator.displayedGear,
              let index = coordinator.confirmedGearIndex else {
            return "Confirmed gear unavailable"
        }
        let position = "Confirmed gear \(index + 1) of "
            + "\(coordinator.gearSequence.count)"
        guard !configuration.usesVirtualGears else { return position }
        return position + ", \(gear.chainring) tooth chainring by "
            + "\(gear.cog) tooth cog"
    }

    /// VoiceOver reads a label once and re-reads the *value* when it changes, so
    /// the gear belongs in the value. With everything in the label, a rider who
    /// cannot see the screen hears nothing when they shift.
    private var gearAccessibilityValue: String {
        guard let gear = coordinator.displayedGear,
              let index = coordinator.confirmedGearIndex else {
            return "not available"
        }
        let position = "\(index + 1) of \(coordinator.gearSequence.count)"
        guard !configuration.usesVirtualGears else { return position }
        return position + ", \(gear.chainring) tooth chainring by "
            + "\(gear.cog) tooth cog"
    }

    private func adjustGear(_ direction: AccessibilityAdjustmentDirection) {
        switch direction {
        case .increment:
            guard coordinator.canShiftHarder else { return }
            coordinator.shift(.harder)
        case .decrement:
            guard coordinator.canShiftEasier else { return }
            coordinator.shift(.easier)
        @unknown default:
            break
        }
    }

    /// Says something out loud to a rider using VoiceOver. On a bike the screen
    /// is often not being looked at, so a confirmed shift has to be audible.
    private func announce(_ message: String) {
        guard voiceOverRunning else { return }
        AccessibilityNotification.Announcement(message).post()
    }

    private var statusText: String {
        if isChangingGears { return "Changing gears" }
        switch coordinator.state {
        case .connecting: return "Connecting equipment"
        case .active: return "Gears ready"
        case .reconnecting: return reconnectingText
        case .stopping: return "Stopping…"
        case .idle: return "Shifting off"
        case let .failed(message): return message
        }
    }

    /// Dropouts normally mend themselves in under ten seconds, so the rider is
    /// only asked to do something once waiting has stopped being the answer.
    private static let normalReconnectTime: Duration = .seconds(20)

    private var reconnectingText: String {
        if case let .unavailable(reason) = kickr.state {
            return "\(reason). Your trainer cannot reconnect until this is fixed."
        }
        return reconnectIsTakingLong
            ? "Trainer still not found. Keep pedalling to wake it, and check "
                + "that no other app is using it."
            : "Trainer reconnecting. Your gear will be restored."
    }

    private var statusSymbol: String {
        if isChangingGears { return "progress.indicator" }
        switch coordinator.state {
        case .active: return "checkmark.circle.fill"
        case .connecting, .stopping: return "progress.indicator"
        case .reconnecting, .failed: return "exclamationmark.triangle.fill"
        case .idle: return "stop.circle"
        }
    }

    private var statusColor: Color {
        switch coordinator.state {
        case .active: .green
        case .reconnecting, .failed: .orange
        default: .secondary
        }
    }

    /// Haptics only. A shift has to be felt through the bars rather than heard:
    /// a rider is usually wearing headphones or running the riding app's sound,
    /// and a phone chirping into that is noise, not information.
    private func performFeedback(_ kind: ShiftFeedbackKind) {
        switch kind {
        case .single:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .multiple:
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1)
        }
    }
}

/// One shift made in the riding app. The identifier makes two shifts the same way
/// count as two, so the second keeps the note up for its full time.
private struct AppShift: Equatable {
    let id = UUID()
    let direction: ShiftDirection
}

/// Where the riding app's gear sits between the easiest and hardest it can ask
/// for. It has no gear numbers: apps offer different numbers of gears and do not
/// say how many.
private struct AppRatioBar: View {
    let ratio: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { proxy in
                Capsule()
                    .fill(Color.secondary.opacity(0.25))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(.tint)
                            .frame(width: max(
                                proxy.size.height,
                                proxy.size.width * position
                            ))
                    }
            }
            .frame(height: 20)
            .animation(reduceMotion ? nil : .snappy, value: ratio)
            HStack {
                Text("Easier")
                Spacer()
                Text("Harder")
            }
            .font(.headline)
            .lineLimit(1)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .foregroundStyle(.secondary)
        }
        .accessibilityHidden(true)
    }

    /// Spaced by feel: each step up multiplies the ratio, so equal steps have to
    /// look equal.
    private var position: Double {
        let range = ShiftingMode.zwiftRatioRange
        let share = log(ratio / range.lowerBound) / log(range.upperBound / range.lowerBound)
        return min(1, max(0, share))
    }
}

private struct EquipmentItem: Identifiable {
    /// Optional equipment never raises a problem and is never waited for. A
    /// Zwift Click is an extra: the on-screen buttons always shift, so a Click
    /// that is missing or asleep is not something the rider has to fix.
    var isOptional = false

    enum LinkState: Equatable {
        case ok
        case pending
        case warn

        var symbol: String {
            switch self {
            case .ok: "checkmark.circle.fill"
            case .pending: "circle.dotted"
            case .warn: "exclamationmark.triangle.fill"
            }
        }

        var tint: Color {
            switch self {
            case .ok: .green
            case .pending: .secondary
            case .warn: .orange
            }
        }
    }

    let id: String
    let title: String
    let state: LinkState
    let detail: String
}

/// An ordinary SwiftUI button, deliberately so: a filled, clearly bounded
/// shape with a label, the system pressed state and standard accessibility.
/// It is simply sized far above the 44 pt minimum for use on a bike. Holding it
/// keeps shifting, matching how holding a Click button sweeps the cassette.
private struct ShiftButton: View {
    let title: String
    let symbol: String
    let hint: String
    let disabled: Bool
    var externallyPressed = false
    /// Harder is drawn solid and easier is drawn light. Two identical slabs
    /// differing only by a small symbol have to be read before they can be
    /// used; a difference in weight can be seen without looking directly at
    /// it, and survives being seen in greyscale.
    var isProminent = true
    let action: () -> Void
    let repeatAction: () -> Void
    let releaseAction: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var symbolSize: CGFloat = 56
    @State private var repeatTask: Task<Void, Never>?
    @State private var isHeld = false
    @State private var hasRepeated = false
    /// Releasing a hold also completes the underlying Button tap. Suppress that
    /// completion briefly, but never long enough to swallow a later real tap.
    @State private var suppressTapUntil: Date?

    var body: some View {
        styledButton
            .buttonBorderShape(.roundedRectangle(radius: 24))
        .disabled(disabled)
        .brightness(externallyPressed ? -0.12 : 0)
        .scaleEffect(externallyPressed && !reduceMotion ? 0.96 : 1)
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .stroke(.tint, lineWidth: externallyPressed ? 5 : 0)
                .padding(2)
                .allowsHitTesting(false)
        }
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.08),
            value: externallyPressed
        )
        // The button keeps its normal tap behaviour; this only adds the hold.
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in startRepeat() }
                .onEnded { _ in finishRepeat() }
        )
        .onDisappear(perform: cancelRepeat)
        // A cancelled touch never reports an end, so leaving the foreground has
        // to stop the repeat too or it would keep shifting with no finger down.
        .onChange(of: scenePhase) {
            if scenePhase != .active { cancelRepeat() }
        }
        .accessibilityLabel("Shift \(title.lowercased())")
        .accessibilityValue(externallyPressed ? "Pressed" : "")
        .accessibilityHint(
            disabled ? "You are already in the last gear" : hint
        )
    }

    @ViewBuilder
    private var styledButton: some View {
        if isProminent {
            plainButton.buttonStyle(.borderedProminent)
        } else {
            // Tinted rather than neutral: a grey slab beside a solid one reads
            // as unavailable, and this button is anything but.
            plainButton
                .buttonStyle(.bordered)
                .background(
                    Color.accentColor.opacity(disabled ? 0 : 0.16),
                    in: RoundedRectangle(cornerRadius: 24)
                )
        }
    }

    private var plainButton: some View {
        Button(action: tapped) {
            VStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: symbolSize, weight: .black, design: .rounded))
                    .frame(height: symbolSize)
                Text(title)
                    .font(.title2.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func tapped() {
        if let suppressTapUntil, Date() < suppressTapUntil {
            self.suppressTapUntil = nil
            return
        }
        suppressTapUntil = nil
        action()
    }

    private func startRepeat() {
        guard !disabled, repeatTask == nil else { return }
        isHeld = true
        hasRepeated = false
        suppressTapUntil = nil
        repeatTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, isHeld else { return }
            // Said once. From here the trainer sets the pace, so the sweep runs
            // as fast as gears can really be confirmed instead of on a timer
            // that either outruns the trainer or has its beats dropped.
            hasRepeated = true
            repeatAction()
        }
    }

    private func finishRepeat() {
        stopRepeat(cancelled: false)
    }

    private func cancelRepeat() {
        stopRepeat(cancelled: true)
    }

    private func stopRepeat(cancelled: Bool) {
        let wasSweeping = isHeld && hasRepeated
        isHeld = false
        repeatTask?.cancel()
        repeatTask = nil
        if wasSweeping {
            releaseAction()
            suppressTapUntil = cancelled ? nil : Date().addingTimeInterval(0.4)
        }
        hasRepeated = false
    }
}

private struct GearPositionRail: View {
    let gears: [VirtualGear]
    let selectedIndex: Int?
    let requestedIndex: Int?
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiate

    var body: some View {
        let markers = GearRail.markers(
            count: gears.count,
            selected: selectedIndex,
            requested: requestedIndex
        )
        return GeometryReader { proxy in
            let spacing: CGFloat = 4
            let width = max(
                3,
                (proxy.size.width - spacing * CGFloat(max(0, markers.count - 1)))
                    / CGFloat(max(1, markers.count))
            )
            // Bottom-aligned, so the filled gears behind the rider read as a
            // level rising through the range rather than a row of dots that can
            // only be understood by counting them.
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(Array(markers.enumerated()), id: \.offset) { _, marker in
                    Capsule()
                        .fill(fill(marker))
                        .frame(
                            width: width,
                            height: Self.height * marker.relativeHeight
                        )
                        .overlay {
                            if marker == .requested
                                || (differentiate && marker == .selected) {
                                Capsule().stroke(Color.accentColor, lineWidth: 2)
                            }
                        }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: Self.height)
        // The big readout directly above already says which gear this is, and
        // saying it twice makes a rider swipe past the same fact to reach the
        // shift buttons. This is a picture of what that number means.
        .accessibilityHidden(true)
    }

    private static let height: CGFloat = 44

    private func fill(_ marker: GearRailMarker) -> Color {
        switch marker {
        case .selected: .accentColor
        case .requested: .accentColor.opacity(0.45)
        case .behind: .accentColor.opacity(0.4)
        case .ahead: .secondary.opacity(0.3)
        }
    }
}

#Preview("First run") {
    let kickr = KickrCentralService()
    let click = ClickCentralService()
    let headwind = HeadwindCentralService()
    VirtualGearsHomeView(
        store: ConfigurationStore(defaults: UserDefaults(suiteName: "preview.firstRun")!),
        kickr: kickr,
        click: click,
        headwind: headwind,
        coordinator: ProxyCoordinator(
            kickr: kickr,
            click: click,
            peripheral: FTMSPeripheral(shiftingMode: .zwiftCompatible),
            screen: DeviceScreenWake()
        ),
        isDemoMode: .constant(false)
    )
}
