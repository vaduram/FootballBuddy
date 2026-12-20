import Foundation

extension L10n {
    /// Text for the planning recommendations R7–R13 in the given language.
    public static func planning(_ language: AppLanguage = .current) -> PlanningStrings {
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

/// Every text the taper (MatchTaper.swift), the load-anchored plans (PlanProgress.swift), the readiness
/// adjustment (ReadinessAdjustment.swift) and the FIFA 11+ credit (WarmUpCredit.swift) write. Adding a
/// field forces every language to fill it in.
public struct PlanningStrings: Sendable {
    // Plan easing (R13)
    public let easeOffMornings: String
    public let easeRedTwoMornings: String
    public let easeAddBack: String

    // Plan notes (R8–R11)
    /// Baseline load, the normal weeks it comes from.
    public let baselineOwn: @Sendable (Int, Int) -> String
    public let baselineTypical: @Sendable (Int) -> String
    /// Low and high load of the week's goal.
    public let weekGoal: @Sendable (Int, Int) -> String
    public let lastWeek: @Sendable (Int) -> String
    /// Percent of the plan done last week.
    public let gateMovesOn: @Sendable (Int) -> String
    public let gateTooLittle: @Sendable (Int) -> String
    /// Mornings with several readiness signs off.
    public let gateRedDays: @Sendable (Int) -> String
    /// Last week's effort, the usual effort before the break.
    public let gateEffort: @Sendable (Int, Int) -> String
    public let taperWeek: String
    /// Days without anything logged.
    public let driftStart: @Sendable (Int) -> String
    public let compressed: String
    public let comebackWeekOne: String
    /// Reference speed as text, heart rate at the start, now.
    public let fitnessMarker: @Sendable (String, Int, Int) -> String
    public let rechargeWeek: String
    public let keepFitWeek: String
    /// Weekday names of the week's matches.
    public let twoMatchWeek: @Sendable (String) -> String
    public let lowExposureWeek: String
    /// Marks a week in the list that repeated the previous level.
    public let repeatedWeek: String
    /// Short hard sessions the week asks for.
    public let hardSessions: @Sendable (Int) -> String

    // Day advice (R7, R13)
    /// Days to the important match, " (vs FK Dubina)" or empty.
    public let reasonTaper: @Sendable (Int, String) -> String
    /// Days to the match (1 or 2), the ceiling in % of the main training day.
    public let reasonTeamCeiling: @Sendable (Int, Int) -> String
    public let reasonSoloActivation: String
    public let reasonRedTwoMornings: String
    /// Mornings below usual out of the last five.
    public let reasonOffMornings: @Sendable (Int) -> String
    public let reasonAddBack: String

    // Target load (R2, R7)
    /// Projected 7 days before the match, the taper's aim.
    public let taperTrimmed: @Sendable (Int, Int) -> String
    /// Projected week, the plan's weekly goal.
    public let budgetOverPlan: @Sendable (Int, Int) -> String
    /// The ceiling load, its share of the main training day in %.
    public let teamCeiling: @Sendable (Int, Int) -> String

    // Week plan
    public let extrasTrend: String
    /// Reason for the interval session work brings back after two weeks of under-load.
    public let extrasAddBack: String

    // Important match
    public let importantMatch: String
    public let importantMatchFooter: String

    // FIFA 11+ (R12)
    public let warmUpModeTraining: @Sendable (Int) -> String
    public let warmUpModeMatch: @Sendable (Int) -> String
    public let warmUpModeSplit: @Sendable (Int) -> String
    public let warmUpModeAfter: @Sendable (Int) -> String
    public let warmUpFooter: String
    public let warmUpAfterNote: String
    public let teamDidWarmUp: String
    public let teamWarmUpCounted: String
    public let postTrainingThisWeek: @Sendable (Int) -> String
    /// Sessions at the current level, the level to try next.
    public let levelSuggestion: @Sendable (Int, Int) -> String
    public let lowAdherence: String
    /// Weekday names where the team leads the warm-up.
    public let teamLedNoReminders: @Sendable (String) -> String

    // Metric guide
    public let warmUpSummary: String
    public let warmUpHowItWorks: String
    /// Appended to the day suggestion's "how it works".
    public let dayAdviceAddendum: String
    public let metrics: @Sendable () -> [MetricExplanation]

    /// The warm-up and day-advice explanations with this work's changes.
    func adjust(_ e: MetricExplanation) -> MetricExplanation {
        switch e.id {
        case "dayAdvice":
            return MetricExplanation(id: e.id, title: e.title, summary: e.summary, what: e.what, why: e.why,
                                     howItWorks: e.howItWorks + " " + dayAdviceAddendum, whatToDo: e.whatToDo,
                                     limits: e.limits, evidence: e.evidence)
        case "warmUp":
            return MetricExplanation(id: e.id, title: e.title, summary: warmUpSummary, what: e.what, why: e.why,
                                     howItWorks: warmUpHowItWorks, whatToDo: e.whatToDo, limits: e.limits, evidence: e.evidence)
        default:
            return e
        }
    }
}

/// Numbers the planning texts quote, taken from the code so text and rules agree.
enum PlanningNumbers {
    static func percent(_ share: Double) -> Int { Int((share * 100).rounded()) }
    static var taperPercent: Int { percent(MatchTaper.weekShare) }
    static var mdMinus2Percent: Int { percent(MatchTaper.mdMinus2Share) }
    static var mdMinus1Percent: Int { percent(MatchTaper.mdMinus1Share) }
    static var completionPercent: Int { percent(PlanProgress.minimumCompletion) }
    static var weekOnePercent: Int { percent(PlanProgress.weekOneShare) }
    static var driftPercent: Int { percent(PlanProgress.driftWeekOneShare) }
    static var peakPercent: Int { percent(PlanProgress.preseasonPeak) }
    static var taperCutLow: Int { 100 - percent(PlanProgress.taperShare.upperBound) }
    static var taperCutHigh: Int { 100 - percent(PlanProgress.taperShare.lowerBound) }
    static var underLoadDays: Int { TrainingAdjustment.underLoadDays }
    static var offWindow: Int { ReadinessTrend.offMorningsWindow }
    static var offLimit: Int { ReadinessTrend.offMorningsLimit }
}
