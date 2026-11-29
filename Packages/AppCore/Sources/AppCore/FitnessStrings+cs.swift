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
            "Když už nestačíš, přestaň běžet: hodinky test ukončí a nechají tě potvrdit stupeň.",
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

        courseTitle: "Trať: 40 m",
        coursePenaltyArea: "Použij dlouhou čáru pokutového území: 40,32 m z rohu do rohu. Prostřední kužel dej na úroveň penaltové značky.",
        courseTape: "Nemáš hřiště plné velikosti? Odměř 40 m pásmem.",
        courseZones: "Před každou čarou vyznač 3m zónu: při každém pípnutí v ní musíš být.",
        autoEndRule: "Hodinky test ukončí, když přestaneš běžet. Test končí i po třech nestihnutých 3m zónách po sobě, ale GPS se plete o pár metrů, tedy o tolik, kolik má zóna, takže to posoudíš ty nebo spoluhráč.",
        courseCheck: "Ověřit kužely přes GPS",
        courseAtFirst: "Postav se na pár sekund k prvnímu kuželu a ťukni.",
        courseAtFar: "Dojdi ke vzdálenému kuželu, chvíli počkej a ťukni.",
        courseHere: "Jsem u kuželu",
        courseMeasured: { "GPS: asi \($0) m ± \($1) m" },
        courseOK: "Vypadá to dobře. GPS 40 m přesně nezměří, rozhoduje čára nebo pásmo.",
        courseTooShort: "O dost kratší než 40 m. Zkontroluj kužely.",
        courseTooLong: "O dost delší než 40 m. Zkontroluj kužely.",
        courseWeakGPS: "GPS je tady na ověření trati příliš nepřesná.",
        autoEndQuestion: { "Test skončil na stupni \($0) (\($1))?" },
        autoEndReason: "Přestal jsi běžet.",
        save: "Uložit",
        change: "Změnit",
        doubleTapHint: "Na Apple Watch Series 9, Ultra 2 a novějších uložíš dvojitým klepnutím.",
        sourceStrap: "Tep z hrudního pásu",
        sourceWatch: "Tep ze snímače hodinek",
        trendSources: "Jeden test měřil hrudní pás a druhý snímač hodinek, takže část rozdílu může dělat snímač.",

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
