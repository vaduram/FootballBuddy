import Foundation

private func days(_ n: Int) -> String { czechPlural(n, one: "\(n) den", few: "\(n) dny", many: "\(n) dní") }

extension PlanningStrings {
    static let cs = PlanningStrings(
        easeOffMornings: "Připravenost byla pod tvým normálem aspoň \(PlanningNumbers.offLimit) z posledních \(PlanningNumbers.offWindow) rán: lehčí týden, 3 dny bez náročných doplňků.",
        easeRedTwoMornings: "Dvě rána po sobě je mimo několik ukazatelů připravenosti: tento týden jen jedna silová jednotka a mobilita, a kratší.",
        easeAddBack: "Dva týdny pod obvyklou zátěží a ukazatele jsou v normě: tento týden se vrací jedna jednotka navíc.",

        baselineOwn: { "Tvůj výchozí týden: asi \($0) (úsilí × minuty), střed běžných týdnů před pauzou (\(czechPlural($1, one: "\($1) týden", few: "\($1) týdny", many: "\($1) týdnů")))." },
        baselineTypical: { "Výchozí týden: asi \($0), typický amatérský týden (dva tréninky a zápas). Po třech běžných týdnech s aplikací bude tvůj vlastní." },
        weekGoal: { "Tento týden: asi \($0)–\($1)." },
        lastWeek: { "Minulý týden: \($0)." },
        gateMovesOn: { "Minulý týden jsi splnil \($0) % plánu a připravenost vydržela, plán proto jde dál." },
        gateTooLittle: { "Minulý týden jsi splnil \($0) % plánu (dál se jde od \(PlanningNumbers.completionPercent) %), tento týden proto zopakuje stejnou úroveň." },
        gateRedDays: { "Minulý týden: \(czechPlural($0, one: "\($0) ráno", few: "\($0) rána", many: "\($0) rán")) s několika ukazateli mimo normu, tento týden proto zopakuje stejnou úroveň." },
        gateEffort: { "Tréninky ti připadaly na \($0) místo obvyklých \($1) z 10, tento týden proto zopakuje stejnou úroveň." },
        taperWeek: "Poslední týden: asi o \(PlanningNumbers.taperCutLow)–\(PlanningNumbers.taperCutHigh) % menší objem při stejné intenzitě, ať začneš svěží.",
        driftStart: { "\(days($0)) bez záznamu před začátkem: týden 1 proto začne na \(PlanningNumbers.driftPercent) % výchozího týdne místo \(PlanningNumbers.weekOnePercent) %." },
        compressed: "Do prvního zápasu jen tři týdny: plán drží lehčí poslední týden a má o jeden týden nabírání méně.",
        comebackWeekOne: "Týden 1: žádné intervaly a nic nad úsilí 6. Celý zápas zvládneš od týdne 2, až budeš mít za sebou dva týmové tréninky.",
        fitnessMarker: { "Tep při \($0) km/h: od začátku \($1) → \($2) tepů/min (nižší obvykle znamená lepší kondici)." },
        rechargeWeek: "Týden volna je v pořádku: lehký pohyb, jen když máš chuť.",
        keepFitWeek: "Dvě krátké náročné jednotky týdně udrží většinu běžecké kondice; ve studiích stály dva týdny úplného klidu hráče měřitelnou část kondice.",
        twoMatchWeek: { "Tento týden dva zápasy (\($0)): žádné běhání navíc, zátěž nesou zápasy. Posilovna jen v den aspoň tři dny od obou." },
        lowExposureWeek: "Tento týden žádný zápas a poslední dobou málo náročného fotbalu: jedna náročná jednotka (intervaly nebo hra na malém hřišti) udrží rychlost a kondici.",
        repeatedWeek: "opakovaný",
        hardSessions: { "včetně \(czechPlural($0, one: "\($0) krátké náročné jednotky", few: "\($0) krátkých náročných jednotek", many: "\($0) krátkých náročných jednotek"))" },

        reasonTaper: { "Důležitý zápas za \(days($0))\($1): týden před ním míří na asi \(PlanningNumbers.taperPercent) % obvyklé zátěže při stejné intenzitě, takže kratší jednotky a méně doplňků." },
        reasonTeamCeiling: { "Týmový trénink \(days($0)) před zápasem: jdi a drž vlastní úsilí na asi \($1) % svého nejtěžšího tréninku týdne." },
        reasonSoloActivation: "Sám: 15–25 minut se 4–6 krátkými zrychleními na úsilí 4–5, nebo odpočinek.",
        reasonRedTwoMornings: "Dvě rána po sobě je mimo několik ukazatelů připravenosti: dej si regenerační den. Doplňky tento týden jen jedna silová jednotka a mobilita.",
        reasonOffMornings: { "Připravenost byla pod normálem \($0) z posledních \(PlanningNumbers.offWindow) rán: lehčí týden, takže žádný hlavní den a příští 3 dny žádné náročné doplňky." },
        reasonAddBack: "Dva týdny pod obvyklou zátěží a ukazatele připravenosti jsou v normě: dnes může být zase náročnější trénink.",

        taperTrimmed: { "Ubráno kvůli důležitému zápasu: 7 dní před ním by dosáhlo asi \($0), ladění formy míří na asi \($1)." },
        budgetOverPlan: { "Níž, než by odpovídalo typu dne: s týmovými tréninky, které tě ještě čekají, by tento týden dosáhl asi \($0) proti plánu týdne asi \($1)." },
        teamCeiling: { "Týmový trénink takhle blízko zápasu: nejvýš asi \($0), \($1) % tvého hlavního tréninkového dne." },

        extrasTrend: "3 dny žádná posilovna ani intervaly: připravenost je pod normálem.",

        extrasAddBack: "Dva týdny pod obvyklou zátěží a ukazatele jsou v normě: jeden intervalový trénink vrátí intenzitu.",

        importantMatch: "Důležitý zápas",
        importantMatchFooter: "7 dní před důležitým zápasem míří na asi \(PlanningNumbers.taperPercent) % obvyklé zátěže při stejné intenzitě.",

        warmUpModeTraining: { "Trénink · \($0) min" },
        warmUpModeMatch: { "Před zápasem · \($0) min" },
        warmUpModeSplit: { "Před tréninkem, rozdělená · \($0) min" },
        warmUpModeAfter: { "Po tréninku · \($0) min" },
        warmUpFooter: "FIFA 11+ je fotbalová rozcvička s nejlepšími důkazy ze studií u amatérských hráčů. Dvakrát týdně před tréninkem; před zápasem jen běžecké části. Jak cviky dělat, ukazuje příručka FIFA 11+.",
        warmUpAfterNote: "Část 2 po tréninku, 10 minut. Když ji uděláš po částech 1 a 3 před stejným tréninkem, počítá se jako jedna ze dvou plných rozcviček; sama o sobě ne. Studie s poloprofesionály zjistila, že rozdělená verze fungovala stejně jako všechny tři části před tréninkem.",
        teamDidWarmUp: "Tým dnes dělal 11+",
        teamWarmUpCounted: "Týmová rozcvička je dnes započítaná",
        postTrainingThisWeek: { "Část 2 po tréninku tento týden: \($0)" },
        levelSuggestion: { "\(czechPlural($0, one: "\($0) rozcvička", few: "\($0) rozcvičky", many: "\($0) rozcviček")) od výběru této úrovně: zkus v části 2 úroveň \($1), pokud udržíš dobrou techniku." },
        lowAdherence: "Tři týdny méně než dvakrát týdně: zkus ji na začátku každého týmového tréninku, nebo požádej trenéra, ať ji dělá celý tým.",
        teamLedNoReminders: { "Bez připomínek (\($0)): tvůj tým rozcvičku obvykle dělá." },

        warmUpSummary: "20minutová rozcvička s nejlepšími důkazy ze studií mezi fotbalovými rozcvičkami pro amatéry.",
        warmUpHowItWorks: "Aplikace počítá celé rozcvičky, které tento týden označíš jako hotové, včetně těch, které vede tým; cílem jsou \(FIFA11Plus.sessionsPerWeek). Před zápasem se dělají jen části 1 a 3 a nepočítají se. Se zapnutou připomínkou ti aplikace v tréninkové dny připomíná rozcvičku, dokud cíle nedosáhneš, ale ne v den, kdy ji tým vedl \(FIFA11Plus.teamLedMinimum)× z posledních \(FIFA11Plus.teamLedOccasions) tréninků. \(FIFA11Plus.postTrainingMinutes)minutová část 2 po tréninku se počítá zvlášť. Po \(FIFA11Plus.sessionsPerLevel) rozcvičkách na jedné úrovni nabídne aplikace další úroveň části 2.",
        dayAdviceAddendum: "Před zápasem, který označíš jako důležitý, míří 7 dní před ním na asi \(PlanningNumbers.taperPercent) % obvyklé zátěže při stejné intenzitě. Na týmovém tréninku dva dny před zápasem drž vlastní úsilí na asi \(PlanningNumbers.mdMinus2Percent) % hlavního tréninkového dne, den před zápasem na asi \(PlanningNumbers.mdMinus1Percent) %. Několik ukazatelů mimo normu dvě rána po sobě znamená regenerační den; připravenost pod normálem \(PlanningNumbers.offLimit) z posledních \(PlanningNumbers.offWindow) rán vylučuje hlavní den a na 3 dny vyřadí náročné doplňky. Po \(PlanningNumbers.underLoadDays) dnech zřetelně pod obvyklou zátěží se všemi ukazateli v normě může být volný den zase náročnější.",
        metrics: { PlanningStrings.czechMetrics() }
    )

