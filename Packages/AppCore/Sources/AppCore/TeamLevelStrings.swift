import Foundation

/// Text for the competition level, the team's trainings a week and the ambition (CompetitionLevel.swift)
/// in the six app languages. Czech competition names stay Czech everywhere (`CzechCompetitions`).
public struct TeamLevelStrings: Sendable {
    public let header: String
    /// Picker label for the Czech competition list.
    public let competition: String
    /// Picker label for the class outside Czechia.
    public let level: String
    public let notSet: String
    public let levelTitle: @Sendable (CompetitionLevel) -> String
    /// One line under a class: what kind of league and how often such teams usually train.
    public let levelExample: @Sendable (CompetitionLevel) -> String
    public let trainingsQuestion: String
    /// "2× a week"; 0 means matches only.
    public let timesAWeek: @Sendable (Int) -> String
    /// Team trainings a week in the schedule.
    public let fromSchedule: @Sendable (Int) -> String
    public let fromAnswer: String
    /// Class name, its default trainings a week.
    public let levelEstimate: @Sendable (String, Int) -> String
    public let unknownLevel: String
    public let whyWeAsk: String
    public let ambition: String
    public let ambitionTitle: @Sendable (LevelAmbition) -> String
    public let ambitionDetail: @Sendable (LevelAmbition) -> String
    /// A plan's typical baseline week and the team trainings it was sized for.
    public let baselineTypicalTeam: @Sendable (Int, Int) -> String
    /// The folded "next level" row on the Levels screen.
    public let nextLevelFolded: String
    /// The median of the player's competition, with its unit.
    public let ownMedian: @Sendable (String) -> String
    public let keepUpHint: String
    /// Back from the player's own count to the estimate.
    public let useEstimate: String
    /// Over a week plan without a single extra: the guessed number of team trainings (2 or more) is why.
    public let emptyWeek: @Sendable (Int) -> String

    public static var current: TeamLevelStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> TeamLevelStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

extension TeamLevelStrings {
    static let en = TeamLevelStrings(
        header: "Your level",
        competition: "Competition",
        level: "Level",
        notSet: "Don't know",
        levelTitle: { level in
            switch level {
            case .professional: "Professional"
            case .semiProfessional: "Semi-professional"
            case .upperAmateur: "Top amateur"
            case .regionalAmateur: "Regional amateur"
            case .amateur: "Amateur"
            case .lowerAmateur: "Lower amateur"
            case .recreational: "Recreational"
            }
        },
        levelExample: { level in
            switch level {
            case .professional: "The two highest leagues, training almost every day"
            case .semiProfessional: "Third tier, many players work besides football"
            case .upperAmateur: "Fourth tier, three or four trainings a week"
            case .regionalAmateur: "Upper regional leagues, two or three trainings a week"
            case .amateur: "Lower regional leagues, one or two trainings a week"
            case .lowerAmateur: "District leagues, about one training a week"
            case .recreational: "Veterans, company and indoor leagues"
            }
        },
        trainingsQuestion: "Team trainings a week",
        timesAWeek: { $0 == 0 ? "Matches only" : "\($0)× a week" },
        fromSchedule: { "From your team's schedule: \($0) \(simplePlural($0, "training", "trainings")) a week." },
        fromAnswer: "You set how often your team trains.",
        levelEstimate: { level, n in
            "An estimate for \(level): \(n) \(simplePlural(n, "training", "trainings")) a week. Change it if your team trains differently."
        },
        unknownLevel: "We don't know your competition yet, so we count on a typical amateur: two trainings and a match a week. Change it.",
        whyWeAsk: "Why we ask: how often your team trains sets your extras and the starting week of a plan; the competition is only a first guess. Neither leaves your iPhone.",
        ambition: "What you aim for",
        ambitionTitle: { ambition in
            switch ambition {
            case .keepUp: "Keep up with my competition"
            case .improve: "Get better"
            case .stepUp: "Get ready for a higher level"
            }
        },
        ambitionDetail: { ambition in
            switch ambition {
            case .keepUp: "The minimum that keeps you fit for your matches: one strength session a week, extra running only if your team trains at most once."
            case .improve: "The usual extras around your team's week."
            case .stepUp: "The usual extras, and the Levels screen shows what the next competition up runs."
            }
        },
        baselineTypicalTeam: { load, n in
            "Baseline week: about \(load), a typical week with \(n) team \(simplePlural(n, "training", "trainings")) and a match. After three normal weeks with the app it becomes your own."
        },
        nextLevelFolded: "One level up",
        ownMedian: { "Middle player of your competition: \($0)" },
        keepUpHint: "You aim to keep up with your competition, so the next level stays folded.",
        useEstimate: "Use the estimate",
        emptyWeek: { "No extras this week. We don't know how often your team trains, so we count on \($0) \(simplePlural($0, "training", "trainings")) a week, and with that you need no extra running. If your team trains less, change it and the plan adds more." }
    )

