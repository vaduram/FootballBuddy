import Foundation

extension L10n {
    /// Text of the gym section in the current language.
    public static var gym: GymStrings { gym(.current) }

    public static func gym(_ language: AppLanguage) -> GymStrings {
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

/// Every text of the gym section (docs/research/GYM.md §6.2). Exercise names live with the library's
/// (`WorkoutStrings.exercise`, `GuidedStrings.shortExercise`). Wording follows WORKOUTS.md §6: no injury
/// claims, the estimated maximum is always an estimate, pain never picks an exercise.
public struct GymStrings: Sendable {
    // The gym section
    public let title: String
    public let intro: String
    public let buildSet: String
    public let historyTitle: String
    public let noHistory: String

    // Building a set
    public let partTitle: String
    public let part: @Sendable (GymPart) -> String
    public let variantTitle: String
    public let variant: @Sendable (GymVariant) -> String
    public let variantDetail: @Sendable (GymVariant) -> String
    public let mechanicsTitle: String
    public let mechanics: @Sendable (GymMechanicsChoice) -> String
    public let placeTitle: String
    public let place: @Sendable (GymPlace) -> String
    public let homeNote: String
    /// Several parts and the time (22 Dec 2026): the hint under the parts, the time question, the line saying how the
    /// set covers the parts, and the parts the set also works (a list of part names).
    public let partsHint: String
    public let timeTitle: String
    public let noTimeLimit: String
    public let minutesChoice: @Sendable (Int) -> String
    public let combinedNote: @Sendable (Int) -> String
    public let separateNote: String
    public let alsoWorks: @Sendable (String) -> String
    public let exercisesTitle: String
    public let setClass: @Sendable (GymSetClass.Kind) -> String
    /// Days needed before a match, days after one.
    public let window: @Sendable (Int, Int) -> String
    public let nothingFits: String
    public let start: String
    public let swap: String
    public let remove: String
    /// "About 45 min".
    public let minutes: @Sendable (Int) -> String
    /// Jump contacts in the set.
    public let contacts: @Sendable (Int) -> String
    /// The exercise's name, the reason it does not fit.
    public let limitedBy: @Sendable (String, String) -> String
    public let safety: String

    // Doses
    public let setsReps: @Sendable (Int, Int) -> String
    public let setsSeconds: @Sendable (Int, Int) -> String
    public let setsMeters: @Sendable (Int, Int) -> String
    /// A formatted weight, "72.5".
    public let kg: @Sendable (String) -> String
    public let bodyweight: String
    /// Rest in seconds between sets.
    public let rest: @Sendable (Int) -> String
    public let tempo: @Sendable (GymTempo) -> String
    public let perHand: String

    // Swapping
    /// The exercise being replaced.
    public let swapTitle: @Sendable (String) -> String
    public let samePattern: String
    public let samePart: String
    public let notAgain: String
    public let dislikedTitle: String
    public let offerAgain: String
    public let difficulty: @Sendable (Int) -> String
    public let tool: @Sendable (GymTool) -> String
    public let noSwap: String

    // During the set
    public let setOf: @Sendable (Int, Int) -> String
    public let suggested: String
    public let weight: String
    public let reps: String
    public let seconds: String
    public let howWasIt: String
    public let rating: @Sendable (SetRating) -> String
    public let ratingHint: @Sendable (SetRating) -> String
    /// The signed change, "+2.5".
    public let afterEasy: @Sendable (String) -> String
    public let afterHard: @Sendable (String) -> String
    public let afterRight: String
    public let calibration: String
    /// The estimated maximum, "86".
    public let fromEstimate: @Sendable (String) -> String
    public let topOfRange: String
    public let eased: String
    public let restart: String
    public let bigJump: String
    public let logSet: String
    public let undoSet: String
    public let finish: String
    public let exerciseDone: String
    /// The step-by-step session: where the player is, what comes after the rest, and the technique row.
    public let exerciseOf: @Sendable (Int, Int) -> String
    public let nextUp: String
    public let continueSet: String
    /// The notification at the end of a rest.
    public let restOver: String
    public let techniqueQuestion: String
    /// The same exercise in the last session, "16 kg × 6 · Right".
    public let lastTime: @Sendable (String) -> String
    /// Throwing the session away: the button, the question and the confirming button.
    public let discard: String
    public let discardQuestion: String
    public let discardConfirm: String

    // Summary and history
    public let summaryTitle: String
    /// Under a large number: "12" "sets", "6" "effort".
    public let setsWord: @Sendable (Int) -> String
    public let effortWord: String
    /// What the colours of the columns mean.
    public let coloursNote: String
    /// Low and high end of the estimate.
    public let estimate: @Sendable (String, String) -> String
    public let nextTime: @Sendable (String) -> String
    public let nextTimeReps: @Sendable (Int) -> String
    public let nextTimeSeconds: @Sendable (Int) -> String
    public let lastSets: String
    public let workingWeight: String
    /// G19: the weight stepper's buttons for VoiceOver and Voice Control.
    public let lighter: String
    public let heavier: String
    public let estimateTrend: String
    public let sessionsCount: @Sendable (Int) -> String
}

/// "90 s", "3 min", "2 min 30 s"; German passes "Min." (J6).
func gymRestTime(_ seconds: Int, minutes unit: String = "min") -> String {
    guard seconds >= 120 else { return "\(seconds) s" }
    let minutes = seconds / 60, rest = seconds % 60
    return rest == 0 ? "\(minutes) \(unit)" : "\(minutes) \(unit) \(rest) s"
}

extension GymStrings {
    /// "72.5" or "72,5", without a trailing ".0".
    public static func weight(_ kg: Double, language: AppLanguage = .current) -> String {
        let rounded = (kg * 10).rounded() / 10
        return rounded == rounded.rounded() ? "\(Int(rounded))" : Format.number(rounded, digits: 1, language: language)
    }

    /// A typed weight, "12.5" or "12,5", to a tenth of a kilogram; `nil` for anything the player cannot mean.
    public static func typedWeight(_ text: String) -> Double? {
        let plain = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard !plain.isEmpty, plain.allSatisfy({ "0123456789.".contains($0) }), let value = Double(plain) else { return nil }
        let rounded = (value * 10).rounded() / 10
        return GymLoadEngine.typedRange.contains(rounded) ? rounded : nil
    }

    /// "+2.5" or "−5".
    public static func signedWeight(_ kg: Double, language: AppLanguage = .current) -> String {
        (kg > 0 ? "+" : kg < 0 ? "−" : "±") + weight(abs(kg), language: language)
    }
}
