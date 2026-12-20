import Foundation

/// Genitive after "z 7": "4 z 7 dni", "0 z 1 meczu".
private func ofUnit(_ n: Int, _ unit: AchievementUnit) -> String {
    let one = n == 1
    return switch unit {
    case .days: one ? "dnia" : "dni"
    case .weeks: one ? "tygodnia" : "tygodni"
    case .nights: "nocy"
    case .sessions: one ? "treningu" : "treningów"
    case .kilometres: "km"
    case .mornings: one ? "poranka" : "poranków"
    case .matches: one ? "meczu" : "meczów"
    case .pitches: one ? "boiska" : "boisk"
    case .seasons: one ? "sezonu" : "sezonów"
    case .tests: one ? "testu" : "testów"
    case .friends: one ? "znajomego" : "znajomych"
    case .challenges: one ? "wyzwania" : "wyzwań"
    }
}

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    switch unit {
    case .days: slavicPlural(n, one: "dzień", few: "dni", many: "dni")
    case .weeks: slavicPlural(n, one: "tydzień", few: "tygodnie", many: "tygodni")
    case .nights: slavicPlural(n, one: "noc", few: "noce", many: "nocy")
    case .sessions: slavicPlural(n, one: "trening", few: "treningi", many: "treningów")
    case .kilometres: "km"
    case .mornings: slavicPlural(n, one: "poranek", few: "poranki", many: "poranków")
    case .matches: slavicPlural(n, one: "mecz", few: "mecze", many: "meczów")
    case .pitches: slavicPlural(n, one: "boisko", few: "boiska", many: "boisk")
    case .seasons: slavicPlural(n, one: "sezon", few: "sezony", many: "sezonów")
    case .tests: slavicPlural(n, one: "test", few: "testy", many: "testów")
    case .friends: slavicPlural(n, one: "znajomy", few: "znajomych", many: "znajomych")
    case .challenges: slavicPlural(n, one: "wyzwanie", few: "wyzwania", many: "wyzwań")
    }
}

private func quantity(_ n: Int, _ u: AchievementUnit) -> String { "\(n) \(unit(n, u))" }

