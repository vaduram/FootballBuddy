import Foundation

/// Genitive after "z 7": "4 ze 7 dní", "0 z 1 zápasu".
private func ofUnit(_ n: Int, _ unit: AchievementUnit) -> String {
    let one = n == 1
    return switch unit {
    case .days, .mornings: one ? "dne" : "dní"
    case .weeks: one ? "týdne" : "týdnů"
    case .nights: one ? "noci" : "nocí"
    case .sessions: one ? "jednotky" : "jednotek"
    case .kilometres: "km"
    case .matches: one ? "zápasu" : "zápasů"
    case .pitches: one ? "hřiště" : "hřišť"
    case .seasons: one ? "sezóny" : "sezón"
    case .tests: one ? "testu" : "testů"
    case .friends: one ? "kamaráda" : "kamarádů"
    case .challenges: one ? "výzvy" : "výzev"
    }
}

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    switch unit {
    case .days, .mornings: czechPlural(n, one: "den", few: "dny", many: "dní")
    case .weeks: czechPlural(n, one: "týden", few: "týdny", many: "týdnů")
    case .nights: czechPlural(n, one: "noc", few: "noci", many: "nocí")
    case .sessions: czechPlural(n, one: "jednotka", few: "jednotky", many: "jednotek")
    case .kilometres: "km"
    case .matches: czechPlural(n, one: "zápas", few: "zápasy", many: "zápasů")
    case .pitches: czechPlural(n, one: "hřiště", few: "hřiště", many: "hřišť")
    case .seasons: czechPlural(n, one: "sezóna", few: "sezóny", many: "sezón")
    case .tests: czechPlural(n, one: "test", few: "testy", many: "testů")
    case .friends: czechPlural(n, one: "kamarád", few: "kamarádi", many: "kamarádů")
    case .challenges: czechPlural(n, one: "výzva", few: "výzvy", many: "výzev")
    }
}

private func quantity(_ n: Int, _ u: AchievementUnit) -> String { "\(n) \(unit(n, u))" }

/// "ze" before numbers spoken with a consonant cluster (dvou, tří, čtyř, sedmi, sta…), else "z".
func czechFrom(_ n: Int) -> String {
    let leading: Int
    switch n {
    case ..<10: leading = n
    case 10..<20: return [13, 14, 17].contains(n) ? "ze" : "z"
    case 20..<100: leading = n / 10
    case 100..<200: return "ze"
    case 200..<1000: leading = n / 100
    default: return "z"
    }
    return [2, 3, 4, 7].contains(leading) ? "ze" : "z"
}

