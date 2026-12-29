import Foundation
import Observation

@MainActor
@Observable
public final class ProxyCoordinator {
    /// Where shifting has got to, and every rule that follows from it. Kept in
    /// the package so those rules can be checked without a trainer.
    public private(set) var lifecycle = ShiftingLifecycle()
    public private(set) var displayedGear: VirtualGear?
    public private(set) var confirmedGearIndex: Int?
    /// The gear the rider asked for. It differs from `confirmedGearIndex` only
    /// while the trainer has not acknowledged a shift, so the ride screen can
    /// acknowledge a tap without ever displaying an unconfirmed gear.
    public private(set) var requestedGearIndex: Int?
    public private(set) var gearSequence: [VirtualGear] = []
    public private(set) var shiftConfirmation = 0
    public private(set) var shiftingMode = ShiftingMode.independent
    public private(set) var hasPendingWheelSizeReset = false
    public private(set) var requestedAppRatio: Double?
    public private(set) var confirmedAppRatio: Double?
    private var appParkedRatio: Double?
    /// The last confirmed app ratio when a Stop or failed Start could not put
    /// the normal wheel size back. The KICKR may still hold it, so the riding
    /// app is told that rather than the parked ratio.
    private var unrestoredAppRatio: Double?
    private var appRatioSetting: AppRatioSetting?
    /// Whether the trainer is known to still hold `appRatioSetting`. False
    /// while a write is unanswered and after any interruption, so a repeated
    /// gear is only skipped when skipping it is certain to change nothing.
    private var trainerHoldsAppRatio = false
    /// A gear the riding app asked for that has not reached the trainer. It is
    /// tried once on recovery, never reported as confirmed before then.
    private var pendingAppRatio: Double?
    /// The waiting gear that recovery last tried. Riding apps repeat their gear
    /// every second, so without this a refused one would be queued again and
    /// the confirmed gear would never be put back.
    private var triedAppRatio: Double?
    private var appShiftingSession = false
    private var appSimulation = ZwiftSimulation()
    /// The wheel size the gears are currently built around. A riding app can
    /// supply a new one while shifting is under way, so it is not the size the
    /// trainer gets back on Stop.
    ///
    /// That is not because riding apps change the wheel size part-way through a
    /// ride. FulGaz was watched for five minutes and sent it only as part of
    /// starting its ride, twice, never in between (see the FulGaz capture in
    /// DEVELOPMENT.md). It is because a riding app sends it when
    /// *its* ride starts, and that need not line up with shifting: a rider who
    /// enables gears first and then starts a course gets a new wheel size with
    /// those gears already engaged.
    /// The wheel size the trainer sits at with no virtual gear applied, and
    /// the size every gear is scaled away from.
    ///
    /// There is one of these because there is one trainer. It used to be two
    /// numbers, one for "this time" and one "parked" between runs, which were
    /// handed back and forth and had to be kept in step by hand. Virtual Gears
    /// is a piece of gear on the bike rather than shifting of its own: the riding
    /// app has runs, and this is simply the wheel size we last agreed on.
    ///
    /// nil means nobody has told us anything yet, so the 2070 mm reference is
    /// used.
    private var trainerWheelSizeMillimeters: Double?

    /// Whether the wheel size above came from a riding app rather than from us.
    private var wheelSizeCameFromRidingApp = false

    /// The wheel size this time's gears are built around, or nil when no gears
    /// are engaged.
    public var wheelSizeGearsAreBuiltAround: Double? {
        gearEngine == nil && !appShiftingSession ? nil : trainerWheelSizeMillimeters
    }
    /// True while gears are engaged around a wheel size a riding app chose, so
    /// the ride screen can say whose number they are built around.
    public var ridingAppSetWheelSize: Bool {
        (gearEngine != nil || appShiftingSession) && wheelSizeCameFromRidingApp
    }
    /// Whether a virtual gear has actually reached the trainer this time. Until
    /// it has, there is nothing to put right and nothing to report as unreset.
    private var hasAppliedVirtualGear = false

    public let peripheral: any FitnessMachineBroadcast
    private let kickr: any TrainerLink
    private let click: any ShifterLink
    private let screen: any ScreenWake
    private let defaults: UserDefaults
    private var gearEngine: ConfirmedGearEngine?
    private var shiftTask: Task<Void, Never>?
    /// The run of shifting that is still getting going. A stop waits for this to
    /// finish before it puts the trainer back, so the two can never be writing
    /// wheel sizes to the trainer at the same time.
    private var startTask: Task<Void, Never>?
    /// Set while a shift button is held. The sweep continues off each confirmed
    /// gear rather than a timer, so it never runs ahead of the trainer.
    private var heldDirection: ShiftDirection?
    private var recoveryTask: Task<Void, Never>?
    private var usesClick = false
    private var feedback = ShiftFeedbackLedger()
    /// Set while the gears are being rebuilt, either because a riding app
    /// moved the wheel size or because the rider chose different gears.
    /// Shifting stands aside for it, and only one rebuild runs at a time: two
    /// would each be working from a picture of the gears the other had already
    /// changed, leaving the rider shown a gear the trainer is not on.
    private var wheelSizeUpdateInProgress = false
    private var wheelSizeResetTask: Task<Void, Never>?
    private var wheelSizeResetGeneration: UUID?
    /// Opening the app asks for a transparent trainer proxy. This stays true
    /// while shifting is off, because Start and Stop own gears, not the riding
    /// app's trainer connection.
    private var proxyWanted = false
    /// A normal Stop has to reset Virtual Gears' current gear without racing
    /// the riding app's command queue. Commands already executing finish first;
    /// new ones wait and continue transparently after the reset.
    private var pcCommandGateDepth = 0
    private var pcCommandsInFlight = 0
    private var pcCommandGateWaiters: [CheckedContinuation<Void, Never>] = []
    private var pcCommandIdleWaiters: [CheckedContinuation<Void, Never>] = []
    private var stopCompletionWaiters: [CheckedContinuation<Void, Never>] = []

    /// How many terrain updates have arrived this time. Only used to give the
    /// log a sense of scale: a wheel-size command arriving after thousands of
    /// terrain updates is plainly mid-ride, one arriving after a handful is
    /// plainly part of starting up.
    private var terrainUpdateCount = 0


    /// The wheel size used to build shifting's gears, written down before shifting
    /// starts. Shifting normally sends it again on Stop and clears this, so a value
    /// still here at launch means the last ride never got to remove its gear.
    /// The stored name keeps its old wording on purpose. Renaming it would
    /// orphan the record on a phone that is carrying one right now, and that
    /// record is the only thing that can put the trainer back.
    private let interruptedShiftingKey = "VirtualGears.unfinishedRideBaselineMillimeters"
    private let interruptedTrainerIDKey = "VirtualGears.unfinishedRideTrainerID"

    public var state: ShiftingState { lifecycle.state }
    public var failure: ShiftingFailure? { lifecycle.failure }
    public var lastShiftFeedback: ShiftFeedbackKind { feedback.latest }
    public var interruptedTrainerID: UUID? {
        guard hasPendingWheelSizeReset,
              let stored = defaults.string(forKey: interruptedTrainerIDKey)
        else { return nil }
        return UUID(uuidString: stored)
    }

    public func canSelectTrainer(_ id: UUID) -> Bool {
        interruptedTrainerID.map { $0 == id } ?? true
    }

    public var isShiftingPresented: Bool { lifecycle.isShiftingPresented }

    public var canShiftEasier: Bool {
        shiftingMode == .independent && lifecycle.isShifting && (confirmedGearIndex ?? 0) > 0
    }

    public var canShiftHarder: Bool {
        shiftingMode == .independent && lifecycle.isShifting
            && (confirmedGearIndex ?? Int.max) < gearSequence.count - 1
    }