    static let cs = TeamLevelStrings(
        header: "Tvoje úroveň",
        competition: "Soutěž",
        level: "Úroveň",
        notSet: "Nevím",
        levelTitle: { level in
            switch level {
            case .professional: "Profesionálové"
            case .semiProfessional: "Poloprofesionálové"
            case .upperAmateur: "Vyšší amatéři"
            case .regionalAmateur: "Krajští amatéři"
            case .amateur: "Amatéři"
            case .lowerAmateur: "Nižší amatéři"
            case .recreational: "Rekreační fotbal"
            }
        },
        levelExample: { level in
            switch level {
            case .professional: "Nejvyšší dvě ligy, trénink skoro denně"
            case .semiProfessional: "Třetí liga, hodně hráčů vedle fotbalu pracuje"
            case .upperAmateur: "Čtvrtá liga, tři až čtyři tréninky týdně"
            case .regionalAmateur: "Vyšší krajské soutěže, dva až tři tréninky týdně"
            case .amateur: "Nižší krajské soutěže, jeden až dva tréninky týdně"
            case .lowerAmateur: "Okresní soutěže, asi jeden trénink týdně"
            case .recreational: "Veteráni, firemní a halové ligy"
            }
        },
        trainingsQuestion: "Týmové tréninky týdně",
        timesAWeek: { $0 == 0 ? "Jen zápasy" : "\($0)× týdně" },
        fromSchedule: { "Podle rozvrhu týmu: \($0) \(czechPlural($0, one: "trénink", few: "tréninky", many: "tréninků")) týdně." },
        fromAnswer: "Počet týmových tréninků jsi zadal sám.",
        levelEstimate: { level, n in
            "Odhad pro úroveň \(level): \(n) \(czechPlural(n, one: "trénink", few: "tréninky", many: "tréninků")) týdně. Uprav, pokud tvůj tým trénuje jinak."
        },
        unknownLevel: "Zatím nevíme, jakou soutěž hraješ, proto počítáme s typickým amatérem: dva tréninky a zápas týdně. Uprav si to.",
        whyWeAsk: "Proč se ptáme: podle počtu týmových tréninků se řídí doplňky a výchozí týden plánu, soutěž je jen první odhad. Nic z toho neodchází z iPhonu.",
        ambition: "Kam míříš",
        ambitionTitle: { ambition in
            switch ambition {
            case .keepUp: "Držet krok se soutěží"
            case .improve: "Zlepšit se"
            case .stepUp: "Připravit se na vyšší úroveň"
            }
        },
        ambitionDetail: { ambition in
            switch ambition {
            case .keepUp: "Minimum, které tě udrží v kondici na zápasy: jedna silová jednotka týdně, běhání navíc jen když tým trénuje nejvýš jednou."
            case .improve: "Obvyklé doplňky kolem týmového týdne."
            case .stepUp: "Obvyklé doplňky a obrazovka Úrovně ukáže, co naběhá soutěž o stupeň výš."
            }
        },
        baselineTypicalTeam: { load, n in
            "Výchozí týden: asi \(load), typický týden s \(n) \(czechPlural(n, one: "týmovým tréninkem", few: "týmovými tréninky", many: "týmovými tréninky")) a zápasem. Po třech běžných týdnech s aplikací bude tvůj vlastní."
        },
        nextLevelFolded: "O úroveň výš",
        ownMedian: { "Prostřední hráč tvé soutěže: \($0)" },
        keepUpHint: "Chceš držet krok se svou soutěží, proto je vyšší úroveň sbalená.",
        useEstimate: "Použít odhad",
        emptyWeek: { "Tento týden nic navíc. Nevíme, kolikrát týdně tvůj tým trénuje, takže bereme \($0) \(czechPlural($0, one: "trénink", few: "tréninky", many: "tréninků")) týdně a při tom běhání navíc nepotřebuješ. Pokud trénujete méně, změň to a plán ti něco přidá." }
    )

