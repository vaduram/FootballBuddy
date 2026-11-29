import Foundation

extension WeekReviewStrings {
    static let pl = WeekReviewStrings(
        title: "Twój tydzień",
        note: "Twoje własne liczby na tle twoich zwykłych tygodni: opis treningu, nie werdykt.",
        sectionLoad: "Obciążenie",
        sectionSessions: "Mecze i treningi",
        sectionRecovery: "Gotowość i sen",
        sectionFitness: "Kondycja",
        sectionPlan: "Plan treningowy",
        sectionNextWeek: "Następny tydzień",
        sectionHighlights: "Wyróżnienia",

        hardDays: { "\($0) \(slavicPlural($0, one: "ciężki dzień", few: "ciężkie dni", many: "ciężkich dni")) w tym tygodniu" },
        fatigueTitle: "Poniedziałek rano",

        matches: "Mecze",
        trainings: "Treningi",
        minutes: "Minuty",
        distance: "Dystans",
        sprints: "Sprinty",
        topSpeed: "Prędkość maksymalna",
        accelerations: "Przyspieszenia",
        extrasDone: { "\($0) \(slavicPlural($0, one: "dodatek zrobiony", few: "dodatki zrobione", many: "dodatków zrobionych"))" },
        noSessions: "W tym tygodniu brak zapisanych treningów.",

        readinessMornings: "Gotowość rano",
        levelGreen: "Gotowy",
        levelOrange: "Zwolnij",
        levelRed: "Lekki dzień",
        levelUnknown: "Brak danych",
        sleepAverage: { "\($0) na noc średnio (\($1) \(slavicPlural($1, one: "noc", few: "noce", many: "nocy")))" },
        sleepUsual: { "zwykle \($0)" },
        sleepNone: "Brak danych o śnie w tym tygodniu.",

        gateMovesOn: { "Zrobiłeś \($0) % tygodnia planu i gotowość się utrzymała: w następnym tygodniu plan idzie dalej." },
        gateTooLittle: { "Tydzień planu osiągnął \($0) % (plan idzie dalej od \(PlanningNumbers.completionPercent) %): następny tydzień powtarza poziom." },
        gateRedDays: { "\($0) \(slavicPlural($0, one: "poranek", few: "poranki", many: "poranków")) z kilkoma sygnałami gotowości poza normą: następny tydzień powtarza poziom." },
        gateEffort: { "Treningi odczuwałeś na \($0) zamiast zwykłych \($1) na 10: następny tydzień powtarza poziom." },

        nextWeekEmpty: "Na następny tydzień nie ma meczu ani treningu drużyny.",
        matchNoOpponent: "Mecz",
        openWeekPlan: "Propozycje na każdy dzień",

        highlightTopSpeed: { "Nowa prędkość maksymalna: \($0)" },
        highlightLongestSprint: { "Najdłuższy sprint do tej pory: \($0)" },
        highlightPlan: "Tydzień planu zaliczony: plan idzie dalej",
        highlightActiveWeeks: { "\($0) \(slavicPlural($0, one: "tydzień", few: "tygodnie", many: "tygodni")) z rzędu z piłką" },
        highlightCheckIns: "Poranna ankieta każdego dnia",
        highlightWarmUps: { "\($0) \(slavicPlural($0, one: "rozgrzewka", few: "rozgrzewki", many: "rozgrzewek")) FIFA 11+" },
        highlightSleep: {
            $0 == 1 ? "1 noc z co najmniej 7 godzinami snu"
                : "\($0) \(slavicPlural($0, one: "noc", few: "noce", many: "nocy")), wszystkie z co najmniej 7 godzinami snu"
        },

        loadValue: { "obciążenie \($0)" },
        usual: { "zwykle \($0)" },

        notificationBody: "Od poniedziałku do niedzieli w skrócie i co przyniesie następny tydzień.",
        reminderToggle: "Podsumowanie tygodnia",
        reminderFollows: { "W tę niedzielę o \($0): po twoim ostatnim treningu w tygodniu. Zmień godzinę, aby ustawić ją samodzielnie." },
        reminderAutomatic: "Po moim ostatnim treningu",
        reminderFooter: "Niedziela wieczorem: twój tydzień w liczbach i co przyniesie następny tydzień."
    )
}
