import Foundation

/// Text for the levels comparison (`LeagueLevels`) in the six app languages.
public struct LevelStrings: Sendable {
    public let title: String
    /// The link to the screen from the Community tab and the card.
    public let openLevels: String
    /// Segment labels.
    public let shortDistance: String
    public let shortHighSpeed: String
    public let shortSprints: String
    public let shortTopSpeed: String
    public let demandHeader: String
    /// The competition's name.
    public let yourCompetition: @Sendable (String) -> String
    /// Place, number of competitions.
    public let demandPlace: @Sendable (Int, Int) -> String
    /// Country name, place, number of competitions of that country.
    public let demandPlaceCountry: @Sendable (String, Int, Int) -> String
    public let demandIndex: @Sendable (Int) -> String
    public let onlyCompetition: String
    /// Ranked players so far, players a median needs.
    public let ownTooFew: @Sendable (Int, Int) -> String
    public let noCompetition: String
    public let notSharing: String
    public let yourValue: String
    /// Match minutes so far, minutes needed.
    public let notEnoughMinutes: @Sendable (Int, Int) -> String
    public let players: @Sendable (Int) -> String
    /// Badge on the player's own competition.
    public let yours: String
    /// The player against a median: "You −30 m".
    public let youDiff: @Sendable (String) -> String
    public let nextLevelHeader: String
    public let inAppHeader: String
    /// Players a median needs, match minutes a player needs.
    public let inAppFooter: @Sendable (Int, Int) -> String
    public let studiesHeader: String
    public let studiesFooter: String
    public let levelName: @Sendable (StudyLevel) -> String
    /// Country, league and study of a level.
    public let levelSample: @Sendable (StudyLevel) -> String
    /// Competition, the rise with its unit, the rise in percent.
    public let gapCompetition: @Sendable (String, String, Int) -> String
    /// The median's uncertainty with its unit.
    public let gapUncertainty: @Sendable (String) -> String
    public let gapSameLevel: @Sendable (String) -> String
    /// The most one level up meant in studies, with its unit; in percent.
    public let studyStep: @Sendable (String, Int) -> String
    public let studyNoDifference: String
    public let sprintsNoStudies: String
    /// A "Shared" line on the consent screen: players a median needs.
    public let consentMedians: @Sendable (Int) -> String

    public static var current: LevelStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> LevelStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func shortTitle(_ metric: ComparisonMetric) -> String {
        switch metric {
        case .distance: shortDistance
        case .highSpeed: shortHighSpeed
        case .sprints: shortSprints
        case .topSpeed: shortTopSpeed
        case .accelerations: metric.title
        }
    }
}

