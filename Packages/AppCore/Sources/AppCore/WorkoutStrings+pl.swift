import Foundation

private func dni(_ n: Int) -> String { "\(n) \(n == 1 ? "dzień" : "dni")" }

extension WorkoutStrings {
    static let pl = WorkoutStrings(
        addTraining: "Dodaj trening",
        whatToDo: "Co chcesz robić?",
        whatToImprove: "Co chcesz poprawić?",
        bodyAreasTitle: "Siła i równowaga według partii",
        bodyAreasIntro: "Ogólne programy siły i równowagi dla piłkarzy, takie same dla wszystkich. Wybierz, co ci odpowiada.",
        fitsToday: "Pasuje dziś",
        anywayNote: "To tylko rada: możesz to zrobić także dziś.",
        startAnywayOnWatch: "Uruchom mimo to na zegarku",
        notToday: "Nie dziś",
        insteadToday: "Zamiast tego możesz",
        todaySection: "Dziś",
        warmUp: "Rozgrzewka",
        mainSet: "Część główna",
        coolDown: "Schłodzenie",
        howItShouldFeel: "Jak to ma się czuć",
        whyItWorks: "Dlaczego to działa",
        yourLevel: "Twój poziom",
        safety: "Bezpieczeństwo",
        youNeed: "Potrzebujesz",
        coolDownNote: "Opcjonalne. Schłodzenie nie przyspiesza regeneracji ani nie zmniejsza zakwasów.",
        safetyNote: "Jeśli coś boli, pomiń trening, który obciąża to miejsce. Ostry ból, obrzęk albo utykanie: idź do fizjoterapeuty lub lekarza.",
        painStopMessage: "Dziennik bólu: dziś tylko lekka regeneracja. Jeśli to nie minie, skonsultuj się ze specjalistą.",
        recoveryOptional: "Opcjonalne. Badania nie pokazują, że lekki ruch jest lepszy od odpoczynku.",
        swimmingNote: "Dobre na lekki ruch i ogólną kondycję, ale kondycji biegowej buduje niewiele.",

        matchIn: { "Mecz \($0), za \(dni($1))." },
        matchTodayHeadline: "Dzień meczu: dziś nic dodatkowego.",
        matchTomorrowHeadline: "Jutro mecz: najwyżej 15 minut mobilności.",
        dayAfterMatchHeadline: "Dzień po meczu: tylko regeneracja, i to opcjonalna.",
        dayAfterShortMatchHeadline: "Dzień po meczu: regeneracja albo uzupełnienie, bo grałeś mało.",
        noMatchHeadline: "W najbliższych dniach brak meczu.",
        hardFitsToday: "Dziś pasują lekkie i ciężkie treningi.",
        easyOnlyToday: { "Dziś tylko lekkie treningi. \($0)" },
        activityOpen: "Lekkie i ciężkie",
        activityEasyOnly: "Tylko lekkie",
        activityClosed: "Nie dziś",

        activity: { activity in
            switch activity {
            case .running: "Bieganie"
            case .gym: "Siła (siłownia lub dom)"
            case .core: "Core"
            case .swimming: "Pływanie"
            case .cycling: "Rower"
            case .mobility: "Mobilność"
            }
        },
        goal: { goal in
            switch goal {
            case .aerobicBase: "Baza tlenowa"
            case .vo2max: "VO2max (twój silnik)"
            case .topSpeed: "Prędkość maksymalna"
            case .acceleration: "Przyspieszenie"
            case .repeatedSprints: "Powtarzane sprinty"
            case .runRecovery: "Regeneracja"
            case .legStrength: "Siła nóg"
            case .power: "Moc i skoki"
            case .hamstrings: "Tył uda"
            case .groin: "Pachwina (przywodziciele)"
            case .singleLeg: "Siła i równowaga na jednej nodze"
            case .homeLegs: "Bez siłowni (w domu)"
            case .upperBody: "Górna część ciała"
            case .trunkControl: "Kontrola tułowia"
            case .swimRecovery: "Regeneracja"
            case .swimFitness: "Ogólna kondycja"
            case .bikeRecovery: "Regeneracja"
            case .bikeIntervals: "Interwały bez uderzeń"
            case .bikeShortHard: "Krótko i mocno"
            case .bikeTopUp: "Uzupełnienie po krótkim meczu"
            case .mobility: "Mobilność"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .aerobicBase: "Kondycja, która wystarczy na cały mecz."
            case .vo2max: "Ciężkie interwały, które podnoszą twój pułap tlenowy."
            case .topSpeed: "Lotne sprinty; w tym samym tygodniu dodaj siłę nóg albo skoki."
            case .acceleration: "Pierwsze kroki: sprinty pod górę plus siła albo skoki. Same sprinty po płaskim nie wystarczą."
            case .repeatedSprints: "Sprintować raz za razem po krótkich przerwach."
            case .runRecovery: "Lekki trucht. Żeby oszczędzić nogom uderzeń, nada się też lekki rower albo pływanie."
            case .legStrength: "Ciężkie przysiady i wykroki; krótka wersja utrzymuje siłę w sezonie."
            case .power: "Skoki i wieloskoki, do tego ciężkie nogi."
            case .hamstrings: "Nordic curl; szybkie sprinty to druga połowa."
            case .groin: "Kopenhaskie ćwiczenie na przywodziciele."
            case .singleLeg: "Przysiady bułgarskie, martwy ciąg na jednej nodze i wejścia na podwyższenie."
            case .homeLegs: "Siła nóg z masą ciała w domu."
            case .upperBody: "Wyciskania, wiosłowania i podciągania."
            case .trunkControl: "Krótki trening core. Dowody na lepsze wyniki są słabe."
            case .swimRecovery: "Lekkie pływanie bez uderzeń."
            case .swimFitness: "Interwały pływackie: bez uderzeń, mało przenoszą się na bieganie."
            case .bikeRecovery: "Lekkie kręcenie."
            case .bikeIntervals: "4 × 4 min na rowerze."
            case .bikeShortHard: "30-sekundowe sprinty na rowerze, gdy brakuje czasu."
            case .bikeTopUp: "Gdy w ostatnim meczu grałeś mniej niż 45 minut."
            case .mobility: "Zakres ruchu i uczucie luzu."
            }
        },
        workout: polishWorkout,
        exercise: polishExercise,
        workoutClass: { cls in
            switch cls {
            case .recovery: "Regeneracja"
            case .easy: "Lekkie"
            case .lowLeg: "Oszczędza nogi"
            case .hardMetabolic: "Ciężkie: kondycja"
            case .hardNeuromuscular: "Ciężkie: nogi i szybkość"
            case .topUp: "Umiarkowane uzupełnienie"
            }
        },
        equipment: { item in
            switch item {
            case .gym: "Siłownia"
            case .bike: "Rower lub trenażer"
            case .pool: "Basen"
            case .partnerOrAnchor: "Partner albo coś, pod co zaczepisz pięty"
            case .hillOrSled: "Wzniesienie (5–10 %) albo sanki lub guma"
            case .bench: "Ławka, kanapa lub partner"
            case .group: "Grupa do gry"
            }
        },
        evidence: { level in
            switch level {
            case .a: "Dowody: mocne (badania kontrolowane lub metaanalizy)."
            case .b: "Dowody: umiarkowane (badania porównawcze lub obserwacyjne)."
            case .c: "Dowody: ograniczone (przeglądy lub praktyka ekspertów)."
            case .d: "Dowody: własny wybór aplikacji (wywnioskowane)."
            }
        },
        population: { population in
            switch population {
            case .pro: "Badanie na zawodowych piłkarzach."
            case .semiPro: "Badanie na półzawodowych piłkarzach."
            case .youth: "Badanie na młodych piłkarzach."
            case .nonFootball: "Badanie poza piłką nożną."
            }
        },
        restKind: { kind in
            switch kind {
            case .passive: "na stojąco"
            case .walk: "marsz"
            case .walkBack: "powrót marszem"
            case .easyJog: "lekki trucht"
            case .easySpin: "lekkie kręcenie"
            }
        },
        source: { "Źródło: \($0)" },
        duration: { "\($0) min" },
        perWeek: { "Do \($0)× w tygodniu" },
        onWeekday: { ["w niedzielę", "w poniedziałek", "we wtorek", "w środę", "w czwartek", "w piątek", "w sobotę"][(($0 - 1) % 7 + 7) % 7] },
        inDays: { "za \(dni($0))" },
        nextPossible: { "Najbliższa możliwość: \($0)." },
        notSoon: "Nie w ciągu najbliższych dwóch tygodni.",

        unitMinutes: "min",
        perSide: "na stronę",
        perLeg: "na nogę",
        rest: { "Przerwa \($0)" },
        betweenSets: { "Między seriami: \($0)" },
        percentMaxHR: { "\($0) % maks. tętna" },
        belowPercentMaxHR: { "poniżej \($0) % maks. tętna" },
        bpm: { "\($0) ud./min" },
        percentVIFT: { "\($0) % VIFT" },
        metersIn: { "\($0) m w \($1) s" },
        shuttleNote: "(wahadło 40 m, z nawrotami)",
        effort: { "wysiłek \($0)/10" },
        repsInReserve: { "\($0) powt. w zapasie" },
        percentEffort: { "na ok. \($0) % wysiłku" },
        maxIntent: "z maksymalnym zaangażowaniem",
        talkTest: "wciąż możesz mówić pełnymi zdaniami",
        lowering: { "opuszczaj przez \($0) s" },
        hold: { "przytrzymaj \($0) s" },
        cadence: { "\($0) obr./min" },
        fastNotSprint: "szybko, ale luźno, nie sprint",
        contactsTotal: { "Razem ok. \($0) odbić." },

        noVIFT: "Nie masz jeszcze wyniku testu 30-15 IFT: kieruj się wysiłkiem. Po teście aplikacja obliczy twoje odcinki.",
        viftBasis: { "Odcinki według twojej VIFT \($0) (30-15 IFT)." },
        viftOld: { "Twój test 30-15 IFT z \($0) ma ponad 12 tygodni: powtórz test." },
        maxHREstimated: { "Strefy tętna z maks. tętna \($0) ud./min oszacowanego z wieku; może się różnić o ok. 10 ud./min." },
        maxHRMeasured: { "Strefy tętna z twojego maks. tętna \($0) ud./min." },
        maxHRFallback: { "Strefy tętna z przyjętego maks. tętna \($0) ud./min: bez twojego roku urodzenia to tylko zgrubna wskazówka." },
        bikeHeartRate: "Na rowerze maks. tętno bywa niższe niż w biegu: jeśli nie wchodzisz w strefę, kieruj się wysiłkiem 8.",
        fitnessTestLink: "Test kondycji 30-15 IFT",

        level: { "Poziom \($0) z \($1)" },
        levelStart: "Pierwszy raz: zacznij od poziomu 1.",
        levelAdvance: "Ostatnie dwa treningi poszły dobrze: poziom wyżej.",
        levelRepeat: "Powtarzaj ten poziom, aż dwa treningi z rzędu będą w sam raz.",
        levelRestart: "Od ostatniego razu minęły dwa tygodnie lub więcej: poziom niżej.",
        levelRestartFirst: "Od ostatniego razu minęły dwa tygodnie lub więcej: powrót do poziomu 1.",
        levelTop: "Najwyższy poziom: trzymaj dawkę, tempo lub obciążenie mogą rosnąć.",
        deloadWeek: "Lżejszy tydzień (co czwarty): ok. jednej trzeciej mniejszej objętości, ta sama intensywność.",
        maintenance: "Utrzymanie: 2 × 5 raz w tygodniu utrzymuje siłę.",
        speedLite: "Dwa dni przed meczem tylko krótka wersja: kilka przyspieszeń po płaskim z pełnym odpoczynkiem. Ten termin to wybór aplikacji, niebadany w pracach naukowych (wywnioskowane).",
        flyingLite: "Dwa dni przed meczem tylko krótka wersja: 2 lub 3 sprinty lotne, 20 m rozbiegu, potem 10 do 20 m na maksa, z pełną przerwą. Niektóre czołowe kluby robią krótki sprint z maksymalną prędkością tak blisko meczu; aplikacja oferuje to jako wybór obok przyspieszeń, nie jako ochronę. Ten termin to wybór aplikacji, niesprawdzony w badaniach (szacunek).",

        timingAfterTeam: "Po treningu drużyny.",
        timingAfterTeamOrApart: "Po treningu drużyny albo co najmniej 3 godziny od niego (lepiej 6 godzin).",
        timingAfterTeamWithoutSprints: "Po treningu drużyny i tylko jeśli nie było na nim sprintów.",
        noteConsiderBike: "Siła nóg w ostatnich 24 godzinach: wersja na rowerze oszczędza nogi. Dla kondycji piłkarskiej lepszy jest bieg, rower jest zamiennikiem.",
        noteFirstSessions: "Nowe ćwiczenie: pierwsze dwa treningi zostają na poziomie 1.",
        noteKeepUpWeek: "Twój plan nie ma w tym tygodniu interwałów ani sprintów, bo chcesz dotrzymać kroku swoim rozgrywkom. Ten trening możesz jednak zrobić.",
        minutesToday: { "Dziś \($0) min." },

        blockPainStop: "Dziennik bólu: dziś tylko lekka regeneracja. Jeśli to nie minie, skonsultuj się ze specjalistą.",
        blockSore: { "\($0): oznaczone jako obolałe, a ten trening obciąża to miejsce, więc nie teraz." },
        blockMatchDay: "Dzień meczu: nic dodatkowego.",
        blockMatchTomorrow: "Jutro mecz: tylko do 15 minut mobilności.",
        blockCongested: "Dwa mecze w ciągu 4 dni: pomiędzy nimi tylko lekka praca oszczędzająca nogi.",
        blockTeamAfterMatch: "Trening drużyny dwa dni po meczu: dziś tylko mobilność, równowaga stawu skokowego albo plecy i tułów.",
        blockDayAfterMatch: "Dzień po meczu: tylko regeneracja.",
        blockBeforeMatch: { "Wymaga \(dni($0)) przed meczem." },
        blockAfterMatch: { "Wymaga \(dni($0)) po meczu." },
        blockNotReadyAfterMatch: "Trzy dni po meczu ciężka praca tylko przy normalnej gotowości i nogach bez zakwasów.",
        blockSpeedLite: "Dwa dni przed meczem krótka szybkość tylko przy zielonej gotowości i 3 dniach od ostatniego meczu.",
        blockNotShortAppearance: "Tylko po meczu, w którym grałeś mniej niż 45 minut.",
        blockTeamDay: "Nie w dzień treningu drużyny: trening drużyny to pokrywa.",
        blockTeamCarries: { "Przy \($0) \(slavicPlural($0, one: "treningu", few: "treningach", many: "treningach")) drużyny w tygodniu ciężkie bieganie zapewnia drużyna." },
        blockJumpsAfterStrength: { "Trening siły nóg już w tym tygodniu był: przy \($0) \(slavicPlural($0, one: "treningu", few: "treningach", many: "treningach")) drużyny w tygodniu bez dodatkowych skoków." },
        blockReadinessRed: "Kilka wskaźników gotowości odbiega od normy: dziś tylko regeneracja.",
        blockReadinessOrange: "Jeden wskaźnik gotowości odbiega od normy: dziś nic ciężkiego.",
        blockShortNight: "Krótka noc: dziś nic ciężkiego.",
        blockSoreLegs: "Zakwasy w dzisiejszym check-inie: dziś nic ciężkiego.",
        blockRestRecovery: "Czas na dzień wolny: tylko regeneracja.",
        blockRestLight: "Ostatnie obciążenie wciąż daje się odczuć: dziś i jutro nic ciężkiego.",
        blockHardStreak: { "\($0) \(slavicPlural($0, one: "ciężki dzień", few: "ciężkie dni", many: "ciężkich dni")) z rzędu: nie kolejny." },
        blockLoadHigh: "Ten tydzień jest wyraźnie powyżej twojego zwykłego obciążenia: żadnego dodatkowego ciężkiego treningu.",
        blockOneHardPerDay: "Trzy dni przed meczem wystarczy jeden ciężki dodatek dziennie.",
        blockWeeklyLimit: { "W tym tygodniu już \($0) \(slavicPlural($0, one: "taki trening", few: "takie treningi", many: "takich treningów")): na razie wystarczy." },
        blockPreparationOnly: "Tylko w planie przygotowawczym: te biegi na maksa są ciężkie dla tylnej części uda.",
        blockWeeklyLimitElevenPlus: { "W tym tygodniu już \($0)× Nordic, razem z Nordic z FIFA 11+: na razie wystarczy." },
        blockNewExercise: "Nowe ćwiczenie: pierwsze dwa treningi wymagają 4 dni przed meczem.",
        blockAlreadyDone: "Dziś już zrobione.",
        blockPlanComeback: "Twój plan nie ma w tym tygodniu interwałów ani sprintów: wracasz stopniowo.",
        blockPlanRestWeek: "Twój plan przewiduje w tym tygodniu odpoczynek: nic wymagającego.",

        done: "Zrobione",
        howDidItGo: "Jak poszło?",
        minutesLabel: "Minuty",
        effortLabel: "Wysiłek (0–10)",
        targetEffort: { "Docelowy wysiłek \($0)" },
        save: "Zapisz",
        logged: "Zapisano jako dodatek: liczy się do twojego obciążenia i zmęczenia."
    )
}

