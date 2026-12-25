import Foundation

private func dny(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "den", few: "dny", many: "dní"))" }

extension WorkoutStrings {
    static let cs = WorkoutStrings(
        addTraining: "Přidat trénink",
        whatToDo: "Co chceš dělat?",
        whatToImprove: "Co chceš zlepšit?",
        bodyAreasTitle: "Síla a rovnováha podle partie",
        bodyAreasIntro: "Obecné programy síly a rovnováhy pro fotbalisty, pro všechny stejné. Vyber si, co tě baví.",
        fitsToday: "Dnes se hodí",
        anywayNote: "Je to jen doporučení: jít do toho můžeš i dnes.",
        startAnywayOnWatch: "Spustit i tak na hodinkách",
        notToday: "Dnes ne",
        insteadToday: "Místo toho můžeš",
        todaySection: "Dnes",
        warmUp: "Rozcvička",
        mainSet: "Hlavní část",
        coolDown: "Vyklusání",
        howItShouldFeel: "Jak se to má cítit",
        whyItWorks: "Proč to funguje",
        yourLevel: "Tvoje úroveň",
        safety: "Bezpečnost",
        youNeed: "Potřebuješ",
        coolDownNote: "Nepovinné. Vyklusání neurychlí zotavení a nesníží svalovou bolestivost.",
        safetyNote: "Když něco bolí, vynech trénink, který to místo zatěžuje. Ostrá bolest, otok nebo kulhání: zajdi k fyzioterapeutovi nebo lékaři.",
        painStopMessage: "Deník bolesti: dnes jen lehké zotavení. Pokud to nepřejde, zajdi za odborníkem.",
        recoveryOptional: "Nepovinné. Studie neukazují, že by lehký pohyb byl lepší než odpočinek.",
        swimmingNote: "Dobré na lehký pohyb a obecnou kondici, běžeckou kondici ale moc nebuduje.",

        matchIn: { "Zápas \($0), za \(dny($1))." },
        matchTodayHeadline: "Den zápasu: dnes nic navíc.",
        matchTomorrowHeadline: "Zítra zápas: nejvýš 15 minut mobility.",
        dayAfterMatchHeadline: "Den po zápase: jen zotavení, a to nepovinné.",
        dayAfterShortMatchHeadline: "Den po zápase: zotavení, nebo doplnění, protože jsi hrál málo.",
        noMatchHeadline: "V nejbližších dnech žádný zápas.",
        hardFitsToday: "Dnes se hodí lehké i těžké tréninky.",
        easyOnlyToday: { "Dnes jen lehké tréninky. \($0)" },
        activityOpen: "Lehké i těžké",
        activityEasyOnly: "Jen lehké",
        activityClosed: "Dnes ne",

        activity: { activity in
            switch activity {
            case .running: "Běh"
            case .gym: "Síla (posilovna nebo doma)"
            case .core: "Střed těla"
            case .swimming: "Plavání"
            case .cycling: "Kolo"
            case .mobility: "Mobilita"
            }
        },
        goal: { goal in
            switch goal {
            case .aerobicBase: "Aerobní základ"
            case .vo2max: "VO2max (tvůj motor)"
            case .topSpeed: "Maximální rychlost"
            case .acceleration: "Akcelerace"
            case .repeatedSprints: "Opakované sprinty"
            case .runRecovery: "Zotavení"
            case .legStrength: "Síla nohou"
            case .power: "Výbušnost a skoky"
            case .hamstrings: "Zadní strana stehna"
            case .groin: "Třísla (adduktory)"
            case .singleLeg: "Síla a rovnováha na jedné noze"
            case .homeLegs: "Bez posilovny (doma)"
            case .upperBody: "Horní část těla"
            case .trunkControl: "Kontrola trupu"
            case .swimRecovery: "Zotavení"
            case .swimFitness: "Obecná kondice"
            case .bikeRecovery: "Zotavení"
            case .bikeIntervals: "Intervaly bez nárazů"
            case .bikeShortHard: "Krátce a ostře"
            case .bikeTopUp: "Doplnění po krátkém zápase"
            case .mobility: "Mobilita"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .aerobicBase: "Kondice, aby ti vydržela celý zápas."
            case .vo2max: "Těžké intervaly, které zvednou tvůj aerobní strop."
            case .topSpeed: "Letmé sprinty; ve stejném týdnu k nim přidej sílu nohou nebo skoky."
            case .acceleration: "První kroky: sprinty do kopce plus síla nebo skoky. Samotné sprinty po rovině nestačí."
            case .repeatedSprints: "Sprintovat znovu a znovu po krátkých pauzách."
            case .runRecovery: "Lehký klus. Když chceš nohy ušetřit nárazů, poslouží i lehké kolo nebo plavání."
            case .legStrength: "Těžké dřepy a výpady; krátká verze udrží sílu během sezóny."
            case .power: "Skoky a odrazy, k tomu těžké nohy."
            case .hamstrings: "Severské zakopávání; rychlé sprinty jsou druhá polovina."
            case .groin: "Kodaňský cvik na adduktory."
            case .singleLeg: "Bulharské dřepy, mrtvý tah na jedné noze a výstupy na stupínek."
            case .homeLegs: "Síla nohou s vlastní vahou doma."
            case .upperBody: "Tlaky, přítahy a shyby."
            case .trunkControl: "Krátké cvičení středu těla. Důkazy pro výkon jsou slabé."
            case .swimRecovery: "Lehké plavání bez nárazů."
            case .swimFitness: "Plavecké intervaly: bez nárazů, do běhu se přenáší málo."
            case .bikeRecovery: "Lehké šlapání."
            case .bikeIntervals: "4 × 4 min na kole."
            case .bikeShortHard: "30sekundové sprinty na kole, když je málo času."
            case .bikeTopUp: "Když jsi v posledním zápase hrál méně než 45 minut."
            case .mobility: "Rozsah pohybu a pocit uvolnění."
            }
        },
        workout: czechWorkout,
        exercise: czechExercise,
        workoutClass: { cls in
            switch cls {
            case .recovery: "Zotavení"
            case .easy: "Lehké"
            case .lowLeg: "Šetří nohy"
            case .hardMetabolic: "Těžké: kondice"
            case .hardNeuromuscular: "Těžké: nohy a rychlost"
            case .topUp: "Střední doplnění"
            }
        },
        equipment: { item in
            switch item {
            case .gym: "Posilovna"
            case .bike: "Kolo nebo trenažér"
            case .pool: "Bazén"
            case .partnerOrAnchor: "Parťák, nebo něco, pod co zaklesneš paty"
            case .hillOrSled: "Kopec (5–10 %), nebo saně či guma"
            case .bench: "Lavička, gauč nebo parťák"
            case .group: "Parta na hru"
            }
        },
        evidence: { level in
            switch level {
            case .a: "Důkazy: silné (kontrolované studie nebo metaanalýzy)."
            case .b: "Důkazy: střední (srovnávací nebo observační studie)."
            case .c: "Důkazy: omezené (přehledy nebo praxe odborníků)."
            case .d: "Důkazy: vlastní volba aplikace (odvozeno)."
            }
        },
        population: { population in
            switch population {
            case .pro: "Studie u profesionálních hráčů."
            case .semiPro: "Studie u poloprofesionálních hráčů."
            case .youth: "Studie u mladých hráčů."
            case .nonFootball: "Studie mimo fotbal."
            }
        },
        restKind: { kind in
            switch kind {
            case .passive: "na místě"
            case .walk: "chůze"
            case .walkBack: "chůze zpět"
            case .easyJog: "lehký klus"
            case .easySpin: "lehké šlapání"
            }
        },
        source: { "Zdroj: \($0)" },
        duration: { "\($0) min" },
        perWeek: { "Nejvýš \($0)× týdně" },
        onWeekday: { ["v neděli", "v pondělí", "v úterý", "ve středu", "ve čtvrtek", "v pátek", "v sobotu"][(($0 - 1) % 7 + 7) % 7] },
        inDays: { "za \(dny($0))" },
        nextPossible: { "Nejbližší možnost: \($0)." },
        notSoon: "V příštích dvou týdnech ne.",

        unitMinutes: "min",
        perSide: "na každou stranu",
        perLeg: "na každou nohu",
        rest: { "Pauza \($0)" },
        betweenSets: { "Mezi sériemi: \($0)" },
        percentMaxHR: { "\($0) % max. tepu" },
        belowPercentMaxHR: { "pod \($0) % max. tepu" },
        bpm: { "\($0) tepů/min" },
        percentVIFT: { "\($0) % VIFT" },
        metersIn: { "\($0) m za \($1) s" },
        shuttleNote: "(člunek 40 m, včetně obrátek)",
        effort: { "námaha \($0)/10" },
        repsInReserve: { "\($0) opakování v záloze" },
        percentEffort: { "asi na \($0) % úsilí" },
        maxIntent: "naplno",
        talkTest: "pořád zvládneš mluvit v celých větách",
        lowering: { "spouštěj \($0) s" },
        hold: { "výdrž \($0) s" },
        cadence: { "\($0) ot./min" },
        fastNotSprint: "rychle, ale uvolněně, ne sprint",
        contactsTotal: { "Celkem asi \($0) odrazů." },

        noVIFT: "Zatím nemáš výsledek testu 30-15 IFT: řiď se námahou. Po testu ti aplikace spočítá vzdálenosti.",
        viftBasis: { "Vzdálenosti podle tvého VIFT \($0) (30-15 IFT)." },
        viftOld: { "Test 30-15 IFT z \($0) je starší než 12 týdnů: zopakuj test." },
        maxHREstimated: { "Tepová pásma z maximálního tepu \($0) tepů/min odhadnutého podle věku; může se lišit asi o 10 tepů." },
        maxHRMeasured: { "Tepová pásma z tvého maximálního tepu \($0) tepů/min." },
        maxHRFallback: { "Tepová pásma z předpokládaného maximálního tepu \($0) tepů/min: bez roku narození jsou jen hrubé vodítko." },
        bikeHeartRate: "Na kole bývá maximální tep nižší než při běhu: když se do pásma nedostaneš, řiď se námahou 8.",
        fitnessTestLink: "Test kondice 30-15 IFT",

        level: { "Úroveň \($0) z \($1)" },
        levelStart: "Poprvé: začni na úrovni 1.",
        levelAdvance: "Poslední dva tréninky šly dobře: o úroveň výš.",
        levelRepeat: "Opakuj tuto úroveň, dokud ti nesednou dva tréninky po sobě.",
        levelRestart: "Od minule uběhly dva týdny nebo víc: o úroveň níž.",
        levelRestartFirst: "Od minule uběhly dva týdny nebo víc: zpátky na úroveň 1.",
        levelTop: "Nejvyšší úroveň: dávku drž, tempo nebo zátěž můžou růst.",
        deloadWeek: "Lehčí týden (každý čtvrtý): asi o třetinu menší objem, stejná intenzita.",
        maintenance: "Udržování: 2 × 5 jednou týdně sílu udrží.",
        speedLite: "Dva dny před zápasem jen krátká verze: pár akcelerací po rovině s plným odpočinkem. Toto načasování je volba aplikace, studie ho netestovaly (odvozeno).",
        flyingLite: "Dva dny před zápasem jen krátká verze: 2 až 3 letmé sprinty, 20 m rozběh a pak 10 až 20 m naplno, s plnou pauzou. Někteří elitní trenéři dávají krátký sprint na maximum i tak blízko zápasu; aplikace ho nabízí jako volbu vedle akcelerací, ne jako ochranu. Toto načasování je volba aplikace, studie ho neověřily (odhad).",

        timingAfterTeam: "Po týmovém tréninku.",
        timingAfterTeamOrApart: "Po týmovém tréninku, nebo aspoň 3 hodiny od něj (lépe 6 hodin).",
        timingAfterTeamWithoutSprints: "Po týmovém tréninku, a jen pokud v něm nebyly sprinty.",
        noteConsiderBike: "Za posledních 24 hodin jsi posiloval nohy: verze na kole nohy šetří. Pro fotbalovou kondici je lepší běh, kolo je náhrada.",
        noteFirstSessions: "Nový cvik: první dva tréninky zůstávají na úrovni 1.",
        noteKeepUpWeek: "Tvůj plán tento týden nemá intervaly ani sprinty, protože chceš držet krok se soutěží. Tenhle trénink ale udělat můžeš.",
        minutesToday: { "Dnes \($0) min." },

        blockPainStop: "Deník bolesti: dnes jen lehké zotavení. Pokud to nepřejde, zajdi za odborníkem.",
        blockSore: { "\($0): označeno jako bolavé a tento trénink to místo zatěžuje, teď tedy ne." },
        blockMatchDay: "Den zápasu: nic navíc.",
        blockMatchTomorrow: "Zítra zápas: jen do 15 minut mobility.",
        blockCongested: "Dva zápasy během 4 dnů: mezi nimi jen lehká práce, která šetří nohy.",
        blockTeamAfterMatch: "Týmový trénink dva dny po zápase: dnes jen mobilita, rovnováha kotníku nebo záda a trup.",
        blockDayAfterMatch: "Den po zápase: jen zotavení.",
        blockBeforeMatch: { "Potřebuje \(dny($0)) před zápasem." },
        blockAfterMatch: { "Potřebuje \(dny($0)) po zápase." },
        blockNotReadyAfterMatch: "Tři dny po zápase jen s normální připraveností a nohama, které nebolí.",
        blockSpeedLite: "Dva dny před zápasem krátká rychlost jen se zelenou připraveností a 3 dny od posledního zápasu.",
        blockNotShortAppearance: "Jen po zápase, ve kterém jsi hrál méně než 45 minut.",
        blockTeamDay: "Ne v den týmového tréninku: ten to pokryje.",
        blockTeamCarries: { "Máš \($0) \(czechPlural($0, one: "týmový trénink", few: "týmové tréninky", many: "týmových tréninků")) týdně: těžké běhání nese tým." },
        blockJumpsAfterStrength: { "Silový trénink nohou už tento týden máš: při \($0) \(czechPlural($0, one: "týmovém tréninku", few: "týmových trénincích", many: "týmových trénincích")) týdně už skoky navíc ne." },
        blockReadinessRed: "Víc ukazatelů připravenosti je mimo: dnes jen zotavení.",
        blockReadinessOrange: "Jeden ukazatel připravenosti je mimo: dnes nic těžkého.",
        blockShortNight: "Krátká noc: dnes nic těžkého.",
        blockSoreLegs: "V dnešním check-inu bolavé nohy: dnes nic těžkého.",
        blockRestRecovery: "Je čas na volno: jen zotavení.",
        blockRestLight: "Nedávná zátěž je pořád znát: dnes ani zítra nic těžkého.",
        blockHardStreak: { "\($0) \(czechPlural($0, one: "těžký den", few: "těžké dny", many: "těžkých dní")) po sobě: další ne." },
        blockLoadHigh: "Tento týden máš zátěž výrazně nad obvyklou: žádný těžký trénink navíc.",
        blockOneHardPerDay: "Tři dny před zápasem stačí jeden těžký doplněk denně.",
        blockWeeklyLimit: { "Tento týden už máš \($0) \(czechPlural($0, one: "takový trénink", few: "takové tréninky", many: "takových tréninků")): zatím to stačí." },
        blockPreparationOnly: "Jen v plánu přípravy: tyto běhy naplno jsou tvrdé na zadní stranu stehna.",
        blockWeeklyLimitElevenPlus: { "Tento týden už máš Nordic \($0)× včetně Nordic z rozcvičky FIFA 11+: zatím to stačí." },
        blockNewExercise: "Nový cvik: první dva tréninky potřebují 4 dny před zápasem.",
        blockAlreadyDone: "Dnes už hotovo.",
        blockPlanComeback: "Tvůj plán tento týden nemá intervaly ani sprinty: vracíš se postupně.",
        blockPlanRestWeek: "Tvůj plán je tento týden odpočinkový: nic náročného.",

        done: "Hotovo",
        howDidItGo: "Jak to šlo?",
        minutesLabel: "Minuty",
        effortLabel: "Námaha (0–10)",
        targetEffort: { "Cílová námaha \($0)" },
        save: "Uložit",
        logged: "Zapsáno jako doplněk: počítá se do tvé zátěže a únavy."
    )
}

