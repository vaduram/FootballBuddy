import Foundation

/// The Personal records screen by area (`RecordBook`).
public struct RecordStrings: Sendable {
    public let areaTitle: @Sendable (RecordArea) -> String
    /// Nothing recorded in the area yet.
    public let empty: @Sendable (RecordArea) -> String
    let mostAccelerations, longestPlayed, longestTraining, highestLoad, highestHeartRate, mostGoals, mostAssists: String
    let mostInWeek, week, matchesIncluded: String
    let longestRunTime, bestPace, mostKilometersInWeek: String
    let mostSets, longestGym: String
    let longestSleep, bestSleepWeek, nightsInRow, mostDeep, mostREM: String
    let reps, nights: @Sendable (Int) -> String
    /// "Before: 30.8 km/h, 3 Nov".
    public let before: @Sendable (_ value: String, _ day: String) -> String
    public let new: String
    /// What VoiceOver calls the staircase of earlier records.
    public let grew: String
    public let gymNote: String
    public let sleepNote: String

    public static var current: RecordStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> RecordStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    private static func pick(_ match: String, _ training: String, _ run: String, _ gym: String,
                             _ sleep: String) -> @Sendable (RecordArea) -> String {
        { area in
            switch area {
            case .match: match
            case .training: training
            case .run: run
            case .gym: gym
            case .sleep: sleep
            }
        }
    }

    private static let en = RecordStrings(
        areaTitle: pick("Matches", "Training", "Runs", "Gym", "Sleep"),
        empty: pick("Records appear after your first recorded match.", "Records appear after your first recorded training.",
                    "Records appear after your first run.", "Records appear after your first gym session.",
                    "Records appear once Apple Health has a night of sleep."),
        mostAccelerations: "Most accelerations", longestPlayed: "Longest time played", longestTraining: "Longest training",
        highestLoad: "Highest load", highestHeartRate: "Highest heart rate", mostGoals: "Most goals", mostAssists: "Most assists",
        mostInWeek: "Most in one week", week: "Week from this day", matchesIncluded: "Matches included",
        longestRunTime: "Longest time running", bestPace: "Best average pace, 5 km or more", mostKilometersInWeek: "Most kilometres in a week",
        mostSets: "Most sets in a session", longestGym: "Longest session",
        longestSleep: "Longest sleep", bestSleepWeek: "Best 7-night average", nightsInRow: "Nights in a row with 7 h or more",
        mostDeep: "Most deep sleep", mostREM: "Most REM sleep",
        reps: { "\($0) \(simplePlural($0, "rep", "reps"))" }, nights: { "\($0) \(simplePlural($0, "night", "nights"))" },
        before: { "Before: \($0), \($1)" }, new: "New",
        grew: "How the record grew",
        gymNote: "Dumbbell weights are per hand. Tap an exercise for its history.",
        sleepNote: "The last 12 months. The watch estimates the stages, and more of one stage is not a goal in itself.")

    private static let cs = RecordStrings(
        areaTitle: pick("Zápasy", "Tréninky", "Běhy", "Gym", "Spánek"),
        empty: pick("Rekordy se objeví po prvním zaznamenaném zápase.", "Rekordy se objeví po prvním zaznamenaném tréninku.",
                    "Rekordy se objeví po prvním běhu.", "Rekordy se objeví po prvním cvičení v gymu.",
                    "Rekordy se objeví, až bude v Apple Zdraví první noc."),
        mostAccelerations: "Nejvíc zrychlení", longestPlayed: "Nejdelší doba hry", longestTraining: "Nejdelší trénink",
        highestLoad: "Nejvyšší zátěž", highestHeartRate: "Nejvyšší tep", mostGoals: "Nejvíc gólů", mostAssists: "Nejvíc asistencí",
        mostInWeek: "Nejvíc za týden", week: "Týden od tohoto dne", matchesIncluded: "Včetně zápasů",
        longestRunTime: "Nejdelší doba běhu", bestPace: "Nejlepší průměrné tempo od 5 km", mostKilometersInWeek: "Nejvíc kilometrů za týden",
        mostSets: "Nejvíc sérií za cvičení", longestGym: "Nejdelší cvičení",
        longestSleep: "Nejdelší spánek", bestSleepWeek: "Nejlepší průměr za 7 nocí", nightsInRow: "Nocí v řadě se 7 h a víc",
        mostDeep: "Nejvíc hlubokého spánku", mostREM: "Nejvíc REM spánku",
        reps: { "\($0) opakování" }, nights: { "\($0) \(czechPlural($0, one: "noc", few: "noci", many: "nocí"))" },
        before: { "Předtím: \($0), \($1)" }, new: "Nový",
        grew: "Jak rostl rekord",
        gymNote: "Váha jednoruček je na jednu ruku. Klepnutím na cvik otevřeš jeho historii.",
        sleepNote: "Posledních 12 měsíců. Fáze hodinky odhadují a víc jedné fáze není samo o sobě cíl.")

