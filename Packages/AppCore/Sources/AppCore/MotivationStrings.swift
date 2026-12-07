import Foundation

extension L10n {
    /// Text for achievements, levels, monthly challenges and pitch zones in the current language.
    public static var motivation: MotivationStrings { motivation(.current) }

    public static func motivation(_ language: AppLanguage) -> MotivationStrings {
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

/// Every text Achievements, the levels, the monthly challenges and PitchZones write. The closures switch
/// over the enums, so a new achievement, level, challenge or zone does not compile until every language names it.
public struct MotivationStrings: Sendable {
    // Achievements
    public let title: @Sendable (AchievementKind) -> String
    /// What earns it, one sentence.
    public let rule: @Sendable (AchievementKind) -> String
    public let category: @Sendable (AchievementCategory) -> String
    /// Done, target, unit: "4 of 7 days".
    public let progress: @Sendable (Int, Int, AchievementUnit) -> String
    /// A streak still going: "Current streak: 9 days".
    public let streakNow: @Sendable (Int, AchievementUnit) -> String
    /// Formatted value: "Best so far: 28.4 km/h".
    public let bestSoFar: @Sendable (String) -> String
    /// Toast heading for a badge.
    public let unlocked: String
    /// Toast heading for a personal best.
    public let newBest: String

    // Pitch zones
    public let third: @Sendable (PitchZoneTotals.Third) -> String
    public let channel: @Sendable (PitchZoneTotals.Channel) -> String
    /// Percent, the third with the most, the side leaned to, whether the metric is distance (else time).
    public let zoneSentence: @Sendable (Int, PitchZoneTotals.Third, ZoneSide, Bool) -> String
    public let zonesEstimated: String
    /// Whole minutes recorded off the outline.
    public let zonesOutside: @Sendable (Int) -> String

    // Levels
    public let ladderTitle: @Sendable (LadderKind) -> String
    /// What counts, one sentence.
    public let ladderRule: @Sendable (LadderKind) -> String
    public let ladderGroup: @Sendable (LadderGroup) -> String
    /// Bronze, Silver, Gold, Platinum, then "Level 5", "Level 6" … for ever.
    public let tier: @Sendable (Int) -> String
    /// "50 sessions"
    public let amount: @Sendable (Int, AchievementUnit) -> String
    /// The next level's name: "Next: Gold".
    public let nextTier: @Sendable (String) -> String
    /// Toast heading for a level.
    public let newLevel: String
    public let levelsHeading: String
    public let levelsNote: String

    // Monthly challenges
    public let challengeTitle: @Sendable (ChallengeKind) -> String
    /// What to do this month, with the target.
    public let challengeRule: @Sendable (ChallengeKind, Int) -> String
    public let challengesHeading: String
    /// Days left in the month, today included.
    public let daysLeft: @Sendable (Int) -> String
    /// Days of the month marked ill, with pain or in a season break that changed the target (O5).
    public let pausedNote: @Sendable (Int) -> String
    /// Toast heading for a completed challenge.
    public let challengeComplete: String
    public let challengeDone: String
    /// Done, total: "2 of 3 done".
    public let monthResult: @Sendable (Int, Int) -> String
    public let pastMonths: String
    public let noPastMonths: String

    // Screen
    /// Badges plus levels: "Earned: 32".
    public let earnedTotal: @Sendable (Int) -> String
    /// Under the heading: what the achievements reward and that none of them asks for more load.
    public let principle: String
    /// Under the streaks: days marked ill or with pain are skipped.
    public let streakPauseNote: String
}
