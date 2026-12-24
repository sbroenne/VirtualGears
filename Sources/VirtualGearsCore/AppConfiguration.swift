import Foundation


public struct AppConfiguration: Codable, Equatable {
    public init(shiftingMode: ShiftingMode = .zwiftCompatible) {
        self.shiftingMode = shiftingMode
    }

    public static let storageKey = "VirtualGears.appConfiguration"

    /// Choose a first-launch mode only when there is no stored setup to restore.
    public static func load(from defaults: UserDefaults) -> Self {
        if let record = defaults.object(forKey: storageKey) {
            if let data = record as? Data,
               let saved = try? JSONDecoder().decode(Self.self, from: data) {
                return saved
            }
            ProductLogger.record("Could not read saved setup; keeping on-device shifting.",
                                 source: "Configuration", level: .warning)
            return Self(shiftingMode: .independent)
        }
        let hasOlderSettings = defaults.dictionaryRepresentation().keys.contains {
            $0.hasPrefix("VirtualGears.")
        }
        return hasOlderSettings ? Self(shiftingMode: .independent) : Self()
    }

    public var kickrName = ""
    public var kickrUUID = ""
    public var clickName = ""
    public var clickUUID = ""
    public var shiftingMode: ShiftingMode
    public var headwindName: String?
    public var headwindUUID: String?
    public var chainringID = DrivetrainCatalog.defaultChainringID
    public var cassetteID = DrivetrainCatalog.defaultCassetteID
    /// A made-up ladder of evenly spaced ratios rather than a copy of a real
    /// groupset. It is the starting point because it needs no knowledge of the
    /// bike.
    public var usesVirtualGears = true
    public var gearLadderID = GearLadderCatalog.defaultLadderID
    /// The rider's own gear count and range, used only while `gearLadderID`
    /// equals `GearLadderCatalog.customLadderID`. Kept even while a built-in
    /// ladder is selected, so switching to "Custom" and back never forgets
    /// what the rider last set it to.
    public var customLadder = CustomGearLadder.default
    /// What is physically on the trainer, including the one gear the bike is
    /// parked in. Entirely separate from the gearing being simulated: a rider
    /// on a single-sprocket Zwift Cog can simulate a twelve-speed groupset, and
    /// most will.
    public var physical = PhysicalSetup.default

    /// Whether the rider completed the mandatory first-run bike and chain setup.
    /// This is set only by the final action; merely presenting or leaving the
    /// guide never counts as completion.
    public var setupWizardCompleted = false
    private var setupWizardVersion = 0
    private static let currentSetupWizardVersion = 2

