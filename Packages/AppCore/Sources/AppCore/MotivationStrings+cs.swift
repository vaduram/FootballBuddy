import Foundation

/// Genitive plural after "z 7": "4 ze 7 dní".
private func ofUnit(_ unit: AchievementUnit) -> String {
    switch unit {
    case .days: "dní"
    case .weeks: "týdnů"
    case .nights: "nocí"
    case .sessions: "jednotek"
    case .kilometres: "km"
    }
}

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    switch unit {
    case .days: czechPlural(n, one: "den", few: "dny", many: "dní")
    case .weeks: czechPlural(n, one: "týden", few: "týdny", many: "týdnů")
    case .nights: czechPlural(n, one: "noc", few: "noci", many: "nocí")
    case .sessions: czechPlural(n, one: "jednotka", few: "jednotky", many: "jednotek")
    case .kilometres: "km"
    }
}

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
            case .checkIn30: "Měsíc s dotazníkem"
            case .warmUp4: "Návyk FIFA 11+"
            case .activeWeeks4: "Každý týden"
            case .activeWeeks12: "Rytmus sezóny"
            case .sleep7: "Týden spánku"
            case .firstMatch: "První zápas"
            case .sessions10: "10 jednotek"
            case .sessions50: "50 jednotek"
            case .sessions100: "100 jednotek"
            case .distance100: "100 km"
            case .distance500: "500 km"
            case .firstPitch: "Domácí hřiště"
            case .firstHRV: "První ranní HRV"
            case .topSpeed: "Rekord v rychlosti"
            case .longestSprint: "Rekord ve sprintu"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Vyplň ranní dotazník 7 dní po sobě."
            case .checkIn30: "Vyplň ranní dotazník 30 dní po sobě."
            case .warmUp4: "Udělej rozcvičku FIFA 11+ dvakrát týdně, 4 týdny po sobě."
            case .activeWeeks4: "Zaznamenej aspoň jednu jednotku každý týden, 4 týdny po sobě."
            case .activeWeeks12: "Zaznamenej aspoň jednu jednotku každý týden, 12 týdnů po sobě."
            case .sleep7: "Spi 7 hodin a víc, 7 nocí po sobě."
            case .firstMatch: "Zaznamenej svůj první zápas."
            case .sessions10: "Zaznamenej 10 jednotek."
            case .sessions50: "Zaznamenej 50 jednotek."
            case .sessions100: "Zaznamenej 100 jednotek."
            case .distance100: "Naběhej v zaznamenaných jednotkách 100 km."
            case .distance500: "Naběhej v zaznamenaných jednotkách 500 km."
            case .firstPitch: "Nech aplikaci najít své první hřiště, nebo ho označ."
            case .firstHRV: "Změř si poprvé ranní HRV."
            case .topSpeed: "Překonej svou nejvyšší rychlost zhruba o 1 km/h, jakmile máš 5 jednotek."
            case .longestSprint: "Překonej svůj nejdelší sprint o 5 m, jakmile máš 5 jednotek."
            }
        },
        category: { category in
            switch category {
            case .streak: "Série"
            case .milestone: "Milníky"
            case .personalBest: "Osobní rekordy"
            }
        },
        progress: { done, target, u in "\(done) \(czechFrom(target)) \(target) \(ofUnit(u))" },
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
        zonesOutside: { "\($0) min mimo hřiště se nepočítá." }
    )
}
