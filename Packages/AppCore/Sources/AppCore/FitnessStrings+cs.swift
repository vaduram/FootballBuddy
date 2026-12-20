import Foundation

extension FitnessStrings {
    static let cs = FitnessStrings(
        title: "Kondiční test",
        submaxName: "Submaximální běh",
        submaxSubtitle: "3 × 3 min při 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Maximální člunkový test s pípáním",

        submaxSteps: [
            "Před každým testem se rozcvič stejných 10 minut a začni, až popadneš dech: výsledkem je tvůj tep.",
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
        endQuestion: "Ukončit test?",
        endAndSave: "Ukončit a uložit",
        discard: "Zahodit",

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
        stillRunning: "Ještě běžím",
        doubleTapHint: "Na Apple Watch Series 9, Ultra 2 a novějších uložíš dvojitým klepnutím.",
        sourceStrap: "Tep z hrudního pásu",
        sourceWatch: "Tep ze snímače hodinek",
        trendSources: "Testy s druhým snímačem tepu se vynechávají: hrudní pás a snímač hodinek se nikdy neporovnávají.",

        heartRateAt: { "Tep při \($0)" },
        offPace: { "Běženo \($0) – mimo tempo, nepočítá se" },
        noHeartRate: "Bez tepu",
        recoveryDrop: { "Tep klesl o \($0) tepů/min za minutu po doběhu" },
        recoveryInfo: "Zotavení je jen pro informaci: mezi dny kolísá příliš, aby se podle něj dal hodnotit jeden test.",
        partial: "Neproběhly všechny úseky; počítají se jen dokončené.",
        vift: { "VIFT \($0)" },
        viftNote: "VIFT je rychlost posledního dokončeného stupně. Trenéři podle ní nastavují rychlosti intervalových běhů.",
        sentToPhone: "Uloženo. Do iPhonu se pošle, až bude poblíž.",
        correctedAt: { "Při \($0), přepočteno na tempo" },
        lessPreciseShort: "Počítal se jen jeden úsek, hodnota je proto méně přesná.",

        trendLine: { speed, before, after, period in "Tep při \(speed): \(before) → \(after) tepů/min za \(period)." },
        trendFitter: { "O \($0) nižší při stejné rychlosti: jsi v lepší kondici." },
        trendProbablyFitter: { "O \($0) nižší: pravděpodobně lepší kondice, ale blízko běžnému kolísání testu. Ukáže to další test." },
        trendWithin: { "Změna o \($0) je v rámci běžného kolísání mezi dny: žádná jasná změna." },
        trendProbablyLessFit: { "O \($0) vyšší: možná horší kondice, ale blízko běžnému kolísání testu. Totéž udělá i teplo, únava nebo krátký spánek." },
        trendLessFit: { "O \($0) vyšší při stejné rychlosti. Nemusí to znamenat horší kondici: tep zvedne i únava, nemoc, teplo nebo méně tréninku." },
        trendBasisStrap: { "Podklad: \($0) " + czechPlural($0, one: "test", few: "testy", many: "testů") + " s hrudním pásem." },
        trendBasisWatch: { "Podklad: \($0) " + czechPlural($0, one: "test", few: "testy", many: "testů") + " se snímačem hodinek." },
        trendLessPrecise: "Jeden test měl jen jeden použitelný úsek, jeho hodnota je proto méně přesná.",
        trendConditions: "Podmínky se lišily (teplota, vlhkost nebo denní doba), změnu ber s rezervou.",
        trendNeedsMore: "Zopakuj test za 3–6 týdnů ve stejnou denní dobu a uvidíš trend.",
        period: {
            $0 < 14
                ? "\($0) " + czechPlural($0, one: "den", few: "dny", many: "dní")
                : "\($0 / 7) " + czechPlural($0 / 7, one: "týden", few: "týdny", many: "týdnů")
        },

        capacityTitle: "Běžecká kapacita (30-15 IFT)",
        viftFaster: { stages, speed, period in "O \(stages) " + czechPlural(stages, one: "stupeň", few: "stupně", many: "stupňů") + " výš než v předchozím testu o \(period) dřív: o \(speed) rychleji." },
        viftSlower: { stages, speed, period in "O \(stages) " + czechPlural(stages, one: "stupeň", few: "stupně", many: "stupňů") + " níž než v předchozím testu o \(period) dřív: o \(speed) pomaleji." },
        viftSame: { "Stejný stupeň jako v předchozím testu o \($0) dřív." },
        viftNeedsMore: "Zopakuj 30-15 IFT za pár týdnů a uvidíš, jak se tvá kapacita mění.",
        viftEmpty: "Zatím žádný 30-15 IFT. Měří tvou běžeckou kapacitu: na hodinkách Kondiční test → 30-15 IFT.",
        viftChangeNote: "Jeden stupeň (0,5 km/h) je obvyklá chyba testu. Změna o 1 až 1,5 km/h (2 až 3 stupně) se u jednoho hráče považuje za skutečnou. Hranice jsou z profesionálů a poloprofesionálů; u amatérů je žádná studie neuvádí.",
        viftWithinError: "V rámci obvyklé chyby testu: zatím ne skutečná změna.",
        viftLikelyChange: "Pravděpodobně skutečná změna (1 km/h, 2 stupně).",
        viftClearChange: "Jasná změna (1,5 km/h, 3 a více stupňů).",
        viftFamiliarisation: "První test byl seznamovací a nic nehodnotí, proto se tato změna neposuzuje.",
        viftFirstTest: "Je to tvůj první test, seznamovací: nic nehodnotí. Zopakuj ho za pár týdnů.",

        steadyTitle: "Tep při běžecké rychlosti",
        steadyExplain: "Z rovnoměrných běhů aspoň 3 minuty při 7–13 km/h v tvých jednotkách, třeba z rozklusání: tep v poslední minutě každého běhu, přepočtený na jednu rychlost. Nižší obvykle znamená lepší kondici.",
        steadyNeedsMore: "Zatím málo rovnoměrného běhu: trend potřebuje 3 rovnoměrné běhy v každém z posledních dvou čtyřtýdenních období. Pomůže rovnoměrné rozklusání aspoň 3 minuty.",
        steadyTrend: { speed, recent, earlier, runs in "Při rovnoměrném běhu rychlostí \(speed) byl tvůj průměrný tep za poslední 4 týdny \(recent) tepů/min, 4 týdny předtím \(earlier) tepů/min (\(runs) " + czechPlural(runs, one: "běh", few: "běhy", many: "běhů") + ")." },
        steadyLower: "Pokles je větší než tvé běžné kolísání, aerobní kondice se tedy nejspíš zlepšila.",
        steadyHigher: "Nárůst je větší než tvé běžné kolísání. Může za to teplo, únava, nemoc nebo méně tréninku.",
        steadySame: { "Změna je v rámci tvého běžného kolísání (±\($0) tepů/min): žádná jasná změna." },
        steadyWatchSensor: "Měřeno snímačem hodinek. Běhy s hrudním pásem mají vlastní linii, nikdy se nemíchají.",

        morning: "Ráno",
        afternoon: "Odpoledne",
        evening: "Večer",
        temperature: "Teplota",
        notNoted: "Nezadáno",
        conditionsHint: "Porovnávej srovnatelné: stejná denní doba, podobná teplota, po odpočinku a ne hned po zápase.",
        explanation: "Tep při stálé rychlosti běhu klesá, jak se zlepšuje aerobní kondice. Každý test se přepočte na skutečně uběhnuté tempo a odečte při 11 km/h. Jeden test kolísá asi o 3 %, za změnu se proto bere až 4,5 %; 3–4,5 % je pravděpodobná změna.",
        sources: "Protokol: Shushan a kol. 2022 (Sports Med), Buchheit 2014 (Front Physiol); prahy změny: Altmann a kol. 2021 (Int J Sports Physiol Perform); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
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
