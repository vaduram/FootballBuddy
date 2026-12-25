import Foundation

extension GuidedStrings {
    static let pl = GuidedStrings(
        startOnWatch: "Uruchom na zegarku",
        startAgainOnWatch: "Uruchom ponownie na zegarku",
        sentToWatch: "Wysłano na zegarek. Otwórz tam Football Buddy i stuknij Start.",
        watchAppMissing: "Na twoim Apple Watch nie ma Football Buddy.",
        openingOnWatch: "Otwieram Football Buddy na zegarku…",
        openedOnWatch: "Football Buddy jest otwarty na zegarku. Sprawdź tam plan i stuknij Start.",
        watchNotPaired: "Z tym iPhone'em nie jest sparowany żaden Apple Watch.",
        watchNotReached: "Zegarek nie otworzył aplikacji. Wybudź go i trzymaj blisko iPhone'a: trening czeka w Football Buddy w „Treningach z prowadzeniem”.",
        doneAfterWatch: "Zegarek zapisze trening, gdy go na nim skończysz. Stuknij „Zrobione” tylko wtedy, gdy robiłeś go bez zegarka.",

        title: "Treningi z prowadzeniem",
        newFromPhone: "Nowy z iPhone'a",
        waitingForPlan: "Pobieram trening z iPhone'a…",
        plansOnWatch: "Treningi na zegarku",
        updateWatchApp: "Zaktualizuj Football Buddy na tym zegarku, aby otworzyć plan z iPhone'a.",
        emptyList: "Wybierz trening na iPhonie i stuknij „Uruchom na zegarku”. Pięć ostatnich zostaje tutaj, także bez telefonu.",
        aboutMinutes: { "ok. \($0) min" },
        start: "Start",
        getReady: "Przygotuj się",

        setOf: { "Seria \($0) z \($1)" },
        repOf: { "Powtórzenie \($0) z \($1)" },
        roundOf: { "Runda \($0) z \($1)" },
        sideOf: { "Strona \($0) z \($1)" },
        rest: "Przerwa",
        next: { "Dalej: \($0)" },
        lastBlock: "Ostatni",
        shortExercise: polishShortExercise,
        repsLabel: "powtórzenia",
        tapDone: "Stuknij Gotowe, gdy skończysz.",
        goWhenReady: "Ruszaj, kiedy chcesz.",
        done: "Gotowe",
        skip: "Pomiń",
        pause: "Pauza",
        resume: "Wznów",
        end: "Zakończ",
        endQuestion: "Zakończyć trening?",
        endAndSave: "Zakończ i zapisz",
        discard: "Odrzuć",
        paused: "Wstrzymano",
        heartBelow: "Poniżej celu",
        heartInRange: "W celu",
        heartAbove: "Powyżej celu",
        heartRising: "Tętno jeszcze rośnie",
        target: { "Cel \($0)" },
        lastRep: { "Ostatnie powtórzenie: \($0) m" },

        paceSection: "Tempo",
        paceNone: "Bez celu",
        paceHint: "Dla biegów w części głównej. Poza tempem pokazuje to ekran, a nadgarstek daje znać mniej więcej raz na minutę. Dalej od tempa = dłużej i mocniej.",
        paceTaps: "Stuknięcia tempa",
        paceStyleTaps: "Na nadgarstku: brzęczenie = zwolnij · podwójne stuknięcie = przyspiesz",
        paceStyleOff: "Tylko na ekranie",
        restByHeartRate: "Następne powtórzenie według tętna",
        restRule: { "Następne powtórzenie przy \($0) lub mniej, w granicach przerwy. Sprinty nigdy nie mają krótszej przerwy niż w planie." },

        restUntil: { "Przerwa do \($0)" },
        restAtLeast: { "Co najmniej \($0)" },
        restAtMost: { "Najwyżej \($0)" },
        restReady: "Tętno spadło: przygotuj się",
        restNoHeartRate: "Bez tętna: przerwa według czasu",
        heartRecovering: "Spada",

        saved: "Trening zapisany",
        batterySaved: "Słaba bateria: trening zapisany",
        effortValue: { "Wysiłek \($0)/10" },
        blocksDone: { "Zrobione: \($0) z \($1)" },
        countsInLoad: "Na iPhonie liczy się do obciążenia i zmęczenia jak każdy dodatkowy trening.",
        notInLoad: "Bez oceny wysiłku nie liczy się jeszcze do obciążenia i zmęczenia. Oceń go na iPhonie.",
        waitsForPhone: "Trafi na iPhone'a, gdy będzie w pobliżu.",

        planDone: "Plan wykonany",
        freeRunHint: "Biegnij dalej, jak długo chcesz. Nadal się liczy.",
        summaryAverage: "śr.",
        summaryMaximum: "maks.",
        summaryFastestKm: "Najszybszy km",
        summaryOnTarget: { "\($0)/\($1) w celu" },
        summaryFreePart: { "Wolny bieg: \($0)" },

        combineTitle: "Połącz biegi",
        addPart: "Dodaj część",
        removePart: "Usuń dodaną część",
        partsRule: "Jedna rozgrzewka, 3 min marszu między częściami, jedno schłodzenie.",
        speedFirst: "Sprinty na maksa najlepiej robić na świeżo, więc na początku.",
        swapOrder: "Najpierw sprinty",
        nothingToAdd: "Nic więcej dziś nie pasuje.",
        moveUp: "W górę",
        moveDown: "W dół"
    )
}

