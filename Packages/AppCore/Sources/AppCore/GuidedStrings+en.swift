import Foundation

extension GuidedStrings {
    static let en = GuidedStrings(
        startOnWatch: "Start on watch",
        startAgainOnWatch: "Start again on watch",
        sentToWatch: "Sent to your watch. Open Football Buddy there and tap Start.",
        watchAppMissing: "Football Buddy isn't on your Apple Watch.",
        openingOnWatch: "Opening Football Buddy on your watch…",
        openedOnWatch: "Football Buddy is open on your watch. Check the plan there and tap Start.",
        watchNotPaired: "No Apple Watch is paired with this iPhone.",
        watchNotReached: "Your watch didn't open the app. Wake the watch and keep it near the iPhone: the workout waits in Football Buddy under Guided workouts.",
        doneAfterWatch: "The watch logs this workout when you finish it there. Tap Done only if you did it without the watch.",

        title: "Guided workouts",
        newFromPhone: "New from iPhone",
        waitingForPlan: "Getting the workout from your iPhone…",
        plansOnWatch: "Workouts on this watch",
        updateWatchApp: "Update Football Buddy on this watch to open the plan from your iPhone.",
        emptyList: "Pick a workout on your iPhone and tap Start on watch. The last five stay here, also without the phone.",
        aboutMinutes: { "about \($0) min" },
        start: "Start",
        getReady: "Get ready",

        setOf: { "Set \($0) of \($1)" },
        repOf: { "Rep \($0) of \($1)" },
        roundOf: { "Round \($0) of \($1)" },
        sideOf: { "Side \($0) of \($1)" },
        rest: "Rest",
        next: { "Next: \($0)" },
        lastBlock: "Last one",
        shortExercise: englishShortExercise,
        repsLabel: "reps",
        tapDone: "Tap Done when you finish.",
        goWhenReady: "Go when you're ready.",
        done: "Done",
        skip: "Skip",
        pause: "Pause",
        resume: "Resume",
        end: "End",
        endQuestion: "End the workout?",
        endAndSave: "End and save",
        discard: "Discard",
        paused: "Paused",
        heartBelow: "Below target",
        heartInRange: "On target",
        heartAbove: "Above target",
        heartRising: "Heart rate still rising",
        target: { "Target \($0)" },
        lastRep: { "Last rep: \($0) m" },

        paceSection: "Pace",
        paceNone: "No target",
        paceHint: "For the runs of the main set. Off pace, the screen shows it and the wrist taps about once a minute. Further off = longer and stronger.",
        paceTaps: "Pace taps",
        paceStyleTaps: "Wrist taps: buzz = slow down · double tap = speed up",
        paceStyleOff: "Screen only",
        restByHeartRate: "Next rep by heart rate",
        restRule: { "Next rep at \($0) or lower, within the rest's limits. Sprints never rest less than planned." },

        restUntil: { "Rest to \($0)" },
        restAtLeast: { "At least \($0)" },
        restAtMost: { "At most \($0)" },
        restReady: "Heart rate down: get ready",
        restNoHeartRate: "No heart rate: rest on the clock",
        heartRecovering: "Coming down",

        saved: "Workout saved",
        batterySaved: "Battery low: workout saved",
        effortValue: { "Effort \($0)/10" },
        blocksDone: { "Done: \($0) of \($1)" },
        countsInLoad: "On your iPhone it counts in load and fatigue like any extra workout.",
        notInLoad: "Without an effort rating it doesn't count in load and fatigue yet. Rate it on your iPhone.",
        waitsForPhone: "It goes to your iPhone when it's near.",

        planDone: "Plan done",
        freeRunHint: "Keep going as long as you like. It still counts.",
        summaryAverage: "avg",
        summaryMaximum: "max",
        summaryFastestKm: "Fastest km",
        summaryOnTarget: { "\($0)/\($1) on target" },
        summaryFreePart: { "Free run: \($0)" },

        combineTitle: "Combine runs",
        addPart: "Add part",
        removePart: "Remove added part",
        partsRule: "One warm-up, a 3 min walk between parts, one cool-down.",
        speedFirst: "All-out speed goes best fresh, so first.",
        swapOrder: "Speed first",
        nothingToAdd: "Nothing else fits today.",
        moveUp: "Move up",
        moveDown: "Move down"
    )
}

