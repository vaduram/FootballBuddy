import Foundation

extension GuidedStrings {
    static let cs = GuidedStrings(
        startOnWatch: "Spustit na hodinkách",
        startAgainOnWatch: "Spustit znovu na hodinkách",
        sentToWatch: "Odesláno do hodinek. Otevři v nich Football Buddy a ťukni na Začít.",
        watchAppMissing: "Football Buddy v tvých Apple Watch není.",
        openingOnWatch: "Otevírám Football Buddy v hodinkách…",
        openedOnWatch: "Football Buddy je v hodinkách otevřený. Zkontroluj tam plán a ťukni na Začít.",
        watchNotPaired: "S tímto iPhonem nejsou spárované žádné Apple Watch.",
        watchNotReached: "Hodinky aplikaci neotevřely. Probuď je a měj je u iPhonu: trénink na tebe čeká ve Football Buddy ve Vedených trénincích.",
        doneAfterWatch: "Hodinky trénink zapíšou, až ho na nich dokončíš. Na Hotovo ťukni, jen když jsi ho dělal bez hodinek.",

        title: "Vedené tréninky",
        newFromPhone: "Nový z iPhonu",
        waitingForPlan: "Načítám trénink z iPhonu…",
        plansOnWatch: "Tréninky v hodinkách",
        updateWatchApp: "Aktualizuj Football Buddy na hodinkách, ať otevřeš plán z iPhonu.",
        emptyList: "Vyber trénink v iPhonu a ťukni na Spustit na hodinkách. Posledních pět tu zůstane i bez telefonu.",
        aboutMinutes: { "asi \($0) min" },
        start: "Začít",
        getReady: "Připrav se",

        setOf: { "Série \($0) z \($1)" },
        repOf: { "Úsek \($0) z \($1)" },
        roundOf: { "Kolo \($0) z \($1)" },
        sideOf: { "Strana \($0) z \($1)" },
        rest: "Pauza",
        next: { "Další: \($0)" },
        lastBlock: "Poslední",
        shortExercise: czechShortExercise,
        repsLabel: "opakování",
        tapDone: "Až skončíš, ťukni na Hotovo.",
        goWhenReady: "Vyraz, až budeš chtít.",
        done: "Hotovo",
        skip: "Přeskočit",
        pause: "Pozastavit",
        resume: "Pokračovat",
        end: "Ukončit",
        endQuestion: "Ukončit trénink?",
        endAndSave: "Ukončit a uložit",
        discard: "Zahodit",
        paused: "Pozastaveno",
        heartBelow: "Pod cílem",
        heartInRange: "V cíli",
        heartAbove: "Nad cílem",
        heartRising: "Tep ještě stoupá",
        target: { "Cíl \($0)" },
        lastRep: { "Poslední úsek: \($0) m" },

        paceSection: "Tempo",
        paceNone: "Bez cíle",
        paceHint: "Pro běhy hlavní části. Mimo tempo to ukáže displej a zhruba jednou za minutu zabrní zápěstí. Dál od tempa = delší a silnější.",
        paceTaps: "Upozornění na tempo",
        paceStyleTaps: "Ťuky na zápěstí: bzučení = zpomal · dvojitý ťuk = zrychli",
        paceStyleOff: "Jen na displeji",
        restByHeartRate: "Další úsek podle tepu",
        restRule: { "Další úsek při tepu \($0) a méně, v mezích pauzy. Sprinty nikdy neodpočívají kratší dobu, než je v plánu." },

        restUntil: { "Pauza do \($0)" },
        restAtLeast: { "Aspoň \($0)" },
        restAtMost: { "Nejvýš \($0)" },
        restReady: "Tep klesl: připrav se",
        restNoHeartRate: "Bez tepu: pauza podle času",
        heartRecovering: "Klesá",

        saved: "Trénink uložen",
        batterySaved: "Slabá baterie: trénink uložen",
        effortValue: { "Námaha \($0)/10" },
        blocksDone: { "Splněno: \($0) z \($1)" },
        countsInLoad: "V iPhonu se započítá do zátěže a únavy jako každý trénink navíc.",
        notInLoad: "Bez hodnocení námahy se do zátěže a únavy zatím nezapočítá. Ohodnoť ho v iPhonu.",
        waitsForPhone: "Do iPhonu se pošle, až bude poblíž.",

        planDone: "Plán hotov",
        freeRunHint: "Běž dál, jak dlouho chceš. Stále se to počítá.",
        summaryAverage: "prům.",
        summaryMaximum: "max",
        summaryFastestKm: "Nejrychlejší km",
        summaryOnTarget: { "\($0)/\($1) v cíli" },
        summaryFreePart: { "Volný běh: \($0)" },

        combineTitle: "Spojit běhy",
        addPart: "Přidat část",
        removePart: "Odebrat přidanou část",
        partsRule: "Jedno rozcvičení, mezi částmi 3 min chůze, jedno vyklusání.",
        speedFirst: "Sprinty jdou nejlíp s čerstvýma nohama, tedy na začátek.",
        swapOrder: "Sprinty napřed",
        nothingToAdd: "Nic dalšího se dnes nehodí.",
        moveUp: "Posunout nahoru",
        moveDown: "Posunout dolů"
    )
}

