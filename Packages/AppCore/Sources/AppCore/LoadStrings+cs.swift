import Foundation

private func hardDays(_ n: Int) -> String { "\(n) \(czechPlural(n, one: "těžký den", few: "těžké dny", many: "těžkých dnů"))" }

extension LoadStrings {
    static let cs = LoadStrings(
        reasonStreakLight: { "\(hardDays($0)) za sebou (\($1)): dnes jen lehce." },
        reasonStreakRecovery: { "Je čas na den volna: \(hardDays($0)) za sebou (\($1)). Lehký pohyb nevadí." },
        reasonFatigueLight: { "Poslední tréninky v tobě nechaly zhruba \($0) % únavy z rána po běžném zápase: dnes jen lehce." },
        reasonFatigueRecovery: { "Je čas na den volna: po posledních trénincích jsi unavený jako ráno po zápase nebo víc (\($0) %)." },
        reasonLegsLight: { "Nohy ještě nesou zhruba \($0) % rychlého běhu a zrychlení z rána po běžném zápase: dnes jen lehce." },
        reasonLegsRecovery: { "Je čas na den volna: nohy nesou tolik rychlého běhu jako ráno po zápase nebo víc (\($0) %)." },
        reasonCoping: "Všechny ukazatele připravenosti jsou v normálu, takže místo volna stačí lehký trénink.",
        reasonSignOff: "K tomu je jeden ukazatel připravenosti mimo normál, dej si regenerační den.",
        reasonMatchAfterStreak: { "Před dnešním zápasem máš \(hardDays($0)) za sebou: zítra si dej volno." },

        reasonTopUp: { "Včera jsi hrál \($0) \(czechPlural($0, one: "minutu", few: "minuty", many: "minut")): dnes můžeš přidat doplňkový trénink se střední námahou." },
        reasonTeamAfterMatch: "Týmový trénink dva dny po zápase: jdi, ale se střední vlastní námahou.",
        reasonTeamHardDay: "Dnešní týmový trénink je nejtěžší jednotka tvého týdne.",
        reasonTeamNormalDay: "Dnešní týmový trénink je běžná jednotka, ne nejtěžší v týdnu.",
        reasonFreeDay: "Dnes nemáš týmový trénink: dobrovolná jednotka se střední námahou, nebo volno.",
        reasonNoPlanKnown: "Neznám zápas ani rozpis tréninků, proto je dnes střední den. Doplň je a plán bude přesnější.",
        reasonUsualHardWeekday: "Tento den v týdnu bývá tvůj nejtěžší trénink.",
        reasonMatchInDaysPlain: { days, opponent in
            "Zápas za \(days) \(czechPlural(days, one: "den", few: "dny", many: "dní"))\(opponent)."
        },
        reasonTeamOwnEffort: { "Na týmovém tréninku drž vlastní námahu kolem \($0)–\($1) z 10: vynech nejtěžší cvičení nebo hru, dnes žádné doplňky a řekni to trenérovi." },
        reasonTeamRecovery: "Pokud na týmový trénink půjdeš, odcvič rozcvičení a zbytek jen velmi lehce; dnes žádné doplňky.",
        weekdays: ["ne", "po", "út", "st", "čt", "pá", "so"],
        dayWithMatch: { "\($0) zápas" },

        hardMinutesRange: { "z toho \($0)–\($1) těžkých minut" },
        hardMinutesMax: { "nejvýš \($0) těžkých minut" },
        hardMinutesBursts: { "nejvýš \($0) těžkých minut, v krátkých úsecích" },
        hardMinutesNone: "žádné těžké minuty",
        highSpeedRange: { "rychlý běh \($0)–\($1) běžného zápasu" },
        highSpeedMax: { "rychlý běh nejvýš \($0) běžného zápasu" },
        budgetLowered: { "Méně, než by odpovídalo dni: s týmovými tréninky, které tě ještě čekají, by měl tento týden asi \($0) proti obvyklým \($1)." },
        fatigueLowered: "Sníženo kvůli těžkým dnům za tebou.",

        hardDaysTitle: "Těžké dny",
        hardDaysWeek: { "\(hardDays($0)) za posledních 7 dní" },
        hardDaysUsual: { "obvykle \($0)" },
        hardDaysStreak: { "\($0) za sebou do včerejška" },
        ledgerNote: "Zátěž počítá, kolik jsi trénoval, těžké dny jak tvrdě. Čtyři lehké tréninky můžou dát stejnou zátěž jako dva těžké, ale neunaví tě stejně a neudrží ti rychlost stejně.",
        noHardDays: "Za posledních 7 dní nic těžkého: jeden těžký trénink ti udrží rychlost a kondici.",
        manyHardDays: { "Víc těžkých dnů než obvykle (\($0), obvykle \($1)), i když zátěž vypadá normálně." },
        manyHardDaysLoadHigh: { "Víc těžkých dnů než obvykle (\($0), obvykle \($1)) a i zátěž je výrazně nad obvyklou." },
        manyHardDaysPlain: { "Víc těžkých dnů než obvykle (\($0), obvykle \($1))." },
        freshnessLine: { "Zbývající únava: zhruba \($0) % rána po tvém běžném zápase." },
        freshnessLow: "Zbývající únava: nízká, jsi odpočatý.",
        freshnessTypical: "Podle běžných časů zotavení, dokud se aplikace z ranních dotazníků nenaučí ty tvoje.",
        freshnessPersonal: { "Časy zotavení podle tvých ranních dotazníků po tréninku (\($0))." },

        sessionRated: { "Zátěž \($0): námaha \($1) × \($2) min." },
        sessionFromHeartRate: { "Zátěž asi \($0), odhad z tepu: ohodnoť námahu, bude to přesnější." },
        sessionFromHeartRateApprox: { "Zátěž asi \($0), přibližně, odhad z tepu na zápěstí: ohodnoť námahu, bude to přesnější." },
        sessionFromDuration: { "Zátěž asi \($0), odhad z délky: ohodnoť námahu, bude to přesnější." },
        sessionHardMinutes: { "\($0) těžkých minut tvořilo \($1) % tepové zátěže." },
        sessionNoHardMinutes: "Podle tepu žádné těžké minuty.",
        sessionHighSpeed: { "Rychlý běh: \($0) tvého běžného zápasu." },
        sessionHighSpeedTypical: { "Rychlý běh: \($0) běžného amatérského zápasu (tvého po třech zápasech)." },
        sensorOptical: "Tepová zátěž ze zápěstí je přibližná: snímač je při vysoké intenzitě méně přesný.",
        sensorOpticalWhy: "Chyba tepu se v zátěži zesiluje: se stejným EKG senzorem ve vestě místo hrudního pásu se chyba tepu 3,3 % změnila v chybu 9,0 % v tepové zátěži, TRIMP (Parak 2021, jedna studie výrobce senzoru). Hodnocení námahy zůstává hlavním číslem zátěže.",
        restingAssumed: "Klidový tep počítám jako 60 tepů/min, dokud ho Zdraví nemá dva týdny.",

        metrics: { LoadStrings.czechMetrics($0) },
        dayAdviceAddendum: { "Těžké dny za sebou: od \($0), nebo se zbývající únavou blízko rána po zápase, je den nejvýš lehký; od \($1), nebo s větší únavou než po zápase, je z něj regenerační den. Bez blízkého zápasu je hlavním dnem nejtěžší týmový trénink, ostatní týmové tréninky jsou běžné jednotky a volné dny dobrovolné. V den týmového tréninku doporučení říká, jak tvrdě jít; trenérův trénink nikdy nenahrazuje." },
        extrasRestDay: "Po těžkých dnech je čas na volno: dnes nanejvýš protažení.",
        extrasNoHard: "Dnes a zítra žádná posilovna ani intervaly: nech těžké dny nejdřív odeznít."
    )