extension MotivationStrings {
    static let pl = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Tydzień z ankietą"
            case .checkIn4Weeks: "Miesiąc z ankietą"
            case .warmUp4: "Nawyk FIFA 11+"
            case .activeWeeks4: "Każdy tydzień"
            case .activeWeeks12: "Rytm sezonu"
            case .sleep7: "Tydzień snu"
            case .firstMatch: "Pierwszy mecz"
            case .firstCheckIn: "Pierwsza ankieta"
            case .firstWarmUp: "Pierwsza FIFA 11+"
            case .firstPitch: "Własne boisko"
            case .firstHRV: "Pierwszy poranny pomiar HRV"
            case .wholePitch: "Całe boisko"
            case .fullMonth: "Pełny miesiąc"
            case .returns: "Powroty"
            case .communityJoined: "W społeczności"
            case .firstFriend: "Pierwszy znajomy"
            case .competitionComparison: "W swoich rozgrywkach"
            case .topSpeed: "Rekord prędkości"
            case .longestSprint: "Rekord sprintu"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Wypełnij poranną ankietę 7 dni z rzędu."
            case .checkIn4Weeks: "Wypełnij poranną ankietę co najmniej 5 dni w tygodniu, 4 tygodnie z rzędu."
            case .warmUp4: "Rób rozgrzewkę FIFA 11+ dwa razy w tygodniu, 4 tygodnie z rzędu."
            case .activeWeeks4: "Zapisz co najmniej jeden trening w każdym tygodniu, 4 tygodnie z rzędu."
            case .activeWeeks12: "Zapisz co najmniej jeden trening w każdym tygodniu, 12 tygodni z rzędu."
            case .sleep7: "Śpij 7 godzin lub dłużej, 7 nocy z rzędu."
            case .firstMatch: "Zapisz swój pierwszy mecz."
            case .firstCheckIn: "Wypełnij swoją pierwszą poranną ankietę."
            case .firstWarmUp: "Zrób po raz pierwszy rozgrzewkę FIFA 11+."
            case .firstPitch: "Pozwól aplikacji znaleźć twoje pierwsze boisko albo je zaznacz."
            case .firstHRV: "Zmierz po raz pierwszy poranne HRV."
            case .wholePitch: "Spędź w jednym treningu co najmniej 30 s w każdej z dziewięciu stref boiska (na zapisanym boisku)."
            case .fullMonth: "Ukończ wszystkie wyzwania jednego miesiąca."
            case .returns: "Liczy każdą jednostkę zapisaną po 14 dniach lub więcej bez jednostki. Nie ma tu nic do osiągnięcia, tylko się liczy."
            case .communityJoined: "Dzielisz się z innymi zawodnikami w społeczności."
            case .firstFriend: "Obserwuj znajomego albo pozwól mu obserwować ciebie."
            case .competitionComparison: "Pojaw się w porównaniu swoich rozgrywek."
            case .topSpeed: "Przychodzi sam, gdy trening pobije twoją prędkość maksymalną o około 1 km/h (po 5 treningach). To nigdy nie jest cel."
            case .longestSprint: "Przychodzi sam, gdy trening pobije twój najdłuższy sprint o 5 m (po 5 treningach). To nigdy nie jest cel."
            }
        },
        category: { category in
            switch category {
            case .streak: "Serie"
            case .milestone: "Kamienie milowe"
            case .community: "Społeczność"
            case .personalBest: "Rekordy osobiste"
            }
        },
        progress: { done, target, u in "\(done) z \(target) \(ofUnit(target, u))" },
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
        zonesOutside: { "Nie liczono \($0) min poza boiskiem." },

        ladderTitle: { kind in
            switch kind {
            case .sessions: "Treningi"
            case .matches: "Mecze"
            case .distance: "Dystans"
            case .activeWeeks: "Aktywne tygodnie"
            case .seasons: "Sezony"
            case .pitches: "Boiska"
            case .checkIns: "Ankiety poranne"
            case .warmUps: "FIFA 11+"
            case .ratedSessions: "Ocenione treningi"
            case .matchNotes: "Dziennik meczowy"
            case .hrvMornings: "Poranne HRV"
            case .challenges: "Wyzwania miesięczne"
            case .goodNights: "Sen 7 h+"
            case .mobility: "Mobilność"
            case .recoveryAfterMatches: "Regeneracja po meczu"
            case .guidedWeeks: "Treningi z prowadzeniem"
            case .fitnessTests: "Testy wydolności"
            case .friends: "Znajomi"
            }
        },
        ladderRule: { kind in
            switch kind {
            case .sessions: "Liczy się każdy zapisany trening i mecz."
            case .matches: "Liczy się każdy zapisany mecz."
            case .distance: "Dystans wszystkich zapisanych treningów, sumowany na zawsze."
            case .activeWeeks: "Każdy tydzień z co najmniej jednym zapisanym treningiem. Opuszczony tydzień niczego nie odbiera."
            case .seasons: "Każdy sezon (od lipca do czerwca) z treningami w 8 różnych tygodniach."
            case .pitches: "Każde zapisane boisko, na którym masz trening."
            case .checkIns: "Każdy poranek z wypełnioną ankietą."
            case .warmUps: "Każdy dzień z rozgrzewką FIFA 11+."
            case .ratedSessions: "Każdy trening z ocenionym wysiłkiem."
            case .matchNotes: "Każdy mecz z wpisem w dzienniku."
            case .hrvMornings: "Każdy poranny pomiar HRV."
            case .challenges: "Każde ukończone wyzwanie miesięczne."
            case .goodNights: "Każda noc z 7 godzinami snu lub więcej."
            case .mobility: "Każdy dzień z mobilnością."
            case .recoveryAfterMatches: "Każdy mecz, po którym w ciągu 2 dni przychodzi coś lekkiego: mobilność, spokojny bieg, pływanie lub rower."
            case .guidedWeeks: "Każdy tydzień z ukończonym treningiem z prowadzeniem albo serią mobilności lub jogi dłuższą niż 10 minut. Wystarczy jeden w tygodniu."
            case .fitnessTests: "Każdy test wydolności lub test z kamerą co najmniej 3 tygodnie po poprzednim. Liczą się testy, nie wyniki."
            case .friends: "Każdy znajomy, którego obserwujesz lub który obserwuje ciebie."
            }
        },
        ladderGroup: { group in
            switch group {
            case .football: "Piłka"
            case .habits: "Nawyki"
            case .recovery: "Regeneracja"
            case .extras: "Dodatkowe"
            case .community: "Społeczność"
            }
        },
        tier: { level in
            switch level {
            case ...1: "Brąz"
            case 2: "Srebro"
            case 3: "Złoto"
            case 4: "Platyna"
            default: "Poziom \(level)"
            }
        },
        amount: quantity,
        nextTier: { "Następnie: \($0)" },
        newLevel: "Nowy poziom",
        levelsHeading: "Poziomy",
        levelsNote: "Poziomy nigdy się nie kończą ani nie zerują: liczy się każdy trening, poranek i noc.",

        challengeTitle: { kind in
            switch kind {
            case .checkIns: "Poranne ankiety"
            case .hrvMornings: "Poranne HRV"
            case .goodNights: "Noce po 7 godzin"
            case .mobility: "Mobilność"
            case .recoveryAfterMatches: "Regeneracja po meczach"
            case .restWeeks: "Dzień odpoczynku co tydzień"
            case .warmUpWeeks: "FIFA 11+ dwa razy w tygodniu"
            case .ratedSessions: "Oceniaj treningi"
            case .matchNotes: "Dziennik meczowy"
            }
        },
        challengeRule: { kind, n in
            switch kind {
            case .checkIns: "Wypełniaj poranną ankietę. Cel: \(quantity(n, .mornings)) w tym miesiącu."
            case .hrvMornings: "Mierz poranne HRV. Cel: \(quantity(n, .mornings)) w tym miesiącu."
            case .goodNights: "Śpij 7 godzin lub dłużej. Cel: \(quantity(n, .nights)) w tym miesiącu."
            case .mobility: "Rób ćwiczenia mobilności. Cel: \(quantity(n, .days)) w tym miesiącu."
            case .recoveryAfterMatches: "Po meczu zrób w ciągu 2 dni coś lekkiego: mobilność, spokojny bieg, pływanie lub rower. Cel: \(quantity(n, .matches))."
            case .restWeeks: "Zostaw co najmniej jeden dzień bez treningu w każdym tygodniu (mobilność jest OK). Cel: \(quantity(n, .weeks))."
            case .warmUpWeeks: "Rób rozgrzewkę FIFA 11+ dwa razy w tygodniu. Cel: \(quantity(n, .weeks))."
            case .ratedSessions: "Oceniaj wysiłek swoich treningów. Cel: \(quantity(n, .sessions))."
            case .matchNotes: "Wypełnij dziennik meczowy po meczu. Cel: \(quantity(n, .matches))."
            }
        },
        challengesHeading: "Wyzwania tego miesiąca",
        daysLeft: { n in "\(slavicPlural(n, one: "Został", few: "Zostały", many: "Zostało")) \(quantity(n, .days))" },
        pausedNote: { "Dostosowano: \(quantity($0, .days)) choroby, bólu lub przerwy." },
        challengeComplete: "Wyzwanie ukończone",
        challengeDone: "Ukończone",
        monthResult: { done, total in "Ukończone: \(done) z \(total)" },
        pastMonths: "Poprzednie miesiące",
        noPastMonths: "Tu pojawią się zakończone miesiące.",

        earnedTotal: { "Zdobyte: \($0)" },
        principle: "Odznaki, niekończące się poziomy i wyzwania miesięczne nagradzają podstawy: obecność, sen, ankietę, rozgrzewkę i regenerację. Żadne nie wymaga cięższego treningu.",
        streakPauseNote: "Dni choroby, zapisanego bólu lub przerwy nigdy nie przerywają serii: są pomijane."
    )
}