extension LevelStrings {
    static let en = LevelStrings(
        title: "Levels",
        openLevels: "Compare levels",
        shortDistance: "Distance",
        shortHighSpeed: "Fast running",
        shortSprints: "Sprints",
        shortTopSpeed: "Top speed",
        demandHeader: "How demanding is your competition",
        yourCompetition: { "Your competition: \($0)" },
        demandPlace: { "Place \($0) of \($1) competitions in the app by running demand." },
        demandPlaceCountry: { "Place \($1) of \($2) competitions (\($0)) in the app by running demand." },
        demandIndex: { "Demand index \($0): 100 is the middle competition in the app. It averages your competition's four medians, each against the middle of all competitions, so fast running and sprints, which differ most, count the most." },
        onlyCompetition: "Yours is the only competition in the app with enough players so far.",
        ownTooFew: { "Your competition has \($0) of the \($1) players with enough match minutes that a median needs." },
        noCompetition: "Set your competition in Club & fixtures to compare it with others.",
        notSharing: "Share your weeks in your competition to see the medians of competitions in the app. The studies below work without sharing.",
        yourValue: "You, last 6 weeks",
        notEnoughMinutes: { "Your values appear from \($1) match minutes in the last 6 weeks (you have \($0))." },
        players: { $0 == 1 ? "1 player" : "\($0) players" },
        yours: "Yours",
        youDiff: { "You \($0)" },
        nextLevelHeader: "Next level",
        inAppHeader: "Competitions in the app",
        inAppFooter: { "Medians of players who share: matches of at least 30 minutes in the last 6 weeks, players with at least \($1) match minutes, no goalkeepers. A competition appears from \($0) such players and no names are shown. Everyone is measured by the same watch, so these compare fairly, but a median of few players still moves a lot." },
        studiesHeader: "From studies · other devices, approximate",
        studiesFooter: "Means per full match from studies with 10–20 Hz GPS vests or tracking systems. The watch measures once a second and reads fast running lower, so these are not directly comparable with your numbers. One level up, studies found little more total distance (0–3 %) but up to about 30 % more fast running, and in England the lower leagues even ran more.",
        levelName: { level in
            switch level {
            case .eliteProfessional: "Elite professional"
            case .lowerProfessional: "Lower professional"
            case .semiProfessional: "Semi-professional"
            case .regionalAmateur: "Regional amateur"
            }
        },
        levelSample: { level in
            switch level {
            case .eliteProfessional: "Norway, top division · Sæterbakken 2019 · top speed: Brazil, Silva 2025"
            case .lowerProfessional: "Norway, second division · Sæterbakken 2019"
            case .semiProfessional: "England, 6th tier · Jackson 2025"
            case .regionalAmateur: "Portugal, regional league · Miguel 2022 · top speed: Gordon"
            }
        },
        gapCompetition: { "To reach the median of \($0) you'd need about \($1) (+\($2) %)." },
        gapUncertainty: { "A median of few players is uncertain, this one by about ±\($0): a rough guide, not a target." },
        gapSameLevel: { "The median of \($0) is within its uncertainty of your value: about the same level." },
        studyStep: { "No more demanding competition in the app yet. In studies one level up meant up to \($1) % more of this, sometimes none: for you up to \($0). Approximate." },
        studyNoDifference: "No more demanding competition in the app yet, and studies found no clear difference in match top speed between levels.",
        sprintsNoStudies: "Studies report sprint distance, not counts comparable with the watch, so there are no study values for sprints.",
        consentMedians: { "Your competition's medians, from at least \($0) players and without names, for players of other competitions" }
    )

