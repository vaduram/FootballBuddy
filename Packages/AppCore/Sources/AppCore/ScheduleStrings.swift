import Foundation

/// Text for the team schedule and extra-activity suggestions. A separate table from `Strings`
/// so this feature can evolve without touching the shared one; same rules: a missing translation
/// is a compile error.
public struct ScheduleStrings: Sendable {
    public let activityTitles: [ActivityKind: String]
    public let activityHowTos: [ActivityKind: String]
    /// Days until the match (3 or 4).
    public let reasonStrengthSlot: @Sendable (Int) -> String
    public let reasonStrengthNoMatch: String
    public let timingAfterTeamTraining: String
    public let reasonUpperCore: String
    public let reasonIntervals: String
    public let reasonEasyAerobic: String
    public let reasonRecovery: String
    public let reasonMobilityDayBefore: String
    public let reasonMobilityFree: String
    public let reasonTodayRed: String
    public let reasonTodayOrange: String
    public let reasonShortNight: String
    public let reasonLoadHigh: String
    public let noteMatchDay: String
    /// Two days after a match without team training: the light session the day advice names (L12).
    public let noteLightAfterMatch: String
    public let noteRest: String
    /// Start time or `nil`.
    public let teamTraining: @Sendable (String?) -> String
    /// Start time or `nil`; added to the day suggestion.
    public let reasonTeamTrainingToday: @Sendable (String?) -> String
    public let minutes: @Sendable (Int) -> String
    // Watch prompts at training and match time
    public let promptTrainingTitle: String
    public let promptTrainingBody: String
    /// "vs FK Dubina" or `nil`.
    public let promptMatchTitle: @Sendable (String?) -> String
    public let promptMatchBody: String
    public let actionStartTraining: String
    public let actionStartMatch: String
    public let actionNotNow: String

    public func activityTitle(_ kind: ActivityKind) -> String { activityTitles[kind] ?? kind.rawValue }
    public func activityHowTo(_ kind: ActivityKind) -> String { activityHowTos[kind] ?? "" }
}