    static func czechMetrics() -> [MetricExplanation] {
        let n = PlanningNumbers.self
        return [
            MetricExplanation(
                id: "trainingPlan",
                title: "Tréninkové plány",
                summary: "Plány přípravy a návratu podle tvých vlastních týdnů před pauzou; dál jdou, jen když se týden povedl.",
                what: "Plán určuje doplňky na každý týden (síla, běh, mobilita) a v přípravě a po pauze i cílovou zátěž týdne: úsilí × minuty týmových tréninků, zápasů a doplňků dohromady. Cíl je podíl tvého výchozího týdne, tedy středu tvých posledních 3–4 běžných týdnů před pauzou.",
                why: "Po dvou až dvanácti týdnech volna hráči ztrácejí aerobní kondici, výskok i opakované sprinty a programy mimo sezónu to vyrovnají jen zčásti. Stavět od vlastní úrovně je jistější než od pevného čísla a týden, který se nepovedl, je lepší zopakovat než protlačit.",
                howItWorks: "Příprava: týden 1 na asi \(n.weekOnePercent) % výchozího týdne (\(n.driftPercent) % po deseti a více dnech bez záznamu), pak roste k \(n.peakPercent) %, každý týden nejvýš 1,3 × průměr předchozích týdnů plánu; poslední týden ubere \(n.taperCutLow)–\(n.taperCutHigh) % objemu a drží intenzitu. Návrat: asi 50–60 %, 70–80 % a 90–100 % výchozího týdne. Plán jde dál, jen když minulý týden dosáhl \(n.completionPercent) % plánu (doplňků nebo zátěže), měl nejvýš jedno ráno s několika ukazateli mimo normu a tréninky ti nepřipadaly o víc než \(Format.number(PlanProgress.maximumEffortRise, digits: 1, language: .cs)) bodu úsilí těžší než před pauzou; jinak týden zopakuje. Zimní přestávka začíná týdnem nebo dvěma volna, pak dvě krátké náročné jednotky a jedna až dvě silové týdně.",
                whatToDo: "Zapisuj doplňky a hodnoť tréninky: plán posoudí jen to, co vidí. Zopakovaný týden není neúspěch; plán se tak přizpůsobuje tvému tempu.",
                limits: "Žádná studie neurčuje tempo týdenního zvyšování pro amatérské fotbalisty a pevné pravidlo 10 % nebylo ve studii se začínajícími běžci lepší než běžný program. Podíly a podmínky postupu jsou výchozí hodnoty aplikace. Po zranění nebo nemoci se řiď lékařem nebo fyzioterapeutem: tyto plány jsou pro volno bez zranění.",
                evidence: "Silné pro to, že volno stojí kondici a že udržená intenzita ji drží; slabé pro přesné podíly a prahy."
            ),
        ]
    }
}
