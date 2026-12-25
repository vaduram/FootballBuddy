import Foundation

extension GuidedStrings {
    static let de = GuidedStrings(
        startOnWatch: "Auf der Watch starten",
        startAgainOnWatch: "Erneut auf der Watch starten",
        sentToWatch: "An deine Watch gesendet. Öffne dort Football Buddy und tippe auf Starten.",
        watchAppMissing: "Football Buddy ist nicht auf deiner Apple Watch.",
        openingOnWatch: "Football Buddy wird auf deiner Watch geöffnet …",
        openedOnWatch: "Football Buddy ist auf deiner Watch offen. Prüfe dort den Plan und tippe auf Starten.",
        watchNotPaired: "Mit diesem iPhone ist keine Apple Watch gekoppelt.",
        watchNotReached: "Deine Watch hat die App nicht geöffnet. Wecke sie und halte sie in der Nähe des iPhone: Die Einheit wartet in Football Buddy unter „Geführte Einheiten“.",
        doneAfterWatch: "Die Uhr trägt die Einheit ein, wenn du sie dort beendest. Tippe nur auf „Erledigt“, wenn du sie ohne Uhr gemacht hast.",

        title: "Geführte Einheiten",
        newFromPhone: "Neu vom iPhone",
        waitingForPlan: "Einheit kommt vom iPhone …",
        plansOnWatch: "Einheiten auf der Uhr",
        updateWatchApp: "Aktualisiere Football Buddy auf dieser Uhr, um den Plan vom iPhone zu öffnen.",
        emptyList: "Wähle auf dem iPhone eine Einheit und tippe auf „Auf der Watch starten“. Die letzten fünf bleiben hier, auch ohne iPhone.",
        aboutMinutes: { "etwa \($0) Min." },
        start: "Starten",
        getReady: "Mach dich bereit",

        setOf: { "Satz \($0) von \($1)" },
        repOf: { "Durchgang \($0) von \($1)" },
        roundOf: { "Runde \($0) von \($1)" },
        sideOf: { "Seite \($0) von \($1)" },
        rest: "Pause",
        next: { "Danach: \($0)" },
        lastBlock: "Der letzte Abschnitt",
        shortExercise: germanShortExercise,
        repsLabel: "Wiederholungen",
        tapDone: "Tippe auf Fertig, wenn du durch bist.",
        goWhenReady: "Los, sobald du bereit bist.",
        done: "Fertig",
        skip: "Überspringen",
        pause: "Anhalten",
        resume: "Weiter",
        end: "Beenden",
        endQuestion: "Einheit beenden?",
        endAndSave: "Beenden und sichern",
        discard: "Verwerfen",
        paused: "Angehalten",
        heartBelow: "Unter dem Ziel",
        heartInRange: "Im Ziel",
        heartAbove: "Über dem Ziel",
        heartRising: "Puls steigt noch",
        target: { "Ziel \($0)" },
        lastRep: { "Letzter Durchgang: \($0) m" },

        paceSection: "Tempo",
        paceNone: "Kein Ziel",
        paceHint: "Für die Läufe im Hauptteil. Abseits des Tempos zeigt es die Anzeige, und das Handgelenk meldet sich etwa einmal pro Minute. Weiter weg = länger und stärker.",
        paceTaps: "Tempo-Tippen",
        paceStyleTaps: "Tippen am Handgelenk: Brummen = langsamer · Doppeltippen = schneller",
        paceStyleOff: "Nur Anzeige",
        restByHeartRate: "Nächster Durchgang nach Puls",
        restRule: { "Nächster Durchgang bei \($0) oder weniger, in den Grenzen der Pause. Sprints pausieren nie kürzer als geplant." },

        restUntil: { "Pause bis \($0)" },
        restAtLeast: { "Mindestens \($0)" },
        restAtMost: { "Höchstens \($0)" },
        restReady: "Puls unten: mach dich bereit",
        restNoHeartRate: "Kein Puls: Pause nach Zeit",
        heartRecovering: "Sinkt",

        saved: "Einheit gesichert",
        batterySaved: "Akku schwach: Einheit gesichert",
        effortValue: { "Anstrengung \($0)/10" },
        blocksDone: { "Geschafft: \($0) von \($1)" },
        countsInLoad: "Auf dem iPhone zählt sie wie jede Zusatzeinheit zu Belastung und Ermüdung.",
        notInLoad: "Ohne Anstrengungsbewertung zählt sie noch nicht zu Belastung und Ermüdung. Bewerte sie auf dem iPhone.",
        waitsForPhone: "Sie geht ans iPhone, sobald es in der Nähe ist.",

        planDone: "Plan geschafft",
        freeRunHint: "Lauf weiter, so lange du willst. Es zählt weiter.",
        summaryAverage: "Ø",
        summaryMaximum: "max",
        summaryFastestKm: "Schnellster km",
        summaryOnTarget: { "\($0)/\($1) im Ziel" },
        summaryFreePart: { "Freier Lauf: \($0)" },

        combineTitle: "Läufe kombinieren",
        addPart: "Teil hinzufügen",
        removePart: "Hinzugefügten Teil entfernen",
        partsRule: "Ein Aufwärmen, zwischen den Teilen 3 Min. Gehen, ein Auslaufen.",
        speedFirst: "Maximale Sprints laufen frisch am besten, also zuerst.",
        swapOrder: "Sprints zuerst",
        nothingToAdd: "Heute passt nichts weiter.",
        moveUp: "Nach oben",
        moveDown: "Nach unten"
    )
}

