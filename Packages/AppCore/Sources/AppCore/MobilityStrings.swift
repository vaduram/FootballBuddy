import Foundation

extension L10n {
    /// Text of the mobility and yoga sets in the current language.
    public static var mobility: MobilityStrings { mobility(.current) }

    public static func mobility(_ language: AppLanguage) -> MobilityStrings {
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

/// One exercise's words (MOBILITY_YOGA.md §2; the "how" and the common mistake are the research's draft, D).
public struct MobilityExerciseText: Sendable, Hashable {
    public let name: String
    public let how: String
    public let mistake: String

    public init(_ name: String, _ how: String, _ mistake: String) {
        self.name = name
        self.how = how
        self.mistake = mistake
    }

    public var all: [String] { [name, how, mistake] }
}

/// Every text of the mobility and yoga sets. Wording follows MOBILITY_YOGA.md P6 and §5.3: no promise of fewer
/// problems or faster recovery, never framed around pain, none of the pain log's banned words. Adding a field forces
/// every language to fill it in.
public struct MobilityStrings: Sendable {
    // "Add a training"
    public let sectionTitle: String
    public let sectionFooter: String
    public let byArea: String
    public let byAreaDetail: String
    public let wholeSets: String
    public let wholeSetsDetail: String
    public let areasFooter: String
    public let wholeSetsFooter: String
    /// A set row when only its short version fits today.
    public let shortFitsToday: String
    public let length: @Sendable (MobilityLength) -> String

    // Set page
    public let exercisesTitle: String
    public let dynamicOnly: String
    /// Seconds of holds and repetitions.
    public let breakdownWork: @Sendable (Int) -> String
    /// Side switches and rounds, seconds each.
    public let breakdownSwitches: @Sendable (Int, Int) -> String
    /// Moves to the next exercise, seconds each.
    public let breakdownMoves: @Sendable (Int, Int) -> String
    public let breakdownCountdown: @Sendable (Int) -> String
    /// The pain-log areas a set leaves out today, as a list.
    public let omitted: @Sendable (String) -> String

    // Exercise page
    public let howTitle: String
    public let mistakeTitle: String
    public let takeCareTitle: String

    // Doses
    public let alternating: String
    /// Rounds, seconds of pressing, letting go and stretching.
    public let pnfDose: @Sendable (Int, Int, Int, Int) -> String
    public let breaths: @Sendable (Int) -> String
    /// Seconds in, seconds out.
    public let breathPattern: @Sendable (Int, Int) -> String
    /// Seconds of each of the four phases.
    public let boxPattern: @Sendable (Int) -> String

    // Names
    public let area: @Sendable (MobilityArea) -> String
    public let setTitle: @Sendable (MobilitySetID) -> String
    public let setPurpose: @Sendable (MobilitySetID) -> String
    public let setWhy: @Sendable (MobilitySetID) -> String
    public let kind: @Sendable (MobilityKind) -> String
    public let equipment: @Sendable (MobilityEquipment) -> String
    /// U2–U7.
    public let caution: @Sendable (MobilityCaution) -> String
    /// U1, with every set and exercise.
    public let cautionStop: String
    /// U8, with every set and exercise.
    public let cautionProfessional: String
    public let exercise: @Sendable (MobilityExerciseID) -> MobilityExerciseText

    // Today
    public let blockNothingToday: String
    public let blockMatchDay: String
    public let blockDynamicOnly: String
    /// Minutes of mobility allowed in the day.
    public let blockDayLimit: @Sendable (Int) -> String
    public let blockTooSoon: String
    public let blockGentleOnly: String
    public let noteAfterTeam: String
    public let noteTeamWarmUp: String
    public let noteNotTraining: String
    public let noteDayLimit: @Sendable (Int) -> String

    // Watch
    public let sideLeft: String
    public let sideRight: String
    public let otherSide: String
    public let breatheIn: String
    public let holdBreath: String
    public let breatheOut: String
    public let pnfPress: String
    public let pnfLetGo: String
    public let pnfStretch: String
}
