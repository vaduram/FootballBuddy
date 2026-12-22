import Foundation

/// Which published values the app starts from (package D12b, decision P5): the standard speed entries for fast running and
/// sprints until the app knows the player's own, the weighting of heart-rate load, and whether numbers are compared with
/// references measured in men's football. The choice is asked in Settings, never in the onboarding. It stays on the iPhone
/// and in the player's own backup: the community, shared recordings, exports and the watch never get it (the watch gets two
/// speed numbers, see `WatchSettings`). Absent in `AppSettings` means `men`, which is how the app always worked.
public enum ReferenceValues: String, Codable, Sendable, CaseIterable, Hashable {
    case men, women

    /// FIFA and UEFA thresholds for women's football, as listed in the practical applications of Gualtieri et al. 2023
    /// (Front Sports Act Living 5:1116293, doi 10.3389/fspor.2023.1116293). They come from professional football; nothing
    /// says they fit an amateur player.
    public static let womenHighSpeedKmh = 19.0
    public static let womenSprintKmh = 23.0

    /// Banister's coefficients for the set (`TRIMPWeighting`).
    public var weighting: TRIMPWeighting {
        switch self {
        case .men: .men
        case .women: .women
        }
    }

    /// The fast-running and sprint entries used while the player's own anchors are missing.
    public var standardHighSpeedKmh: Double {
        switch self {
        case .men: SpeedThresholds.standardHighSpeedKmh
        case .women: Self.womenHighSpeedKmh
        }
    }

    public var standardSprintKmh: Double {
        switch self {
        case .men: SpeedThresholds.standardSprintKmh
        case .women: Self.womenSprintKmh
        }
    }

    /// Whether the app may compare the player's numbers with references taken from men's football (the card's bands and
    /// overall number, the metres-per-minute line, the level tables from studies). No reference from women's amateur football
    /// exists yet (notes 11 and 30), so with `women` the player's own numbers stand alone.
    public var comparesWithMenReferences: Bool { self == .men }

    /// The set whose standard entries are these two numbers (the watch gets the numbers, not the choice); `nil` for any
    /// other pair.
    public init?(standardHighSpeedKmh high: Double, sprintKmh sprint: Double) {
        guard let match = Self.allCases.first(where: { $0.standardHighSpeedKmh == high && $0.standardSprintKmh == sprint }) else {
            return nil
        }
        self = match
    }
}

extension AppSettings {
    /// The player's choice in Settings, "Values from"; `nil` = not chosen = `men`.
    public var referenceValues: ReferenceValues { valuesFrom ?? .men }

    /// Stores the choice; `men` is stored as absent, so a player who never touched the choice and one who set it back are the
    /// same settings.
    public mutating func setReferenceValues(_ values: ReferenceValues) {
        valuesFrom = values == .men ? nil : values
    }

    /// "Delete all data" removes the choice.
    public mutating func clearReferenceValues() {
        valuesFrom = nil
    }

    /// The Banister weighting of every session's heart-rate load (`LoadCalibration.learn`).
    public var loadWeighting: TRIMPWeighting { referenceValues.weighting }
}
