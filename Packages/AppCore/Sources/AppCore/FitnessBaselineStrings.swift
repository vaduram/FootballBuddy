import Foundation

/// The fitness test's invitation on Today and the starting point on the Fitness test screen.
public struct FitnessBaselineStrings: Sendable {
    public let firstTitle: String
    public let firstBody: String
    public let againTitle: String
    /// The time since the last test, from `FitnessStrings.period`.
    public let againBody: @Sendable (_ period: String) -> String
    public let effort: String
    public let health: String
    public let whereToStart: String
    public let how: String
    public let close: String
    public let baselineTitle: String
    public let baselineOnly: String
    public let sinceFirst: String

    public static var current: FitnessBaselineStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> FitnessBaselineStrings {
        switch language {
        case .en: en
        case .cs: cs
        case .de: de
        case .fr: fr
        case .es: es
        case .pl: pl
        }
    }

    private static let en = FitnessBaselineStrings(
        firstTitle: "Find your starting point",
        firstBody: "A fitness test now gives you a number to compare with later: your heart rate at the same running speed. It gets lower as you get fitter.",
        againTitle: "Time to test again",
        againBody: { "Your last fitness test was \($0) ago. Run it again in the same way and see what has changed." },
        effort: "About 25 minutes with the warm-up: three 3-minute runs at 10, 11 and 12 km/h. If a run is too fast for you, end the test; the finished ones still count.",
        health: "Only when you are healthy and rested.",
        whereToStart: "On your watch: Football Buddy → Fitness test → Submax run.",
        how: "How the test works",
        close: "Not now",
        baselineTitle: "Your starting point",
        baselineOnly: "This is where you start, not a grade. Later tests are compared with it.",
        sinceFirst: "Since your first test"
    )

    private static let cs = FitnessBaselineStrings(
        firstTitle: "Zjisti, jak na tom jsi",
        firstBody: "Kondiční test ti teď dá číslo, se kterým se pak budeš srovnávat: tvůj tep při stejné rychlosti běhu. Jak se kondice zlepšuje, tep klesá.",
        againTitle: "Je čas na další test",
        againBody: { "Od posledního kondičního testu uplynulo: \($0). Zopakuj ho za stejných podmínek a uvidíš, co se změnilo." },
        effort: "Asi 25 minut i s rozcvičkou: tři běhy po 3 minutách rychlostí 10, 11 a 12 km/h. Když je na tebe některý moc rychlý, test ukonči, dokončené se počítají.",
        health: "Jen když jsi ve zdraví a po odpočinku.",
        whereToStart: "Na hodinkách: Football Buddy → Kondiční test → Submaximální běh.",
        how: "Jak test probíhá",
        close: "Teď ne",
        baselineTitle: "Tvůj výchozí bod",
        baselineOnly: "Odtud začínáš, není to známka. Další testy se srovnají s tímhle.",
        sinceFirst: "Od prvního testu"
    )

    private static let de = FitnessBaselineStrings(
        firstTitle: "Finde deinen Ausgangspunkt",
        firstBody: "Ein Fitnesstest gibt dir jetzt einen Wert zum späteren Vergleich: deinen Puls bei gleichem Lauftempo. Er sinkt, wenn du fitter wirst.",
        againTitle: "Zeit für den nächsten Test",
        againBody: { "Seit deinem letzten Fitnesstest sind \($0) vergangen. Wiederhole ihn unter gleichen Bedingungen und sieh, was sich geändert hat." },
        effort: "Etwa 25 Minuten mit Aufwärmen: drei Läufe von je 3 Minuten bei 10, 11 und 12 km/h. Ist dir ein Lauf zu schnell, beende den Test; die beendeten zählen trotzdem.",
        health: "Nur wenn du gesund und ausgeruht bist.",
        whereToStart: "Auf der Uhr: Football Buddy → Fitnesstest → Submaximaler Lauf.",
        how: "So läuft der Test ab",
        close: "Nicht jetzt",
        baselineTitle: "Dein Ausgangspunkt",
        baselineOnly: "Hier fängst du an, das ist keine Note. Spätere Tests werden damit verglichen.",
        sinceFirst: "Seit deinem ersten Test"
    )

    private static let fr = FitnessBaselineStrings(
        firstTitle: "Trouve ton point de départ",
        firstBody: "Un test physique te donne maintenant une valeur à comparer plus tard : ta fréquence cardiaque à la même vitesse de course. Elle baisse quand ta forme s'améliore.",
        againTitle: "C'est le moment de refaire le test",
        againBody: { "Ton dernier test physique date d'il y a \($0). Refais-le dans les mêmes conditions et vois ce qui a changé." },
        effort: "Environ 25 minutes avec l'échauffement : trois courses de 3 minutes à 10, 11 et 12 km/h. Si l'une est trop rapide pour toi, arrête le test ; celles que tu as terminées comptent.",
        health: "Seulement si tu es en bonne santé et après du repos.",
        whereToStart: "Sur ta montre : Football Buddy → Test physique → Course sous-maximale.",
        how: "Comment se passe le test",
        close: "Pas maintenant",
        baselineTitle: "Ton point de départ",
        baselineOnly: "C'est ici que tu commences, ce n'est pas une note. Les prochains tests y seront comparés.",
        sinceFirst: "Depuis ton premier test"
    )

    private static let es = FitnessBaselineStrings(
        firstTitle: "Encuentra tu punto de partida",
        firstBody: "Un test físico te da ahora un valor para comparar más adelante: tu pulso a la misma velocidad de carrera. Baja cuando mejora tu forma.",
        againTitle: "Es hora de repetir el test",
        againBody: { "Tu último test físico fue hace \($0). Repítelo en las mismas condiciones y mira qué ha cambiado." },
        effort: "Unos 25 minutos con el calentamiento: tres carreras de 3 minutos a 10, 11 y 12 km/h. Si alguna es demasiado rápida para ti, termina el test; las completadas cuentan.",
        health: "Solo si te encuentras bien y después de descansar.",
        whereToStart: "En el reloj: Football Buddy → Test físico → Carrera submáxima.",
        how: "Cómo es el test",
        close: "Ahora no",
        baselineTitle: "Tu punto de partida",
        baselineOnly: "Aquí empiezas, no es una nota. Los próximos tests se compararán con este.",
        sinceFirst: "Desde tu primer test"
    )

    private static let pl = FitnessBaselineStrings(
        firstTitle: "Znajdź swój punkt wyjścia",
        firstBody: "Test wydolności da ci teraz wartość do późniejszych porównań: tętno przy tej samej prędkości biegu. Gdy forma rośnie, tętno spada.",
        againTitle: "Czas na kolejny test",
        againBody: { "Od ostatniego testu wydolności minęło: \($0). Powtórz go w tych samych warunkach i zobacz, co się zmieniło." },
        effort: "Około 25 minut z rozgrzewką: trzy biegi po 3 minuty z prędkością 10, 11 i 12 km/h. Jeśli któryś jest dla ciebie za szybki, zakończ test; ukończone biegi się liczą.",
        health: "Tylko w zdrowiu i po odpoczynku.",
        whereToStart: "Na zegarku: Football Buddy → Test wydolności → Bieg submaksymalny.",
        how: "Jak przebiega test",
        close: "Nie teraz",
        baselineTitle: "Twój punkt wyjścia",
        baselineOnly: "Stąd zaczynasz, to nie jest ocena. Kolejne testy będą porównywane z tym.",
        sinceFirst: "Od pierwszego testu"
    )
}
