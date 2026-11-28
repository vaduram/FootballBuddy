import Foundation

extension FitnessStrings {
    static let cs = FitnessStrings(
        title: "Kondiční test",
        submaxName: "Submaximální běh",
        submaxSubtitle: "3 × 3 min při 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Maximální člunkový test s pípáním",

        submaxSteps: [
            "Nejdřív se 10 minut rozcvič.",
            "Běž po rovné, otevřené trase: dráha nebo kolečka kolem hřiště.",
            "Hodinky ťuknutím řeknou, kdy zrychlit nebo zpomalit.",
            "V minutových pauzách a minutu na konci stůj.",
        ],
        iftSteps: [
            "Vyznač tři čáry: 0, 20 a 40 m.",
            "Běž tak, aby tě každé pípnutí zastihlo na další čáře; na koncích se otoč.",
            "Po 30 s dojdi k nejbližší čáře a počkej na pípnutí ke startu.",
            "Když třikrát po sobě čáru nestihneš, skonči a zadej poslední dokončený stupeň.",
        ],
        iftSafety: "Test je maximální. Dělej ho jen ve zdraví, po odpočinku a rozcvičení.",
        start: "Začít",
        stop: "Ukončit test",
        done: "Hotovo",

        stageOf: { "Úsek \($0) z \($1)" },
        target: { "Cíl \($0)" },
        paceSlow: "Rychleji",
        paceFast: "Pomaleji",
        paceOK: "Tempo sedí",
        paceNoGPS: "Čekám na GPS",
        measuring: "Měřím tep",
        restStill: "Pauza – stůj",
        next: { "Další: \($0)" },
        recoveryStill: "Stůj – měřím zotavení",

        iftStage: { "Stupeň \($0) · \($1)" },
        iftRun: "Běž",
        iftWalk: "Dojdi k čáře",
        iftEnterStage: "Poslední dokončený stupeň",

        heartRateAt: { "Tep při \($0)" },
        offPace: { "Běženo \($0) – mimo tempo, nepočítá se" },
        noHeartRate: "Bez tepu",
        recoveryDrop: { "Tep klesl o \($0) tepů/min za minutu po doběhu" },
        partial: "Neproběhly všechny úseky; počítají se jen dokončené.",
        vift: { "VIFT \($0)" },
        viftNote: "VIFT je rychlost posledního dokončeného stupně. Trenéři podle ní nastavují rychlosti intervalových běhů.",
        sentToPhone: "Uloženo. Do iPhonu se pošle, až bude poblíž.",

        trendLine: { speed, before, after, period in "Tep při \(speed): \(before) → \(after) tepů/min za \(period)." },
        trendFitter: "Při stejné rychlosti nižší: jsi v lepší kondici.",
        trendWithin: "V rámci běžného kolísání mezi dny (±3,5 %).",
        trendLessFit: "Při stejné rychlosti vyšší: může za to únava, nemoc, teplo nebo méně tréninku.",
        trendConditions: "Podmínky se lišily (teplota nebo denní doba), změnu ber s rezervou.",
        trendNeedsMore: "Zopakuj test za 2–4 týdny a uvidíš trend.",
        period: {
            $0 < 14
                ? "\($0) " + czechPlural($0, one: "den", few: "dny", many: "dní")
                : "\($0 / 7) " + czechPlural($0 / 7, one: "týden", few: "týdny", many: "týdnů")
        },

        morning: "Ráno",
        afternoon: "Odpoledne",
        evening: "Večer",
        temperature: "Teplota",
        notNoted: "Nezadáno",
        conditionsHint: "Porovnávej srovnatelné: stejná denní doba, podobná teplota, po odpočinku a ne hned po zápase.",
        explanation: "Tep při stálé rychlosti běhu klesá, jak se zlepšuje aerobní kondice. Změny menší než asi 3,5 % jsou běžné kolísání mezi dny.",
        sources: "Protokol: Shushan a kol. 2022 (Sports Med), Buchheit 2014 (Front Physiol); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
        empty: "Zatím žádný kondiční test. Spusť ho na hodinkách: Kondiční test → Submaximální běh.",
        latest: "Poslední test",
        history: "Všechny testy",

        benchmarkTitle: "Podle literatury",
        positionPlural: { position in
            switch position {
            case .goalkeeper: "brankáři"
            case .defender: "obránci"
            case .midfielder: "záložníci"
            case .forward: "útočníci"
            }
        },
        benchmarkMatchLine: { yours, position, low, high in
            "Tvoje tempo: \(yours) m/min. Amatérští \(position) v jedné studii: \(low)–\(high) m/min."
        },
        benchmarkSeasonLine: { yours, matches, position, low, high in
            "Tvůj průměr z \(matches) " + czechPlural(matches, one: "zápasu", few: "zápasů", many: "zápasů")
                + ": \(yours) m/min. Amatérští \(position) v jedné studii: \(low)–\(high) m/min."
        },
        benchmarkSource: { citation, sample in
            "Jen pro představu, ne hodnocení: \(citation); \(sample). Hodinky měří s GPS 1 Hz, hodnoty se proto mohou lišit."
        }
    )
}
