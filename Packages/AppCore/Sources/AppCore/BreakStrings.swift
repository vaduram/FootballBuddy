import Foundation

/// Text for the off-season questionnaire and plan (BreakPlan.swift) in the six app languages.
public struct BreakStrings: Sendable {
    public let title: String
    /// Question, number of questions.
    public let stepOf: @Sendable (Int, Int) -> String
    public let next: String
    public let back: String
    public let start: String
    public let datesQuestion: String
    public let lastMatch: String
    public let teamStart: String
    public let firstMatch: String
    public let datesFooter: String
    public let goalQuestion: String
    public let goalTitle: @Sendable (BreakGoal) -> String
    public let goalDetail: @Sendable (BreakGoal) -> String
    public let focusQuestion: String
    public let focusTitle: @Sendable (BreakFocus) -> String
    public let focusDetail: @Sendable (BreakFocus) -> String
    /// Several goals (22 Dec 2026): the hint under the goals, and how they take turns.
    public let focusHint: String
    public let mixQuestion: String
    public let mixTitle: @Sendable (BreakMix) -> String
    public let mixDetail: @Sendable (BreakMix) -> String
    public let weakerFoot: String
    public let weakerFootDetail: String
    public let daysQuestion: String
    public let daysValue: @Sendable (Int) -> String
    public let weekdaysHint: String
    public let minutesQuestion: String
    public let minutesValue: @Sendable (Int) -> String
    public let placesQuestion: String
    public let placeTitle: @Sendable (BreakPlace) -> String
    public let sportQuestion: String
    public let sportNone: String
    public let sportTitle: @Sendable (BreakSport) -> String
    public let sportPerWeek: @Sendable (Int) -> String
    public let sportFooter: String
    public let awayQuestion: String
    public let awayFooter: String
    public let testQuestion: String
    public let testTitle: @Sendable (BreakTest) -> String
    public let testFooter: String
    public let previewTitle: String
    public let phaseTitle: @Sendable (BreakPhase) -> String
    /// The phase and, in a block, its week 1–3.
    public let phaseNote: @Sendable (BreakPhase, Int) -> String
    public let weeksCount: @Sendable (Int) -> String
    /// The date of the first team training.
    public let endsAt: @Sendable (String) -> String
    public let openEnded: String
    public let slotTitle: @Sendable (BreakSlot) -> String
    public let timelineHeader: String
    public let thisWeekHeader: String
    /// The test's name.
    public let testThisWeek: @Sendable (String) -> String
    public let editAnswers: String
    public let planIt: String
    public let offerLighter: String
    /// Percent of last week's plan done.
    public let weekGoesOn: @Sendable (Int) -> String
    /// Why the week plan shows a session of the break plan.
    public let reason: @Sendable (BreakSlot) -> String
    public let noteFreeDay: String
    public let noteWeekDone: String
    /// The day's note when the recovery week of the fatigue rule holds the day's session.
    public let noteRecoveryWeek: String
    /// Weeks of pre-season from the first team training to the first match.
    public let reasonTeamPreseason: @Sendable (Int) -> String
    public let basis: String
    /// The day the plan begins, before it does.
    public let startsOn: @Sendable (String) -> String
    /// The date five weeks before the first match, when no first team training is known.
    public let endsBeforeMatch: @Sendable (String) -> String
    /// A past rest week and a past week away in the plan's week list: part of the plan, neither done nor missed.
    public let weekRest: String
    public let weekAway: String
    /// The day advice in a running break plan (L20): a demanding session today, another session, a free day, a rest week.
    public let reasonDayDemanding: String
    public let reasonDayOther: String
    public let reasonDayFree: String
    public let reasonDayRestWeek: String

