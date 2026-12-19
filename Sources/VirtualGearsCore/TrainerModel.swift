import Foundation

/// A discovery hint, not a substitute for checking the trainer's controls.
public enum TrainerCompatibility: Equatable, Sendable {
    /// Named like the trainer the app was built and measured against.
    case supported
    /// Reserved for a verified incompatibility.
    case unsupported(model: String, reason: String)
    /// Allow a connection attempt without claiming the model works.
    case untested

    public var isUsable: Bool {
        if case .unsupported = self { return false }
        return true
    }
}

public enum TrainerModel {
    /// Only the generic "Wahoo KICKR 2A93" name pattern was measured. A model
    /// name is not evidence that wheel-size commands will work or fail.
    public static func compatibility(
        forAdvertisedName name: String
    ) -> TrainerCompatibility {
        let parts = name.uppercased().split(separator: " ")
        guard parts.count == 3, parts[0] == "WAHOO", parts[1] == "KICKR",
              parts[2].count == 4, parts[2].allSatisfy(\.isHexDigit)
        else { return .untested }
        return .supported
    }

    public static func isKickr(advertisedName name: String) -> Bool {
        name.uppercased().contains("KICKR")
    }
}