private let polishShortExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Trucht lub rower"
    case .dynamicDrills: "Ćwiczenia dynamiczne"
    case .progressiveRuns: "Biegi narastające"
    case .buildUps: "Rozbiegi"
    case .warmUpSets: "Serie rozgrzewkowe"
    case .submaxJumps: "Skoki próbne"
    case .armShoulderWarmUp: "Rozgrzewka ramion"
    case .easyCoolDown: "Lekkie schłodzenie"
    case .walk: "Marsz"
    case .easySpin: "Lekkie kręcenie"
    case .easySwim: "Lekkie pływanie"
    case .waterWalking: "Chodzenie w wodzie"
    case .easyRun: "Lekki bieg"
    case .recoveryJog: "Bardzo lekki trucht"
    case .hardRun: "Mocny bieg"
    case .run15: "Bieg"
    case .shuttle30: "Bieg wahadłowy"
    case .flyingSprint: "Sprint lotny"
    case .hillSprint: "Sprint pod górę"
    case .freeSprint: "Sprint, różne starty"
    case .flatAcceleration: "Przyspieszenie"
    case .repeatedSprint: "Sprint"
    case .uphillRun: "Bieg pod górę"
    case .allOutRun: "Bieg na maksa"
    case .smallSidedGame: "Gra w małych grupach"
    case .strides: "Przebieżki"
    case .squat: "Przysiad"
    case .splitSquatRearFoot: "Przysiad bułgarski"
    case .nordic: "Nordic curl"
    case .standingCalfRaise: "Wspięcia na palce"
    case .splitSquat: "Przysiad w wykroku"
    case .countermovementJump: "Wyskok z zamachem"
    case .broadJump: "Skok w dal"
    case .lateralBound: "Skok w bok"
    case .pogoHops: "Sprężyste podskoki"
    case .singleLegHop: "Skok na 1 nodze"
    case .sideLyingAdduction: "Przywodzenie bokiem"
    case .copenhagenShort: "Kopenhaski, kolano"
    case .copenhagenLong: "Kopenhaski, kostka"
    case .singleLegDeadlift: "Martwy ciąg 1 noga"
    case .stepUp: "Wejście na stopień"
    case .singleLegCalfRaise: "Wspięcia 1 noga"
    case .singleLegBridge: "Mostek 1 noga"
    case .squatJump: "Wyskok z przysiadu"
    case .benchPress: "Ławka lub pompki"
    case .row: "Wiosłowanie"
    case .chinUp: "Podciąganie"
    case .overheadPress: "Wyciskanie nad głowę"
    case .coreCircuit: "Obwód core"
    case .frontPlank: "Plank"
    case .sidePlank: "Podpór bokiem"
    case .birdDog: "Bird-dog"
    case .deadBug: "Dead bug"
    case .singleLegBalance: "Stanie na 1 nodze"
    case .pallofPress: "Pallof press"
    case .suitcaseCarry: "Spacer z ciężarem"
    case .rollout: "Rollout"
    case .rotationalThrow: "Rzut z rotacją"
    case .hardSwim: "Mocne pływanie"
    case .hardBike: "Mocno na rowerze"
    case .bikeSprint: "Sprint na rowerze"
    case .hardMinute: "Mocna minuta"
    case .hipStretches: "Rozciąganie bioder"
    case .thoracicRotation: "Rotacje tułowia"
    case .ankleMobility: "Mobilność kostek"
    case .gluteBridge: "Mostek biodrowy"
    case .legSwings: "Wymachy nóg"
    case .oneLegStance: "Stanie na 1 nodze"
    case .oneLegStanceEyesClosed: "Oczy zamknięte"
    case .oneLegStanceCushion: "Stanie na poduszce"
    case .calfRaise: "Wspięcia obunóż"
    case .smallHops: "Małe podskoki"
    case .stepCalfRaise: "Wspięcia na stopniu"
    case .slowLowering: "Powolne opuszczanie"
    case .seatedCalfRaise: "Wspięcia siedząc"
    case .reboundCalfRaise: "Sprężyste wspięcia"
    case .wallSit: "Krzesełko"
    case .stepDown: "Zejście ze stopnia"
    case .catCamel: "Koci grzbiet"
    case .backSquat: "Przysiad ze sztangą"
    case .gobletSquat: "Przysiad goblet"
    case .legPress: "Suwnica"
    case .isoSquatPins: "Przysiad izometr."
    case .legExtension: "Prostowanie nóg"
    case .boxJump: "Wskok na skrzynię"
    case .trapBarJump: "Wyskok z trap barem"
    case .trapBarDeadlift: "Martwy ciąg trap bar"
    case .romanianDeadlift: "Rumuński martwy ciąg"
    case .hipThrust: "Hip thrust"
    case .kettlebellSwing: "Swing kettlebell"
    case .isoMidThighPull: "Ciąg izometryczny"
    case .reverseLunge: "Wykrok w tył"
    case .forwardLunge: "Wykrok w przód"
    case .splitSquatHold: "Wykrok – utrzymanie"
    case .splitSquatJump: "Wyskoki w wykroku"
    case .lyingLegCurl: "Uginanie nóg"
    case .copenhagenHold: "Kopenhaskie utrzym."
    case .calfRaiseHold: "Na palcach"
    case .hollowHold: "Łódeczka"
    case .pallofHold: "Pallof – utrzymanie"
    case .cableWoodchop: "Drwal"
    case .medBallSlam: "Slam piłką"
    case .barbellBenchPress: "Wyciskanie na ławce"
    case .dumbbellBenchPress: "Wyciskanie hantli"
    case .inclineDumbbellPress: "Wyciskanie skos"
    case .pushUp: "Pompka"
    case .plyoPushUp: "Pompka plio"
    case .medBallChestPass: "Podanie piłką"
    case .pushUpHold: "Pompka – utrzymanie"
    case .chestFly: "Rozpiętki"
    case .dips: "Poręcze"
    case .pullUp: "Podciąganie"
    case .latPulldown: "Ściąganie drążka"
    case .chinUpHold: "Zwis w podciągnięciu"
    case .barbellRow: "Wiosłowanie sztangą"
    case .dumbbellRow: "Wiosłowanie hantlą"
    case .seatedCableRow: "Wiosłowanie wyciąg"
    case .invertedRow: "Zwis leżąc"
    case .dumbbellShoulderPress: "Wyciskanie nad głowę"
    case .pushPress: "Push press"
    case .lateralRaise: "Unoszenie bokiem"
    case .facePull: "Face pull"
    case .bandPullApart: "Rozciąganie gumy"
    case .underhandChinUp: "Podciąganie podchwyt"
    case .closeGripPushUp: "Wąskie pompki"
    case .bicepsCurl: "Uginanie ramion"
    case .hammerCurl: "Młotki"
    case .tricepsPushdown: "Triceps na wyciągu"
    case .overheadTricepsExtension: "Triceps nad głową"
    case .ankleEversionPress: "Nacisk stopą"
    case .ankleEversionBand: "Stopa z gumą"
    case .adductorSqueeze: "Ściskanie kolanami"
    case .bandAdduction: "Przyciąganie z gumą"
    case .sideLyingAbduction: "Unoszenie bokiem"
    case .bandSideWalk: "Kroki z gumą"
    case .bridgeWalkout: "Kroki w mostku"
    case .slidingLegCurl: "Uginanie ślizgiem"
    case .bandLegCurl: "Uginanie z gumą"
    }
}