    /// Reading is deliberately forgiving: a missing key falls back rather than
    /// throwing away the rider's saved setup. Legacy completion is migrated
    /// separately because the old guide also marked itself complete when skipped.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func string(_ key: CodingKeys, _ fallback: String) throws -> String {
            try container.decodeIfPresent(String.self, forKey: key) ?? fallback
        }
        kickrName = try string(.kickrName, "")
        kickrUUID = try string(.kickrUUID, "")
        clickName = try string(.clickName, "")
        clickUUID = try string(.clickUUID, "")
        let savedMode = try container.decodeIfPresent(String.self, forKey: .shiftingMode)
        if let savedMode, let mode = ShiftingMode(rawValue: savedMode) {
            shiftingMode = mode
        } else {
            // Saved setups from before the mode picker used independent shifting.
            shiftingMode = .independent
            if let savedMode {
                ProductLogger.record(
                    "Unknown shifting mode \(savedMode); using \(shiftingMode.name)",
                    source: "Configuration", level: .warning
                )
            }
        }
        headwindName = try container.decodeIfPresent(
            String.self, forKey: .headwindName
        )
        headwindUUID = try container.decodeIfPresent(
            String.self, forKey: .headwindUUID
        )
        chainringID = try string(
            .chainringID, DrivetrainCatalog.defaultChainringID
        )
        cassetteID = try string(.cassetteID, DrivetrainCatalog.defaultCassetteID)
        usesVirtualGears = try container.decodeIfPresent(
            Bool.self, forKey: .usesVirtualGears
        ) ?? true
        gearLadderID = try string(
            .gearLadderID, GearLadderCatalog.defaultLadderID
        )
        customLadder = try container.decodeIfPresent(
            CustomGearLadder.self, forKey: .customLadder
        ) ?? .default
        physical = try container.decodeIfPresent(
            PhysicalSetup.self, forKey: .physical
        ) ?? .default
        let storedSetupWizardCompleted = try container.decodeIfPresent(
            Bool.self, forKey: .setupWizardCompleted
        ) ?? false
        let storedSetupWizardVersion = try container.decodeIfPresent(
            Int.self, forKey: .setupWizardVersion
        ) ?? 0
        if storedSetupWizardVersion >= Self.currentSetupWizardVersion {
            setupWizardCompleted = storedSetupWizardCompleted
            setupWizardVersion = storedSetupWizardVersion
        } else {
            // The old guide marked itself complete when skipped and also
            // auto-selected a parked gear before final confirmation. No legacy
            // field proves both new mandatory steps were deliberately finished.
            setupWizardCompleted = false
            setupWizardVersion = 0
        }
        normalWheelCircumferenceMillimeters = try container.decodeIfPresent(
            Int.self, forKey: .normalWheelCircumferenceMillimeters
        )
    }
    /// Nil means the rider did not override the 2105 mm (700x25) default.
    public private(set) var normalWheelCircumferenceMillimeters: Int?

    /// There is nothing to complete. A trainer worth remembering and gears the
    /// trainer can copy are all a ride needs, so being set up is simply being
    /// in that state rather than a flag a rider has to go and set.
    public var setupComplete: Bool { canFinishSetup }

    public var neutralCircumferenceMillimeters: Int {
        guard let normalWheelCircumferenceMillimeters,
              TrainerSafety.supportedRidingAppCircumferenceMillimeters.contains(
                Double(normalWheelCircumferenceMillimeters)
              )
        else {
            return Int(TrainerSafety.referenceCircumferenceMillimeters)
        }
        return normalWheelCircumferenceMillimeters
    }

    /// Saves the wheel size to use when the riding app has not supplied one.
    /// Invalid values are refused rather than silently changed.
    @discardableResult
    public mutating func setNormalWheelCircumference(
        millimeters: Int
    ) -> Bool {
        guard TrainerSafety.supportedRidingAppCircumferenceMillimeters.contains(
            Double(millimeters)
        ) else { return false }
        normalWheelCircumferenceMillimeters = millimeters
        return true
    }

    public mutating func useDefaultWheelCircumference() {
        normalWheelCircumferenceMillimeters = nil
    }

    public var chainring: ChainringOption {
        DrivetrainCatalog.chainring(id: chainringID)
            ?? DrivetrainCatalog.chainring(id: DrivetrainCatalog.defaultChainringID)!
    }

    public var cassette: CassetteOption {
        DrivetrainCatalog.cassette(id: cassetteID)
            ?? DrivetrainCatalog.cassette(id: DrivetrainCatalog.defaultCassetteID)!
    }

    /// True while the rider has chosen to define their own gear count and
    /// range rather than the one built-in ladder.
    public var usesCustomLadder: Bool {
        gearLadderID == GearLadderCatalog.customLadderID
    }

    public var gearLadder: GearLadder {
        if usesCustomLadder {
            return GearLadderCatalog.custom(customLadder)
        }
        return GearLadderCatalog.ladder(id: gearLadderID)
            ?? GearLadderCatalog.defaultLadder
    }

    /// The named groupset the chosen parts belong to, when they belong to one.
    public var groupset: Groupset? {
        guard !usesVirtualGears else { return nil }
        return GroupsetCatalog.groupset(
            chainringID: chainringID,
            cassetteID: cassetteID
        )
    }

    /// The gear the rider confirmed their bike is parked in. Nil until they
    /// have confirmed one, which is why setup is not finished without it.
    public var parkedGear: ParkedGear? { physical.parkedGear }

    /// The gear to recommend: the quietest one that still lets every simulated
    /// gear reach the trainer.
    public var suggestedParkedGear: ParkedGear? {
        if shiftingMode == .zwiftCompatible {
            return ParkedGearAdvice.suggestion(
                for: physical, workable: workableParkedRatios
            )
        }
        guard let drivetrain else { return nil }
        return ParkedGearAdvice.suggestion(
            for: physical,
            simulating: drivetrain
        )
    }

    /// Every parked ratio that keeps the whole ladder within the trainer's
    /// reach, at every wheel size a riding app may ask for.
    public var workableParkedRatios: ClosedRange<Double>? {
        if shiftingMode == .zwiftCompatible {
            let scale = TrainerSafety.supportedScaleRange
            let lower = ShiftingMode.zwiftRatioRange.upperBound / scale.upperBound
            let upper = ShiftingMode.zwiftRatioRange.lowerBound / scale.lowerBound
            return lower...upper
        }
        guard let drivetrain else { return nil }
        return ParkedGearAdvice.workableRatios(for: drivetrain)
    }

    /// True when the confirmed parked gear leaves part of the ladder out of
    /// reach, so the app can say so rather than fail mid-ride.
    public var parkedGearPutsGearsOutOfReach: Bool {
        guard let parkedGear else { return false }
        return !everyGearWorks(parkedIn: parkedGear)
    }

    /// Whether the whole range can reach the trainer with the chain left there.
    public func everyGearWorks(parkedIn gear: ParkedGear) -> Bool {
        if shiftingMode == .zwiftCompatible {
            return workableParkedRatios?.contains(gear.ratio) ?? true
        }
        guard let drivetrain else { return true }
        return ParkedGearAdvice.isWorkable(gear, simulating: drivetrain)
    }

    /// True when the rider has to move the chain, or say where it is, before
    /// riding.
    public var needsChainPosition: Bool {
        parkedGear == nil || parkedGearPutsGearsOutOfReach
    }

    public mutating func park(in gear: ParkedGear) {
        physical.park(in: gear)
    }

    /// Pre-selects the recommendation so confirming it is a single tap.
    public mutating func parkInSuggestion() {
        if let suggestedParkedGear { physical.park(in: suggestedParkedGear) }
    }

    /// Records what is on the bike. Different parts mean the chain has moved, so
    /// where it was is forgotten rather than guessed: a wrong guess makes every
    /// gear too easy or too hard without looking broken.
    public mutating func setBikeParts(
        chainringTeeth: [Int]? = nil,
        cogTeeth: [Int]? = nil
    ) {
        let chainrings = chainringTeeth ?? physical.chainringTeeth
        let cogs = cogTeeth ?? physical.cogTeeth
        guard chainrings != physical.chainringTeeth || cogs != physical.cogTeeth
        else { return }
        physical = PhysicalSetup(chainringTeeth: chainrings, cogTeeth: cogs)
    }

    /// Marks the mandatory first-run guide complete after the rider confirms
    /// both the physical bike and parked gear.
    @discardableResult
    public mutating func completeSetupWizard() -> Bool {
        guard hasSafeGearing,
              parkedGear != nil,
              !parkedGearPutsGearsOutOfReach
        else { return false }
        setupWizardCompleted = true
        setupWizardVersion = Self.currentSetupWizardVersion
        return true
    }

    /// Nil when the chosen parts cover a wider spread than the trainer can copy.
    public var drivetrain: Drivetrain? {
        if usesVirtualGears {
            return try? gearLadder.drivetrain()
        }
        return try? Drivetrain.build(
            chainrings: chainring.teeth,
            cassetteCogs: cassette.cogs
        )
    }

    public var hasValidKickr: Bool {
        !kickrName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && UUID(uuidString: kickrUUID) != nil
    }

    /// A Zwift Click is an extra, never a requirement. The two on-screen shift
    /// buttons are always live, so a missing or sleeping Click must never stop
    /// a ride from starting.
    public var usesClick: Bool {
        !clickName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && UUID(uuidString: clickUUID) != nil
    }

    public var connectsClick: Bool {
        shiftingMode == .independent && usesClick
    }

    /// A Headwind is optional and never gates a ride.
    public var usesHeadwind: Bool {
        !(headwindName ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && UUID(uuidString: headwindUUID ?? "") != nil
    }

    /// Whether the simulated gearing itself fits the trainer, before the
    /// rider's physical chain position is considered.
    public var hasSafeGearing: Bool {
        if shiftingMode == .zwiftCompatible { return true }
        guard let drivetrain else { return false }
        return Self.isSafe(drivetrain)
    }

    public var hasSafeCircumference: Bool {
        if shiftingMode == .zwiftCompatible {
            return parkedGear != nil && !parkedGearPutsGearsOutOfReach
        }
        guard let drivetrain else { return false }
        return Self.isSafe(drivetrain, parkedGear: parkedGear)
    }

    /// Confirms every gear of a drivetrain can be built and encoded at both
    /// ends of the wheel sizes a riding app may ask for. Nothing reaches the
    /// KICKR without this.
    public static func isSafe(
        _ drivetrain: Drivetrain,
        parkedGear: ParkedGear? = nil
    ) -> Bool {
        // Building the gears is the check. The engine scales every gear and
        // encodes every command, so anything it accepts can be staged.
        //
        // Both ends of the supported window are tried, not just the reference
        // wheel size, because a drivetrain that fits around 2070 mm can still
        // put its hardest gear out of reach once a riding app asks for 2400 mm.
        // Checking only the middle is how a drivetrain used to pass setup and
        // then fail mid-ride.
        // The parked gear is checked separately because encoding is not the
        // only limit. Parked in the big ring on the smallest cog every gear
        // still fits in the command, but the easiest one asks the trainer for a
        // 238 mm wheel, and a riding app would draw that as a rider who has
        // stopped. That is what the scale range exists to prevent.
        if let parkedGear,
           !ParkedGearAdvice.isWorkable(parkedGear, simulating: drivetrain) {
            return false
        }
        let window = TrainerSafety.supportedRidingAppCircumferenceMillimeters
        return [window.lowerBound, window.upperBound].allSatisfy { wheelSize in
            (try? ConfirmedGearEngine(
                drivetrain: drivetrain,
                wheelSizeMillimeters: wheelSize,
                parkedGear: parkedGear
            )) != nil
        }
    }

    /// Setup is not finished until the rider has said which gear the bike is
    /// parked in. Guessing it quietly moves every gear the rider feels, so it is
    /// asked rather than assumed.
    public var canFinishSetup: Bool {
        hasValidKickr && parkedGear != nil && hasSafeCircumference
    }

    /// Connecting to a trainer is not the same as choosing one. Every check
    /// that decides whether a ride can start asks whether a trainer was
    /// *chosen*, so a trainer found automatically has to be recorded exactly
    /// as one picked by hand. Both paths go through here so neither can
    /// quietly forget, which once left new riders unable to start at all.
    public mutating func rememberKickr(named name: String, id: UUID) {
        kickrName = name
        kickrUUID = id.uuidString
    }

    public mutating func rememberClick(named name: String, id: UUID) {
        clickName = name
        clickUUID = id.uuidString
    }

    /// Both halves have to go. Leaving either behind would keep the Click
    /// half-remembered, which reads as still in use.
    public mutating func forgetClick() {
        clickName = ""
        clickUUID = ""
    }

    public mutating func rememberHeadwind(named name: String, id: UUID) {
        headwindName = name
        headwindUUID = id.uuidString
    }

    public mutating func forgetHeadwind() {
        headwindName = nil
        headwindUUID = nil
    }
}

