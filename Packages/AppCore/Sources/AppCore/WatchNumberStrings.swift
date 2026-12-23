import Foundation

/// The screen with the watch's own estimates (`WatchNumber`). The errors come from
/// docs/research: Apple Watch VO2max (Lambe 2025, 2026), the 60 s heart rate recovery (Buchheit 2014), energy (Fuller 2020,
/// Lambe 2026) and stride length (Meingast 2025).
public struct WatchNumberStrings: Sendable {
    public let title: String
    public let subtitle: String
    public let empty: String
    public let footer: String
    public let name: @Sendable (WatchNumber) -> String
    /// How the number comes about and how far off it can be.
    public let note: @Sendable (WatchNumber) -> String
    let beats: String

    public func unit(_ number: WatchNumber) -> String {
        switch number {
        case .vo2max: "ml/kg/min"
        case .heartRateRecovery: beats
        case .activeEnergy: "kcal"
        case .strideLength: "m"
        }
    }

    public static var current: WatchNumberStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> WatchNumberStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    private static func pick(_ vo2max: String, _ recovery: String, _ energy: String, _ stride: String) -> @Sendable (WatchNumber) -> String {
        { number in
            switch number {
            case .vo2max: vo2max
            case .heartRateRecovery: recovery
            case .activeEnergy: energy
            case .strideLength: stride
            }
        }
    }

    private static let en = WatchNumberStrings(
        title: "Estimates from the watch",
        subtitle: "VO₂max, heart rate recovery, calories, stride",
        empty: "Nothing in Apple Health yet. VO₂max, recovery and stride appear after an outdoor run with the watch. If you have them in Health, check that Football Buddy may read them.",
        footer: "Estimates by the watch. Follow the trend, not a single number. They don't change your readiness or your load.",
        name: pick("VO₂max", "Heart rate recovery", "Active calories, whole day", "Running stride length"),
        note: pick("Reads about 6 lower than a lab test on average. Not measured from football.",
                   "How much your heart rate fell in the minute after a workout. Off by about 25 %, and it depends on how hard you finished.",
                   "The last whole day, without today: all your movement, not just the training. Can be far off for one person, most of all when walking.",
                   "From outdoor runs. Off by about 14 %, and longer when you run faster."),
        beats: "bpm")

    private static let cs = WatchNumberStrings(
        title: "Odhady z hodinek",
        subtitle: "VO₂max, pokles tepu, kalorie, krok",
        empty: "V Apple Zdraví zatím nic není. VO₂max, pokles tepu a délka kroku se objeví po venkovním běhu s hodinkami. Pokud je ve Zdraví máš, zkontroluj, že je Football Buddy smí číst.",
        footer: "Jsou to odhady hodinek. Sleduj vývoj, ne jedno číslo. Připravenost ani zátěž nemění.",
        name: pick("VO₂max", "Pokles tepu po tréninku", "Aktivní kalorie za celý den", "Délka běžeckého kroku"),
        note: pick("V průměru ukazuje asi o 6 méně než test v laboratoři. Z fotbalu se nepočítá.",
                   "O kolik klesl tep za minutu po tréninku. Chyba je asi 25 % a záleží na tom, jak ostrý byl konec.",
                   "Poslední celý den, bez dneška: všechen pohyb, nejen trénink. U jednoho člověka můžou být hodně vedle, nejvíc při chůzi.",
                   "Z venkovních běhů. Chyba je asi 14 % a v rychlejším běhu je krok delší."),
        beats: "tepů/min")

    private static let de = WatchNumberStrings(
        title: "Schätzungen der Uhr",
        subtitle: "VO₂max, Pulserholung, Kalorien, Schritt",
        empty: "In Apple Health ist noch nichts. VO₂max, Pulserholung und Schrittlänge erscheinen nach einem Lauf im Freien mit der Uhr. Wenn du sie in Health hast, prüfe, ob Football Buddy sie lesen darf.",
        footer: "Schätzungen der Uhr. Achte auf den Verlauf, nicht auf eine einzelne Zahl. Bereitschaft und Belastung ändern sie nicht.",
        name: pick("VO₂max", "Pulserholung", "Aktive Kalorien, ganzer Tag", "Schrittlänge beim Laufen"),
        note: pick("Zeigt im Schnitt etwa 6 weniger als ein Labortest. Aus Fußball wird sie nicht berechnet.",
                   "Wie stark dein Puls in der Minute nach dem Training gefallen ist. Etwa 25 % Abweichung, und es zählt, wie hart das Ende war.",
                   "Der letzte ganze Tag, ohne heute: deine ganze Bewegung, nicht nur das Training. Kann bei einer einzelnen Person weit danebenliegen, am meisten beim Gehen.",
                   "Aus Läufen im Freien. Etwa 14 % Abweichung, und bei schnellerem Lauf ist der Schritt länger."),
        beats: "bpm")

