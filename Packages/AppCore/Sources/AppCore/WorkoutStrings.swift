import Foundation

extension L10n {
    /// Text of the extra-workout library in the current language.
    public static var workouts: WorkoutStrings { workouts(.current) }

    public static func workouts(_ language: AppLanguage) -> WorkoutStrings {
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

/// One workout's words; the numbers come from the catalogue.
public struct WorkoutText: Sendable, Hashable {
    public let title: String
    /// What it improves, one line.
    public let purpose: String
    /// How it should feel and when to stop.
    public let feel: String
    /// Why it works, one or two sentences with the honest caveat.
    public let why: String

    public init(_ title: String, _ purpose: String, _ feel: String, _ why: String) {
        self.title = title
        self.purpose = purpose
        self.feel = feel
        self.why = why
    }

    public var all: [String] { [title, purpose, feel, why] }
}

/// Every text of "Add a training", the workout library and its rules. Wording follows WORKOUTS.md §6 and
/// PAIN.md §4.4: general fitness for everyone, "may reduce the risk" at most, never framed as care for
/// a sore area. Adding a field forces every language to fill it in.
public struct WorkoutStrings: Sendable {
    // Screens and sections
    public let addTraining: String
    public let whatToDo: String
    public let whatToImprove: String
    public let bodyAreasTitle: String
    public let bodyAreasIntro: String
    public let fitsToday: String
    /// Under the reason why not today: the player may start it all the same.
    public let anywayNote: String
    public let startAnywayOnWatch: String
    public let notToday: String
    public let insteadToday: String
    public let todaySection: String
    public let warmUp: String
    public let mainSet: String
    public let coolDown: String
    public let howItShouldFeel: String
    public let whyItWorks: String
    public let yourLevel: String
    public let safety: String
    public let youNeed: String
    public let coolDownNote: String
    public let safetyNote: String
    public let painStopMessage: String
    public let recoveryOptional: String
    public let swimmingNote: String

    // Day header and activity status
    /// "on Sunday" (from `onWeekday`), days to the match.
    public let matchIn: @Sendable (String, Int) -> String
    public let matchTodayHeadline: String
    public let matchTomorrowHeadline: String
    public let dayAfterMatchHeadline: String
    /// The day after a short appearance, when the top-up fits.
    public let dayAfterShortMatchHeadline: String
    public let noMatchHeadline: String
    public let hardFitsToday: String
    /// The reason hard sessions are out today.
    public let easyOnlyToday: @Sendable (String) -> String
    public let activityOpen: String
    public let activityEasyOnly: String
    public let activityClosed: String

    // Names
    public let activity: @Sendable (WorkoutActivity) -> String
    public let goal: @Sendable (WorkoutGoal) -> String
    public let goalDetail: @Sendable (WorkoutGoal) -> String
    public let workout: @Sendable (WorkoutID) -> WorkoutText
    public let exercise: @Sendable (Exercise) -> String
    public let workoutClass: @Sendable (WorkoutClass) -> String
    public let equipment: @Sendable (WorkoutEquipment) -> String
    public let evidence: @Sendable (EvidenceLevel) -> String
    public let population: @Sendable (StudyPopulation) -> String
    public let restKind: @Sendable (RestKind) -> String
    /// The citation, e.g. "Helgerud 2001; Helgerud 2007".
    public let source: @Sendable (String) -> String
    /// "30–40" → "30–40 min".
    public let duration: @Sendable (String) -> String
    public let perWeek: @Sendable (Int) -> String
    /// Calendar weekday, 1 = Sunday: "on Friday".
    public let onWeekday: @Sendable (Int) -> String
    public let inDays: @Sendable (Int) -> String
    /// "on Friday" or "in 9 days".
    public let nextPossible: @Sendable (String) -> String
    public let notSoon: String

    // Protocol steps
    public let unitMinutes: String
    public let perSide: String
    public let perLeg: String
    /// "3 min, easy jog".
    public let rest: @Sendable (String) -> String
    public let betweenSets: @Sendable (String) -> String
    /// "90–95".
    public let percentMaxHR: @Sendable (String) -> String
    public let belowPercentMaxHR: @Sendable (String) -> String
    /// "171–181" or "< 124".
    public let bpm: @Sendable (String) -> String
    public let percentVIFT: @Sendable (String) -> String
    /// Distance text ("75–79"), seconds.
    public let metersIn: @Sendable (String, Int) -> String
    public let shuttleNote: String
    public let effort: @Sendable (String) -> String
    public let repsInReserve: @Sendable (String) -> String
    public let percentEffort: @Sendable (String) -> String
    public let maxIntent: String
    public let talkTest: String
    public let lowering: @Sendable (Int) -> String
    public let hold: @Sendable (Int) -> String
    public let cadence: @Sendable (String) -> String
    public let fastNotSprint: String
    public let contactsTotal: @Sendable (Int) -> String

    // Where the numbers come from
    public let noVIFT: String
    /// A formatted speed such as "19 km/h".
    public let viftBasis: @Sendable (String) -> String
    /// G17: the test's day with its year (`WorkoutFormat.testDay`).
    public let viftOld: @Sendable (String) -> String
    public let maxHREstimated: @Sendable (Int) -> String
    /// Measured, or the value the player set.
    public let maxHRMeasured: @Sendable (Int) -> String
    /// No year of birth: the app's assumed max HR.
    public let maxHRFallback: @Sendable (Int) -> String
    public let bikeHeartRate: String
    public let fitnessTestLink: String

    // Progression
    /// Level, levels.
    public let level: @Sendable (Int, Int) -> String
    public let levelStart: String
    public let levelAdvance: String
    public let levelRepeat: String
    public let levelRestart: String
    public let levelRestartFirst: String
    public let levelTop: String
    public let deloadWeek: String
    public let maintenance: String
    public let speedLite: String
    public let flyingLite: String

    // Today's conditions
    public let timingAfterTeam: String
    public let timingAfterTeamOrApart: String
    public let timingAfterTeamWithoutSprints: String
    public let noteConsiderBike: String
    public let noteFirstSessions: String
    /// G16: an interval or sprint session while keeping up and the week's plan has none.
    public let noteKeepUpWeek: String
    /// "20–25".
    public let minutesToday: @Sendable (String) -> String

    // Why not today
    public let blockPainStop: String
    /// The region's name.
    public let blockSore: @Sendable (String) -> String
    public let blockMatchDay: String
    public let blockMatchTomorrow: String
    public let blockCongested: String
    public let blockTeamAfterMatch: String
    public let blockDayAfterMatch: String
    /// Days needed before the match.
    public let blockBeforeMatch: @Sendable (Int) -> String
    /// Days needed after the match.
    public let blockAfterMatch: @Sendable (Int) -> String
    public let blockNotReadyAfterMatch: String
    public let blockSpeedLite: String
    public let blockNotShortAppearance: String
    public let blockTeamDay: String
    /// Team sessions a week.
    public let blockTeamCarries: @Sendable (Int) -> String
    /// Team sessions a week.
    public let blockJumpsAfterStrength: @Sendable (Int) -> String
    public let blockReadinessRed: String
    public let blockReadinessOrange: String
    public let blockShortNight: String
    public let blockSoreLegs: String
    public let blockRestRecovery: String
    public let blockRestLight: String
    public let blockHardStreak: @Sendable (Int) -> String
    public let blockLoadHigh: String
    public let blockOneHardPerDay: String
    /// Sessions of this kind done this week.
    public let blockWeeklyLimit: @Sendable (Int) -> String
    public let blockPreparationOnly: String
    public let blockWeeklyLimitElevenPlus: @Sendable (Int) -> String
    public let blockNewExercise: String
    public let blockAlreadyDone: String
    /// G16: a comeback week without intervals; a break's rest week.
    public let blockPlanComeback: String
    public let blockPlanRestWeek: String

    // Logging
    public let done: String
    public let howDidItGo: String
    public let minutesLabel: String
    public let effortLabel: String
    /// "7–8".
    public let targetEffort: @Sendable (String) -> String
    public let save: String
    public let logged: String
}