    static let cs = LevelStrings(
        title: "Úrovně",
        openLevels: "Srovnat úrovně",
        shortDistance: "Vzdálenost",
        shortHighSpeed: "Rychlý běh",
        shortSprints: "Sprinty",
        shortTopSpeed: "Max. rychlost",
        demandHeader: "Jak náročná je tvoje soutěž",
        yourCompetition: { "Tvoje soutěž: \($0)" },
        demandPlace: { "\($0). místo z \($1) soutěží v aplikaci podle běžecké náročnosti." },
        demandPlaceCountry: { "\($1). místo z \($2) soutěží (\($0)) v aplikaci podle běžecké náročnosti." },
        demandIndex: { "Index náročnosti \($0): 100 je prostřední soutěž v aplikaci. Je to průměr čtyř mediánů tvé soutěže, každý vůči středu všech soutěží, takže nejvíc váží rychlý běh a sprinty, které se liší nejvíc." },
        onlyCompetition: "Tvoje soutěž je zatím jediná v aplikaci s dostatkem hráčů.",
        ownTooFew: { "Ve tvé soutěži má dost minut v zápasech \($0) z \($1) hráčů, které medián potřebuje." },
        noCompetition: "Nastav svou soutěž v Klub a zápasy a srovnáš ji s ostatními.",
        notSharing: "Mediány soutěží v aplikaci uvidíš, když budeš sdílet své týdny ve své soutěži. Studie níže fungují i bez sdílení.",
        yourValue: "Ty, posledních 6 týdnů",
        notEnoughMinutes: { "Tvoje hodnoty se ukážou od \($1) minut v zápasech za posledních 6 týdnů (máš \($0))." },
        players: { czechPlural($0, one: "1 hráč", few: "\($0) hráči", many: "\($0) hráčů") },
        yours: "Tvoje",
        youDiff: { "Ty \($0)" },
        nextLevelHeader: "Další úroveň",
        inAppHeader: "Soutěže v aplikaci",
        inAppFooter: { "Mediány hráčů, kteří sdílejí: zápasy od 30 minut za posledních 6 týdnů, hráči s aspoň \($1) minutami v zápasech, bez brankářů. Soutěž se ukáže od \($0) takových hráčů a žádná jména se neukazují. Všechny měří stejné hodinky, takže se dají férově srovnat, ale medián z mála hráčů se pořád hodně hýbe." },
        studiesHeader: "Ze studií · jiné přístroje, orientačně",
        studiesFooter: "Průměry na celý zápas ze studií s 10–20Hz GPS vestami nebo trackovacími systémy. Hodinky měří jednou za sekundu a rychlý běh čtou níž, takže se s tvými čísly nedají přímo srovnat. O úroveň výš studie našly jen o málo víc celkové vzdálenosti (0–3 %), ale až o 30 % víc rychlého běhu, a v Anglii nižší ligy běhaly rychle dokonce víc.",
        levelName: { level in
            switch level {
            case .eliteProfessional: "Elitní profesionálové"
            case .lowerProfessional: "Nižší profesionálové"
            case .semiProfessional: "Poloprofesionálové"
            case .regionalAmateur: "Regionální amatéři"
            }
        },
        levelSample: { level in
            switch level {
            case .eliteProfessional: "Norsko, nejvyšší liga · Sæterbakken 2019 · rychlost: Brazílie, Silva 2025"
            case .lowerProfessional: "Norsko, druhá liga · Sæterbakken 2019"
            case .semiProfessional: "Anglie, 6. úroveň · Jackson 2025"
            case .regionalAmateur: "Portugalsko, regionální liga · Miguel 2022 · rychlost: Gordon"
            }
        },
        gapCompetition: { "Na medián soutěže \($0) ti chybí zhruba \($1) (+\($2) %)." },
        gapUncertainty: { "Medián z mála hráčů je nejistý, tenhle zhruba o ±\($0): ber to jako hrubé vodítko, ne jako cíl." },
        gapSameLevel: { "Medián soutěže \($0) je od tvé hodnoty blíž, než je jeho nejistota: zhruba stejná úroveň." },
        studyStep: { "V aplikaci zatím náročnější soutěž není. Ve studiích znamenala úroveň výš až o \($1) % víc, někdy nic: pro tebe až \($0). Orientačně." },
        studyNoDifference: "V aplikaci zatím náročnější soutěž není a studie mezi úrovněmi nenašly jasný rozdíl v nejvyšší rychlosti v zápase.",
        sprintsNoStudies: "Studie uvádějí vzdálenost sprintů, ne počty srovnatelné s hodinkami, proto tu u sprintů hodnoty ze studií nejsou.",
        consentMedians: { "Mediány tvé soutěže, z aspoň \($0) hráčů a bez jmen, pro hráče jiných soutěží" }
    )

