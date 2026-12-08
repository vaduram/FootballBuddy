import Foundation

/// Text on and around the player card, in the six app languages.
public struct PlayerCardStrings: Sendable {
    /// Short label printed on the card.
    public let names: [CardAttribute: String]
    /// One line on what the number is made of, for the card editor.
    public let explanations: [CardAttribute: String]
    /// Under the card while it rests on fewer matches than the argument.
    public let provisional: @Sendable (Int) -> String
    /// Under the card with enough matches that still differ too much for a settled number.
    public let provisionalUneven: String
    public let goalkeeperNote: String
    /// The card has no numbers yet.
    public let notEnoughData: String
    /// How the scale works.
    public let scaleNote: String
    /// How the overall is made.
    public let overallNote: String
    /// What the numbers are compared with, for a position (the title as given by `PlayingPosition`).
    public let referenceNote: @Sendable (String) -> String
    public let referenceNoPosition: String
    /// What a goalkeeper's numbers are compared with.
    public let referenceGoalkeeper: String
    /// "T-score 57" beside a scored number in the editor.
    public let tScore: @Sendable (Int) -> String
    /// Unit after an unscored value on the card: per 90 minutes, per week.
    public let per90Unit: String
    public let perWeekUnit: String
    public let photoPrivacy: String
    public let photoNoPerson: String

    public static var current: PlayerCardStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> PlayerCardStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func name(_ attribute: CardAttribute) -> String { names[attribute] ?? attribute.rawValue }
    public func explanation(_ attribute: CardAttribute) -> String { explanations[attribute] ?? "" }

    /// What the numbers are compared with: the position's players, all outfield players for a goalkeeper,
    /// or all outfield players until a position is chosen.
    public func reference(for position: PlayingPosition?, language: AppLanguage = .current) -> String {
        switch position {
        case nil: referenceNoPosition
        case .goalkeeper?: referenceGoalkeeper
        case let position?: referenceNote(position.title(language))
        }
    }

    /// What the card prints for an attribute: the 1–99 number when it is scored, otherwise the raw
    /// value with its unit (accelerations per 90, sessions per week); `nil` without data.
    public func cardText(_ rating: PlayerRating, _ attribute: CardAttribute, language: AppLanguage = .current) -> String? {
        if let card = rating.value(attribute) { return "\(card)" }
        guard let score = rating.score(attribute) else { return nil }
        switch attribute {
        case .regularity: return Format.number(score.value, digits: 1, language: language) + perWeekUnit
        default: return Format.number(score.value, digits: 0, language: language) + per90Unit
        }
    }

    static let en = PlayerCardStrings(
        names: [.speed: "Speed", .sprints: "Sprints", .fastRunning: "Fast running", .bursts: "Accelerations",
                .stamina: "Stamina", .regularity: "Regularity"],
        explanations: [
            .speed: "Your typical top speed in a match: the average of your matches' best 2-second speeds.",
            .sprints: "Metres above 25.2 km/h per 90 minutes.",
            .fastRunning: "Metres at 19.8–25.2 km/h per 90 minutes.",
            .bursts: "Accelerations per 90 minutes. No published amateur numbers fit a watch, so it is shown, not scored.",
            .stamina: "Kilometres per 90 minutes.",
            .regularity: "Sessions per week over the last six weeks; for a past season, over its last six weeks. It shows your habit, so it never counts in the overall.",
        ],
        provisional: { "Provisional until \($0) matches of at least 30 minutes with GPS: with few matches every number is pulled towards the typical amateur." },
        provisionalUneven: "Provisional: your matches still differ a lot, so some numbers are not settled yet. More matches will narrow them.",
        goalkeeperNote: "Goalkeepers get no overall: the watch measures running, not saves.",
        notEnoughData: "Your numbers appear after a match of at least 30 minutes recorded with the watch's GPS; the per-90 numbers need 90 minutes of such matches.",
        scaleNote: "Each number compares you with amateur match data: 72 is the average amateur in your position, and every 12 points is one standard deviation (84 is clearly above, 96 about the top 2 %). The T-score is the same comparison on the usual 50 ± 10 scale. The studies used 10 Hz GPS vests; the watch measures once a second and reads fast running a little low. No validated rating from match data exists, so the card is a transparent summary, not a scouting grade.",
        overallNote: "The overall is the plain average of the scored running numbers: speed, stamina, fast running and sprints. No weights, and regularity never counts.",
        referenceNote: { "Compared with amateur players in your position (\($0)) from Miguel et al. 2022: one Portuguese regional team that trains three times a week, measured with 10 Hz GPS; speed with amateur match peaks of 29.1 ± 2.1 km/h (Gordon et al.)." },
        referenceNoPosition: "Compared with all amateur outfield players from Miguel et al. 2022 (one Portuguese regional team that trains three times a week) until you choose your position in Settings; speed with amateur match peaks of 29.1 ± 2.1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Goalkeepers are compared with all amateur outfield players from Miguel et al. 2022 (one Portuguese regional team that trains three times a week), because the card measures running; speed with amateur match peaks of 29.1 ± 2.1 km/h (Gordon et al.).",
        tScore: { "T-score \($0)" },
        per90Unit: "/90",
        perWeekUnit: "/wk",
        photoPrivacy: "Your photo stays on this iPhone and in your backups. It is never uploaded or shown to other players, only in images you share yourself.",
        photoNoPerson: "No person found in the photo, so it is used as it is."
    )