    private static let de = RecordStrings(
        areaTitle: pick("Spiele", "Training", "Läufe", "Gym", "Schlaf"),
        empty: pick("Rekorde erscheinen nach deinem ersten aufgezeichneten Spiel.", "Rekorde erscheinen nach deinem ersten aufgezeichneten Training.",
                    "Rekorde erscheinen nach deinem ersten Lauf.", "Rekorde erscheinen nach deiner ersten Gym-Einheit.",
                    "Rekorde erscheinen, sobald Apple Health eine Nacht enthält."),
        mostAccelerations: "Meiste Beschleunigungen", longestPlayed: "Längste Spielzeit", longestTraining: "Längstes Training",
        highestLoad: "Höchste Belastung", highestHeartRate: "Höchster Puls", mostGoals: "Meiste Tore", mostAssists: "Meiste Vorlagen",
        mostInWeek: "Meiste in einer Woche", week: "Woche ab diesem Tag", matchesIncluded: "Spiele eingerechnet",
        longestRunTime: "Längste Laufzeit", bestPace: "Bestes Durchschnittstempo ab 5 km", mostKilometersInWeek: "Meiste Kilometer in einer Woche",
        mostSets: "Meiste Sätze in einer Einheit", longestGym: "Längste Einheit",
        longestSleep: "Längster Schlaf", bestSleepWeek: "Bester Schnitt über 7 Nächte", nightsInRow: "Nächte in Folge mit 7 h oder mehr",
        mostDeep: "Meister Tiefschlaf", mostREM: "Meister REM-Schlaf",
        reps: { "\($0) Wdh." }, nights: { "\($0) \(simplePlural($0, "Nacht", "Nächte"))" },
        before: { "Davor: \($0), \($1)" }, new: "Neu",
        grew: "So wuchs der Rekord",
        gymNote: "Kurzhantelgewichte gelten pro Hand. Tippe auf eine Übung, um ihren Verlauf zu sehen.",
        sleepNote: "Die letzten 12 Monate. Die Uhr schätzt die Phasen, und mehr von einer Phase ist kein Ziel an sich.")

    private static let fr = RecordStrings(
        areaTitle: pick("Matchs", "Entraînements", "Courses", "Gym", "Sommeil"),
        empty: pick("Les records apparaissent après ton premier match enregistré.", "Les records apparaissent après ton premier entraînement enregistré.",
                    "Les records apparaissent après ta première course.", "Les records apparaissent après ta première séance de gym.",
                    "Les records apparaissent dès qu’Apple Santé contient une nuit."),
        mostAccelerations: "Le plus d’accélérations", longestPlayed: "Temps de jeu le plus long", longestTraining: "Entraînement le plus long",
        highestLoad: "Charge la plus élevée", highestHeartRate: "Fréquence cardiaque la plus élevée", mostGoals: "Le plus de buts",
        mostAssists: "Le plus de passes décisives",
        mostInWeek: "Le plus en une semaine", week: "Semaine à partir de ce jour", matchesIncluded: "Matchs compris",
        longestRunTime: "Temps de course le plus long", bestPace: "Meilleure allure moyenne, 5 km ou plus", mostKilometersInWeek: "Le plus de kilomètres en une semaine",
        mostSets: "Le plus de séries en une séance", longestGym: "Séance la plus longue",
        longestSleep: "Sommeil le plus long", bestSleepWeek: "Meilleure moyenne sur 7 nuits", nightsInRow: "Nuits de suite avec 7 h ou plus",
        mostDeep: "Le plus de sommeil profond", mostREM: "Le plus de sommeil paradoxal",
        reps: { "\($0) rép." }, nights: { "\($0) \(frenchPlural($0, "nuit", "nuits"))" },
        before: { "Avant : \($0), \($1)" }, new: "Nouveau",
        grew: "Comment le record a progressé",
        gymNote: "La charge des haltères est par main. Touche un exercice pour voir son historique.",
        sleepNote: "Les 12 derniers mois. La montre estime les phases, et plus d’une phase n’est pas un but en soi.")

