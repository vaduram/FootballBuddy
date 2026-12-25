import Foundation

/// The watch screen's captions and the iPhone screen that sets it up, in the six app languages.
public struct LiveScreenStrings: Sendable {
    public let title: String
    public let match: String
    public let training: String
    public let run: String
    public let shown: String
    public let hidden: String
    public let reset: String
    public let bigNumber: String
    public let preview: String
    public let add: String
    public let hide: String
    public let needsKicks: String
    public let turnOn: String
    public let info: String
    public let kicksInfo: String
    public let timeLeft: String
    public let distanceLeft: String
    public let caloriesLeft: String
    public let perKilometer: String
    public let zone: String
    public let periodClock: String
    public let periodClockCaption: String
    public let totalTime: String
    public let totalTimeCaption: String
    public let distance: String
    public let distanceCaption: String
    public let heartRate: String
    public let heartRateCaption: String
    public let speed: String
    public let speedCaption: String
    public let fastestSprint: String
    public let fastestSprintCaption: String
    public let topSpeed: String
    public let topSpeedCaption: String
    public let sprints: String
    public let sprintsCaption: String
    public let accelerations: String
    public let accelerationsCaption: String
    public let kicks: String
    public let kicksCaption: String
    public let averagePace: String
    public let averagePaceCaption: String
    public let averageSpeed: String
    public let averageSpeedCaption: String
    public let pace: String
    public let paceCaption: String
    public let calories: String
    public let caloriesCaption: String

    public static var current: LiveScreenStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> LiveScreenStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func kind(_ kind: LiveScreenKind) -> String {
        switch kind {
        case .match: match
        case .training: training
        case .run: run
        }
    }

    /// The full name, for the list on the iPhone and for VoiceOver.
    public func name(_ field: LiveField, in kind: LiveScreenKind) -> String {
        switch field {
        case .periodClock: periodClock
        case .totalTime: totalTime
        case .distance: distance
        case .heartRate: heartRate
        case .speed: speed
        case .topSpeed: kind == .run ? topSpeed : fastestSprint
        case .sprints: sprints
        case .accelerations: accelerations
        case .kicks: kicks
        case .average: kind == .run ? averagePace : averageSpeed
        case .pace: pace
        case .calories: calories
        }
    }

    /// The word or two under the number.
    public func caption(_ field: LiveField, in kind: LiveScreenKind) -> String {
        switch field {
        case .periodClock: periodClockCaption
        case .totalTime: totalTimeCaption
        case .distance: distanceCaption
        case .heartRate: heartRateCaption
        case .speed: speedCaption
        case .topSpeed: kind == .run ? topSpeedCaption : fastestSprintCaption
        case .sprints: sprintsCaption
        case .accelerations: accelerationsCaption
        case .kicks: kicksCaption
        case .average: kind == .run ? averagePaceCaption : averageSpeedCaption
        case .pace: paceCaption
        case .calories: caloriesCaption
        }
    }

    static let en = LiveScreenStrings(
        title: "Watch screen",
        match: "Match",
        training: "Training",
        run: "Run",
        shown: "Shown",
        hidden: "Hidden",
        reset: "Back to default",
        bigNumber: "Big number",
        preview: "Watch preview",
        add: "Add",
        hide: "Hide",
        needsKicks: "Kick counting is off",
        turnOn: "Turn on",
        info: "About",
        kicksInfo: "Only strong kicks, counted from wrist motion: an estimate. Needs Apple Watch Series 8, Ultra or newer. In a run step with a goal, the big number is what is left.",
        timeLeft: "time left",
        distanceLeft: "to go",
        caloriesLeft: "calories left",
        perKilometer: "per kilometre",
        zone: "zone",
        periodClock: "Elapsed time",
        periodClockCaption: "this half",
        totalTime: "Total time",
        totalTimeCaption: "total time",
        distance: "Distance",
        distanceCaption: "distance",
        heartRate: "Heart rate",
        heartRateCaption: "heart rate",
        speed: "Speed now",
        speedCaption: "speed now",
        fastestSprint: "Fastest sprint",
        fastestSprintCaption: "fastest sprint",
        topSpeed: "Top speed",
        topSpeedCaption: "top speed",
        sprints: "Sprints",
        sprintsCaption: "sprints",
        accelerations: "Accelerations",
        accelerationsCaption: "accelerations",
        kicks: "Kicks",
        kicksCaption: "kicks",
        averagePace: "Average pace",
        averagePaceCaption: "average pace",
        averageSpeed: "Average speed",
        averageSpeedCaption: "average speed",
        pace: "Pace now",
        paceCaption: "pace now",
        calories: "Calories",
        caloriesCaption: "calories")