    /// Makes the transparent trainer proxy available without enabling gears.
    ///
    /// The riding app owns its ride. Virtual Gears can therefore pass trainer
    /// data and commands through as soon as the KICKR is usable, while the rider
    /// separately decides when to apply virtual shifting.
    public func makeTrainerProxyAvailable() {
        proxyWanted = true
        // A locked iPhone moves peripheral advertisements into an iOS-only
        // overflow area. Keep the app visible so riding apps on computers can
        // discover and connect to the trainer proxy.
        screen.keepAwake = true
        kickr.resumeSavedConnection()
        startProxyIfSafe()
    }

    public init(
        kickr: any TrainerLink,
        click: any ShifterLink,
        peripheral: any FitnessMachineBroadcast,
        screen: any ScreenWake,
        defaults: UserDefaults = .standard,
        configuration: AppConfiguration = AppConfiguration()
    ) {
        self.kickr = kickr
        self.click = click
        self.peripheral = peripheral
        self.screen = screen
        self.defaults = defaults
        hasPendingWheelSizeReset =
            defaults.object(forKey: interruptedShiftingKey) != nil

        peripheral.commandHandler = { [weak self] request, source in
            guard let self else {
                return .init(result: .operationFailed, status: nil)
            }
            return await self.handle(request, from: source)
        }
        kickr.eventHandler = { [weak self] event in
            self?.handleKickrEvent(event)
        }
        kickr.stateHandler = { [weak self] connectionState in
            self?.handleKickrState(connectionState)
        }
        click.shiftHandler = { [weak self] request in
            self?.handleShiftRequest(request)
        }
        peripheral.zwiftCommandHandler = { [weak self] request, source in
            guard let self else { return [] }
            return await self.handleZwift(request, from: source)
        }
        configureShifting(configuration)
    }

    @discardableResult
    public func configureShifting(_ configuration: AppConfiguration) -> Bool {
        guard lifecycle.shiftingID == nil else {
            log("Stop shifting before changing modes or the physical setup", .warning)
            return false
        }
        if shiftingMode != configuration.shiftingMode {
            requestedAppRatio = nil
            confirmedAppRatio = nil
            unrestoredAppRatio = nil
            appSimulation = ZwiftSimulation()
        }
        shiftingMode = configuration.shiftingMode
        appParkedRatio = configuration.hasSafeCircumference ? configuration.parkedGear?.ratio : nil
        if !wheelSizeCameFromRidingApp,
           defaults.object(forKey: interruptedShiftingKey) == nil {
            trainerWheelSizeMillimeters = Double(configuration.neutralCircumferenceMillimeters)
        }
        if shiftingMode == .zwiftCompatible { click.disconnect() }
        peripheral.configureShiftingMode(shiftingMode)
        return true
    }

    public func updateConfiguration(_ configuration: AppConfiguration) async {
        guard lifecycle.shiftingID == nil else { return }
        closePCCommandGate()
        defer { reopenPCCommandGate() }
        await waitForPCCommandsToFinish()
        guard !Task.isCancelled, lifecycle.shiftingID == nil else { return }
        configureShifting(configuration)
    }

    /// A record from an interrupted shifting session means the KICKR may still
    /// be carrying a virtual gear. Do not expose it as a normal trainer until
    /// recovery has restored the recorded baseline. A live shifting session
    /// owns its own record and may advertise.
    private func startProxyIfSafe() {
        guard proxyWanted, kickr.isReady, !peripheral.isAdvertising else { return }
        let hasUnfinishedShifting =
            defaults.object(forKey: interruptedShiftingKey) != nil
        guard !hasUnfinishedShifting || lifecycle.shiftingID != nil else { return }
        peripheral.startAdvertising()
    }

    /// Resets the wheel size after shifting that never got to stop.
    ///
    /// Shifting normally resets to its wheel size on Stop. If iOS ends the app
    /// first, that never runs and the trainer keeps the last gear's wheel size,
    /// which would quietly distort its speed and distance for anything else that
    /// connects to it. Shifting's wheel size is written down before shifting
    /// starts, so the next launch can finish the reset.
    ///
    /// Nothing is reported to the rider. This is tidying up after an interruption
    /// they did not cause and cannot act on, and shifting they are about to start
    /// sets its own gear regardless.
    public func resetInterruptedWheelSizeIfNeeded() {
        guard wheelSizeResetTask == nil, lifecycle.isNotShifting else { return }
        let generation = UUID()
        wheelSizeResetGeneration = generation
        wheelSizeResetTask = Task { [weak self] in
            await self?.resetInterruptedWheelSize()
            guard self?.wheelSizeResetGeneration == generation else { return }
            self?.wheelSizeResetTask = nil
            self?.wheelSizeResetGeneration = nil
        }
    }

    /// Pauses launch-time recovery while the local demo is open.
    ///
    /// The saved wheel size remains in place, so returning to the real startup
    /// flow can try again. Demo Mode must never be the reason a trainer command
    /// is sent.
    public func suspendInterruptedWheelSizeRecovery() {
        wheelSizeResetTask?.cancel()
        wheelSizeResetTask = nil
        wheelSizeResetGeneration = nil
    }