    static let de = LevelStrings(
        title: "Spielklassen",
        openLevels: "Spielklassen vergleichen",
        shortDistance: "Distanz",
        shortHighSpeed: "Schnelle Läufe",
        shortSprints: "Sprints",
        shortTopSpeed: "Höchsttempo",
        demandHeader: "Wie fordernd ist deine Liga",
        yourCompetition: { "Deine Liga: \($0)" },
        demandPlace: { "Platz \($0) von \($1) Ligen in der App nach Laufanforderung." },
        demandPlaceCountry: { "Platz \($1) von \($2) Ligen (\($0)) in der App nach Laufanforderung." },
        demandIndex: { "Anforderungsindex \($0): 100 ist die mittlere Liga in der App. Er mittelt die vier Mediane deiner Liga, jeweils im Verhältnis zur Mitte aller Ligen; schnelle Läufe und Sprints, die sich am stärksten unterscheiden, zählen daher am meisten." },
        onlyCompetition: "Deine Liga ist bisher die einzige in der App mit genug Spielern.",
        ownTooFew: { "In deiner Liga haben \($0) von \($1) Spielern, die ein Median braucht, genug Spielminuten." },
        noCompetition: "Lege deine Liga unter Verein & Spielplan fest, um sie mit anderen zu vergleichen.",
        notSharing: "Teile deine Wochen in deiner Liga, um die Mediane der Ligen in der App zu sehen. Die Studien unten funktionieren auch ohne Teilen.",
        yourValue: "Du, letzte 6 Wochen",
        notEnoughMinutes: { "Deine Werte erscheinen ab \($1) Spielminuten in den letzten 6 Wochen (du hast \($0))." },
        players: { "\($0) Spieler" },
        yours: "Deine",
        youDiff: { "Du \($0)" },
        nextLevelHeader: "Nächste Stufe",
        inAppHeader: "Ligen in der App",
        inAppFooter: { "Mediane der Spieler, die teilen: Spiele ab 30 Minuten in den letzten 6 Wochen, Spieler mit mindestens \($1) Spielminuten, ohne Torhüter. Eine Liga erscheint ab \($0) solchen Spielern, Namen werden nicht gezeigt. Alle misst dieselbe Uhr, daher ist der Vergleich fair, aber ein Median weniger Spieler schwankt trotzdem stark." },
        studiesHeader: "Aus Studien · andere Geräte, ungefähr",
        studiesFooter: "Mittelwerte pro ganzem Spiel aus Studien mit 10–20-Hz-GPS-Westen oder Trackingsystemen. Die Uhr misst einmal pro Sekunde und erfasst schnelle Läufe niedriger, daher sind diese Werte nicht direkt mit deinen vergleichbar. Eine Stufe höher fanden Studien kaum mehr Gesamtdistanz (0–3 %), aber bis zu etwa 30 % mehr schnelle Läufe, und in England liefen die unteren Ligen sogar mehr.",
        levelName: { level in
            switch level {
            case .eliteProfessional: "Profis, Spitzenliga"
            case .lowerProfessional: "Profis, untere Liga"
            case .semiProfessional: "Halbprofis"
            case .regionalAmateur: "Regionale Amateure"
            }
        },
        levelSample: { level in
            switch level {
            case .eliteProfessional: "Norwegen, höchste Liga · Sæterbakken 2019 · Tempo: Brasilien, Silva 2025"
            case .lowerProfessional: "Norwegen, zweite Liga · Sæterbakken 2019"
            case .semiProfessional: "England, 6. Liga · Jackson 2025"
            case .regionalAmateur: "Portugal, Regionalliga · Miguel 2022 · Tempo: Gordon"
            }
        },
        gapCompetition: { "Bis zum Median von \($0) fehlen dir etwa \($1) (+\($2) %)." },
        gapUncertainty: { "Ein Median weniger Spieler ist unsicher, dieser um etwa ±\($0): ein grober Anhaltspunkt, kein Ziel." },
        gapSameLevel: { "Der Median von \($0) liegt innerhalb seiner Unsicherheit bei deinem Wert: etwa dieselbe Stufe." },
        studyStep: { "In der App gibt es noch keine forderndere Liga. In Studien bedeutete eine Stufe höher bis zu \($1) % mehr davon, manchmal nichts: für dich bis zu \($0). Ungefähr." },
        studyNoDifference: "In der App gibt es noch keine forderndere Liga, und Studien fanden beim Höchsttempo im Spiel keinen klaren Unterschied zwischen den Spielklassen.",
        sprintsNoStudies: "Studien geben die Sprintdistanz an, keine mit der Uhr vergleichbaren Anzahlen, daher gibt es hier für Sprints keine Studienwerte.",
        consentMedians: { "Mediane deiner Liga, aus mindestens \($0) Spielern und ohne Namen, für Spieler anderer Ligen" }
    )