/// The plain-English wording the setup and ride screens share, so a drivetrain
/// is described the same way everywhere.
public extension AppConfiguration {
    var gearCount: Int { drivetrain?.gears.count ?? 0 }

    /// What the rider chose, named the way the bike is named: the groupset if
    /// the parts belong to one, otherwise the parts themselves.
    var drivetrainName: String {
        if shiftingMode == .zwiftCompatible { return shiftingMode.name }
        guard !usesVirtualGears else { return gearLadder.name }
        if let groupset {
            return "\(groupset.qualifiedName) · \(chainring.name) \(cassette.name)"
        }
        return "\(chainring.name) · \(cassette.name)"
    }

    /// The one line that matters: how many gears they will actually have.
    var gearSummary: String {
        if shiftingMode == .zwiftCompatible { return "Gears set by your riding app" }
        guard drivetrain != nil else {
            return "Too wide a range for the trainer"
        }
        if usesVirtualGears {
            return "\(gearCount) gears · \(gearLadder.note)"
        }
        return "\(gearCount) gears · \(rangeDescription)"
    }

    private var rangeDescription: String {
        guard let drivetrain,
              let easiest = drivetrain.gears.first,
              let hardest = drivetrain.gears.last
        else {
            return ""
        }
        switch hardest.ratio / easiest.ratio {
        case ..<2.6:
            return "close together, for flat roads"
        case ..<3.6:
            return "a normal road spread"
        case ..<5:
            return "wide, with easy climbing gears"
        default:
            return "very wide, for steep climbs"
        }
    }

