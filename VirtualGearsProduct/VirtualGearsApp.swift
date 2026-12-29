import SwiftUI
import VirtualGearsCore

@main
struct VirtualGearsApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var configurationStore: ConfigurationStore
    @State private var kickr: KickrCentralService
    @State private var click: ClickCentralService
    @State private var headwind: HeadwindCentralService
    @State private var coordinator: ProxyCoordinator
    @State private var isDemoMode = false
    @State private var setupChange: Task<Void, Never>?

    init() {
        let defaults: UserDefaults
#if DEBUG
        if let suite = ProcessInfo.processInfo.environment["VG_LAUNCH_TEST_SUITE"],
           suite.hasPrefix("VirtualGears.LaunchTest.") {
            defaults = UserDefaults(suiteName: suite)!
        } else {
            defaults = ScreenshotFixture.current == nil
                ? .standard : ScreenshotFixture.makeDefaults()
        }
#else
        defaults = .standard
#endif
        let configurationStore = ConfigurationStore(defaults: defaults)
        let kickr = KickrCentralService(defaults: defaults)
        let click = ClickCentralService(defaults: defaults)
        let headwind = HeadwindCentralService(defaults: defaults)
        _configurationStore = State(initialValue: configurationStore)
        _kickr = State(initialValue: kickr)
        _click = State(initialValue: click)
        _headwind = State(initialValue: headwind)
        _coordinator = State(initialValue: ProxyCoordinator(
            kickr: kickr,
            click: click,
            peripheral: FTMSPeripheral(shiftingMode: configurationStore.configuration.shiftingMode),
            screen: DeviceScreenWake(),
            defaults: defaults,
            configuration: configurationStore.configuration
        ))
    }

    var body: some Scene {
        WindowGroup {
#if DEBUG
            if let scenario = ScreenshotFixture.current {
                ScreenshotFixtureView(
                    scenario: scenario,
                    store: configurationStore,
                    kickr: kickr,
                    click: click,
                    headwind: headwind,
                    coordinator: coordinator
                )
            } else {
                productView
            }
#else
            productView
#endif
        }
    }

    private var productView: some View {
        VirtualGearsHomeView(
            store: configurationStore,
            kickr: kickr,
            click: click,
            headwind: headwind,
            coordinator: coordinator,
            isDemoMode: $isDemoMode
        )
        .onChange(of: configurationStore.configuration.setupComplete) { _, complete in
            // Changing mode can make the parked gear invalid and back again.
            // The shutdown disconnects the KICKR, so once setup is valid again
            // it is reconnected, after any shutdown still in progress.
            let previous = setupChange
            setupChange = Task {
                await previous?.value
                guard complete else {
                    await coordinator.shutdown()
                    return
                }
                guard !isDemoMode, !coordinator.isShiftingPresented else { return }
                kickr.autoConnectSavedDevice()
                coordinator.makeTrainerProxyAvailable()
                if configurationStore.configuration.connectsClick {
                    click.autoConnectSavedDevice()
                }
            }
        }
        .onChange(of: headwind.hasSavedDevice) { _, saved in
            if !saved, configurationStore.configuration.usesHeadwind {
                configurationStore.configuration.forgetHeadwind()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, !isDemoMode,
                  !coordinator.isShiftingPresented else { return }
            kickr.autoConnectSavedDevice()
            coordinator.makeTrainerProxyAvailable()
            if configurationStore.configuration.connectsClick {
                click.autoConnectSavedDevice()
            }
            if configurationStore.configuration.usesHeadwind {
                headwind.autoConnectSavedDevice()
            }
            coordinator.resetInterruptedWheelSizeIfNeeded()
        }
    }
}

