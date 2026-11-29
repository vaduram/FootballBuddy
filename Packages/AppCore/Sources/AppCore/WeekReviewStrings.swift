import Foundation

extension L10n {
    /// Text of the weekly review, its Today card, its reminder and its setting in the current language.
    public static var weekReview: WeekReviewStrings { weekReview(.current) }

    public static func weekReview(_ language: AppLanguage) -> WeekReviewStrings {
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

/// Every text of the weekly review. The numbers it shows keep the wording of the screens they come
/// from (Today, Trends, the plan screens); these are the review's own sentences. Adding a field
/// forces every language to fill it in.
public struct WeekReviewStrings: Sendable {
    // Screen
    public let title: String
    public let note: String
    public let sectionLoad: String
    public let sectionSessions: String
    public let sectionRecovery: String
    public let sectionFitness: String
    public let sectionPlan: String
    public let sectionNextWeek: String
    public let sectionHighlights: String

    // Load
    /// Hard days of the reviewed week.
    public let hardDays: @Sendable (Int) -> String
    /// Above the leftover-fatigue line, which is read on the morning after the week.
    public let fatigueTitle: String

    // Matches and trainings
    public let matches: String
    public let trainings: String
    public let minutes: String
    public let distance: String
    public let sprints: String
    public let topSpeed: String
    public let accelerations: String
    /// Logged extras marked done.
    public let extrasDone: @Sendable (Int) -> String
    public let noSessions: String

    // Readiness and sleep
    public let readinessMornings: String
    public let levelGreen: String
    public let levelOrange: String
    public let levelRed: String
    public let levelUnknown: String
    /// Formatted hours, nights with data.
    public let sleepAverage: @Sendable (String, Int) -> String
    /// Formatted hours of the usual night.
    public let sleepUsual: @Sendable (String) -> String
    public let sleepNone: String

    // Training plan: the gate on the reviewed week
    /// Percent of the plan week done.
    public let gateMovesOn: @Sendable (Int) -> String
    public let gateTooLittle: @Sendable (Int) -> String
    /// Red mornings.
    public let gateRedDays: @Sendable (Int) -> String
    /// The week's median effort and the usual one before the break.
    public let gateEffort: @Sendable (Int, Int) -> String

    // Next week
    public let nextWeekEmpty: String
    public let matchNoOpponent: String
    public let openWeekPlan: String

    // Highlights
    /// Formatted speed.
    public let highlightTopSpeed: @Sendable (String) -> String
    /// Formatted metres.
    public let highlightLongestSprint: @Sendable (String) -> String
    public let highlightPlan: String
    public let highlightActiveWeeks: @Sendable (Int) -> String
    public let highlightCheckIns: String
    public let highlightWarmUps: @Sendable (Int) -> String
    public let highlightSleep: @Sendable (Int) -> String

    // Today card and Trends link
    public let loadValue: @Sendable (Int) -> String
    public let usual: @Sendable (Int) -> String

    // Reminder and its setting
    public let notificationBody: String
    public let reminderToggle: String
    /// Formatted time of the coming Sunday's reminder.
    public let reminderFollows: @Sendable (String) -> String
    public let reminderAutomatic: String
    public let reminderFooter: String
}