    static let de = TeamLevelStrings(
        header: "Dein Niveau",
        competition: "Liga",
        level: "Niveau",
        notSet: "Weiß nicht",
        levelTitle: { level in
            switch level {
            case .professional: "Profis"
            case .semiProfessional: "Halbprofis"
            case .upperAmateur: "Obere Amateure"
            case .regionalAmateur: "Regionale Amateure"
            case .amateur: "Amateure"
            case .lowerAmateur: "Untere Amateure"
            case .recreational: "Freizeitfußball"
            }
        },
        levelExample: { level in
            switch level {
            case .professional: "Die zwei höchsten Ligen, fast täglich Training"
            case .semiProfessional: "Dritte Liga, viele Spieler arbeiten nebenher"
            case .upperAmateur: "Vierte Liga, drei bis vier Trainings pro Woche"
            case .regionalAmateur: "Ober- und Verbandsligen, zwei bis drei Trainings pro Woche"
            case .amateur: "Landes- und Bezirksligen, ein bis zwei Trainings pro Woche"
            case .lowerAmateur: "Kreisligen, etwa ein Training pro Woche"
            case .recreational: "Alte Herren, Betriebs- und Hallenligen"
            }
        },
        trainingsQuestion: "Mannschaftstrainings pro Woche",
        timesAWeek: { $0 == 0 ? "Nur Spiele" : "\($0)× pro Woche" },
        fromSchedule: { "Laut Trainingsplan deines Teams: \($0) \(simplePlural($0, "Training", "Trainings")) pro Woche." },
        fromAnswer: "Du hast angegeben, wie oft dein Team trainiert.",
        levelEstimate: { level, n in
            "Schätzung für \(level): \(n) \(simplePlural(n, "Training", "Trainings")) pro Woche. Ändere es, wenn dein Team anders trainiert."
        },
        unknownLevel: "Wir kennen deine Liga noch nicht und rechnen mit einem typischen Amateur: zwei Trainings und ein Spiel pro Woche. Ändere es.",
        whyWeAsk: "Warum wir fragen: Wie oft dein Team trainiert, bestimmt deine Zusatzeinheiten und die Ausgangswoche eines Plans; die Liga ist nur eine erste Schätzung. Beides bleibt auf deinem iPhone.",
        ambition: "Dein Ziel",
        ambitionTitle: { ambition in
            switch ambition {
            case .keepUp: "Mit meiner Liga mithalten"
            case .improve: "Besser werden"
            case .stepUp: "Mich auf eine höhere Liga vorbereiten"
            }
        },
        ambitionDetail: { ambition in
            switch ambition {
            case .keepUp: "Das Minimum, das dich für deine Spiele fit hält: eine Krafteinheit pro Woche, zusätzliches Laufen nur, wenn dein Team höchstens einmal trainiert."
            case .improve: "Die üblichen Zusatzeinheiten rund um die Teamwoche."
            case .stepUp: "Die üblichen Zusatzeinheiten, und der Bildschirm „Spielklassen“ zeigt, was die nächsthöhere Liga läuft."
            }
        },
        baselineTypicalTeam: { load, n in
            "Ausgangswoche: etwa \(load), eine typische Woche mit \(n) \(simplePlural(n, "Mannschaftstraining", "Mannschaftstrainings")) und einem Spiel. Nach drei normalen Wochen mit der App wird sie deine eigene."
        },
        nextLevelFolded: "Eine Stufe höher",
        ownMedian: { "Mittlerer Spieler deiner Liga: \($0)" },
        keepUpHint: "Du willst mit deiner Liga mithalten, daher bleibt die nächste Stufe eingeklappt.",
        useEstimate: "Schätzung verwenden",
        emptyWeek: { "Diese Woche nichts Zusätzliches. Wir wissen nicht, wie oft dein Team trainiert, und rechnen mit \($0) \(simplePlural($0, "Training", "Trainings")) pro Woche; damit brauchst du kein zusätzliches Laufen. Trainiert ihr seltener, ändere es, dann kommt mehr in den Plan." }
    )