extension MotivationStrings {
    static let cs = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Týden s dotazníkem"
            case .checkIn4Weeks: "Měsíc s dotazníkem"
            case .warmUp4: "Návyk FIFA 11+"
            case .activeWeeks4: "Každý týden"
            case .activeWeeks12: "Rytmus sezóny"
            case .sleep7: "Týden spánku"
            case .firstMatch: "První zápas"
            case .firstCheckIn: "První dotazník"
            case .firstWarmUp: "První FIFA 11+"
            case .firstPitch: "Domácí hřiště"
            case .firstHRV: "První ranní HRV"
            case .wholePitch: "Celé hřiště"
            case .fullMonth: "Celý měsíc"
            case .returns: "Návraty"
            case .communityJoined: "Člen komunity"
            case .firstFriend: "První kamarád"
            case .competitionComparison: "Ve své soutěži"
            case .topSpeed: "Rekord v rychlosti"
            case .longestSprint: "Rekord ve sprintu"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Vyplň ranní dotazník 7 dní po sobě."
            case .checkIn4Weeks: "Vyplň ranní dotazník alespoň 5 dní v týdnu, 4 týdny po sobě."
            case .warmUp4: "Udělej rozcvičku FIFA 11+ dvakrát týdně, 4 týdny po sobě."
            case .activeWeeks4: "Zaznamenej aspoň jednu jednotku každý týden, 4 týdny po sobě."
            case .activeWeeks12: "Zaznamenej aspoň jednu jednotku každý týden, 12 týdnů po sobě."
            case .sleep7: "Spi 7 hodin a víc, 7 nocí po sobě."
            case .firstMatch: "Zaznamenej svůj první zápas."
            case .firstCheckIn: "Vyplň svůj první ranní dotazník."
            case .firstWarmUp: "Udělej poprvé rozcvičku FIFA 11+."
            case .firstPitch: "Nech aplikaci najít své první hřiště, nebo ho označ."
            case .firstHRV: "Změř si poprvé ranní HRV."
            case .wholePitch: "Buď v jedné jednotce aspoň 30 s v každé z devíti zón hřiště (na uloženém hřišti)."
            case .fullMonth: "Splň všechny výzvy jednoho měsíce."
            case .returns: "Počítá každou jednotku, kterou zaznamenáš po 14 dnech nebo víc bez jednotky. Není co dosáhnout, jen se to počítá."
            case .communityJoined: "Sdílíš s ostatními hráči v komunitě."
            case .firstFriend: "Sleduj kamaráda, nebo ho nech sledovat tebe."
            case .competitionComparison: "Objev se ve srovnání své soutěže."
            case .topSpeed: "Přijde sám, když jednotka překoná tvou nejvyšší rychlost zhruba o 1 km/h (po 5 jednotkách). Nikdy to není cíl."
            case .longestSprint: "Přijde sám, když jednotka překoná tvůj nejdelší sprint o 5 m (po 5 jednotkách). Nikdy to není cíl."
            }
        },
        category: { category in
            switch category {
            case .streak: "Série"
            case .milestone: "Milníky"
            case .community: "Komunita"
            case .personalBest: "Osobní rekordy"
            }
        },
        progress: { done, target, u in "\(done) \(czechFrom(target)) \(target) \(ofUnit(target, u))" },
        streakNow: { n, u in "Aktuální série: \(n) \(unit(n, u))" },
        bestSoFar: { "Zatím nejlepší: \($0)" },
        unlocked: "Nový odznak",
        newBest: "Nový osobní rekord",

        third: { third in
            switch third {
            case .defensive: "Obranná třetina"
            case .middle: "Střední třetina"
            case .attacking: "Útočná třetina"
            }
        },
        channel: { channel in
            switch channel {
            case .left: "Vlevo"
            case .centre: "Střed"
            case .right: "Vpravo"
            }
        },
        zoneSentence: { percent, third, side, distance in
            let zone = switch third {
            case .defensive: "obrannou třetinu"
            case .middle: "střední třetinu"
            case .attacking: "útočnou třetinu"
            }
            let lean = switch side {
            case .left: "víc vlevo"
            case .right: "víc vpravo"
            case .even: "rovnoměrně po celé šířce"
            }
            return "\(percent) % \(distance ? "vzdálenosti" : "času") připadá na \(zone), \(lean)."
        },
        zonesEstimated: "Obrys hřiště je odhadnutý z tvé stopy, zóny jsou proto jen přibližné.",
        zonesOutside: { "\($0) min mimo hřiště se nepočítá." },

        ladderTitle: { kind in
            switch kind {
            case .sessions: "Jednotky"
            case .matches: "Zápasy"
            case .distance: "Vzdálenost"
            case .activeWeeks: "Aktivní týdny"
            case .seasons: "Sezóny"
            case .pitches: "Hřiště"
            case .checkIns: "Ranní dotazníky"
            case .warmUps: "FIFA 11+"
            case .ratedSessions: "Ohodnocené jednotky"
            case .matchNotes: "Zápasový deník"
            case .hrvMornings: "Ranní HRV"
            case .challenges: "Měsíční výzvy"
            case .goodNights: "Spánek 7 h+"
            case .mobility: "Mobilita"
            case .recoveryAfterMatches: "Regenerace po zápase"
            case .guidedWeeks: "Vedené tréninky"
            case .fitnessTests: "Kondiční testy"
            case .friends: "Kamarádi"
            }
        },
        ladderRule: { kind in
            switch kind {
            case .sessions: "Počítá se každý zaznamenaný trénink i zápas."
            case .matches: "Počítá se každý zaznamenaný zápas."
            case .distance: "Vzdálenost všech zaznamenaných jednotek, sčítá se napořád."
            case .activeWeeks: "Každý týden aspoň s jednou zaznamenanou jednotkou. Vynechaný týden nic nebere."
            case .seasons: "Každá sezóna (červenec až červen) s jednotkami v 8 různých týdnech."
            case .pitches: "Každé uložené hřiště, kde máš zaznamenanou jednotku."
            case .checkIns: "Každé ráno s vyplněným dotazníkem."
            case .warmUps: "Každý den s rozcvičkou FIFA 11+."
            case .ratedSessions: "Každá jednotka s ohodnocenou náročností."
            case .matchNotes: "Každý zápas se zápisem v deníku."
            case .hrvMornings: "Každé ranní měření HRV."
            case .challenges: "Každá splněná měsíční výzva."
            case .goodNights: "Každá noc se 7 a více hodinami spánku."
            case .mobility: "Každý den s mobilitou."
            case .recoveryAfterMatches: "Každý zápas, po kterém do 2 dnů přijde něco lehkého: mobilita, volný běh, plavání nebo kolo."
            case .guidedWeeks: "Každý týden s dokončeným vedeným tréninkem nebo sestavou mobility či jógy delší než 10 minut. Stačí jeden týdně."
            case .fitnessTests: "Každý kondiční nebo kamerový test aspoň 3 týdny po předchozím. Počítají se testy, ne výsledky."
            case .friends: "Každý kamarád, kterého sleduješ nebo který sleduje tebe."
            }
        },
        ladderGroup: { group in
            switch group {
            case .football: "Fotbal"
            case .habits: "Návyky"
            case .recovery: "Regenerace"
            case .extras: "Navíc"
            case .community: "Komunita"
            }
        },
        tier: { level in
            switch level {
            case ...1: "Bronz"
            case 2: "Stříbro"
            case 3: "Zlato"
            case 4: "Platina"
            default: "Úroveň \(level)"
            }
        },
        amount: quantity,
        nextTier: { "Další: \($0)" },
        newLevel: "Nová úroveň",
        levelsHeading: "Úrovně",
        levelsNote: "Úrovně nikdy nekončí a nenulují se: počítá se každá jednotka, ráno i noc.",

        challengeTitle: { kind in
            switch kind {
            case .checkIns: "Ranní dotazníky"
            case .hrvMornings: "Ranní HRV"
            case .goodNights: "Noci se 7 hodinami"
            case .mobility: "Mobilita"
            case .recoveryAfterMatches: "Regenerace po zápase"
            case .restWeeks: "Volný den každý týden"
            case .warmUpWeeks: "FIFA 11+ dvakrát týdně"
            case .ratedSessions: "Hodnoť jednotky"
            case .matchNotes: "Zápasový deník"
            }
        },
        challengeRule: { kind, n in
            switch kind {
            case .checkIns: "Vyplň ranní dotazník \(quantity(n, .mornings)) tohoto měsíce."
            case .hrvMornings: "Změř si ranní HRV \(quantity(n, .mornings)) tohoto měsíce."
            case .goodNights: "Spi aspoň 7 hodin \(quantity(n, .nights)) tohoto měsíce."
            case .mobility: "Zařaď mobilitu \(quantity(n, .days)) tohoto měsíce."
            case .recoveryAfterMatches: "Do 2 dnů po zápase si dej něco lehkého: mobilitu, volný běh, plavání nebo kolo. Cíl: \(quantity(n, .matches))."
            case .restWeeks: "Nech si každý týden aspoň jeden den bez tréninku (mobilita nevadí). Cíl: \(quantity(n, .weeks))."
            case .warmUpWeeks: "Udělej rozcvičku FIFA 11+ dvakrát týdně. Cíl: \(quantity(n, .weeks))."
            case .ratedSessions: "Ohodnoť náročnost svých jednotek. Cíl: \(quantity(n, .sessions))."
            case .matchNotes: "Vyplň po zápase zápasový deník. Cíl: \(quantity(n, .matches))."
            }
        },
        challengesHeading: "Výzvy tohoto měsíce",
        daysLeft: { n in "\(czechPlural(n, one: "Zbývá", few: "Zbývají", many: "Zbývá")) \(quantity(n, .days))" },
        pausedNote: { "Upraveno: \(quantity($0, .days)) s nemocí, bolestí nebo pauzou." },
        challengeComplete: "Výzva splněna",
        challengeDone: "Splněno",
        monthResult: { done, total in "Splněno \(done) \(czechFrom(total)) \(total)" },
        pastMonths: "Minulé měsíce",
        noPastMonths: "Tady se objeví uzavřené měsíce.",

        earnedTotal: { "Získáno: \($0)" },
        principle: "Odznaky, nekonečné úrovně a měsíční výzvy odměňují základy: docházku, spánek, ranní dotazník, rozcvičku a regeneraci. Nic z toho po tobě nechce tvrdší trénink.",
        streakPauseNote: "Dny s nemocí, zapsanou bolestí nebo pauzou sérii nepřeruší: přeskočí se."
    )
}
