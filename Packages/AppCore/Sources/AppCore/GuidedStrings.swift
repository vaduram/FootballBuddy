import Foundation

extension L10n {
    /// Text of the guided workouts on the watch and "Start on watch" on the phone, in the current language.
    public static var guided: GuidedStrings { guided(.current) }

    public static func guided(_ language: AppLanguage) -> GuidedStrings {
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

/// Every text of the guided workouts; exercise names, rest kinds and intensity cues come from
/// `WorkoutStrings`. No promises about injuries (WORKOUTS.md §6). Adding a field forces every
/// language to fill it in.
public struct GuidedStrings: Sendable {
    // iPhone
    public let startOnWatch: String
    /// The same button after the workout was sent, or tried, before.
    public let startAgainOnWatch: String
    public let sentToWatch: String
    public let watchAppMissing: String
    /// While the phone waits for the watch app to open (`GuidedLaunchOutcome`).
    public let openingOnWatch: String
    public let openedOnWatch: String
    public let watchNotPaired: String
    /// The plan is queued but the watch app did not open.
    public let watchNotReached: String
    /// Under Done after the workout went to the watch: the watch logs it, Done is for doing it without the watch.
    public let doneAfterWatch: String

    // Watch: the plans from the phone
    public let title: String
    public let newFromPhone: String
    /// Opened by the phone before its plan arrived.
    public let waitingForPlan: String
    /// The button on the waiting screen: opens the list of the plans already on the watch.
    public let plansOnWatch: String
    /// A plan from a newer iPhone app that this watch app cannot read (H17).
    public let updateWatchApp: String
    public let emptyList: String
    public let aboutMinutes: @Sendable (Int) -> String
    public let start: String
    public let getReady: String

    // Live
    public let setOf: @Sendable (Int, Int) -> String
    /// A bout: a run, a sprint, a hold.
    public let repOf: @Sendable (Int, Int) -> String
    public let roundOf: @Sendable (Int, Int) -> String
    public let sideOf: @Sendable (Int, Int) -> String
    public let rest: String
    /// What comes next: "Next: Rest 3:00".
    public let next: @Sendable (String) -> String
    public let lastBlock: String
    /// The watch's name of an exercise: one line on a 41 mm screen. The phone keeps `WorkoutStrings.exercise`.
    public let shortExercise: @Sendable (Exercise) -> String
    /// The caption under the big number of a strength set.
    public let repsLabel: String
    public let tapDone: String
    public let goWhenReady: String
    public let done: String
    public let skip: String
    public let pause: String
    public let resume: String
    public let end: String
    public let endQuestion: String
    public let endAndSave: String
    public let discard: String
    public let paused: String
    public let heartBelow: String
    public let heartInRange: String
    public let heartAbove: String
    public let heartRising: String
    /// "Target 171–181 bpm".
    public let target: @Sendable (String) -> String
    /// GPS metres of the bout just run.
    public let lastRep: @Sendable (Int) -> String

    // Watch: pace and rest options on the plan screen
    public let paceSection: String
    /// The pace picker below its range: no target, no pace taps.
    public let paceNone: String
    public let paceHint: String
    public let paceTaps: String
    /// The plan screen's button while pace taps are on: what the two taps mean.
    public let paceStyleTaps: String
    public let paceStyleOff: String
    public let restByHeartRate: String
    /// The heart rate the next rep starts at: "125 bpm".
    public let restRule: @Sendable (String) -> String

    // Live: a rest that ends on the heart rate
    /// "Next: Rest to 125 bpm".
    public let restUntil: @Sendable (String) -> String
    /// A duration: "1:15".
    public let restAtLeast: @Sendable (String) -> String
    public let restAtMost: @Sendable (String) -> String
    public let restReady: String
    public let restNoHeartRate: String
    /// Above the rest's target.
    public let heartRecovering: String

    // End
    public let saved: String
    public let batterySaved: String
    public let effortValue: @Sendable (Int) -> String
    /// Work blocks done, all of them.
    public let blocksDone: @Sendable (Int, Int) -> String
    public let countsInLoad: String
    /// Instead of `countsInLoad` for a result without an effort (`GuidedResult.countsInLoad`); the iPhone asks for it (H10).
    public let notInLoad: String
    public let waitsForPhone: String

    // Live: after the plan of a run, and the run summary
    /// Shown when a GPS run's last block ended and the run goes on until End.
    public let planDone: String
    public let freeRunHint: String
    /// Short labels next to a heart rate: "152 avg", "181 max".
    public let summaryAverage: String
    public let summaryMaximum: String
    public let summaryFastestKm: String
    /// Work blocks that kept their target: "3/4 on target".
    public let summaryOnTarget: @Sendable (Int, Int) -> String
    /// The distance run after the plan ended: "Free run: 1,20 km".
    public let summaryFreePart: @Sendable (String) -> String

    // Combined sessions: several runs in one (iPhone builder and the watch's plan screen)
    public let combineTitle: String
    public let addPart: String
    public let removePart: String
    /// One line under the parts: how they are joined.
    public let partsRule: String
    /// Advice only, when a speed part is not first; the button swaps them.
    public let speedFirst: String
    public let swapOrder: String
    public let nothingToAdd: String
    public let moveUp: String
    public let moveDown: String
}
