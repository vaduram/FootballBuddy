import Foundation

private func nights(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "noc", few: "noci", many: "nocí"))" }

extension SleepStageStrings {
    static let cs = SleepStageStrings(
        awake: "Bdění",
        rem: "REM",
        core: "Lehký",
        deep: "Hluboký",
        awakeInSentence: "bdění",
        remInSentence: "REM spánek",
        coreInSentence: "lehký spánek",
        deepInSentence: "hluboký spánek",

        minutes: { "\($0) min" },
        share: { "\($0) % spánku" },
        usual: { "obvykle \($0)–\($1)" },
        firstHalf: { "\($0) % z toho v první polovině noci" },
        weekAbove: { "Posledních 7 nocí víc než obvykle (medián \($0))" },
        weekBelow: { "Posledních 7 nocí méně než obvykle (medián \($0))" },
        shorterNights: { "Tyto noci byly také kratší (medián \($0), obvykle \($1)). Kratší noc ubírá hlavně REM a lehký spánek (Brunner 1990, experiment)." },
        intro: "Minulá noc, jak ji odhadlo tvé zařízení. Klepni na fázi a uvidíš, k čemu je a co jí pomáhá.",
        accuracyNote: "Fáze se odhadují z pohybu, mnohem méně přesně než celková délka spánku; hluboký spánek často vychází kratší než ve spánkové laboratoři. Jedna noc toho říká málo, proto aplikace porovnává jen tvoje vlastní noci ze stejného zařízení.",
        estimateNote: "Fáze jsou jen hrubý odhad z pohybu.",
        gaugeNote: "Pruh: obvykle. Tečka: minulá noc.",

        learning: { "Učím se tvé obvyklé rozmezí pro každou fázi: ještě \(nights($0)) s fázemi." },
        noStages: "Minulá noc nemá v Apple Zdraví fáze spánku, jen celkovou délku. Fáze zapisují Apple Watch s watchOS 9 nebo novějším a některá další zařízení. Vše ostatní na této stránce funguje i bez nich.",
        noStagesSource: { "Tvoje noci ze zdroje \($0) nemají v Apple Zdraví fáze spánku, jen celkovou délku. Fáze zapisují Apple Watch s watchOS 9 nebo novějším a některá další zařízení. Vše ostatní na této stránce funguje i bez nich." },
        noStagesLastNight: "Minulá noc nemá zaznamenané fáze spánku, jen celkovou délku. Apple Watch zapisují fáze, jen když spíš déle než 3 hodiny.",

        shorter: { "o \($0) min kratší" },
        longer: { "o \($0) min delší" },
        patternHeavyDrinks: { "Po 3 a více drincích byl tvůj \($0) \($1) než po večerech bez alkoholu (\($2) vs \(nights($3)))." },
        patternDrinks: { "Po večerech s alkoholem byl tvůj \($0) \($1) než po večerech bez něj (\($2) vs \(nights($3)))." },
        patternEveningMatch: { "Po večerních zápasech byl tvůj \($0) \($1) než v ostatní noci (\($2) vs \(nights($3)))." },
        patternMatch: { "Po zápasových dnech byl tvůj \($0) \($1) než v ostatní noci (\($2) vs \(nights($3)))." },
        patternCaffeine: { "Po pozdním kofeinu byl tvůj \($0) \($1) než bez něj (\($2) vs \(nights($3)))." },

        awakeSummary: "Krátká probuzení po usnutí.",
        awakeWhat: "Krátce se v noci probudit je normální a často si to ani nepamatuješ. Ve spánkových laboratořích byli zdraví dospělí ve věku 20 až 50 let po prvním usnutí vzhůru zhruba půl hodiny, s každým desetiletím věku o něco déle. Hodinky počítají jen dobu mezi usnutím a konečným probuzením a část bdění přehlédnou.",
        awakeHelps: [
            "Ložnice, ve které není horko a dusno (Okamoto-Mizuno 2012, přehled).",
            "Kofein jen dříve během dne (Gardiner 2023, metaanalýza).",
        ],
        awakeDisrupts: [
            "Kofein odpoledne nebo večer: v průměru o 12 min víc bdění po usnutí (Gardiner 2023, metaanalýza).",
            "Horko v ložnici (Okamoto-Mizuno 2012, přehled).",
            "Alkohol: druhá polovina noci je neklidnější (Ebrahim 2013, přehled).",
        ],
        awakeEvidence: "Silné důkazy, že krátká probuzení jsou normální a že kofein bdění přidává; střední pro horko. Zdroje: Apple 2025, Robbins 2024 a Boulos 2019 (data ze spánkových laboratoří), Gardiner 2023, Okamoto-Mizuno 2012.",
        remSummary: "Fáze snů, hlavně v druhé polovině noci.",
        remWhat: "V REM spánku máš uvolněné svaly, oči se rychle pohybují a mozek je skoro tak aktivní jako v bdění. Delší úseky REM přicházejí k ránu, takže noc zkrácená brzkým budíkem přijde hlavně o REM; po krátké noci se REM vrací během jedné až dvou dalších nocí. Vědci předpokládají, že REM pomáhá paměti a zpracování emocí, zatím je to ale hypotéza.",
        remHelps: [
            "Celá noc s obvyklým časem vstávání: nejvíc REM přichází v posledních hodinách (Brunner 1990, experiment).",
            "Večer málo nebo žádný alkohol (Gardiner 2025, metaanalýza).",
            "Když to jde, končit tvrdý trénink aspoň 2 hodiny před spaním: ve studiích pak spánek narušený nebyl (Frimpong 2021, metaanalýza).",
        ],
        remDisrupts: [
            "Alkohol: REM přichází později a je ho méně, už od zhruba 2 drinků a s každým dalším víc (Gardiner 2025, metaanalýza).",
            "Zkrácená noc (Brunner 1990, experiment).",
            "Tvrdý trénink, který končí krátce před spaním: v průměru o něco méně REM (Frimpong 2021, metaanalýza).",
            "Několik hodin čtení na svítícím tabletu před spaním: méně REM a později (Chang 2015, malý experiment).",
        ],
        remEvidence: "Silné důkazy, že alkohol a krátké noci REM ubírají; střední pro pozdní tvrdý trénink; slabé pro přesnou roli REM v paměti a emocích. Zdroje: Gardiner 2025, Brunner 1990, Frimpong 2021, Chang 2015, Walker a van der Helm 2009.",
        coreSummary: "Lehký spánek, největší část noci.",
        coreWhat: "Core je název, kterým Apple označuje lehký spánek (fáze N1 a N2). Obvykle tvoří víc než polovinu noci a je to normální spánek, ne nějaký horší. Krátké záblesky mozkové aktivity v něm, spánková vřeténka, souvisejí v laboratorních studiích s učením pohybových dovedností, přehled 34 studií ale nenašel důkaz, že by spánek sám pohybové učení zlepšoval. Hodinky sem řadí špatně rozpoznané minuty ostatních fází, takže lehký spánek vypadá delší, než je.",
        coreHelps: [
            "Celá noc: krátká noc ubírá lehký spánek spolu s REM (Brunner 1990, experiment).",
        ],
        coreDisrupts: [
            "Zkrácená noc (Brunner 1990, experiment).",
            "Pozdní kofein: víc nejlehčího spánku a víc probouzení (Gardiner 2023, metaanalýza).",
        ],
        coreEvidence: "Silné důkazy, že lehký spánek je největší fáze a že ho krátké noci ubírají; slabé, že víc lehkého spánku znamená lepší učení dovedností. Zdroje: Apple 2025, Brunner 1990, Walker 2002, Pan a Rickard 2015 (metaanalýza).",
        deepSummary: "Nejhlubší fáze, hlavně v první polovině noci.",
        deepWhat: "Hluboký spánek (pomalovlnný spánek, fáze N3) je fáze, ze které se nejhůř budí, a přichází hlavně v prvních hodinách noci. Je s ním spojené největší noční uvolňování růstového hormonu. Že hluboký spánek urychluje regeneraci svalů, je hypotéza, kterou u sportovců zatím nikdo neprokázal. Po krátké noci tělo hluboký spánek chrání a další noc ho dožene.",
        deepHelps: [
            "Dost času na spánek: hluboký spánek se po krátké noci zachová a dožene (Brunner 1990, experiment).",
            "Pohyb, i večer: v průměru o něco víc hlubokého spánku (Stutz 2019, metaanalýza).",
            "Ložnice, ve které není horko a dusno (Okamoto-Mizuno 2012, přehled).",
        ],
        deepDisrupts: [
            "Kofein pozdě během dne: v průměru o 11 min méně hlubokého spánku a o 45 min méně spánku celkem. Modelový odhad dává pro kávu (asi 107 mg) zhruba 9 hodin před spaním a pro předtréninkový nápoj (asi 220 mg) zhruba 13 hodin; velká dávka může spánek narušit i 12 hodin předem (Gardiner 2023, metaanalýza; Gardiner 2025, pokus).",
            "Horko s vlhkostí v ložnici (Okamoto-Mizuno 2012, přehled).",
            "Alkohol přidá hluboký spánek na začátku noci, ale naruší druhou polovinu (Ebrahim 2013, přehled).",
        ],
        deepEvidence: "Silné důkazy, že hluboký spánek přichází brzy a po krátkém spánku se dožene, i pro jeho souvislost s růstovým hormonem; slabé, že opravuje svaly. Zdroje: Brunner 1990, Van Cauter 2000, Gardiner 2023, Stutz 2019, Halson 2014.",
        accuracy: "Apple Watch odhadují fáze z pohybu zápěstí a dýchání, ne z mozkových vln. V laboratorních studiích ukazovaly hluboký spánek o 25–43 min kratší a lehký o 45–59 min delší než spánková laboratoř; u jedné noci může chyba dosáhnout hodiny i víc. Jiná zařízení se mýlí jinými směry. Porovnávej týdny nocí ze stejného zařízení, ne jednotlivé noci (Apple 2025, Robbins 2024, Schyvens 2025)."
    )
}