    static let fr = TeamLevelStrings(
        header: "Ton niveau",
        competition: "Championnat",
        level: "Niveau",
        notSet: "Je ne sais pas",
        levelTitle: { level in
            switch level {
            case .professional: "Professionnel"
            case .semiProfessional: "Semi-professionnel"
            case .upperAmateur: "Amateur de haut niveau"
            case .regionalAmateur: "Amateur régional"
            case .amateur: "Amateur"
            case .lowerAmateur: "Amateur de district"
            case .recreational: "Loisir"
            }
        },
        levelExample: { level in
            switch level {
            case .professional: "Les deux premières divisions, entraînement presque tous les jours"
            case .semiProfessional: "Troisième division, beaucoup de joueurs travaillent à côté"
            case .upperAmateur: "Quatrième division, trois ou quatre entraînements par semaine"
            case .regionalAmateur: "Ligues régionales supérieures, deux ou trois entraînements par semaine"
            case .amateur: "Ligues régionales inférieures, un ou deux entraînements par semaine"
            case .lowerAmateur: "Ligues de district, environ un entraînement par semaine"
            case .recreational: "Vétérans, ligues d’entreprise et en salle"
            }
        },
        trainingsQuestion: "Entraînements d’équipe par semaine",
        timesAWeek: { $0 == 0 ? "Matchs seulement" : "\($0) fois par semaine" },
        fromSchedule: { "D’après le planning de ton équipe : \($0) \($0 <= 1 ? "entraînement" : "entraînements") par semaine." },
        fromAnswer: "Tu as indiqué la fréquence des entraînements de ton équipe.",
        levelEstimate: { level, n in
            "Estimation pour \(level) : \(n) \(n <= 1 ? "entraînement" : "entraînements") par semaine. Modifie-la si ton équipe s’entraîne autrement."
        },
        unknownLevel: "Nous ne connaissons pas encore ton championnat : nous partons d’un amateur type, deux entraînements et un match par semaine. Modifie-le.",
        whyWeAsk: "Pourquoi nous demandons : la fréquence des entraînements de ton équipe règle tes séances en plus et la semaine de départ d’un plan ; le championnat n’est qu’une première estimation. Rien de cela ne quitte ton iPhone.",
        ambition: "Ton objectif",
        ambitionTitle: { ambition in
            switch ambition {
            case .keepUp: "Tenir le rythme de mon championnat"
            case .improve: "Progresser"
            case .stepUp: "Me préparer à un niveau supérieur"
            }
        },
        ambitionDetail: { ambition in
            switch ambition {
            case .keepUp: "Le minimum pour rester en forme pour tes matchs : une séance de force par semaine, de la course en plus seulement si ton équipe s’entraîne au plus une fois."
            case .improve: "Les séances en plus habituelles autour de la semaine de ton équipe."
            case .stepUp: "Les séances en plus habituelles, et l’écran Niveaux montre ce que court le championnat du dessus."
            }
        },
        baselineTypicalTeam: { load, n in
            "Semaine de référence : environ \(load), une semaine type avec \(n) \(n <= 1 ? "entraînement d’équipe" : "entraînements d’équipe") et un match. Après trois semaines normales avec l’app, elle devient la tienne."
        },
        nextLevelFolded: "Un niveau au-dessus",
        ownMedian: { "Joueur médian de ton championnat : \($0)" },
        keepUpHint: "Tu veux tenir le rythme de ton championnat, le niveau au-dessus reste donc replié.",
        useEstimate: "Utiliser l’estimation",
        emptyWeek: { "Rien en plus cette semaine. Nous ne savons pas combien de fois ton équipe s’entraîne : nous comptons \($0) \($0 <= 1 ? "entraînement" : "entraînements") par semaine, et avec ça tu n’as pas besoin de courir en plus. Si elle s’entraîne moins, change-le et le plan en ajoutera." }
    )