    static let fr = LevelStrings(
        title: "Niveaux",
        openLevels: "Comparer les niveaux",
        shortDistance: "Distance",
        shortHighSpeed: "Course rapide",
        shortSprints: "Sprints",
        shortTopSpeed: "Vitesse max.",
        demandHeader: "L’exigence de votre compétition",
        yourCompetition: { "Votre compétition : \($0)" },
        demandPlace: { "Rang \($0) sur \($1) compétitions de l’app pour l’exigence de course." },
        demandPlaceCountry: { "Rang \($1) sur \($2) compétitions (\($0)) de l’app pour l’exigence de course." },
        demandIndex: { "Indice d’exigence \($0) : 100 correspond à la compétition du milieu dans l’app. Il fait la moyenne des quatre médianes de votre compétition, chacune rapportée au milieu de toutes les compétitions ; la course rapide et les sprints, qui varient le plus, pèsent donc le plus." },
        onlyCompetition: "Votre compétition est pour l’instant la seule de l’app avec assez de joueurs.",
        ownTooFew: { "Dans votre compétition, \($0) des \($1) joueurs nécessaires à une médiane ont assez de minutes de match." },
        noCompetition: "Indiquez votre compétition dans Club et calendrier pour la comparer aux autres.",
        notSharing: "Partagez vos semaines dans votre compétition pour voir les médianes des compétitions de l’app. Les études ci-dessous fonctionnent sans partage.",
        yourValue: "Vous, 6 dernières semaines",
        notEnoughMinutes: { "Vos valeurs apparaissent à partir de \($1) minutes de match sur les 6 dernières semaines (vous en avez \($0))." },
        players: { $0 <= 1 ? "\($0) joueur" : "\($0) joueurs" },
        yours: "La vôtre",
        youDiff: { "Vous \($0)" },
        nextLevelHeader: "Niveau suivant",
        inAppHeader: "Compétitions dans l’app",
        inAppFooter: { "Médianes des joueurs qui partagent : matchs d’au moins 30 minutes sur les 6 dernières semaines, joueurs avec au moins \($1) minutes de match, sans les gardiens. Une compétition apparaît à partir de \($0) tels joueurs et aucun nom n’est affiché. Tous sont mesurés par la même montre, la comparaison est donc équitable, mais une médiane de peu de joueurs bouge encore beaucoup." },
        studiesHeader: "D’après des études · autres appareils, approximatif",
        studiesFooter: "Moyennes par match complet issues d’études avec gilets GPS de 10–20 Hz ou systèmes de suivi. La montre mesure une fois par seconde et sous-estime la course rapide, ces valeurs ne sont donc pas directement comparables aux vôtres. Un niveau au-dessus, les études ont trouvé à peine plus de distance totale (0–3 %) mais jusqu’à environ 30 % de course rapide en plus, et en Angleterre les divisions inférieures couraient même davantage.",
        levelName: { level in
            switch level {
            case .eliteProfessional: "Professionnels de haut niveau"
            case .lowerProfessional: "Professionnels, division inférieure"
            case .semiProfessional: "Semi-professionnels"
            case .regionalAmateur: "Amateurs régionaux"
            }
        },
        levelSample: { level in
            switch level {
            case .eliteProfessional: "Norvège, première division · Sæterbakken 2019 · vitesse : Brésil, Silva 2025"
            case .lowerProfessional: "Norvège, deuxième division · Sæterbakken 2019"
            case .semiProfessional: "Angleterre, 6e division · Jackson 2025"
            case .regionalAmateur: "Portugal, ligue régionale · Miguel 2022 · vitesse : Gordon"
            }
        },
        gapCompetition: { "Pour atteindre la médiane de \($0), il vous faudrait environ \($1) (+\($2) %)." },
        gapUncertainty: { "Une médiane de peu de joueurs est incertaine, celle-ci d’environ ±\($0) : un repère grossier, pas un objectif." },
        gapSameLevel: { "La médiane de \($0) est à moins de son incertitude de votre valeur : à peu près le même niveau." },
        studyStep: { "Pas encore de compétition plus exigeante dans l’app. Dans les études, un niveau au-dessus signifiait jusqu’à \($1) % de plus, parfois rien : pour vous jusqu’à \($0). Approximatif." },
        studyNoDifference: "Pas encore de compétition plus exigeante dans l’app, et les études n’ont pas trouvé de différence nette de vitesse maximale en match entre les niveaux.",
        sprintsNoStudies: "Les études donnent la distance de sprint, pas des nombres comparables à la montre : il n’y a donc pas de valeurs d’études pour les sprints.",
        consentMedians: { "Les médianes de votre compétition, d’au moins \($0) joueurs et sans noms, pour les joueurs d’autres compétitions" }
    )

