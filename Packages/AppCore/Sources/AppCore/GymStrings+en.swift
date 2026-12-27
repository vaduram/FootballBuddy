import Foundation

private func days(_ n: Int) -> String { "\(n) \(simplePlural(n, "day", "days"))" }

extension GymStrings {
    static let en = GymStrings(
        title: "Gym sessions",
        intro: "Build a session by body part. The weights follow how each set felt.",
        buildSet: "Build a session",
        historyTitle: "Gym history",
        noHistory: "No gym sessions logged yet.",

        partTitle: "Body part",
        part: { part in
            switch part {
            case .legs: "Legs"
            case .core: "Core"
            case .chest: "Chest"
            case .back: "Back"
            case .shoulders: "Shoulders"
            case .arms: "Arms"
            case .fullBody: "Full body"
            }
        },
        variantTitle: "Type",
        variant: { variant in
            switch variant {
            case .strength: "Strength"
            case .power: "Power"
            case .isometric: "Isometric"
            case .hypertrophy: "Volume"
            }
        },
        variantDetail: { variant in
            switch variant {
            case .strength: "Heavy, few reps: lower under control, push up fast."
            case .power: "As fast as possible, light or no weight, never to exhaustion."
            case .isometric: "No movement: short maximal pushes or holds."
            case .hypertrophy: "Moderate weight, 8–12 reps, shorter rests."
            }
        },
        mechanicsTitle: "Exercises",
        mechanics: { choice in
            switch choice {
            case .mix: "Both"
            case .compound: "Compound"
            case .isolation: "Isolation"
            }
        },
        placeTitle: "Where",
        place: { place in
            switch place {
            case .gym: "Gym"
            case .homeDumbbells: "Home with dumbbells"
            case .noEquipment: "No equipment"
            }
        },
        homeNote: "At home, a chair, a step and a sofa to hook your feet under will do.",
        partsHint: "Pick one or more.",
        timeTitle: "How much time do you have?",
        noTimeLimit: "No limit",
        minutesChoice: { "\($0) min" },
        combinedNote: { "In \($0) min: compound exercises that cover every part you picked." },
        separateNote: "Each part gets its own exercises.",
        alsoWorks: { "Also works: \($0)" },
        exercisesTitle: "Your session",
        setClass: { kind in
            switch kind {
            case .heavyLegs: "Hard on the legs"
            case .plyometrics: "Jumps: hard on the legs"
            case .isometricLegs: "Leg isometrics"
            case .lightLegs: "Light leg work"
            case .upperBody: "Upper body"
            case .core: "Core"
            }
        },
        window: { "At least \(days($0)) before a match and \(days($1)) after one." },
        nothingFits: "Nothing in the catalogue fits this combination here. Try another type or place.",
        start: "Start",
        swap: "Swap",
        remove: "Remove",
        minutes: { "About \($0) min" },
        contacts: { "\($0) \(simplePlural($0, "foot contact", "foot contacts"))" },
        limitedBy: { "\($0): \($1)" },
        safety: "Squat and bench press only with safety pins or a spotter. Never to failure on squats, deadlifts, bench or overhead press.",

        setsReps: { "\($0) × \($1)" },
        setsSeconds: { "\($0) × \($1) s" },
        setsMeters: { "\($0) × \($1) m" },
        kg: { "\($0) kg" },
        bodyweight: "Bodyweight",
        rest: { "Rest \(gymRestTime($0))" },
        tempo: { tempo in
            switch tempo {
            case .controlled: "Lower in about 2 s, push up fast"
            case .slowLowering: "Lower in 3 s"
            case .explosive: "As fast as you can"
            case .jump: "As high or far as you can, land softly"
            case .maxPush: "Push as hard and as fast as you can, as if to bend the bar"
            case .hold: "Hard, but keep a good position"
            case .steady: "Stand tall, steady pace"
            }
        },
        perHand: "Dumbbell weights are per hand.",

        swapTitle: { "Instead of \($0)" },
        samePattern: "Same movement, different execution",
        samePart: "Same body part, different movement",
        notAgain: "Don't suggest this exercise again",
        dislikedTitle: "Not suggested any more",
        offerAgain: "Suggest again",
        difficulty: { "Difficulty \($0) of 3" },
        tool: { tool in
            switch tool {
            case .barbell: "Barbell"
            case .trapBar: "Trap bar"
            case .dumbbell: "Dumbbells"
            case .kettlebell: "Kettlebell"
            case .machine: "Machine"
            case .cable: "Cable"
            case .band: "Band"
            case .medicineBall: "Medicine ball"
            case .bodyweight: "Bodyweight"
            }
        },
        noSwap: "No other exercise fits here.",

        setOf: { "Set \($0) of \($1)" },
        suggested: "Suggested",
        weight: "Weight",
        reps: "Reps",
        seconds: "Seconds",
        howWasIt: "How was the set?",
        rating: { rating in
            switch rating {
            case .easy: "Easy"
            case .right: "Right"
            case .hard: "Hard"
            }
        },
        ratingHint: { rating in
            switch rating {
            case .easy: "Plenty left"
            case .right: "A couple left"
            case .hard: "At the limit, or reps missed"
            }
        },
        afterEasy: { "\($0) kg: the last set was easy." },
        afterHard: { "\($0) kg: the last set was hard." },
        afterRight: "Same weight: the last set was right.",
        calibration: "First time: start light and rate each set. Change the weight whenever you like.",
        fromEstimate: { "Built on last time (estimated max about \($0) kg)." },
        topOfRange: "Every set reached the top of the range last time: one step up.",
        eased: "Last time was hard: a little lighter.",
        restart: "Two weeks or more since last time: 10 % lighter.",
        bigJump: "Big jump. If it's a squat or a deadlift, are the safety pins set?",
        logSet: "Log the set",
        undoSet: "Undo the last set",
        finish: "Finish",
        exerciseDone: "All sets done",
        exerciseOf: { "Exercise \($0) of \($1)" },
        nextUp: "Next",
        continueSet: "Continue",
        restOver: "Rest is over",
        techniqueQuestion: "Want to see the right technique?",
        lastTime: { "Last time: \($0)" },
        discard: "Discard the session",
        discardQuestion: "Discard this session? The sets you logged are not saved.",
        discardConfirm: "Discard",

        summaryTitle: "Session done",
        setsWord: { simplePlural($0, "set", "sets") },
        effortWord: "effort",
        coloursNote: "Green felt right, orange hard, pale easy.",
        estimate: { "Estimated max \($0)–\($1) kg: a guess from your sets, not a tested max." },
        nextTime: { "Next time: \($0) kg" },
        nextTimeReps: { "Next time: \($0) \(simplePlural($0, "rep", "reps"))" },
        nextTimeSeconds: { "Next time: \($0) s" },
        lastSets: "Last sets",
        workingWeight: "Working weight",
        lighter: "Lighter",
        heavier: "Heavier",
        estimateTrend: "Estimated max (range)",
        sessionsCount: { "\($0) \(simplePlural($0, "session", "sessions"))" }
    )
}