    private static let fr = WatchNumberStrings(
        title: "Estimations de la montre",
        subtitle: "VO₂max, baisse du pouls, calories, foulée",
        empty: "Rien dans Santé pour l’instant. La VO₂max, la baisse du pouls et la foulée apparaissent après une course en extérieur avec la montre. Si tu les as dans Santé, vérifie que Football Buddy peut les lire.",
        footer: "Ce sont des estimations de la montre. Regarde l’évolution, pas un seul chiffre. Elles ne changent ni ta disponibilité ni ta charge.",
        name: pick("VO₂max", "Baisse du pouls après l’effort", "Calories actives, journée entière", "Longueur de foulée"),
        note: pick("Affiche en moyenne environ 6 de moins qu’un test en laboratoire. N’est pas calculée au football.",
                   "La baisse de ton pouls dans la minute après la séance. Erreur d’environ 25 %, et tout dépend de l’intensité de la fin.",
                   "Le dernier jour entier, sans aujourd’hui : tous tes mouvements, pas seulement l’entraînement. Peut être très loin de la réalité pour une personne, surtout à la marche.",
                   "Courses en extérieur. Erreur d’environ 14 %, et la foulée s’allonge quand tu cours plus vite."),
        beats: "bpm")

    private static let es = WatchNumberStrings(
        title: "Estimaciones del reloj",
        subtitle: "VO₂max, bajada del pulso, calorías, zancada",
        empty: "Todavía no hay nada en Salud. El VO₂max, la bajada del pulso y la zancada aparecen tras una carrera al aire libre con el reloj. Si los tienes en Salud, comprueba que Football Buddy puede leerlos.",
        footer: "Son estimaciones del reloj. Fíjate en la evolución, no en un solo número. No cambian tu disposición ni tu carga.",
        name: pick("VO₂max", "Bajada del pulso tras el esfuerzo", "Calorías activas, día completo", "Longitud de zancada"),
        note: pick("De media marca unos 6 menos que una prueba de laboratorio. No se calcula con el fútbol.",
                   "Cuánto bajó tu pulso en el minuto después de la sesión. Error de un 25 %, y depende de lo fuerte que fue el final.",
                   "El último día completo, sin hoy: todo tu movimiento, no solo el entrenamiento. Puede fallar mucho en una persona concreta, sobre todo al caminar.",
                   "De carreras al aire libre. Error de un 14 %, y la zancada es más larga cuando corres más rápido."),
        beats: "ppm")

    private static let pl = WatchNumberStrings(
        title: "Szacunki z zegarka",
        subtitle: "VO₂max, spadek tętna, kalorie, krok",
        empty: "W Zdrowiu nic jeszcze nie ma. VO₂max, spadek tętna i długość kroku pojawią się po biegu na zewnątrz z zegarkiem. Jeśli masz je w Zdrowiu, sprawdź, czy Football Buddy może je odczytać.",
        footer: "To szacunki zegarka. Patrz na zmianę w czasie, nie na jedną liczbę. Nie zmieniają gotowości ani obciążenia.",
        name: pick("VO₂max", "Spadek tętna po treningu", "Aktywne kalorie, cały dzień", "Długość kroku w biegu"),
        note: pick("Średnio pokazuje około 6 mniej niż test w laboratorium. Nie jest liczone z piłki nożnej.",
                   "O ile spadło tętno w minutę po treningu. Błąd około 25 %, zależy też od tego, jak mocna była końcówka.",
                   "Ostatni cały dzień, bez dzisiejszego: cały twój ruch, nie tylko trening. U jednej osoby mogą się mocno mylić, najbardziej przy chodzeniu.",
                   "Z biegów na zewnątrz. Błąd około 14 %, a w szybszym biegu krok jest dłuższy."),
        beats: "ud./min")
}
