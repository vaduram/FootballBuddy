import Foundation

extension L10n {
    /// Text of the readiness signs, the light's notes, the sleep plan additions, patterns and habits
    /// (docs/research/algorithms/READINESS.md, phase C).
    public static func readiness(_ language: AppLanguage) -> ReadinessStrings {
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

/// A separate table so the phase C readiness work stays in its own files. Adding a field forces every
/// language to fill it in.
public struct ReadinessStrings: Sendable {
    // Check-in sign
    /// Today's total, days the check-ins cover so far, days needed.
    public let checkInLearningSpan: @Sendable (Int, Int, Int) -> String
    /// Total, the player's usual post-match range (low, high), days since the match (1 or 2).
    public let checkInExpectedAfterMatch: @Sendable (Int, Int, Int, Int) -> String
    public let checkInBelowPostMatch: @Sendable (Int, Int, Int, Int) -> String
    /// Answer name, its value 1–5.
    public let checkInLowestItem: @Sendable (String, Int) -> String
    /// Answer name, its value, its usual value.
    public let checkInFocal: @Sendable (String, Int, Int) -> String
    /// 1 or 2 days since a match.
    public let playedDaysAgo: @Sendable (Int) -> String

    // Sleep sign
    /// Last night, the usual night when known.
    public let sleepShortNight: @Sendable (String, String?) -> String
    /// Last night, the 3-night shortfall, the sleep need.
    public let sleepDebt: @Sendable (String, String, String) -> String
    /// Last night, the player's usual range after evening matches.
    public let sleepExpectedAfterEveningMatch: @Sendable (String, String, String) -> String
    /// The 3-night shortfall, the sleep need; follows `sleepExpectedAfterEveningMatch` when the debt still counts (Z2).
    public let sleepDebtAfterEveningMatch: @Sendable (String, String) -> String

    // Resting heart rate sign
    /// Latest value, days above the line (2 or 3), usual low and high. Values come as text: whole numbers,
    /// or with decimals where whole numbers would contradict the sentence (`ReadinessCalculator.quote`).
    public let restingAcute: @Sendable (String, Int, String, String) -> String
    /// What a rise like that comes with; left out on a morning shown as affected (EveningContext.swift).
    public let restingAcuteCause: String
    /// 7-day average, usual low and high.
    public let restingSustained: @Sendable (String, String, String) -> String
    public let restingNormal: @Sendable (String, String, String) -> String
    public let restingFromStrap: String

    // HRV sign
    /// Days the measurements cover, days needed.
    public let hrvLearningSpan: @Sendable (Int, Int) -> String
    /// Measurements this week, measurements needed, the last value in ms.
    public let hrvNotEnoughThisWeek: @Sendable (Int, Int, Int?) -> String
    /// 7-day average, usual low and high, all in ms (text, like the resting heart rate).
    public let hrvLow: @Sendable (String, String, String) -> String
    public let hrvAlsoSharpDrop: String
    /// Today, yesterday, usual low and high, in ms.
    public let hrvSharpDrop: @Sendable (String, String, String, String) -> String
    public let hrvHigh: @Sendable (String, String, String) -> String
    public let hrvNormal: @Sendable (String, String, String) -> String
    /// Measurements this week, measurements for a reliable week.
    public let hrvFewThisWeek: @Sendable (Int, Int) -> String

    // Light
    public let illRest: String
    /// Day suggestion reason on an ill day.
    public let reasonIll: String
    /// The sign's name inside a sentence; every `ReadinessSign` has one (checked by a test).
    public let signNames: [ReadinessSign: String]
    /// `ReadinessCalculator.SharedCause` raw value → the cause inside a sentence.
    public let causes: [String: String]
    /// Signs joined, cause.
    public let sharedCause: @Sendable (String, String) -> String
    /// "a, b and c".
    public let joinAnd: @Sendable ([String]) -> String
    /// Sign name, days in a row.
    public let offForDays: @Sendable (String, Int) -> String
    public let provisional: String
    /// Signs with a verdict, signs shown.
    public let basedOn: @Sendable (Int, Int) -> String

    // Sleep plan
    /// The 25th and 75th percentile of good nights.
    public let needGoodRange: @Sendable (String, String) -> String
    /// Minutes earlier, two nights before a match.
    public let planBanking: @Sendable (Int) -> String
    public let planEveningMatchTonight: String
    /// Minutes earlier the evening after an evening match.
    public let planAfterEveningMatch: @Sendable (Int) -> String
    /// The 7-night shortfall.
    public let planWeekDebt: @Sendable (String) -> String
    public let planEarlyKickoff: String

    // Recovery charts
    /// The sleep need as a guide line label.
    public let recoveryNeed: @Sendable (String) -> String
    /// Days inside the player's own post-match range.
    public let recoveryExpectedDays: @Sendable (Int) -> String

    // HRV recording
    /// Minutes between waking up and the measurement.
    public let lateMeasurement: @Sendable (Int) -> String

    // Patterns
    public let patternClear: String
    public let patternHint: String
    /// The 14-night average, nights.
    public let habitualShortSleep: @Sendable (String, Int) -> String
    /// Percent below the usual the day after matches, day back in range (5 or more: not within 4 days), matches.
    public let hrvAfterMatch: @Sendable (Int, Int, Int) -> String
    /// Beats above the usual the day after matches, day back in range, matches.
    public let restingAfterMatch: @Sendable (Int, Int, Int) -> String
    /// Points lower after the hardest third of days by load, days in that third, days in the easiest third.
    public let loadNextMorning: @Sendable (String, Int, Int) -> String

    // Habits
    public let caffeineTitle: String
    public let condOneOrTwo: String
    public let condThreeOrMore: String
    public let metricCheckInWithoutStress: String
    /// Condition, percent lower (negative: higher), mornings with, mornings without.
    public let habitHRV: @Sendable (String, Int, Int, Int) -> String
    /// Condition, beats higher (negative: lower), mornings with, mornings without.
    public let habitHeartRate: @Sendable (String, Int, Int, Int) -> String
    /// Condition, value, mornings: like `DayPlanStrings.habitGroup` for check-in answers.
    public let habitGroupMornings: @Sendable (String, String, Int) -> String
    public let habitWeekendOnly: String
    public let habitContextAlcohol: String
    /// Mornings with, mornings without, the minimum for each.
    public let habitNeedMore: @Sendable (Int, Int, Int) -> String
    public let habitExcluded: String
    public let condAlcoholAfterMatch: String
    public let condNoAlcoholAfterMatch: String
    /// The alcohol groups are the mornings after matches: most evenings with alcohol followed a match.
    public let habitAfterMatchOnly: String
    /// Mornings with, mornings without, the minimum for each; the alcohol groups after matches.
    public let habitNeedMoreAfterMatch: @Sendable (Int, Int, Int) -> String
    /// Under the alcohol pattern when sleep length is its headline: sleep length shows alcohol poorly.
    public let habitAlcoholSleepWeak: String
    /// The morning after an evening match (Leota 2025).
    public let eveningMatchExpected: String
    /// The same morning with alcohol logged for the evening: both facts, no verdict.
    public let eveningMatchWithAlcohol: String
    /// Added to the HRV sign when it stops counting beside the resting heart rate after an evening match.
    public let hrvExpectedAfterEveningMatch: String

    // Recovery chart captions: what the latest day is, so the caption never says "inside" for a point
    // outside the band or "short" for a long night.
    public let recoveryCheckInAbove: String
    /// Off for one very low answer while the total is in range.
    public let recoveryCheckInFocal: String
    /// Off for the 3-night shortfall only.
    public let recoverySleepDebt: String
    public let recoverySleepExpected: String
    public let recoverySleepLonger: String
    /// Days above the acute line among the last 3.
    public let recoveryRestingAcute: @Sendable (Int) -> String
    /// A low resting heart rate is never off.
    public let recoveryRestingBelow: String
    public let recoveryHRVSharpDrop: String
    /// High HRV is shown, not counted.
    public let recoveryHRVAbove: String

    // Recovery day by day: what one past day was judged, without "latest" or "today".
    public let recoveryDayInside: String
    public let recoveryDayAbove: String
    public let recoveryDayBelow: String
    /// A check-in under the post-match band that is not under the everyday one.
    public let recoveryDayBelowNotOff: String
    public let recoveryDayFocal: String
    public let recoveryDayBelowPostMatch: String
    public let recoveryDayExpectedAfterMatch: String
    /// The short-night line, e.g. "6 h".
    public let recoveryDayShortNight: @Sendable (String) -> String
    /// The 7 h line and the margin under the usual night, e.g. "7 h", "1 h".
    public let recoveryDaySleepBelowUsual: @Sendable (String, String) -> String
    public let recoveryDaySleepExpected: String
    public let recoveryDaySleepLonger: String
    public let recoveryDayHRVSharpDrop: String
    public let recoveryDayLearning: String
    /// A usual range exists, but the last 7 days hold too few values to judge.
    public let recoveryDayNotJudged: String
}

extension ReadinessStrings {
    /// The name for a stored `ReadinessComponent.id`; `nil` for an id that is not a sign (e.g. "ill").
    public func signName(_ id: String) -> String? {
        ReadinessSign(rawValue: id).flatMap { signNames[$0] }
    }
}
