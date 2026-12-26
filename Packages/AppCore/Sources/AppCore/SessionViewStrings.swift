import Foundation

/// Texts of the sessions list and of a session's detail screens, in the six app languages.
public struct SessionViewStrings: Sendable {
    public let monthMatches: @Sendable (Int) -> String
    public let monthTrainings: @Sendable (Int) -> String
    public let monthRuns: @Sendable (Int) -> String
    public let monthGym: @Sendable (Int) -> String
    public let monthOther: @Sendable (Int) -> String
    /// The empty sessions list: its sentence and its button.
    public let firstMatch: String
    public let howToRecord: String
    /// Under the sprint axis before a bar is tapped.
    public let tapSprint: String

    public static var current: SessionViewStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> SessionViewStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    /// The month's totals in one line: matches, trainings, the rows that are neither (named when they are all of one
    /// kind) and the distance, as the caller formats it.
    public func monthTotals(_ month: SessionMonth, distance: String?) -> String {
        var parts: [String] = []
        if month.matches > 0 { parts.append(monthMatches(month.matches)) }
        if month.trainings > 0 { parts.append(monthTrainings(month.trainings)) }
        let rest = [(month.runs, monthRuns), (month.gym, monthGym), (month.other, monthOther)].filter { $0.0 > 0 }
        if rest.count == 1 {
            parts.append(rest[0].1(rest[0].0))
        } else if rest.count > 1 {
            parts.append(monthOther(rest.reduce(0) { $0 + $1.0 }))
        }
        if let distance { parts.append(distance) }
        return parts.joined(separator: ", ")
    }

    static let en = SessionViewStrings(
        monthMatches: { n in "\(n) \(n == 1 ? "match" : "matches")" },
        monthTrainings: { n in "\(n) \(n == 1 ? "training" : "trainings")" },
        monthRuns: { n in "\(n) \(n == 1 ? "run" : "runs")" },
        monthGym: { n in "\(n) gym" },
        monthOther: { n in "\(n) other" },
        firstMatch: "Your first match will show up here",
        howToRecord: "How to record it on the watch",
        tapSprint: "Tap a sprint for its length"
    )

    static let cs = SessionViewStrings(
        monthMatches: { n in "\(n) \(czechPlural(n, one: "zápas", few: "zápasy", many: "zápasů"))" },
        monthTrainings: { n in "\(n) \(czechPlural(n, one: "trénink", few: "tréninky", many: "tréninků"))" },
        monthRuns: { n in "\(n) \(czechPlural(n, one: "běh", few: "běhy", many: "běhů"))" },
        monthGym: { n in "\(n)× posilovna" },
        monthOther: { n in "\(n) \(czechPlural(n, one: "jiná", few: "jiné", many: "jiných"))" },
        firstMatch: "Tady bude tvůj první zápas",
        howToRecord: "Jak ho nahrát na hodinkách",
        tapSprint: "Klepni na sprint a uvidíš délku"
    )

    static let de = SessionViewStrings(
        monthMatches: { n in "\(n) \(n == 1 ? "Spiel" : "Spiele")" },
        monthTrainings: { n in "\(n) \(n == 1 ? "Training" : "Trainings")" },
        monthRuns: { n in "\(n) \(n == 1 ? "Lauf" : "Läufe")" },
        monthGym: { n in "\(n)× Kraftraum" },
        monthOther: { n in "\(n) \(n == 1 ? "weitere Einheit" : "weitere Einheiten")" },
        firstMatch: "Hier erscheint dein erstes Spiel",
        howToRecord: "So nimmst du es mit der Uhr auf",
        tapSprint: "Tippe einen Sprint an, um die Länge zu sehen"
    )

    static let fr = SessionViewStrings(
        monthMatches: { n in "\(n) \(n == 1 ? "match" : "matchs")" },
        monthTrainings: { n in "\(n) \(n == 1 ? "entraînement" : "entraînements")" },
        monthRuns: { n in "\(n) \(n == 1 ? "course" : "courses")" },
        monthGym: { n in "\(n)× muscu" },
        monthOther: { n in "\(n) \(n == 1 ? "autre" : "autres")" },
        firstMatch: "Ton premier match apparaîtra ici",
        howToRecord: "Comment l’enregistrer sur la montre",
        tapSprint: "Touche un sprint pour voir sa longueur"
    )

    static let es = SessionViewStrings(
        monthMatches: { n in "\(n) \(n == 1 ? "partido" : "partidos")" },
        monthTrainings: { n in "\(n) \(n == 1 ? "entrenamiento" : "entrenamientos")" },
        monthRuns: { n in "\(n) \(n == 1 ? "carrera" : "carreras")" },
        monthGym: { n in "\(n)× gimnasio" },
        monthOther: { n in "\(n) \(n == 1 ? "otra" : "otras")" },
        firstMatch: "Aquí aparecerá tu primer partido",
        howToRecord: "Cómo grabarlo en el reloj",
        tapSprint: "Toca un sprint para ver su longitud"
    )

    static let pl = SessionViewStrings(
        monthMatches: { n in "\(n) \(slavicPlural(n, one: "mecz", few: "mecze", many: "meczów"))" },
        monthTrainings: { n in "\(n) \(slavicPlural(n, one: "trening", few: "treningi", many: "treningów"))" },
        monthRuns: { n in "\(n) \(slavicPlural(n, one: "bieg", few: "biegi", many: "biegów"))" },
        monthGym: { n in "\(n)× siłownia" },
        monthOther: { n in "\(n) \(slavicPlural(n, one: "inna", few: "inne", many: "innych"))" },
        firstMatch: "Tu pojawi się twój pierwszy mecz",
        howToRecord: "Jak nagrać go na zegarku",
        tapSprint: "Stuknij sprint, aby zobaczyć długość"
    )
}