extension L10n {
    public static func schedule(_ language: AppLanguage = .current) -> ScheduleStrings {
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

extension ScheduleStrings {
    static let en = ScheduleStrings(
        activityTitles: [.gymStrength: "Gym: strength", .gymUpperCore: "Gym: upper body & core", .swimming: "Swimming",
                         .cycling: "Cycling", .mobility: "Mobility / yoga", .easyRun: "Easy run", .intervals: "Intervals"],
        activityHowTos: [
            .gymStrength: "Squats or lunges, Romanian deadlifts, Nordic curls, calf raises: 2–3 sets, stop 2 reps short of failure.",
            .gymUpperCore: "Push-ups or presses, rows, planks and side planks: easy on the legs.",
            .swimming: "Easy pace, you can talk the whole time.",
            .cycling: "Easy pace, light gear.",
            .mobility: "Hips, hamstrings, calves and back; slow and relaxed.",
            .easyRun: "Conversational pace, on soft ground if you can.",
            .intervals: "For example 4 × 4 min hard with 3 min easy jogging in between, after a good warm-up.",
        ],
        reasonStrengthSlot: { "\($0) days before the match: the usual slot for strength work in football." },
        reasonStrengthNoMatch: "No match in the next few days: room for strength work.",
        timingAfterTeamTraining: "After team training, or at least 3 hours apart (6 hours is better).",
        reasonUpperCore: "Easy on the legs, so it fits between football days.",
        reasonIntervals: "With at most one team session a week, one interval session keeps your match fitness up.",
        reasonEasyAerobic: "A day without team training: easy aerobic base.",
        reasonRecovery: "Day after the match: easy movement if you feel like it. Studies on active recovery are mixed, so rest is just as fine.",
        reasonMobilityDayBefore: "Day before the match: at most a short, easy mobility session.",
        reasonMobilityFree: "A free day: a little mobility keeps hips and hamstrings moving.",
        reasonTodayRed: "Several readiness signs are off today: only easy mobility, or rest.",
        reasonTodayOrange: "One readiness sign is off today: nothing hard.",
        reasonShortNight: "Short night: nothing hard today.",
        reasonLoadHigh: "Your load over the last 7 days is well above your usual: no extra hard session.",
        noteMatchDay: "Match day",
        noteLightAfterMatch: "Two days after the match: a light session, technique and ball work.",
        noteRest: "Nothing extra: rest is fine.",
        teamTraining: { time in time.map { "Team training \($0)" } ?? "Team training" },
        reasonTeamTrainingToday: { time in
            time.map { "Team training today at \($0): the suggestion says how hard to go there." }
                ?? "Team training today: the suggestion says how hard to go there."
        },
        minutes: { "\($0) min" },
        promptTrainingTitle: "Team training",
        promptTrainingBody: "Start recording on your watch?",
        promptMatchTitle: { label in label.map { "Match \($0)" } ?? "Match" },
        promptMatchBody: "Kick-off in 20 minutes. Start recording?",
        actionStartTraining: "Start training",
        actionStartMatch: "Start match",
        actionNotNow: "Not now"
    )

    static let cs = ScheduleStrings(
        activityTitles: [.gymStrength: "Posilovna: síla", .gymUpperCore: "Posilovna: horní polovina a střed těla", .swimming: "Plavání",
                         .cycling: "Kolo", .mobility: "Mobilita / jóga", .easyRun: "Lehký běh", .intervals: "Intervaly"],
        activityHowTos: [
            .gymStrength: "Dřepy nebo výpady, rumunský mrtvý tah, severské zakopávání, výpony: 2–3 série, skonči 2 opakování před selháním.",
            .gymUpperCore: "Kliky nebo tlaky, přítahy, plank a boční plank: nohy si odpočinou.",
            .swimming: "Volné tempo, celou dobu se dá mluvit.",
            .cycling: "Volné tempo, lehký převod.",
            .mobility: "Kyčle, zadní strana stehen, lýtka a záda; pomalu a uvolněně.",
            .easyRun: "Tempo, při kterém se dá mluvit, nejlépe na měkkém povrchu.",
            .intervals: "Například 4 × 4 min svižně se 3 min lehkého klusu mezi úseky, po pořádném rozehřátí.",
        ],
        reasonStrengthSlot: { "\(czechPlural($0, one: "\($0) den", few: "\($0) dny", many: "\($0) dní")) před zápasem: obvyklé místo pro sílu ve fotbale." },
        reasonStrengthNoMatch: "V nejbližších dnech žádný zápas: prostor na sílu.",
        timingAfterTeamTraining: "Po týmovém tréninku, nebo aspoň 3 hodiny od něj (lépe 6 hodin).",
        reasonUpperCore: "Nohy nezatěžuje, takže se vejde mezi fotbalové dny.",
        reasonIntervals: "S nejvýš jedním týmovým tréninkem týdně udrží jeden intervalový trénink zápasovou kondici.",
        reasonEasyAerobic: "Den bez týmového tréninku: lehký aerobní základ.",
        reasonRecovery: "Den po zápase: lehký pohyb, pokud na něj máš chuť. Studie o aktivní regeneraci se rozcházejí, takže odpočinek je stejně dobrý.",
        reasonMobilityDayBefore: "Den před zápasem: nanejvýš krátká, lehká mobilita.",
        reasonMobilityFree: "Volný den: trocha mobility udrží kyčle a zadní stranu stehen v pohybu.",
        reasonTodayRed: "Dnes je mimo několik ukazatelů připravenosti: jen lehká mobilita, nebo odpočinek.",
        reasonTodayOrange: "Dnes je mimo jeden ukazatel připravenosti: nic náročného.",
        reasonShortNight: "Krátká noc: dnes nic náročného.",
        reasonLoadHigh: "Zátěž za posledních 7 dní je výrazně nad tvým normálem: žádný další náročný trénink.",
        noteMatchDay: "Den zápasu",
        noteLightAfterMatch: "Dva dny po zápase: lehký trénink, technika a práce s míčem.",
        noteRest: "Nic navíc: odpočinek je v pořádku.",
        teamTraining: { time in time.map { "Týmový trénink \($0)" } ?? "Týmový trénink" },
        reasonTeamTrainingToday: { time in
            time.map { "Dnes máš týmový trénink v \($0): doporučení říká, jak moc do něj jít." }
                ?? "Dnes máš týmový trénink: doporučení říká, jak moc do něj jít."
        },
        minutes: { "\($0) min" },
        promptTrainingTitle: "Týmový trénink",
        promptTrainingBody: "Spustit záznam na hodinkách?",
        promptMatchTitle: { label in label.map { "Zápas \($0)" } ?? "Zápas" },
        promptMatchBody: "Výkop za 20 minut. Spustit záznam?",
        actionStartTraining: "Spustit trénink",
        actionStartMatch: "Spustit zápas",
        actionNotNow: "Teď ne"
    )

    static let de = ScheduleStrings(
        activityTitles: [.gymStrength: "Kraftraum: Kraft", .gymUpperCore: "Kraftraum: Oberkörper & Rumpf", .swimming: "Schwimmen",
                         .cycling: "Radfahren", .mobility: "Mobilität / Yoga", .easyRun: "Lockerer Lauf", .intervals: "Intervalle"],
        activityHowTos: [
            .gymStrength: "Kniebeugen oder Ausfallschritte, rumänisches Kreuzheben, Nordic Curls, Wadenheben: 2–3 Sätze, 2 Wiederholungen vor dem Muskelversagen aufhören.",
            .gymUpperCore: "Liegestütze oder Drücken, Rudern, Unterarm- und Seitstütz: schont die Beine.",
            .swimming: "Lockeres Tempo, du kannst dabei sprechen.",
            .cycling: "Lockeres Tempo, leichter Gang.",
            .mobility: "Hüfte, Oberschenkelrückseite, Waden und Rücken; langsam und locker.",
            .easyRun: "Plaudertempo, wenn möglich auf weichem Boden.",
            .intervals: "Zum Beispiel 4 × 4 Min. zügig mit 3 Min. lockerem Traben dazwischen, nach gutem Aufwärmen.",
        ],
        reasonStrengthSlot: { "\($0) Tage vor dem Spiel: der übliche Platz für Krafttraining im Fußball." },
        reasonStrengthNoMatch: "In den nächsten Tagen kein Spiel: Platz für Krafttraining.",
        timingAfterTeamTraining: "Nach dem Mannschaftstraining oder mit mindestens 3 Stunden Abstand (besser 6 Stunden).",
        reasonUpperCore: "Schont die Beine und passt deshalb zwischen die Fußballtage.",
        reasonIntervals: "Mit höchstens einem Mannschaftstraining pro Woche hält eine Intervalleinheit deine Spielfitness.",
        reasonEasyAerobic: "Ein Tag ohne Mannschaftstraining: lockere aerobe Grundlage.",
        reasonRecovery: "Tag nach dem Spiel: lockere Bewegung, wenn dir danach ist. Studien zur aktiven Erholung sind uneinheitlich, Ruhe ist genauso gut.",
        reasonMobilityDayBefore: "Tag vor dem Spiel: höchstens eine kurze, lockere Mobilitätseinheit.",
        reasonMobilityFree: "Ein freier Tag: etwas Mobilität hält Hüfte und Oberschenkelrückseite beweglich.",
        reasonTodayRed: "Heute weichen mehrere Bereitschaftszeichen ab: nur lockere Mobilität oder Ruhe.",
        reasonTodayOrange: "Heute weicht ein Bereitschaftszeichen ab: nichts Hartes.",
        reasonShortNight: "Kurze Nacht: heute nichts Hartes.",
        reasonLoadHigh: "Die Belastung der letzten 7 Tage liegt deutlich über deinem Üblichen: keine zusätzliche harte Einheit.",
        noteMatchDay: "Spieltag",
        noteLightAfterMatch: "Zwei Tage nach dem Spiel: leichtes Training, Technik und Ballarbeit.",
        noteRest: "Nichts Zusätzliches: Ruhe ist in Ordnung.",
        teamTraining: { time in time.map { "Mannschaftstraining \($0)" } ?? "Mannschaftstraining" },
        reasonTeamTrainingToday: { time in
            time.map { "Heute Mannschaftstraining um \($0): Die Empfehlung sagt, wie hart du dort gehst." }
                ?? "Heute Mannschaftstraining: Die Empfehlung sagt, wie hart du dort gehst."
        },
        minutes: { "\($0) Min." },
        promptTrainingTitle: "Mannschaftstraining",
        promptTrainingBody: "Aufzeichnung auf der Uhr starten?",
        promptMatchTitle: { label in label.map { "Spiel \($0)" } ?? "Spiel" },
        promptMatchBody: "Anstoß in 20 Minuten. Aufzeichnung starten?",
        actionStartTraining: "Training starten",
        actionStartMatch: "Spiel starten",
        actionNotNow: "Jetzt nicht"
    )

    static let fr = ScheduleStrings(
        activityTitles: [.gymStrength: "Salle : force", .gymUpperCore: "Salle : haut du corps et gainage", .swimming: "Natation",
                         .cycling: "Vélo", .mobility: "Mobilité / yoga", .easyRun: "Footing facile", .intervals: "Fractionné"],
        activityHowTos: [
            .gymStrength: "Squats ou fentes, soulevé de terre roumain, nordic curls, mollets : 2–3 séries, arrêter 2 répétitions avant l’échec.",
            .gymUpperCore: "Pompes ou développés, tirages, gainage et gainage latéral : les jambes se reposent.",
            .swimming: "Allure facile, tu peux parler tout du long.",
            .cycling: "Allure facile, petit braquet.",
            .mobility: "Hanches, ischios, mollets et dos ; lentement et détendu.",
            .easyRun: "Allure conversation, sur sol souple si possible.",
            .intervals: "Par exemple 4 × 4 min soutenu avec 3 min de trot facile entre, après un bon échauffement.",
        ],
        reasonStrengthSlot: { "\($0) jours avant le match : le créneau habituel pour la force au football." },
        reasonStrengthNoMatch: "Pas de match dans les prochains jours : de la place pour la force.",
        timingAfterTeamTraining: "Après l’entraînement d’équipe, ou avec au moins 3 heures d’écart (6 heures, c’est mieux).",
        reasonUpperCore: "Ménage les jambes, donc trouve sa place entre les jours de foot.",
        reasonIntervals: "Avec au plus un entraînement d’équipe par semaine, une séance de fractionné entretient ta condition de match.",
        reasonEasyAerobic: "Un jour sans entraînement d’équipe : base aérobie facile.",
        reasonRecovery: "Lendemain de match : bouger tranquillement si tu en as envie. Les études sur la récupération active divergent, le repos convient tout autant.",
        reasonMobilityDayBefore: "Veille de match : au plus une courte séance de mobilité facile.",
        reasonMobilityFree: "Un jour libre : un peu de mobilité garde hanches et ischios souples.",
        reasonTodayRed: "Plusieurs signes de forme sont hors norme aujourd’hui : seulement de la mobilité facile, ou du repos.",
        reasonTodayOrange: "Un signe de forme est hors norme aujourd’hui : rien de dur.",
        reasonShortNight: "Nuit courte : rien de dur aujourd’hui.",
        reasonLoadHigh: "La charge des 7 derniers jours est bien au-dessus de ta normale : pas de séance dure en plus.",
        noteMatchDay: "Jour de match",
        noteLightAfterMatch: "Deux jours après le match : séance légère, technique et travail avec ballon.",
        noteRest: "Rien de plus : le repos, c’est bien.",
        teamTraining: { time in time.map { "Entraînement d’équipe \($0)" } ?? "Entraînement d’équipe" },
        reasonTeamTrainingToday: { time in
            time.map { "Entraînement d’équipe aujourd’hui à \($0) : la suggestion dit à quelle intensité y aller." }
                ?? "Entraînement d’équipe aujourd’hui : la suggestion dit à quelle intensité y aller."
        },
        minutes: { "\($0) min" },
        promptTrainingTitle: "Entraînement d’équipe",
        promptTrainingBody: "Lancer l’enregistrement sur la montre ?",
        promptMatchTitle: { label in label.map { "Match \($0)" } ?? "Match" },
        promptMatchBody: "Coup d’envoi dans 20 minutes. Lancer l’enregistrement ?",
        actionStartTraining: "Lancer l’entraînement",
        actionStartMatch: "Lancer le match",
        actionNotNow: "Pas maintenant"
    )

    static let es = ScheduleStrings(
        activityTitles: [.gymStrength: "Gimnasio: fuerza", .gymUpperCore: "Gimnasio: tren superior y core", .swimming: "Natación",
                         .cycling: "Bicicleta", .mobility: "Movilidad / yoga", .easyRun: "Carrera suave", .intervals: "Intervalos"],
        activityHowTos: [
            .gymStrength: "Sentadillas o zancadas, peso muerto rumano, curl nórdico, gemelos: 2–3 series, parar 2 repeticiones antes del fallo.",
            .gymUpperCore: "Flexiones o press, remos, plancha y plancha lateral: las piernas descansan.",
            .swimming: "Ritmo suave, puedes hablar todo el rato.",
            .cycling: "Ritmo suave, marcha ligera.",
            .mobility: "Caderas, isquios, gemelos y espalda; despacio y relajado.",
            .easyRun: "Ritmo de conversación, en terreno blando si puedes.",
            .intervals: "Por ejemplo 4 × 4 min fuerte con 3 min de trote suave entre series, tras un buen calentamiento.",
        ],
        reasonStrengthSlot: { "A \($0) días del partido: el hueco habitual para la fuerza en el fútbol." },
        reasonStrengthNoMatch: "Sin partido en los próximos días: hueco para la fuerza.",
        timingAfterTeamTraining: "Después del entrenamiento del equipo, o con al menos 3 horas de margen (mejor 6 horas).",
        reasonUpperCore: "No carga las piernas, así que encaja entre los días de fútbol.",
        reasonIntervals: "Con un entrenamiento de equipo a la semana como máximo, una sesión de intervalos mantiene tu forma para el partido.",
        reasonEasyAerobic: "Un día sin entrenamiento de equipo: base aeróbica suave.",
        reasonRecovery: "Día después del partido: movimiento suave si te apetece. Los estudios sobre la recuperación activa no coinciden, así que descansar también vale.",
        reasonMobilityDayBefore: "Día antes del partido: como mucho una sesión corta y suave de movilidad.",
        reasonMobilityFree: "Un día libre: un poco de movilidad mantiene caderas e isquios sueltos.",
        reasonTodayRed: "Hoy varias señales de disposición están fuera de lo normal: solo movilidad suave, o descanso.",
        reasonTodayOrange: "Hoy una señal de disposición está fuera de lo normal: nada duro.",
        reasonShortNight: "Noche corta: hoy nada duro.",
        reasonLoadHigh: "La carga de los últimos 7 días está muy por encima de lo habitual: ninguna sesión dura extra.",
        noteMatchDay: "Día de partido",
        noteLightAfterMatch: "Dos días después del partido: sesión suave, técnica y trabajo con balón.",
        noteRest: "Nada extra: descansar está bien.",
        teamTraining: { time in time.map { "Entrenamiento del equipo \($0)" } ?? "Entrenamiento del equipo" },
        reasonTeamTrainingToday: { time in
            time.map { "Hoy entrenas con el equipo a las \($0): la sugerencia indica con qué intensidad ir." }
                ?? "Hoy entrenas con el equipo: la sugerencia indica con qué intensidad ir."
        },
        minutes: { "\($0) min" },
        promptTrainingTitle: "Entrenamiento del equipo",
        promptTrainingBody: "¿Empezar a grabar en el reloj?",
        promptMatchTitle: { label in label.map { "Partido \($0)" } ?? "Partido" },
        promptMatchBody: "Saque inicial en 20 minutos. ¿Empezar a grabar?",
        actionStartTraining: "Empezar entrenamiento",
        actionStartMatch: "Empezar partido",
        actionNotNow: "Ahora no"
    )

    static let pl = ScheduleStrings(
        activityTitles: [.gymStrength: "Siłownia: siła", .gymUpperCore: "Siłownia: góra ciała i core", .swimming: "Pływanie",
                         .cycling: "Rower", .mobility: "Mobilność / joga", .easyRun: "Spokojny bieg", .intervals: "Interwały"],
        activityHowTos: [
            .gymStrength: "Przysiady lub wykroki, martwy ciąg rumuński, nordic curls, wspięcia na palce: 2–3 serie, 2 powtórzenia przed upadkiem mięśniowym.",
            .gymUpperCore: "Pompki lub wyciskanie, wiosłowanie, deska i deska bokiem: nogi odpoczywają.",
            .swimming: "Spokojne tempo, cały czas możesz rozmawiać.",
            .cycling: "Spokojne tempo, lekkie przełożenie.",
            .mobility: "Biodra, tył uda, łydki i plecy; powoli i swobodnie.",
            .easyRun: "Tempo konwersacyjne, najlepiej po miękkim podłożu.",
            .intervals: "Na przykład 4 × 4 min mocno z 3 min truchtu pomiędzy, po porządnej rozgrzewce.",
        ],
        reasonStrengthSlot: { "\(slavicPlural($0, one: "\($0) dzień", few: "\($0) dni", many: "\($0) dni")) przed meczem: zwykłe miejsce na siłę w piłce nożnej." },
        reasonStrengthNoMatch: "W najbliższych dniach brak meczu: miejsce na siłę.",
        timingAfterTeamTraining: "Po treningu drużyny albo co najmniej 3 godziny od niego (lepiej 6 godzin).",
        reasonUpperCore: "Nie obciąża nóg, więc pasuje między dni piłkarskie.",
        reasonIntervals: "Przy najwyżej jednym treningu drużyny w tygodniu jedna sesja interwałów podtrzyma formę meczową.",
        reasonEasyAerobic: "Dzień bez treningu drużyny: spokojna baza tlenowa.",
        reasonRecovery: "Dzień po meczu: lekki ruch, jeśli masz ochotę. Badania nad aktywną regeneracją są niejednoznaczne, więc odpoczynek jest równie dobry.",
        reasonMobilityDayBefore: "Dzień przed meczem: najwyżej krótka, lekka mobilność.",
        reasonMobilityFree: "Wolny dzień: trochę mobilności utrzyma biodra i tył uda w ruchu.",
        reasonTodayRed: "Dziś kilka wskaźników gotowości odbiega od normy: tylko lekka mobilność albo odpoczynek.",
        reasonTodayOrange: "Dziś jeden wskaźnik gotowości odbiega od normy: nic ciężkiego.",
        reasonShortNight: "Krótka noc: dziś nic ciężkiego.",
        reasonLoadHigh: "Obciążenie z ostatnich 7 dni jest wyraźnie powyżej normy: żadnej dodatkowej ciężkiej sesji.",
        noteMatchDay: "Dzień meczu",
        noteLightAfterMatch: "Dwa dni po meczu: lekki trening, technika i praca z piłką.",
        noteRest: "Nic dodatkowego: odpoczynek jest w porządku.",
        teamTraining: { time in time.map { "Trening drużyny \($0)" } ?? "Trening drużyny" },
        reasonTeamTrainingToday: { time in
            time.map { "Dziś trening drużyny o \($0): sugestia mówi, jak mocno w nim pracować." }
                ?? "Dziś trening drużyny: sugestia mówi, jak mocno w nim pracować."
        },
        minutes: { "\($0) min" },
        promptTrainingTitle: "Trening drużyny",
        promptTrainingBody: "Rozpocząć zapis na zegarku?",
        promptMatchTitle: { label in label.map { "Mecz \($0)" } ?? "Mecz" },
        promptMatchBody: "Pierwszy gwizdek za 20 minut. Rozpocząć zapis?",
        actionStartTraining: "Rozpocznij trening",
        actionStartMatch: "Rozpocznij mecz",
        actionNotNow: "Nie teraz"
    )
}
