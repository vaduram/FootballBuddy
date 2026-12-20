import Foundation

extension FitnessStrings {
    static let pl = FitnessStrings(
        title: "Test wydolności",
        submaxName: "Bieg submaksymalny",
        submaxSubtitle: "3 × 3 min przy 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Maksymalny test wahadłowy z sygnałami",

        submaxSteps: [
            "Przed każdym testem rozgrzewaj się tak samo 10 minut i zacznij, gdy złapiesz oddech: wynikiem jest twoje tętno.",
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
        endQuestion: "Zakończyć test?",
        endAndSave: "Zakończ i zapisz",
        discard: "Odrzuć",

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
        stillRunning: "Jeszcze biegnę",
        doubleTapHint: "Apple Watch Series 9, Ultra 2 i nowsze: zapisz dwukrotnym stuknięciem palców.",
        sourceStrap: "Tętno z pasa piersiowego",
        sourceWatch: "Tętno z czujnika zegarka",
        trendSources: "Testy z drugim czujnikiem tętna są pomijane: pas piersiowy i czujnik zegarka nigdy nie są porównywane.",

        heartRateAt: { "Tętno przy \($0)" },
        offPace: { "Bieg: \($0) – poza tempem, nie liczy się" },
        noHeartRate: "Brak tętna",
        recoveryDrop: { "Tętno spadło o \($0) ud./min w minutę po biegu" },
        recoveryInfo: "Powrót tętna jest tylko informacją: zmienia się z dnia na dzień zbyt mocno, by oceniać pojedyncze testy.",
        partial: "Nie przebiegnięto wszystkich etapów; liczą się tylko ukończone.",
        vift: { "VIFT \($0)" },
        viftNote: "VIFT to prędkość ostatniego ukończonego etapu. Trenerzy ustalają według niej prędkości biegów interwałowych.",
        sentToPhone: "Zapisano. Trafi do iPhone'a, gdy będzie w pobliżu.",
        correctedAt: { "Przy \($0), z korektą tempa" },
        lessPreciseShort: "Liczył się tylko jeden etap, więc ta wartość jest mniej dokładna.",

        trendLine: { speed, before, after, period in "Tętno przy \(speed): \(before) → \(after) ud./min w \(period)." },
        trendFitter: { "O \($0) niższe przy tej samej prędkości: masz lepszą formę." },
        trendProbablyFitter: { "O \($0) niższe: prawdopodobnie lepsza forma, ale blisko zwykłej zmienności testu. Następny test to pokaże." },
        trendWithin: { "Zmiana o \($0) mieści się w zwykłej zmienności między dniami: brak wyraźnej zmiany." },
        trendProbablyLessFit: { "O \($0) wyższe: może słabsza forma, ale blisko zwykłej zmienności testu. Upał, zmęczenie albo krótka noc też to robią." },
        trendLessFit: { "O \($0) wyższe przy tej samej prędkości. Nie zawsze oznacza to słabszą formę: zmęczenie, choroba, upał lub mniej treningu też je podnoszą." },
        trendBasisStrap: { "Podstawa: \($0) " + slavicPlural($0, one: "test", few: "testy", many: "testów") + " z pasem piersiowym." },
        trendBasisWatch: { "Podstawa: \($0) " + slavicPlural($0, one: "test", few: "testy", many: "testów") + " z czujnikiem zegarka." },
        trendLessPrecise: "Jeden test miał tylko jeden użyteczny etap, więc jego wartość jest mniej dokładna.",
        trendConditions: "Warunki były inne (temperatura, wilgotność lub pora dnia), więc traktuj zmianę ostrożnie.",
        trendNeedsMore: "Powtórz test za 3–6 tygodni o tej samej porze dnia, aby zobaczyć trend.",
        period: {
            $0 < 14
                ? "\($0) " + slavicPlural($0, one: "dzień", few: "dni", many: "dni")
                : "\($0 / 7) " + slavicPlural($0 / 7, one: "tydzień", few: "tygodnie", many: "tygodni")
        },

        capacityTitle: "Wydolność biegowa (30-15 IFT)",
        viftFaster: { stages, speed, period in "O \(stages) " + slavicPlural(stages, one: "etap", few: "etapy", many: "etapów") + " wyżej niż w poprzednim teście \(period) temu: o \(speed) szybciej." },
        viftSlower: { stages, speed, period in "O \(stages) " + slavicPlural(stages, one: "etap", few: "etapy", many: "etapów") + " niżej niż w poprzednim teście \(period) temu: o \(speed) wolniej." },
        viftSame: { "Ten sam etap co w poprzednim teście \($0) temu." },
        viftNeedsMore: "Powtórz 30-15 IFT za kilka tygodni, aby zobaczyć, jak zmienia się twoja wydolność.",
        viftEmpty: "Nie ma jeszcze 30-15 IFT. Mierzy twoją wydolność biegową: na zegarku Test wydolności → 30-15 IFT.",
        viftChangeNote: "Jeden etap (0,5 km/h) to zwykły błąd testu. Zmiana o 1 do 1,5 km/h (2 do 3 etapów) u jednego zawodnika uchodzi za prawdziwą. Te granice pochodzą od profesjonalistów i półprofesjonalistów; dla amatorów nie podaje ich żadne badanie.",
        viftWithinError: "W granicach zwykłego błędu testu: to jeszcze nie prawdziwa zmiana.",
        viftLikelyChange: "Prawdopodobnie prawdziwa zmiana (1 km/h, 2 etapy).",
        viftClearChange: "Wyraźna zmiana (1,5 km/h, 3 etapy lub więcej).",
        viftFamiliarisation: "Twój pierwszy test był zapoznawczy i niczego nie ocenia, dlatego ta zmiana nie jest oceniana.",
        viftFirstTest: "To twój pierwszy test, zapoznawczy: niczego nie ocenia. Powtórz go za kilka tygodni.",

        steadyTitle: "Tętno przy prędkości biegu",
        steadyExplain: "Z równych biegów trwających co najmniej 3 minuty przy 7–13 km/h w twoich treningach, np. z truchtu na rozgrzewce: tętno z ostatniej minuty każdego biegu, przeliczone na jedną prędkość. Niższe zwykle oznacza lepszą formę.",
        steadyNeedsMore: "Za mało równego biegania: trend potrzebuje 3 równych biegów w każdym z dwóch ostatnich okresów 4-tygodniowych. Pomoże równy trucht na rozgrzewce przez co najmniej 3 minuty.",
        steadyTrend: { speed, recent, earlier, runs in "W równych biegach przy \(speed) twoje średnie tętno w ostatnich 4 tygodniach wyniosło \(recent) ud./min, wobec \(earlier) ud./min w 4 tygodniach wcześniej (\(runs) " + slavicPlural(runs, one: "bieg", few: "biegi", many: "biegów") + ")." },
        steadyLower: "Spadek jest większy niż twoja zwykła zmienność, więc wydolność tlenowa prawdopodobnie się poprawiła.",
        steadyHigher: "Wzrost jest większy niż twoja zwykła zmienność. Może to być upał, zmęczenie, choroba lub mniej treningu.",
        steadySame: { "Zmiana mieści się w twojej zwykłej zmienności (±\($0) ud./min): brak wyraźnej zmiany." },
        steadyWatchSensor: "Zmierzone czujnikiem zegarka. Biegi z pasem piersiowym tworzą własną linię; nigdy się nie mieszają.",

        morning: "Rano",
        afternoon: "Po południu",
        evening: "Wieczorem",
        temperature: "Temperatura",
        notNoted: "Nie wpisano",
        conditionsHint: "Porównuj podobne: ta sama pora dnia, podobna temperatura, po odpoczynku i nie zaraz po meczu.",
        explanation: "Tętno przy stałej prędkości biegu spada, gdy poprawia się wydolność tlenowa. Każdy test jest korygowany o faktycznie biegane tempo i odczytywany przy 11 km/h. Pojedynczy test zmienia się o ok. 3 %, więc zmiana liczy się od 4,5 %; 3–4,5 % to zmiana prawdopodobna.",
        sources: "Protokół: Shushan i in. 2022 (Sports Med), Buchheit 2014 (Front Physiol); progi zmiany: Altmann i in. 2021 (Int J Sports Physiol Perform); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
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
