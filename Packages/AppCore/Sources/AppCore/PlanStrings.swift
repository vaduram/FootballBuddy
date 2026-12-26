import Foundation

/// Text for training plans. Own table like `ScheduleStrings`; `PlanStringsTests` checks that every
/// language covers every plan, focus and slot.
public struct PlanStrings: Sendable {
    public let titles: [TrainingPlanKind: String]
    public let titleWinterBreak: String
    public let titleOffSeason: String
    public let summaries: [TrainingPlanKind: String]
    /// One line on what the plan is based on, with the sources named.
    public let bases: [TrainingPlanKind: String]
    public let focusTitles: [PlanFocus: String]
    public let focusDetails: [PlanFocus: String]
    public let slotTitles: [ActivitySlot: String]
    /// Week, total weeks.
    public let weekOf: @Sendable (Int, Int) -> String
    public let week: @Sendable (Int) -> String
    /// Done, planned.
    public let doneOf: @Sendable (Int, Int) -> String
    public let finished: String
    public let easeOrange: String
    public let easeRed: String
    public let easeLoad: String
    /// Weeks of pre-season before the first match.
    public let reasonPreseason: @Sendable (Int) -> String
    public let reasonInSeason: String
    public let reasonBreak: String
    /// Weeks until the next match.
    public let reasonBreakUntil: @Sendable (Int) -> String
    /// Days without football, weeks of the comeback plan.
    public let reasonComeback: @Sendable (Int, Int) -> String
    public let withIntervals: String
    /// Percent shorter.
    public let shorterSessions: @Sendable (Int) -> String
    public let teamPaused: String
    /// Reason for the plan's interval session in the week plan.
    public let reasonIntervals: String

    public func slotTitle(_ slot: ActivitySlot) -> String { slotTitles[slot] ?? slot.rawValue }
}