    /// Explains what the numbers on the ride screen will mean.
    var setupDescription: String {
        if shiftingMode == .zwiftCompatible {
            return shiftingMode.explanation + " Tap Start Shifting here to enable gears."
        }
        guard let drivetrain else {
            return "The easiest and hardest gear are too far apart for the "
                + "trainer to copy. Choose a smaller cassette or a single "
                + "chainring."
        }
        return "Gear 1 is the easiest for climbing and gear \(gearCount) is the "
            + "hardest for speed. Every ride starts in gear "
            + "\(drivetrain.referenceIndex + 1)."
    }

    /// What to tell the rider to do with the chain before they start. The
    /// bike never shifts, so this is a one-off: park it, confirm it, ride.
    var parkedGearAdviceText: String {
        guard let suggestedParkedGear else {
            return "Leave the bike in a quiet, straight chain line, then tell "
                + "Virtual Gears which gear that is."
        }
        let cog = physical.isSingleSprocket
            ? "the \(suggestedParkedGear.cogTeeth) tooth sprocket"
            : "the \(suggestedParkedGear.cogTeeth) tooth cog"
        return "Park the chain on the \(suggestedParkedGear.chainringTeeth) "
            + "tooth ring and \(cog). Quiet, straight chain line — and the "
            + "bike stays there for the whole ride."
    }

    /// Says plainly what a confirmed gear costs, rather than only computing it.
    var parkedGearWarning: String? {
        guard parkedGear != nil, parkedGearPutsGearsOutOfReach,
              let range = workableParkedRatios
        else {
            return nil
        }
        return String(
            format: "Parked in that gear, some gears cannot reach the trainer. "
                + "It needs to be between %.2f and %.2f — around %d/%d.",
            range.lowerBound,
            range.upperBound,
            suggestedParkedGear?.chainringTeeth ?? 34,
            suggestedParkedGear?.cogTeeth ?? 15
        )
    }
}
