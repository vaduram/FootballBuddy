import Foundation

private func nights(_ n: Int) -> String { "\(n) \(slavicPlural(n, one: "noc", few: "noce", many: "nocy"))" }
private func nightsGenitive(_ n: Int) -> String { "\(n) nocy" }
private func sessions(_ n: Int) -> String { "\(n) \(slavicPlural(n, one: "trening", few: "treningi", many: "treningów"))" }

extension DayPlanStrings {
    static let pl = DayPlanStrings(
        clock: { hour, minute in "\(hour):\(minute < 10 ? "0" : "")\(minute)" },

        targetRange: { "Obciążenie dziś \($0)–\($1)" },
        targetRest: { "Odpoczynek albo obciążenie do \($0)" },
        targetHint: { "na przykład \($0) min przy wysiłku \($1)–\($2)" },
        targetRestHint: { "albo do \($0) min bardzo lekko (wysiłek 1–2)" },
        basisSameDay: { "Według Twojego zwykłego obciążenia w taki dzień (\(sessions($0)))." },
        basisUsual: { "Według Twojego zwykłego treningu (\(sessions($0)) w 6 tygodni)." },
        basisTypical: "Wartości orientacyjne, dopóki nie ocenisz wysiłku co najmniej 3 treningów.",
        targetLowered: "Kilka wskaźników odbiega od normy, dlatego tylko dolna połowa.",
        outcomeOnTarget: { "Dzisiejsze obciążenie \($0): w celu." },
        outcomeOver: { "Dzisiejsze obciążenie \($0): powyżej dzisiejszego celu." },
        outcomeUnder: { "Dzisiejsze obciążenie \($0): poniżej dzisiejszego celu." },
        outcomeNeedsEffort: "Oceń dzisiejszy wysiłek, żeby porównać go z celem.",

        bedtimeHeadline: { "W łóżku do \($0)" },
        bedtimeDetail: { "\($0) snu, zanim wstaniesz o \($1)" },
        bedtimeMatch: { opponent, kickoff in
            "Jutro mecz" + (kickoff.map { " o \($0)" } ?? "") + " z \(opponent): dziś 30 minut wcześniej."
        },
        wakeForKickoff: "Pobudka 3 godziny przed rozpoczęciem meczu.",
        needGoodNights: { "Twoją potrzebę snu liczę z \(nightsGenitive($0)), po których sen miał ocenę 4 lub 5." },
        needAllNights: { "Twoją potrzebę snu liczę z Twojego zwykłego snu (\(nights($0))). Ocena snu w porannej ankiecie ją doprecyzuje." },
        needTypical: "8 godzin snu, dopóki zegarek nie zapisze tygodnia Twoich nocy.",
        needFloor: "Nigdy mniej niż 7 godzin: według konsensusu o śnie sportowców mniej to za mało.",
        wakeUsual: { "Pobudka według Twoich ostatnich \($0) podobnych poranków." },
        wakeTypical: "Pobudka o 7:00, dopóki zegarek nie pozna Twoich poranków.",
        shortfall: { "Przez ostatnie 3 noce do Twojej potrzeby brakowało \($0): wcześniejszy wieczór pomoże nadrobić." },
        reminderTitle: "Wkrótce pora spać",
        reminderBody: { "W łóżku do \($0), żeby przespać \($1)." },
        reminderMatchBody: { "Jutro mecz: w łóżku do \($0)." },

        statusHeadline: { "Ostatnie 4 tygodnie: \($0)." },
        fragLoadRising: "obciążenie rośnie",
        fragLoadSteady: "obciążenie stabilne",
        fragLoadFalling: "obciążenie spada",
        fragFitnessLower: { "tętno przy \($0) km/h niższe" },
        fragFitnessHigher: { "tętno przy \($0) km/h wyższe" },
        fragFitnessSame: { "tętno przy \($0) km/h bez zmian" },
        fragSessions: { "\($0) treningu tygodniowo" },
        fragLearning: "trend pojawi się po 8 tygodniach treningów",
        detailLoad: { "Obciążenie na tydzień \($0), 4 tygodnie wcześniej \($1)." },
        detailLoadNoHistory: { "Obciążenie na tydzień \($0)." },
        detailFitness: { "Tętno przy \($0) km/h: \($1) → \($2) ud./min. Niższe przy tej samej prędkości zwykle oznacza lepszą formę." },
        statusNote: "Opis Twoich ostatnich tygodni, nie ostrzeżenie ani prognoza.",

        habitTitleAlcohol: "Alkohol",
        habitTitleCaffeine: "Kofeina po 14:00",
        habitTitleStress: "Stres poza piłką",
        condAlcohol: "po alkoholu",
        condNoAlcohol: "bez",
        condCaffeine: "po późnej kofeinie",
        condNoCaffeine: "bez",
        condStressHigh: "w stresujące dni",
        condStressLow: "w spokojne dni",
        metricSleep: "Sen",
        metricSleepQuality: "Jakość snu",
        habitGroup: { "\($0) \($1) (\(nights($2)))" },
        habitLine: { "\($0): \($1), \($2)." },
        habitSame: "Na razie brak wyraźnej różnicy w Twoich danych.",
        habitNeedMore: { "Na razie za mało nocy: co najmniej 4 z i 4 bez (teraz \($0) i \($1))." },
        habitNote: "Wzorce w Twoich własnych danych, nie dowód przyczyny. Twoje odpowiedzi zostają na Twoim iPhonie i w Twoich kopiach zapasowych; nigdzie nie są wysyłane.",
        ofFive: { "\($0) z 5" }
    )
}