extension L10n {
    public static func plans(_ language: AppLanguage = .current) -> PlanStrings {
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

extension PlanStrings {
    static let en = PlanStrings(
        titles: [.preseason: "Pre-season build-up", .inSeason: "In-season", .seasonBreak: "Season break", .comeback: "Back after a break"],
        titleWinterBreak: "Winter break",
        titleOffSeason: "Off-season",
        summaries: [
            .preseason: "The weeks before the first match: an easy base first, then harder running and two strength sessions, and a lighter last week so you start fresh.",
            .inSeason: "Matches every week: one strength session keeps you strong, the extras fit around team training and matches.",
            .seasonBreak: "No team training: fewer and shorter sessions, but some of them hard, so you lose less fitness before pre-season.",
            .comeback: "After two or more weeks without football: shorter and easier first, back to your usual week in 2–4 weeks. Not a rehab plan: after an injury, follow your physio.",
        ],
        bases: [
            .preseason: "Clubs usually take 4–6 weeks for pre-season. The last week cuts volume and keeps intensity, as taper studies suggest (Bosquet 2007).",
            .inSeason: "One strength session a week kept strength and sprint speed through a season in professional players (Rønnestad 2011); amateurs may even gain.",
            .seasonBreak: "Breaks without training cost aerobic fitness, jump height and repeated sprints (Clemente 2021). Keeping intensity while cutting volume holds fitness for weeks (Spiering 2021).",
            .comeback: "After the 2020 lockdowns, experts advised 3–5 weeks from moderate to high intensity (Mohr 2020); two weeks off took two weeks of hard training to win back (Joo 2018).",
        ],
        focusTitles: [.base: "Base", .build: "Build", .sharpen: "Sharpen", .maintain: "Maintain", .recharge: "Recharge",
                      .keepFit: "Keep fit", .easeIn: "Ease in", .rebuild: "Rebuild", .backToNormal: "Back to normal",
                      .block: "Block", .deload: "Lighter week", .bridge: "Bridge to pre-season", .away: "Away"],
        focusDetails: [
            .base: "Easy runs and strength technique: build the engine before the speed.",
            .build: "Harder: one interval session and two strength sessions.",
            .sharpen: "Shorter sessions at the same intensity: fresh legs for the first match.",
            .maintain: "Strength once a week, extras around team training.",
            .recharge: "A week to switch off: easy movement only.",
            .keepFit: "Short but hard: two short high-intensity sessions and one strength session.",
            .easeIn: "Shorter and easier: get used to running again.",
            .rebuild: "A little more, still nothing hard.",
            .backToNormal: "Intervals are back; after this week your usual plan.",
            .block: "A little more each week: your main goal plus the minimum for the rest.",
            .deload: "About a third shorter at the same intensity: the block sinks in.",
            .bridge: "Football moves: changes of direction, sprints and small games before the team starts.",
            .away: "Nothing planned while you are away, and nothing to make up.",
        ],
        slotTitles: [.strength: "Strength", .conditioning: "Running & cardio", .upperCore: "Upper body & core", .mobility: "Mobility"],
        weekOf: { "Week \($0) of \($1)" },
        week: { "Week \($0)" },
        doneOf: { "\($0) of \($1) done" },
        finished: "Plan finished",
        easeOrange: "One readiness sign is off today: no intervals for now.",
        easeRed: "Several readiness signs are off today: one session fewer and no intervals for now.",
        easeLoad: "Your load over the last 7 days is well above your usual: one session fewer and nothing extra hard.",
        reasonPreseason: { "First match in \($0) weeks: time to build up step by step." },
        reasonInSeason: "Matches every week: strength once a week and the extras around them.",
        reasonBreak: "No match in the next three weeks: keep your fitness ticking over.",
        reasonBreakUntil: { "Next match in \($0) weeks: keep fit now, pre-season starts about five weeks before it." },
        reasonComeback: { days, weeks in "\(days) days without football: ease back in over \(weeks) weeks." },
        withIntervals: "incl. one interval session",
        shorterSessions: { "Sessions about \($0) % shorter" },
        teamPaused: "Your team's trainings are left out while the plan runs.",
        reasonIntervals: "Your plan has one interval session this week: short hard efforts keep your match fitness up."
    )

    static let cs = PlanStrings(
        titles: [.preseason: "Příprava před sezónou", .inSeason: "V sezóně", .seasonBreak: "Přestávka", .comeback: "Návrat po pauze"],
        titleWinterBreak: "Zimní přestávka",
        titleOffSeason: "Letní přestávka",
        summaries: [
            .preseason: "Týdny před prvním zápasem: nejdřív lehký základ, pak tvrdší běhání a dvakrát síla, poslední týden lehčí, abys začal svěží.",
            .inSeason: "Zápasy každý týden: jedna silová jednotka tě udrží silného, doplňky se vejdou kolem týmových tréninků a zápasů.",
            .seasonBreak: "Bez týmových tréninků: méně a kratších jednotek, ale některé svižné, abys do přípravy ztratil co nejméně kondice.",
            .comeback: "Po dvou a více týdnech bez fotbalu: nejdřív kratší a lehčí, za 2–4 týdny zpět k běžnému týdnu. Není to rehabilitace: po zranění se řiď fyzioterapeutem.",
        ],
        bases: [
            .preseason: "Kluby mají na přípravu obvykle 4–6 týdnů. Poslední týden ubírá objem a drží intenzitu, jak naznačují studie o ladění formy (Bosquet 2007).",
            .inSeason: "Jedna silová jednotka týdně udržela profesionálům sílu i sprint celou sezónu (Rønnestad 2011); amatéři se mohou i zlepšit.",
            .seasonBreak: "Pauza bez tréninku stojí aerobní kondici, výskok i opakované sprinty (Clemente 2021). Když se drží intenzita a ubere objem, kondice vydrží týdny (Spiering 2021).",
            .comeback: "Po lockdownech v roce 2020 odborníci radili 3–5 týdnů od střední k vysoké intenzitě (Mohr 2020); dva týdny pauzy chtěly dva týdny tvrdého tréninku, než se výkon vrátil (Joo 2018).",
        ],
        focusTitles: [.base: "Základ", .build: "Nabírání", .sharpen: "Ladění", .maintain: "Udržování", .recharge: "Odpočinek",
                      .keepFit: "Udržet formu", .easeIn: "Pozvolný návrat", .rebuild: "Budování", .backToNormal: "Zpět k normálu",
                      .block: "Blok", .deload: "Lehčí týden", .bridge: "Přechod do přípravy", .away: "Pryč"],
        focusDetails: [
            .base: "Lehké běhy a technika silových cviků: nejdřív motor, pak rychlost.",
            .build: "Tvrdší: jeden intervalový trénink a dvě silové jednotky.",
            .sharpen: "Kratší jednotky ve stejné intenzitě: svěží nohy na první zápas.",
            .maintain: "Síla jednou týdně, doplňky kolem týmových tréninků.",
            .recharge: "Týden na vypnutí: jen lehký pohyb.",
            .keepFit: "Krátce, ale svižně: dvě krátké náročné jednotky a jedna silová.",
            .easeIn: "Kratší a lehčí: zvykni si znovu na běhání.",
            .rebuild: "O trochu víc, pořád nic tvrdého.",
            .backToNormal: "Intervaly jsou zpět; po tomto týdnu tvůj běžný plán.",
            .block: "Každý týden o kousek víc: hlavní cíl a ke zbytku minimum.",
            .deload: "Asi o třetinu kratší při stejné intenzitě: blok se usadí.",
            .bridge: "Fotbalový pohyb: změny směru, sprinty a malé hry, než začne tým.",
            .away: "Když jsi pryč, nic se neplánuje ani nedohání.",
        ],
        slotTitles: [.strength: "Síla", .conditioning: "Běh a kardio", .upperCore: "Horní polovina a střed těla", .mobility: "Mobilita"],
        weekOf: { "Týden \($0) z \($1)" },
        week: { "Týden \($0)" },
        doneOf: { "Hotovo \($0) z \($1)" },
        finished: "Plán dokončen",
        easeOrange: "Dnes je mimo jeden ukazatel připravenosti: zatím žádné intervaly.",
        easeRed: "Dnes je mimo několik ukazatelů připravenosti: zatím o jednotku méně a žádné intervaly.",
        easeLoad: "Zátěž za posledních 7 dní je výrazně nad tvým normálem: o jednotku méně a nic navíc náročného.",
        reasonPreseason: { "První zápas za \(czechPlural($0, one: "\($0) týden", few: "\($0) týdny", many: "\($0) týdnů")): čas postupně nabírat." },
        reasonInSeason: "Zápasy každý týden: síla jednou týdně a doplňky kolem nich.",
        reasonBreak: "V příštích třech týdnech žádný zápas: udržuj kondici.",
        reasonBreakUntil: { "Další zápas za \(czechPlural($0, one: "\($0) týden", few: "\($0) týdny", many: "\($0) týdnů")): teď udržuj kondici, příprava začne asi pět týdnů před ním." },
        reasonComeback: { days, weeks in
            "\(czechPlural(days, one: "\(days) den", few: "\(days) dny", many: "\(days) dní")) bez fotbalu: vrať se pozvolna během \(weeks) týdnů."
        },
        withIntervals: "včetně jednoho intervalového tréninku",
        shorterSessions: { "Jednotky asi o \($0) % kratší" },
        teamPaused: "Během plánu se týmové tréninky nepočítají.",
        reasonIntervals: "Tvůj plán má tento týden jeden intervalový trénink: krátké svižné úseky drží zápasovou kondici."
    )

    static let de = PlanStrings(
        titles: [.preseason: "Saisonvorbereitung", .inSeason: "Während der Saison", .seasonBreak: "Pause", .comeback: "Zurück nach einer Pause"],
        titleWinterBreak: "Winterpause",
        titleOffSeason: "Sommerpause",
        summaries: [
            .preseason: "Die Wochen vor dem ersten Spiel: erst eine lockere Grundlage, dann härtere Läufe und zweimal Kraft, die letzte Woche leichter, damit du frisch startest.",
            .inSeason: "Jede Woche Spiele: eine Krafteinheit hält dich stark, die Extras passen um Mannschaftstraining und Spiele.",
            .seasonBreak: "Kein Mannschaftstraining: weniger und kürzere Einheiten, aber einige davon intensiv, damit du bis zur Vorbereitung weniger Fitness verlierst.",
            .comeback: "Nach zwei oder mehr Wochen ohne Fußball: erst kürzer und leichter, in 2–4 Wochen zurück zu deiner normalen Woche. Kein Reha-Plan: Nach einer Verletzung richte dich nach deinem Physiotherapeuten.",
        ],
        bases: [
            .preseason: "Vereine nehmen sich meist 4–6 Wochen für die Vorbereitung. Die letzte Woche senkt den Umfang und hält die Intensität, wie Tapering-Studien nahelegen (Bosquet 2007).",
            .inSeason: "Eine Krafteinheit pro Woche hielt bei Profis Kraft und Sprint über die Saison (Rønnestad 2011); Amateure können sogar zulegen.",
            .seasonBreak: "Pausen ohne Training kosten aerobe Fitness, Sprunghöhe und wiederholte Sprints (Clemente 2021). Wer die Intensität hält und den Umfang senkt, hält die Fitness wochenlang (Spiering 2021).",
            .comeback: "Nach den Lockdowns 2020 rieten Fachleute zu 3–5 Wochen von mittlerer zu hoher Intensität (Mohr 2020); zwei Wochen Pause brauchten zwei Wochen hartes Training, bis die Leistung zurück war (Joo 2018).",
        ],
        focusTitles: [.base: "Grundlage", .build: "Aufbau", .sharpen: "Feinschliff", .maintain: "Erhalten", .recharge: "Erholen",
                      .keepFit: "Fit bleiben", .easeIn: "Sanfter Einstieg", .rebuild: "Steigern", .backToNormal: "Zurück zur Normalität",
                      .block: "Block", .deload: "Leichtere Woche", .bridge: "Brücke zur Vorbereitung", .away: "Unterwegs"],
        focusDetails: [
            .base: "Lockere Läufe und Krafttechnik: erst der Motor, dann das Tempo.",
            .build: "Härter: eine Intervalleinheit und zwei Krafteinheiten.",
            .sharpen: "Kürzere Einheiten bei gleicher Intensität: frische Beine fürs erste Spiel.",
            .maintain: "Kraft einmal pro Woche, Extras um das Mannschaftstraining.",
            .recharge: "Eine Woche zum Abschalten: nur lockere Bewegung.",
            .keepFit: "Kurz, aber intensiv: zwei kurze harte Einheiten und eine Krafteinheit.",
            .easeIn: "Kürzer und leichter: gewöhn dich wieder ans Laufen.",
            .rebuild: "Etwas mehr, immer noch nichts Hartes.",
            .backToNormal: "Intervalle sind zurück; nach dieser Woche dein üblicher Plan.",
            .block: "Jede Woche etwas mehr: dein Hauptziel plus das Minimum für den Rest.",
            .deload: "Etwa ein Drittel kürzer bei gleicher Intensität: der Block setzt sich.",
            .bridge: "Fußballbewegungen: Richtungswechsel, Sprints und kleine Spiele, bevor das Team startet.",
            .away: "Nichts geplant, solange du weg bist, und nichts nachzuholen.",
        ],
        slotTitles: [.strength: "Kraft", .conditioning: "Laufen & Ausdauer", .upperCore: "Oberkörper & Rumpf", .mobility: "Mobilität"],
        weekOf: { "Woche \($0) von \($1)" },
        week: { "Woche \($0)" },
        doneOf: { "\($0) von \($1) erledigt" },
        finished: "Plan abgeschlossen",
        easeOrange: "Heute weicht ein Bereitschaftszeichen ab: vorerst keine Intervalle.",
        easeRed: "Heute weichen mehrere Bereitschaftszeichen ab: vorerst eine Einheit weniger und keine Intervalle.",
        easeLoad: "Die Belastung der letzten 7 Tage liegt deutlich über deinem Üblichen: eine Einheit weniger und nichts zusätzlich Hartes.",
        reasonPreseason: { "Erstes Spiel in \($0) Wochen: Zeit, Schritt für Schritt aufzubauen." },
        reasonInSeason: "Jede Woche Spiele: Kraft einmal pro Woche und die Extras drumherum.",
        reasonBreak: "In den nächsten drei Wochen kein Spiel: halte deine Fitness.",
        reasonBreakUntil: { "Nächstes Spiel in \($0) Wochen: jetzt fit bleiben, die Vorbereitung beginnt etwa fünf Wochen davor." },
        reasonComeback: { days, weeks in "\(days) Tage ohne Fußball: steig über \(weeks) Wochen sanft wieder ein." },
        withIntervals: "inkl. einer Intervalleinheit",
        shorterSessions: { "Einheiten etwa \($0) % kürzer" },
        teamPaused: "Das Mannschaftstraining bleibt während des Plans außen vor.",
        reasonIntervals: "Dein Plan hat diese Woche eine Intervalleinheit: kurze harte Belastungen halten deine Spielfitness."
    )

    static let fr = PlanStrings(
        titles: [.preseason: "Préparation d’avant-saison", .inSeason: "En saison", .seasonBreak: "Trêve", .comeback: "Reprise après une pause"],
        titleWinterBreak: "Trêve hivernale",
        titleOffSeason: "Intersaison",
        summaries: [
            .preseason: "Les semaines avant le premier match : d’abord une base facile, puis des courses plus dures et deux séances de force, et une dernière semaine plus légère pour démarrer frais.",
            .inSeason: "Un match chaque semaine : une séance de force te garde fort, les extras se placent autour des entraînements et des matchs.",
            .seasonBreak: "Pas d’entraînement d’équipe : moins de séances et plus courtes, mais certaines intenses, pour perdre moins de condition avant la préparation.",
            .comeback: "Après deux semaines ou plus sans football : d’abord plus court et plus facile, retour à ta semaine habituelle en 2 à 4 semaines. Ce n’est pas un plan de rééducation : après une blessure, suis ton kiné.",
        ],
        bases: [
            .preseason: "Les clubs prennent en général 4 à 6 semaines de préparation. La dernière semaine réduit le volume et garde l’intensité, comme le suggèrent les études sur l’affûtage (Bosquet 2007).",
            .inSeason: "Une séance de force par semaine a maintenu force et sprint toute la saison chez des professionnels (Rønnestad 2011) ; les amateurs peuvent même progresser.",
            .seasonBreak: "Une pause sans entraînement coûte de l’endurance aérobie, de la détente et des sprints répétés (Clemente 2021). Garder l’intensité en réduisant le volume maintient la condition pendant des semaines (Spiering 2021).",
            .comeback: "Après les confinements de 2020, les experts conseillaient 3 à 5 semaines d’intensité modérée à élevée (Mohr 2020) ; deux semaines d’arrêt ont demandé deux semaines d’entraînement intense pour retrouver le niveau (Joo 2018).",
        ],
        focusTitles: [.base: "Base", .build: "Montée en charge", .sharpen: "Affûtage", .maintain: "Entretien", .recharge: "Récupération",
                      .keepFit: "Rester en forme", .easeIn: "Reprise douce", .rebuild: "Reconstruction", .backToNormal: "Retour à la normale",
                      .block: "Bloc", .deload: "Semaine plus légère", .bridge: "Pont vers la préparation", .away: "Absent"],
        focusDetails: [
            .base: "Footings faciles et technique de force : d’abord le moteur, ensuite la vitesse.",
            .build: "Plus dur : une séance de fractionné et deux séances de force.",
            .sharpen: "Séances plus courtes à la même intensité : des jambes fraîches pour le premier match.",
            .maintain: "La force une fois par semaine, les extras autour des entraînements.",
            .recharge: "Une semaine pour décrocher : seulement bouger tranquillement.",
            .keepFit: "Court mais intense : deux séances courtes et intenses et une séance de force.",
            .easeIn: "Plus court et plus facile : se réhabituer à courir.",
            .rebuild: "Un peu plus, toujours rien de dur.",
            .backToNormal: "Le fractionné revient ; après cette semaine, ton plan habituel.",
            .block: "Un peu plus chaque semaine : ton objectif principal et le minimum pour le reste.",
            .deload: "Environ un tiers plus court à la même intensité : le bloc s’installe.",
            .bridge: "Des gestes de foot : changements de direction, sprints et petits jeux avant la reprise avec l’équipe.",
            .away: "Rien de prévu pendant ton absence, et rien à rattraper.",
        ],
        slotTitles: [.strength: "Force", .conditioning: "Course et cardio", .upperCore: "Haut du corps et gainage", .mobility: "Mobilité"],
        weekOf: { "Semaine \($0) sur \($1)" },
        week: { "Semaine \($0)" },
        doneOf: { "\($0) sur \($1) faites" },
        finished: "Plan terminé",
        easeOrange: "Un signe de forme est hors norme aujourd’hui : pas de fractionné pour l’instant.",
        easeRed: "Plusieurs signes de forme sont hors norme aujourd’hui : une séance de moins et pas de fractionné pour l’instant.",
        easeLoad: "La charge des 7 derniers jours est bien au-dessus de ta normale : une séance de moins et rien de dur en plus.",
        reasonPreseason: { "Premier match dans \($0) semaines : place à une montée en charge progressive." },
        reasonInSeason: "Un match chaque semaine : la force une fois par semaine et les extras autour.",
        reasonBreak: "Pas de match dans les trois prochaines semaines : entretiens ta condition.",
        reasonBreakUntil: { "Prochain match dans \($0) semaines : reste en forme maintenant, la préparation commence environ cinq semaines avant." },
        reasonComeback: { days, weeks in "\(days) jours sans football : reprends en douceur sur \(weeks) semaines." },
        withIntervals: "dont une séance de fractionné",
        shorterSessions: { "Séances environ \($0) % plus courtes" },
        teamPaused: "Les entraînements d’équipe sont mis de côté pendant le plan.",
        reasonIntervals: "Ton plan prévoit une séance de fractionné cette semaine : des efforts courts et intenses entretiennent ta condition de match."
    )

    static let es = PlanStrings(
        titles: [.preseason: "Pretemporada", .inSeason: "En temporada", .seasonBreak: "Parón", .comeback: "Vuelta tras un parón"],
        titleWinterBreak: "Parón invernal",
        titleOffSeason: "Parón de verano",
        summaries: [
            .preseason: "Las semanas antes del primer partido: primero una base suave, luego carrera más dura y dos sesiones de fuerza, y una última semana más ligera para empezar fresco.",
            .inSeason: "Partido cada semana: una sesión de fuerza te mantiene fuerte, los extras encajan alrededor de entrenamientos y partidos.",
            .seasonBreak: "Sin entrenamientos de equipo: menos sesiones y más cortas, pero algunas intensas, para perder menos forma antes de la pretemporada.",
            .comeback: "Tras dos semanas o más sin fútbol: primero más corto y suave, de vuelta a tu semana habitual en 2–4 semanas. No es un plan de rehabilitación: tras una lesión, sigue a tu fisioterapeuta.",
        ],
        bases: [
            .preseason: "Los clubes suelen dedicar 4–6 semanas a la pretemporada. La última semana reduce el volumen y mantiene la intensidad, como sugieren los estudios sobre la puesta a punto (Bosquet 2007).",
            .inSeason: "Una sesión de fuerza a la semana mantuvo la fuerza y el sprint toda la temporada en profesionales (Rønnestad 2011); los amateurs incluso pueden mejorar.",
            .seasonBreak: "Un parón sin entrenar cuesta forma aeróbica, salto y sprints repetidos (Clemente 2021). Mantener la intensidad reduciendo el volumen conserva la forma durante semanas (Spiering 2021).",
            .comeback: "Tras los confinamientos de 2020, los expertos aconsejaban 3–5 semanas de intensidad moderada a alta (Mohr 2020); dos semanas parado exigieron dos semanas de entrenamiento intenso para recuperar el nivel (Joo 2018).",
        ],
        focusTitles: [.base: "Base", .build: "Desarrollo", .sharpen: "Puesta a punto", .maintain: "Mantenimiento", .recharge: "Recarga",
                      .keepFit: "Mantener la forma", .easeIn: "Vuelta suave", .rebuild: "Reconstrucción", .backToNormal: "Vuelta a la normalidad",
                      .block: "Bloque", .deload: "Semana más ligera", .bridge: "Puente a la pretemporada", .away: "Fuera"],
        focusDetails: [
            .base: "Carreras suaves y técnica de fuerza: primero el motor, luego la velocidad.",
            .build: "Más duro: una sesión de intervalos y dos de fuerza.",
            .sharpen: "Sesiones más cortas a la misma intensidad: piernas frescas para el primer partido.",
            .maintain: "Fuerza una vez por semana, extras alrededor de los entrenamientos.",
            .recharge: "Una semana para desconectar: solo movimiento suave.",
            .keepFit: "Corto pero intenso: dos sesiones cortas e intensas y una de fuerza.",
            .easeIn: "Más corto y más suave: vuelve a acostumbrarte a correr.",
            .rebuild: "Un poco más, todavía nada duro.",
            .backToNormal: "Vuelven los intervalos; después de esta semana, tu plan habitual.",
            .block: "Un poco más cada semana: tu objetivo principal y el mínimo para el resto.",
            .deload: "Alrededor de un tercio más corta con la misma intensidad: el bloque se asienta.",
            .bridge: "Movimientos de fútbol: cambios de dirección, sprints y partidos reducidos antes de que empiece el equipo.",
            .away: "Nada planeado mientras estás fuera, y nada que recuperar.",
        ],
        slotTitles: [.strength: "Fuerza", .conditioning: "Carrera y cardio", .upperCore: "Tren superior y core", .mobility: "Movilidad"],
        weekOf: { "Semana \($0) de \($1)" },
        week: { "Semana \($0)" },
        doneOf: { "\($0) de \($1) hechas" },
        finished: "Plan terminado",
        easeOrange: "Hoy una señal de disposición está fuera de lo normal: de momento, sin intervalos.",
        easeRed: "Hoy varias señales de disposición están fuera de lo normal: de momento, una sesión menos y sin intervalos.",
        easeLoad: "La carga de los últimos 7 días está muy por encima de lo habitual: una sesión menos y nada duro extra.",
        reasonPreseason: { "Primer partido en \($0) semanas: toca cargar paso a paso." },
        reasonInSeason: "Partido cada semana: fuerza una vez por semana y los extras alrededor.",
        reasonBreak: "Sin partido en las próximas tres semanas: mantén la forma.",
        reasonBreakUntil: { "Próximo partido en \($0) semanas: mantente en forma ahora, la pretemporada empieza unas cinco semanas antes." },
        reasonComeback: { days, weeks in "\(days) días sin fútbol: vuelve poco a poco durante \(weeks) semanas." },
        withIntervals: "incluida una sesión de intervalos",
        shorterSessions: { "Sesiones aprox. un \($0) % más cortas" },
        teamPaused: "Los entrenamientos del equipo quedan fuera mientras dura el plan.",
        reasonIntervals: "Tu plan tiene una sesión de intervalos esta semana: esfuerzos cortos e intensos mantienen tu forma para el partido."
    )

    static let pl = PlanStrings(
        titles: [.preseason: "Okres przygotowawczy", .inSeason: "W sezonie", .seasonBreak: "Przerwa", .comeback: "Powrót po przerwie"],
        titleWinterBreak: "Przerwa zimowa",
        titleOffSeason: "Przerwa letnia",
        summaries: [
            .preseason: "Tygodnie przed pierwszym meczem: najpierw spokojna baza, potem mocniejsze bieganie i dwa treningi siłowe, a ostatni tydzień lżejszy, żebyś zaczął świeży.",
            .inSeason: "Mecz co tydzień: jeden trening siłowy utrzyma siłę, dodatki mieszczą się wokół treningów drużyny i meczów.",
            .seasonBreak: "Bez treningów drużyny: mniej i krótsze sesje, ale część intensywnych, żeby do okresu przygotowawczego stracić mniej formy.",
            .comeback: "Po dwóch lub więcej tygodniach bez piłki: najpierw krócej i lżej, powrót do zwykłego tygodnia w 2–4 tygodnie. To nie jest plan rehabilitacji: po kontuzji słuchaj fizjoterapeuty.",
        ],
        bases: [
            .preseason: "Kluby zwykle przeznaczają na okres przygotowawczy 4–6 tygodni. Ostatni tydzień zmniejsza objętość i utrzymuje intensywność, jak sugerują badania nad taperingiem (Bosquet 2007).",
            .inSeason: "Jeden trening siłowy w tygodniu utrzymał u zawodowców siłę i sprint przez cały sezon (Rønnestad 2011); amatorzy mogą się nawet poprawić.",
            .seasonBreak: "Przerwa bez treningu kosztuje wydolność tlenową, wyskok i powtarzane sprinty (Clemente 2021). Utrzymanie intensywności przy mniejszej objętości chroni formę przez tygodnie (Spiering 2021).",
            .comeback: "Po lockdownach w 2020 r. eksperci radzili 3–5 tygodni od umiarkowanej do wysokiej intensywności (Mohr 2020); dwa tygodnie przerwy wymagały dwóch tygodni mocnego treningu, by wrócić do formy (Joo 2018).",
        ],
        focusTitles: [.base: "Baza", .build: "Budowanie", .sharpen: "Szlifowanie", .maintain: "Utrzymanie", .recharge: "Odpoczynek",
                      .keepFit: "Utrzymanie formy", .easeIn: "Łagodny powrót", .rebuild: "Odbudowa", .backToNormal: "Powrót do normy",
                      .block: "Blok", .deload: "Lżejszy tydzień", .bridge: "Pomost do okresu przygotowawczego", .away: "Wyjazd"],
        focusDetails: [
            .base: "Spokojne biegi i technika ćwiczeń siłowych: najpierw silnik, potem szybkość.",
            .build: "Mocniej: jedna sesja interwałów i dwa treningi siłowe.",
            .sharpen: "Krótsze sesje przy tej samej intensywności: świeże nogi na pierwszy mecz.",
            .maintain: "Siła raz w tygodniu, dodatki wokół treningów drużyny.",
            .recharge: "Tydzień na wyłączenie się: tylko lekki ruch.",
            .keepFit: "Krótko, ale intensywnie: dwie krótkie mocne sesje i jeden trening siłowy.",
            .easeIn: "Krócej i lżej: przyzwyczaj się znów do biegania.",
            .rebuild: "Trochę więcej, nadal nic ciężkiego.",
            .backToNormal: "Interwały wracają; po tym tygodniu twój zwykły plan.",
            .block: "Co tydzień trochę więcej: główny cel i minimum dla reszty.",
            .deload: "Mniej więcej o jedną trzecią krócej przy tej samej intensywności: blok się utrwala.",
            .bridge: "Ruch piłkarski: zmiany kierunku, sprinty i gry w małych grupach, zanim ruszy drużyna.",
            .away: "Gdy cię nie ma, nic nie jest zaplanowane i nic się nie nadrabia.",
        ],
        slotTitles: [.strength: "Siła", .conditioning: "Bieganie i kardio", .upperCore: "Góra ciała i core", .mobility: "Mobilność"],
        weekOf: { "Tydzień \($0) z \($1)" },
        week: { "Tydzień \($0)" },
        doneOf: { "Zrobione \($0) z \($1)" },
        finished: "Plan ukończony",
        easeOrange: "Dziś jeden wskaźnik gotowości odbiega od normy: na razie bez interwałów.",
        easeRed: "Dziś kilka wskaźników gotowości odbiega od normy: na razie jedna sesja mniej i bez interwałów.",
        easeLoad: "Obciążenie z ostatnich 7 dni jest wyraźnie powyżej normy: jedna sesja mniej i nic dodatkowo ciężkiego.",
        reasonPreseason: { "Pierwszy mecz za \(slavicPlural($0, one: "\($0) tydzień", few: "\($0) tygodnie", many: "\($0) tygodni")): czas budować formę krok po kroku." },
        reasonInSeason: "Mecz co tydzień: siła raz w tygodniu i dodatki wokół.",
        reasonBreak: "W najbliższych trzech tygodniach brak meczu: utrzymuj formę.",
        reasonBreakUntil: { "Następny mecz za \(slavicPlural($0, one: "\($0) tydzień", few: "\($0) tygodnie", many: "\($0) tygodni")): teraz utrzymuj formę, okres przygotowawczy zacznie się około pięć tygodni wcześniej." },
        reasonComeback: { days, weeks in
            "\(slavicPlural(days, one: "\(days) dzień", few: "\(days) dni", many: "\(days) dni")) bez piłki: wracaj stopniowo przez \(slavicPlural(weeks, one: "\(weeks) tydzień", few: "\(weeks) tygodnie", many: "\(weeks) tygodni"))."
        },
        withIntervals: "w tym jedna sesja interwałów",
        shorterSessions: { "Sesje o ok. \($0) % krótsze" },
        teamPaused: "Treningi drużyny są pomijane, dopóki trwa plan.",
        reasonIntervals: "Twój plan ma w tym tygodniu jedną sesję interwałów: krótkie mocne odcinki utrzymują formę meczową."
    )
}
