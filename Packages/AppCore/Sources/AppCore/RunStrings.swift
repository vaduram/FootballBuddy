import Foundation

/// The titles of the run records on the Personal records screen.
public struct RunStrings: Sendable {
    public let recordLongestRun: String
    public let recordFastestKilometer: String

    public static func strings(_ language: AppLanguage) -> RunStrings {
        switch language {
        case .en: RunStrings(recordLongestRun: "Longest run", recordFastestKilometer: "Fastest 1 km")
        case .cs: RunStrings(recordLongestRun: "Nejdelší běh", recordFastestKilometer: "Nejrychlejší 1 km")
        case .de: RunStrings(recordLongestRun: "Längster Lauf", recordFastestKilometer: "Schnellster Kilometer")
        case .fr: RunStrings(recordLongestRun: "Course la plus longue", recordFastestKilometer: "1 km le plus rapide")
        case .es: RunStrings(recordLongestRun: "Carrera más larga", recordFastestKilometer: "1 km más rápido")
        case .pl: RunStrings(recordLongestRun: "Najdłuższy bieg", recordFastestKilometer: "Najszybszy 1 km")
        }
    }

    public static var current: RunStrings { strings(.current) }
}