    static let es = TeamLevelStrings(
        header: "Tu nivel",
        competition: "Competición",
        level: "Nivel",
        notSet: "No lo sé",
        levelTitle: { level in
            switch level {
            case .professional: "Profesional"
            case .semiProfessional: "Semiprofesional"
            case .upperAmateur: "Amateur de nivel alto"
            case .regionalAmateur: "Amateur regional"
            case .amateur: "Amateur"
            case .lowerAmateur: "Amateur de nivel bajo"
            case .recreational: "Recreativo"
            }
        },
        levelExample: { level in
            switch level {
            case .professional: "Las dos ligas más altas, entrenamiento casi diario"
            case .semiProfessional: "Tercera liga del país, muchos jugadores trabajan además del fútbol"
            case .upperAmateur: "Cuarta liga del país, tres o cuatro entrenamientos por semana"
            case .regionalAmateur: "Ligas regionales altas, dos o tres entrenamientos por semana"
            case .amateur: "Ligas regionales bajas, uno o dos entrenamientos por semana"
            case .lowerAmateur: "Ligas locales, más o menos un entrenamiento por semana"
            case .recreational: "Veteranos, ligas de empresa y de sala"
            }
        },
        trainingsQuestion: "Entrenamientos de equipo por semana",
        timesAWeek: { $0 == 0 ? "Solo partidos" : "\($0) \(simplePlural($0, "vez", "veces")) por semana" },
        fromSchedule: { "Según el horario de tu equipo: \($0) \(simplePlural($0, "entrenamiento", "entrenamientos")) por semana." },
        fromAnswer: "Has indicado cuántas veces entrena tu equipo.",
        levelEstimate: { level, n in
            "Estimación para \(level): \(n) \(simplePlural(n, "entrenamiento", "entrenamientos")) por semana. Cámbialo si tu equipo entrena de otra forma."
        },
        unknownLevel: "Aún no sabemos en qué competición juegas, así que partimos de un amateur típico: dos entrenamientos y un partido por semana. Cámbialo.",
        whyWeAsk: "Por qué preguntamos: cuántas veces entrena tu equipo define tus sesiones extra y la semana de partida de un plan; la competición es solo una primera estimación. Nada de esto sale de tu iPhone.",
        ambition: "Tu objetivo",
        ambitionTitle: { ambition in
            switch ambition {
            case .keepUp: "Estar al nivel de mi competición"
            case .improve: "Mejorar"
            case .stepUp: "Prepararme para un nivel superior"
            }
        },
        ambitionDetail: { ambition in
            switch ambition {
            case .keepUp: "El mínimo que te mantiene en forma para tus partidos: una sesión de fuerza por semana y carrera extra solo si tu equipo entrena como mucho una vez."
            case .improve: "Las sesiones extra habituales alrededor de la semana de tu equipo."
            case .stepUp: "Las sesiones extra habituales, y la pantalla Niveles muestra cuánto se corre en la competición de arriba."
            }
        },
        baselineTypicalTeam: { load, n in
            "Semana de referencia: unos \(load), una semana típica con \(n) \(simplePlural(n, "entrenamiento de equipo", "entrenamientos de equipo")) y un partido. Tras tres semanas normales con la app pasa a ser la tuya."
        },
        nextLevelFolded: "Un nivel más arriba",
        ownMedian: { "Jugador medio de tu competición: \($0)" },
        keepUpHint: "Quieres estar al nivel de tu competición, así que el nivel superior queda plegado.",
        useEstimate: "Usar la estimación",
        emptyWeek: { "Nada extra esta semana. No sabemos cuántas veces entrena tu equipo, así que contamos con \($0) \(simplePlural($0, "entrenamiento", "entrenamientos")) por semana, y con eso no necesitas carrera extra. Si entrenáis menos, cámbialo y el plan añadirá más." }
    )