private let polishWorkout: @Sendable (WorkoutID) -> WorkoutText = { id in
    switch id {
    case .easyRun: WorkoutText(
        "Lekki bieg", "Baza tlenowa małym kosztem.",
        "Komfortowo: przez cały czas możesz mówić pełnymi zdaniami. Jeśli nie, zwolnij.",
        "Lekkie bieganie dodaje objętości tlenowej przy małym zmęczeniu. Dla szczytowej formy w badaniu lepsze były interwały 4 × 4 niż bieg na 70 % maks. tętna, więc ten bieg służy bazie i objętości.")
    case .recoveryJog: WorkoutText(
        "Trucht regeneracyjny", "Lekki ruch po meczu albo ciężkim dniu.",
        "Bardzo lekko, wolniej niż naturalnie, po miękkiej i płaskiej nawierzchni.",
        "Dla tych, którzy wolą się ruszać niż odpoczywać. Badania nie pokazują, że lekki ruch odświeża na następny dzień bardziej niż odpoczynek.")
    case .fourByFour: WorkoutText(
        "Interwały 4 × 4 min", "VO2max i wydolność biegowa na mecz.",
        "Tętno rośnie przez pierwsze 1–2 minuty każdego odcinka; ostatnie 2 minuty są na 90–95 % maks. tętna. Każdy odcinek kończysz prawie pusty.",
        "U elitarnych juniorów 4 × 4 min na 90–95 % maks. tętna dwa razy w tygodniu podniosły VO2max o ok. 6 ml/kg/min, a dystans w meczu o 20 %. U umiarkowanie wytrenowanych mężczyzn wypadły lepiej niż lżejsze bieganie.")
    case .fifteenFifteen: WorkoutText(
        "Biegi 15/15", "Moc tlenowa i bieganie zrywami jak w meczu.",
        "Mocno, ale pod kontrolą: szybko i luźno, nie sprint. Wysiłek 8–9 pod koniec serii. Tętno się spóźnia, kieruj się pachołkami.",
        "W sezonie biegi po 15 s z 15 s przerwy dwa razy w tygodniu podniosły prędkość tlenową o 8 % i poprawiły sprint na 40 m. Odcinki według wyniku 30-15 IFT wyrównują wysiłek między zawodnikami.")
    case .thirtyThirty: WorkoutText(
        "Wahadła 30/30", "Moc tlenowa z nawrotami, bliżej piłki nożnej.",
        "Równo i mocno, wysiłek ok. 8. Hamuj i zawracaj pod kontrolą: nawroty obciążają pachwinę i tył uda.",
        "Biegów 30-sekundowych nie da się utrzymać na pełnej VIFT, dlatego są na ok. 90–93 % jej wartości. Liczby pochodzą z zaleceń ekspertów i są mało pewne.")
    case .maxSpeed: WorkoutText(
        "Sprinty z maksymalną prędkością", "Prędkość maksymalna i szybki bieg dla tyłu uda.",
        "Szybko, ale luźno: rozluźniona twarz i ramiona, pełny odpoczynek między biegami. Przerwij, jeśli bieg jest wolniejszy albo tył uda się napina.",
        "Trening sprintu poprawia czasy, a w jednym badaniu sprinty wydłużyły włókna mięśni tyłu uda bardziej niż nordic curl. Dawka to wybór aplikacji (wywnioskowane).")
    case .acceleration: WorkoutText(
        "Przyspieszenie: sprinty pod górę", "Pierwsze 5–20 metrów.",
        "Krótko i wybuchowo, każde powtórzenie na maksa, między nimi pełny odpoczynek. Pod górę albo z lekkim oporem, który tylko trochę cię spowalnia.",
        "U piłkarzy same sprinty po płaskim nie poprawiły pierwszych 20 m; sprinty z oporem, siła i skoki tak. Liczba sprintów to wybór aplikacji (wywnioskowane).")
    case .repeatedSprints: WorkoutText(
        "Powtarzane sprinty", "Sprintować znowu po krótkich przerwach.",
        "Każde powtórzenie na maksa, wysiłek 9 pod koniec serii. Przerwij serię, jeśli mocno zwolnisz.",
        "Programy krótkich sprintów z krótkimi przerwami poprawiły zdolność powtarzania sprintów i bieganie przerywane. W innych tygodniach dodaj pojedyncze sprinty i interwały.")
    case .sprintEndurance: WorkoutText(
        "Biegi na maksa po 20 s", "Wytrzymałość sprinterska: powtarzane biegi na maksa z długą przerwą.",
        "Na maksa, wysiłek 10, z 2 minutami przerwy. Tylko bez dolegliwości z tyłu uda. Przerwij trening, jeśli bieg jest wolniejszy albo tył uda się napina.",
        "W małym badaniu z 13 młodymi zawodowcami 6 do 8 biegów na maksa po 20 s z 2 minutami przerwy poprawiło powtarzane sprinty i bieganie przerywane bardziej niż te same biegi z przerwą 40 s. Drugie małe badanie, z biegami po 30 s u zawodników uniwersyteckich, też poprawiło jedno i drugie. To ciężkie dla tylnej strony uda, dlatego tylko w okresie przygotowawczym. W badaniach były dwie lub trzy sesje w tygodniu; raz w tygodniu to wybór aplikacji (szacunek).")
    case .sprintIntervals: WorkoutText(
        "30-sekundowe interwały pod górę", "Ciężki trening tlenowy i beztlenowy w krótkim czasie.",
        "Prawie na maksa, wysiłek 9–10, między odcinkami długi marsz. Obciąża tył uda: wersja na rowerze jest łagodniejsza.",
        "Powtarzane 30-sekundowe wysiłki na maksa podniosły VO2max mniej więcej tak jak dłuższy umiarkowany trening, w krótszym czasie. Liczba powtórzeń i przerwy to typowe wartości (wywnioskowane).")
    case .smallSidedGame: WorkoutText(
        "Gra w małych grupach", "Moc tlenowa z piłką i frajda.",
        "Odcinki po 4 minuty w wysokim tempie, wysiłek 7–8. Małe boisko, żeby wszyscy ciągle się ruszali.",
        "Gry w małych grupach na 90–95 % maks. tętna poprawiły kondycję i bieganie w meczu tak samo jak interwały biegowe.")
    case .heavyLegs: WorkoutText(
        "Ciężka siła nóg", "Maksymalna siła nóg do sprintu i skoku.",
        "Ciężko, ale czysto: kończ każdą serię z 1–2 dobrymi powtórzeniami w zapasie. W górę jak najszybciej, w dół pod kontrolą. Przez pierwsze dwa tygodnie zostaw 3 powtórzenia w zapasie.",
        "Ciężkie półprzysiady dwa razy w tygodniu przez 8 tygodni podniosły siłę maksymalną o 52 % i poprawiły sprint na 10 m oraz wyskok. Dodaj 2,5–5 kg, gdy wszystkie serie idą z 2 powtórzeniami w zapasie.")
    case .minimalLegs: WorkoutText(
        "Krótka siła nóg (20 min)", "Utrzymaj siłę w sezonie przy małym zmęczeniu.",
        "To samo ciężkie obciążenie co wcześniej, tylko mniej serii. Zostaw 2 powtórzenia w zapasie.",
        "Jeden trening w tygodniu utrzymał siłę, sprint i wyskok przez 12 tygodni, jeden co dwa tygodnie nie. Przy ciężkim obciążeniu może wystarczyć jedna seria na ćwiczenie.")
    case .plyometrics: WorkoutText(
        "Skoki i wieloskoki", "Wyskok, krótkie sprinty i wybuchowość.",
        "Każdy skok z maksymalnym zaangażowaniem, ciche lądowania. Przerwij, gdy skoki wyraźnie się obniżą. Na trawie lub sztucznej murawie, wypoczęty.",
        "U dorosłych piłkarzy trening skoczności poprawił wyskok i sprint na 20 m (badania niskiej jakości). W badaniach piłkarskich działało ok. 80 skoków na trening, raz lub dwa razy w tygodniu.")
    case .nordic: WorkoutText(
        "Nordic curl", "Siła tyłu uda.",
        "Uklęknij, kostki przytrzymane, biodra lekko zgięte i stabilne. Opuszczaj się jak najwolniej, złap się rękami i odepchnij z powrotem. Zakwasy w kolejnych dniach są na początku normalne.",
        "Może zmniejszyć ryzyko urazów tyłu uda: w badaniu z amatorami drużyny wykonujące to ćwiczenie miały ich mniej, choć ogólnie dowody są niejednoznaczne. Mała objętość buduje siłę mniej więcej tak samo jak duża.")
    case .copenhagen: WorkoutText(
        "Kopenhaskie przywodziciele", "Siła wewnętrznej strony uda (pachwina).",
        "Opuszczaj powoli, ok. 3 sekund. Przestań, zanim zaboli. Przejdź na kolejny poziom, gdy 2 × 10 na stronę jest pod kontrolą.",
        "Mniej problemów z pachwiną w badaniu z półzawodowcami: zawodnicy drużyn wykonujących ćwiczenie zgłaszali je rzadziej (13,5 % wobec 21,3 %). To nie jest gwarancja dla ciebie.")
    case .singleLeg: WorkoutText(
        "Siła na jednej nodze", "Siła i równowaga na jednej nodze; zamiennik przysiadów.",
        "Kończ każdą serię 1–2 powtórzenia przed upadkiem mięśniowym. Kolano nad palcami.",
        "Przysiady bułgarskie dały takie same przyrosty siły, sprintu i zmiany kierunku jak przysiady ze sztangą.")
    case .homeLegs: WorkoutText(
        "Siła nóg w domu", "Trening nóg bez sprzętu.",
        "Kończ każdą serię 1–3 powtórzenia przed upadkiem mięśniowym, opuszczaj powoli. Trudniej: więcej powtórzeń, wolniej, potem plecak.",
        "W badaniach urazów programy siłowe dały największe efekty ze wszystkich rodzajów ćwiczeń, a z FIFA 11+, złożonym z podobnych ćwiczeń, w piłce rekreacyjnej szło w parze mniej urazów. Dokładnie ten obwód nie był badany.")
    case .upperBody: WorkoutText(
        "Górna część ciała i tułów", "Ogólna siła, osłanianie piłki i pojedynki.",
        "Zostaw 1–3 powtórzenia w zapasie. Nogi prawie nic to nie kosztuje.",
        "Dorośli powinni wzmacniać mięśnie co najmniej dwa razy w tygodniu (WHO). Nie ma dowodów, że sama górna część ciała poprawia grę w piłkę.")
    case .coreCircuit: WorkoutText(
        "Piłkarski obwód core", "Kontrola tułowia i bioder.",
        "Raczej dobra technika niż długie utrzymania, wysiłek 4–5. Pomiń ćwiczenie, które ci nie pasuje.",
        "Szczerze: w przeglądach trening core daje tylko małe poprawy wyników, a badania piłkarskie są niskiej jakości. To tani dodatek o małym ryzyku; plank jest częścią FIFA 11+.")
    case .loadedTrunk: WorkoutText(
        "Tułów z obciążeniem", "Siła tułowia pod obciążeniem.",
        "Na tyle ciężko, żeby to była praca, nigdy kosztem techniki; wysiłek 6–7.",
        "Piłka nożna wymaga od tułowia siły pod obciążeniem, której lekki core nie trenuje. U młodych elitarnych piłkarzy trening siły core nieznacznie poprawił siłę tułowia i krótkie sprinty (bez grupy porównawczej).")
    case .easySwim: WorkoutText(
        "Lekkie pływanie", "Lekki ruch bez uderzeń.",
        "Spokojny oddech, wysiłek 2–3, dowolny styl.",
        "Dla komfortu i małego obciążenia. Żadne badanie nie testowało pływania jako regeneracji w piłce nożnej.")
    case .easySpin: WorkoutText(
        "Lekki rower", "Lekki ruch bez uderzeń.",
        "Mały opór, szybkie kręcenie, wysiłek 2–3.",
        "Rower, w przeciwieństwie do biegania, nie zmniejszył przyrostów siły przy jednoczesnym treningu siłowym. Nie wykazano, że lekki ruch bardziej odświeża.")
    case .bikeFourByFour: WorkoutText(
        "Rower 4 × 4 min", "VO2max bez uderzeń biegu.",
        "Ostatnie 2 minuty każdego odcinka na 90–95 % maks. tętna albo najwyższa moc, jaką utrzymasz przez 4 minuty.",
        "Bodziec 4 × 4 podnosi VO2max, a rower mniej przeszkadza sile niż bieganie. Kondycja z roweru przenosi się na bieganie tylko częściowo.")
    case .bikeSprints: WorkoutText(
        "Sprinty na rowerze", "Ciężki trening w krótkim czasie.",
        "30 s na maksa, potem 4 minuty bardzo lekkiego kręcenia. Na początek: 3 sprinty.",
        "Powtarzane 30-sekundowe wysiłki na maksa podniosły VO2max mniej więcej tak jak dłuższy umiarkowany trening, w krótszym czasie.")
    case .topUp: WorkoutText(
        "Uzupełnienie po krótkim meczu", "Nadrób część meczowego obciążenia, którego zabrakło.",
        "Ciężkie minuty na wysiłek 7, między nimi lekkie: w sumie umiarkowanie ciężko, nie do wyczerpania.",
        "Zawodowe drużyny dają rezerwowym dodatkowy trening dzień po meczu. Protokół to wybór aplikacji (wywnioskowane).")
    case .swimIntervals: WorkoutText(
        "Interwały pływackie", "Ogólna kondycja bez uderzeń.",
        "50 m mocno na wysiłek 7–8, potem 30 s przerwy.",
        "W badaniu interwały pływackie poprawiły kondycję pływacką, ale nie biegową. Utrzymują ogólną kondycję, lecz nie zastąpią interwałów biegowych.")
    case .mobility: WorkoutText(
        "Mobilność", "Zakres ruchu i uczucie luzu.",
        "Lekko i przyjemnie, wysiłek 1–2. Dzień przed meczem krótko i dynamicznie, bez długich utrzymań.",
        "Dla komfortu i rutyny. Rozciąganie nie zmniejszyło liczby urazów w badaniach, więc aplikacja tego nie twierdzi.")
    case .ankleBalance: WorkoutText(
        "Równowaga stawu skokowego", "Równowaga i kontrola stawu skokowego.",
        "Stań prosto na jednej nodze z lekko ugiętym kolanem. Przejdź do trudniejszej wersji, gdy stoisz stabilnie.",
        "W badaniu z zawodnikami, którzy już wcześniej skręcili kostkę, ci z 8-tygodniowym domowym programem równowagi skręcali ją ponownie rzadziej (22 % wobec 33 %). To nie jest gwarancja dla ciebie.")
    case .calfStrength: WorkoutText(
        "Siła łydek i ścięgna Achillesa", "Siła łydek i ścięgna Achillesa.",
        "Powoli i w pełnym zakresie. Dodaj plecak, gdy 3 × 15 będzie łatwe.",
        "Ćwiczenia i dawki pochodzą z opublikowanych programów obciążania łydek. Dla zawodników bez dolegliwości to ogólny trening siłowy; żadne badanie nie sprawdzało ich pod kątem mniejszej liczby urazów.")
    case .kneeStrength: WorkoutText(
        "Siła wokół kolana", "Siła nóg wokół kolana.",
        "Powoli, 3 s w dół i 3 s w górę, kolano nad palcami. Dodaj plecak, gdy 3 × 10 będzie łatwe.",
        "Ogólna siła nóg dla piłkarzy. Z FIFA 11+, który ma podobne ćwiczenia, w piłce rekreacyjnej szło w parze mniej urazów; ta domowa wersja nie była badana.")
    case .backTrunk: WorkoutText(
        "Plecy i tułów", "Siła i ruchomość tułowia i bioder.",
        "Powoli i pod kontrolą, wysiłek 2–4. Co 2 tygodnie wydłużaj utrzymania i dodawaj powtórzenia o ok. 20 %.",
        "Przeglądy ćwiczeń na plecy nie wskazały żadnego rodzaju wyraźnie lepszego od innych, więc ten zestaw jest krótki i prosty.")
    case .homeRoutine: WorkoutText(
        "Siła w domu",
        "Ogólna siła i równowaga dla partii, które wybierzesz.",
        "Kończ każdą serię z zapasem 2–3 powtórzeń, wysiłek 3–5.",
        "Badania u zdrowych dorosłych pokazują, że ćwiczenia z gumą i w domu budują siłę. Tego konkretnego zestawu nie sprawdzono.")
    case .ownRun: WorkoutText(
        "Własny bieg", "Bieg, który ustawiasz samodzielnie.",
        "Tak, jak go zaplanujesz.",
        "Twój wybór: liczy się jak każdy bieg i aplikacja go nie blokuje.")
    }
}