    static let cs = LiveScreenStrings(
        title: "Displej hodinek",
        match: "Zápas",
        training: "Trénink",
        run: "Běh",
        shown: "Zobrazené",
        hidden: "Skryté",
        reset: "Obnovit výchozí",
        bigNumber: "Velké číslo",
        preview: "Náhled hodinek",
        add: "Přidat",
        hide: "Skrýt",
        needsKicks: "Počítání kopů je vypnuté",
        turnOn: "Zapnout",
        info: "Informace",
        kicksInfo: "Jen silné kopy, počítané z pohybu zápěstí: je to odhad. Potřebuje Apple Watch Series 8, Ultra nebo novější. V kroku běhu s cílem ukazuje velké číslo, co zbývá.",
        timeLeft: "zbývá času",
        distanceLeft: "do cíle",
        caloriesLeft: "zbývá kalorií",
        perKilometer: "na kilometr",
        zone: "zóna",
        periodClock: "Uplynulý čas",
        periodClockCaption: "v poločase",
        totalTime: "Celkový čas",
        totalTimeCaption: "celkem",
        distance: "Vzdálenost",
        distanceCaption: "vzdálenost",
        heartRate: "Tep",
        heartRateCaption: "tep",
        speed: "Rychlost teď",
        speedCaption: "rychlost teď",
        fastestSprint: "Nejrychlejší sprint",
        fastestSprintCaption: "nejrychlejší sprint",
        topSpeed: "Nejvyšší rychlost",
        topSpeedCaption: "nejvyšší rychlost",
        sprints: "Sprinty",
        sprintsCaption: "sprinty",
        accelerations: "Zrychlení",
        accelerationsCaption: "zrychlení",
        kicks: "Kopy",
        kicksCaption: "kopy",
        averagePace: "Průměrné tempo",
        averagePaceCaption: "průměrné tempo",
        averageSpeed: "Průměrná rychlost",
        averageSpeedCaption: "průměrná rychlost",
        pace: "Tempo teď",
        paceCaption: "tempo teď",
        calories: "Kalorie",
        caloriesCaption: "kalorie")

    static let de = LiveScreenStrings(
        title: "Uhr-Anzeige",
        match: "Spiel",
        training: "Training",
        run: "Lauf",
        shown: "Angezeigt",
        hidden: "Ausgeblendet",
        reset: "Standard wiederherstellen",
        bigNumber: "Große Zahl",
        preview: "Uhr-Vorschau",
        add: "Hinzufügen",
        hide: "Ausblenden",
        needsKicks: "Schusszählung ist aus",
        turnOn: "Einschalten",
        info: "Info",
        kicksInfo: "Nur harte Schüsse, aus der Handgelenkbewegung gezählt: eine Schätzung. Braucht Apple Watch Series 8, Ultra oder neuer. In einem Laufabschnitt mit Ziel zeigt die große Zahl den Rest.",
        timeLeft: "Restzeit",
        distanceLeft: "noch",
        caloriesLeft: "Rest-Kalorien",
        perKilometer: "pro Kilometer",
        zone: "Zone",
        periodClock: "Verstrichene Zeit",
        periodClockCaption: "Halbzeit-Uhr",
        totalTime: "Gesamtzeit",
        totalTimeCaption: "Gesamtzeit",
        distance: "Distanz",
        distanceCaption: "Distanz",
        heartRate: "Herzfrequenz",
        heartRateCaption: "Puls",
        speed: "Tempo jetzt (km/h)",
        speedCaption: "Speed jetzt",
        fastestSprint: "Schnellster Sprint",
        fastestSprintCaption: "schnellster Sprint",
        topSpeed: "Höchsttempo",
        topSpeedCaption: "Höchsttempo",
        sprints: "Sprints",
        sprintsCaption: "Sprints",
        accelerations: "Beschleunigungen",
        accelerationsCaption: "Antritte",
        kicks: "Schüsse",
        kicksCaption: "Schüsse",
        averagePace: "Durchschnittspace",
        averagePaceCaption: "Schnitt-Pace",
        averageSpeed: "Durchschnittstempo",
        averageSpeedCaption: "Schnitt",
        pace: "Pace jetzt",
        paceCaption: "Pace jetzt",
        calories: "Kalorien",
        caloriesCaption: "Kalorien")

    static let fr = LiveScreenStrings(
        title: "Écran de la montre",
        match: "Match",
        training: "Entraînement",
        run: "Course",
        shown: "Affichés",
        hidden: "Masqués",
        reset: "Revenir par défaut",
        bigNumber: "Grand chiffre",
        preview: "Aperçu de la montre",
        add: "Ajouter",
        hide: "Masquer",
        needsKicks: "Comptage des frappes désactivé",
        turnOn: "Activer",
        info: "Infos",
        kicksInfo: "Seulement les frappes fortes, comptées d’après le mouvement du poignet : une estimation. Nécessite une Apple Watch Series 8, Ultra ou plus récente. Dans une étape de course avec objectif, le grand chiffre montre ce qui reste.",
        timeLeft: "temps restant",
        distanceLeft: "restant",
        caloriesLeft: "calories restantes",
        perKilometer: "par kilomètre",
        zone: "zone",
        periodClock: "Temps écoulé",
        periodClockCaption: "mi-temps",
        totalTime: "Temps total",
        totalTimeCaption: "temps total",
        distance: "Distance",
        distanceCaption: "distance",
        heartRate: "Fréquence cardiaque",
        heartRateCaption: "cardio",
        speed: "Vitesse actuelle",
        speedCaption: "vitesse",
        fastestSprint: "Sprint le plus rapide",
        fastestSprintCaption: "meilleur sprint",
        topSpeed: "Vitesse max",
        topSpeedCaption: "vitesse max",
        sprints: "Sprints",
        sprintsCaption: "sprints",
        accelerations: "Accélérations",
        accelerationsCaption: "accélérations",
        kicks: "Frappes",
        kicksCaption: "frappes",
        averagePace: "Allure moyenne",
        averagePaceCaption: "allure moyenne",
        averageSpeed: "Vitesse moyenne",
        averageSpeedCaption: "vitesse moyenne",
        pace: "Allure actuelle",
        paceCaption: "allure",
        calories: "Calories",
        caloriesCaption: "calories")

