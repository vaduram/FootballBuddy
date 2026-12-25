import Foundation

/// How to do one of the exercises home strength added.
public struct HomeExerciseText: Sendable, Hashable {
    public let instruction: String
    /// The key form point.
    public let form: String

    public init(_ instruction: String, _ form: String) {
        self.instruction = instruction
        self.form = form
    }
}

/// Every text of "Home strength by area". General strength and balance for everyone: no word about treating, protecting or
/// an area being wrong (docs/research/HOME_STRENGTH.md §5). Area names are `BodyRegion.title`, exercise names
/// `WorkoutStrings.exercise`.
public struct HomeStrengthStrings: Sendable {
    public let title: String
    public let intro: String
    public let sameForEveryone: String
    public let withWhat: String
    public let ownWeight: String
    public let equipment: @Sendable (HomeEquipment) -> String
    public let load: @Sendable (StepLoad) -> String
    public let bandUnderFoot: String
    public let bandInHands: String
    public let bandOnKnees: String
    public let backpackOnBack: String
    public let backpackOnHips: String
    public let heelsOnChair: String
    /// Instruction and key form point of every exercise a routine can hold; `nil` for any other.
    public let exercise: @Sendable (Exercise) -> HomeExerciseText?
    public let noSwap: String
    public let warmUpNote: String
    public let effortNote: String
    public let secondsEach: @Sendable (Int) -> String
    public let stopNote: String
    // Safety, shown to everybody
    public let bandSafety: String
    public let anchorSafety: String
    public let householdSafety: String
    public let askFirst: String
    // Why not today
    public let blockAreaRecently: String
    public let blockWeekDone: String
    public let blockNordic: String
    public let blockGymLegs: String
    public let blockCopenhagen: String
    // Setup, the routine screen and the reminder
    public let areasTitle: String
    public let equipmentTitle: String
    public let ownWeightEnough: String
    public let reminderToggle: String
    public let reminderTime: String
    public let reminderNote: String
    public let reminderBody: String
    public let buildMine: String
    public let changeSetup: String
    public let pickArea: String
    public let showToday: String
    public let warmUpName: String
    public let swap: String
    public let swapTitle: String
    public let doneToday: String

    public static func strings(_ language: AppLanguage) -> HomeStrengthStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    /// Where the load goes, under an exercise that has one added.
    public func loadNote(_ exercise: Exercise, _ load: StepLoad) -> String? {
        switch load {
        case .ownWeight: nil
        case .heelsOnChair: heelsOnChair
        case .band:
            switch exercise {
            case .gluteBridge: bandOnKnees
            case .singleLegDeadlift: bandInHands
            default: bandUnderFoot
            }
        case .backpack: exercise == .gluteBridge ? backpackOnHips : backpackOnBack
        }
    }
}
