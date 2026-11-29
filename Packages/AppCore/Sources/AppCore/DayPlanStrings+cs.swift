import Foundation

private func nights(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "noc", few: "noci", many: "nocí"))" }
private func nightsGenitive(_ n: Int) -> String { "\(n) \(n == 1 ? "noci" : "nocí")" }
private func sessions(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "jednotka", few: "jednotky", many: "jednotek"))" }

extension DayPlanStrings {
    static let cs = DayPlanStrings(
        clock: { hour, minute in "\(hour):\(minute < 10 ? "0" : "")\(minute)" },

        targetRange: { "Zátěž dnes \($0)–\($1)" },
        targetRest: { "Volno, nebo zátěž do \($0)" },
        targetHint: { "třeba \($0) min při námaze \($1)–\($2)" },
        targetRestHint: { "nebo do \($0) min velmi lehce (námaha 1–2)" },
        basisSameDay: { "Podle tvé obvyklé zátěže v takový den (\(sessions($0)))." },
        basisUsual: { "Podle tvé obvyklé tréninkové jednotky (\(sessions($0)) za 6 týdnů)." },
        basisTypical: "Orientační hodnoty, dokud neohodnotíš námahu aspoň u 3 jednotek.",
        targetLowered: "Víc ukazatelů je mimo tvůj obvyklý stav, proto jen spodní polovina.",
        outcomeOnTarget: { "Dnešní zátěž \($0): v cíli." },
        outcomeOver: { "Dnešní zátěž \($0): nad dnešním cílem." },
        outcomeUnder: { "Dnešní zátěž \($0): pod dnešním cílem." },
        outcomeNeedsEffort: "Ohodnoť námahu dnešní jednotky, ať ji porovnám s cílem.",

        bedtimeHeadline: { "V posteli do \($0)" },
        bedtimeDetail: { "\($0) spánku, než vstaneš v \($1)" },
        bedtimeMatch: { opponent, kickoff in
            "Zítra zápas" + (kickoff.map { " v \($0)" } ?? "") + " proti \(opponent): dnes o 30 minut dřív."
        },
        wakeForKickoff: "Vstávání je 3 hodiny před výkopem.",
        needGoodNights: { "Potřebu spánku počítám z \(nightsGenitive($0)), po kterých máš kvalitu spánku 4 nebo 5." },
        needAllNights: { "Potřebu spánku počítám z tvého obvyklého spánku (\(nights($0))). Hodnocení spánku v ranním dotazníku ji zpřesní." },
        needTypical: "8 hodin spánku, dokud hodinky nezaznamenají aspoň týden tvých nocí.",
        needFloor: "Nikdy méně než 7 hodin: podle konsenzu o spánku sportovců je méně nedostatečné.",
        wakeUsual: { "Vstávání podle tvých posledních \($0) podobných rán." },
        wakeTypical: "Vstávání v 7:00, dokud hodinky neznají tvá rána.",
        shortfall: { "Poslední 3 noci ti do tvé potřeby chybělo \($0): dřívější večer pomůže dohnat." },
        reminderTitle: "Brzy čas jít spát",
        reminderBody: { "V posteli do \($0), ať se vyspíš \($1)." },
        reminderMatchBody: { "Zítra zápas: v posteli do \($0)." },

        statusHeadline: { "Poslední 4 týdny: \($0)." },
        fragLoadRising: "zátěž roste",
        fragLoadSteady: "zátěž drží",
        fragLoadFalling: "zátěž klesá",
        fragFitnessLower: { "tep při \($0) km/h nižší" },
        fragFitnessHigher: { "tep při \($0) km/h vyšší" },
        fragFitnessSame: { "tep při \($0) km/h beze změny" },
        fragSessions: { "\($0) jednotky týdně" },
        fragLearning: "trend se ukáže po 8 týdnech jednotek",
        detailLoad: { "Zátěž za týden \($0), 4 týdny předtím \($1)." },
        detailLoadNoHistory: { "Zátěž za týden \($0)." },
        detailFitness: { "Tep při \($0) km/h: \($1) → \($2) tepů/min. Nižší tep při stejné rychlosti obvykle znamená lepší kondici." },
        statusNote: "Popis tvých posledních týdnů, ne varování ani předpověď.",

        habitTitleAlcohol: "Alkohol",
        habitTitleCaffeine: "Kofein po 14:00",
        habitTitleStress: "Stres mimo fotbal",
        condAlcohol: "po alkoholu",
        condNoAlcohol: "bez něj",
        condCaffeine: "po pozdním kofeinu",
        condNoCaffeine: "bez něj",
        condStressHigh: "ve stresových dnech",
        condStressLow: "v klidných dnech",
        metricSleep: "Spánek",
        metricSleepQuality: "Kvalita spánku",
        habitGroup: { "\($0) \($1) (\(nights($2)))" },
        habitLine: { "\($0): \($1), \($2)." },
        habitSame: "Zatím v tvých datech žádný jasný rozdíl.",
        habitNeedMore: { "Zatím málo nocí: aspoň 4 s a 4 bez (teď \($0) a \($1))." },
        habitNote: "Vzorce z tvých vlastních dat, ne důkaz příčiny. Odpovědi zůstávají v tvém iPhonu a ve tvých zálohách, nikam se neposílají.",
        ofFive: { "\($0) z 5" }
    )
}
