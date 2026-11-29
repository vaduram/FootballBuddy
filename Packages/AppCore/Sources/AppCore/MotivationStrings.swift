import Foundation

extension L10n {
    /// Text for achievements and pitch zones in the current language.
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

/// Every text Achievements and PitchZones write. The closures switch over the enums, so a new
/// achievement or zone does not compile until every language names it.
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
}