    static let es = LevelStrings(
        title: "Niveles",
        openLevels: "Comparar niveles",
        shortDistance: "Distancia",
        shortHighSpeed: "Carrera rápida",
        shortSprints: "Sprints",
        shortTopSpeed: "Vel. máx.",
        demandHeader: "Lo exigente que es tu competición",
        yourCompetition: { "Tu competición: \($0)" },
        demandPlace: { "Puesto \($0) de \($1) competiciones de la app por exigencia de carrera." },
        demandPlaceCountry: { "Puesto \($1) de \($2) competiciones (\($0)) de la app por exigencia de carrera." },
        demandIndex: { "Índice de exigencia \($0): 100 es la competición del medio en la app. Promedia las cuatro medianas de tu competición, cada una frente al centro de todas las competiciones, así que la carrera rápida y los sprints, que más varían, pesan más." },
        onlyCompetition: "Por ahora tu competición es la única de la app con suficientes jugadores.",
        ownTooFew: { "En tu competición tienen suficientes minutos de partido \($0) de los \($1) jugadores que necesita una mediana." },
        noCompetition: "Indica tu competición en Club y calendario para compararla con otras.",
        notSharing: "Comparte tus semanas en tu competición para ver las medianas de las competiciones de la app. Los estudios de abajo funcionan sin compartir.",
        yourValue: "Tú, últimas 6 semanas",
        notEnoughMinutes: { "Tus valores aparecen a partir de \($1) minutos de partido en las últimas 6 semanas (tienes \($0))." },
        players: { $0 == 1 ? "1 jugador" : "\($0) jugadores" },
        yours: "La tuya",
        youDiff: { "Tú \($0)" },
        nextLevelHeader: "Nivel siguiente",
        inAppHeader: "Competiciones en la app",
        inAppFooter: { "Medianas de los jugadores que comparten: partidos de al menos 30 minutos en las últimas 6 semanas, jugadores con al menos \($1) minutos de partido, sin porteros. Una competición aparece desde \($0) jugadores así y no se muestra ningún nombre. A todos los mide el mismo reloj, así que la comparación es justa, pero una mediana de pocos jugadores aún se mueve mucho." },
        studiesHeader: "De estudios · otros dispositivos, aproximado",
        studiesFooter: "Medias por partido completo de estudios con chalecos GPS de 10–20 Hz o sistemas de seguimiento. El reloj mide una vez por segundo y registra menos carrera rápida, así que no se pueden comparar directamente con tus números. Un nivel más arriba, los estudios hallaron apenas más distancia total (0–3 %) pero hasta un 30 % más de carrera rápida, y en Inglaterra las ligas inferiores incluso corrían más.",
        levelName: { level in
            switch level {
            case .eliteProfessional: "Profesionales de élite"
            case .lowerProfessional: "Profesionales de categoría inferior"
            case .semiProfessional: "Semiprofesionales"
            case .regionalAmateur: "Aficionados regionales"
            }
        },
        levelSample: { level in
            switch level {
            case .eliteProfessional: "Noruega, primera división · Sæterbakken 2019 · velocidad: Brasil, Silva 2025"
            case .lowerProfessional: "Noruega, segunda división · Sæterbakken 2019"
            case .semiProfessional: "Inglaterra, 6.ª categoría · Jackson 2025"
            case .regionalAmateur: "Portugal, liga regional · Miguel 2022 · velocidad: Gordon"
            }
        },
        gapCompetition: { "Para llegar a la mediana de \($0) te faltarían unos \($1) (+\($2) %)." },
        gapUncertainty: { "Una mediana de pocos jugadores es incierta, esta en unos ±\($0): una guía aproximada, no un objetivo." },
        gapSameLevel: { "La mediana de \($0) está dentro de su incertidumbre respecto a tu valor: más o menos el mismo nivel." },
        studyStep: { "Aún no hay una competición más exigente en la app. En los estudios, un nivel más arriba suponía hasta un \($1) % más, a veces nada: para ti hasta \($0). Aproximado." },
        studyNoDifference: "Aún no hay una competición más exigente en la app, y los estudios no hallaron una diferencia clara de velocidad máxima en partido entre niveles.",
        sprintsNoStudies: "Los estudios dan la distancia de sprint, no cifras comparables con el reloj, así que aquí no hay valores de estudios para los sprints.",
        consentMedians: { "Las medianas de tu competición, de al menos \($0) jugadores y sin nombres, para jugadores de otras competiciones" }
    )