#if DEBUG
enum ScreenshotFixture: String {
    case starting = "-shotStarting"
    case restoring = "-shotRestoring"
    case startupLooking = "-shotStartupLooking"
    case startupChoosing = "-shotStartupChoosing"
    case startupClickChoice = "-shotStartupClickChoice"
    case ready = "-shotReady"
    /// A trainer that is connected but a bike whose gear has not been
    /// confirmed — the one blocker a rider cannot fix by waiting.
    case unparked = "-shotUnparked"
    /// A chain left somewhere that worked for other gears but not for these.
    case chainOutOfReach = "-shotChainOutOfReach"
    case failed = "-shotFailed"
    case ride = "-shotRide"
    case rideAccessibility = "-shotRideAccessibility"
    case rideWaiting = "-shotRideWaiting"
    case rideLowBattery = "-shotRideLowBattery"
    case ridePending = "-shotRidePending"
    case ridePressed = "-shotRidePressed"
    case rideReconnecting = "-shotRideReconnecting"
    case rideBluetoothOff = "-shotRideBluetoothOff"
    case rideStopping = "-shotRideStopping"
    case rideWheelSize = "-shotRideWheelSize"
    case zwiftReady = "-shotZwiftReady"
    case zwiftRide = "-shotZwiftRide"
    case zwiftWaiting = "-shotZwiftWaiting"
    case zwiftSettings = "-shotZwiftSettings"
    case settings = "-shotSettings"
    case settingsSearching = "-shotSettingsSearching"
    case settingsResults = "-shotSettingsResults"
    case settingsUntestedTrainer = "-shotSettingsUntestedTrainer"
    case settingsTimedOut = "-shotSettingsTimedOut"
    case settingsBluetoothIssue = "-shotSettingsBluetoothIssue"
    case settingsStalled = "-shotSettingsStalled"
    case settingsClickLowBattery = "-shotSettingsClickLowBattery"
    case settingsClickSingleCandidate = "-shotSettingsClickSingleCandidate"
    case settingsClickSwitchCandidate = "-shotSettingsClickSwitchCandidate"
    case settingsClickSwitchChoice = "-shotSettingsClickSwitchChoice"
    case settingsClickRejected = "-shotSettingsClickRejected"
    case settingsClickDuplicates = "-shotSettingsClickDuplicates"
    case settingsClickIdentifying = "-shotSettingsClickIdentifying"
    case settingsUnsafeGears = "-shotSettingsUnsafeGears"
    case settingsAccessibility = "-shotSettingsAccessibility"
    case setupWizard = "-shotSetupWizard"
    case setupWizardAccessibility = "-shotSetupWizardAccessibility"
    case gears = "-shotGears"
    case realGears = "-shotRealGears"
    case headwind = "-shotHeadwind"
    case headwindAutomatic = "-shotHeadwindAutomatic"
    case headwindPending = "-shotHeadwindPending"
    case headwindError = "-shotHeadwindError"
    case demo = "-shotDemo"

    static let kickrID = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
    static let clickID = UUID(uuidString: "10000000-0000-0000-0000-000000000002")!
    static let headwindID = UUID(uuidString: "10000000-0000-0000-0000-000000000003")!
    static let ridingAppID = UUID(uuidString: "10000000-0000-0000-0000-000000000004")!
    private static let defaultsSuiteName = "VirtualGears.ScreenshotFixture"

    static var current: Self? {
        ProcessInfo.processInfo.arguments.lazy.compactMap(Self.init(rawValue:)).first
    }

    var stagesClickScan: Bool {
        switch self {
        case .startupClickChoice, .settingsClickSingleCandidate,
             .settingsClickSwitchCandidate, .settingsClickSwitchChoice:
            true
        default:
            false
        }
    }

    static func makeDefaults() -> UserDefaults {
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defaults.removePersistentDomain(forName: defaultsSuiteName)
        if current == .restoring {
            defaults.set(2105, forKey: "VirtualGears.unfinishedRideBaselineMillimeters")
            defaults.set(kickrID.uuidString, forKey: "VirtualGears.unfinishedRideTrainerID")
        }
        return defaults
    }
}

private struct ScreenshotFixtureView: View {
    let scenario: ScreenshotFixture
    @Bindable var store: ConfigurationStore
    @Bindable var kickr: KickrCentralService
    @Bindable var click: ClickCentralService
    @Bindable var headwind: HeadwindCentralService
    @Bindable var coordinator: ProxyCoordinator