private let polishExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Lekki trucht lub rower"
    case .dynamicDrills: "Ćwiczenia dynamiczne: skipy, wykroki ze skrętem, wymachy nóg, unoszenie kolan"
    case .progressiveRuns: "Przebieżki narastające na ok. 60, 75 i 90 % wysiłku"
    case .buildUps: "Rozbiegi"
    case .warmUpSets: "Serie rozgrzewkowe z lżejszym ciężarem"
    case .submaxJumps: "Lekkie skoki próbne"
    case .armShoulderWarmUp: "Rozgrzewka ramion i barków"
    case .easyCoolDown: "Lekki trucht, marsz lub rower"
    case .walk: "Marsz"
    case .easySpin: "Lekkie kręcenie"
    case .easySwim: "Lekkie pływanie, różne style"
    case .waterWalking: "Chodzenie w wodzie lub mobilność"
    case .easyRun: "Lekki bieg ciągły"
    case .recoveryJog: "Bardzo lekki trucht"
    case .hardRun: "Mocny bieg (pod górę lub po płaskim)"
    case .run15: "Serie 15-sekundowych biegów z 15 s przerwy"
    case .shuttle30: "Serie 30-sekundowych wahadeł (40 m) z 30 s przerwy"
    case .flyingSprint: "Sprint: 20 m rozbiegu, potem na maksa"
    case .hillSprint: "Sprint pod górę lub z oporem"
    case .freeSprint: "Sprint z różnych startów (z miejsca, bokiem, z truchtu)"
    case .flatAcceleration: "Przyspieszenie po płaskim"
    case .repeatedSprint: "Sprint na maksa, start co 20–25 s"
    case .uphillRun: "Bieg pod górę prawie na maksa"
    case .allOutRun: "Bieg na maksa, 20 s"
    case .smallSidedGame: "Gra w małych grupach, od 3 na 3 do 5 na 5"
    case .strides: "Przebieżki"
    case .squat: "Półprzysiad lub przysiad ze sztangą albo martwy ciąg z trap barem"
    case .splitSquatRearFoot: "Przysiad bułgarski (tylna noga na podwyższeniu)"
    case .nordic: "Nordic curl"
    case .standingCalfRaise: "Wspięcia na palce stojąc"
    case .splitSquat: "Przysiad w wykroku"
    case .countermovementJump: "Wyskok z zamachem"
    case .broadJump: "Skok w dal z miejsca"
    case .lateralBound: "Skok w bok"
    case .pogoHops: "Podskoki ze stawu skokowego"
    case .singleLegHop: "Skok do przodu na jednej nodze"
    case .sideLyingAdduction: "Przywodzenie w leżeniu bokiem (unoś dolną nogę)"
    case .copenhagenShort: "Kopenhaski podpór bokiem, kolano na ławce"
    case .copenhagenLong: "Kopenhaski podpór bokiem, kostka na ławce"
    case .singleLegDeadlift: "Rumuński martwy ciąg na jednej nodze"
    case .stepUp: "Wejście na podwyższenie"
    case .singleLegCalfRaise: "Wspięcia na palce na jednej nodze"
    case .singleLegBridge: "Mostek biodrowy na jednej nodze"
    case .squatJump: "Wyskok z przysiadu"
    case .benchPress: "Wyciskanie na ławce lub pompki"
    case .row: "Wiosłowanie (hantla, wyciąg lub australijskie)"
    case .chinUp: "Podciąganie lub ściąganie drążka wyciągu"
    case .overheadPress: "Wyciskanie nad głowę"
    case .coreCircuit: "Piłkarski obwód core"
    case .frontPlank: "Plank na przedramionach"
    case .sidePlank: "Podpór bokiem"
    case .birdDog: "Bird-dog (klęk podparty, ręka i noga naprzemiennie)"
    case .deadBug: "Dead bug (leżąc na plecach, ręka i noga naprzemiennie)"
    case .singleLegBalance: "Stanie na jednej nodze"
    case .pallofPress: "Pallof press"
    case .suitcaseCarry: "Spacer z ciężarem w jednej ręce (ciężko)"
    case .rollout: "Rollout z kółkiem lub piłką"
    case .rotationalThrow: "Rzut z rotacją (wyciąg lub piłka lekarska)"
    case .hardSwim: "Mocne pływanie"
    case .hardBike: "Mocny odcinek na rowerze"
    case .bikeSprint: "Sprint na rowerze na maksa"
    case .hardMinute: "Mocna minuta (rower lub bieg)"
    case .hipStretches: "Rozciąganie zginaczy bioder i przywodzicieli"
    case .thoracicRotation: "Rotacje odcinka piersiowego"
    case .ankleMobility: "Mobilność stawów skokowych"
    case .gluteBridge: "Mostek biodrowy"
    case .legSwings: "Wymachy nóg"
    case .oneLegStance: "Stanie na jednej nodze, kolano lekko ugięte"
    case .oneLegStanceEyesClosed: "Stanie na jednej nodze z zamkniętymi oczami"
    case .oneLegStanceCushion: "Stanie na jednej nodze na poduszce lub desce do balansu"
    case .calfRaise: "Wspięcia na palce obunóż"
    case .smallHops: "Małe podskoki na jednej nodze w miejscu"
    case .stepCalfRaise: "Wspięcia na jednej nodze na krawędzi stopnia"
    case .slowLowering: "W górę na dwóch, powoli w dół na jednej"
    case .seatedCalfRaise: "Wspięcia na palce siedząc, plecak na kolanach"
    case .reboundCalfRaise: "Szybkie sprężyste wspięcia"
    case .wallSit: "Krzesełko przy ścianie, kolana ok. 60°"
    case .stepDown: "Zejście z niskiego stopnia"
    case .catCamel: "Koci grzbiet"
    case .backSquat: "Przysiad ze sztangą na plecach"
    case .gobletSquat: "Przysiad goblet (hantla przy klatce)"
    case .legPress: "Wypychanie nogami na suwnicy"
    case .isoSquatPins: "Izometryczny przysiad o zabezpieczenia"
    case .legExtension: "Prostowanie nóg na maszynie"
    case .boxJump: "Wskok na skrzynię"
    case .trapBarJump: "Wyskok z trap barem"
    case .trapBarDeadlift: "Martwy ciąg z trap barem"
    case .romanianDeadlift: "Rumuński martwy ciąg"
    case .hipThrust: "Hip thrust (plecy na ławce)"
    case .kettlebellSwing: "Swing z kettlebell"
    case .isoMidThighPull: "Izometryczne ciągnięcie na wysokości ud"
    case .reverseLunge: "Wykrok w tył"
    case .forwardLunge: "Wykrok w przód"
    case .splitSquatHold: "Utrzymanie w wykroku"
    case .splitSquatJump: "Wyskoki w wykroku"
    case .lyingLegCurl: "Uginanie nóg leżąc na maszynie"
    case .copenhagenHold: "Kopenhaskie utrzymanie"
    case .calfRaiseHold: "Utrzymanie na palcach"
    case .hollowHold: "Hollow hold (łódeczka)"
    case .pallofHold: "Pallof – utrzymanie"
    case .cableWoodchop: "Drwal na wyciągu"
    case .medBallSlam: "Slam piłką lekarską"
    case .barbellBenchPress: "Wyciskanie sztangi na ławce"
    case .dumbbellBenchPress: "Wyciskanie hantli na ławce"
    case .inclineDumbbellPress: "Wyciskanie hantli na skosie"
    case .pushUp: "Pompka"
    case .plyoPushUp: "Pompka pliometryczna"
    case .medBallChestPass: "Podanie piłką lekarską sprzed klatki"
    case .pushUpHold: "Utrzymanie w pompce"
    case .chestFly: "Rozpiętki (hantle lub wyciąg)"
    case .dips: "Pompki na poręczach"
    case .pullUp: "Podciąganie nachwytem lub podchwytem"
    case .latPulldown: "Ściąganie drążka wyciągu do klatki"
    case .chinUpHold: "Utrzymanie w podciągnięciu"
    case .barbellRow: "Wiosłowanie sztangą w opadzie"
    case .dumbbellRow: "Wiosłowanie hantlą jednorącz"
    case .seatedCableRow: "Przyciąganie linki wyciągu siedząc"
    case .invertedRow: "Podciąganie w zwisie leżąc (pod drążkiem)"
    case .dumbbellShoulderPress: "Wyciskanie hantli nad głowę"
    case .pushPress: "Push press (wyciskanie z pomocą nóg)"
    case .lateralRaise: "Unoszenie hantli bokiem"
    case .facePull: "Face pull (linka do twarzy)"
    case .bandPullApart: "Rozciąganie gumy przed klatką"
    case .underhandChinUp: "Podciąganie podchwytem"
    case .closeGripPushUp: "Pompki wąskie"
    case .bicepsCurl: "Uginanie ramion z hantlami"
    case .hammerCurl: "Uginanie ramion chwytem młotkowym"
    case .tricepsPushdown: "Prostowanie ramion na wyciągu lub z gumą"
    case .overheadTricepsExtension: "Prostowanie ramion nad głową"
    case .ankleEversionPress: "Nacisk stopą na zewnątrz bez ruchu"
    case .ankleEversionBand: "Skręt stopy na zewnątrz z gumą"
    case .adductorSqueeze: "Ściskanie kolanami w leżeniu na plecach"
    case .bandAdduction: "Przyciąganie nogi w staniu z gumą"
    case .sideLyingAbduction: "Unoszenie górnej nogi w leżeniu na boku"
    case .bandSideWalk: "Kroki w bok z mini gumą"
    case .bridgeWalkout: "Mostek z małymi krokami na piętach"
    case .slidingLegCurl: "Uginanie nóg ślizgiem na ręczniku"
    case .bandLegCurl: "Uginanie nogi na brzuchu z mini gumą"
    }
}
