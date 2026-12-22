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

    /// The explanation with the standard entries of `values` in place of the men's ones the tables print.
    public func explanation(_ attribute: CardAttribute, values: ReferenceValues, language: AppLanguage = .current) -> String {
        let text = explanation(attribute)
        guard values == .women else { return text }
        func shown(_ value: Double) -> String { MetricStrings.wholeOrTenth(value, language) }
        func men(_ value: Double) -> String { Format.number(value, digits: 1, language: language) }
        return text
            .replacingOccurrences(of: men(SpeedThresholds.standardHighSpeedKmh), with: shown(values.standardHighSpeedKmh))
            .replacingOccurrences(of: men(SpeedThresholds.standardSprintKmh), with: shown(values.standardSprintKmh))
    }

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
        case .speed: return Format.number(score.value, digits: 1, language: language) + " km/h"
        case .stamina: return Format.number(score.value, digits: 1, language: language) + " km"
        case .fastRunning, .sprints: return Format.number(score.value, digits: 0, language: language) + " m"
        case .bursts: return Format.number(score.value, digits: 0, language: language) + per90Unit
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
        provisional: { "Provisional until \($0) matches of 60 minutes or more, 11 a side, not veterans, with GPS: with few matches every number is pulled towards the typical amateur." },
        provisionalUneven: "Provisional: your matches still differ a lot, so some numbers are not settled yet. More matches will narrow them.",
        goalkeeperNote: "Goalkeepers get no scores and no overall: in match studies a goalkeeper covers about half the distance of an outfield player, so numbers compared with outfield players would say nothing about a goalkeeper's play. Your numbers are shown as they are.",
        notEnoughData: "Your numbers appear after a match of at least 30 minutes recorded with the watch's GPS; the per-90 numbers need 90 minutes of such matches.",
        scaleNote: "Speed and stamina compare you with amateur match data: 72 is the average amateur in your position, and every 12 points is one standard deviation (84 is clearly above). The T-score is the same comparison on the usual 50 ± 10 scale. The studies used 10 Hz GPS vests; the watch measures once a second, which can give different values for fast running and sprints. No validated rating from match data exists, so the card is a transparent summary, not a scouting grade.",
        overallNote: "The overall is the average of three dimensions with equal weight: stamina, top speed, and fast running with sprints. Fast running and sprints are shown as bands, so each band counts as −1, 0 or +1 standard deviation (our choice) and the two are averaged. No validated rating from GPS data exists: this is a transparent average, not a grade. Regularity never counts.",
        referenceNote: { "Compared with amateur players in your position (\($0)) from Miguel et al. 2022: one Portuguese regional team that trains three times a week, measured with 10 Hz GPS; speed with amateur match peaks of 29.1 ± 2.1 km/h (Gordon et al.)." },
        referenceNoPosition: "Compared with all amateur outfield players from Miguel et al. 2022 (one Portuguese regional team that trains three times a week) until you choose your position in Settings; speed with amateur match peaks of 29.1 ± 2.1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Goalkeepers are not compared with outfield players, because the card measures running.",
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
        provisional: { "Předběžné do \($0) zápasů 11 na 11 od 60 minut, ne veteránů, s GPS: při malém počtu zápasů se každé číslo táhne k běžnému amatérovi." },
        provisionalUneven: "Předběžné: tvoje zápasy se zatím hodně liší, takže některá čísla ještě nejsou ustálená. Další zápasy je zpřesní.",
        goalkeeperNote: "Brankáři nemají hodnocení ani celkové hodnocení: v zápasových studiích brankář naběhá asi polovinu vzdálenosti hráče v poli, takže srovnání s hráči v poli by o jeho hře nic neřeklo. Tvoje čísla se ukazují tak, jak jsou.",
        notEnoughData: "Tvoje čísla se objeví po zápase od 30 minut nahraném s GPS v hodinkách; čísla na 90 minut potřebují 90 minut takových zápasů.",
        scaleNote: "Rychlost a výdrž tě porovnávají s daty ze zápasů amatérů: 72 je průměrný amatér na tvé pozici a každých 12 bodů je jedna směrodatná odchylka (84 je jasně nad průměrem). T-skóre je totéž srovnání na obvyklé stupnici 50 ± 10. Studie měřily GPS vestami s 10 Hz; hodinky měří jednou za sekundu, takže rychlý běh a sprinty mohou vyjít jinak. Žádné ověřené hodnocení z dat ze zápasů neexistuje, takže karta je průhledné shrnutí, ne skautská známka.",
        overallNote: "Celkové hodnocení je průměr tří rozměrů se stejnou vahou: výdrž, maximální rychlost a rychlý běh se sprinty. Rychlý běh a sprinty jsou pásma, takže každé pásmo se počítá jako −1, 0 nebo +1 směrodatná odchylka (naše volba) a obě se zprůměrují. Ověřené hodnocení z dat GPS neexistuje: je to průhledný průměr, ne známka. Pravidelnost se nepočítá nikdy.",
        referenceNote: { "Porovnání s amatéry na tvé pozici (\($0)) ze studie Miguel et al. 2022: jeden portugalský regionální tým, který trénuje třikrát týdně, měřený GPS s 10 Hz; rychlost se špičkami amatérů v zápase 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Porovnání se všemi amatérskými hráči v poli ze studie Miguel et al. 2022 (jeden portugalský regionální tým, který trénuje třikrát týdně), dokud si v Nastavení nevybereš pozici; rychlost se špičkami amatérů v zápase 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Brankáři se s hráči v poli neporovnávají, protože karta měří běh.",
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
        provisional: { "Vorläufig bis \($0) Spiele 11 gegen 11 von mindestens 60 Minuten, keine Alte-Herren-Spiele, mit GPS: Bei wenigen Spielen wird jeder Wert zum typischen Amateur hin gezogen." },
        provisionalUneven: "Vorläufig: Deine Spiele unterscheiden sich noch stark, daher sind manche Werte noch nicht gefestigt. Weitere Spiele grenzen sie ein.",
        goalkeeperNote: "Torhüter bekommen weder Bewertungen noch eine Gesamtwertung: In Spielstudien legt ein Torhüter etwa die halbe Strecke eines Feldspielers zurück, ein Vergleich mit Feldspielern sagt also nichts über sein Spiel. Deine Werte werden so gezeigt, wie sie sind.",
        notEnoughData: "Deine Werte erscheinen nach einem Spiel von mindestens 30 Minuten, das die Uhr mit GPS aufzeichnet; die Werte pro 90 Minuten brauchen 90 Minuten solcher Spiele.",
        scaleNote: "Tempo und Ausdauer vergleichen dich mit Spieldaten von Amateuren: 72 ist der durchschnittliche Amateur auf deiner Position, alle 12 Punkte sind eine Standardabweichung (84 klar darüber). Der T-Wert ist derselbe Vergleich auf der üblichen Skala 50 ± 10. Die Studien nutzten GPS-Westen mit 10 Hz; die Uhr misst einmal pro Sekunde, wodurch schnelle Läufe und Sprints anders ausfallen können. Eine validierte Bewertung aus Spieldaten gibt es nicht, daher ist die Karte eine nachvollziehbare Zusammenfassung, keine Scouting-Note.",
        overallNote: "Die Gesamtwertung ist der Durchschnitt aus drei Dimensionen mit gleichem Gewicht: Ausdauer, Höchsttempo sowie schnelle Läufe mit Sprints. Schnelle Läufe und Sprints werden als Bereiche gezeigt; jeder Bereich zählt als −1, 0 oder +1 Standardabweichung (unsere Wahl), beide werden gemittelt. Eine validierte Bewertung aus GPS-Daten gibt es nicht: Das ist ein nachvollziehbarer Durchschnitt, keine Note. Regelmäßigkeit zählt nie.",
        referenceNote: { "Verglichen mit Amateuren auf deiner Position (\($0)) aus Miguel et al. 2022: ein portugiesisches Regionalteam, das dreimal pro Woche trainiert, mit 10-Hz-GPS gemessen; Tempo mit Spitzenwerten von Amateuren im Spiel von 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Verglichen mit allen Amateur-Feldspielern aus Miguel et al. 2022 (ein portugiesisches Regionalteam, das dreimal pro Woche trainiert), bis du in den Einstellungen deine Position wählst; Tempo mit Spitzenwerten von Amateuren im Spiel von 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Torhüter werden nicht mit Feldspielern verglichen, weil die Karte das Laufen misst.",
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
        provisional: { "Provisoire jusqu’à \($0) matchs à 11 contre 11 d’au moins 60 minutes, pas de vétérans, avec GPS : avec peu de matchs, chaque chiffre est ramené vers l’amateur typique." },
        provisionalUneven: "Provisoire : tes matchs varient encore beaucoup, certains chiffres ne sont donc pas encore stables. D’autres matchs les préciseront.",
        goalkeeperNote: "Les gardiens n’ont ni notes ni note globale : dans les études de matchs, un gardien parcourt environ la moitié de la distance d’un joueur de champ, une comparaison avec les joueurs de champ ne dirait donc rien de son jeu. Tes chiffres sont affichés tels quels.",
        notEnoughData: "Tes chiffres apparaissent après un match d’au moins 30 minutes enregistré avec le GPS de la montre ; les chiffres par 90 minutes demandent 90 minutes de tels matchs.",
        scaleNote: "La vitesse et l’endurance te comparent aux données de matchs amateurs : 72 est l’amateur moyen à ton poste, et chaque tranche de 12 points vaut un écart type (84 nettement au-dessus). Le score T est la même comparaison sur l’échelle habituelle 50 ± 10. Les études utilisaient des gilets GPS à 10 Hz ; la montre mesure une fois par seconde, ce qui peut donner d’autres valeurs pour la course rapide et les sprints. Aucune note validée à partir de données de match n’existe : la carte est un résumé transparent, pas une note de recruteur.",
        overallNote: "La note globale est la moyenne de trois dimensions à poids égal : endurance, vitesse de pointe, et course rapide avec sprints. La course rapide et les sprints sont affichés en plages ; chaque plage compte pour −1, 0 ou +1 écart type (notre choix) et les deux sont moyennées. Aucune note validée à partir de données GPS n’existe : c’est une moyenne transparente, pas une note. La régularité ne compte jamais.",
        referenceNote: { "Comparé aux amateurs de ton poste (\($0)) de Miguel et al. 2022 : une équipe régionale portugaise qui s’entraîne trois fois par semaine, mesurée par GPS à 10 Hz ; la vitesse aux pointes des amateurs en match, 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Comparé à tous les joueurs de champ amateurs de Miguel et al. 2022 (une équipe régionale portugaise qui s’entraîne trois fois par semaine) tant que tu n’as pas choisi ton poste dans les Réglages ; la vitesse aux pointes des amateurs en match, 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Les gardiens ne sont pas comparés aux joueurs de champ, car la carte mesure la course.",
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
        provisional: { "Provisional hasta \($0) partidos de 11 contra 11 de al menos 60 minutos, no de veteranos, con GPS: con pocos partidos cada número se acerca al amateur típico." },
        provisionalUneven: "Provisional: tus partidos todavía varían mucho, así que algunos números aún no son estables. Más partidos los afinarán.",
        goalkeeperNote: "Los porteros no tienen puntuaciones ni valoración global: en los estudios de partidos un portero recorre más o menos la mitad de la distancia de un jugador de campo, así que compararlo con ellos no diría nada de su juego. Tus números se muestran tal cual.",
        notEnoughData: "Tus números aparecen tras un partido de al menos 30 minutos grabado con el GPS del reloj; los números por 90 minutos necesitan 90 minutos de esos partidos.",
        scaleNote: "La velocidad y la resistencia te comparan con datos de partidos amateur: 72 es el amateur medio de tu posición y cada 12 puntos es una desviación estándar (84 claramente por encima). La puntuación T es la misma comparación en la escala habitual 50 ± 10. Los estudios usaron chalecos GPS de 10 Hz; el reloj mide una vez por segundo, lo que puede dar otros valores en la carrera rápida y los sprints. No existe ninguna valoración validada a partir de datos de partido, así que la carta es un resumen transparente, no una nota de ojeador.",
        overallNote: "La valoración global es la media de tres dimensiones con el mismo peso: resistencia, velocidad máxima, y carrera rápida con sprints. La carrera rápida y los sprints se muestran como rangos; cada rango cuenta como −1, 0 o +1 desviación estándar (nuestra elección) y se promedian los dos. No existe ninguna valoración validada a partir de datos GPS: es una media transparente, no una nota. La constancia nunca cuenta.",
        referenceNote: { "Comparado con amateurs de tu posición (\($0)) de Miguel et al. 2022: un equipo regional portugués que entrena tres veces por semana, medido con GPS de 10 Hz; la velocidad con los picos de amateurs en partido, 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Comparado con todos los jugadores de campo amateur de Miguel et al. 2022 (un equipo regional portugués que entrena tres veces por semana) hasta que elijas tu posición en Ajustes; la velocidad con los picos de amateurs en partido, 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Los porteros no se comparan con los jugadores de campo, porque la carta mide la carrera.",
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
            .speed: "Twoja typowa najwyższa prędkość w meczu: średnia najlepszych 2-sekundowych prędkości z twoich meczów.",
            .sprints: "Metry powyżej 25,2 km/h na 90 minut.",
            .fastRunning: "Metry przy 19,8–25,2 km/h na 90 minut.",
            .bursts: "Przyspieszenia na 90 minut. Żadne opublikowane dane amatorów nie pasują do zegarka, więc wartość jest pokazana, ale nie oceniana.",
            .stamina: "Kilometry na 90 minut.",
            .regularity: "Jednostki w tygodniu z ostatnich sześciu tygodni, a dla minionego sezonu z jego ostatnich sześciu tygodni. Pokazuje twój nawyk, więc nigdy nie liczy się do oceny ogólnej.",
        ],
        provisional: { "Wstępne do \($0) meczów 11 na 11 co najmniej 60-minutowych, nie weteranów, z GPS: przy niewielu meczach każda liczba jest przyciągana do typowego amatora." },
        provisionalUneven: "Wstępne: twoje mecze wciąż bardzo się różnią, więc niektóre liczby nie są jeszcze ustalone. Kolejne mecze je zawężą.",
        goalkeeperNote: "Bramkarze nie mają ocen ani oceny ogólnej: w badaniach meczowych bramkarz pokonuje mniej więcej połowę dystansu zawodnika z pola, więc porównanie z nimi nic by nie mówiło o jego grze. Twoje liczby są pokazane takie, jakie są.",
        notEnoughData: "Twoje liczby pojawią się po meczu trwającym co najmniej 30 minut, nagranym z GPS zegarka; liczby na 90 minut wymagają 90 minut takich meczów.",
        scaleNote: "Szybkość i wytrzymałość porównują cię z danymi z meczów amatorów: 72 to przeciętny amator na twojej pozycji, a każde 12 punktów to jedno odchylenie standardowe (84 wyraźnie powyżej). Wynik T to to samo porównanie w zwykłej skali 50 ± 10. Badania używały kamizelek GPS 10 Hz; zegarek mierzy raz na sekundę, więc szybki bieg i sprinty mogą wyjść inaczej. Nie istnieje żadna zwalidowana ocena z danych meczowych, więc karta to przejrzyste podsumowanie, a nie ocena skauta.",
        overallNote: "Ocena ogólna to średnia z trzech wymiarów o równej wadze: wytrzymałość, prędkość maksymalna oraz szybki bieg ze sprintami. Szybki bieg i sprinty są pokazane jako przedziały; każdy przedział liczy się jako −1, 0 lub +1 odchylenie standardowe (nasz wybór), a oba są uśredniane. Nie istnieje zwalidowana ocena z danych GPS: to przejrzysta średnia, a nie ocena. Regularność nigdy się nie liczy.",
        referenceNote: { "Porównanie z amatorami na twojej pozycji (\($0)) z badania Miguel et al. 2022: jedna portugalska drużyna regionalna, która trenuje trzy razy w tygodniu, mierzona GPS 10 Hz; szybkość z meczowymi szczytami amatorów 29,1 ± 2,1 km/h (Gordon et al.)." },
        referenceNoPosition: "Porównanie ze wszystkimi amatorami z pola z badania Miguel et al. 2022 (jedna portugalska drużyna regionalna, która trenuje trzy razy w tygodniu), dopóki nie wybierzesz pozycji w Ustawieniach; szybkość z meczowymi szczytami amatorów 29,1 ± 2,1 km/h (Gordon et al.).",
        referenceGoalkeeper: "Bramkarze nie są porównywani z zawodnikami z pola, bo karta mierzy bieganie.",
        tScore: { "Wynik T \($0)" },
        per90Unit: "/90",
        perWeekUnit: "/tydz.",
        photoPrivacy: "Twoje zdjęcie zostaje na tym iPhonie i w twoich kopiach zapasowych. Nigdy nie jest wysyłane ani pokazywane innym graczom, tylko na obrazach, które sam udostępnisz.",
        photoNoPerson: "Na zdjęciu nie znaleziono osoby, więc zostanie użyte w całości."
    )
}