    var body: some View {
        Group {
            switch scenario {
            case .starting, .restoring, .startupLooking, .startupChoosing, .startupClickChoice, .ready, .failed,
                 .unparked, .chainOutOfReach, .zwiftReady:
                StartupView(
                    store: store,
                    kickr: kickr,
                    click: click,
                    headwind: headwind,
                    coordinator: coordinator,
                    beginsDiscovery: false,
                    startsWithTrainerChoice: scenario == .startupChoosing
                )
            case .ride, .rideAccessibility, .rideWaiting, .rideLowBattery,
                 .ridePending, .ridePressed, .rideReconnecting, .rideBluetoothOff, .rideStopping,
                 .rideWheelSize, .zwiftRide, .zwiftWaiting:
                ShiftingView(
                    store: store,
                    kickr: kickr,
                    click: click,
                    headwind: headwind,
                    coordinator: coordinator,
                    onRiderStop: {}
                )
            case .settings, .settingsSearching, .settingsResults,
                 .settingsUntestedTrainer, .settingsTimedOut,
                 .settingsBluetoothIssue, .settingsStalled,
                 .settingsClickLowBattery, .settingsClickDuplicates,
                 .settingsClickSingleCandidate, .settingsClickSwitchCandidate,
                 .settingsClickSwitchChoice, .settingsClickRejected,
                 .settingsClickIdentifying,
                 .settingsUnsafeGears,
                 .settingsAccessibility, .zwiftSettings:
                NavigationStack {
                    SetupView(
                        store: store,
                        kickr: kickr,
                        click: click,
                        headwind: headwind,
                        autoConnectsOnAppear: false
                    )
                }
            case .setupWizard, .setupWizardAccessibility:
                NavigationStack {
                    SetupWizardView(store: store, onTryDemo: {}, onFinish: {})
                }
            case .gears, .realGears:
                NavigationStack {
                    GearChoiceView(store: store)
                }
            case .headwind, .headwindAutomatic, .headwindPending, .headwindError:
                NavigationStack {
                    HeadwindControlView(headwind: headwind)
                }
            case .demo:
                DemoModeView(onExit: {})
            }
        }
        .dynamicTypeSize(
            ProcessInfo.processInfo.arguments.contains("-shotLargestText")
                || scenario == .rideAccessibility
                || scenario == .setupWizardAccessibility
                || scenario == .settingsAccessibility
                ? .accessibility5 : .large
        )
        .task {
            stage()
            try? await Task.sleep(for: .milliseconds(500))
            stage()
            if scenario == .settingsClickRejected {
                click.stageSavedIdentityRejection()
            } else if scenario == .startupClickChoice {
                click.startScanning()
            }
        }
        .task(id: click.scanGeneration) {
            guard scenario.stagesClickScan, click.isScanning else { return }
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            if scenario != .settingsClickSwitchCandidate {
                click.stageDiscoveredCandidate(BluetoothCandidate(
                    id: ScreenshotFixture.clickID, name: "Zwift Click"
                ))
                if scenario == .settingsClickSingleCandidate { return }
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled else { return }
            }
            click.stageDiscoveredCandidate(BluetoothCandidate(
                id: UUID(uuidString: "10000000-0000-0000-0000-000000000012")!,
                name: scenario == .startupClickChoice ? "Zwift Click" : "Replacement Click"
            ))
        }
    }