    static func czechMetrics(_ limits: StreakLimits = .typical) -> [MetricExplanation] {
        let n = LoadGuideNumbers.self
        return [
            MetricExplanation(
                id: "heartRateLoad",
                title: "Tepová zátěž a těžké minuty",
                summary: "Ne každá minuta váží stejně: tep ukáže, které minuty tréninku byly těžké.",
                what: "Podle tepu aplikace zváží každou sekundu tréninku: čím výš je tep mezi klidovým a maximálním, tím víc ta minuta počítá. Těžké minuty jsou nad \(n.hardReservePercent) % tohoto rozsahu. S GPS se rychlý běh (19,8 km/h a víc) a zrychlení porovnají s tvým běžným zápasem.",
                why: "Námaha × minuty je jeden průměr za celý trénink, takže 30 minut taktiky a 20 minut kondičního běhání splynou. V tepovém vážení počítá minuta na 90 % rozsahu skoro čtyřikrát víc než minuta na 50 %. Rychlý běh nejvíc unaví nohy a hodnocení námahy ho zachytí jen zčásti.",
                howItWorks: "Hlavní zátěží zůstává námaha × minuty. Trénink bez hodnocení námahy dostane odhad z tepu podle tvého vlastního poměru námahy × minut k tepové zátěži (prostřední hodnota tvých ohodnocených tréninků s tepem, jakmile jsou \(LoadCalibration.minimumRatioSessions); do té doby běžná hodnota) a je označený jako odhad. Bez tepu se odhaduje z délky. Tep se počítá jen s malými mezerami a bez nesmyslných špiček. Klidový tep bere aplikace ze Zdraví (60 tepů/min, dokud nemá \(LoadCalibration.restingMinimumDays) dní).",
                whatToDo: "Dál hodnoť námahu: pořád je to nejspolehlivější číslo. Když trénuješ podle zón nebo intervalů nebo děláš test kondice, jsou s hrudním pásem nebo pažním optickým senzorem těžké minuty přesnější než ze zápěstí; na všechno ostatní stačí hodinky.",
                limits: "Senzor na zápěstí je při vysoké intenzitě méně přesný, právě v minutách, které počítají nejvíc, a horko tep zvedá. GPS hodinek měří krátké sprinty a zrychlení níž, takže se srovnávej jen sám se sebou a na stejném zařízení. Vážení je obecný vzorec, ne tvoje vlastní křivka z laboratoře.",
                evidence: "Silné pro námahu × minuty. Tepové vážení je publikovaný vzorec a sčítání po jednotlivých vzorcích odpovídá publikované metodě. Prahy a srovnání se zápasem jsou výchozí hodnoty aplikace."
            ),
            MetricExplanation(
                id: "freshness",
                title: "Zbývající únava",
                summary: "Kolik z posledních tréninků v sobě ještě neseš, ve srovnání s ránem po běžném zápase.",
                what: "Každý trénink zanechá únavu, která během dalších dnů mizí. Aplikace sečte, co z ní zbývá dnes ráno, a porovná to s ránem po tvém běžném zápase: 100 % znamená zhruba tak unavený jako po zápase.",
                why: "Zotavení trvá asi den po lehkém tréninku, nejméně dva po těžkém a tři a víc po zápase. Dva nebo tři těžké dny za sebou se proto sčítají, i když každý zvlášť byl v pořádku.",
                howItWorks: "Zbytek se zmenší na polovinu zhruba za \(n.halfLife(.easy)) hodin po lehkém tréninku, za \(n.halfLife(.moderate)) hodin po středním a za \(n.halfLife(.hard)) hodin po těžkém; rychlý běh a zrychlení mizí pomaleji (\(n.mechanicalHalfLife) hodin). Od \(n.lightPercent) % je dnešní doporučení nejvýš lehké, od \(n.recoveryPercent) % regenerační den, pokud nejsou všechny ukazatele připravenosti v normálu. Po \(FatigueCalibration.minimumCheckIns) ranních dotaznících po tréninku si aplikace rychlost tvého zotavení přizpůsobí podle tvých odpovědí.",
                whatToDo: "Podle ní rozvrhni těžké tréninky: po dvou těžkých dnech nech únavu odeznít lehkým dnem. Vyplňuj ranní dotazník, ať se aplikace naučí, jak rychle se zotavuješ.",
                limits: "Časy zotavení pocházejí ze studií, většinou trénovaných a profesionálních hráčů, ne z tvého těla, dokud se aplikace nepoučí z tvých dotazníků. Trénink bez hodinek a tréninky bez hodnocení tě ukážou čerstvějšího, než jsi. Popisuje únavu; zranění nepředpovídá.",
                evidence: "Střední pro to, jak dlouho zotavení trvá; slabé pro přesné časy a prahy, které jsou výchozími hodnotami aplikace."
            ),
            MetricExplanation(
                id: "hardDays",
                title: "Těžké dny",
                summary: "Jak tvrdý byl tvůj týden, počítáno zvlášť od toho, kolik jsi trénoval.",
                what: "Den je těžký, když v něm byl zápas na \(Int(HardDays.matchMinutes)) minut a víc, trénink s námahou \(HardDays.hardEffort) a víc trvající aspoň \(Int(HardDays.hardEffortMinutes)) minut, nebo zátěž dne aspoň \(n.matchSharePercent) % tvého běžného zápasu. Počítá i \(Int(HardDays.heartRateHardMinutes)) a více těžkých minut podle tepu, s hodnocením námahy i bez něj.",
                why: "Čtyři lehké tréninky můžou dát stejnou zátěž jako dva těžké, ale neunaví tě stejně a neudrží ti rychlost a kondici stejně. Aplikace proto vede dvě počítadla: zátěž pro to, kolik, a těžké dny pro to, jak tvrdě.",
                howItWorks: "Těžké dny za sebou: od \(limits.light) je dnešní doporučení nejvýš lehké, od \(limits.recovery) je čas na den volna. Tyto hranice vycházejí z modelu zbývající únavy, takže se oba nikdy nerozcházejí, a posunou se o den, až se aplikace naučí, jak rychle se zotavuješ. V den týmového tréninku ti aplikace nikdy neřekne, ať ho vynecháš: řekne, jak tvrdě tam jít a jestli přidat doplňky.",
                whatToDo: "Těžké dny ať jsou těžké a lehké lehké. Když trenér dá těžký trénink v den, kdy aplikace radí lehce, trénuj, ale vynech nejtěžší cvičení a doplňky.",
                limits: "Pravidlo jako „po třech těžkých dnech volno“ žádná studie v amatérském fotbale neověřila; je to opatrná výchozí hodnota z výzkumu zotavení. Zápasy a tréninky, které jsi nenahrál, se nepočítají.",
                evidence: "Střední pro to, že na únavu a kondici má intenzita větší vliv než objem; slabé pro přesnou definici a hranice, které jsou výchozími hodnotami aplikace."
            ),
        ]
    }
}