private let czechWorkout: @Sendable (WorkoutID) -> WorkoutText = { id in
    switch id {
    case .easyRun: WorkoutText(
        "Lehký běh", "Aerobní základ za malou cenu.",
        "Pohodlně: celou dobu zvládneš mluvit v celých větách. Když ne, zpomal.",
        "Lehký běh přidá aerobní objem s malou únavou. Pro nejvyšší kondici vyšly ve studii lépe intervaly 4 × 4 než běh na 70 % max. tepu, tenhle je tedy na základ a objem.")
    case .recoveryJog: WorkoutText(
        "Regenerační klus", "Lehký pohyb po zápase nebo těžkém dni.",
        "Velmi lehce, pomaleji, než je ti přirozené, po měkkém a rovném povrchu.",
        "Pro ty, kdo se chtějí hýbat místo odpočinku. Že by tě lehký pohyb druhý den osvěžil víc než odpočinek, studie neukázaly.")
    case .fourByFour: WorkoutText(
        "Intervaly 4 × 4 min", "VO2max a běžecká kapacita pro zápas.",
        "Tep stoupá první 1–2 minuty každého úseku, poslední 2 minuty je na 90–95 % max. tepu. Každý úsek končíš skoro na dně.",
        "U elitních juniorů zvedly 4 × 4 min na 90–95 % max. tepu dvakrát týdně VO2max asi o 6 ml/kg/min a naběhanou vzdálenost v zápase o 20 %. U středně trénovaných mužů porazily lehčí běh.")
    case .fifteenFifteen: WorkoutText(
        "Běhy 15/15", "Aerobní výkon a běh v režimu zapnout–vypnout jako v zápase.",
        "Tvrdě, ale pod kontrolou: rychle a uvolněně, ne sprint. Na konci série námaha 8–9. Tep se opožďuje, řiď se kužely.",
        "Běhy 15 s s 15s pauzou dvakrát týdně během sezóny zvedly aerobní rychlost o 8 % a zlepšily sprint na 40 m. Vzdálenosti podle výsledku 30-15 IFT vyrovnají námahu mezi hráči.")
    case .thirtyThirty: WorkoutText(
        "Člunkové běhy 30/30", "Aerobní výkon s obrátkami, blíž fotbalu.",
        "Vyrovnaně a tvrdě, námaha asi 8. Obrátky pod kontrolou: zatěžují třísla a zadní stranu stehna.",
        "Třicetisekundové běhy nejde udržet na plném VIFT, proto jsou asi na 90–93 %. Čísla jsou z doporučení odborníků s nízkou jistotou.")
    case .maxSpeed: WorkoutText(
        "Sprinty na maximální rychlost", "Maximální rychlost a rychlý běh pro zadní stranu stehna.",
        "Rychle, ale uvolněně: volný obličej a ramena, mezi běhy plný odpočinek. Skonči, když je běh pomalejší nebo se zadní strana stehna napne.",
        "Sprinterský trénink zlepšuje časy sprintu a v jedné studii sprinty prodloužily svalová vlákna zadní strany stehna víc než severské zakopávání. Dávka je volba aplikace (odvozeno).")
    case .acceleration: WorkoutText(
        "Akcelerace: sprinty do kopce", "Prvních 5–20 metrů.",
        "Krátce a výbušně, každé opakování naplno, mezi nimi plný odpočinek. Do kopce nebo proti lehkému odporu, který tě zpomalí jen trochu.",
        "U fotbalistů samotné sprinty po rovině prvních 20 m nezlepšily, sprinty s odporem, síla a skoky ano. Počet sprintů je volba aplikace (odvozeno).")
    case .repeatedSprints: WorkoutText(
        "Opakované sprinty", "Sprintovat znovu po krátkých pauzách.",
        "Každé opakování naplno, na konci série námaha 9. Když hodně zpomalíš, sérii ukonči.",
        "Programy krátkých sprintů s krátkými pauzami zlepšily schopnost opakovat sprinty i přerušovaný běh. V jiných týdnech přidej jednotlivé sprinty a intervaly.")
    case .sprintEndurance: WorkoutText(
        "Běhy naplno 20 s", "Rychlostní vytrvalost: opakované běhy naplno s dlouhou pauzou.",
        "Naplno, úsilí 10, s pauzou 2 minuty. Jen bez bolavosti zadní strany stehna. Přeruš trénink, když je běh pomalejší nebo se zadní strana stehna napíná.",
        "V malé studii se 13 mladými profesionály zlepšilo 6 až 8 běhů naplno po 20 s s pauzou 2 minuty opakované sprinty i přerušovaný běh víc než stejné běhy s pauzou 40 s. Druhá malá studie, s 30s běhy u univerzitních hráčů, zlepšila obojí také. Je to tvrdé pro zadní stranu stehna, proto jen v přípravě. Ve studiích se běhalo dvakrát až třikrát týdně; jednou týdně je volba aplikace (odhad).")
    case .sprintIntervals: WorkoutText(
        "30s intervaly do kopce", "Těžký aerobní i anaerobní trénink za málo času.",
        "Skoro naplno, námaha 9–10, mezi úseky dlouhá chůze. Zatěžuje zadní stranu stehna: verze na kole je šetrnější.",
        "Opakované 30s úseky naplno zvedly VO2max zhruba jako delší středně těžký trénink, za kratší čas. Počet opakování a pauzy jsou běžné hodnoty (odvozeno).")
    case .smallSidedGame: WorkoutText(
        "Hra v malém počtu", "Aerobní výkon s míčem a zábava.",
        "Úseky 4 minut ve vysokém tempu, námaha 7–8. Malé hřiště, ať se všichni pořád hýbou.",
        "Hry v malém počtu na 90–95 % max. tepu zlepšily kondici a běh v zápase stejně jako běžecké intervaly.")
    case .heavyLegs: WorkoutText(
        "Těžká síla nohou", "Maximální síla nohou pro sprint a skok.",
        "Těžce, ale čistě: každou sérii ukonči s 1–2 dobrými opakováními v záloze. Nahoru co nejrychleji, dolů pod kontrolou. První dva týdny nech 3 opakování v záloze.",
        "Těžké polodřepy dvakrát týdně po 8 týdnů zvedly maximální sílu o 52 % a zlepšily sprint na 10 m i výskok. Přidej 2,5–5 kg, když všechny série jdou se 2 opakováními v záloze.")
    case .minimalLegs: WorkoutText(
        "Krátká síla nohou (20 min)", "Udrž sílu během sezóny s malou únavou.",
        "Stejně těžká váha jako dřív, jen méně sérií. Nech 2 opakování v záloze.",
        "Jeden trénink týdně udržel sílu, sprint i výskok 12 týdnů, jeden za dva týdny ne. Při těžké váze může stačit jedna série na cvik.")
    case .plyometrics: WorkoutText(
        "Skoky a odrazy", "Výskok, krátký sprint a výbušnost.",
        "Každý skok naplno, dopady potichu. Skonči, když skoky viditelně klesnou. Na trávě nebo umělce a odpočatý.",
        "U dospělých fotbalistů zlepšil skokový trénink výskok a sprint na 20 m (studie nízké kvality). Ve fotbalových studiích fungovalo asi 80 skoků na trénink jednou až dvakrát týdně.")
    case .nordic: WorkoutText(
        "Severské zakopávání (Nordic)", "Síla zadní strany stehna.",
        "Klekni si, parťák drží kotníky, boky lehce pokrčené a pevné. Spouštěj se co nejpomaleji, chyť se rukama a odraz se zpět. Svalová bolest v dalších dnech je ze začátku normální.",
        "Může snížit riziko zranění zadní strany stehna: ve studii s amatéry jich týmy, které cvik dělaly, měly méně, celkově jsou ale důkazy smíšené. Malý objem buduje sílu zhruba stejně jako velký.")
    case .copenhagen: WorkoutText(
        "Kodaňský cvik na adduktory", "Síla na vnitřní straně stehna (třísla).",
        "Spouštěj pomalu, asi 3 sekundy. Přestaň dřív, než to začne bolet. Na další úroveň přejdi, až 2 × 10 na stranu zvládneš pod kontrolou.",
        "Méně potíží s třísly ve studii u poloprofesionálů: hráči týmů, které cvik dělaly, je hlásili méně často (13,5 % proti 21,3 %). Pro tebe to není záruka.")
    case .singleLeg: WorkoutText(
        "Síla na jedné noze", "Síla a rovnováha na jedné noze; náhrada dřepů.",
        "Každou sérii ukonči 1–2 opakování před selháním. Koleno drž nad špičkou.",
        "Bulharské dřepy přinesly stejný nárůst síly, sprintu i změny směru jako dřepy s činkou na zádech.")
    case .homeLegs: WorkoutText(
        "Síla nohou doma", "Trénink nohou bez vybavení.",
        "Každou sérii ukonči 1–3 opakování před selháním, spouštěj pomalu. Těžší verze: víc opakování, pomaleji, pak batoh.",
        "Ve studiích zranění měly silové programy největší efekt ze všech druhů cvičení a s FIFA 11+, postaveným z podobných cviků, šlo v rekreačním fotbale ruku v ruce méně zranění. Přesně tenhle okruh testovaný není.")
    case .upperBody: WorkoutText(
        "Horní část těla a trup", "Obecná síla, krytí míče a souboje.",
        "Nech 1–3 opakování v záloze. Nohy to skoro nestojí.",
        "Dospělí mají posilovat aspoň dvakrát týdně (WHO). Že by samotná horní část těla zlepšila fotbalový výkon, prokázané není.")
    case .coreCircuit: WorkoutText(
        "Fotbalový okruh na střed těla", "Kontrola trupu a boků.",
        "Spíš dobrá technika než dlouhé výdrže, námaha 4–5. Cvik, který nesedí, vynech.",
        "Upřímně: v přehledech přináší posilování středu těla jen malé zlepšení výkonu a fotbalové studie mají nízkou kvalitu. Je to levný doplněk s malým rizikem; planky jsou součástí FIFA 11+.")
    case .loadedTrunk: WorkoutText(
        "Trup se zátěží", "Síla trupu pod zátěží.",
        "Tak těžce, aby to dalo práci, nikdy ne na úkor techniky; námaha 6–7.",
        "Fotbal chce po trupu sílu pod zátěží, kterou lehké cviky na střed těla netrénují. U mladých elitních hráčů posilování středu těla mírně zlepšilo sílu trupu a krátké sprinty (bez srovnávací skupiny).")
    case .easySwim: WorkoutText(
        "Lehké plavání", "Lehký pohyb bez nárazů.",
        "Uvolněný dech, námaha 2–3, jakýkoli styl.",
        "Kvůli pohodlí a malému zatížení. Plavání jako zotavení pro fotbal žádná studie netestovala.")
    case .easySpin: WorkoutText(
        "Lehké kolo", "Lehký pohyb bez nárazů.",
        "Lehký odpor, rychlé šlapání, námaha 2–3.",
        "Kolo na rozdíl od běhu nesnížilo nárůst síly při současném posilování. Že by tě lehký pohyb osvěžil víc, prokázané není.")
    case .bikeFourByFour: WorkoutText(
        "Kolo 4 × 4 min", "VO2max bez nárazů běhu.",
        "Poslední 2 minuty každého úseku na 90–95 % max. tepu, nebo nejvyšší výkon, který udržíš 4 minuty.",
        "Podnět 4 × 4 zvedá VO2max a kolo se se silou pere míň než běh. Kondice z kola se do běhu přenáší jen zčásti.")
    case .bikeSprints: WorkoutText(
        "Sprinty na kole", "Těžký trénink za málo času.",
        "30 s naplno, pak 4 minuty velmi lehce. Poprvé začni 3 sprinty.",
        "Opakované 30s úseky naplno zvedly VO2max zhruba jako delší středně těžký trénink, za kratší čas.")
    case .topUp: WorkoutText(
        "Doplnění po krátkém zápase", "Dober část zápasové zátěže, která ti chyběla.",
        "Těžké minuty na námahu 7, mezi nimi lehké: celkově středně těžké, ne vyčerpávající.",
        "Profesionální týmy dávají náhradníkům den po zápase trénink navíc. Protokol je volba aplikace (odvozeno).")
    case .swimIntervals: WorkoutText(
        "Plavecké intervaly", "Obecná kondice bez nárazů.",
        "50 m tvrdě na námahu 7–8, pak 30 s pauza.",
        "Ve studii zvedly plavecké intervaly plaveckou kondici, ale ne běžeckou. Obecnou kondici udrží, běžecké intervaly ale nenahradí.")
    case .mobility: WorkoutText(
        "Mobilita", "Rozsah pohybu a pocit uvolnění.",
        "Lehce a příjemně, námaha 1–2. Den před zápasem krátce a dynamicky, bez dlouhých výdrží.",
        "Pro pohodlí a rutinu. Strečink ve studiích zranění nesnížil, aplikace to proto netvrdí.")
    case .ankleBalance: WorkoutText(
        "Rovnováha kotníku", "Rovnováha a kontrola kotníku.",
        "Stůj zpříma na jedné noze s lehce pokrčeným kolenem. Na těžší verzi přejdi, až budeš stát pevně.",
        "Ve studii s hráči, kteří si už dřív vyvrtli kotník, si ho ti s 8týdenním domácím programem rovnováhy vyvrtli znovu méně často (22 % proti 33 %). Pro tebe to není záruka.")
    case .calfStrength: WorkoutText(
        "Síla lýtek a Achillovky", "Síla lýtek a Achillovy šlachy.",
        "Pomalu a v plném rozsahu. Batoh přidej, až budou 3 × 15 lehké.",
        "Cviky a dávky pocházejí z publikovaných programů zatěžování lýtek. Pro hráče bez potíží jsou to obecná silová cvičení; na méně zranění je žádná studie netestovala.")
    case .kneeStrength: WorkoutText(
        "Síla kolem kolena", "Síla nohou kolem kolena.",
        "Pomalu, 3 s dolů a 3 s nahoru, koleno nad špičkou. Batoh přidej, až budou 3 × 10 lehké.",
        "Obecná síla nohou pro fotbalisty. S FIFA 11+, který má podobné cviky, šlo v rekreačním fotbale ruku v ruce méně zranění; tahle domácí verze testovaná není.")
    case .backTrunk: WorkoutText(
        "Záda a trup", "Síla a pohyblivost trupu a boků.",
        "Pomalu a pod kontrolou, námaha 2–4. Výdrže a opakování přidávej asi o 20 % každé 2 týdny.",
        "Přehledy cvičení pro záda nenašly žádný druh jasně lepší než jiný, proto je tahle sestava krátká a jednoduchá.")
    case .homeRoutine: WorkoutText(
        "Síla doma",
        "Celková síla a rovnováha pro partie, které si vybereš.",
        "Každou sérii skonči tak, abys zvládl ještě 2–3 opakování, úsilí 3–5.",
        "Studie u zdravých dospělých ukázaly, že cvičení s gumou i doma buduje sílu. Tahle konkrétní kombinace ověřená není.")
    case .ownRun: WorkoutText(
        "Vlastní běh", "Běh, který si nastavíš.",
        "Tak, jak máš v plánu.",
        "Tvoje volba: počítá se jako každý běh a aplikace ho nezakazuje.")
    }
}

