import Foundation

extension L10n {
    /// Text for PersonalInsights in the current language.
    public static var insights: InsightStrings { insights(.current) }

    public static func insights(_ language: AppLanguage) -> InsightStrings {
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

/// Every text PersonalInsights writes; a separate table from `Strings` so the insight work stays
/// in its own files. Adding a field forces every language to fill it in.
public struct InsightStrings: Sendable {
    // Shared
    public let usually: @Sendable (String) -> String
    /// 0 → today, 1 → yesterday, n → n days ago.
    public let ago: @Sendable (Int) -> String
    /// 0 → today, 1 → tomorrow, n → in n days.
    public let inDays: @Sendable (Int) -> String
    /// When, opponent, distance, sprints; the last three may be missing.
    public let lastMatchLine: @Sendable (String, String?, String?, Int?) -> String
    public let ofValue: @Sendable (Int, Int) -> String
    public let bpm: String
    /// Shown under the patterns: they describe the player's data, they prove nothing.
    public let patternNote: String

    // Number labels
    public let labelToday: String
    public let labelTotal: String
    public let labelLastNight: String
    public let labelAverage7: String
    public let labelShortNights: String
    public let labelChange7: String
    public let labelUsualRange: String
    public let labelMeasurementsWeek: String
    public let labelThisWeek: String
    public let labelSessionsWeek: String
    public let labelLast7Days: String
    public let labelSessions7Days: String
    public let labelNoEffort: String
    public let labelSinceMatch: String
    public let labelNextMatch: String
    public let labelLoad: String
    public let labelLast4Weeks: String
    public let labelWeeksOnTarget: String

    // Readiness
    public let rdGreen: String
    public let rdOneOff: @Sendable (String) -> String
    public let rdSeveralOff: @Sendable (Int, String) -> String
    /// "Still learning your normal: 1 of 4 signs have a result".
    public let rdLearning: @Sendable (Int, Int) -> String
    public let rdMeaningGreen: String
    public let rdMeaningOff: String
    public let rdMeaningRed: String

    // Check-in
    public let ciLow: @Sendable (Int, Int) -> String
    /// "Within your usual: 18/25 (usually 19)", from the total and the usual total.
    public let ciOK: @Sendable (Int, Int) -> String
    public let ciMissing: String
    public let ciLearning: @Sendable (Int) -> String
    public let ciAfterMatch: String
    public let ciShortNight: @Sendable (String) -> String
    public let ciNoReason: String
    public let ciInRange: String
    /// Item, today's answer, the usual answer.
    public let ciItemLine: @Sendable (String, Int, Int) -> String
    public let ciStreak: @Sendable (Int) -> String
    /// Item, times it was the lowest answer, mornings looked at.
    public let ciRecurring: @Sendable (String, Int, Int) -> String
    public let ciTipFatigue: String
    public let ciTipSleep: String
    public let ciTipSoreness: String
    public let ciTipStress: String
    public let ciTipMood: String
    public let ciSkipped: @Sendable (Int) -> String
    public let ciFillDaily: String
    /// Average days as text, matches.
    public let ciPatternReturn: @Sendable (String, Int) -> String
    /// Average points as text, matches.
    public let ciPatternDip: @Sendable (String, Int) -> String
    public let ciPatternLowAfterMatch: @Sendable (Int, Int) -> String

    // Sleep
    public let slShort: @Sendable (String) -> String
    public let slBelow: @Sendable (String, String) -> String
    public let slOK: @Sendable (String) -> String
    public let slMissing: String
    public let slLearning: @Sendable (Int) -> String
    public let slMeaningShort: String
    public let slMeaningOK: String
    /// "tomorrow" / "in 2 days".
    public let slMatchSoon: @Sendable (String) -> String
    public let slStreak: @Sendable (Int) -> String
    public let slWeekBelow: @Sendable (String, String) -> String
    public let slTipEarlier: String
    public let slTipWear: String
    public let slPatternBeforeMatch: @Sendable (String, String, Int) -> String
    public let slPatternSame: @Sendable (Int) -> String
    public let slHintShortNights: @Sendable (Int, Int) -> String

    // Resting heart rate
    /// The value comes as text (`ReadinessCalculator.quote`), so it agrees with the usual range next to it.
    public let rhHigh: @Sendable (String, Int) -> String
    public let rhOK: @Sendable (String) -> String
    public let rhLearning: String
    public let rhMeaningHigh: String
    public let rhMeaningTogether: String
    public let rhMeaningOK: String
    public let rhRising: @Sendable (Int) -> String
    public let rhTipHigh: String
    public let rhFalling: @Sendable (Int) -> String
    public let rhPatternAfterMatch: @Sendable (Int, Int) -> String

    // HRV
    public let hvLow: @Sendable (String, Int) -> String
    public let hvOK: @Sendable (String) -> String
    public let hvNone: String
    public let hvLearning: @Sendable (Int) -> String
    public let hvMeaningLow: String
    public let hvMeaningOK: String
    public let hvStreak: @Sendable (Int) -> String
    public let hvTipRegular: @Sendable (Int) -> String
    public let hvTipNone: String
    public let hvPatternAfterMatch: @Sendable (Int, Int) -> String

    // Load
    public let ldAbove: @Sendable (Int) -> String
    public let ldBelow: @Sendable (Int) -> String
    public let ldUsual: @Sendable (Int) -> String
    public let ldLearning: String
    /// Headline while the comparison with the usual week pauses.
    public let ldPaused: String
    /// Days without a session before the return, days until the comparison returns.
    public let ldAfterBreak: @Sendable (Int, Int) -> String
    /// Days without a session so far.
    public let ldOnBreak: @Sendable (Int) -> String
    public let ldUnratedUsual: String
    public let ldMeaningAbove: String
    public let ldMeaningUsual: String
    public let ldMeaningBelow: String
    public let ldCongested: @Sendable (Int) -> String
    /// Sessions without an effort rating, sessions looked at.
    public let ldTipEffort: @Sendable (Int, Int) -> String
    public let ldTipLearning: @Sendable (Int) -> String
    public let ldPatternMatchShare: @Sendable (Int) -> String
    /// The load card and the load insight count estimates for sessions without an effort rating (decision Z6).
    public let ldIncludesEstimate: String

    // Day suggestion
    public let daHeadline: @Sendable (String) -> String
    public let daTipWarmUp: @Sendable (Int, Int) -> String

    // FIFA 11+
    public let wuHeadline: @Sendable (Int, Int) -> String
    public let wuMeaning: @Sendable (Int) -> String
    public let wuGood: String
    public let wuTipNext: String
    public let wuTipReminder: String

    /// A resting heart rate below the usual range (never off): value, usual.
    public let rhLow: @Sendable (String, Int) -> String
    public let rhMeaningLow: String
    /// HRV above the usual range (shown, not counted): value, usual.
    public let hvHigh: @Sendable (String, Int) -> String
}

/// German and Spanish: one form for 1, another for the rest.
func simplePlural(_ n: Int, _ one: String, _ other: String) -> String {
    n == 1 ? one : other
}

/// French (CLDR): the singular covers 0 and 1, so "0 jour", "1 jour", "2 jours".
func frenchPlural(_ n: Int, _ one: String, _ other: String) -> String {
    abs(n) > 1 ? other : one
}