private let czechShortExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Lehký klus/kolo"
    case .dynamicDrills: "Běžecká abeceda"
    case .progressiveRuns: "Stupňované běhy"
    case .buildUps: "Rozběhy"
    case .warmUpSets: "Zahřívací série"
    case .submaxJumps: "Zkušební skoky"
    case .armShoulderWarmUp: "Rozcvičení paží"
    case .easyCoolDown: "Lehké vyklusání"
    case .walk: "Chůze"
    case .easySpin: "Lehké šlapání"
    case .easySwim: "Lehké plavání"
    case .waterWalking: "Chůze ve vodě"
    case .easyRun: "Lehký běh"
    case .recoveryJog: "Velmi lehký klus"
    case .hardRun: "Tvrdý běh"
    case .run15: "Běh"
    case .shuttle30: "Člunkový běh"
    case .flyingSprint: "Letmý sprint"
    case .hillSprint: "Sprint do kopce"
    case .freeSprint: "Sprint, různé starty"
    case .flatAcceleration: "Akcelerace"
    case .repeatedSprint: "Sprint"
    case .uphillRun: "Běh do kopce"
    case .allOutRun: "Běh naplno"
    case .smallSidedGame: "Hra v malém počtu"
    case .strides: "Rovinky"
    case .squat: "Dřep"
    case .splitSquatRearFoot: "Bulharský dřep"
    case .nordic: "Severské zakopávání"
    case .standingCalfRaise: "Výpony ve stoje"
    case .splitSquat: "Dřep ve výpadu"
    case .countermovementJump: "Výskok s podřepem"
    case .broadJump: "Skok z místa"
    case .lateralBound: "Odraz do strany"
    case .pogoHops: "Pérovací poskoky"
    case .singleLegHop: "Skok na jedné noze"
    case .sideLyingAdduction: "Přitahování vleže"
    case .copenhagenShort: "Kodaňský, koleno"
    case .copenhagenLong: "Kodaňský, kotník"
    case .singleLegDeadlift: "Mrtvý tah, 1 noha"
    case .stepUp: "Výstup na stupínek"
    case .singleLegCalfRaise: "Výpony na 1 noze"
    case .singleLegBridge: "Most na 1 noze"
    case .squatJump: "Výskok z dřepu"
    case .benchPress: "Bench nebo kliky"
    case .row: "Přítahy"
    case .chinUp: "Shyby"
    case .overheadPress: "Tlaky nad hlavu"
    case .coreCircuit: "Okruh na střed těla"
    case .frontPlank: "Plank"
    case .sidePlank: "Boční plank"
    case .birdDog: "Bird-dog"
    case .deadBug: "Dead bug"
    case .singleLegBalance: "Stoj na 1 noze"
    case .pallofPress: "Pallof press"
    case .suitcaseCarry: "Nošení v 1 ruce"
    case .rollout: "Rollout"
    case .rotationalThrow: "Rotační hod"
    case .hardSwim: "Tvrdé plavání"
    case .hardBike: "Tvrdě na kole"
    case .bikeSprint: "Sprint na kole"
    case .hardMinute: "Tvrdá minuta"
    case .hipStretches: "Protažení kyčlí"
    case .thoracicRotation: "Rotace hrudníku"
    case .ankleMobility: "Mobilita kotníků"
    case .gluteBridge: "Most"
    case .legSwings: "Švihy nohou"
    case .oneLegStance: "Stoj na 1 noze"
    case .oneLegStanceEyesClosed: "Stoj, zavřené oči"
    case .oneLegStanceCushion: "Stoj na polštáři"
    case .calfRaise: "Výpony obounož"
    case .smallHops: "Malé poskoky"
    case .stepCalfRaise: "Výpony na schodu"
    case .slowLowering: "Pomalé spouštění"
    case .seatedCalfRaise: "Výpony vsedě"
    case .reboundCalfRaise: "Pérovací výpony"
    case .wallSit: "Sed u zdi"
    case .stepDown: "Sestup ze schodu"
    case .catCamel: "Kočičí hřbet"
    case .backSquat: "Dřep s činkou"
    case .gobletSquat: "Goblet dřep"
    case .legPress: "Legpress"
    case .isoSquatPins: "Izometrický dřep"
    case .legExtension: "Předkopávání"
    case .boxJump: "Výskok na bednu"
    case .trapBarJump: "Výskok s trap barem"
    case .trapBarDeadlift: "Tah s trap barem"
    case .romanianDeadlift: "Rumunský tah"
    case .hipThrust: "Hip thrust"
    case .kettlebellSwing: "Švih s kettlebellem"
    case .isoMidThighPull: "Izometrický tah"
    case .reverseLunge: "Výpad vzad"
    case .forwardLunge: "Výpad vpřed"
    case .splitSquatHold: "Výdrž ve výpadu"
    case .splitSquatJump: "Přeskoky ve výpadu"
    case .lyingLegCurl: "Zakopávání vleže"
    case .copenhagenHold: "Kodaňská výdrž"
    case .calfRaiseHold: "Výdrž ve výponu"
    case .hollowHold: "Lodička"
    case .pallofHold: "Pallofova výdrž"
    case .cableWoodchop: "Dřevorubec"
    case .medBallSlam: "Slam medicinbalem"
    case .barbellBenchPress: "Bench press"
    case .dumbbellBenchPress: "Tlak s jednoručkami"
    case .inclineDumbbellPress: "Tlak na šikmé"
    case .pushUp: "Klik"
    case .plyoPushUp: "Švihový klik"
    case .medBallChestPass: "Hod od prsou"
    case .pushUpHold: "Výdrž v kliku"
    case .chestFly: "Rozpažování"
    case .dips: "Bradla"
    case .pullUp: "Shyby"
    case .latPulldown: "Stahování kladky"
    case .chinUpHold: "Výdrž ve shybu"
    case .barbellRow: "Přítah činky"
    case .dumbbellRow: "Přítah jednoručky"
    case .seatedCableRow: "Přítah kladky"
    case .invertedRow: "Přítahy pod hrazdou"
    case .dumbbellShoulderPress: "Tlak nad hlavu"
    case .pushPress: "Push press"
    case .lateralRaise: "Upažování"
    case .facePull: "Face pull"
    case .bandPullApart: "Roztahování gumy"
    case .underhandChinUp: "Shyby podhmatem"
    case .closeGripPushUp: "Úzké kliky"
    case .bicepsCurl: "Bicepsový zdvih"
    case .hammerCurl: "Kladivový zdvih"
    case .tricepsPushdown: "Stahování na triceps"
    case .overheadTricepsExtension: "Tlaky za hlavou"
    case .ankleEversionPress: "Tlak chodidlem"
    case .ankleEversionBand: "Chodidlo s gumou"
    case .adductorSqueeze: "Stisk koleny"
    case .bandAdduction: "Přitahování s gumou"
    case .sideLyingAbduction: "Unožování vleže"
    case .bandSideWalk: "Úkroky s gumou"
    case .bridgeWalkout: "Odkračování v mostu"
    case .slidingLegCurl: "Zakopávání skluzem"
    case .bandLegCurl: "Zakopávání s gumou"
    }
}