    private func stage() {
        guard scenario != .demo else { return }
        let usesZwift = [.zwiftReady, .zwiftRide, .zwiftWaiting, .zwiftSettings,
                         .setupWizard, .setupWizardAccessibility].contains(scenario)
        var configuration = AppConfiguration(shiftingMode: usesZwift ? .zwiftCompatible : .independent)
        configuration.parkInSuggestion()
        // Every fixture here represents a rider who has already been through
        // setup once, not a first launch — so the guide should not pop up
        // and steal the screenshot. The wizard fixture is the one exception:
        // it exists to test the guide itself, so it must start unseen.
        if scenario != .setupWizard {
            configuration.completeSetupWizard()
        }
        if scenario != .startupLooking && scenario != .startupChoosing {
            configuration.rememberKickr(
                named: "Wahoo KICKR 2A93",
                id: ScreenshotFixture.kickrID
            )
        }
        let needsClick = scenario == .settingsClickSingleCandidate || scenario == .startupClickChoice
        if !needsClick {
            configuration.rememberClick(
                named: "Zwift Click",
                id: ScreenshotFixture.clickID
            )
        }
        configuration.rememberHeadwind(
            named: "KICKR HEADWIND 4D21",
            id: ScreenshotFixture.headwindID
        )
        configuration.usesVirtualGears = scenario != .realGears
        if scenario == .settingsUnsafeGears {
            configuration.usesVirtualGears = true
            configuration.gearLadderID = GearLadderCatalog.customLadderID
            configuration.customLadder = CustomGearLadder(
                gearCount: 24,
                easiestRatioHundredths: 24,
                hardestRatioHundredths: 1_000
            )
        }
        // The screenshot rider has already parked the bike and confirmed the
        // gear, which is the state every screen after setup is drawn in.
        if scenario == .unparked {
            configuration.physical.parkedChainringTeeth = nil
            configuration.physical.parkedCogTeeth = nil
        } else if scenario == .chainOutOfReach {
            configuration.physical.parkedChainringTeeth = 50
            configuration.physical.parkedCogTeeth = 11
        } else {
            configuration.parkInSuggestion()
        }
        store.configuration = configuration

        let otherTrainer = scenario == .settingsUntestedTrainer
            ? "Wahoo KICKR SNAP 7B20" : "Wahoo KICKR 7B20"
        let trainerCandidates = [
            BluetoothCandidate(
                id: ScreenshotFixture.kickrID,
                name: "Wahoo KICKR 2A93",
                compatibility: .supported
            ),
            BluetoothCandidate(
                id: UUID(uuidString: "10000000-0000-0000-0000-000000000011")!,
                name: otherTrainer,
                compatibility: TrainerModel.compatibility(forAdvertisedName: otherTrainer)
            ),
        ]
        let stagedTrainerState: ProductConnectionState
        switch scenario {
        case .starting, .restoring:
            stagedTrainerState = .connecting(name: configuration.kickrName)
        case .startupLooking, .settingsSearching:
            stagedTrainerState = .scanning
        case .settingsBluetoothIssue:
            stagedTrainerState = .unavailable(
                "Bluetooth permission is required to find equipment."
            )
        case .settingsStalled:
            stagedTrainerState = .connecting(name: configuration.kickrName)
        default:
            stagedTrainerState = .ready
        }
        kickr.stageScreenshot(
            name: configuration.kickrName.isEmpty
                ? "Wahoo KICKR 2A93" : configuration.kickrName,
            state: stagedTrainerState,
            candidates: scenario == .startupChoosing
                || scenario == .settingsResults
                || scenario == .settingsUntestedTrainer
                ? trainerCandidates : [],
            stalled: scenario == .settingsStalled
        )
        let duplicateClicks = [
            BluetoothCandidate(
                id: ScreenshotFixture.clickID,
                name: "Zwift Click"
            ),
            BluetoothCandidate(
                id: UUID(uuidString: "10000000-0000-0000-0000-000000000012")!,
                name: "Zwift Click"
            ),
        ]
        let clickCandidates =
            scenario == .settingsClickDuplicates
                || scenario == .settingsClickIdentifying ? duplicateClicks : []
        click.stageScreenshot(
            name: configuration.clickName,
            batteryLevel: scenario == .settingsClickLowBattery ? 15 : 82,
            candidates: clickCandidates,
            state: needsClick ? .disconnected : .ready,
            identifying: scenario == .settingsClickIdentifying
                ? ScreenshotFixture.clickID : nil,
            stagesScan: scenario.stagesClickScan
        )
        headwind.stageScreenshot(
            name: configuration.headwindName ?? "KICKR HEADWIND",
            speed: 50,
            manual: scenario != .headwindAutomatic,
            pending: scenario == .headwindPending,
            error: scenario == .headwindError
                ? "The Headwind did not confirm the change." : nil
        )

        if scenario == .rideLowBattery {
            click.stageScreenshot(name: configuration.clickName, batteryLevel: 15)
        } else if scenario == .ridePressed {
            click.stageScreenshotPressedButton(.plus)
        }

        if scenario == .ready || scenario == .rideWaiting || scenario == .zwiftReady
            || scenario == .unparked || scenario == .chainOutOfReach {
            (coordinator.peripheral as? FTMSPeripheral)?
                .stageScreenshotAdvertising()
        } else if isRideScenario {
            (coordinator.peripheral as? FTMSPeripheral)?
                .stageScreenshotConnection()
        }
        if isRideScenario {
            if configuration.shiftingMode == .zwiftCompatible {
                coordinator.stageScreenshotAppRide(
                    configuration: configuration, ratio: scenario == .zwiftRide ? 2.4 : nil
                )
            } else {
                coordinator.stageScreenshotRide(configuration: configuration)
            }
        }
        if scenario == .failed {
            coordinator.stageScreenshotFailure("KICKR denied FTMS control")
        } else if scenario == .ridePending {
            coordinator.stageScreenshotPendingShift()
        } else if scenario == .rideReconnecting || scenario == .rideBluetoothOff {
            kickr.stageScreenshot(
                name: configuration.kickrName,
                state: scenario == .rideBluetoothOff
                    ? .unavailable("Bluetooth is off")
                    : .connecting(name: configuration.kickrName)
            )
            coordinator.stageScreenshotReconnecting()
        } else if scenario == .rideStopping {
            coordinator.stageScreenshotStopping()
        } else if scenario == .rideWheelSize {
            coordinator.stageScreenshotRidingAppWheelSize()
        }
    }

    private var isRideScenario: Bool {
        switch scenario {
        case .ride, .rideAccessibility, .rideWaiting, .rideLowBattery,
             .ridePending, .ridePressed, .rideReconnecting, .rideBluetoothOff, .rideStopping,
             .rideWheelSize, .zwiftRide, .zwiftWaiting:
            true
        default:
            false
        }
    }
}
#endif
