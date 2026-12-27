import Foundation

private func dni(_ n: Int) -> String { "\(n) \(n == 1 ? "dzień" : "dni")" }

extension GymStrings {
    static let pl = GymStrings(
        title: "Treningi na siłowni",
        intro: "Ułóż trening według partii ciała. Ciężary dopasowują się do tego, jak poszła każda seria.",
        buildSet: "Ułóż trening",
        historyTitle: "Historia siłowni",
        noHistory: "Nie ma jeszcze zapisanych treningów na siłowni.",

        partTitle: "Partia ciała",
        part: { part in
            switch part {
            case .legs: "Nogi"
            case .core: "Core"
            case .chest: "Klatka piersiowa"
            case .back: "Plecy"
            case .shoulders: "Barki"
            case .arms: "Ręce"
            case .fullBody: "Całe ciało"
            }
        },
        variantTitle: "Rodzaj",
        variant: { variant in
            switch variant {
            case .strength: "Siła"
            case .power: "Moc"
            case .isometric: "Izometria"
            case .hypertrophy: "Objętość"
            }
        },
        variantDetail: { variant in
            switch variant {
            case .strength: "Ciężko, mało powtórzeń: w dół kontrolowanie, w górę szybko."
            case .power: "Jak najszybciej, mały ciężar albo bez, nigdy do wyczerpania."
            case .isometric: "Bez ruchu: krótkie maksymalne pchnięcia albo utrzymania."
            case .hypertrophy: "Średni ciężar, 8–12 powtórzeń, krótsze przerwy."
            }
        },
        mechanicsTitle: "Ćwiczenia",
        mechanics: { choice in
            switch choice {
            case .mix: "Oba rodzaje"
            case .compound: "Wielostawowe"
            case .isolation: "Izolowane"
            }
        },
        placeTitle: "Gdzie",
        place: { place in
            switch place {
            case .gym: "Siłownia"
            case .homeDumbbells: "W domu z hantlami"
            case .noEquipment: "Bez sprzętu"
            }
        },
        homeNote: "W domu wystarczy krzesło, stopień i kanapa, pod którą zaczepisz stopy.",
        partsHint: "Wybierz jedną lub kilka.",
        timeTitle: "Ile masz czasu?",
        noTimeLimit: "Bez limitu",
        minutesChoice: { "\($0) min" },
        combinedNote: { "W \($0) min: ćwiczenia złożone, które obejmą wszystkie wybrane partie." },
        separateNote: "Każda partia ma swoje ćwiczenia.",
        alsoWorks: { "Pracują też: \($0)" },
        exercisesTitle: "Twój trening",
        setClass: { kind in
            switch kind {
            case .heavyLegs: "Ciężkie dla nóg"
            case .plyometrics: "Skoki: ciężkie dla nóg"
            case .isometricLegs: "Izometria nóg"
            case .lightLegs: "Lekka praca nóg"
            case .upperBody: "Górna część ciała"
            case .core: "Core"
            }
        },
        window: { "Co najmniej \(dni($0)) przed meczem i \(dni($1)) po meczu." },
        nothingFits: "W katalogu nic tu nie pasuje do tego połączenia. Spróbuj innego rodzaju albo miejsca.",
        start: "Zacznij",
        swap: "Zamień",
        remove: "Usuń",
        minutes: { "Około \($0) min" },
        contacts: { "\($0) \(slavicPlural($0, one: "kontakt", few: "kontakty", many: "kontaktów")) z podłożem" },
        limitedBy: { "\($0): \($1)" },
        safety: "Przysiad i wyciskanie na ławce tylko z zabezpieczeniami albo z asekuracją. Nigdy do upadku mięśniowego w przysiadzie, martwym ciągu, wyciskaniu na ławce ani nad głowę.",

        setsReps: { "\($0) × \($1)" },
        setsSeconds: { "\($0) × \($1) s" },
        setsMeters: { "\($0) × \($1) m" },
        kg: { "\($0) kg" },
        bodyweight: "Masa ciała",
        rest: { "Przerwa \(gymRestTime($0))" },
        tempo: { tempo in
            switch tempo {
            case .controlled: "W dół w około 2 s, w górę szybko"
            case .slowLowering: "Opuszczaj przez 3 s"
            case .explosive: "Jak najszybciej"
            case .jump: "Jak najwyżej albo najdalej, miękkie lądowanie"
            case .maxPush: "Pchaj najmocniej i najszybciej, jak umiesz, jakbyś chciał zgiąć sztangę"
            case .hold: "Ciężko, ale w dobrej pozycji"
            case .steady: "Wyprostowany, równym krokiem"
            }
        },
        perHand: "Ciężar hantli jest na jedną rękę.",

        swapTitle: { "Zamiast: \($0)" },
        samePattern: "Ten sam ruch, inne wykonanie",
        samePart: "Ta sama partia, inny ruch",
        notAgain: "Nie proponuj już tego ćwiczenia",
        dislikedTitle: "Już nie proponowane",
        offerAgain: "Proponuj znowu",
        difficulty: { "Trudność \($0) z 3" },
        tool: { tool in
            switch tool {
            case .barbell: "Sztanga"
            case .trapBar: "Trap bar"
            case .dumbbell: "Hantle"
            case .kettlebell: "Kettlebell"
            case .machine: "Maszyna"
            case .cable: "Wyciąg"
            case .band: "Guma"
            case .medicineBall: "Piłka lekarska"
            case .bodyweight: "Masa ciała"
            }
        },
        noSwap: "Żadne inne ćwiczenie tu nie pasuje.",

        setOf: { "Seria \($0) z \($1)" },
        suggested: "Propozycja",
        weight: "Ciężar",
        reps: "Powtórzenia",
        seconds: "Sekundy",
        howWasIt: "Jak poszła seria?",
        rating: { rating in
            switch rating {
            case .easy: "Lekko"
            case .right: "W sam raz"
            case .hard: "Ciężko"
            }
        },
        ratingHint: { rating in
            switch rating {
            case .easy: "Dużo jeszcze zostało"
            case .right: "Zostało kilka"
            case .hard: "Na granicy albo zabrakło powtórzeń"
            }
        },
        afterEasy: { "\($0) kg: ostatnia seria była lekka." },
        afterHard: { "\($0) kg: ostatnia seria była ciężka." },
        afterRight: "Ten sam ciężar: ostatnia seria była w sam raz.",
        calibration: "Pierwszy raz: zacznij lekko i oceń każdą serię. Ciężar możesz zmienić w każdej chwili.",
        fromEstimate: { "Na bazie ostatniego razu (szacowane maksimum około \($0) kg)." },
        topOfRange: "Ostatnio wszystkie serie na górze zakresu: o stopień wyżej.",
        eased: "Ostatnio było ciężko: trochę lżej.",
        restart: "Dwa tygodnie lub dłużej przerwy: o 10 % lżej.",
        bigJump: "Duży skok. Jeśli to przysiad albo martwy ciąg, czy masz ustawione zabezpieczenia?",
        logSet: "Zapisz serię",
        undoSet: "Cofnij ostatnią serię",
        finish: "Zakończ",
        exerciseDone: "Wszystkie serie zrobione",
        exerciseOf: { "Ćwiczenie \($0) z \($1)" },
        nextUp: "Następnie",
        continueSet: "Dalej",
        restOver: "Koniec przerwy",
        techniqueQuestion: "Chcesz zobaczyć prawidłową technikę?",
        lastTime: { "Ostatnio: \($0)" },
        discard: "Odrzuć trening",
        discardQuestion: "Odrzucić ten trening? Zapisane serie nie zostaną zachowane.",
        discardConfirm: "Odrzuć",

        summaryTitle: "Trening zrobiony",
        setsWord: { slavicPlural($0, one: "seria", few: "serie", many: "serii") },
        effortWord: "wysiłek",
        coloursNote: "Zielony: w sam raz, pomarańczowy: ciężko, blady: lekko.",
        estimate: { "Szacowane maksimum \($0)–\($1) kg: szacunek z twoich serii, nie zmierzone maksimum." },
        nextTime: { "Następnym razem: \($0) kg" },
        nextTimeReps: { "Następnym razem: \($0) \(slavicPlural($0, one: "powtórzenie", few: "powtórzenia", many: "powtórzeń"))" },
        nextTimeSeconds: { "Następnym razem: \($0) s" },
        lastSets: "Ostatnie serie",
        workingWeight: "Ciężar roboczy",
        lighter: "Lżej",
        heavier: "Ciężej",
        estimateTrend: "Szacowane maksimum (zakres)",
        sessionsCount: { "\($0) \(slavicPlural($0, one: "trening", few: "treningi", many: "treningów"))" }
    )
}