private let englishShortExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Easy jog or bike"
    case .dynamicDrills: "Running drills"
    case .progressiveRuns: "Progressive runs"
    case .buildUps: "Build-ups"
    case .warmUpSets: "Warm-up sets"
    case .submaxJumps: "Practice jumps"
    case .armShoulderWarmUp: "Arm warm-up"
    case .easyCoolDown: "Easy cool-down"
    case .walk: "Walk"
    case .easySpin: "Easy spin"
    case .easySwim: "Easy swim"
    case .waterWalking: "Water walking"
    case .easyRun: "Easy run"
    case .recoveryJog: "Recovery jog"
    case .hardRun: "Hard run"
    case .run15: "Run"
    case .shuttle30: "Shuttle run"
    case .flyingSprint: "Flying sprint"
    case .hillSprint: "Hill sprint"
    case .freeSprint: "Varied-start sprint"
    case .flatAcceleration: "Acceleration"
    case .repeatedSprint: "Sprint"
    case .uphillRun: "Uphill run"
    case .allOutRun: "All-out run"
    case .smallSidedGame: "Small-sided game"
    case .strides: "Strides"
    case .squat: "Squat"
    case .splitSquatRearFoot: "Bulgarian squat"
    case .nordic: "Nordic hamstring"
    case .standingCalfRaise: "Calf raise"
    case .splitSquat: "Split squat"
    case .countermovementJump: "Vertical jump"
    case .broadJump: "Broad jump"
    case .lateralBound: "Lateral bound"
    case .pogoHops: "Pogo hops"
    case .singleLegHop: "One-leg hop"
    case .sideLyingAdduction: "Adductor lift"
    case .copenhagenShort: "Copenhagen, knee"
    case .copenhagenLong: "Copenhagen, ankle"
    case .singleLegDeadlift: "One-leg deadlift"
    case .stepUp: "Step-up"
    case .singleLegCalfRaise: "One-leg calf raise"
    case .singleLegBridge: "One-leg bridge"
    case .squatJump: "Squat jump"
    case .benchPress: "Bench or push-ups"
    case .row: "Row"
    case .chinUp: "Chin-ups"
    case .overheadPress: "Overhead press"
    case .coreCircuit: "Core circuit"
    case .frontPlank: "Plank"
    case .sidePlank: "Side plank"
    case .birdDog: "Bird-dog"
    case .deadBug: "Dead bug"
    case .singleLegBalance: "One-leg balance"
    case .pallofPress: "Pallof press"
    case .suitcaseCarry: "Suitcase carry"
    case .rollout: "Rollout"
    case .rotationalThrow: "Rotational throw"
    case .hardSwim: "Hard swim"
    case .hardBike: "Hard bike"
    case .bikeSprint: "Bike sprint"
    case .hardMinute: "Hard minute"
    case .hipStretches: "Hip stretches"
    case .thoracicRotation: "Upper-back turns"
    case .ankleMobility: "Ankle mobility"
    case .gluteBridge: "Glute bridge"
    case .legSwings: "Leg swings"
    case .oneLegStance: "One-leg stance"
    case .oneLegStanceEyesClosed: "Stance, eyes closed"
    case .oneLegStanceCushion: "Stance on cushion"
    case .calfRaise: "Two-leg calf raise"
    case .smallHops: "Small hops"
    case .stepCalfRaise: "Step calf raise"
    case .slowLowering: "Slow lowering"
    case .seatedCalfRaise: "Seated calf raise"
    case .reboundCalfRaise: "Rebound calf raise"
    case .wallSit: "Wall sit"
    case .stepDown: "Step-down"
    case .catCamel: "Cat–camel"
    case .backSquat: "Back squat"
    case .gobletSquat: "Goblet squat"
    case .legPress: "Leg press"
    case .isoSquatPins: "Iso squat"
    case .legExtension: "Leg extension"
    case .boxJump: "Box jump"
    case .trapBarJump: "Trap-bar jump"
    case .trapBarDeadlift: "Trap-bar deadlift"
    case .romanianDeadlift: "Romanian deadlift"
    case .hipThrust: "Hip thrust"
    case .kettlebellSwing: "Kettlebell swing"
    case .isoMidThighPull: "Iso mid-thigh pull"
    case .reverseLunge: "Reverse lunge"
    case .forwardLunge: "Forward lunge"
    case .splitSquatHold: "Split-squat hold"
    case .splitSquatJump: "Split jump"
    case .lyingLegCurl: "Leg curl"
    case .copenhagenHold: "Copenhagen hold"
    case .calfRaiseHold: "Calf hold"
    case .hollowHold: "Hollow hold"
    case .pallofHold: "Pallof hold"
    case .cableWoodchop: "Woodchop"
    case .medBallSlam: "Ball slam"
    case .barbellBenchPress: "Bench press"
    case .dumbbellBenchPress: "Dumbbell bench"
    case .inclineDumbbellPress: "Incline press"
    case .pushUp: "Push-up"
    case .plyoPushUp: "Plyo push-up"
    case .medBallChestPass: "Chest pass"
    case .pushUpHold: "Push-up hold"
    case .chestFly: "Chest fly"
    case .dips: "Dips"
    case .pullUp: "Pull-up"
    case .latPulldown: "Lat pulldown"
    case .chinUpHold: "Chin-up hold"
    case .barbellRow: "Barbell row"
    case .dumbbellRow: "Dumbbell row"
    case .seatedCableRow: "Cable row"
    case .invertedRow: "Inverted row"
    case .dumbbellShoulderPress: "Shoulder press"
    case .pushPress: "Push press"
    case .lateralRaise: "Lateral raise"
    case .facePull: "Face pull"
    case .bandPullApart: "Band pull-apart"
    case .underhandChinUp: "Chin-ups"
    case .closeGripPushUp: "Narrow push-ups"
    case .bicepsCurl: "Biceps curl"
    case .hammerCurl: "Hammer curl"
    case .tricepsPushdown: "Triceps pushdown"
    case .overheadTricepsExtension: "Overhead extension"
    case .ankleEversionPress: "Foot press out"
    case .ankleEversionBand: "Band foot turn"
    case .adductorSqueeze: "Knee squeeze"
    case .bandAdduction: "Band leg pull-in"
    case .sideLyingAbduction: "Top-leg raise"
    case .bandSideWalk: "Band side steps"
    case .bridgeWalkout: "Bridge walkout"
    case .slidingLegCurl: "Sliding leg curl"
    case .bandLegCurl: "Band leg curl"
    }
}
