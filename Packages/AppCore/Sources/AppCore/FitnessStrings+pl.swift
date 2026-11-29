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
            "Gdy trzy razy z rzędu nie zdążysz do linii, przerwij i wpisz ostatni ukończony etap.",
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
