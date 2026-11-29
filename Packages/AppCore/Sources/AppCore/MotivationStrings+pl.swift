import Foundation

/// Genitive plural after "z 7": "4 z 7 dni".
private func ofUnit(_ unit: AchievementUnit) -> String {
    switch unit {
    case .days: "dni"
    case .weeks: "tygodni"
    case .nights: "nocy"
    case .sessions: "treningów"
    case .kilometres: "km"
    }
}

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    switch unit {
    case .days: slavicPlural(n, one: "dzień", few: "dni", many: "dni")
    case .weeks: slavicPlural(n, one: "tydzień", few: "tygodnie", many: "tygodni")
    case .nights: slavicPlural(n, one: "noc", few: "noce", many: "nocy")
    case .sessions: slavicPlural(n, one: "trening", few: "treningi", many: "treningów")
    case .kilometres: "km"
    }
}

extension MotivationStrings {
    static let pl = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Tydzień z ankietą"
            case .checkIn30: "Miesiąc z ankietą"
            case .warmUp4: "Nawyk FIFA 11+"
            case .activeWeeks4: "Każdy tydzień"
            case .activeWeeks12: "Rytm sezonu"
            case .sleep7: "Tydzień snu"
            case .firstMatch: "Pierwszy mecz"
            case .sessions10: "10 treningów"
            case .sessions50: "50 treningów"
            case .sessions100: "100 treningów"
            case .distance100: "100 km"
            case .distance500: "500 km"
            case .firstPitch: "Własne boisko"
            case .firstHRV: "Pierwszy poranny pomiar HRV"
            case .topSpeed: "Rekord prędkości"
            case .longestSprint: "Rekord sprintu"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Wypełnij poranną ankietę 7 dni z rzędu."
            case .checkIn30: "Wypełnij poranną ankietę 30 dni z rzędu."
            case .warmUp4: "Rób rozgrzewkę FIFA 11+ dwa razy w tygodniu, 4 tygodnie z rzędu."
            case .activeWeeks4: "Zapisz co najmniej jeden trening w każdym tygodniu, 4 tygodnie z rzędu."
            case .activeWeeks12: "Zapisz co najmniej jeden trening w każdym tygodniu, 12 tygodni z rzędu."
            case .sleep7: "Śpij 7 godzin lub dłużej, 7 nocy z rzędu."
            case .firstMatch: "Zapisz swój pierwszy mecz."
            case .sessions10: "Zapisz 10 treningów."
            case .sessions50: "Zapisz 50 treningów."
            case .sessions100: "Zapisz 100 treningów."
            case .distance100: "Przebiegnij 100 km w zapisanych treningach."
            case .distance500: "Przebiegnij 500 km w zapisanych treningach."
            case .firstPitch: "Pozwól aplikacji znaleźć twoje pierwsze boisko albo je zaznacz."
            case .firstHRV: "Zmierz po raz pierwszy poranne HRV."
            case .topSpeed: "Pobij swoją prędkość maksymalną o około 1 km/h, gdy masz już 5 treningów."
            case .longestSprint: "Pobij swój najdłuższy sprint o 5 m, gdy masz już 5 treningów."
            }
        },
        category: { category in
            switch category {
            case .streak: "Serie"
            case .milestone: "Kamienie milowe"
            case .personalBest: "Rekordy osobiste"
            }
        },
        progress: { done, target, u in "\(done) z \(target) \(ofUnit(u))" },
        streakNow: { n, u in "Obecna seria: \(n) \(unit(n, u))" },
        bestSoFar: { "Dotychczasowy rekord: \($0)" },
        unlocked: "Nowa odznaka",
        newBest: "Nowy rekord osobisty",

        third: { third in
            switch third {
            case .defensive: "Tercja obronna"
            case .middle: "Tercja środkowa"
            case .attacking: "Tercja ataku"
            }
        },
        channel: { channel in
            switch channel {
            case .left: "Lewa"
            case .centre: "Środek"
            case .right: "Prawa"
            }
        },
        zoneSentence: { percent, third, side, distance in
            let zone = switch third {
            case .defensive: "tercję obronną"
            case .middle: "tercję środkową"
            case .attacking: "tercję ataku"
            }
            let lean = switch side {
            case .left: "częściej po lewej stronie"
            case .right: "częściej po prawej stronie"
            case .even: "równomiernie na całej szerokości"
            }
            return "\(percent) % \(distance ? "dystansu" : "czasu") przypadło na \(zone), \(lean)."
        },
        zonesEstimated: "Boisko oszacowano na podstawie twojego śladu, więc strefy są przybliżone.",
        zonesOutside: { "Nie liczono \($0) min poza boiskiem." }
    )
}