    static let pl = LevelStrings(
        title: "Poziomy",
        openLevels: "Porównaj poziomy",
        shortDistance: "Dystans",
        shortHighSpeed: "Szybki bieg",
        shortSprints: "Sprinty",
        shortTopSpeed: "Prędk. maks.",
        demandHeader: "Jak wymagające są twoje rozgrywki",
        yourCompetition: { "Twoje rozgrywki: \($0)" },
        demandPlace: { "Miejsce \($0) z \($1) rozgrywek w aplikacji pod względem wymagań biegowych." },
        demandPlaceCountry: { "Miejsce \($1) z \($2) rozgrywek (\($0)) w aplikacji pod względem wymagań biegowych." },
        demandIndex: { "Wskaźnik wymagań \($0): 100 to środkowe rozgrywki w aplikacji. Uśrednia cztery mediany twoich rozgrywek, każdą względem środka wszystkich rozgrywek, więc najwięcej ważą szybki bieg i sprinty, które różnią się najbardziej." },
        onlyCompetition: "Na razie twoje rozgrywki są jedyne w aplikacji z wystarczającą liczbą zawodników.",
        ownTooFew: { "W twoich rozgrywkach wystarczająco dużo minut meczowych ma \($0) z \($1) zawodników potrzebnych do mediany." },
        noCompetition: "Ustaw swoje rozgrywki w Klub i terminarz, aby porównać je z innymi.",
        notSharing: "Udostępniaj swoje tygodnie w rozgrywkach, aby zobaczyć mediany rozgrywek w aplikacji. Badania poniżej działają bez udostępniania.",
        yourValue: "Ty, ostatnie 6 tygodni",
        notEnoughMinutes: { "Twoje wartości pojawią się od \($1) minut meczowych w ostatnich 6 tygodniach (masz \($0))." },
        players: { $0 == 1 ? "1 zawodnik" : "\($0) zawodników" },
        yours: "Twoje",
        youDiff: { "Ty \($0)" },
        nextLevelHeader: "Kolejny poziom",
        inAppHeader: "Rozgrywki w aplikacji",
        inAppFooter: { "Mediany zawodników, którzy udostępniają: mecze od 30 minut w ostatnich 6 tygodniach, zawodnicy z co najmniej \($1) minutami meczowymi, bez bramkarzy. Rozgrywki pojawiają się od \($0) takich zawodników i nie pokazujemy żadnych nazw. Wszystkich mierzy ten sam zegarek, więc porównanie jest uczciwe, ale mediana z niewielu zawodników wciąż mocno się waha." },
        studiesHeader: "Z badań · inne urządzenia, orientacyjnie",
        studiesFooter: "Średnie na cały mecz z badań z kamizelkami GPS 10–20 Hz lub systemami śledzenia. Zegarek mierzy raz na sekundę i zaniża szybki bieg, więc tych wartości nie da się wprost porównać z twoimi. Poziom wyżej badania wykazały niewiele więcej dystansu (0–3 %), ale do około 30 % więcej szybkiego biegu, a w Anglii niższe ligi biegały nawet więcej.",
        levelName: { level in
            switch level {
            case .eliteProfessional: "Zawodowcy, elita"
            case .lowerProfessional: "Zawodowcy, niższa liga"
            case .semiProfessional: "Półzawodowcy"
            case .regionalAmateur: "Amatorzy regionalni"
            }
        },
        levelSample: { level in
            switch level {
            case .eliteProfessional: "Norwegia, najwyższa liga · Sæterbakken 2019 · prędkość: Brazylia, Silva 2025"
            case .lowerProfessional: "Norwegia, druga liga · Sæterbakken 2019"
            case .semiProfessional: "Anglia, 6. poziom · Jackson 2025"
            case .regionalAmateur: "Portugalia, liga regionalna · Miguel 2022 · prędkość: Gordon"
            }
        },
        gapCompetition: { "Do mediany rozgrywek \($0) brakuje ci około \($1) (+\($2) %)." },
        gapUncertainty: { "Mediana z niewielu zawodników jest niepewna, ta o około ±\($0): to zgrubna wskazówka, nie cel." },
        gapSameLevel: { "Mediana rozgrywek \($0) mieści się w swojej niepewności od twojej wartości: mniej więcej ten sam poziom." },
        studyStep: { "W aplikacji nie ma jeszcze bardziej wymagających rozgrywek. W badaniach poziom wyżej oznaczał do \($1) % więcej, czasem nic: dla ciebie do \($0). Orientacyjnie." },
        studyNoDifference: "W aplikacji nie ma jeszcze bardziej wymagających rozgrywek, a badania nie wykazały wyraźnej różnicy prędkości maksymalnej w meczu między poziomami.",
        sprintsNoStudies: "Badania podają dystans sprintów, a nie liczby porównywalne z zegarkiem, dlatego nie ma tu wartości z badań dla sprintów.",
        consentMedians: { "Mediany twoich rozgrywek, z co najmniej \($0) zawodników i bez nazw, dla zawodników innych rozgrywek" }
    )
}