    public static var current: BreakStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> BreakStrings {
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

extension BreakStrings {
    static let en = BreakStrings(
        title: "Plan your break",
        stepOf: { "Question \($0) of \($1)" },
        next: "Next",
        back: "Back",
        start: "Start the plan",
        datesQuestion: "When does your break start and end?",
        lastMatch: "Last match of the season",
        teamStart: "First team training",
        firstMatch: "First league match",
        datesFooter: "The plan ends at your first team training. Without that date it ends five weeks before the first match.",
        goalQuestion: "What do you want from the break?",
        goalTitle: { goal in
            switch goal {
            case .maintain: "Rest and keep fit"
            case .improve: "Work on myself"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .maintain: "The minimum that held fitness in studies: two short hard sessions and one strength session a week."
            case .improve: "One main goal for the weeks of the break; everything else at the minimum."
            }
        },
        focusQuestion: "What do you want to work on?",
        focusTitle: { focus in
            switch focus {
            case .endurance: "Endurance"
            case .speed: "Speed and starts"
            case .strength: "Strength"
            }
        },
        focusDetail: { focus in
            switch focus {
            case .endurance: "Two interval sessions a week raised aerobic fitness by about 10 % in 8 weeks in young elite players (Helgerud 2001)."
            case .speed: "Sprints, hills and jumps with leg strength; for starts, sprinting alone helps less than adding strength and jumps."
            case .strength: "Heavy legs twice a week, the hard cardio on the bike, which gets in the way of strength less than running."
            }
        },
        focusHint: "Pick one or more. More goals means slower progress in each.",
        mixQuestion: "How should the goals take turns?",
        mixTitle: { mix in
            switch mix {
            case .week: "Within each week"
            case .blocks: "One after another"
            }
        },
        mixDetail: { mix in
            switch mix {
            case .week: "Every week has a bit of each; speed joins in the second half, the base comes first."
            case .blocks: "Endurance and strength first, speed last, closest to pre-season. Needs at least two weeks per goal."
            }
        },
        weakerFoot: "Add weaker foot and technique",
        weakerFootDetail: "15 minutes with a ball two or three times a week. Light: it never counts as a hard day.",
        daysQuestion: "How many days a week can you train?",
        daysValue: { "\($0) \(simplePlural($0, "day", "days")) a week" },
        weekdaysHint: "Pick the days you can, 2 to 5. With more days the app uses 5 of them; with one day it adds a second. Or leave it to the app.",
        minutesQuestion: "How long can one session be?",
        minutesValue: { $0 >= 60 ? "\($0)+ min" : "\($0) min" },
        placesQuestion: "Where can you train?",
        placeTitle: { place in
            switch place {
            case .gym: "Gym"
            case .pitch: "Pitch or grass"
            case .hill: "Hill or stairs"
            case .pool: "Pool"
            case .bike: "Bike or indoor bike"
            case .home: "At home (band, dumbbells, mat)"
            case .ballWall: "Ball and a wall"
            case .partner: "A training partner"
            }
        },
        sportQuestion: "Do you play another sport in the break?",
        sportNone: "No other sport",
        sportTitle: { sport in
            switch sport {
            case .futsal: "Indoor football or futsal"
            case .hockey: "Ice hockey"
            case .skiing: "Downhill skiing"
            case .crossCountrySkiing: "Cross-country skiing"
            case .squash: "Squash"
            case .other: "Something else"
            }
        },
        sportPerWeek: { "\($0)× a week" },
        sportFooter: "Futsal, hockey and squash count as a hard day, so the plan drops one of its own short hard sessions for each; other sports replace an easy one.",
        awayQuestion: "Will you be away some weeks?",
        awayFooter: "The plan skips those weeks and moves the rest; nothing is made up.",
        testQuestion: "A short test after the rest?",
        testTitle: { test in
            switch test {
            case .submax: "Submaximal run (HRex)"
            case .ift: "30-15 fitness test"
            case .camera: "Camera: jump and sprint"
            case .noTest: "No test"
            }
        },
        testFooter: "Tests are offered, never required, and at most once in two weeks.",
        previewTitle: "Your break",
        phaseTitle: { phase in
            switch phase {
            case .rest: "Rest"
            case .block: "Block"
            case .deload: "Lighter week"
            case .maintain: "Keep fit"
            case .bridge: "Bridge to pre-season"
            case .away: "Away"
            }
        },
        phaseNote: { phase, week in
            switch phase {
            case .rest: "Rest is part of the plan: easy movement only, nothing to make up."
            case .block: "Block week \(week) of 3: a little more than last week, if last week went well."
            case .deload: "The block's lighter week: about a third shorter at the same intensity."
            case .maintain: "Keep what you built: the same week, nothing added."
            case .bridge: "Bridge to pre-season: changes of direction, sprints and small games, so the first week with the team is no jump."
            case .away: "You're away this week: nothing planned, nothing to make up."
            }
        },
        weeksCount: { "\($0) \(simplePlural($0, "week", "weeks"))" },
        endsAt: { "Ends at your first team training on \($0)." },
        openEnded: "Open-ended: runs until you stop it.",
        slotTitle: { slot in
            switch slot {
            case .intense: "Short and hard"
            case .easy: "Easy cardio"
            case .strength: "Leg strength"
            case .speed: "Speed and starts"
            case .upperCore: "Upper body and core"
            case .ball: "Weaker foot and technique"
            case .mobility: "Mobility"
            }
        },
        timelineHeader: "Week by week to the first team training",
        thisWeekHeader: "This week's days",
        testThisWeek: { "Test this week: \($0)." },
        editAnswers: "Change answers",
        planIt: "Plan the break",
        offerLighter: "Two weeks in a row under half done: fewer days, shorter sessions or just keeping fit may fit your break better. Change the answers any time.",
        weekGoesOn: { "Last week reached \($0) % of the plan. Nothing is made up: this week goes on as planned." },
        reason: { slot in
            switch slot {
            case .intense: "Break plan: a short hard session holds your running fitness."
            case .easy: "Break plan: easy aerobic work."
            case .strength: "Break plan: one or two strength sessions a week hold your strength."
            case .speed: "Break plan: sprints and starts."
            case .upperCore: "Break plan: upper body and core."
            case .ball: "Break plan: weaker foot and technique."
            case .mobility: "Break plan: easy movement and mobility."
            }
        },
        noteFreeDay: "Free day in your break plan.",
        noteWeekDone: "This week's sessions of this kind are done.",
        noteRecoveryWeek: "Recovery week: a session of this kind waits until next week.",
        reasonTeamPreseason: { "Your team is back in training: \($0) \(simplePlural($0, "week", "weeks")) of pre-season to the first match. Check your team's winter training times in Settings." },
        basis: "Built on detraining and minimal-dose studies: two short hard sessions and one strength session a week held fitness for weeks (Spiering 2021; Joo 2018); one main goal per block (Silva 2016). App defaults, not a tested programme.",
        startsOn: { "Starts \($0)" },
        endsBeforeMatch: { "Ends on \($0), five weeks before the first match." },
        weekRest: "Rest week",
        weekAway: "Away",
        reasonDayDemanding: "Your break plan has a demanding session today.",
        reasonDayOther: "Your break plan has a lighter session today.",
        reasonDayFree: "No session in your break plan today: rest or move freely.",
        reasonDayRestWeek: "Rest week in your break plan: rest or move freely."
    )

    static let cs = BreakStrings(
        title: "Naplánuj si pauzu",
        stepOf: { "Otázka \($0) z \($1)" },
        next: "Další",
        back: "Zpět",
        start: "Začít plán",
        datesQuestion: "Kdy pauza začíná a končí?",
        lastMatch: "Poslední zápas sezóny",
        teamStart: "První týmový trénink",
        firstMatch: "První mistrovský zápas",
        datesFooter: "Plán končí prvním týmovým tréninkem. Bez tohoto data skončí pět týdnů před prvním zápasem.",
        goalQuestion: "Co chceš v pauze dělat?",
        goalTitle: { goal in
            switch goal {
            case .maintain: "Odpočinout si a udržet formu"
            case .improve: "Zapracovat na sobě"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .maintain: "Minimum, které ve studiích udrželo kondici: dvě krátké náročné jednotky a jedna silová týdně."
            case .improve: "Jeden hlavní cíl na týdny pauzy, všechno ostatní na minimu."
            }
        },
        focusQuestion: "Na čem chceš zapracovat?",
        focusTitle: { focus in
            switch focus {
            case .endurance: "Vytrvalost"
            case .speed: "Rychlost a starty"
            case .strength: "Síla"
            }
        },
        focusDetail: { focus in
            switch focus {
            case .endurance: "Dvě intervalové jednotky týdně zvedly mladým elitním hráčům aerobní kondici asi o 10 % za 8 týdnů (Helgerud 2001)."
            case .speed: "Sprinty, kopce a skoky se silou nohou; startům samotné sprinty pomáhají méně než přidaná síla a skoky."
            case .strength: "Dvakrát týdně těžký trénink nohou, náročné kardio na kole, které brzdí nárůst síly méně než běh."
            }
        },
        focusHint: "Vyber jeden nebo víc. Víc cílů znamená pomalejší pokrok v každém z nich.",
        mixQuestion: "Jak cíle střídat?",
        mixTitle: { mix in
            switch mix {
            case .week: "V každém týdnu"
            case .blocks: "Jeden po druhém"
            }
        },
        mixDetail: { mix in
            switch mix {
            case .week: "Každý týden trochu od všeho; rychlost přibude ve druhé polovině, základ má přednost."
            case .blocks: "Nejdřív vytrvalost a síla, rychlost nakonec, nejblíž přípravě. Potřebuje aspoň dva týdny na cíl."
            }
        },
        weakerFoot: "Přidat slabší nohu a techniku",
        weakerFootDetail: "15 minut s míčem dvakrát až třikrát týdně. Lehké: nikdy se nepočítá jako těžký den.",
        daysQuestion: "Kolik dní v týdnu můžeš trénovat?",
        daysValue: { "\($0) \(czechPlural($0, one: "den", few: "dny", many: "dní")) v týdnu" },
        weekdaysHint: "Vyber dny, kdy můžeš, 2 až 5. Při víc dnech použije aplikace 5 z nich; při jednom dni přidá druhý. Nebo to nech na aplikaci.",
        minutesQuestion: "Kolik minut může mít jedna jednotka?",
        minutesValue: { $0 >= 60 ? "\($0)+ min" : "\($0) min" },
        placesQuestion: "Kde můžeš trénovat?",
        placeTitle: { place in
            switch place {
            case .gym: "Posilovna"
            case .pitch: "Hřiště nebo tráva"
            case .hill: "Kopec nebo schody"
            case .pool: "Bazén"
            case .bike: "Kolo nebo rotoped"
            case .home: "Doma (guma, činky, podložka)"
            case .ballWall: "Míč a zeď"
            case .partner: "Parťák na trénink"
            }
        },
        sportQuestion: "Děláš v pauze jiný sport?",
        sportNone: "Žádný jiný sport",
        sportTitle: { sport in
            switch sport {
            case .futsal: "Halový fotbal nebo futsal"
            case .hockey: "Hokej"
            case .skiing: "Sjezdové lyže"
            case .crossCountrySkiing: "Běžky"
            case .squash: "Squash"
            case .other: "Něco jiného"
            }
        },
        sportPerWeek: { "\($0)× týdně" },
        sportFooter: "Futsal, hokej a squash se počítají jako těžký den, takže plán za každý ubere jednu svou krátkou náročnou jednotku; jiné sporty nahradí lehkou.",
        awayQuestion: "Budeš některé týdny pryč?",
        awayFooter: "Plán ty týdny přeskočí a zbytek posune; nic se nedohání.",
        testQuestion: "Krátký test po odpočinku?",
        testTitle: { test in
            switch test {
            case .submax: "Submaximální běh (HRex)"
            case .ift: "Test 30-15"
            case .camera: "Kamera: výskok a sprint"
            case .noTest: "Bez testu"
            }
        },
        testFooter: "Testy se nabízejí, nikdy nejsou povinné, a nejvýš jednou za dva týdny.",
        previewTitle: "Tvoje pauza",
        phaseTitle: { phase in
            switch phase {
            case .rest: "Odpočinek"
            case .block: "Blok"
            case .deload: "Lehčí týden"
            case .maintain: "Udržet formu"
            case .bridge: "Přechod do přípravy"
            case .away: "Pryč"
            }
        },
        phaseNote: { phase, week in
            switch phase {
            case .rest: "Odpočinek je součást plánu: jen lehký pohyb, nic se nedohání."
            case .block: "Týden \(week) ze 3 v bloku: o kousek víc než minule, pokud minulý týden vyšel."
            case .deload: "Lehčí týden bloku: asi o třetinu kratší při stejné intenzitě."
            case .maintain: "Udrž, co máš: stejný týden, nic navíc."
            case .bridge: "Přechod do přípravy: změny směru, sprinty a malé hry, aby první týden s týmem nebyl skok."
            case .away: "Tento týden jsi pryč: nic naplánováno, nic se nedohání."
            }
        },
        weeksCount: { "\($0) \(czechPlural($0, one: "týden", few: "týdny", many: "týdnů"))" },
        endsAt: { "Končí prvním týmovým tréninkem \($0)." },
        openEnded: "Bez konce: běží, dokud ho nezastavíš.",
        slotTitle: { slot in
            switch slot {
            case .intense: "Krátce a náročně"
            case .easy: "Lehké kardio"
            case .strength: "Síla nohou"
            case .speed: "Rychlost a starty"
            case .upperCore: "Horní polovina a střed těla"
            case .ball: "Slabší noha a technika"
            case .mobility: "Mobilita"
            }
        },
        timelineHeader: "Týden po týdnu do prvního týmového tréninku",
        thisWeekHeader: "Dny tohoto týdne",
        testThisWeek: { "Tento týden test: \($0)." },
        editAnswers: "Změnit odpovědi",
        planIt: "Naplánovat pauzu",
        offerLighter: "Dva týdny po sobě pod polovinou: možná ti víc sedne méně dní, kratší jednotky nebo jen udržování. Odpovědi můžeš kdykoli změnit.",
        weekGoesOn: { "Minulý týden jsi splnil \($0) % plánu. Nic se nedohání: tento týden jde podle plánu." },
        reason: { slot in
            switch slot {
            case .intense: "Plán pauzy: krátká náročná jednotka udrží běžeckou kondici."
            case .easy: "Plán pauzy: lehká aerobní práce."
            case .strength: "Plán pauzy: jedna až dvě silové jednotky týdně udrží sílu."
            case .speed: "Plán pauzy: sprinty a starty."
            case .upperCore: "Plán pauzy: horní polovina a střed těla."
            case .ball: "Plán pauzy: slabší noha a technika."
            case .mobility: "Plán pauzy: lehký pohyb a mobilita."
            }
        },
        noteFreeDay: "Volný den v plánu pauzy.",
        noteWeekDone: "Jednotky tohoto druhu máš na tento týden splněné.",
        noteRecoveryWeek: "Týden regenerace: jednotka tohoto druhu počká do příštího týdne.",
        reasonTeamPreseason: { "Tým zase trénuje: \($0) \(czechPlural($0, one: "týden", few: "týdny", many: "týdnů")) přípravy do prvního zápasu. Zkontroluj v Nastavení zimní časy týmových tréninků." },
        basis: "Postaveno na studiích detréninku a minimální dávky: dvě krátké náročné jednotky a jedna silová týdně udržely kondici na týdny (Spiering 2021; Joo 2018); jeden hlavní cíl na blok (Silva 2016). Výchozí hodnoty aplikace, ne otestovaný program.",
        startsOn: { "Začíná \($0)" },
        endsBeforeMatch: { "Končí \($0), pět týdnů před prvním zápasem." },
        weekRest: "Týden odpočinku",
        weekAway: "Pryč",
        reasonDayDemanding: "Plán pauzy má dnes náročnou jednotku.",
        reasonDayOther: "Plán pauzy má dnes lehčí jednotku.",
        reasonDayFree: "Dnes v plánu pauzy nic není: odpočinek nebo volný pohyb.",
        reasonDayRestWeek: "Týden odpočinku v plánu pauzy: odpočinek nebo volný pohyb."
    )

    static let de = BreakStrings(
        title: "Plane deine Pause",
        stepOf: { "Frage \($0) von \($1)" },
        next: "Weiter",
        back: "Zurück",
        start: "Plan starten",
        datesQuestion: "Wann beginnt und endet deine Pause?",
        lastMatch: "Letztes Spiel der Saison",
        teamStart: "Erstes Mannschaftstraining",
        firstMatch: "Erstes Ligaspiel",
        datesFooter: "Der Plan endet mit deinem ersten Mannschaftstraining. Ohne dieses Datum endet er fünf Wochen vor dem ersten Spiel.",
        goalQuestion: "Was willst du in der Pause?",
        goalTitle: { goal in
            switch goal {
            case .maintain: "Erholen und fit bleiben"
            case .improve: "An mir arbeiten"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .maintain: "Das Minimum, das in Studien die Fitness hielt: zwei kurze harte Einheiten und eine Krafteinheit pro Woche."
            case .improve: "Ein Hauptziel für die Wochen der Pause, alles andere auf dem Minimum."
            }
        },
        focusQuestion: "Woran willst du arbeiten?",
        focusTitle: { focus in
            switch focus {
            case .endurance: "Ausdauer"
            case .speed: "Schnelligkeit und Antritt"
            case .strength: "Kraft"
            }
        },
        focusDetail: { focus in
            switch focus {
            case .endurance: "Zwei Intervalleinheiten pro Woche steigerten bei jungen Elitespielern die aerobe Fitness in 8 Wochen um etwa 10 % (Helgerud 2001)."
            case .speed: "Sprints, Hügel und Sprünge mit Beinkraft; für den Antritt helfen Sprints allein weniger als zusätzliche Kraft und Sprünge."
            case .strength: "Schweres Beintraining zweimal pro Woche, die harte Ausdauer auf dem Rad, das der Kraft weniger im Weg steht als Laufen."
            }
        },
        focusHint: "Wähle eins oder mehrere. Mehr Ziele heißt langsamerer Fortschritt bei jedem.",
        mixQuestion: "Wie sollen sich die Ziele abwechseln?",
        mixTitle: { mix in
            switch mix {
            case .week: "In jeder Woche"
            case .blocks: "Eins nach dem anderen"
            }
        },
        mixDetail: { mix in
            switch mix {
            case .week: "Jede Woche ein bisschen von allem; Schnelligkeit kommt in der zweiten Hälfte dazu, die Grundlage geht vor."
            case .blocks: "Erst Ausdauer und Kraft, Schnelligkeit zuletzt, am nächsten an der Vorbereitung. Braucht mindestens zwei Wochen pro Ziel."
            }
        },
        weakerFoot: "Schwächeren Fuß und Technik dazunehmen",
        weakerFootDetail: "15 Minuten mit Ball zwei- bis dreimal pro Woche. Leicht: zählt nie als harter Tag.",
        daysQuestion: "An wie vielen Tagen pro Woche kannst du trainieren?",
        daysValue: { "\($0) \(simplePlural($0, "Tag", "Tage")) pro Woche" },
        weekdaysHint: "Wähle deine Tage, 2 bis 5. Bei mehr Tagen nutzt die App 5 davon; bei einem Tag ergänzt sie einen zweiten. Oder überlass es der App.",
        minutesQuestion: "Wie lang darf eine Einheit sein?",
        minutesValue: { $0 >= 60 ? "\($0)+ Min." : "\($0) Min." },
        placesQuestion: "Wo kannst du trainieren?",
        placeTitle: { place in
            switch place {
            case .gym: "Fitnessstudio"
            case .pitch: "Platz oder Wiese"
            case .hill: "Hügel oder Treppen"
            case .pool: "Schwimmbad"
            case .bike: "Rad oder Heimtrainer"
            case .home: "Zu Hause (Band, Hanteln, Matte)"
            case .ballWall: "Ball und eine Wand"
            case .partner: "Ein Trainingspartner"
            }
        },
        sportQuestion: "Machst du in der Pause einen anderen Sport?",
        sportNone: "Kein anderer Sport",
        sportTitle: { sport in
            switch sport {
            case .futsal: "Hallenfußball oder Futsal"
            case .hockey: "Eishockey"
            case .skiing: "Ski alpin"
            case .crossCountrySkiing: "Langlauf"
            case .squash: "Squash"
            case .other: "Etwas anderes"
            }
        },
        sportPerWeek: { "\($0)× pro Woche" },
        sportFooter: "Futsal, Eishockey und Squash zählen als harter Tag, daher streicht der Plan dafür jeweils eine seiner kurzen harten Einheiten; andere Sportarten ersetzen eine leichte.",
        awayQuestion: "Bist du in manchen Wochen weg?",
        awayFooter: "Der Plan überspringt diese Wochen und verschiebt den Rest; nichts wird nachgeholt.",
        testQuestion: "Ein kurzer Test nach der Erholung?",
        testTitle: { test in
            switch test {
            case .submax: "Submaximaler Lauf (HRex)"
            case .ift: "30-15-Fitnesstest"
            case .camera: "Kamera: Sprung und Sprint"
            case .noTest: "Kein Test"
            }
        },
        testFooter: "Tests werden angeboten, nie verlangt, und höchstens einmal in zwei Wochen.",
        previewTitle: "Deine Pause",
        phaseTitle: { phase in
            switch phase {
            case .rest: "Erholung"
            case .block: "Block"
            case .deload: "Leichtere Woche"
            case .maintain: "Fit bleiben"
            case .bridge: "Brücke zur Vorbereitung"
            case .away: "Unterwegs"
            }
        },
        phaseNote: { phase, week in
            switch phase {
            case .rest: "Erholung gehört zum Plan: nur lockere Bewegung, nichts nachzuholen."
            case .block: "Blockwoche \(week) von 3: etwas mehr als letzte Woche, wenn die letzte Woche gut lief."
            case .deload: "Die leichtere Woche des Blocks: etwa ein Drittel kürzer bei gleicher Intensität."
            case .maintain: "Halte, was du aufgebaut hast: dieselbe Woche, nichts dazu."
            case .bridge: "Brücke zur Vorbereitung: Richtungswechsel, Sprints und kleine Spiele, damit die erste Woche mit dem Team kein Sprung ist."
            case .away: "Diese Woche bist du weg: nichts geplant, nichts nachzuholen."
            }
        },
        weeksCount: { "\($0) \(simplePlural($0, "Woche", "Wochen"))" },
        endsAt: { "Endet mit deinem ersten Mannschaftstraining am \($0)." },
        openEnded: "Ohne Enddatum: läuft, bis du ihn beendest.",
        slotTitle: { slot in
            switch slot {
            case .intense: "Kurz und hart"
            case .easy: "Lockere Ausdauer"
            case .strength: "Beinkraft"
            case .speed: "Schnelligkeit und Antritt"
            case .upperCore: "Oberkörper und Rumpf"
            case .ball: "Schwächerer Fuß und Technik"
            case .mobility: "Mobilität"
            }
        },
        timelineHeader: "Woche für Woche bis zum ersten Mannschaftstraining",
        thisWeekHeader: "Die Tage dieser Woche",
        testThisWeek: { "Test diese Woche: \($0)." },
        editAnswers: "Antworten ändern",
        planIt: "Pause planen",
        offerLighter: "Zwei Wochen nacheinander weniger als die Hälfte geschafft: Weniger Tage, kürzere Einheiten oder nur Fitbleiben passen vielleicht besser zu deiner Pause. Du kannst die Antworten jederzeit ändern.",
        weekGoesOn: { "Letzte Woche hast du \($0) % des Plans geschafft. Nichts wird nachgeholt: Diese Woche läuft wie geplant." },
        reason: { slot in
            switch slot {
            case .intense: "Pausenplan: Eine kurze harte Einheit hält deine Laufform."
            case .easy: "Pausenplan: lockere aerobe Arbeit."
            case .strength: "Pausenplan: Ein bis zwei Krafteinheiten pro Woche halten deine Kraft."
            case .speed: "Pausenplan: Sprints und Antritte."
            case .upperCore: "Pausenplan: Oberkörper und Rumpf."
            case .ball: "Pausenplan: schwächerer Fuß und Technik."
            case .mobility: "Pausenplan: lockere Bewegung und Mobilität."
            }
        },
        noteFreeDay: "Freier Tag in deinem Pausenplan.",
        noteWeekDone: "Die Einheiten dieser Art für diese Woche sind erledigt.",
        noteRecoveryWeek: "Erholungswoche: Eine Einheit dieser Art wartet bis nächste Woche.",
        reasonTeamPreseason: { "Dein Team trainiert wieder: \($0) \(simplePlural($0, "Woche", "Wochen")) Vorbereitung bis zum ersten Spiel. Prüfe in den Einstellungen die Winter-Trainingszeiten deines Teams." },
        basis: "Gestützt auf Studien zu Trainingspausen und Minimaldosis: Zwei kurze harte Einheiten und eine Krafteinheit pro Woche hielten die Fitness über Wochen (Spiering 2021; Joo 2018); ein Hauptziel pro Block (Silva 2016). Standardwerte der App, kein getestetes Programm.",
        startsOn: { "Beginnt am \($0)" },
        endsBeforeMatch: { "Endet am \($0), fünf Wochen vor dem ersten Spiel." },
        weekRest: "Erholungswoche",
        weekAway: "Unterwegs",
        reasonDayDemanding: "Dein Pausenplan hat heute eine harte Einheit.",
        reasonDayOther: "Dein Pausenplan hat heute eine leichtere Einheit.",
        reasonDayFree: "Heute steht in deinem Pausenplan nichts an: Ruhe oder freie Bewegung.",
        reasonDayRestWeek: "Erholungswoche in deinem Pausenplan: Ruhe oder freie Bewegung."
    )

    static let fr = BreakStrings(
        title: "Planifie ta trêve",
        stepOf: { "Question \($0) sur \($1)" },
        next: "Suivant",
        back: "Retour",
        start: "Lancer le plan",
        datesQuestion: "Quand commence et se termine ta trêve ?",
        lastMatch: "Dernier match de la saison",
        teamStart: "Premier entraînement d’équipe",
        firstMatch: "Premier match de championnat",
        datesFooter: "Le plan se termine à ton premier entraînement d’équipe. Sans cette date, il se termine cinq semaines avant le premier match.",
        goalQuestion: "Que veux-tu faire pendant la trêve ?",
        goalTitle: { goal in
            switch goal {
            case .maintain: "Me reposer et rester en forme"
            case .improve: "Travailler sur moi"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .maintain: "Le minimum qui a maintenu la condition dans les études : deux séances courtes et intenses et une séance de force par semaine."
            case .improve: "Un objectif principal pour les semaines de trêve, tout le reste au minimum."
            }
        },
        focusQuestion: "Sur quoi veux-tu travailler ?",
        focusTitle: { focus in
            switch focus {
            case .endurance: "Endurance"
            case .speed: "Vitesse et démarrages"
            case .strength: "Force"
            }
        },
        focusDetail: { focus in
            switch focus {
            case .endurance: "Deux séances d’intervalles par semaine ont amélioré la condition aérobie d’environ 10 % en 8 semaines chez de jeunes joueurs d’élite (Helgerud 2001)."
            case .speed: "Sprints, côtes et sauts avec de la force dans les jambes ; pour les démarrages, les sprints seuls aident moins que l’ajout de force et de sauts."
            case .strength: "Musculation lourde des jambes deux fois par semaine, le cardio intense à vélo, qui freine moins la force que la course."
            }
        },
        focusHint: "Choisis-en un ou plusieurs. Plus d’objectifs, c’est des progrès plus lents dans chacun.",
        mixQuestion: "Comment alterner les objectifs ?",
        mixTitle: { mix in
            switch mix {
            case .week: "Chaque semaine"
            case .blocks: "L’un après l’autre"
            }
        },
        mixDetail: { mix in
            switch mix {
            case .week: "Chaque semaine un peu de tout ; la vitesse arrive dans la seconde moitié, la base passe d’abord."
            case .blocks: "D’abord l’endurance et la force, la vitesse en dernier, au plus près de la préparation. Il faut au moins deux semaines par objectif."
            }
        },
        weakerFoot: "Ajouter le pied faible et la technique",
        weakerFootDetail: "15 minutes avec un ballon deux ou trois fois par semaine. Léger : ne compte jamais comme une journée dure.",
        daysQuestion: "Combien de jours par semaine peux-tu t’entraîner ?",
        daysValue: { "\($0) \($0 <= 1 ? "jour" : "jours") par semaine" },
        weekdaysHint: "Choisis tes jours, de 2 à 5. Avec plus de jours, l’app en utilise 5 ; avec un seul jour, elle en ajoute un deuxième. Ou laisse l’app décider.",
        minutesQuestion: "Combien de temps peut durer une séance ?",
        minutesValue: { $0 >= 60 ? "\($0)+ min" : "\($0) min" },
        placesQuestion: "Où peux-tu t’entraîner ?",
        placeTitle: { place in
            switch place {
            case .gym: "Salle de sport"
            case .pitch: "Terrain ou herbe"
            case .hill: "Côte ou escaliers"
            case .pool: "Piscine"
            case .bike: "Vélo ou home-trainer"
            case .home: "À la maison (élastique, haltères, tapis)"
            case .ballWall: "Un ballon et un mur"
            case .partner: "Un partenaire d’entraînement"
            }
        },
        sportQuestion: "Pratiques-tu un autre sport pendant la trêve ?",
        sportNone: "Pas d’autre sport",
        sportTitle: { sport in
            switch sport {
            case .futsal: "Foot en salle ou futsal"
            case .hockey: "Hockey sur glace"
            case .skiing: "Ski alpin"
            case .crossCountrySkiing: "Ski de fond"
            case .squash: "Squash"
            case .other: "Autre chose"
            }
        },
        sportPerWeek: { "\($0) fois par semaine" },
        sportFooter: "Le futsal, le hockey et le squash comptent comme une journée dure : le plan retire pour chacun une de ses séances courtes et intenses ; les autres sports remplacent une séance facile.",
        awayQuestion: "Seras-tu absent certaines semaines ?",
        awayFooter: "Le plan saute ces semaines et décale le reste ; rien n’est rattrapé.",
        testQuestion: "Un court test après le repos ?",
        testTitle: { test in
            switch test {
            case .submax: "Course sous-maximale (HRex)"
            case .ift: "Test 30-15"
            case .camera: "Caméra : saut et sprint"
            case .noTest: "Pas de test"
            }
        },
        testFooter: "Les tests sont proposés, jamais obligatoires, et au plus une fois toutes les deux semaines.",
        previewTitle: "Ta trêve",
        phaseTitle: { phase in
            switch phase {
            case .rest: "Repos"
            case .block: "Bloc"
            case .deload: "Semaine plus légère"
            case .maintain: "Rester en forme"
            case .bridge: "Pont vers la préparation"
            case .away: "Absent"
            }
        },
        phaseNote: { phase, week in
            switch phase {
            case .rest: "Le repos fait partie du plan : bouger tranquillement, rien à rattraper."
            case .block: "Semaine \(week) sur 3 du bloc : un peu plus que la semaine dernière, si elle s’est bien passée."
            case .deload: "La semaine plus légère du bloc : environ un tiers plus courte à la même intensité."
            case .maintain: "Garde ce que tu as construit : la même semaine, rien de plus."
            case .bridge: "Pont vers la préparation : changements de direction, sprints et petits jeux, pour que la première semaine avec l’équipe ne soit pas un choc."
            case .away: "Tu es absent cette semaine : rien de prévu, rien à rattraper."
            }
        },
        weeksCount: { "\($0) \($0 <= 1 ? "semaine" : "semaines")" },
        endsAt: { "Se termine à ton premier entraînement d’équipe, le \($0)." },
        openEnded: "Sans fin : continue jusqu’à ce que tu l’arrêtes.",
        slotTitle: { slot in
            switch slot {
            case .intense: "Court et intense"
            case .easy: "Cardio facile"
            case .strength: "Force des jambes"
            case .speed: "Vitesse et démarrages"
            case .upperCore: "Haut du corps et gainage"
            case .ball: "Pied faible et technique"
            case .mobility: "Mobilité"
            }
        },
        timelineHeader: "Semaine par semaine jusqu’au premier entraînement d’équipe",
        thisWeekHeader: "Les jours de cette semaine",
        testThisWeek: { "Test cette semaine : \($0)." },
        editAnswers: "Modifier les réponses",
        planIt: "Planifier la trêve",
        offerLighter: "Deux semaines de suite sous la moitié : moins de jours, des séances plus courtes ou simplement rester en forme conviendraient peut-être mieux à ta trêve. Tu peux modifier tes réponses à tout moment.",
        weekGoesOn: { "La semaine dernière, tu as fait \($0) % du plan. Rien n’est rattrapé : cette semaine se déroule comme prévu." },
        reason: { slot in
            switch slot {
            case .intense: "Plan de trêve : une séance courte et intense garde ta condition de course."
            case .easy: "Plan de trêve : travail aérobie facile."
            case .strength: "Plan de trêve : une ou deux séances de force par semaine gardent ta force."
            case .speed: "Plan de trêve : sprints et démarrages."
            case .upperCore: "Plan de trêve : haut du corps et gainage."
            case .ball: "Plan de trêve : pied faible et technique."
            case .mobility: "Plan de trêve : bouger tranquillement et mobilité."
            }
        },
        noteFreeDay: "Jour libre dans ton plan de trêve.",
        noteWeekDone: "Les séances de ce type sont faites pour cette semaine.",
        noteRecoveryWeek: "Semaine de récupération : une séance de ce type attend la semaine prochaine.",
        reasonTeamPreseason: { "Ton équipe reprend l’entraînement : \($0) \($0 <= 1 ? "semaine" : "semaines") de préparation jusqu’au premier match. Vérifie les horaires d’entraînement d’hiver de ton équipe dans les Réglages." },
        basis: "Fondé sur des études du désentraînement et de la dose minimale : deux séances courtes et intenses et une séance de force par semaine ont maintenu la condition pendant des semaines (Spiering 2021 ; Joo 2018) ; un objectif principal par bloc (Silva 2016). Valeurs par défaut de l’app, pas un programme testé.",
        startsOn: { "Commence le \($0)" },
        endsBeforeMatch: { "Se termine le \($0), cinq semaines avant le premier match." },
        weekRest: "Semaine de repos",
        weekAway: "Absent",
        reasonDayDemanding: "Ton plan de trêve prévoit une séance exigeante aujourd’hui.",
        reasonDayOther: "Ton plan de trêve prévoit une séance plus légère aujourd’hui.",
        reasonDayFree: "Rien dans ton plan de trêve aujourd’hui : repos ou mouvement libre.",
        reasonDayRestWeek: "Semaine de repos dans ton plan de trêve : repos ou mouvement libre."
    )

    static let es = BreakStrings(
        title: "Planifica tu parón",
        stepOf: { "Pregunta \($0) de \($1)" },
        next: "Siguiente",
        back: "Atrás",
        start: "Empezar el plan",
        datesQuestion: "¿Cuándo empieza y termina tu parón?",
        lastMatch: "Último partido de la temporada",
        teamStart: "Primer entrenamiento con el equipo",
        firstMatch: "Primer partido de liga",
        datesFooter: "El plan termina en tu primer entrenamiento con el equipo. Sin esa fecha, termina cinco semanas antes del primer partido.",
        goalQuestion: "¿Qué quieres hacer en el parón?",
        goalTitle: { goal in
            switch goal {
            case .maintain: "Descansar y mantenerme en forma"
            case .improve: "Mejorar"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .maintain: "El mínimo que mantuvo la forma en los estudios: dos sesiones cortas e intensas y una de fuerza por semana."
            case .improve: "Un objetivo principal para las semanas del parón y todo lo demás al mínimo."
            }
        },
        focusQuestion: "¿En qué quieres trabajar?",
        focusTitle: { focus in
            switch focus {
            case .endurance: "Resistencia"
            case .speed: "Velocidad y arrancadas"
            case .strength: "Fuerza"
            }
        },
        focusDetail: { focus in
            switch focus {
            case .endurance: "Dos sesiones de intervalos por semana mejoraron la forma aeróbica de jóvenes jugadores de élite en un 10 % aproximadamente en 8 semanas (Helgerud 2001)."
            case .speed: "Sprints, cuestas y saltos con fuerza de piernas; para las arrancadas, los sprints solos ayudan menos que añadir fuerza y saltos."
            case .strength: "Trabajo pesado de piernas dos veces por semana y el cardio intenso en bici, que estorba menos a la fuerza que correr."
            }
        },
        focusHint: "Elige uno o varios. Más objetivos significa un progreso más lento en cada uno.",
        mixQuestion: "¿Cómo alternar los objetivos?",
        mixTitle: { mix in
            switch mix {
            case .week: "Cada semana"
            case .blocks: "Uno tras otro"
            }
        },
        mixDetail: { mix in
            switch mix {
            case .week: "Cada semana un poco de todo; la velocidad entra en la segunda mitad, la base va primero."
            case .blocks: "Primero resistencia y fuerza, la velocidad al final, lo más cerca de la pretemporada. Necesita al menos dos semanas por objetivo."
            }
        },
        weakerFoot: "Añadir pierna débil y técnica",
        weakerFootDetail: "15 minutos con balón dos o tres veces por semana. Ligero: nunca cuenta como día duro.",
        daysQuestion: "¿Cuántos días por semana puedes entrenar?",
        daysValue: { "\($0) \(simplePlural($0, "día", "días")) por semana" },
        weekdaysHint: "Elige tus días, de 2 a 5. Con más días la app usa 5 de ellos; con un solo día añade un segundo. O déjalo en manos de la app.",
        minutesQuestion: "¿Cuánto puede durar una sesión?",
        minutesValue: { $0 >= 60 ? "\($0)+ min" : "\($0) min" },
        placesQuestion: "¿Dónde puedes entrenar?",
        placeTitle: { place in
            switch place {
            case .gym: "Gimnasio"
            case .pitch: "Campo o césped"
            case .hill: "Cuesta o escaleras"
            case .pool: "Piscina"
            case .bike: "Bici o rodillo"
            case .home: "En casa (banda elástica, mancuernas, esterilla)"
            case .ballWall: "Balón y una pared"
            case .partner: "Un compañero de entrenamiento"
            }
        },
        sportQuestion: "¿Practicas otro deporte en el parón?",
        sportNone: "Ningún otro deporte",
        sportTitle: { sport in
            switch sport {
            case .futsal: "Fútbol indoor o fútbol sala"
            case .hockey: "Hockey sobre hielo"
            case .skiing: "Esquí alpino"
            case .crossCountrySkiing: "Esquí de fondo"
            case .squash: "Squash"
            case .other: "Otra cosa"
            }
        },
        sportPerWeek: { "\($0) \(simplePlural($0, "vez", "veces")) por semana" },
        sportFooter: "El futsal, el hockey y el squash cuentan como día duro, así que el plan quita por cada uno una de sus sesiones cortas e intensas; otros deportes sustituyen una suave.",
        awayQuestion: "¿Estarás fuera algunas semanas?",
        awayFooter: "El plan se salta esas semanas y mueve el resto; no se recupera nada.",
        testQuestion: "¿Un test corto después del descanso?",
        testTitle: { test in
            switch test {
            case .submax: "Carrera submáxima (HRex)"
            case .ift: "Test 30-15"
            case .camera: "Cámara: salto y sprint"
            case .noTest: "Sin test"
            }
        },
        testFooter: "Los tests se ofrecen, nunca son obligatorios, y como mucho una vez cada dos semanas.",
        previewTitle: "Tu parón",
        phaseTitle: { phase in
            switch phase {
            case .rest: "Descanso"
            case .block: "Bloque"
            case .deload: "Semana más ligera"
            case .maintain: "Mantener la forma"
            case .bridge: "Puente a la pretemporada"
            case .away: "Fuera"
            }
        },
        phaseNote: { phase, week in
            switch phase {
            case .rest: "El descanso es parte del plan: solo movimiento suave, nada que recuperar."
            case .block: "Semana \(week) de 3 del bloque: un poco más que la semana pasada, si fue bien."
            case .deload: "La semana más ligera del bloque: alrededor de un tercio más corta con la misma intensidad."
            case .maintain: "Mantén lo que has construido: la misma semana, nada más."
            case .bridge: "Puente a la pretemporada: cambios de dirección, sprints y partidos reducidos, para que la primera semana con el equipo no sea un salto."
            case .away: "Esta semana estás fuera: nada planeado, nada que recuperar."
            }
        },
        weeksCount: { "\($0) \(simplePlural($0, "semana", "semanas"))" },
        endsAt: { "Termina en tu primer entrenamiento con el equipo, el \($0)." },
        openEnded: "Sin final: sigue hasta que lo detengas.",
        slotTitle: { slot in
            switch slot {
            case .intense: "Corto e intenso"
            case .easy: "Cardio suave"
            case .strength: "Fuerza de piernas"
            case .speed: "Velocidad y arrancadas"
            case .upperCore: "Tren superior y core"
            case .ball: "Pierna débil y técnica"
            case .mobility: "Movilidad"
            }
        },
        timelineHeader: "Semana a semana hasta el primer entrenamiento con el equipo",
        thisWeekHeader: "Los días de esta semana",
        testThisWeek: { "Test esta semana: \($0)." },
        editAnswers: "Cambiar respuestas",
        planIt: "Planificar el parón",
        offerLighter: "Dos semanas seguidas por debajo de la mitad: menos días, sesiones más cortas o solo mantener la forma quizá encajen mejor en tu parón. Puedes cambiar las respuestas cuando quieras.",
        weekGoesOn: { "La semana pasada hiciste el \($0) % del plan. No se recupera nada: esta semana sigue según lo previsto." },
        reason: { slot in
            switch slot {
            case .intense: "Plan del parón: una sesión corta e intensa mantiene tu forma de carrera."
            case .easy: "Plan del parón: trabajo aeróbico suave."
            case .strength: "Plan del parón: una o dos sesiones de fuerza por semana mantienen tu fuerza."
            case .speed: "Plan del parón: sprints y arrancadas."
            case .upperCore: "Plan del parón: tren superior y core."
            case .ball: "Plan del parón: pierna débil y técnica."
            case .mobility: "Plan del parón: movimiento suave y movilidad."
            }
        },
        noteFreeDay: "Día libre en tu plan del parón.",
        noteWeekDone: "Las sesiones de este tipo ya están hechas esta semana.",
        noteRecoveryWeek: "Semana de recuperación: una sesión de este tipo espera a la semana que viene.",
        reasonTeamPreseason: { "Tu equipo vuelve a entrenar: \($0) \(simplePlural($0, "semana", "semanas")) de pretemporada hasta el primer partido. Revisa en Ajustes los horarios de invierno de tu equipo." },
        basis: "Basado en estudios de desentrenamiento y dosis mínima: dos sesiones cortas e intensas y una de fuerza por semana mantuvieron la forma durante semanas (Spiering 2021; Joo 2018); un objetivo principal por bloque (Silva 2016). Valores por defecto de la app, no un programa probado.",
        startsOn: { "Empieza el \($0)" },
        endsBeforeMatch: { "Termina el \($0), cinco semanas antes del primer partido." },
        weekRest: "Semana de descanso",
        weekAway: "Fuera",
        reasonDayDemanding: "Tu plan del parón tiene hoy una sesión exigente.",
        reasonDayOther: "Tu plan del parón tiene hoy una sesión más suave.",
        reasonDayFree: "Hoy no hay nada en tu plan del parón: descanso o movimiento libre.",
        reasonDayRestWeek: "Semana de descanso en tu plan del parón: descanso o movimiento libre."
    )

    static let pl = BreakStrings(
        title: "Zaplanuj przerwę",
        stepOf: { "Pytanie \($0) z \($1)" },
        next: "Dalej",
        back: "Wstecz",
        start: "Zacznij plan",
        datesQuestion: "Kiedy zaczyna się i kończy twoja przerwa?",
        lastMatch: "Ostatni mecz sezonu",
        teamStart: "Pierwszy trening drużyny",
        firstMatch: "Pierwszy mecz ligowy",
        datesFooter: "Plan kończy się na pierwszym treningu drużyny. Bez tej daty kończy się pięć tygodni przed pierwszym meczem.",
        goalQuestion: "Co chcesz robić w przerwie?",
        goalTitle: { goal in
            switch goal {
            case .maintain: "Odpocząć i utrzymać formę"
            case .improve: "Popracować nad sobą"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .maintain: "Minimum, które w badaniach utrzymało formę: dwa krótkie mocne treningi i jeden siłowy w tygodniu."
            case .improve: "Jeden główny cel na tygodnie przerwy, wszystko inne na minimum."
            }
        },
        focusQuestion: "Nad czym chcesz popracować?",
        focusTitle: { focus in
            switch focus {
            case .endurance: "Wytrzymałość"
            case .speed: "Szybkość i starty"
            case .strength: "Siła"
            }
        },
        focusDetail: { focus in
            switch focus {
            case .endurance: "Dwa treningi interwałowe w tygodniu poprawiły młodym elitarnym zawodnikom wydolność tlenową o około 10 % w 8 tygodni (Helgerud 2001)."
            case .speed: "Sprinty, podbiegi i skoki z siłą nóg; przy startach same sprinty pomagają mniej niż dodatkowa siła i skoki."
            case .strength: "Ciężki trening nóg dwa razy w tygodniu, mocne cardio na rowerze, który mniej przeszkadza sile niż bieganie."
            }
        },
        focusHint: "Wybierz jeden lub kilka. Więcej celów to wolniejsze postępy w każdym.",
        mixQuestion: "Jak przeplatać cele?",
        mixTitle: { mix in
            switch mix {
            case .week: "W każdym tygodniu"
            case .blocks: "Jeden po drugim"
            }
        },
        mixDetail: { mix in
            switch mix {
            case .week: "Co tydzień trochę wszystkiego; szybkość dochodzi w drugiej połowie, najpierw baza."
            case .blocks: "Najpierw wytrzymałość i siła, szybkość na koniec, najbliżej okresu przygotowawczego. Potrzeba co najmniej dwóch tygodni na cel."
            }
        },
        weakerFoot: "Dodaj słabszą nogę i technikę",
        weakerFootDetail: "15 minut z piłką dwa lub trzy razy w tygodniu. Lekkie: nigdy nie liczy się jako ciężki dzień.",
        daysQuestion: "Ile dni w tygodniu możesz trenować?",
        daysValue: { "\($0) \(slavicPlural($0, one: "dzień", few: "dni", many: "dni")) w tygodniu" },
        weekdaysHint: "Wybierz dni, od 2 do 5. Przy większej liczbie aplikacja użyje 5 z nich; przy jednym doda drugi. Albo zostaw to aplikacji.",
        minutesQuestion: "Ile może trwać jeden trening?",
        minutesValue: { $0 >= 60 ? "\($0)+ min" : "\($0) min" },
        placesQuestion: "Gdzie możesz trenować?",
        placeTitle: { place in
            switch place {
            case .gym: "Siłownia"
            case .pitch: "Boisko lub trawa"
            case .hill: "Wzniesienie lub schody"
            case .pool: "Basen"
            case .bike: "Rower lub trenażer"
            case .home: "W domu (guma, hantle, mata)"
            case .ballWall: "Piłka i ściana"
            case .partner: "Partner treningowy"
            }
        },
        sportQuestion: "Uprawiasz w przerwie inny sport?",
        sportNone: "Żaden inny sport",
        sportTitle: { sport in
            switch sport {
            case .futsal: "Piłka halowa lub futsal"
            case .hockey: "Hokej na lodzie"
            case .skiing: "Narciarstwo zjazdowe"
            case .crossCountrySkiing: "Narciarstwo biegowe"
            case .squash: "Squash"
            case .other: "Coś innego"
            }
        },
        sportPerWeek: { "\($0)× w tygodniu" },
        sportFooter: "Futsal, hokej i squash liczą się jako ciężki dzień, więc plan za każdy zabiera jeden swój krótki mocny trening; inne sporty zastępują lekki.",
        awayQuestion: "Czy w niektóre tygodnie cię nie będzie?",
        awayFooter: "Plan pominie te tygodnie i przesunie resztę; nic się nie nadrabia.",
        testQuestion: "Krótki test po odpoczynku?",
        testTitle: { test in
            switch test {
            case .submax: "Bieg submaksymalny (HRex)"
            case .ift: "Test 30-15"
            case .camera: "Kamera: skok i sprint"
            case .noTest: "Bez testu"
            }
        },
        testFooter: "Testy są proponowane, nigdy wymagane, i najwyżej raz na dwa tygodnie.",
        previewTitle: "Twoja przerwa",
        phaseTitle: { phase in
            switch phase {
            case .rest: "Odpoczynek"
            case .block: "Blok"
            case .deload: "Lżejszy tydzień"
            case .maintain: "Utrzymanie formy"
            case .bridge: "Pomost do okresu przygotowawczego"
            case .away: "Wyjazd"
            }
        },
        phaseNote: { phase, week in
            switch phase {
            case .rest: "Odpoczynek jest częścią planu: tylko lekki ruch, nic do nadrabiania."
            case .block: "Tydzień \(week) z 3 w bloku: trochę więcej niż w zeszłym tygodniu, jeśli poszedł dobrze."
            case .deload: "Lżejszy tydzień bloku: mniej więcej o jedną trzecią krócej przy tej samej intensywności."
            case .maintain: "Utrzymaj to, co zbudowałeś: ten sam tydzień, nic więcej."
            case .bridge: "Pomost do okresu przygotowawczego: zmiany kierunku, sprinty i gry w małych grupach, żeby pierwszy tydzień z drużyną nie był skokiem."
            case .away: "W tym tygodniu cię nie ma: nic nie jest zaplanowane, nic do nadrabiania."
            }
        },
        weeksCount: { "\($0) \(slavicPlural($0, one: "tydzień", few: "tygodnie", many: "tygodni"))" },
        endsAt: { "Kończy się na pierwszym treningu drużyny \($0)." },
        openEnded: "Bez końca: trwa, dopóki go nie zatrzymasz.",
        slotTitle: { slot in
            switch slot {
            case .intense: "Krótko i mocno"
            case .easy: "Lekkie cardio"
            case .strength: "Siła nóg"
            case .speed: "Szybkość i starty"
            case .upperCore: "Górna część ciała i core"
            case .ball: "Słabsza noga i technika"
            case .mobility: "Mobilność"
            }
        },
        timelineHeader: "Tydzień po tygodniu do pierwszego treningu drużyny",
        thisWeekHeader: "Dni tego tygodnia",
        testThisWeek: { "Test w tym tygodniu: \($0)." },
        editAnswers: "Zmień odpowiedzi",
        planIt: "Zaplanuj przerwę",
        offerLighter: "Dwa tygodnie z rzędu poniżej połowy planu: mniej dni, krótsze treningi albo samo utrzymanie formy może lepiej pasować do twojej przerwy. Odpowiedzi możesz zmienić w każdej chwili.",
        weekGoesOn: { "W zeszłym tygodniu zrobiłeś \($0) % planu. Nic się nie nadrabia: ten tydzień idzie zgodnie z planem." },
        reason: { slot in
            switch slot {
            case .intense: "Plan przerwy: krótki mocny trening utrzyma formę biegową."
            case .easy: "Plan przerwy: lekka praca tlenowa."
            case .strength: "Plan przerwy: jeden lub dwa treningi siłowe w tygodniu utrzymają siłę."
            case .speed: "Plan przerwy: sprinty i starty."
            case .upperCore: "Plan przerwy: górna część ciała i core."
            case .ball: "Plan przerwy: słabsza noga i technika."
            case .mobility: "Plan przerwy: lekki ruch i mobilność."
            }
        },
        noteFreeDay: "Wolny dzień w planie przerwy.",
        noteWeekDone: "Treningi tego rodzaju na ten tydzień są zrobione.",
        noteRecoveryWeek: "Tydzień regeneracji: trening tego rodzaju poczeka do przyszłego tygodnia.",
        reasonTeamPreseason: { "Drużyna znów trenuje: \($0) \(slavicPlural($0, one: "tydzień", few: "tygodnie", many: "tygodni")) okresu przygotowawczego do pierwszego meczu. Sprawdź w Ustawieniach zimowe godziny treningów drużyny." },
        basis: "Oparte na badaniach roztrenowania i minimalnej dawki: dwa krótkie mocne treningi i jeden siłowy w tygodniu utrzymały formę przez tygodnie (Spiering 2021; Joo 2018); jeden główny cel na blok (Silva 2016). Domyślne wartości aplikacji, nie przetestowany program.",
        startsOn: { "Zaczyna się \($0)" },
        endsBeforeMatch: { "Kończy się \($0), pięć tygodni przed pierwszym meczem." },
        weekRest: "Tydzień odpoczynku",
        weekAway: "Wyjazd",
        reasonDayDemanding: "W planie przerwy masz dziś wymagający trening.",
        reasonDayOther: "W planie przerwy masz dziś lżejszy trening.",
        reasonDayFree: "Dziś w planie przerwy nic nie ma: odpoczynek albo swobodny ruch.",
        reasonDayRestWeek: "Tydzień odpoczynku w planie przerwy: odpoczynek albo swobodny ruch."
    )
}
