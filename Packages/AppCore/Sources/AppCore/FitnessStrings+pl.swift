import Foundation

extension FitnessStrings {
    static let pl = FitnessStrings(
        title: "Test wydolności",
        submaxName: "Bieg submaksymalny",
        submaxSubtitle: "3 × 3 min przy 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Maksymalny test wahadłowy z sygnałami",

        submaxSteps: [
            "Najpierw rozgrzewaj się 10 minut.",
            "Biegnij po płaskiej, otwartej trasie: bieżnia lub okrążenia boiska.",
            "Zegarek stuknie, kiedy przyspieszyć albo zwolnić.",
            "W minutowych przerwach i przez minutę na końcu stój.",
        ],
        iftSteps: [
            "Wyznacz trzy linie: 0, 20 i 40 m.",
            "Biegnij tak, by przy każdym sygnale być na kolejnej linii; na końcach zawracaj.",
            "Po 30 s dojdź do najbliższej linii i czekaj na sygnał startu.",
            "Gdy już nie nadążasz, przestań biec: zegarek zakończy test i poprosi o potwierdzenie etapu.",
        ],
        iftSafety: "Test jest maksymalny. Rób go tylko w zdrowiu, po odpoczynku i rozgrzewce.",
        start: "Start",
        stop: "Zakończ test",
        done: "Gotowe",

        stageOf: { "Etap \($0) z \($1)" },
        target: { "Cel \($0)" },
        paceSlow: "Szybciej",
        paceFast: "Wolniej",
        paceOK: "Tempo w normie",
        paceNoGPS: "Czekam na GPS",
        measuring: "Mierzę tętno",
        restStill: "Przerwa – stój",
        next: { "Następny: \($0)" },
        recoveryStill: "Stój – mierzę regenerację",

        iftStage: { "Etap \($0) · \($1)" },
        iftRun: "Biegnij",
        iftWalk: "Dojdź do linii",
        iftEnterStage: "Ostatni ukończony etap",

        courseTitle: "Trasa: 40 m",
        coursePenaltyArea: "Użyj długiej linii pola karnego: 40,32 m od narożnika do narożnika. Środkowy pachołek postaw na wysokości punktu karnego.",
        courseTape: "Nie masz pełnowymiarowego boiska? Odmierz 40 m taśmą.",
        courseZones: "Przed każdą linią wyznacz strefę 3 m: przy każdym sygnale musisz w niej być.",
        autoEndRule: "Zegarek kończy test, gdy przestajesz biec. Test kończą też trzy z rzędu nieosiągnięte strefy 3 m, ale GPS myli się o kilka metrów, tyle co strefa, więc to oceniasz ty albo partner.",
        courseCheck: "Sprawdź pachołki przez GPS",
        courseAtFirst: "Stań na kilka sekund przy pierwszym pachołku i stuknij.",
        courseAtFar: "Dojdź do dalszego pachołka, chwilę poczekaj i stuknij.",
        courseHere: "Jestem przy pachołku",
        courseMeasured: { "GPS: około \($0) m ± \($1) m" },
        courseOK: "Wygląda dobrze. GPS nie zmierzy dokładnie 40 m, decyduje linia lub taśma.",
        courseTooShort: "Wyraźnie krócej niż 40 m. Sprawdź pachołki.",
        courseTooLong: "Wyraźnie dłużej niż 40 m. Sprawdź pachołki.",
        courseWeakGPS: "GPS jest tu zbyt niedokładny, by sprawdzić trasę.",
        autoEndQuestion: { "Test zakończony na etapie \($0) (\($1))?" },
        autoEndReason: "Bieg się zatrzymał.",
        save: "Zapisz",
        change: "Zmień",
        doubleTapHint: "Apple Watch Series 9, Ultra 2 i nowsze: zapisz dwukrotnym stuknięciem palców.",
        sourceStrap: "Tętno z pasa piersiowego",
        sourceWatch: "Tętno z czujnika zegarka",
        trendSources: "Jeden test mierzył pas piersiowy, a drugi czujnik zegarka, więc część różnicy może wynikać z czujnika.",

        heartRateAt: { "Tętno przy \($0)" },
        offPace: { "Bieg: \($0) – poza tempem, nie liczy się" },
        noHeartRate: "Brak tętna",
        recoveryDrop: { "Tętno spadło o \($0) ud./min w minutę po biegu" },
        partial: "Nie przebiegnięto wszystkich etapów; liczą się tylko ukończone.",
        vift: { "VIFT \($0)" },
        viftNote: "VIFT to prędkość ostatniego ukończonego etapu. Trenerzy ustalają według niej prędkości biegów interwałowych.",
        sentToPhone: "Zapisano. Trafi do iPhone'a, gdy będzie w pobliżu.",

        trendLine: { speed, before, after, period in "Tętno przy \(speed): \(before) → \(after) ud./min w \(period)." },
        trendFitter: "Niższe przy tej samej prędkości: masz lepszą formę.",
        trendWithin: "W granicach zwykłej zmienności między dniami (±3,5 %).",
        trendLessFit: "Wyższe przy tej samej prędkości: może to być zmęczenie, choroba, upał lub mniej treningu.",
        trendConditions: "Warunki były inne (temperatura lub pora dnia), więc traktuj zmianę ostrożnie.",
        trendNeedsMore: "Powtórz test za 2–4 tygodnie, aby zobaczyć trend.",
        period: {
            $0 < 14
                ? "\($0) " + slavicPlural($0, one: "dzień", few: "dni", many: "dni")
                : "\($0 / 7) " + slavicPlural($0 / 7, one: "tydzień", few: "tygodnie", many: "tygodni")
        },

        morning: "Rano",
        afternoon: "Po południu",
        evening: "Wieczorem",
        temperature: "Temperatura",
        notNoted: "Nie wpisano",
        conditionsHint: "Porównuj podobne: ta sama pora dnia, podobna temperatura, po odpoczynku i nie zaraz po meczu.",
        explanation: "Tętno przy stałej prędkości biegu spada, gdy poprawia się wydolność tlenowa. Zmiany mniejsze niż ok. 3,5 % to zwykła zmienność między dniami.",
        sources: "Protokół: Shushan i in. 2022 (Sports Med), Buchheit 2014 (Front Physiol); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
        empty: "Brak testu wydolności. Uruchom go na zegarku: Test wydolności → Bieg submaksymalny.",
        latest: "Ostatni test",
        history: "Wszystkie testy",

        benchmarkTitle: "Według literatury",
        positionPlural: { position in
            switch position {
            case .goalkeeper: "bramkarze"
            case .defender: "obrońcy"
            case .midfielder: "pomocnicy"
            case .forward: "napastnicy"
            }
        },
        benchmarkMatchLine: { yours, position, low, high in
            "Twoje tempo: \(yours) m/min. Amatorscy \(position) w jednym badaniu: \(low)–\(high) m/min."
        },
        benchmarkSeasonLine: { yours, matches, position, low, high in
            "Twoja średnia z \(matches) " + slavicPlural(matches, one: "meczu", few: "meczów", many: "meczów")
                + ": \(yours) m/min. Amatorscy \(position) w jednym badaniu: \(low)–\(high) m/min."
        },
        benchmarkSource: { citation, sample in
            "Tylko orientacyjnie, to nie ocena: \(citation); \(sample). Zegarek mierzy GPS-em 1 Hz, więc wartości mogą się różnić."
        }
    )
}
