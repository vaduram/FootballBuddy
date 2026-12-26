import Foundation

/// Texts of the Form tab's two halves; adding a field forces every language to fill it in.
public struct FormStrings: Sendable {
    public let football: String
    public let body: String
    public let lastFourWeeks: String
    public let comparedNote: String
    public let matches: String
    public let trainings: String
    public let before: @Sendable (Int) -> String
    public let playMore: String
    public let playSame: String
    public let playLess: String
    public let trainMore: String
    public let trainSame: String
    public let trainLess: String
    public let nothingRecent: String
    public let learning: String
    public let bodyUsual: String
    public let bodyOff: String
    public let bodyNoData: String

    public static var current: FormStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> FormStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }
}

extension FormStrings {
    static let en = FormStrings(
        football: "Football",
        body: "Body",
        lastFourWeeks: "Last 4 weeks",
        comparedNote: "Matches and trainings of the last 4 weeks are compared with the 4 weeks before.",
        matches: "Matches",
        trainings: "Trainings",
        before: { n in "before \(n)" },
        playMore: "You play more",
        playSame: "You play as much",
        playLess: "You play less",
        trainMore: "you train more",
        trainSame: "you train as much",
        trainLess: "you train less",
        nothingRecent: "Nothing recorded in 4 weeks",
        learning: "Still learning your usual",
        bodyUsual: "Within your usual",
        bodyOff: "Something is off your usual",
        bodyNoData: "No recent sleep or heart data"
    )

    static let cs = FormStrings(
        football: "Fotbal",
        body: "Tělo",
        lastFourWeeks: "Poslední 4 týdny",
        comparedNote: "Zápasy a tréninky za poslední 4 týdny se porovnávají se 4 týdny předtím.",
        matches: "Zápasy",
        trainings: "Tréninky",
        before: { n in "předtím \(n)" },
        playMore: "Hraješ víc",
        playSame: "Hraješ stejně",
        playLess: "Hraješ méně",
        trainMore: "trénuješ víc",
        trainSame: "trénuješ stejně",
        trainLess: "trénuješ méně",
        nothingRecent: "Za 4 týdny nic nenahráno",
        learning: "Zatím poznávám, co je u tebe obvyklé",
        bodyUsual: "V tvém obvyklém",
        bodyOff: "Něco je mimo tvé obvyklé",
        bodyNoData: "Žádné čerstvé údaje o spánku a tepu"
    )

    static let de = FormStrings(
        football: "Fußball",
        body: "Körper",
        lastFourWeeks: "Letzte 4 Wochen",
        comparedNote: "Spiele und Trainings der letzten 4 Wochen werden mit den 4 Wochen davor verglichen.",
        matches: "Spiele",
        trainings: "Trainings",
        before: { n in "davor \(n)" },
        playMore: "Du spielst mehr",
        playSame: "Du spielst gleich viel",
        playLess: "Du spielst weniger",
        trainMore: "trainierst mehr",
        trainSame: "trainierst gleich viel",
        trainLess: "trainierst weniger",
        nothingRecent: "In 4 Wochen nichts aufgezeichnet",
        learning: "Dein üblicher Wert wird noch gelernt",
        bodyUsual: "In deinem üblichen Bereich",
        bodyOff: "Etwas weicht vom Üblichen ab",
        bodyNoData: "Keine aktuellen Schlaf- oder Pulsdaten"
    )

    static let fr = FormStrings(
        football: "Football",
        body: "Corps",
        lastFourWeeks: "4 dernières semaines",
        comparedNote: "Les matchs et les entraînements des 4 dernières semaines sont comparés aux 4 semaines précédentes.",
        matches: "Matchs",
        trainings: "Entraînements",
        before: { n in "avant : \(n)" },
        playMore: "Tu joues plus",
        playSame: "Tu joues autant",
        playLess: "Tu joues moins",
        trainMore: "tu t’entraînes plus",
        trainSame: "tu t’entraînes autant",
        trainLess: "tu t’entraînes moins",
        nothingRecent: "Rien d’enregistré en 4 semaines",
        learning: "J’apprends encore tes habitudes",
        bodyUsual: "Dans ta plage habituelle",
        bodyOff: "Quelque chose sort de l’habituel",
        bodyNoData: "Pas de données récentes de sommeil ou de pouls"
    )

    static let es = FormStrings(
        football: "Fútbol",
        body: "Cuerpo",
        lastFourWeeks: "Últimas 4 semanas",
        comparedNote: "Los partidos y entrenamientos de las últimas 4 semanas se comparan con las 4 anteriores.",
        matches: "Partidos",
        trainings: "Entrenamientos",
        before: { n in "antes \(n)" },
        playMore: "Juegas más",
        playSame: "Juegas igual",
        playLess: "Juegas menos",
        trainMore: "entrenas más",
        trainSame: "entrenas igual",
        trainLess: "entrenas menos",
        nothingRecent: "Nada registrado en 4 semanas",
        learning: "Todavía aprendo qué es habitual en ti",
        bodyUsual: "Dentro de lo habitual",
        bodyOff: "Algo se sale de lo habitual",
        bodyNoData: "Sin datos recientes de sueño ni pulso"
    )

    static let pl = FormStrings(
        football: "Piłka",
        body: "Ciało",
        lastFourWeeks: "Ostatnie 4 tygodnie",
        comparedNote: "Mecze i treningi z ostatnich 4 tygodni są porównywane z 4 tygodniami wcześniej.",
        matches: "Mecze",
        trainings: "Treningi",
        before: { n in "wcześniej \(n)" },
        playMore: "Grasz więcej",
        playSame: "Grasz tyle samo",
        playLess: "Grasz mniej",
        trainMore: "trenujesz więcej",
        trainSame: "trenujesz tyle samo",
        trainLess: "trenujesz mniej",
        nothingRecent: "Od 4 tygodni nic nie zapisano",
        learning: "Jeszcze poznaję, co jest u ciebie typowe",
        bodyUsual: "W twoim zwykłym zakresie",
        bodyOff: "Coś odbiega od twojej normy",
        bodyNoData: "Brak świeżych danych o śnie i tętnie"
    )
}