    private static let es = RecordStrings(
        areaTitle: pick("Partidos", "Entrenamientos", "Carreras", "Gym", "Sueño"),
        empty: pick("Los récords aparecen tras tu primer partido grabado.", "Los récords aparecen tras tu primer entrenamiento grabado.",
                    "Los récords aparecen tras tu primera carrera.", "Los récords aparecen tras tu primera sesión de gym.",
                    "Los récords aparecen cuando Apple Salud tenga una noche."),
        mostAccelerations: "Más aceleraciones", longestPlayed: "Más tiempo jugado", longestTraining: "Entrenamiento más largo",
        highestLoad: "Mayor carga", highestHeartRate: "Frecuencia cardiaca más alta", mostGoals: "Más goles", mostAssists: "Más asistencias",
        mostInWeek: "Más en una semana", week: "Semana desde este día", matchesIncluded: "Partidos incluidos",
        longestRunTime: "Más tiempo corriendo", bestPace: "Mejor ritmo medio, 5 km o más", mostKilometersInWeek: "Más kilómetros en una semana",
        mostSets: "Más series en una sesión", longestGym: "Sesión más larga",
        longestSleep: "Sueño más largo", bestSleepWeek: "Mejor media de 7 noches", nightsInRow: "Noches seguidas con 7 h o más",
        mostDeep: "Más sueño profundo", mostREM: "Más sueño REM",
        reps: { "\($0) rep." }, nights: { "\($0) \(simplePlural($0, "noche", "noches"))" },
        before: { "Antes: \($0), \($1)" }, new: "Nuevo",
        grew: "Cómo creció el récord",
        gymNote: "El peso de las mancuernas es por mano. Toca un ejercicio para ver su historial.",
        sleepNote: "Los últimos 12 meses. El reloj estima las fases, y más de una fase no es un objetivo en sí.")

    private static let pl = RecordStrings(
        areaTitle: pick("Mecze", "Treningi", "Biegi", "Gym", "Sen"),
        empty: pick("Rekordy pojawią się po pierwszym nagranym meczu.", "Rekordy pojawią się po pierwszym nagranym treningu.",
                    "Rekordy pojawią się po pierwszym biegu.", "Rekordy pojawią się po pierwszej sesji na siłowni.",
                    "Rekordy pojawią się, gdy w Apple Zdrowie będzie pierwsza noc."),
        mostAccelerations: "Najwięcej przyspieszeń", longestPlayed: "Najdłuższy czas gry", longestTraining: "Najdłuższy trening",
        highestLoad: "Najwyższe obciążenie", highestHeartRate: "Najwyższe tętno", mostGoals: "Najwięcej goli", mostAssists: "Najwięcej asyst",
        mostInWeek: "Najwięcej w tygodniu", week: "Tydzień od tego dnia", matchesIncluded: "Razem z meczami",
        longestRunTime: "Najdłuższy czas biegu", bestPace: "Najlepsze średnie tempo od 5 km", mostKilometersInWeek: "Najwięcej kilometrów w tygodniu",
        mostSets: "Najwięcej serii w sesji", longestGym: "Najdłuższa sesja",
        longestSleep: "Najdłuższy sen", bestSleepWeek: "Najlepsza średnia z 7 nocy", nightsInRow: "Noce z rzędu z 7 h lub więcej",
        mostDeep: "Najwięcej snu głębokiego", mostREM: "Najwięcej snu REM",
        reps: { "\($0) powt." }, nights: { "\($0) \(slavicPlural($0, one: "noc", few: "noce", many: "nocy"))" },
        before: { "Wcześniej: \($0), \($1)" }, new: "Nowy",
        grew: "Jak rósł rekord",
        gymNote: "Ciężar hantli jest na jedną rękę. Dotknij ćwiczenia, aby zobaczyć jego historię.",
        sleepNote: "Ostatnie 12 miesięcy. Zegarek szacuje fazy, a więcej jednej fazy nie jest celem samym w sobie.")
}
