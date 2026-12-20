import Foundation

private func days(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "den", few: "dny", many: "dní"))" }
private func matches(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "zápas", few: "zápasy", many: "zápasů"))" }
private func mornings(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "ráno", few: "rána", many: "ran"))" }
private func cap(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
private func afterMatch(_ offset: Int) -> String { offset == 1 ? "den po zápase" : "druhý den po zápase" }

extension ReadinessStrings {
    static let cs = ReadinessStrings(
        checkInLearningSpan: { "Dnes \($0)/25. Učím se tvůj normál: dotazníky zatím pokrývají \($1) dní, potřebuji \($2)." },
        checkInExpectedAfterMatch: { "Dnes \($0)/25. \(cap(afterMatch($3))) máš obvykle \($1)–\($2): podle očekávání." },
        checkInBelowPostMatch: { "Dnes \($0)/25, níž než tvůj obvyklý \(afterMatch($3)) (\($1)–\($2))." },
        checkInLowestItem: { "Nejnižší: \($0) \($1)/5." },
        checkInFocal: { "\(cap($0)) \($1)/5, obvykle \($2)." },
        playedDaysAgo: { $0 == 1 ? "Včera byl zápas." : "Předevčírem byl zápas." },

        sleepShortNight: { last, usual in
            "Poslední noc \(last)" + (usual.map { " (obvykle \($0))" } ?? "")
                + ". Spánek 6 hodin a méně snižuje výkon v průměru o několik procent, nejvíc odpoledne a večer."
        },
        sleepDebt: { "Poslední noc \($0). Za poslední 3 noci ti do potřeby zhruba \($2) chybělo \($1)." },
        sleepExpectedAfterEveningMatch: { "Poslední noc \($0): po večerních zápasech spíš obvykle \($1)–\($2), takže podle očekávání." },
        sleepDebtAfterEveningMatch: { "Za poslední 3 noci ti do potřeby zhruba \($1) i tak chybělo \($0)." },

        restingAcute: { "\($0) tepů/min, nad tvým normálem \($2)–\($3) ve \($1) z posledních 3 dnů." },
        restingAcuteCause: "Takový vzestup přichází častěji s nemocí, alkoholem, špatným spánkem, horkem nebo stresem než s tréninkem.",
        restingSustained: { "Průměr za 7 dní \($0) tepů/min, nad tvým normálem \($1)–\($2)." },
        restingNormal: { "Průměr za 7 dní \($0) tepů/min, normál \($1)–\($2)." },
        restingFromStrap: "Z ranního měření hrudním pásem.",

        hrvLearningSpan: { "Učím se tvou obvyklou HRV: měření zatím pokrývají \($0) dní, potřebuji \($1)." },
        hrvNotEnoughThisWeek: { n, needed, last in
            "Tento týden málo měření (\(n) ze \(needed))" + (last.map { "; poslední \($0) ms" } ?? "") + "."
        },
        hrvLow: { "Průměr za 7 dní \($0) ms, pod tvým normálem \($1)–\($2) ms." },
        hrvAlsoSharpDrop: "Dnes i včera výrazně níž.",
        hrvSharpDrop: { "Dnes \($0) ms a včera \($1) ms, obojí výrazně pod tvým normálem \($2)–\($3) ms." },
        hrvHigh: { "Průměr za 7 dní \($0) ms, nad tvým normálem \($1)–\($2) ms. Nepočítá se jako odchylka." },
        hrvNormal: { "Průměr za 7 dní \($0) ms, normál \($1)–\($2) ms." },
        hrvFewThisWeek: { "Tento týden \($0) měření; spolehlivé od \($1)." },

        illRest: "Není ti dobře: odpočívej a zítra se podívej znovu. Dnešek se do tvého normálu nepočítá.",
        reasonIll: "Podle dotazníku ti není dobře: dnes odpočívej a zítra se podívej znovu.",
        signNames: [.wellness: "dotazník", .sleep: "spánek", .restingHR: "klidový tep", .hrv: "HRV"],
        causes: [
            "alcohol": "včera 3 a více drinků",
            "eveningMatch": "včerejší večerní zápas",
            "match": "včerejší zápas",
            "shortNight": "krátká noc",
        ],
        sharedCause: { signs, cause in cap("\(signs) jsou mimo normál, nejspíš ze stejného důvodu: \(cause).") },
        joinAnd: { names in
            names.count <= 1 ? names.first ?? "" : names.dropLast().joined(separator: ", ") + " a " + (names.last ?? "")
        },
        offForDays: { "\(cap($0)) mimo normál \(days($1)) po sobě." },
        provisional: "Předběžné: vyplň ranní dotazník, nejcitlivější ukazatel.",
        basedOn: { "Ukazatelů s výsledkem: \($0) ze \($1)." },

        needGoodRange: { "Tvoje dobré noci: \($0)–\($1)." },
        planBanking: { "Zápas za dva dny: dnes i zítra o \($0) minut dřív do postele, uložíš si trochu spánku navíc." },
        planEveningMatchTonight: "Dnes večerní zápas: pozdější usínání po něm je normální, zítřejší plán ho dožene.",
        planAfterEveningMatch: { "Po včerejším večerním zápase: dnes o \($0) minut dřív, a když to den dovolí, pomůže 20–45minutový šlofík brzy odpoledne." },
        planWeekDebt: { "Za posledních 7 nocí ti do potřeby chybělo \($0). Studie naznačují, že 1 hodinu doženeš zhruba čtyřmi dny o něco delších nocí." },
        planEarlyKickoff: "Raději dřív do postele než kratší konec noci: brzké vstávání ubírá výkon víc než pozdní usínání.",

        recoveryNeed: { "potřeba \($0)" },
        recoveryExpectedDays: { "\($0)× podle očekávání po zápase" },

        lateMeasurement: { "Měřeno \($0) minut po probuzení. Měření hned po probuzení vleže drží tvůj trend srovnatelný." },

        patternClear: "V tvých datech jasné.",
        patternHint: "Náznak, zatím ne jasný.",
        habitualShortSleep: { "Tvůj průměr za posledních \($1) nocí je \($0). Konsenzus o spánku sportovců považuje méně než 7 hodin jako zvyk za málo; problém není jedna krátká noc, ale zvyk." },
        hrvAfterMatch: { percent, back, n in
            "Den po zápase máš HRV o \(percent) % pod normálem"
                + (back <= 4 ? ", zpět v normálu \(back). den" : " a ještě 4. den níž") + " (\(matches(n)))."
        },
        restingAfterMatch: { bpm, back, n in
            "Den po zápase máš klidový tep o \(bpm) tepů/min nad normálem"
                + (back <= 4 ? ", zpět v normálu \(back). den" : " a ještě 4. den výš") + " (\(matches(n)))."
        },
        loadNextMorning: { "Po nejtěžší třetině dnů máš ranní dotazník o \($0) bodu níž než po nejlehčí třetině (\($1) a \($2) dnů)." },

        caffeineTitle: "Pozdní kofein",
        condOneOrTwo: "po 1–2 drincích",
        condThreeOrMore: "po 3 a více drincích",
        metricCheckInWithoutStress: "Dotazník bez otázky na stres",
        habitHRV: { cond, percent, with, without in
            "HRV druhý den ráno \(cond): o \(abs(percent)) % \(percent >= 0 ? "nižší" : "vyšší") než bez něj (\(mornings(with)) a \(mornings(without)))."
        },
        habitHeartRate: { cond, bpm, with, without in
            "Tep druhý den ráno \(cond): o \(abs(bpm)) tepů/min \(bpm >= 0 ? "vyšší" : "nižší") než bez něj (\(mornings(with)) a \(mornings(without)))."
        },
        habitGroupMornings: { "\($0) \($1) (\(mornings($2)))" },
        habitWeekendOnly: "Většina těchto rán připadla na víkend, proto je porovnávám jen s víkendovými rány.",
        habitContextAlcohol: "Ve velkých studiích po větším množství alkoholu klesala noční HRV a rostl tep, i při malých dávkách.",
        habitNeedMore: { "Zatím málo rán: aspoň \($2) s a \($2) bez (teď \($0) a \($1))." },
        habitExcluded: "Dny nemoci jsou z obou skupin vynechané. Rána po zápase také; mezi sebou se porovnávají, jen když většina večerů s alkoholem následuje po zápase a takových rán s alkoholem i bez něj je dost.",
        condAlcoholAfterMatch: "po zápase s alkoholem",
        condNoAlcoholAfterMatch: "po zápase bez něj",
        habitAfterMatchOnly: "Většina večerů s alkoholem následovala po zápase, proto porovnávám jen rána po zápase mezi sebou.",
        habitNeedMoreAfterMatch: { "Zatím málo rán po zápase: aspoň \($2) s alkoholem a \($2) bez něj (teď \($0) a \($1))." },
        habitAlcoholSleepWeak: "Délka spánku alkohol ukazuje špatně: přehled 27 studií u zdravých dospělých našel jeho vliv na délku spánku nejistý, takže žádný jasný rozdíl tu neznamená žádný vliv.",
        eveningMatchExpected: "Po večerním zápase bývá noc kratší, tep vyšší a HRV nižší. To je očekávané.",
        eveningMatchWithAlcohol: "Včera byl večerní zápas a na včerejšek máš zapsaný alkohol. Po večerním zápase bývá noc kratší, tep vyšší a HRV nižší; po alkoholu bývá tep vyšší a HRV nižší. Z čísel poslední noci nepoznáš, které z obojího to bylo.",
        hrvExpectedAfterEveningMatch: "Po večerním zápase je to očekávané a spolu s tepem se nepočítá jako druhý signál mimo normu.",

        recoveryCheckInAbove: "Poslední hodnota nad tvým obvyklým rozmezím",
        recoveryCheckInFocal: "Poslední hodnota: jedna odpověď výrazně pod obvyklou",
        recoverySleepDebt: "Za poslední 3 noci pod tvou potřebou spánku",
        recoverySleepExpected: "Poslední noc podle očekávání po večerním zápase",
        recoverySleepLonger: "Poslední noc delší než obvykle",
        recoveryRestingAcute: { "Nad tvým obvyklým rozmezím ve \($0) z posledních 3 dnů" },
        recoveryRestingBelow: "Průměr za 7 dní pod tvým obvyklým rozmezím (nepočítá se jako odchylka)",
        recoveryHRVSharpDrop: "Dnes i včera výrazně pod tvým normálem",
        recoveryHRVAbove: "Průměr za 7 dní nad tvým obvyklým rozmezím (nepočítá se jako odchylka)",

        recoveryDayInside: "V tvém obvyklém rozmezí",
        recoveryDayAbove: "Nad tvým obvyklým rozmezím",
        recoveryDayBelow: "Pod tvým obvyklým rozmezím",
        recoveryDayBelowNotOff: "Pod tvým obvyklým rozmezím (nepočítá se jako odchylka)",
        recoveryDayFocal: "Jedna odpověď výrazně pod obvyklou",
        recoveryDayBelowPostMatch: "Níž, než po zápase obvykle míváš",
        recoveryDayExpectedAfterMatch: "Níž, jak po zápase obvykle míváš",
        recoveryDayShortNight: { "Krátká noc: \($0) nebo méně" },
        recoveryDaySleepBelowUsual: { "Pod \($0) a o víc než \($1) méně než obvykle" },
        recoveryDaySleepExpected: "Podle očekávání po večerním zápase",
        recoveryDaySleepLonger: "Delší než obvykle",
        recoveryDayHRVSharpDrop: "To ráno i ráno předtím výrazně pod tvým normálem",
        recoveryDayLearning: "Teprve se učím tvůj normál",
        recoveryDayNotJudged: "Nehodnoceno: za posledních 7 dní málo hodnot"
    )
}