private let czechExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Lehký klus nebo kolo"
    case .dynamicDrills: "Dynamická cvičení: skipy, výpady s rotací, švihy nohou, liftink"
    case .progressiveRuns: "Stupňované běhy asi na 60, 75 a 90 % úsilí"
    case .buildUps: "Rozběhy"
    case .warmUpSets: "Zahřívací série s lehčí váhou"
    case .submaxJumps: "Lehké zkušební skoky"
    case .armShoulderWarmUp: "Rozcvičení paží a ramen"
    case .easyCoolDown: "Lehký klus, chůze nebo kolo"
    case .walk: "Chůze"
    case .easySpin: "Lehké šlapání"
    case .easySwim: "Lehké plavání, střídej styly"
    case .waterWalking: "Chůze ve vodě nebo mobilita"
    case .easyRun: "Lehký souvislý běh"
    case .recoveryJog: "Velmi lehký klus"
    case .hardRun: "Tvrdý běh (do kopce nebo po rovině)"
    case .run15: "Série 15s běhů s 15s pauzami"
    case .shuttle30: "Série 30s člunkových běhů (40 m) s 30s pauzami"
    case .flyingSprint: "Sprint: 20 m rozběh, pak naplno"
    case .hillSprint: "Sprint do kopce nebo s odporem"
    case .freeSprint: "Sprint z různých startů (ze stoje, bokem, z klusu)"
    case .flatAcceleration: "Akcelerace po rovině"
    case .repeatedSprint: "Sprint naplno, start každých 20–25 s"
    case .uphillRun: "Běh do kopce skoro naplno"
    case .allOutRun: "Běh naplno, 20 s"
    case .smallSidedGame: "Hra v malém počtu, 3 na 3 až 5 na 5"
    case .strides: "Stupňované rovinky"
    case .squat: "Polodřep nebo dřep s činkou, nebo mrtvý tah s trap-bar činkou"
    case .splitSquatRearFoot: "Bulharský dřep (zadní noha na lavičce)"
    case .nordic: "Severské zakopávání (Nordic)"
    case .standingCalfRaise: "Výpony ve stoje"
    case .splitSquat: "Dřep ve výpadu"
    case .countermovementJump: "Výskok s protipohybem"
    case .broadJump: "Skok z místa do dálky"
    case .lateralBound: "Odraz do strany"
    case .pogoHops: "Pérovací poskoky"
    case .singleLegHop: "Skok vpřed na jedné noze"
    case .sideLyingAdduction: "Přitahování nohy vleže na boku (zvedej spodní nohu)"
    case .copenhagenShort: "Kodaňský boční plank, koleno na lavičce"
    case .copenhagenLong: "Kodaňský boční plank, kotník na lavičce"
    case .singleLegDeadlift: "Rumunský mrtvý tah na jedné noze"
    case .stepUp: "Výstup na stupínek"
    case .singleLegCalfRaise: "Výpony na jedné noze"
    case .singleLegBridge: "Most na jedné noze"
    case .squatJump: "Výskok z dřepu"
    case .benchPress: "Bench press nebo kliky"
    case .row: "Přítahy (jednoručka, kladka nebo pod hrazdou)"
    case .chinUp: "Shyby nebo stahování kladky"
    case .overheadPress: "Tlaky nad hlavu"
    case .coreCircuit: "Fotbalový okruh na střed těla"
    case .frontPlank: "Plank na předloktích"
    case .sidePlank: "Boční plank"
    case .birdDog: "Bird-dog (opačná ruka a noha v kleku)"
    case .deadBug: "Dead bug (vleže na zádech, opačná ruka a noha)"
    case .singleLegBalance: "Stoj na jedné noze"
    case .pallofPress: "Pallof press"
    case .suitcaseCarry: "Nošení zátěže v jedné ruce (těžké)"
    case .rollout: "Rollout s kolečkem nebo míčem"
    case .rotationalThrow: "Rotační hod (kladka nebo medicinbal)"
    case .hardSwim: "Tvrdé plavání"
    case .hardBike: "Tvrdý úsek na kole"
    case .bikeSprint: "Sprint na kole naplno"
    case .hardMinute: "Tvrdá minuta (kolo nebo běh)"
    case .hipStretches: "Protažení flexorů kyčle a adduktorů"
    case .thoracicRotation: "Rotace hrudní páteře"
    case .ankleMobility: "Mobilita kotníků"
    case .gluteBridge: "Most (zvedání pánve)"
    case .legSwings: "Švihy nohou"
    case .oneLegStance: "Stoj na jedné noze, koleno lehce pokrčené"
    case .oneLegStanceEyesClosed: "Stoj na jedné noze se zavřenýma očima"
    case .oneLegStanceCushion: "Stoj na jedné noze na polštáři nebo balanční podložce"
    case .calfRaise: "Výpony na obou nohou"
    case .smallHops: "Malé poskoky na jedné noze na místě"
    case .stepCalfRaise: "Výpony na jedné noze na hraně schodu"
    case .slowLowering: "Nahoru na obou, pomalu dolů na jedné"
    case .seatedCalfRaise: "Výpony vsedě, batoh na kolenou"
    case .reboundCalfRaise: "Rychlé pérovací výpony"
    case .wallSit: "Sed u zdi, kolena asi v 60°"
    case .stepDown: "Sestup z nízkého schodu"
    case .catCamel: "Kočičí hřbet"
    case .backSquat: "Dřep s činkou na zádech"
    case .gobletSquat: "Goblet dřep (jednoručka u hrudi)"
    case .legPress: "Legpress"
    case .isoSquatPins: "Izometrický dřep proti zarážkám"
    case .legExtension: "Předkopávání na stroji"
    case .boxJump: "Výskok na bednu"
    case .trapBarJump: "Výskok s trap bar činkou"
    case .trapBarDeadlift: "Mrtvý tah s trap bar činkou"
    case .romanianDeadlift: "Rumunský mrtvý tah"
    case .hipThrust: "Hip thrust (zvedání pánve, záda na lavičce)"
    case .kettlebellSwing: "Švih s kettlebellem"
    case .isoMidThighPull: "Izometrický tah ve výši stehen"
    case .reverseLunge: "Výpad vzad"
    case .forwardLunge: "Výpad vpřed"
    case .splitSquatHold: "Výdrž ve výpadu"
    case .splitSquatJump: "Přeskoky ve výpadu"
    case .lyingLegCurl: "Zakopávání vleže na stroji"
    case .copenhagenHold: "Kodaňská výdrž"
    case .calfRaiseHold: "Výdrž ve výponu"
    case .hollowHold: "Výdrž v lodičce"
    case .pallofHold: "Pallofova výdrž"
    case .cableWoodchop: "Dřevorubec na kladce"
    case .medBallSlam: "Slam medicinbalem o zem"
    case .barbellBenchPress: "Bench press (tlak na lavici s velkou činkou)"
    case .dumbbellBenchPress: "Tlak s jednoručkami na lavici"
    case .inclineDumbbellPress: "Tlak s jednoručkami na šikmé lavici"
    case .pushUp: "Klik"
    case .plyoPushUp: "Švihový klik"
    case .medBallChestPass: "Hod medicinbalem od prsou"
    case .pushUpHold: "Výdrž v kliku"
    case .chestFly: "Rozpažování (jednoručky nebo kladka)"
    case .dips: "Kliky na bradlech"
    case .pullUp: "Shyb nadhmatem nebo podhmatem"
    case .latPulldown: "Stahování kladky k hrudi"
    case .chinUpHold: "Výdrž ve shybu"
    case .barbellRow: "Přítah velké činky v předklonu"
    case .dumbbellRow: "Přítah jednoručky v předklonu"
    case .seatedCableRow: "Přítah kladky vsedě"
    case .invertedRow: "Přítahy pod hrazdou (vis ležmo)"
    case .dumbbellShoulderPress: "Tlak jednoruček nad hlavu"
    case .pushPress: "Tlak nad hlavu s dopomocí nohou"
    case .lateralRaise: "Upažování s jednoručkami"
    case .facePull: "Přitahování lana k obličeji (face pull)"
    case .bandPullApart: "Roztahování gumy před hrudníkem"
    case .underhandChinUp: "Shyby podhmatem"
    case .closeGripPushUp: "Kliky s úzkým postavením rukou"
    case .bicepsCurl: "Bicepsový zdvih s jednoručkami"
    case .hammerCurl: "Kladivový zdvih (hammer curl)"
    case .tricepsPushdown: "Stahování kladky na triceps (kladka nebo guma)"
    case .overheadTricepsExtension: "Tricepsové tlaky za hlavou s jednoručkou"
    case .ankleEversionPress: "Tlak chodidlem ven bez pohybu"
    case .ankleEversionBand: "Otáčení chodidla ven s gumou"
    case .adductorSqueeze: "Stisk koleny vleže na zádech"
    case .bandAdduction: "Přitahování nohy ve stoji s gumou"
    case .sideLyingAbduction: "Unožování horní nohy vleže na boku"
    case .bandSideWalk: "Úkroky do strany s gumou"
    case .bridgeWalkout: "Odkračování patami v mostu"
    case .slidingLegCurl: "Zakopávání se skluzem na ručníku"
    case .bandLegCurl: "Zakopávání vleže na břiše s gumou"
    }
}