    static let cs = PlayerCardStrings(
        names: [.speed: "Rychlost", .sprints: "Sprinty", .fastRunning: "Rychlý běh", .bursts: "Zrychlení",
                .stamina: "Výdrž", .regularity: "Pravidelnost"],
        explanations: [
            .speed: "Tvoje typická nejvyšší rychlost v zápase: průměr nejlepších dvousekundových rychlostí z tvých zápasů.",
            .sprints: "Metry nad 25,2 km/h na 90 minut.",
            .fastRunning: "Metry v 19,8–25,2 km/h na 90 minut.",
            .bursts: "Zrychlení na 90 minut. Publikovaná amatérská čísla pro hodinky nesedí, proto se ukazuje, ale nehodnotí.",
            .stamina: "Kilometry na 90 minut.",
            .regularity: "Tréninky a zápasy za týden v posledních šesti týdnech, u minulé sezóny v jejích posledních šesti týdnech. Ukazuje tvůj zvyk, proto se do celkového hodnocení nikdy nepočítá.",
        ],
        provisional: { "Předběžné do \($0) zápasů od 30 minut s GPS: při malém počtu zápasů se každé číslo táhne k běžnému amatérovi." },
        provisionalUneven: "Předběžné: tvoje zápasy se zatím hodně liší, takže některá čísla ještě nejsou ustálená. Další zápasy je zpřesní.",
        goalkeeperNote: "Brankáři celkové hodnocení nemají: hodinky měří běh, ne zákroky.",
        notEnoughData: "Tvoje čísla se objeví po zápase od 30 minut nahraném s GPS v hodinkách; čísla na 90 minut potřebují 90 minut takových zápasů.",
        scaleNote: "Každé číslo tě porovnává s daty ze zápasů amatérů: 72 je průměrný amatér na tvé pozici a každých 12 bodů je jedna směrodatná odchylka (84 je jasně nad průměrem, 96 zhruba horní 2 %). T-skóre je totéž srovnání na obvyklé stupnici 50 ± 10. Studie měřily GPS vestami s 10 Hz; hodinky měří jednou za sekundu a rychlý běh vychází o něco níž. Žádné ověřené hodnocení z dat ze zápasů neexistuje, takže karta je průhledné shrnutí, ne skautská známka.",
        overallNote: "Celkové hodnocení je prostý průměr hodnocených běžeckých čísel: rychlost, výdrž, rychlý běh a sprinty. Bez vah a pravidelnost se nepočítá nikdy.",
        referenceNote: { "Porovnání s amatéry na tvé pozici (\($0)) ze studie Miguel et al. 2022: jeden portugalský regionální tým, který trénuje třikrát týdně, měřený GPS s 10 Hz; rychlost se špičkami amatérů v zápase 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Porovnání se všemi amatérskými hráči v poli ze studie Miguel et al. 2022 (jeden portugalský regionální tým, který trénuje třikrát týdně), dokud si v Nastavení nevybereš pozici; rychlost se špičkami amatérů v zápase 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Brankáři se porovnávají se všemi amatérskými hráči v poli ze studie Miguel et al. 2022 (jeden portugalský regionální tým, který trénuje třikrát týdně), protože karta měří běh; rychlost se špičkami amatérů v zápase 29,1 ± 2,1 km/h (Gordon et al.).",
        tScore: { "T-skóre \($0)" },
        per90Unit: "/90",
        perWeekUnit: "/týd.",
        photoPrivacy: "Tvoje fotka zůstává v tomto iPhonu a ve tvých zálohách. Nikam se nenahrává a ostatní hráči ji neuvidí, jen na obrázcích, které sám nasdílíš.",
        photoNoPerson: "Na fotce se nenašel člověk, proto se použije celá."
    )

    static let de = PlayerCardStrings(
        names: [.speed: "Tempo", .sprints: "Sprints", .fastRunning: "Schnelle Läufe", .bursts: "Beschleunigungen",
                .stamina: "Ausdauer", .regularity: "Regelmäßig"],
        explanations: [
            .speed: "Dein typisches Höchsttempo im Spiel: der Durchschnitt der besten 2-Sekunden-Werte deiner Spiele.",
            .sprints: "Meter über 25,2 km/h pro 90 Minuten.",
            .fastRunning: "Meter bei 19,8–25,2 km/h pro 90 Minuten.",
            .bursts: "Beschleunigungen pro 90 Minuten. Veröffentlichte Amateurwerte passen nicht zur Uhr, daher wird der Wert gezeigt, aber nicht bewertet.",
            .stamina: "Kilometer pro 90 Minuten.",
            .regularity: "Einheiten pro Woche in den letzten sechs Wochen, bei einer vergangenen Saison in ihren letzten sechs Wochen. Zeigt deine Gewohnheit und zählt deshalb nie zur Gesamtwertung.",
        ],
        provisional: { "Vorläufig bis \($0) Spiele von mindestens 30 Minuten mit GPS: Bei wenigen Spielen wird jeder Wert zum typischen Amateur hin gezogen." },
        provisionalUneven: "Vorläufig: Deine Spiele unterscheiden sich noch stark, daher sind manche Werte noch nicht gefestigt. Weitere Spiele grenzen sie ein.",
        goalkeeperNote: "Torhüter bekommen keine Gesamtwertung: Die Uhr misst Laufen, keine Paraden.",
        notEnoughData: "Deine Werte erscheinen nach einem Spiel von mindestens 30 Minuten, das die Uhr mit GPS aufzeichnet; die Werte pro 90 Minuten brauchen 90 Minuten solcher Spiele.",
        scaleNote: "Jeder Wert vergleicht dich mit Spieldaten von Amateuren: 72 ist der durchschnittliche Amateur auf deiner Position, alle 12 Punkte sind eine Standardabweichung (84 klar darüber, 96 etwa die besten 2 %). Der T-Wert ist derselbe Vergleich auf der üblichen Skala 50 ± 10. Die Studien nutzten GPS-Westen mit 10 Hz; die Uhr misst einmal pro Sekunde und schnelles Laufen fällt etwas niedriger aus. Eine validierte Bewertung aus Spieldaten gibt es nicht, daher ist die Karte eine nachvollziehbare Zusammenfassung, keine Scouting-Note.",
        overallNote: "Die Gesamtwertung ist der einfache Durchschnitt der bewerteten Laufwerte: Tempo, Ausdauer, schnelle Läufe und Sprints. Ohne Gewichte, und Regelmäßigkeit zählt nie.",
        referenceNote: { "Verglichen mit Amateuren auf deiner Position (\($0)) aus Miguel et al. 2022: ein portugiesisches Regionalteam, das dreimal pro Woche trainiert, mit 10-Hz-GPS gemessen; Tempo mit Spitzenwerten von Amateuren im Spiel von 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Verglichen mit allen Amateur-Feldspielern aus Miguel et al. 2022 (ein portugiesisches Regionalteam, das dreimal pro Woche trainiert), bis du in den Einstellungen deine Position wählst; Tempo mit Spitzenwerten von Amateuren im Spiel von 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Torhüter werden mit allen Amateur-Feldspielern aus Miguel et al. 2022 verglichen (ein portugiesisches Regionalteam, das dreimal pro Woche trainiert), weil die Karte das Laufen misst; Tempo mit Spitzenwerten von Amateuren im Spiel von 29,1 ± 2,1 km/h (Gordon et al.).",
        tScore: { "T-Wert \($0)" },
        per90Unit: "/90",
        perWeekUnit: "/Wo.",
        photoPrivacy: "Dein Foto bleibt auf diesem iPhone und in deinen Backups. Es wird nie hochgeladen oder anderen Spielern gezeigt, nur in Bildern, die du selbst teilst.",
        photoNoPerson: "Auf dem Foto wurde keine Person gefunden, daher wird es unverändert verwendet."
    )

    static let fr = PlayerCardStrings(
        names: [.speed: "Vitesse", .sprints: "Sprints", .fastRunning: "Course rapide", .bursts: "Accélérations",
                .stamina: "Endurance", .regularity: "Régularité"],
        explanations: [
            .speed: "Ta vitesse maximale typique en match : la moyenne des meilleures vitesses sur 2 secondes de tes matchs.",
            .sprints: "Mètres au-dessus de 25,2 km/h par 90 minutes.",
            .fastRunning: "Mètres entre 19,8 et 25,2 km/h par 90 minutes.",
            .bursts: "Accélérations par 90 minutes. Aucune donnée amateur publiée ne convient à une montre : la valeur est affichée, pas notée.",
            .stamina: "Kilomètres par 90 minutes.",
            .regularity: "Séances par semaine sur les six dernières semaines ; pour une saison passée, sur ses six dernières semaines. Elle montre ton habitude et ne compte donc jamais dans la note globale.",
        ],
        provisional: { "Provisoire jusqu’à \($0) matchs d’au moins 30 minutes avec GPS : avec peu de matchs, chaque chiffre est ramené vers l’amateur typique." },
        provisionalUneven: "Provisoire : tes matchs varient encore beaucoup, certains chiffres ne sont donc pas encore stables. D’autres matchs les préciseront.",
        goalkeeperNote: "Les gardiens n’ont pas de note globale : la montre mesure la course, pas les arrêts.",
        notEnoughData: "Tes chiffres apparaissent après un match d’au moins 30 minutes enregistré avec le GPS de la montre ; les chiffres par 90 minutes demandent 90 minutes de tels matchs.",
        scaleNote: "Chaque chiffre te compare aux données de matchs amateurs : 72 est l’amateur moyen à ton poste, et chaque tranche de 12 points vaut un écart type (84 nettement au-dessus, 96 environ les 2 % du haut). Le score T est la même comparaison sur l’échelle habituelle 50 ± 10. Les études utilisaient des gilets GPS à 10 Hz ; la montre mesure une fois par seconde et sous-estime un peu la course rapide. Aucune note validée à partir de données de match n’existe : la carte est un résumé transparent, pas une note de recruteur.",
        overallNote: "La note globale est la simple moyenne des chiffres de course notés : vitesse, endurance, course rapide et sprints. Sans pondération, et la régularité ne compte jamais.",
        referenceNote: { "Comparé aux amateurs de ton poste (\($0)) de Miguel et al. 2022 : une équipe régionale portugaise qui s’entraîne trois fois par semaine, mesurée par GPS à 10 Hz ; la vitesse aux pointes des amateurs en match, 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Comparé à tous les joueurs de champ amateurs de Miguel et al. 2022 (une équipe régionale portugaise qui s’entraîne trois fois par semaine) tant que tu n’as pas choisi ton poste dans les Réglages ; la vitesse aux pointes des amateurs en match, 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Les gardiens sont comparés à tous les joueurs de champ amateurs de Miguel et al. 2022 (une équipe régionale portugaise qui s’entraîne trois fois par semaine), car la carte mesure la course ; la vitesse aux pointes des amateurs en match, 29,1 ± 2,1 km/h (Gordon et al.).",
        tScore: { "Score T \($0)" },
        per90Unit: "/90",
        perWeekUnit: "/sem.",
        photoPrivacy: "Ta photo reste sur cet iPhone et dans tes sauvegardes. Elle n’est jamais envoyée ni montrée aux autres joueurs, seulement dans les images que tu partages toi-même.",
        photoNoPerson: "Aucune personne trouvée sur la photo, elle est donc utilisée telle quelle."
    )

    static let es = PlayerCardStrings(
        names: [.speed: "Velocidad", .sprints: "Sprints", .fastRunning: "Carrera rápida", .bursts: "Aceleraciones",
                .stamina: "Resistencia", .regularity: "Constancia"],
        explanations: [
            .speed: "Tu velocidad máxima típica en un partido: la media de las mejores velocidades de 2 segundos de tus partidos.",
            .sprints: "Metros por encima de 25,2 km/h por 90 minutos.",
            .fastRunning: "Metros entre 19,8 y 25,2 km/h por 90 minutos.",
            .bursts: "Aceleraciones por 90 minutos. Ningún dato amateur publicado encaja con un reloj, así que se muestra pero no se puntúa.",
            .stamina: "Kilómetros por 90 minutos.",
            .regularity: "Sesiones por semana en las últimas seis semanas; en una temporada pasada, en sus últimas seis semanas. Muestra tu hábito, así que nunca cuenta en la valoración global.",
        ],
        provisional: { "Provisional hasta \($0) partidos de al menos 30 minutos con GPS: con pocos partidos cada número se acerca al amateur típico." },
        provisionalUneven: "Provisional: tus partidos todavía varían mucho, así que algunos números aún no son estables. Más partidos los afinarán.",
        goalkeeperNote: "Los porteros no tienen valoración global: el reloj mide la carrera, no las paradas.",
        notEnoughData: "Tus números aparecen tras un partido de al menos 30 minutos grabado con el GPS del reloj; los números por 90 minutos necesitan 90 minutos de esos partidos.",
        scaleNote: "Cada número te compara con datos de partidos amateur: 72 es el amateur medio de tu posición y cada 12 puntos es una desviación estándar (84 claramente por encima, 96 aproximadamente el 2 % superior). La puntuación T es la misma comparación en la escala habitual 50 ± 10. Los estudios usaron chalecos GPS de 10 Hz; el reloj mide una vez por segundo y la carrera rápida sale algo más baja. No existe ninguna valoración validada a partir de datos de partido, así que la carta es un resumen transparente, no una nota de ojeador.",
        overallNote: "La valoración global es la media simple de los números de carrera puntuados: velocidad, resistencia, carrera rápida y sprints. Sin pesos, y la constancia nunca cuenta.",
        referenceNote: { "Comparado con amateurs de tu posición (\($0)) de Miguel et al. 2022: un equipo regional portugués que entrena tres veces por semana, medido con GPS de 10 Hz; la velocidad con los picos de amateurs en partido, 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Comparado con todos los jugadores de campo amateur de Miguel et al. 2022 (un equipo regional portugués que entrena tres veces por semana) hasta que elijas tu posición en Ajustes; la velocidad con los picos de amateurs en partido, 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Los porteros se comparan con todos los jugadores de campo amateur de Miguel et al. 2022 (un equipo regional portugués que entrena tres veces por semana), porque la carta mide la carrera; la velocidad con los picos de amateurs en partido, 29,1 ± 2,1 km/h (Gordon et al.).",
        tScore: { "Puntuación T \($0)" },
        per90Unit: "/90",
        perWeekUnit: "/sem.",
        photoPrivacy: "Tu foto se queda en este iPhone y en tus copias de seguridad. Nunca se sube ni se muestra a otros jugadores, solo en las imágenes que compartas tú.",
        photoNoPerson: "No se ha encontrado ninguna persona en la foto, así que se usa tal cual."
    )

    static let pl = PlayerCardStrings(
        names: [.speed: "Szybkość", .sprints: "Sprinty", .fastRunning: "Szybki bieg", .bursts: "Przyspieszenia",
                .stamina: "Wytrzymałość", .regularity: "Regularność"],
        explanations: [
            .speed: "Twoja typowa najwyższa prędkość w meczu: średnia najlepszych 2-sekundowych prędkości z Twoich meczów.",
            .sprints: "Metry powyżej 25,2 km/h na 90 minut.",
            .fastRunning: "Metry przy 19,8–25,2 km/h na 90 minut.",
            .bursts: "Przyspieszenia na 90 minut. Żadne opublikowane dane amatorów nie pasują do zegarka, więc wartość jest pokazana, ale nie oceniana.",
            .stamina: "Kilometry na 90 minut.",
            .regularity: "Jednostki w tygodniu z ostatnich sześciu tygodni, a dla minionego sezonu z jego ostatnich sześciu tygodni. Pokazuje twój nawyk, więc nigdy nie liczy się do oceny ogólnej.",
        ],
        provisional: { "Wstępne do \($0) meczów co najmniej 30-minutowych z GPS: przy niewielu meczach każda liczba jest przyciągana do typowego amatora." },
        provisionalUneven: "Wstępne: twoje mecze wciąż bardzo się różnią, więc niektóre liczby nie są jeszcze ustalone. Kolejne mecze je zawężą.",
        goalkeeperNote: "Bramkarze nie mają oceny ogólnej: zegarek mierzy bieganie, nie obrony.",
        notEnoughData: "Twoje liczby pojawią się po meczu trwającym co najmniej 30 minut, nagranym z GPS zegarka; liczby na 90 minut wymagają 90 minut takich meczów.",
        scaleNote: "Każda liczba porównuje Cię z danymi z meczów amatorów: 72 to przeciętny amator na Twojej pozycji, a każde 12 punktów to jedno odchylenie standardowe (84 wyraźnie powyżej, 96 mniej więcej górne 2 %). Wynik T to to samo porównanie w zwykłej skali 50 ± 10. Badania używały kamizelek GPS 10 Hz; zegarek mierzy raz na sekundę i szybki bieg wychodzi trochę niżej. Nie istnieje żadna zwalidowana ocena z danych meczowych, więc karta to przejrzyste podsumowanie, a nie ocena skauta.",
        overallNote: "Ocena ogólna to zwykła średnia ocenianych liczb biegowych: szybkość, wytrzymałość, szybki bieg i sprinty. Bez wag, a regularność nigdy się nie liczy.",
        referenceNote: { "Porównanie z amatorami na Twojej pozycji (\($0)) z badania Miguel et al. 2022: jedna portugalska drużyna regionalna, która trenuje trzy razy w tygodniu, mierzona GPS 10 Hz; szybkość z meczowymi szczytami amatorów 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Porównanie ze wszystkimi amatorami z pola z badania Miguel et al. 2022 (jedna portugalska drużyna regionalna, która trenuje trzy razy w tygodniu), dopóki nie wybierzesz pozycji w Ustawieniach; szybkość z meczowymi szczytami amatorów 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Bramkarze są porównywani ze wszystkimi amatorami z pola z badania Miguel et al. 2022 (jedna portugalska drużyna regionalna, która trenuje trzy razy w tygodniu), bo karta mierzy bieganie; szybkość z meczowymi szczytami amatorów 29,1 ± 2,1 km/h (Gordon et al.).",
        tScore: { "Wynik T \($0)" },
        per90Unit: "/90",
        perWeekUnit: "/tydz.",
        photoPrivacy: "Twoje zdjęcie zostaje na tym iPhonie i w Twoich kopiach zapasowych. Nigdy nie jest wysyłane ani pokazywane innym graczom, tylko na obrazach, które sam udostępnisz.",
        photoNoPerson: "Na zdjęciu nie znaleziono osoby, więc zostanie użyte w całości."
    )
}