    private func resetInterruptedWheelSize() async {
        guard lifecycle.isNotShifting else { return }
        let token = lifecycle.wheelSizeResetToken
        guard defaults.object(forKey: interruptedShiftingKey) != nil else { return }
        hasPendingWheelSizeReset = true
        if let trainerID = defaults.string(forKey: interruptedTrainerIDKey),
           kickr.selectedID?.uuidString != trainerID {
            log(
                "Waiting for the trainer that needs its wheel size restored",
                .warning
            )
            return
        }
        let wheelSize = trainerWheelSizeMillimeters
            ?? defaults.double(forKey: interruptedShiftingKey)
        guard wheelSize > 0 else {
            clearInterruptedShiftingRecord()
            trainerWheelSizeMillimeters = wheelSize
            startProxyIfSafe()
            return
        }
        for _ in 0..<100 {
            if kickr.isReady { break }
            guard isStillWanted(token) else { return }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        guard isStillWanted(token), kickr.isReady else { return }
        do {
            if !kickr.hasFTMSControl {
                let control = try await kickr.execute(.requestControl)
                guard control.result == .success else { return }
            }
            // Shifting can have started while control was being asked for. Its
            // own gear is the wheel size that should win, and it owns the
            // record below, so the reset stands down rather than overwrite
            // either.
            guard isStillWanted(token) else { return }
            let command = try WahooKickrCommand.setWheelCircumference(
                millimeters: wheelSize
            )
            let response = try await kickr.executeWahoo(command)
            guard response.confirmsSuccess(for: command) else { return }
            guard isStillWanted(token) else { return }
            clearInterruptedShiftingRecord()
            log("Reset the wheel size after interrupted shifting")
            startProxyIfSafe()
        } catch {
            log(
                "Could not yet reset the wheel size after interrupted shifting: "
                    + error.localizedDescription,
                .warning
            )
        }
    }

    private func isStillWanted(_ token: UUID) -> Bool {
        !Task.isCancelled && lifecycle.isWheelSizeResetWanted(token)
    }

    /// Starts shifting immediately so the UI can switch to the ride screen in the
    /// same update. The state transition is synchronous, so a second tap is
    /// rejected by the same guard that protected the previous async entry point.
    public func startShifting(configuration: AppConfiguration) {
        guard lifecycle.canStart else { return }
        guard !hasPendingWheelSizeReset else {
            log("Restore the trainer's wheel size before starting a new ride", .warning)
            return
        }
        guard configureShifting(configuration) else { return }
        // Shifting sets its own wheel size and puts it back on Stop, so it does
        // the tidying up itself. Letting both run could leave the rider in a
        // gear they did not choose.
        wheelSizeResetTask?.cancel()
        wheelSizeResetTask = nil
        lifecycle.abandonWheelSizeReset()
        // A Click is deliberately absent from this check. It is an optional
        // accessory that may be asleep, and the on-screen buttons always shift.
        guard configuration.setupComplete,
              configuration.canFinishSetup,
              kickr.selectedID?.uuidString == configuration.kickrUUID else {
            lifecycle.refuseStart("Setup is incomplete")
            return
        }
        usesClick = configuration.connectsClick
        let id = lifecycle.beginConnecting()
        closePCCommandGate()
        startTask = Task { [weak self] in
            guard let self else { return }
            await self.waitForPCCommandsToFinish()
            guard self.startMayProceed(id) else {
                self.reopenPCCommandGate()
                return
            }
            await self.runShifting(configuration: configuration, shiftingID: id)
            self.reopenPCCommandGate()
            self.startTask = nil
        }
    }

    private func runShifting(
        configuration: AppConfiguration,
        shiftingID id: UUID
    ) async {
        do {
            if shiftingMode == .zwiftCompatible {
                try await runAppShifting(configuration: configuration, shiftingID: id)
                return
            }
            let parkedGear = configuration.parkedGear
            guard let drivetrain = configuration.drivetrain,
                  AppConfiguration.isSafe(drivetrain, parkedGear: parkedGear) else {
                throw ProductBluetoothError.commandFailed(
                    "These gears are outside the trainer's safe range"
                )
            }
            let reference = Double(
                configuration.neutralCircumferenceMillimeters
            )
            // A wheel size the riding app left while shifting was off is only usable
            // if the gears still fit around it. Falling back to the reference
            // keeps Start working instead of failing for the whole launch.
            // A riding app's explicit value survives between shifting sessions.
            // Our own old fallback does not: changing Normal wheel circumference
            // in Settings must affect the next Start.
            var wheelSize = wheelSizeCameFromRidingApp
                ? (trainerWheelSizeMillimeters ?? reference)
                : reference
            if !canBuildGears(
                around: wheelSize,
                drivetrain: drivetrain,
                parkedGear: parkedGear
            ) {
                log(
                    "Your riding app left a \(Int(wheelSize.rounded())) mm wheel "
                        + "size. Gears built around it would reach outside the "
                        + "range proven safe on this trainer, so shifting starts "
                        + "from \(Int(reference.rounded())) mm instead.",
                    .warning
                )
                wheelSize = reference
                wheelSizeCameFromRidingApp = false
            }
            trainerWheelSizeMillimeters = wheelSize
            gearEngine = try ConfirmedGearEngine(
                drivetrain: drivetrain,
                wheelSizeMillimeters: wheelSize,
                parkedGear: parkedGear
            )
            gearSequence = drivetrain.gears
            updateDisplayedGear()

            kickr.resumeSavedConnection()
            if usesClick { click.resumeSavedConnection() }
            // The connecting screen is exactly when a rider is pedalling to
            // wake the trainer and watching for it to appear. Letting the phone
            // sleep here hides the one thing they are waiting for. Every exit
            // path below hands control of this back.
            screen.keepAwake = true
            try await waitUntilReady(kickr, named: "KICKR", shiftingID: id)
            guard startMayProceed(id) else { throw CancellationError() }
            let response = try await kickr.execute(.requestControl)
            guard startMayProceed(id) else { throw CancellationError() }
            guard response.result == .success else {
                throw ProductBluetoothError.commandFailed(
                    "KICKR denied FTMS control"
                )
            }
            guard let initialCommand = gearEngine?.confirmedSetting.command else {
                throw ProductBluetoothError.commandFailed(
                    "Initial virtual gear is unavailable"
                )
            }
            guard startMayProceed(id) else { throw CancellationError() }
            setInterruptedShiftingRecord(
                wheelSize,
                trainerID: kickr.selectedID
            )
            let initialResponse = try await kickr.executeWahoo(initialCommand)
            guard startMayProceed(id) else { throw CancellationError() }
            guard initialResponse.confirmsSuccess(for: initialCommand) else {
                throw ProductBluetoothError.commandFailed(
                    "KICKR did not confirm the initial virtual gear"
                )
            }
            hasAppliedVirtualGear = true
            guard startMayProceed(id) else { throw CancellationError() }
            makeTrainerProxyAvailable()
            try await waitUntilPeripheralReady(shiftingID: id)
            lifecycle.markActive()
            log("Virtual shifting started")
        } catch {
            guard lifecycle.owns(id), !lifecycle.isStopping else { return }
            await abortStart(error)
        }
    }

    private func runAppShifting(
        configuration: AppConfiguration, shiftingID id: UUID
    ) async throws {
        guard let parked = configuration.parkedGear,
              configuration.hasSafeCircumference else {
            throw ProductBluetoothError.commandFailed("Confirm a workable parked gear")
        }
        appParkedRatio = parked.ratio
        appShiftingSession = true
        let reference = Double(configuration.neutralCircumferenceMillimeters)
        var neutral = trainerWheelSizeMillimeters ?? reference
        if !TrainerSafety.supportedRidingAppCircumferenceMillimeters.contains(neutral) {
            log(
                "Your riding app left a \(Int(neutral.rounded())) mm wheel size, "
                    + "outside the supported range, so shifting starts from "
                    + "\(Int(reference.rounded())) mm instead.",
                .warning
            )
            neutral = reference
            wheelSizeCameFromRidingApp = false
        }
        trainerWheelSizeMillimeters = neutral
        kickr.resumeSavedConnection()
        screen.keepAwake = true
        try await waitUntilReady(kickr, named: "KICKR", shiftingID: id)
        let response = try await kickr.execute(.requestControl)
        guard startMayProceed(id), response.result == .success else {
            throw ProductBluetoothError.commandFailed("KICKR denied FTMS control")
        }
        // Persist the reset target before writing: a force-quit can happen while
        // the trainer is applying a command, before its response reaches us.
        setInterruptedShiftingRecord(neutral, trainerID: kickr.selectedID)
        if let ratio = requestedAppRatio {
            try await applyAppRatio(ratio, shiftingID: id)
        } else {
            let command = try WahooKickrCommand.setWheelCircumference(millimeters: neutral)
            let result = try await kickr.executeWahoo(command)
            guard startMayProceed(id), result.confirmsSuccess(for: command) else {
                throw ProductBluetoothError.commandFailed("KICKR did not confirm the normal wheel size")
            }
            unrestoredAppRatio = nil
        }
        guard startMayProceed(id) else { throw CancellationError() }
        makeTrainerProxyAvailable()
        try await waitUntilPeripheralReady(shiftingID: id)
        lifecycle.markActive()
        if let confirmedAppRatio {
            peripheral.sendZwiftResponse(.ratio(UInt32((confirmedAppRatio * 10_000).rounded())))
        }
        log("Shift in Zwift started; gears are controlled by the riding app")
    }

    private func applyAppRatio(_ ratio: Double, shiftingID id: UUID) async throws {
        guard startMayProceed(id), let neutral = trainerWheelSizeMillimeters,
              let parked = appParkedRatio else {
            throw ProductBluetoothError.commandFailed("App-controlled shifting is not ready")
        }
        let setting = try AppRatioSetting(
            ratio: ratio, neutralMillimeters: neutral, parkedRatio: parked
        )
        if setting.wasClamped {
            log(
                "Riding app ratio \(ratio) limited to \(setting.appliedRatio) by the trainer's safe range",
                .warning
            )
        }
        // Riding apps repeat the current gear about once a second. Writing it
        // again would only make hills and real shifts wait their turn.
        if trainerHoldsAppRatio, appRatioSetting?.command == setting.command {
            appRatioSetting = setting
            pendingAppRatio = nil
            return
        }
        setInterruptedShiftingRecord(neutral, trainerID: kickr.selectedID)
        trainerHoldsAppRatio = false
        let result = try await kickr.executeWahoo(setting.command)
        guard startMayProceed(id), result.confirmsSuccess(for: setting.command) else {
            throw ProductBluetoothError.commandFailed("KICKR did not confirm the riding app's ratio")
        }
        recordConfirmed(setting)
        log("KICKR confirmed app ratio \(setting.appliedRatio)")
    }

    private func recordConfirmed(_ setting: AppRatioSetting) {
        appRatioSetting = setting
        trainerHoldsAppRatio = kickr.isReady
        pendingAppRatio = nil
        hasAppliedVirtualGear = true
        confirmedAppRatio = setting.appliedRatio
        unrestoredAppRatio = nil
    }

    /// Ends Virtual Gears' gear session without ending the riding app's session.
    ///
    /// The virtual gear is removed before the active gear session is cleared.
    /// Virtual Gears does not send Stop for the riding app, reject its commands,
    /// or remove the service it is connected to.
    public func stopShifting() async {
        await stopShifting(disconnectWhenFinished: false)
    }

    /// Ends any gear session and drops equipment Virtual Gears owns. The riding
    /// app's link is deliberately left alone; ending that app's session is the
    /// riding app's job.
    public func shutdown() async {
        proxyWanted = false
        await stopShifting(disconnectWhenFinished: true)
        peripheral.stopAcceptingCommands()
        peripheral.stopAdvertising()
        screen.keepAwake = false
    }

    private func stopShifting(disconnectWhenFinished: Bool) async {
        closePCCommandGate()
        defer { reopenPCCommandGate() }
        await waitForPCCommandsToFinish()
        if disconnectWhenFinished, lifecycle.isStopping {
            await waitForCurrentStopToFinish()
            disconnectOwnedEquipment()
            return
        }
        guard let id = lifecycle.beginStopping() else {
            if disconnectWhenFinished { disconnectOwnedEquipment() }
            return
        }
        defer { signalStopFinished() }
        shiftTask?.cancel()
        recoveryTask?.cancel()
        // Shifting that is still connecting has its own trainer writes to make.
        // Letting them run alongside the reset below is how a trainer ends up
        // left on a gear's wheel size with the recovery record already deleted,
        // so the stop waits for the start to notice it has been called off.
        startTask?.cancel()
        await startTask?.value
        // The start may have been failing rather than connecting, in which case
        // it has already put the trainer back, said so honestly, and torn the
        // session down while this waited. Carrying on would walk the whole stop
        // through shifting that no longer exists and end by telling the rider the
        // wheel size could not be reset when it just was - on the one message
        // in this app that has to be believable.
        guard lifecycle.owns(id) else { return }
        var failures: [String] = []

        if !kickr.isReady {
            do {
                try await waitUntilKickrReadyForStop(shiftingID: id)
            } catch {
                failures.append(error.localizedDescription)
            }
        }

        if kickr.isReady, !kickr.hasFTMSControl {
            do {
                let response = try await kickr.execute(.requestControl)
                guard response.result == .success else {
                    throw ProductBluetoothError.commandFailed(
                        "KICKR denied control during safe stop"
                    )
                }
            } catch {
                failures.append(
                    "Trainer control could not be recovered: \(error.localizedDescription)"
                )
            }
        }

        // Ending Virtual Gears is not ending the PC app's ride. Remove the
        // virtual gear by returning to the latest wheel size the riding app asked
        // for. If it never supplied one, use the 2070 mm reference.
        if let neutral = wheelSizeGearsAreBuiltAround, kickr.isReady {
            do {
                let command = try WahooKickrCommand.setWheelCircumference(
                    millimeters: neutral
                )
                let response = try await kickr.executeWahoo(command)
                guard response.confirmsSuccess(for: command) else {
                    throw ProductBluetoothError.commandFailed(
                        "KICKR did not confirm the wheel-size reset"
                    )
                }
                clearInterruptedShiftingRecord()
            } catch {
                failures.append(
                    "Wheel size reset failed: \(error.localizedDescription)"
                )
            }
        } else if hasAppliedVirtualGear {
            failures.append("Trainer wheel size could not be reset")
        }

        if disconnectWhenFinished { disconnectOwnedEquipment() }
        screen.keepAwake = proxyWanted
        clearShiftingData()
        if shiftingMode == .zwiftCompatible, failures.isEmpty, let appParkedRatio {
            peripheral.sendZwiftResponse(.ratio(UInt32((appParkedRatio * 10_000).rounded())))
        }
        // The record is only removed once the trainer confirms the original
        // wheel size is back, so its presence is the honest answer to whether
        // the trainer still needs putting right.
        let stillSet = defaults
            .object(forKey: interruptedShiftingKey) != nil
        failures.forEach { log($0, .error) }
        lifecycle.finishStop(
            failures: failures,
            trainerNeedsWheelSizeReset: stillSet
        )
        if failures.isEmpty { log("Virtual shifting stopped") }
    }

    private func disconnectOwnedEquipment() {
        trainerWheelSizeMillimeters = nil
        wheelSizeCameFromRidingApp = false
        click.disconnect()
        kickr.disconnect(resettingCircumferenceMillimeters: nil)
    }

    private func waitForPCCommandGate() async {
        while pcCommandGateDepth > 0 {
            await withCheckedContinuation { pcCommandGateWaiters.append($0) }
        }
    }

    private func closePCCommandGate() {
        pcCommandGateDepth += 1
    }

    private func waitForPCCommandsToFinish() async {
        guard pcCommandsInFlight > 0 else { return }
        await withCheckedContinuation { pcCommandIdleWaiters.append($0) }
    }

    private func finishPCCommand() {
        pcCommandsInFlight -= 1
        guard pcCommandsInFlight == 0 else { return }
        let waiters = pcCommandIdleWaiters
        pcCommandIdleWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }

    private func reopenPCCommandGate() {
        pcCommandGateDepth -= 1
        guard pcCommandGateDepth == 0 else { return }
        let waiters = pcCommandGateWaiters
        pcCommandGateWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }

    private func waitForCurrentStopToFinish() async {
        guard lifecycle.isStopping else { return }
        await withCheckedContinuation { stopCompletionWaiters.append($0) }
    }

    private func signalStopFinished() {
        let waiters = stopCompletionWaiters
        stopCompletionWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }

    private func clearInterruptedShiftingRecord() {
        defaults.removeObject(forKey: interruptedShiftingKey)
        defaults.removeObject(forKey: interruptedTrainerIDKey)
        hasPendingWheelSizeReset = false
        unrestoredAppRatio = nil
    }

    private func setInterruptedShiftingRecord(
        _ millimeters: Double,
        trainerID: UUID?
    ) {
        defaults.set(millimeters, forKey: interruptedShiftingKey)
        if let trainerID {
            defaults.set(trainerID.uuidString, forKey: interruptedTrainerIDKey)
        } else {
            defaults.removeObject(forKey: interruptedTrainerIDKey)
        }
        hasPendingWheelSizeReset = true
    }

    private func clearShiftingData() {
        gearEngine = nil
        appRatioSetting = nil
        trainerHoldsAppRatio = false
        pendingAppRatio = nil
        triedAppRatio = nil
        appShiftingSession = false
        if defaults.object(forKey: interruptedShiftingKey) != nil,
           let confirmedAppRatio {
            unrestoredAppRatio = confirmedAppRatio
        }
        confirmedAppRatio = nil
        heldDirection = nil
        displayedGear = nil
        confirmedGearIndex = nil
        requestedGearIndex = nil
        gearSequence = []
        feedback.clear()
        hasAppliedVirtualGear = false
    }

    public func shift(_ direction: ShiftDirection) {
        handleShiftRequest(.single(direction))
    }

    /// An on-screen button has been held. The sweep runs until `endHold`, paced
    /// by the trainer, exactly as a held Click button does.
    public func beginHold(_ direction: ShiftDirection) {
        handleShiftRequest(.holdBegan(direction))
    }

    public func endHold() {
        handleShiftRequest(.holdEnded)
    }

    /// Applies a new set of gears without ending shifting.
    ///
    /// This used to stop shifting and start it again, which tears the fitness
    /// machine service out from under the riding app and disconnects it. The
    /// rider had to go back to their PC and reconnect, mid-ride, because they
    /// changed a gear. The gears are rebuilt in place instead, exactly as they
    /// are when a riding app sets its own wheel size, so the riding app never
    /// notices anything happened.
    ///
    /// Returns whether the new gears are the ones now in use, so the rider's
    /// settings can be put back if they are not. Settings quietly claiming
    /// gears shifting is not using is its own kind of wrong answer.
    @discardableResult
    public func changeDrivetrain(_ configuration: AppConfiguration) async -> Bool {
        guard shiftingMode == .independent, lifecycle.isShifting, let id = lifecycle.shiftingID,
              let drivetrain = configuration.drivetrain,
              AppConfiguration.isSafe(
                  drivetrain,
                  parkedGear: configuration.parkedGear
              ) else { return false }
        // Nothing may suspend between the wait and the claim below. Two
        // rebuilds would otherwise both see the flag clear and interleave.
        guard await waitForGearsToSettle(id) else {
            log("Gears did not settle in time; keeping the gears in use", .warning)
            return false
        }
        wheelSizeUpdateInProgress = true
        defer { wheelSizeUpdateInProgress = false }
        heldDirection = nil
        guard let wheelSize = wheelSizeGearsAreBuiltAround else {
            log("New gears were not applied: shifting had already stopped", .warning)
            return false
        }
        do {
            let rebuilt = try ConfirmedGearEngine(
                drivetrain: drivetrain,
                wheelSizeMillimeters: wheelSize,
                parkedGear: configuration.parkedGear
            )
            let command = rebuilt.confirmedSetting.command
            // Shifting can be stopped while the trainer is answering. Writing
            // a gear's wheel size after the stop has put the trainer back is
            // exactly what leaves it carrying one, with nothing recorded to put
            // it right at the next launch.
            guard stillShifting(id) else { return false }
            let response = try await kickr.executeWahoo(command)
            guard stillShifting(id) else {
                log("New gears were dropped: shifting stopped first", .warning)
                return false
            }
            guard response.confirmsSuccess(for: command) else {
                throw ProductBluetoothError.commandFailed(
                    "KICKR did not confirm the new gears"
                )
            }
            gearEngine = rebuilt
            gearSequence = drivetrain.gears
            feedback.clear()
            updateDisplayedGear()
            log("Applied new gears without interrupting the ride")
            return true
        } catch {
            // Shifting carries on with the gears it already had. Ending it
            // would cost the rider their session over a settings change.
            log(
                "Could not apply the new gears: \(error.localizedDescription)",
                .error
            )
            return false
        }
    }

    /// Whether shifting this work belongs to is still the one running. Every
    /// step that suspends has to ask again afterwards: a stop can be claimed
    /// while the trainer is mid-answer, and it owns putting the trainer back.
    /// Whether a full gear ladder still encodes inside the trainer's range
    /// around this wheel size. A riding app is free to set any size it likes.
    /// This is not a limit of the gears or the trainer — either could be built
    /// around far more — but of what has been proven safe, so a size that would
    /// push a gear outside that must not carry into shifting.
    private func canBuildGears(
        around millimeters: Double,
        drivetrain: Drivetrain,
        parkedGear: ParkedGear?
    ) -> Bool {
        (try? ConfirmedGearEngine(
            drivetrain: drivetrain,
            wheelSizeMillimeters: millimeters,
            parkedGear: parkedGear
        )) != nil
    }

    private func stillShifting(_ id: UUID) -> Bool {
        lifecycle.owns(id) && lifecycle.isShifting && !lifecycle.isStopping
    }

    /// Waits for shifting to finish and for any other gear rebuild to let go.
    /// Bounded, because a wait that cannot end would leave a riding app's
    /// command unanswered for the rest of shifting.
    private func waitForGearsToSettle(_ id: UUID) async -> Bool {
        for _ in 0..<250 {
            guard stillShifting(id) else { return false }
            if shiftTask == nil, !wheelSizeUpdateInProgress { return true }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return false
    }

    /// Whether shifting that is still getting going may carry on. A claimed stop
    /// always wins: the alternative is two different wheel sizes racing to the
    /// trainer, with whichever lands last deciding what it is left on.
    private func startMayProceed(_ id: UUID) -> Bool {
        lifecycle.owns(id) && !lifecycle.isStopping && !Task.isCancelled
    }

    private func waitUntilReady(
        _ service: any ConnectableLink,
        named name: String,
        shiftingID: UUID
    ) async throws {
        for _ in 0..<300 {
            guard startMayProceed(shiftingID) else { throw CancellationError() }
            if service.isReady { return }
            if case let .failed(message) = service.state {
                throw ProductBluetoothError.unavailable("\(name): \(message)")
            }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        throw ProductBluetoothError.unavailable("\(name) did not become ready")
    }

    private func waitUntilPeripheralReady(shiftingID: UUID) async throws {
        for _ in 0..<100 {
            guard startMayProceed(shiftingID) else { throw CancellationError() }
            if peripheral.isAdvertising { return }
            if case let .failed(message) = peripheral.latestEvent {
                throw ProductBluetoothError.unavailable("Riding app link: \(message)")
            }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        throw ProductBluetoothError.unavailable(
            "The riding app link did not start advertising"
        )
    }

    private func waitUntilKickrReadyForStop(shiftingID: UUID) async throws {
        for _ in 0..<100 {
            guard lifecycle.owns(shiftingID) else { throw CancellationError() }
            if kickr.isReady { return }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        throw ProductBluetoothError.unavailable(
            "KICKR did not reconnect in time for safe stop"
        )
    }

    private func handle(
        _ request: FitnessMachineControlPointRequest,
        from source: RidingAppCommandSource
    ) async -> FTMSPeripheralCommandResult {
        logRidingAppCommand(request)
        await waitForPCCommandGate()
        guard peripheral.isControlSubscriber(source) else {
            return .init(result: .controlNotPermitted, status: nil)
        }
        pcCommandsInFlight += 1
        defer { finishPCCommand() }
        return await handleCommand(request)
    }

    private func handleCommand(
        _ request: FitnessMachineControlPointRequest
    ) async -> FTMSPeripheralCommandResult {
        guard kickr.isReady else {
            return .init(result: .operationFailed, status: nil)
        }
        guard VirtualTrainerFTMSProfile.supports(request) else {
            log("Rejected unsupported ERG target-power command", .warning)
            return .init(result: .opcodeNotSupported, status: nil)
        }
        do {
            if shiftingMode == .zwiftCompatible, lifecycle.isShifting,
               case let .setWheelCircumference(tenths) = request {
                return try await setAppWheelSize(millimeters: Double(tenths) / 10)
            }
            // Between Virtual Gears runs this remains a transparent trainer
            // proxy. Stopping the gear UI must not pause, stop, or otherwise
            // take ownership of the PC riding app's session.
            guard lifecycle.isShifting else {
                if case let .setWheelCircumference(tenths) = request {
                    let millimeters = Double(tenths) / 10
                    guard TrainerSafety
                        .supportedRidingAppCircumferenceMillimeters
                        .contains(millimeters) else {
                        log(
                            "Rejected app wheel size outside the supported range",
                            .warning
                        )
                        return .init(result: .invalidParameter, status: nil)
                    }
                    let command = try WahooKickrCommand.setWheelCircumference(
                        millimeters: millimeters
                    )
                    let response = try await kickr.executeWahoo(command)
                    guard response.confirmsSuccess(for: command) else {
                        return .init(result: .operationFailed, status: nil)
                    }
                    trainerWheelSizeMillimeters = millimeters
                    wheelSizeCameFromRidingApp = true
                    return .success(status: .wheelCircumferenceChanged(
                        tenthsOfMillimeter: tenths
                    ))
                }
                let response = try await kickr.execute(request)
                guard response.requestOpcode == request.opcode,
                      response.result == .success else {
                    return .init(result: response.result, status: nil)
                }
                return .success(status: status(for: request))
            }
            if case let .setWheelCircumference(tenths) = request {
                return try await setWheelSize(
                    millimeters: Double(tenths) / 10
                )
            }

            let response = try await kickr.execute(request)
            guard response.requestOpcode == request.opcode,
                  response.result == .success else {
                return .init(result: response.result, status: nil)
            }
            return .success(status: status(for: request))
        } catch {
            log(
                "Riding app command 0x\(String(format: "%02X", request.opcode)) "
                    + "failed: \(error.localizedDescription)",
                .error
            )
            return .init(result: .operationFailed, status: nil)
        }
    }

    private func setAppWheelSize(millimeters: Double) async throws -> FTMSPeripheralCommandResult {
        guard TrainerSafety.supportedRidingAppCircumferenceMillimeters.contains(millimeters),
            let id = lifecycle.shiftingID, let parked = appParkedRatio
        else {
            log("Rejected app wheel size outside the supported range", .warning)
            return .init(result: .invalidParameter, status: nil)
        }
        let setting = try appRatioSetting.map {
            try AppRatioSetting(
                ratio: $0.requestedRatio, neutralMillimeters: millimeters, parkedRatio: parked
            )
        }
        let command =
            try setting?.command
            ?? WahooKickrCommand.setWheelCircumference(millimeters: millimeters)
        // Until the write is confirmed, recovery must use the previous baseline.
        trainerHoldsAppRatio = false
        let result = try await kickr.executeWahoo(command)
        guard stillShifting(id), result.confirmsSuccess(for: command) else {
            throw ProductBluetoothError.commandFailed("KICKR did not confirm rescaled app ratio")
        }
        trainerWheelSizeMillimeters = millimeters
        wheelSizeCameFromRidingApp = true
        setInterruptedShiftingRecord(millimeters, trainerID: kickr.selectedID)
        appRatioSetting = setting
        trainerHoldsAppRatio = setting != nil && kickr.isReady
        confirmedAppRatio = setting?.appliedRatio
        if let setting {
            if setting.wasClamped { log("App ratio limited after wheel-size change", .warning) }
            peripheral.sendZwiftResponse(.ratio(setting.encodedRatio))
        }
        return .success(
            status: .wheelCircumferenceChanged(
                tenthsOfMillimeter: UInt16((millimeters * 10).rounded())
            ))
    }

    private func handleZwift(
        _ request: ZwiftTrainerRequest, from source: RidingAppCommandSource
    ) async -> [ZwiftTrainerResponse] {
        await waitForPCCommandGate()
        guard shiftingMode == .zwiftCompatible, peripheral.isZwiftSubscriber(source) else {
            log("Rejected a Zwift command from an expired subscription", .warning)
            return []
        }
        pcCommandsInFlight += 1
        defer { finishPCCommand() }
        do {
            switch request {
            case .rideOn:
                log("Riding app completed the Zwift RideOn handshake")
                return [.rideOn]
            case .deviceInformation: return [.information()]
            case let .query(id):
                if id == 0 { return [.information()] }
                guard id == 520 else {
                    log("Unsupported Zwift information query \(id)", .warning)
                    return []
                }
                guard let ratio = confirmedAppRatio ?? unrestoredAppRatio ?? appParkedRatio else {
                    log("Cannot report a ratio until the parked gear is confirmed", .warning)
                    return []
                }
                return [.ratio(UInt32((ratio * 10_000).rounded()))]
            case let .command(command):
                guard kickr.isReady else {
                    throw ProductBluetoothError.unavailable("KICKR is not connected")
                }
                if !kickr.hasFTMSControl {
                    try await executeZwiftFTMS(.requestControl)
                }
                if let simulation = command.simulation {
                    let merged = appSimulation.merging(simulation)
                    try await executeZwiftFTMS(
                        .setIndoorBikeSimulationParameters(merged.ftmsParameters()))
                    appSimulation = merged
                }
                if command.powerTarget != nil {
                    log("Ignored ERG target power; Virtual Gears does not support ERG", .warning)
                    guard command.simulation != nil || command.ratioX10000 != nil else {
                        throw ZwiftTrainerCodecError.invalidParameter("ERG is not supported")
                    }
                }
                if let encoded = command.ratioX10000 {
                    guard encoded > 0 else {
                        throw ZwiftTrainerCodecError.invalidParameter("Gear ratio must be positive")
                    }
                    let ratio = Double(encoded) / 10_000
                    if lifecycle.isShifting, let id = lifecycle.shiftingID {
                        try await applyAppRatio(ratio, shiftingID: id)
                        triedAppRatio = nil
                        requestedAppRatio = ratio
                        guard let setting = appRatioSetting else {
                            throw ProductBluetoothError.commandFailed("No confirmed app ratio")
                        }
                        return [.ratio(setting.encodedRatio)]
                    }
                    guard lifecycle.shiftingID == nil else {
                        throw ProductBluetoothError.unavailable(
                            "Shifting is reconnecting or stopping")
                    }
                    requestedAppRatio = ratio
                    log("App ratio \(ratio) is waiting for Start Shifting")
                    // Do not echo an unapplied ratio as though the KICKR accepted it.
                    if let reported = unrestoredAppRatio ?? appParkedRatio {
                        return [.ratio(UInt32((reported * 10_000).rounded()))]
                    }
                }
                return []
            }
        } catch {
            if case let .command(command) = request,
               let encoded = command.ratioX10000, encoded > 0,
               appShiftingSession, lifecycle.shiftingID != nil {
                let ratio = Double(encoded) / 10_000
                if ratio != triedAppRatio {
                    pendingAppRatio = ratio
                    triedAppRatio = nil
                }
            }
            log("Zwift trainer command failed: \(error.localizedDescription)", .error)
            return []
        }
    }

    private func executeZwiftFTMS(_ request: FitnessMachineControlPointRequest) async throws {
        let result = await handleCommand(request)
        guard result.result == .success else {
            throw ProductBluetoothError.commandFailed(
                "KICKR rejected Zwift command 0x\(String(format: "%02X", request.opcode)): \(result.result)"
            )
        }
    }

    /// Wheel circumference is part of the standard interface available to every
    /// riding app. Whenever one sets it, that is the size the app believes the
    /// trainer is running, so Virtual Gears takes it as the new starting point
    /// and rebuilds every gear around it rather than quietly overruling it.
    ///
    /// It is honoured only as far as it is safe: if the gears would no longer
    /// fit inside what the trainer was proven to accept, the request is refused
    /// and shifting carries on at the wheel size it already had.
    private func setWheelSize(
        millimeters: Double
    ) async throws -> FTMSPeripheralCommandResult {
        guard let id = lifecycle.shiftingID else {
            return .init(result: .operationFailed, status: nil)
        }
        // Waits for shifting to finish, and for the rider's own gear change to
        // let go if they happen to be choosing new gears at this moment.
        // Nothing may suspend between the wait and the claim below.
        guard await waitForGearsToSettle(id) else {
            return .init(result: .operationFailed, status: nil)
        }
        wheelSizeUpdateInProgress = true
        defer { wheelSizeUpdateInProgress = false }
        guard let engine = gearEngine else {
            throw ProductBluetoothError.commandFailed(
                "Gear engine is unavailable"
            )
        }
        let rebased: ConfirmedGearEngine
        do {
            rebased = try engine.rebased(
                wheelSizeMillimeters: millimeters
            )
        } catch let error as VirtualGearError {
            let window = TrainerSafety
                .supportedRidingAppCircumferenceMillimeters
            let lowest = Int(window.lowerBound)
            let highest = Int(window.upperBound)
            let asked = Int(millimeters.rounded())
            let kept = Int((wheelSizeGearsAreBuiltAround ?? 0).rounded())
            log(
                "Riding app asked for a \(asked) mm wheel, which is outside "
                    + "the \(lowest)-\(highest) mm Virtual Gears supports "
                    + "(\(error)). Keeping \(kept) mm.",
                .warning
            )
            return .init(result: .invalidParameter, status: nil)
        }
        let effectiveCommand = rebased.confirmedSetting.command
        // Stopping only turns away commands still queued; this one is already
        // in the handler. Without these checks a wheel size can reach the
        // trainer after the stop has put it back.
        guard stillShifting(id) else {
            return .init(result: .operationFailed, status: nil)
        }
        let effectiveResponse = try await kickr.executeWahoo(effectiveCommand)
        guard stillShifting(id) else {
            return .init(result: .operationFailed, status: nil)
        }
        guard effectiveResponse.confirmsSuccess(for: effectiveCommand) else {
            throw ProductBluetoothError.commandFailed(
                "KICKR did not confirm rescaled gear"
            )
        }
        trainerWheelSizeMillimeters = millimeters
        wheelSizeCameFromRidingApp = true
        // The reset target just moved. Without this the record left for a
        // force-quit still names shifting's starting size, so recovery would
        // put the trainer somewhere a normal Stop never would.
        setInterruptedShiftingRecord(millimeters, trainerID: kickr.selectedID)
        gearEngine = rebased
        updateDisplayedGear()
        return .success(status: .wheelCircumferenceChanged(
            tenthsOfMillimeter: UInt16((millimeters * 10).rounded())
        ))
    }

    private func handleKickrEvent(_ event: KickrEvent) {
        if case let .rawBikeData(data) = event {
            peripheral.relayIndoorBikeData(data)
            return
        }
        guard lifecycle.shiftingID != nil else { return }
        if event == .status(.controlPermissionLost) {
            beginRecovery()
        }
    }

    private func handleKickrState(_ connectionState: ProductConnectionState) {
        if connectionState == .ready {
            if hasPendingWheelSizeReset, lifecycle.isNotShifting {
                resetInterruptedWheelSizeIfNeeded()
            }
            startProxyIfSafe()
        }
        guard lifecycle.canRecover else { return }
        if connectionState != .ready {
            beginRecovery(startImmediately: false)
            return
        }
        guard lifecycle.isReconnecting, recoveryTask == nil else { return }
        let id = lifecycle.shiftingID
        recoveryTask = Task { [weak self] in
            guard let self else { return }
            do {
                let response = try await self.kickr.execute(.requestControl)
                guard !Task.isCancelled,
                      self.lifecycle.isReconnecting,
                      response.result == .success else {
                    throw ProductBluetoothError.commandFailed(
                        "Could not reacquire KICKR control"
                    )
                }
                // The riding app can ask for another gear while this one is
                // being written, so go round again until none is waiting.
                repeat {
                    let setting = self.takeAppRatioForRecovery()
                    guard let command = setting?.command ?? self.recoveryCommand else {
                        throw ProductBluetoothError.commandFailed(
                            "No virtual gear to reapply"
                        )
                    }
                    let wahoo = try await self.kickr.executeWahoo(command)
                    guard !Task.isCancelled,
                          self.lifecycle.isReconnecting,
                          wahoo.confirmsSuccess(for: command),
                          id.map(self.lifecycle.owns) == true else {
                        throw ProductBluetoothError.commandFailed(
                            "Could not reapply current virtual gear"
                        )
                    }
                    if let setting {
                        self.finishRecovery(with: setting)
                    }
                } while self.pendingAppRatio != nil
                self.lifecycle.markActive()
                self.recoveryTask = nil
            } catch {
                guard id.map(self.lifecycle.owns) == true,
                      self.lifecycle.isReconnecting else {
                    self.recoveryTask = nil
                    return
                }
                self.log("KICKR recovery failed: \(error.localizedDescription)", .error)
                self.recoveryTask = nil
                do {
                    try await Task.sleep(for: .seconds(2))
                } catch {
                    return
                }
                guard id.map(self.lifecycle.owns) == true,
                      self.lifecycle.isReconnecting,
                      self.kickr.isReady else { return }
                self.handleKickrState(.ready)
            }
        }
    }

    /// The riding app's gear to put back after an interruption: the newest one
    /// it asked for, otherwise the last one the trainer confirmed.
    ///
    /// A waiting gear is taken only once, even if the riding app keeps repeating
    /// it. If the trainer refused it, the next attempt falls back to the
    /// confirmed gear instead of failing for ever.
    private func takeAppRatioForRecovery() -> AppRatioSetting? {
        guard appShiftingSession else { return nil }
        defer { pendingAppRatio = nil }
        if let pendingAppRatio, let setting = appRatioSetting(for: pendingAppRatio) {
            triedAppRatio = pendingAppRatio
            return setting
        }
        return appRatioSetting
    }

    private func appRatioSetting(for ratio: Double) -> AppRatioSetting? {
        guard let neutral = trainerWheelSizeMillimeters, let parked = appParkedRatio else {
            return nil
        }
        return try? AppRatioSetting(
            ratio: ratio, neutralMillimeters: neutral, parkedRatio: parked
        )
    }

    private func finishRecovery(with setting: AppRatioSetting) {
        let changed = confirmedAppRatio != setting.appliedRatio
        // Keep a gear that arrived while this one was being written, unless the
        // trainer now holds it. Writing repeats would keep recovery going for
        // as long as the riding app sends them.
        let newer = pendingAppRatio
        if let newer, let repeated = appRatioSetting(for: newer),
           repeated.command == setting.command {
            recordConfirmed(repeated)
            requestedAppRatio = newer
        } else {
            recordConfirmed(setting)
            pendingAppRatio = newer
            requestedAppRatio = setting.requestedRatio
        }
        if triedAppRatio == setting.requestedRatio { triedAppRatio = nil }
        log("KICKR confirmed app ratio \(setting.appliedRatio) after reconnecting")
        if changed { peripheral.sendZwiftResponse(.ratio(setting.encodedRatio)) }
    }

    private var recoveryCommand: Data? {
        if appShiftingSession {
            guard let neutral = trainerWheelSizeMillimeters else { return nil }
            return try? WahooKickrCommand.setWheelCircumference(millimeters: neutral)
        }
        return gearEngine?.confirmedSetting.command
    }

    private func beginRecovery(startImmediately: Bool = true) {
        // A stop in progress is already putting the trainer back, and a KICKR
        // commonly drops the control grant while it stops. Recovering here
        // would re-apply the gear's wheel size behind the stop's back and
        // leave the trainer holding it. Only live shifting is worth recovering.
        guard lifecycle.canRecover else { return }
        lifecycle.markReconnecting()
        trainerHoldsAppRatio = false
        // The riding app's control claim is a relationship with Virtual Gears,
        // not with the trainer, so a trainer that blips must not revoke it.
        // Telling the app it has lost control forces it to ask again, and that
        // request is answered from `handleCommand`, which refuses everything
        // while the trainer is away. A riding app that runs out of retries in
        // that window never gets control back for the rest of shifting, with
        // every link still looking healthy. Commands during the blip already
        // fail honestly on their own.
        shiftTask?.cancel()
        // A sweep cannot outlive the connection it was riding on.
        heldDirection = nil
        gearEngine?.cancelPendingChanges()
        feedback.clear()
        updateDisplayedGear()
        if startImmediately, kickr.isReady {
            handleKickrState(.ready)
        }
    }

    private func handleShiftRequest(_ request: ShiftRequest) {
        // Letting go is obeyed before anything else. Every other request can be
        // turned down, but a sweep that ignores the rider taking their finger
        // off carries on to the end of the cassette on its own.
        //
        // Nothing known reaches this line with the sweep still running: a gear
        // rebuild now claims its flag only once shifting has finished. That is
        // the reason there is no test that fails without these three lines, and
        // it is also why they stay. Clearing what stops a runaway sweep must
        // not depend on a second piece of code continuing to behave.
        if case .holdEnded = request {
            // The gear already asked for is left to finish. Cancelling it would
            // leave the trainer on a wheel size the rider was never shown.
            heldDirection = nil
            return
        }
        guard shiftingMode == .independent, lifecycle.isShifting, !wheelSizeUpdateInProgress else { return }
        let direction: ShiftDirection
        let feedback: ShiftFeedbackKind
        switch request {
        case let .single(value):
            direction = value
            feedback = .single
        case let .holdBegan(value):
            heldDirection = value
            direction = value
            feedback = .multiple
        case .holdEnded:
            return
        }
        guard var engine = gearEngine else { return }
        let oldRequested = engine.requestedIndex
        let oldConfirmed = engine.confirmedIndex
        let change = engine.requestShift(by: direction == .harder ? 1 : -1)
        gearEngine = engine
        if engine.requestedIndex == oldRequested {
            log("Ignored shift at drivetrain boundary")
            heldDirection = nil
            return
        }
        updateDisplayedGear()
        self.feedback.record(feedback)
        if let change {
            guard shiftTask == nil else { return }
            startShift(change)
        } else if engine.confirmedIndex != oldConfirmed {
            updateDisplayedGear()
            confirmShift(from: oldConfirmed, to: engine.confirmedIndex)
        }
    }

    private func startShift(_ initial: PendingGearChange) {
        shiftTask = Task { [weak self] in
            guard let self else { return }
            var change: PendingGearChange? = initial
            while let current = change, !Task.isCancelled {
                do {
                    let response = try await self.kickr.executeWahoo(current.command)
                    // A lost connection cancels this task and clears the gear
                    // engine's pending change while this line is suspended.
                    // Carrying on would put that change straight back into an
                    // engine no task is driving any more, and every later shift
                    // would then be refused for the rest of shifting.
                    guard !Task.isCancelled else { break }
                    guard response.confirmsSuccess(for: current.command),
                          var engine = self.gearEngine else {
                        throw ProductBluetoothError.commandFailed(
                            "KICKR did not confirm virtual shift"
                        )
                    }
                    let oldIndex = engine.confirmedIndex
                    change = engine.acknowledge(response)
                    self.gearEngine = engine
                    self.updateDisplayedGear()
                    self.confirmShift(from: oldIndex, to: engine.confirmedIndex)
                    // A held button asks for its next gear here rather than on a
                    // timer, so the sweep runs at whatever pace the trainer can
                    // actually manage and never asks for a gear it has not
                    // finished the last one of.
                    if change == nil, let held = self.heldDirection,
                       var sweeping = self.gearEngine {
                        change = sweeping.requestShift(
                            by: held == .harder ? 1 : -1
                        )
                        self.gearEngine = sweeping
                        if change != nil {
                            self.feedback.record(.multiple)
                            self.updateDisplayedGear()
                        } else {
                            self.heldDirection = nil
                        }
                    }
                } catch {
                    self.heldDirection = nil
                    self.gearEngine?.cancelPendingChanges()
                    self.feedback.clear()
                    self.updateDisplayedGear()
                    self.log("Virtual shift failed: \(error.localizedDescription)", .error)
                    break
                }
            }
            self.shiftTask = nil
        }
    }

    private func status(
        for request: FitnessMachineControlPointRequest
    ) -> FitnessMachineStatus? {
        switch request {
        case .requestControl: nil
        case .reset: .reset
        case let .setTargetResistanceLevel(value):
            .targetResistanceLevelChanged(tenths: value)
        case .setTargetPower: nil
        case .startOrResume: .startedOrResumed
        case let .stopOrPause(value): .stoppedOrPaused(value)
        case let .setIndoorBikeSimulationParameters(value):
            .indoorBikeSimulationParametersChanged(value)
        case let .setWheelCircumference(value):
            .wheelCircumferenceChanged(tenthsOfMillimeter: value)
        }
    }

    private func updateDisplayedGear() {
        displayedGear = gearEngine?.confirmedGear
        confirmedGearIndex = gearEngine?.confirmedIndex
        requestedGearIndex = gearEngine?.requestedIndex
    }

    private func confirmShift(from oldIndex: Int, to newIndex: Int) {
        feedback.confirm(from: oldIndex, to: newIndex)
        shiftConfirmation &+= 1
    }

    private func abortStart(_ error: Error) async {
        // The first gear's wheel size may already be on the trainer, and the
        // trainer works out speed and distance from it. Leaving it there would
        // quietly distort the PC ride that continues through the proxy, so it
        // goes back while the trainer connection is still available.
        var wheelSizeReset = true
        if let neutral = wheelSizeGearsAreBuiltAround, kickr.isReady {
            do {
                let command = try WahooKickrCommand.setWheelCircumference(
                    millimeters: neutral
                )
                let response = try await kickr.executeWahoo(command)
                guard response.confirmsSuccess(for: command) else {
                    throw ProductBluetoothError.commandFailed(
                        "KICKR did not confirm the wheel-size reset"
                    )
                }
                clearInterruptedShiftingRecord()
            } catch {
                wheelSizeReset = false
                log(
                    "Could not put the wheel size back after a failed start: "
                        + error.localizedDescription,
                    .error
                )
            }
        } else if wheelSizeGearsAreBuiltAround != nil {
            wheelSizeReset = false
        }
        screen.keepAwake = proxyWanted
        clearShiftingData()
        lifecycle.failStart(
            error.localizedDescription,
            trainerNeedsWheelSizeReset: !wheelSizeReset
        )
        startProxyIfSafe()
        log("Virtual shifting could not start: \(error.localizedDescription)", .error)
    }

    private func log(
        _ message: String,
        _ level: ProductLogLevel = .info
    ) {
        ProductLogger.record(message, source: "Proxy", level: level)
    }

    /// Every command a riding app sends, written down as it arrives.

    ///
    /// The app's design assumes a riding app may change the wheel size at any
    /// moment, including mid-ride, and a good deal of machinery exists to cope
    /// with that. Nobody has ever checked whether it happens. This is the one
    /// place every riding-app command passes through, so recording them here
    /// turns that assumption into something a single ride can settle.
    ///
    /// Simulation parameters arrive several times a second on a hilly course
    /// and would bury everything else, so they are counted rather than listed.
    private func logRidingAppCommand(
        _ request: FitnessMachineControlPointRequest
    ) {
        if case .setIndoorBikeSimulationParameters = request {
            terrainUpdateCount &+= 1
            return
        }
        let opcode = "0x" + String(format: "%02X", request.opcode)
        switch request {
        case let .setWheelCircumference(tenths):
            log(
                "Riding app sent \(opcode) set wheel circumference "
                    + "\(Double(tenths) / 10) mm"
                    + " (terrain updates so far: \(terrainUpdateCount))"
            )
        case .requestControl:
            log("Riding app sent \(opcode) request control")
        case .reset:
            log("Riding app sent \(opcode) reset")
        case let .setTargetResistanceLevel(value):
            log("Riding app sent \(opcode) set resistance \(value)")
        case let .setTargetPower(watts):
            log("Riding app sent \(opcode) set target power \(watts) W")
        case .startOrResume:
            log("Riding app sent \(opcode) start or resume")
        case let .stopOrPause(value):
            log("Riding app sent \(opcode) stop or pause \(value)")
        case .setIndoorBikeSimulationParameters:
            break
        }
    }
}

#if DEBUG
extension ProxyCoordinator {
    public func stageScreenshotAppRide(configuration: AppConfiguration, ratio: Double?) {
        lifecycle = ShiftingLifecycle()
        _ = lifecycle.beginConnecting()
        lifecycle.markActive()
        shiftingMode = .zwiftCompatible
        appShiftingSession = true
        appParkedRatio = configuration.parkedGear?.ratio
        requestedAppRatio = ratio
        confirmedAppRatio = ratio
        trainerWheelSizeMillimeters = Double(configuration.neutralCircumferenceMillimeters)
    }

    public func stageScreenshotRide(configuration: AppConfiguration) {
        guard let drivetrain = configuration.drivetrain,
              let engine = try? ConfirmedGearEngine(
                  drivetrain: drivetrain,
                  wheelSizeMillimeters:
                      TrainerSafety.referenceCircumferenceMillimeters,
                  parkedGear: configuration.parkedGear
              )
        else { return }

        lifecycle = ShiftingLifecycle()
        _ = lifecycle.beginConnecting()
        lifecycle.markActive()
        gearEngine = engine
        gearSequence = drivetrain.gears
        trainerWheelSizeMillimeters =
            TrainerSafety.referenceCircumferenceMillimeters
        updateDisplayedGear()
    }

    public func stageScreenshotFailure(_ message: String) {
        lifecycle.refuseStart(message)
    }

    public func stageScreenshotPendingShift() {
        _ = gearEngine?.requestShift(by: 1)
        requestedGearIndex = gearEngine?.requestedIndex
    }

    public func stageScreenshotReconnecting() {
        lifecycle.markReconnecting()
    }

    public func stageScreenshotStopping() {
        _ = lifecycle.beginStopping()
    }

    public func stageScreenshotRidingAppWheelSize() {
        wheelSizeCameFromRidingApp = true
    }
}
#endif