extension ComparisonMetric {
    /// A rise or a gap, rounded so it claims no false precision: "+90 m / 90 min", "+0,4 km / 90 min",
    /// "+0,8 / 90 min", "+1,8 km/h"; without the sign for an uncertainty ("40 m / 90 min").
    public func formattedAmount(_ value: Double, signed: Bool = true, language: AppLanguage = .current) -> String {
        let c = L10n.communityStrings(language)
        let size = abs(value)
        let number = switch self {
        case .distance: Format.number(size / 1000, digits: 1, language: language)
        case .highSpeed: "\(Int((size / 10).rounded()) * 10)"
        case .sprints, .accelerations: Format.number(size, digits: 1, language: language)
        case .topSpeed: Format.number(size * 3.6, digits: 1, language: language)
        }
        let zero = !number.contains { $0.isNumber && $0 != "0" }
        let sign = !signed ? "" : zero ? "±" : value < 0 ? "−" : "+"
        switch self {
        case .distance: return sign + c.per90(number + " km")
        case .highSpeed: return sign + c.per90(number + " m")
        case .sprints, .accelerations: return sign + c.per90(number)
        case .topSpeed: return sign + number + " km/h"
        }
    }

    /// A study's value per full match: "11,15 km", "1060 m", "29,1–31,6 km/h".
    public func formattedStudy(_ value: StudyValue, language: AppLanguage = .current) -> String {
        func one(_ v: Double) -> String {
            switch self {
            case .distance: Format.kilometers(v, language: language)
            case .highSpeed: "\(Int(v.rounded())) m"
            case .sprints, .accelerations: Format.number(v, digits: 1, language: language)
            case .topSpeed: Format.number(v * 3.6, digits: 1, language: language)
            }
        }
        let unit = self == .topSpeed ? " km/h" : ""
        if let mean = value.mean { return one(mean) + unit }
        if let low = value.low, let high = value.high { return one(low) + "–" + one(high) + unit }
        return "–"
    }
}

extension LevelGap {
    /// The sentence under "Next level"; `nil` for nothing to say.
    public func text(_ metric: ComparisonMetric, language: AppLanguage = .current) -> String {
        let s = LevelStrings.strings(language)
        switch self {
        case let .competition(name, _, difference, percent, uncertainty):
            let main = s.gapCompetition(name, metric.formattedAmount(difference, language: language), Int(percent.rounded()))
            guard let uncertainty else { return main }
            return main + " " + s.gapUncertainty(metric.formattedAmount(uncertainty, signed: false, language: language))
        case let .sameLevel(name):
            return s.gapSameLevel(name)
        case let .studyStep(difference, percent):
            return s.studyStep(metric.formattedAmount(difference, language: language), Int(percent.rounded()))
        case .noStudyDifference:
            return s.studyNoDifference
        }
    }
}
