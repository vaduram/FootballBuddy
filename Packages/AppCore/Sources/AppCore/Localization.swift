import Foundation

/// The languages AppCore writes text in. Typed Swift tables rather than a SwiftPM string catalog:
/// the same code must produce Czech in `swift test` on Windows and Linux, where Foundation's
/// bundle localization is incomplete (`Bundle.main.localizations` traps on Windows), and the
/// memberwise initializer of `Strings` makes a missing translation a compile error.
public enum AppLanguage: String, Sendable, CaseIterable {
    case en, cs, de, fr, es, pl

    /// Set it to override the device; `nil` follows the app's own localization.
    nonisolated(unsafe) public static var override: AppLanguage?

    /// The language the app's UI runs in (`Bundle.main.preferredLocalizations`), so AppCore text
    /// matches the screens around it. A test runner has no localizations and gets English.
    public static var current: AppLanguage {
        if let override { return override }
        return Bundle.main.preferredLocalizations.lazy.compactMap(AppLanguage.init(code:)).first ?? .en
    }

    /// Accepts "cs", "cs-CZ", "de_AT" and the like.
    public init?(code: String) {
        let prefix = code.lowercased().prefix { $0.isLetter }
        self.init(rawValue: String(prefix))
    }
}

public enum L10n {
    /// Text in the current language.
    public static var s: Strings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> Strings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

/// Every user-visible text AppCore produces. Adding a field forces every language to fill it in.
public struct Strings: Sendable {
    // Sessions and marks
    public let kindMatch: String
    public let kindTraining: String
    public let markShot: String
    public let markGoal: String
    public let markLongPass: String

    // Player
    public let positionGoalkeeper: String
    public let positionDefender: String
    public let positionMidfielder: String
    public let positionForward: String
    public let footLeft: String
    public let footRight: String
    public let footBoth: String

    // Watch capabilities
    public let capabilityDistance: String
    public let capabilitySpeedZones: String
    public let capabilitySprints: String
    public let capabilityHeatmap: String
    public let capabilityHeartRate: String
    public let capabilityHeartRateZones: String
    public let capabilityKicks: String

    // Zones
    public let zoneWalk: String
    public let zoneJog: String
    public let zoneRun: String
    public let zoneHighSpeedRun: String
    public let zoneSprint: String
    public let heartRateZone: @Sendable (Int) -> String

    // Day suggestion
    public let typeMatchDay: String
    public let typeRecovery: String
    public let typeActivation: String
    public let typeLight: String
    public let typeModerate: String
    public let typeMain: String
    public let detailMatchDay: String
    public let detailRecovery: String
    public let detailActivation: String
    public let detailLight: String
    public let detailModerate: String
    public let detailMain: String
    public let reasonPlayedToday: String
    /// The argument is " (vs FK Dubina)" or empty.
    public let reasonMatchToday: @Sendable (String) -> String
    public let reasonDayAfterMatch: String
    public let reasonMatchTomorrow: @Sendable (String) -> String
    public let reasonTwoDaysAfterMatch: String
    public let reasonMatchInTwoDays: @Sendable (String) -> String
    public let reasonMatchInDays: @Sendable (Int, String) -> String
    public let reasonNoMatchSoon: String
    public let reasonCongested: @Sendable (Int) -> String
    public let reasonOneSignOff: String
    public let reasonSeveralSignsOff: String
    public let reasonNotEnoughData: String
    public let reasonShortNight: @Sendable (String) -> String
    public let reasonLoadWellAbove: String
    public let warmUpTip: String

    // Readiness signs
    public let signCheckIn: String
    public let signSleep: String
    public let signRestingHeartRate: String
    public let signHRV: String
    public let checkInMissing: String
    /// Today's total, check-ins so far, check-ins needed.
    public let checkInLearning: @Sendable (Int, Int, Int) -> String
    /// Today's total, the usual total, the lowest answer when the sign is off.
    public let checkInDetail: @Sendable (Int, Int, String?) -> String
    public let itemFatigue: String
    public let itemSleepQuality: String
    public let itemSoreness: String
    public let itemStress: String
    public let itemMood: String
    public let sleepMissing: String
    /// Last night, the usual night when known; both already as `hours`.
    public let sleepDetail: @Sendable (String, String?) -> String
    public let restingLearning: String
    public let restingDetail: @Sendable (Int, Int) -> String
    /// Measurements this week, needed this week, before, needed before.
    public let hrvLearning: @Sendable (Int, Int, Int, Int) -> String
    public let hrvDetail: @Sendable (Int, Int) -> String
    /// Minutes as "7 h 24 min".
    public let hours: @Sendable (Int) -> String
    /// The app or device a value came from when it is not Apple Watch, e.g. "source: Oura".
    public let healthSource: @Sendable (String) -> String

    // Recovery charts
    public let recoveryCheckInValue: String
    public let recoveryCheckInEmpty: String
    public let recoveryCheckInLearning: @Sendable (Int) -> String
    public let recoveryCheckInNormal: String
    public let recoveryCheckInOff: String
    public let recoverySleepValue: String
    public let recoverySleepEmpty: String
    public let recoverySleepLearning: @Sendable (Int) -> String
    public let recoverySleepNormal: String
    public let recoverySleepOff: String
    public let recoveryRestingValue: String
    public let recoveryRestingEmpty: String
    public let recoveryRestingLearning: String
    public let recoveryRestingNormal: String
    public let recoveryRestingOff: String
    public let recoveryHRVValue: String
    public let recoveryHRVEmpty: String
    public let recoveryHRVLearning: @Sendable (Int) -> String
    public let recoveryHRVNormal: String
    public let recoveryHRVOff: String
    /// Days off, days judged.
    public let recoveryOffDays: @Sendable (Int, Int) -> String

    // Records and comparison
    public let recordTopSpeed: String
    public let recordLongestDistance: String
    public let recordMostSprints: String
    public let recordMostHighSpeed: String
    public let recordLongestSprint: String
    public let recordHighestWeeklyLoad: String
    public let sessionsCount: @Sendable (Int) -> String
    public let compareDistance: String
    public let compareHighSpeed: String
    public let compareSprints: String
    public let compareTopSpeed: String
    public let compareAverageHeartRate: String
    public let compareEffort: String

    // FIFA 11+
    public let warmUpPartRunning: String
    public let warmUpPartStrength: String
    /// Exercises 1–15; part 2 exercises have three levels, the others one.
    public let warmUpExercises: [[String]]

    // Fixtures
    public let sourceCalendarLink: String
    public let sourceDeviceCalendar: String
    public let sourceManual: String
    public let fixtureHome: @Sendable (String) -> String
    public let fixtureAway: @Sendable (String) -> String
    public let hintGeneric: String
    /// Country code → where that country's players find a calendar link.
    public let hintsByCountry: [String: String]

    // Metric explanations
    public let metrics: @Sendable () -> [MetricExplanation]
}

/// Czech and Polish need three plural forms; the other languages two.
func slavicPlural(_ n: Int, one: String, few: String, many: String) -> String {
    let mod10 = n % 10, mod100 = n % 100
    if n == 1 { return one }
    if (2...4).contains(mod10) && !(12...14).contains(mod100) { return few }
    return many
}

func czechPlural(_ n: Int, one: String, few: String, many: String) -> String {
    n == 1 ? one : (2...4).contains(n) ? few : many
}