    static let es = LiveScreenStrings(
        title: "Pantalla del reloj",
        match: "Partido",
        training: "Entreno",
        run: "Carrera",
        shown: "Visibles",
        hidden: "Ocultos",
        reset: "Volver al original",
        bigNumber: "Número grande",
        preview: "Vista previa del reloj",
        add: "Añadir",
        hide: "Ocultar",
        needsKicks: "El recuento de golpeos está apagado",
        turnOn: "Activar",
        info: "Información",
        kicksInfo: "Solo golpeos fuertes, contados por el movimiento de la muñeca: es una estimación. Necesita Apple Watch Series 8, Ultra o posterior. En un paso de carrera con objetivo, el número grande es lo que falta.",
        timeLeft: "tiempo restante",
        distanceLeft: "faltan",
        caloriesLeft: "calorías restantes",
        perKilometer: "por kilómetro",
        zone: "zona",
        periodClock: "Tiempo transcurrido",
        periodClockCaption: "esta parte",
        totalTime: "Tiempo total",
        totalTimeCaption: "tiempo total",
        distance: "Distancia",
        distanceCaption: "distancia",
        heartRate: "Frecuencia cardiaca",
        heartRateCaption: "pulso",
        speed: "Velocidad actual",
        speedCaption: "velocidad",
        fastestSprint: "Sprint más rápido",
        fastestSprintCaption: "mejor sprint",
        topSpeed: "Velocidad máxima",
        topSpeedCaption: "velocidad máxima",
        sprints: "Sprints",
        sprintsCaption: "sprints",
        accelerations: "Aceleraciones",
        accelerationsCaption: "aceleraciones",
        kicks: "Golpeos",
        kicksCaption: "golpeos",
        averagePace: "Ritmo medio",
        averagePaceCaption: "ritmo medio",
        averageSpeed: "Velocidad media",
        averageSpeedCaption: "velocidad media",
        pace: "Ritmo actual",
        paceCaption: "ritmo",
        calories: "Calorías",
        caloriesCaption: "calorías")

    static let pl = LiveScreenStrings(
        title: "Ekran zegarka",
        match: "Mecz",
        training: "Trening",
        run: "Bieg",
        shown: "Widoczne",
        hidden: "Ukryte",
        reset: "Przywróć domyślne",
        bigNumber: "Duża liczba",
        preview: "Podgląd zegarka",
        add: "Dodaj",
        hide: "Ukryj",
        needsKicks: "Liczenie kopnięć jest wyłączone",
        turnOn: "Włącz",
        info: "Informacje",
        kicksInfo: "Tylko mocne kopnięcia, liczone z ruchu nadgarstka: to szacunek. Wymaga Apple Watch Series 8, Ultra lub nowszego. Na etapie biegu z celem duża liczba pokazuje, ile zostało.",
        timeLeft: "zostało czasu",
        distanceLeft: "do celu",
        caloriesLeft: "zostało kalorii",
        perKilometer: "na kilometr",
        zone: "strefa",
        periodClock: "Upływający czas",
        periodClockCaption: "w połowie",
        totalTime: "Czas całkowity",
        totalTimeCaption: "łącznie",
        distance: "Dystans",
        distanceCaption: "dystans",
        heartRate: "Tętno",
        heartRateCaption: "tętno",
        speed: "Prędkość teraz",
        speedCaption: "prędkość",
        fastestSprint: "Najszybszy sprint",
        fastestSprintCaption: "najszybszy sprint",
        topSpeed: "Prędkość maksymalna",
        topSpeedCaption: "maks. prędkość",
        sprints: "Sprinty",
        sprintsCaption: "sprinty",
        accelerations: "Przyspieszenia",
        accelerationsCaption: "przyspieszenia",
        kicks: "Kopnięcia",
        kicksCaption: "kopnięcia",
        averagePace: "Średnie tempo",
        averagePaceCaption: "średnie tempo",
        averageSpeed: "Średnia prędkość",
        averageSpeedCaption: "średnia prędkość",
        pace: "Tempo teraz",
        paceCaption: "tempo teraz",
        calories: "Kalorie",
        caloriesCaption: "kalorie")
}