private let germanShortExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Locker traben/Rad"
    case .dynamicDrills: "Lauf-ABC"
    case .progressiveRuns: "Steigerungsläufe"
    case .buildUps: "Anläufe"
    case .warmUpSets: "Aufwärmsätze"
    case .submaxJumps: "Probesprünge"
    case .armShoulderWarmUp: "Arme aufwärmen"
    case .easyCoolDown: "Locker auslaufen"
    case .walk: "Gehen"
    case .easySpin: "Locker radeln"
    case .easySwim: "Locker schwimmen"
    case .waterWalking: "Gehen im Wasser"
    case .easyRun: "Lockerer Lauf"
    case .recoveryJog: "Sehr locker traben"
    case .hardRun: "Harter Lauf"
    case .run15: "Lauf"
    case .shuttle30: "Pendellauf"
    case .flyingSprint: "Fliegender Sprint"
    case .hillSprint: "Bergsprint"
    case .freeSprint: "Startsprint"
    case .flatAcceleration: "Antritt flach"
    case .repeatedSprint: "Sprint"
    case .uphillRun: "Bergauflauf"
    case .allOutRun: "Voller Lauf"
    case .smallSidedGame: "Kleinfeldspiel"
    case .strides: "Steigerungen"
    case .squat: "Kniebeuge"
    case .splitSquatRearFoot: "Bulgarischer Squat"
    case .nordic: "Nordic Hamstring"
    case .standingCalfRaise: "Wadenheben"
    case .splitSquat: "Split Squat"
    case .countermovementJump: "Strecksprung"
    case .broadJump: "Standweitsprung"
    case .lateralBound: "Seitlicher Sprung"
    case .pogoHops: "Fußgelenksprünge"
    case .singleLegHop: "Einbeinsprung"
    case .sideLyingAdduction: "Adduktion seitlich"
    case .copenhagenShort: "Copenhagen, Knie"
    case .copenhagenLong: "Copenhagen, Knöchel"
    case .singleLegDeadlift: "Einbein-Kreuzheben"
    case .stepUp: "Step-up"
    case .singleLegCalfRaise: "Einbein-Wadenheben"
    case .singleLegBridge: "Einbein-Brücke"
    case .squatJump: "Hocksprung"
    case .benchPress: "Bank oder Liegestütz"
    case .row: "Rudern"
    case .chinUp: "Klimmzüge"
    case .overheadPress: "Schulterdrücken"
    case .coreCircuit: "Rumpfzirkel"
    case .frontPlank: "Unterarmstütz"
    case .sidePlank: "Seitstütz"
    case .birdDog: "Bird-Dog"
    case .deadBug: "Dead Bug"
    case .singleLegBalance: "Einbeinstand"
    case .pallofPress: "Pallof Press"
    case .suitcaseCarry: "Einarmig tragen"
    case .rollout: "Rollout"
    case .rotationalThrow: "Rotationswurf"
    case .hardSwim: "Hart schwimmen"
    case .hardBike: "Hart radeln"
    case .bikeSprint: "Radsprint"
    case .hardMinute: "Harte Minute"
    case .hipStretches: "Hüfte dehnen"
    case .thoracicRotation: "Oberkörper drehen"
    case .ankleMobility: "Fußgelenk-Mobilität"
    case .gluteBridge: "Hüftbrücke"
    case .legSwings: "Beinschwingen"
    case .oneLegStance: "Einbeinstand"
    case .oneLegStanceEyesClosed: "Augen zu, einbeinig"
    case .oneLegStanceCushion: "Stand auf Kissen"
    case .calfRaise: "Wadenheben, beide"
    case .smallHops: "Kleine Hüpfer"
    case .stepCalfRaise: "Wadenheben Stufe"
    case .slowLowering: "Langsam absenken"
    case .seatedCalfRaise: "Wadenheben sitzend"
    case .reboundCalfRaise: "Federnde Wadenheber"
    case .wallSit: "Wandsitzen"
    case .stepDown: "Step-down"
    case .catCamel: "Katze–Kuh"
    case .backSquat: "Kniebeuge"
    case .gobletSquat: "Goblet Squat"
    case .legPress: "Beinpresse"
    case .isoSquatPins: "Iso-Kniebeuge"
    case .legExtension: "Beinstrecker"
    case .boxJump: "Box Jump"
    case .trapBarJump: "Trap-Bar-Sprung"
    case .trapBarDeadlift: "Trap-Bar-Kreuzheben"
    case .romanianDeadlift: "Rumän. Kreuzheben"
    case .hipThrust: "Hip Thrust"
    case .kettlebellSwing: "Kettlebell-Swing"
    case .isoMidThighPull: "Iso-Zug"
    case .reverseLunge: "Ausfall rückwärts"
    case .forwardLunge: "Ausfall vorwärts"
    case .splitSquatHold: "Split-Squat halten"
    case .splitSquatJump: "Ausfallsprünge"
    case .lyingLegCurl: "Beinbeuger"
    case .copenhagenHold: "Copenhagen halten"
    case .calfRaiseHold: "Waden halten"
    case .hollowHold: "Hollow Hold"
    case .pallofHold: "Pallof halten"
    case .cableWoodchop: "Holzhacker"
    case .medBallSlam: "Ball-Slam"
    case .barbellBenchPress: "Bankdrücken"
    case .dumbbellBenchPress: "KH-Bankdrücken"
    case .inclineDumbbellPress: "Schrägbankdrücken"
    case .pushUp: "Liegestütz"
    case .plyoPushUp: "Plyo-Liegestütz"
    case .medBallChestPass: "Brustpass"
    case .pushUpHold: "Liegestütz halten"
    case .chestFly: "Fliegende"
    case .dips: "Dips"
    case .pullUp: "Klimmzug"
    case .latPulldown: "Latziehen"
    case .chinUpHold: "Klimmzug halten"
    case .barbellRow: "LH-Rudern"
    case .dumbbellRow: "KH-Rudern"
    case .seatedCableRow: "Kabelrudern"
    case .invertedRow: "Umgek. Rudern"
    case .dumbbellShoulderPress: "Schulterdrücken"
    case .pushPress: "Push Press"
    case .lateralRaise: "Seitheben"
    case .facePull: "Face Pull"
    case .bandPullApart: "Band ziehen"
    case .underhandChinUp: "Untergriff-Klimmzüge"
    case .closeGripPushUp: "Enge Liegestütze"
    case .bicepsCurl: "Bizepscurl"
    case .hammerCurl: "Hammercurl"
    case .tricepsPushdown: "Trizepsdrücken"
    case .overheadTricepsExtension: "Überkopfstrecken"
    case .ankleEversionPress: "Fußdrücken außen"
    case .ankleEversionBand: "Fußdrehen mit Band"
    case .adductorSqueeze: "Knie zusammendrücken"
    case .bandAdduction: "Beinziehen mit Band"
    case .sideLyingAbduction: "Seitliches Beinheben"
    case .bandSideWalk: "Seitschritt mit Band"
    case .bridgeWalkout: "Fersenschritte"
    case .slidingLegCurl: "Beinbeugen gleitend"
    case .bandLegCurl: "Beinbeugen mit Band"
    }
}