    static let pl = TeamLevelStrings(
        header: "Twój poziom",
        competition: "Rozgrywki",
        level: "Poziom",
        notSet: "Nie wiem",
        levelTitle: { level in
            switch level {
            case .professional: "Zawodowcy"
            case .semiProfessional: "Półzawodowcy"
            case .upperAmateur: "Amatorzy wyższych lig"
            case .regionalAmateur: "Amatorzy regionalni"
            case .amateur: "Amatorzy"
            case .lowerAmateur: "Amatorzy niższych lig"
            case .recreational: "Piłka rekreacyjna"
            }
        },
        levelExample: { level in
            switch level {
            case .professional: "Dwie najwyższe ligi, trening prawie codziennie"
            case .semiProfessional: "Trzeci poziom rozgrywek, wielu zawodników pracuje poza piłką"
            case .upperAmateur: "Czwarty poziom rozgrywek, trzy lub cztery treningi w tygodniu"
            case .regionalAmateur: "Wyższe ligi regionalne, dwa lub trzy treningi w tygodniu"
            case .amateur: "Niższe ligi regionalne, jeden lub dwa treningi w tygodniu"
            case .lowerAmateur: "Ligi okręgowe, mniej więcej jeden trening w tygodniu"
            case .recreational: "Oldboje, ligi firmowe i halowe"
            }
        },
        trainingsQuestion: "Treningi drużyny w tygodniu",
        timesAWeek: { $0 == 0 ? "Tylko mecze" : "\($0)× w tygodniu" },
        fromSchedule: { "Według planu drużyny: \($0) \(slavicPlural($0, one: "trening", few: "treningi", many: "treningów")) w tygodniu." },
        fromAnswer: "Sam podałeś, jak często trenuje twoja drużyna.",
        levelEstimate: { level, n in
            "Szacunek dla poziomu \(level): \(n) \(slavicPlural(n, one: "trening", few: "treningi", many: "treningów")) w tygodniu. Zmień, jeśli twoja drużyna trenuje inaczej."
        },
        unknownLevel: "Nie znamy jeszcze twoich rozgrywek, więc zakładamy typowego amatora: dwa treningi i mecz w tygodniu. Zmień to.",
        whyWeAsk: "Dlaczego pytamy: od tego, jak często trenuje twoja drużyna, zależą dodatkowe treningi i tydzień wyjściowy planu; rozgrywki to tylko pierwszy szacunek. Nic z tego nie opuszcza twojego iPhone’a.",
        ambition: "Twój cel",
        ambitionTitle: { ambition in
            switch ambition {
            case .keepUp: "Dotrzymać kroku swoim rozgrywkom"
            case .improve: "Poprawić się"
            case .stepUp: "Przygotować się na wyższy poziom"
            }
        },
        ambitionDetail: { ambition in
            switch ambition {
            case .keepUp: "Minimum, które utrzyma cię w formie na mecze: jeden trening siłowy w tygodniu, dodatkowe bieganie tylko wtedy, gdy drużyna trenuje najwyżej raz."
            case .improve: "Zwykłe dodatkowe treningi wokół tygodnia drużyny."
            case .stepUp: "Zwykłe dodatkowe treningi, a ekran Poziomy pokaże, ile biega się w rozgrywkach o szczebel wyżej."
            }
        },
        baselineTypicalTeam: { load, n in
            "Tydzień wyjściowy: około \(load), typowy tydzień z \(n) \(slavicPlural(n, one: "treningiem drużyny", few: "treningami drużyny", many: "treningami drużyny")) i meczem. Po trzech zwykłych tygodniach z aplikacją stanie się twój."
        },
        nextLevelFolded: "Poziom wyżej",
        ownMedian: { "Środek stawki twoich rozgrywek: \($0)" },
        keepUpHint: "Chcesz dotrzymać kroku swoim rozgrywkom, więc wyższy poziom jest zwinięty.",
        useEstimate: "Użyj szacunku",
        emptyWeek: { "W tym tygodniu nic dodatkowego. Nie wiemy, jak często trenuje twoja drużyna, więc zakładamy \($0) \(slavicPlural($0, one: "trening", few: "treningi", many: "treningów")) w tygodniu, a przy tym dodatkowe bieganie nie jest potrzebne. Jeśli trenujecie rzadziej, zmień to, a plan doda więcej." }
    )
}
