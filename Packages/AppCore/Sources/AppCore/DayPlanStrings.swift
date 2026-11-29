import Foundation

extension L10n {
    /// Text for the day plan (target load, bedtime, training status, habits) in the current language.
    public static var plan: DayPlanStrings { plan(.current) }

    public static func plan(_ language: AppLanguage) -> DayPlanStrings {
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

/// Every text TargetLoad, SleepPlanner, TrainingStatus and HabitPatterns write; a separate table so
/// the day-planning work stays in its own files. Adding a field forces every language to fill it in.
public struct DayPlanStrings: Sendable {
    /// Time of day from hour and minute: "10:30 pm", "22:30", "22 h 30".
    public let clock: @Sendable (Int, Int) -> String

    // Target load
    public let targetRange: @Sendable (Int, Int) -> String
    public let targetRest: @Sendable (Int) -> String
    /// Minutes, lowest and highest effort.
    public let targetHint: @Sendable (Int, Int, Int) -> String
    public let targetRestHint: @Sendable (Int) -> String
    public let basisSameDay: @Sendable (Int) -> String
    public let basisUsual: @Sendable (Int) -> String
    public let basisTypical: String
    public let targetLowered: String
    public let outcomeOnTarget: @Sendable (Int) -> String
    public let outcomeOver: @Sendable (Int) -> String
    public let outcomeUnder: @Sendable (Int) -> String
    public let outcomeNeedsEffort: String

    // Sleep need and bedtime
    public let bedtimeHeadline: @Sendable (String) -> String
    /// Sleep need, wake-up time.
    public let bedtimeDetail: @Sendable (String, String) -> String
    /// Opponent label, kickoff time when known.
    public let bedtimeMatch: @Sendable (String, String?) -> String
    public let wakeForKickoff: String
    public let needGoodNights: @Sendable (Int) -> String
    public let needAllNights: @Sendable (Int) -> String
    public let needTypical: String
    public let needFloor: String
    public let wakeUsual: @Sendable (Int) -> String
    public let wakeTypical: String
    public let shortfall: @Sendable (String) -> String
    public let reminderTitle: String
    /// Bedtime, sleep need.
    public let reminderBody: @Sendable (String, String) -> String
    public let reminderMatchBody: @Sendable (String) -> String

    // Training status
    public let statusHeadline: @Sendable (String) -> String
    public let fragLoadRising: String
    public let fragLoadSteady: String
    public let fragLoadFalling: String
    /// Reference speed in km/h.
    public let fragFitnessLower: @Sendable (Int) -> String
    public let fragFitnessHigher: @Sendable (Int) -> String
    public let fragFitnessSame: @Sendable (Int) -> String
    /// Sessions per week, already formatted with one decimal.
    public let fragSessions: @Sendable (String) -> String
    public let fragLearning: String
    /// Weekly load of the last four weeks and of the four before.
    public let detailLoad: @Sendable (Int, Int) -> String
    public let detailLoadNoHistory: @Sendable (Int) -> String
    /// Reference speed, heart rate a month ago and now.
    public let detailFitness: @Sendable (Int, Int, Int) -> String
    public let statusNote: String

    // Habits
    public let habitTitleAlcohol: String
    public let habitTitleCaffeine: String
    public let habitTitleStress: String
    public let condAlcohol: String
    public let condNoAlcohol: String
    public let condCaffeine: String
    public let condNoCaffeine: String
    public let condStressHigh: String
    public let condStressLow: String
    public let metricSleep: String
    public let metricSleepQuality: String
    /// Condition, value, nights: "after alcohol 6 h 50 min (5 nights)".
    public let habitGroup: @Sendable (String, String, Int) -> String
    /// Metric and the two groups.
    public let habitLine: @Sendable (String, String, String) -> String
    public let habitSame: String
    /// Nights with and without the habit so far.
    public let habitNeedMore: @Sendable (Int, Int) -> String
    public let habitNote: String
    public let ofFive: @Sendable (String) -> String
}
