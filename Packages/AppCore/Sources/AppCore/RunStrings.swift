import Foundation

/// The titles of the run records on the Personal records screen and of a run from Health.
public struct RunStrings: Sendable {
    public let recordLongestRun: String
    public let recordFastestKilometer: String
    /// The name of a run that has no plan, one another app saved to Apple Health.
    public let healthRunTitle: String

    public static func strings(_ language: AppLanguage) -> RunStrings {
        switch language {
        case .en: RunStrings(recordLongestRun: "Longest run", recordFastestKilometer: "Fastest 1 km", healthRunTitle: "Run")
        case .cs: RunStrings(recordLongestRun: "Nejdelší běh", recordFastestKilometer: "Nejrychlejší 1 km", healthRunTitle: "Běh")
        case .de: RunStrings(recordLongestRun: "Längster Lauf", recordFastestKilometer: "Schnellster Kilometer", healthRunTitle: "Lauf")
        case .fr: RunStrings(recordLongestRun: "Course la plus longue", recordFastestKilometer: "1 km le plus rapide", healthRunTitle: "Course")
        case .es: RunStrings(recordLongestRun: "Carrera más larga", recordFastestKilometer: "1 km más rápido", healthRunTitle: "Carrera")
        case .pl: RunStrings(recordLongestRun: "Najdłuższy bieg", recordFastestKilometer: "Najszybszy 1 km", healthRunTitle: "Bieg")
        }
    }

    public static var current: RunStrings { strings(.current) }
}
