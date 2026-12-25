import Foundation

private func days(_ n: Int) -> String { "\(n) \(simplePlural(n, "day", "days"))" }

extension WorkoutStrings {
    static let en = WorkoutStrings(
        addTraining: "Add a training",
        whatToDo: "What do you want to do?",
        whatToImprove: "What do you want to improve?",
        bodyAreasTitle: "Strength and balance by area",
        bodyAreasIntro: "General strength and balance programmes for footballers, the same for everyone. Pick what you like.",
        fitsToday: "Fits today",
        anywayNote: "Only advice: you can still do it today.",
        startAnywayOnWatch: "Start anyway on watch",
        notToday: "Not today",
        insteadToday: "You could do instead",
        todaySection: "Today",
        warmUp: "Warm-up",
        mainSet: "Main set",
        coolDown: "Cool-down",
        howItShouldFeel: "How it should feel",
        whyItWorks: "Why it works",
        yourLevel: "Your level",
        safety: "Safety",
        youNeed: "You need",
        coolDownNote: "Optional. A cool-down doesn't speed up recovery or reduce soreness.",
        safetyNote: "If something hurts, skip the session that loads it. Sharp pain, swelling or limping: see a physio or doctor.",
        painStopMessage: "Pain log: only easy recovery today. See a professional if it persists.",
        recoveryOptional: "Optional. Studies don't show that easy movement beats rest.",
        swimmingNote: "Good for easy movement and general fitness, but it doesn't build running fitness much.",

        matchIn: { "Match \($0), in \(days($1))." },
        matchTodayHeadline: "Match day: nothing extra today.",
        matchTomorrowHeadline: "Match tomorrow: at most 15 minutes of mobility.",
        dayAfterMatchHeadline: "Day after the match: recovery only, and it's optional.",
        dayAfterShortMatchHeadline: "Day after the match: recovery, or a top-up because you played little.",
        noMatchHeadline: "No match in the next days.",
        hardFitsToday: "Easy and hard sessions fit today.",
        easyOnlyToday: { "Only easy sessions today. \($0)" },
        activityOpen: "Easy and hard",
        activityEasyOnly: "Easy only",
        activityClosed: "Not today",

        activity: { activity in
            switch activity {
            case .running: "Running"
            case .gym: "Strength (gym or home)"
            case .core: "Core"
            case .swimming: "Swimming"
            case .cycling: "Cycling"
            case .mobility: "Mobility"
            }
        },
        goal: { goal in
            switch goal {
            case .aerobicBase: "Aerobic base"
            case .vo2max: "VO2max (your engine)"
            case .topSpeed: "Top speed"
            case .acceleration: "Acceleration"
            case .repeatedSprints: "Repeated sprints"
            case .runRecovery: "Recovery"
            case .legStrength: "Leg strength"
            case .power: "Power and jumps"
            case .hamstrings: "Back of the thigh"
            case .groin: "Groin (adductors)"
            case .singleLeg: "Single-leg strength and balance"
            case .homeLegs: "No gym (at home)"
            case .upperBody: "Upper body"
            case .trunkControl: "Trunk control"
            case .swimRecovery: "Recovery"
            case .swimFitness: "General fitness"
            case .bikeRecovery: "Recovery"
            case .bikeIntervals: "Intervals without impact"
            case .bikeShortHard: "Short and hard"
            case .bikeTopUp: "Top-up after little match time"
            case .mobility: "Mobility"
            }
        },
        goalDetail: { goal in
            switch goal {
            case .aerobicBase: "Fitness to last the game."
            case .vo2max: "Hard intervals that raise your aerobic ceiling."
            case .topSpeed: "Flying sprints; pair them with leg strength or jumps in the same week."
            case .acceleration: "The first steps: hill sprints plus strength or jumps. Flat sprints alone aren't enough."
            case .repeatedSprints: "Sprinting again and again after short breaks."
            case .runRecovery: "An easy jog. To spare the legs the impact, an easy spin or swim works too."
            case .legStrength: "Heavy squats and split squats; the short version keeps strength in season."
            case .power: "Jumps and bounds, plus heavy legs."
            case .hamstrings: "Nordic curls; fast sprints are the other half."
            case .groin: "The Copenhagen adductor exercise."
            case .singleLeg: "Split squats, single-leg deadlifts and step-ups."
            case .homeLegs: "Bodyweight leg strength at home."
            case .upperBody: "Presses, rows and pull-ups."
            case .trunkControl: "Short core work. The evidence for performance is small."
            case .swimRecovery: "An easy swim, no impact."
            case .swimFitness: "Swim intervals: no impact, little transfer to running."
            case .bikeRecovery: "An easy spin."
            case .bikeIntervals: "4 × 4 min on the bike."
            case .bikeShortHard: "30-second bike sprints when time is short."
            case .bikeTopUp: "When you played under 45 minutes in the last match."
            case .mobility: "Range of motion and feeling loose."
            }
        },
        workout: englishWorkout,
        exercise: englishExercise,
        workoutClass: { cls in
            switch cls {
            case .recovery: "Recovery"
            case .easy: "Easy"
            case .lowLeg: "Light on the legs"
            case .hardMetabolic: "Hard: fitness"
            case .hardNeuromuscular: "Hard: legs and speed"
            case .topUp: "Moderate top-up"
            }
        },
        equipment: { item in
            switch item {
            case .gym: "A gym"
            case .bike: "A bike or indoor trainer"
            case .pool: "A pool"
            case .partnerOrAnchor: "A partner, or something to hook your heels under"
            case .hillOrSled: "A hill (5–10 %), or a sled or band"
            case .bench: "A bench, sofa or partner"
            case .group: "A group for a game"
            }
        },
        evidence: { level in
            switch level {
            case .a: "Evidence: strong (trials or meta-analyses)."
            case .b: "Evidence: moderate (controlled or observational studies)."
            case .c: "Evidence: limited (reviews or expert practice)."
            case .d: "Evidence: the app's own choice (inferred)."
            }
        },
        population: { population in
            switch population {
            case .pro: "Study in professional players."
            case .semiPro: "Study in semi-professional players."
            case .youth: "Study in young players."
            case .nonFootball: "Study outside football."
            }
        },
        restKind: { kind in
            switch kind {
            case .passive: "standing"
            case .walk: "walking"
            case .walkBack: "walk back"
            case .easyJog: "easy jog"
            case .easySpin: "easy spin"
            }
        },
        source: { "Source: \($0)" },
        duration: { "\($0) min" },
        perWeek: { "Up to \($0)× a week" },
        onWeekday: { ["on Sunday", "on Monday", "on Tuesday", "on Wednesday", "on Thursday", "on Friday", "on Saturday"][(($0 - 1) % 7 + 7) % 7] },
        inDays: { "in \(days($0))" },
        nextPossible: { "Next possible: \($0)." },
        notSoon: "Not in the next two weeks.",

        unitMinutes: "min",
        perSide: "per side",
        perLeg: "per leg",
        rest: { "Rest \($0)" },
        betweenSets: { "Between sets: \($0)" },
        percentMaxHR: { "\($0) % of max HR" },
        belowPercentMaxHR: { "below \($0) % of max HR" },
        bpm: { "\($0) bpm" },
        percentVIFT: { "\($0) % of VIFT" },
        metersIn: { "\($0) m in \($1) s" },
        shuttleNote: "(40-m shuttle, turns included)",
        effort: { "effort \($0)/10" },
        repsInReserve: { "\($0) reps in reserve" },
        percentEffort: { "about \($0) % effort" },
        maxIntent: "maximal intent",
        talkTest: "you can still talk in sentences",
        lowering: { "lower in \($0) s" },
        hold: { "hold \($0) s" },
        cadence: { "\($0) rpm" },
        fastNotSprint: "fast but relaxed, not a sprint",
        contactsTotal: { "About \($0) foot contacts in total." },

        noVIFT: "No 30-15 IFT result yet: go by effort. After the test, the app sets your distances.",
        viftBasis: { "Distances from your VIFT of \($0) (30-15 IFT)." },
        viftOld: { "Your 30-15 IFT from \($0) is older than 12 weeks: repeat the test." },
        maxHREstimated: { "Heart-rate ranges from a max HR of \($0) bpm estimated from your age; it can be off by about 10 bpm." },
        maxHRMeasured: { "Heart-rate ranges from your max HR of \($0) bpm." },
        maxHRFallback: { "Heart-rate ranges from an assumed max HR of \($0) bpm: without your year of birth they are only a rough guide." },
        bikeHeartRate: "Max HR on a bike is often lower than when running: if you can't reach the range, go by effort 8.",
        fitnessTestLink: "30-15 IFT fitness test",

        level: { "Level \($0) of \($1)" },
        levelStart: "First time: start at level 1.",
        levelAdvance: "Your last two sessions went well: one level up.",
        levelRepeat: "Repeat this level until two sessions in a row feel right.",
        levelRestart: "Two weeks or more since last time: one level lower.",
        levelRestartFirst: "Two weeks or more since last time: back to level 1.",
        levelTop: "Top level: keep the dose; the pace or the load can rise.",
        deloadWeek: "Lighter week (every fourth): about a third less volume, same intensity.",
        maintenance: "Maintenance: 2 × 5 once a week keeps the strength.",
        speedLite: "Two days before a match, only a short version: a few flat accelerations with full rest. This timing is the app's choice, not tested in studies (inferred).",
        flyingLite: "Two days before a match, only a short version: 2 or 3 flying runs, a 20 m build-up and then 10 to 20 m flat out, with full rest. Some elite clubs include a short top-speed run this close to a match; the app offers it as a choice next to the accelerations, not as protection. This timing is the app's choice, not tested in studies (inferred).",

        timingAfterTeam: "After team training.",
        timingAfterTeamOrApart: "After team training, or at least 3 hours apart (6 hours is better).",
        timingAfterTeamWithoutSprints: "After team training, and only if it had no sprints.",
        noteConsiderBike: "You did leg strength in the last 24 hours: the bike version spares your legs. Running suits football fitness better, so the bike is the substitute.",
        noteFirstSessions: "New exercise: the first two sessions stay at level 1.",
        noteKeepUpWeek: "Your plan this week has no intervals or sprints because you chose to keep up with your competition. You can still do this one.",
        minutesToday: { "Today \($0) min." },

        blockPainStop: "Pain log: only easy recovery today. See a professional if it persists.",
        blockSore: { "\($0) is marked as sore and this workout loads it, so not now." },
        blockMatchDay: "Match day: nothing extra.",
        blockMatchTomorrow: "Match tomorrow: only up to 15 minutes of mobility.",
        blockCongested: "Two matches within 4 days: in between, only easy work that is light on the legs.",
        blockTeamAfterMatch: "Team training two days after the match: today only mobility, ankle balance or back and trunk.",
        blockDayAfterMatch: "Day after the match: recovery only.",
        blockBeforeMatch: { "Needs \(days($0)) before the match." },
        blockAfterMatch: { "Needs \(days($0)) after the match." },
        blockNotReadyAfterMatch: "Three days after a match, hard work only with normal readiness and legs that aren't sore.",
        blockSpeedLite: "Two days before a match, a short speed session only with green readiness and 3 days since the last match.",
        blockNotShortAppearance: "Only after a match where you played under 45 minutes.",
        blockTeamDay: "Not on a team training day: the team session covers it.",
        blockTeamCarries: { "With \($0) team \(simplePlural($0, "session", "sessions")) a week, the team carries the hard running." },
        blockJumpsAfterStrength: { "Leg strength is already done this week: with \($0) team \(simplePlural($0, "session", "sessions")) a week, no jumps on top." },
        blockReadinessRed: "Several readiness signs are off: recovery only today.",
        blockReadinessOrange: "A readiness sign is off: nothing hard today.",
        blockShortNight: "Short night: nothing hard today.",
        blockSoreLegs: "Sore legs in today's check-in: nothing hard today.",
        blockRestRecovery: "Rest day due: recovery only.",
        blockRestLight: "Your recent load still shows: nothing hard today or tomorrow.",
        blockHardStreak: { "\($0) hard \(simplePlural($0, "day", "days")) in a row: not one more." },
        blockLoadHigh: "This week is well above your usual load: no extra hard session.",
        blockOneHardPerDay: "Three days before the match, one hard extra a day is enough.",
        blockWeeklyLimit: { "Done \($0) \(simplePlural($0, "time", "times")) this week: that's enough for now." },
        blockPreparationOnly: "Only in a preparation plan: these all-out runs are hard on the back of the thigh.",
        blockWeeklyLimitElevenPlus: { "Done \($0) \(simplePlural($0, "time", "times")) this week, counting the Nordic in the FIFA 11+: that's enough for now." },
        blockNewExercise: "New exercise: the first two sessions need 4 days before a match.",
        blockAlreadyDone: "Already done today.",
        blockPlanComeback: "Your plan this week has no intervals or sprints: you are coming back step by step.",
        blockPlanRestWeek: "Your plan this week is a rest week: nothing hard.",

        done: "Done",
        howDidItGo: "How did it go?",
        minutesLabel: "Minutes",
        effortLabel: "Effort (0–10)",
        targetEffort: { "Target effort \($0)" },
        save: "Save",
        logged: "Logged as an extra: it counts in your load and fatigue."
    )
}

private let englishWorkout: @Sendable (WorkoutID) -> WorkoutText = { id in
    switch id {
    case .easyRun: WorkoutText(
        "Easy run", "Aerobic base at little cost.",
        "Comfortable: you can talk in full sentences the whole time. If you can't, slow down.",
        "Easy running adds aerobic volume with little fatigue. For peak fitness a trial found 4 × 4 intervals better than running at 70 % of max HR, so this one is for base and volume.")
    case .recoveryJog: WorkoutText(
        "Recovery jog", "Easy movement after a match or a hard day.",
        "Very easy, slower than feels natural, on a soft and flat surface.",
        "For players who like to move rather than rest. Easy movement hasn't been shown to make you fresher the next day than rest.")
    case .fourByFour: WorkoutText(
        "4 × 4 min intervals", "VO2max and match running capacity.",
        "Heart rate climbs in the first 1–2 minutes of each bout; the last 2 minutes sit at 90–95 % of max HR. You end each bout nearly empty.",
        "In junior elite players, 4 × 4 min at 90–95 % of max HR twice a week raised VO2max by about 6 mL/kg/min and match distance by 20 %. In moderately trained men it beat easier running.")
    case .fifteenFifteen: WorkoutText(
        "15/15 runs", "Aerobic power and on-off running like in a match.",
        "Hard but controlled: fast and relaxed, not a sprint. Effort 8–9 by the end of a series. Heart rate lags behind, so go by the cones.",
        "In-season runs of 15 s with 15 s rest, twice a week, raised aerobic speed by 8 % and improved 40-m sprint time. Distances from your 30-15 IFT result even out the effort between players.")
    case .thirtyThirty: WorkoutText(
        "30/30 shuttle runs", "Aerobic power with turns, closer to football.",
        "Steady and hard, effort about 8. Plant and turn under control: the turns load the groin and the back of the thigh.",
        "Runs of 30 s can't be held at full VIFT, so they use about 90–93 % of it. These numbers come from expert guidance with low certainty.")
    case .maxSpeed: WorkoutText(
        "Max-speed sprints", "Top speed, and fast running for the back of the thigh.",
        "Fast but relaxed: loose face and shoulders, full rest between runs. Stop the session if a run feels slower or the back of the thigh tightens.",
        "Sprint training improves sprint times, and in one study sprinting lengthened hamstring muscle fibres more than Nordic curls. The dose here is the app's choice (inferred).")
    case .acceleration: WorkoutText(
        "Acceleration: hill sprints", "The first 5–20 metres.",
        "Short and explosive, every rep at maximal intent, full recovery between. Uphill, or against light resistance that slows you only a little.",
        "In football players, flat sprinting alone didn't improve the first 20 m; resisted sprints, strength and jumps did. The number of sprints is the app's choice (inferred).")
    case .repeatedSprints: WorkoutText(
        "Repeated sprints", "Sprinting again after short breaks.",
        "All-out every rep, effort 9 by the end of a set. Stop the set if you slow down a lot.",
        "Programmes of short sprints with short rests improved repeated-sprint ability and intermittent running. In other weeks, mix in single sprints and intervals.")
    case .sprintEndurance: WorkoutText(
        "20-s all-out runs", "Sprint endurance: repeating all-out runs with long rests.",
        "All-out, effort 10, with 2 minutes' rest. Only without any soreness at the back of the thigh. Stop the session if a run feels slower or the back of the thigh tightens.",
        "In a small trial with 13 young professionals, 6 to 8 all-out runs of 20 s with 2 minutes' rest improved repeated sprints and intermittent running more than the same runs with 40 s rest. A second small trial, with 30-s runs in university players, improved both as well. Hard on the hamstrings, so it sits in the preparation period only. The trials ran two or three sessions a week; once a week is the app's choice (inferred).")
    case .sprintIntervals: WorkoutText(
        "30-s uphill intervals", "A hard aerobic and anaerobic session in little time.",
        "Near-maximal, effort 9–10, with a long walk between. Hard on the back of the thigh: the bike version is gentler.",
        "Repeated 30-s all-out efforts raised VO2max about as much as longer moderate training, in less time. The reps and rests are typical values (inferred).")
    case .smallSidedGame: WorkoutText(
        "Small-sided game", "Aerobic power with the ball, and fun.",
        "Bouts of 4 minutes at a high pace, effort 7–8. Keep the pitch small so everyone keeps moving.",
        "Small-sided games at 90–95 % of max HR improved fitness and match running as much as running intervals.")
    case .heavyLegs: WorkoutText(
        "Heavy leg strength", "Maximal leg strength for sprinting and jumping.",
        "Heavy but clean: end each set with 1–2 good reps left. Push up as fast as you can, lower under control. First two weeks: keep 3 reps in reserve.",
        "Heavy half squats twice a week for 8 weeks raised maximal strength by 52 % and improved 10-m sprint and jump height. Add 2.5–5 kg when every set goes with 2 reps in reserve.")
    case .minimalLegs: WorkoutText(
        "Short leg strength (20 min)", "Keep your strength in season with little fatigue.",
        "The same heavy load as before, just fewer sets. Leave 2 reps in reserve.",
        "One session a week kept strength, sprint and jump for 12 weeks; one every second week did not. One set per exercise can be enough while the load stays heavy.")
    case .plyometrics: WorkoutText(
        "Jumps and bounds", "Jump height, short sprints and explosiveness.",
        "Every jump at maximal intent with quiet landings. Stop when the jumps get visibly lower. On grass or turf, and fresh.",
        "In adult male players, jump training improved jump height and 20-m sprint (studies of low quality). About 80 jumps a session, once or twice a week, worked in football studies.")
    case .nordic: WorkoutText(
        "Nordic hamstring", "Strength in the back of the thigh.",
        "Kneel with the ankles held, hips slightly bent and fixed. Lower yourself as slowly as you can, catch yourself with the hands and push back up. Muscle soreness in the next days is normal at the start.",
        "May reduce the risk of hamstring injuries: in a trial with amateur players, teams doing it had fewer of them, though the overall evidence is mixed. Low volume builds strength about as well as high volume.")
    case .copenhagen: WorkoutText(
        "Copenhagen adductor", "Strength on the inside of the thigh (groin).",
        "Lower slowly, about 3 seconds. Stop before it hurts. Move to the next level when 2 × 10 per side feels controlled.",
        "Reduced groin problems in a semi-professional trial: players in teams doing it reported them less often (13.5 % vs 21.3 %). That's not a guarantee for you.")
    case .singleLeg: WorkoutText(
        "Single-leg strength", "Strength and balance on one leg; an alternative to squats.",
        "End each set 1–2 reps short of failure. Keep the knee over the toes.",
        "Rear-foot-elevated split squats gave the same gains in strength, sprint and change of direction as back squats.")
    case .homeLegs: WorkoutText(
        "Home leg strength", "A leg session without equipment.",
        "End each set 1–3 reps short of failure, lowering slowly. To make it harder: more reps, slower, then a backpack.",
        "In injury studies, strength programmes showed the largest effects of all exercise types, and the FIFA 11+, built from similar exercises, went with fewer injuries in recreational football. This exact circuit is untested.")
    case .upperBody: WorkoutText(
        "Upper body and trunk", "General strength, shielding and duels.",
        "Leave 1–3 reps in reserve. Little cost for the legs.",
        "Adults should strengthen their muscles at least twice a week (WHO). Upper-body work on its own isn't shown to improve football performance.")
    case .coreCircuit: WorkoutText(
        "Football core circuit", "Trunk and hip control.",
        "Good form rather than long holds, effort 4–5. Leave out any exercise that doesn't feel right.",
        "Honestly: in reviews, core training gives only small performance gains, and the football studies are of low quality. It's a cheap, low-risk add-on; planks are part of the FIFA 11+.")
    case .loadedTrunk: WorkoutText(
        "Loaded trunk", "Trunk strength under load.",
        "Heavy enough to work, never at the cost of form; effort 6–7.",
        "Football asks the trunk for strength under load, which light core work doesn't train. In young elite players, core strength training slightly improved trunk strength and short sprints (no comparison group without it).")
    case .easySwim: WorkoutText(
        "Easy swim", "Easy movement without impact.",
        "Relaxed breathing, effort 2–3, any strokes.",
        "Offered for comfort and low impact. No study has tested swimming as recovery for football.")
    case .easySpin: WorkoutText(
        "Easy spin", "Easy movement without impact.",
        "Light resistance, quick pedalling, effort 2–3.",
        "Cycling, unlike running, didn't reduce strength gains when combined with strength training. Easy movement hasn't been shown to make you fresher.")
    case .bikeFourByFour: WorkoutText(
        "Bike 4 × 4 min", "VO2max without running impact.",
        "The last 2 minutes of each bout at 90–95 % of max HR, or the highest power you can hold for 4 minutes.",
        "The 4 × 4 stimulus raises VO2max, and cycling gets in the way of strength less than running. Fitness carries over from the bike to running only in part.")
    case .bikeSprints: WorkoutText(
        "Bike sprints", "A hard session in little time.",
        "30 s all-out, then 4 minutes of very easy pedalling. New to it: start with 3 sprints.",
        "Repeated 30-s all-out efforts raised VO2max about as much as longer moderate training, in less time.")
    case .topUp: WorkoutText(
        "Top-up after little match time", "Make up some of the match load you missed.",
        "Hard minutes at effort 7 with easy minutes between: moderately hard overall, not exhausting.",
        "Professional teams give substitutes an extra session the day after a match. The protocol here is the app's choice (inferred).")
    case .swimIntervals: WorkoutText(
        "Swim intervals", "General fitness without impact.",
        "50 m hard at effort 7–8, then 30 s rest.",
        "In a trial, swim intervals raised swimming fitness but not running fitness. It keeps general fitness but doesn't replace running intervals.")
    case .mobility: WorkoutText(
        "Mobility routine", "Range of motion and feeling loose.",
        "Easy and comfortable, effort 1–2. The day before a match: short and dynamic, no long holds.",
        "For comfort and routine. Stretching didn't lower injuries in trials, so the app doesn't claim it does.")
    case .ankleBalance: WorkoutText(
        "Ankle balance", "Balance and ankle control.",
        "Stand tall on one leg with the knee slightly bent. Move to the harder version when you are steady.",
        "In a trial with players who had sprained an ankle before, those doing an 8-week home balance programme sprained it again less often (22 % vs 33 %). That's not a guarantee for you.")
    case .calfStrength: WorkoutText(
        "Calf and Achilles strength", "Strength in the calves and the Achilles tendon.",
        "Slow, through the full range. Add a backpack when 3 × 15 feels easy.",
        "The exercises and doses come from published calf-loading programmes. For players without problems they are general strength work; no trial has tested them for fewer injuries.")
    case .kneeStrength: WorkoutText(
        "Knee strength", "Leg strength around the knee.",
        "Slow, 3 s down and 3 s up, with the knee over the toes. Add a backpack when 3 × 10 feels easy.",
        "General leg strength for footballers. The FIFA 11+, which has similar exercises, went with fewer injuries in recreational football; this home version is untested.")
    case .backTrunk: WorkoutText(
        "Back and trunk", "Strength and mobility of the trunk and hips.",
        "Slow and controlled, effort 2–4. Holds and reps go up about 20 % every 2 weeks.",
        "Reviews of exercise for the back found no type clearly better than another, so this routine is kept short and simple.")
    case .homeRoutine: WorkoutText(
        "Home strength",
        "General strength and balance for the areas you pick.",
        "End each set with 2–3 reps still in you, effort 3–5.",
        "Studies in healthy adults found that band and home training build strength. This exact mix is untested.")
    case .ownRun: WorkoutText(
        "Own run", "A run you set up yourself.",
        "As you planned it.",
        "Your choice: the app counts it like any run and never blocks it.")
    }
}

private let englishExercise: @Sendable (Exercise) -> String = { exercise in
    switch exercise {
    case .easyJogOrBike: "Easy jog or bike"
    case .dynamicDrills: "Dynamic drills: skips, lunges with a twist, leg swings, high knees"
    case .progressiveRuns: "Progressive runs at about 60, 75 and 90 % effort"
    case .buildUps: "Build-up runs"
    case .warmUpSets: "Warm-up sets with a lighter weight"
    case .submaxJumps: "Easy practice jumps"
    case .armShoulderWarmUp: "Arm and shoulder warm-up"
    case .easyCoolDown: "Easy jog, walk or spin"
    case .walk: "Walk"
    case .easySpin: "Easy spin"
    case .easySwim: "Easy swim, mixed strokes"
    case .waterWalking: "Water walking or mobility"
    case .easyRun: "Easy continuous run"
    case .recoveryJog: "Very easy jog"
    case .hardRun: "Hard run (uphill or flat)"
    case .run15: "Series of 15-s runs with 15-s rests"
    case .shuttle30: "Series of 30-s shuttle runs (40 m) with 30-s rests"
    case .flyingSprint: "Sprint: 20 m build-up, then flat out"
    case .hillSprint: "Uphill or resisted sprint"
    case .freeSprint: "Sprint from varied starts (standing, side-on, from a jog)"
    case .flatAcceleration: "Flat acceleration sprint"
    case .repeatedSprint: "All-out sprint, starting every 20–25 s"
    case .uphillRun: "Near-maximal uphill run"
    case .allOutRun: "All-out run, 20 s"
    case .smallSidedGame: "Small-sided game, 3 v 3 to 5 v 5"
    case .strides: "Strides"
    case .squat: "Half or back squat, or trap-bar deadlift"
    case .splitSquatRearFoot: "Rear-foot-elevated split squat"
    case .nordic: "Nordic hamstring"
    case .standingCalfRaise: "Standing calf raise"
    case .splitSquat: "Split squat"
    case .countermovementJump: "Countermovement jump"
    case .broadJump: "Broad jump"
    case .lateralBound: "Lateral bound"
    case .pogoHops: "Pogo hops"
    case .singleLegHop: "Single-leg forward hop"
    case .sideLyingAdduction: "Side-lying hip adduction (lift the bottom leg)"
    case .copenhagenShort: "Copenhagen side plank, knee on the bench"
    case .copenhagenLong: "Copenhagen side plank, ankle on the bench"
    case .singleLegDeadlift: "Single-leg Romanian deadlift"
    case .stepUp: "Step-up"
    case .singleLegCalfRaise: "Single-leg calf raise"
    case .singleLegBridge: "Single-leg hip bridge"
    case .squatJump: "Squat jump"
    case .benchPress: "Bench press or push-ups"
    case .row: "Row (dumbbell, cable or inverted)"
    case .chinUp: "Chin-ups or lat pulldown"
    case .overheadPress: "Overhead press"
    case .coreCircuit: "Football core circuit"
    case .frontPlank: "Front plank"
    case .sidePlank: "Side plank"
    case .birdDog: "Bird-dog"
    case .deadBug: "Dead bug"
    case .singleLegBalance: "Single-leg balance"
    case .pallofPress: "Pallof press"
    case .suitcaseCarry: "Suitcase carry (heavy)"
    case .rollout: "Ab-wheel or ball rollout"
    case .rotationalThrow: "Rotational throw (cable or medicine ball)"
    case .hardSwim: "Hard swim"
    case .hardBike: "Hard bike effort"
    case .bikeSprint: "All-out bike sprint"
    case .hardMinute: "Hard minute (bike or run)"
    case .hipStretches: "Hip flexor and adductor stretches"
    case .thoracicRotation: "Upper-back rotations"
    case .ankleMobility: "Ankle mobility"
    case .gluteBridge: "Glute bridge"
    case .legSwings: "Leg swings"
    case .oneLegStance: "One-leg stance, knee slightly bent"
    case .oneLegStanceEyesClosed: "One-leg stance, eyes closed"
    case .oneLegStanceCushion: "One-leg stance on a cushion or balance board"
    case .calfRaise: "Calf raise on both legs"
    case .smallHops: "Small one-leg hops on the spot"
    case .stepCalfRaise: "Single-leg calf raise on a step edge"
    case .slowLowering: "Up on two legs, down slowly on one"
    case .seatedCalfRaise: "Seated calf raise, backpack on the knees"
    case .reboundCalfRaise: "Quick-rebound calf raises"
    case .wallSit: "Wall sit, knees at about 60°"
    case .stepDown: "Step-down from a low step"
    case .catCamel: "Cat–camel"
    case .backSquat: "Back squat"
    case .gobletSquat: "Goblet squat (dumbbell at the chest)"
    case .legPress: "Leg press"
    case .isoSquatPins: "Isometric squat against the pins"
    case .legExtension: "Leg extension (machine)"
    case .boxJump: "Box jump"
    case .trapBarJump: "Trap-bar jump"
    case .trapBarDeadlift: "Trap-bar deadlift"
    case .romanianDeadlift: "Romanian deadlift"
    case .hipThrust: "Hip thrust (back on a bench)"
    case .kettlebellSwing: "Kettlebell swing"
    case .isoMidThighPull: "Isometric mid-thigh pull"
    case .reverseLunge: "Reverse lunge"
    case .forwardLunge: "Forward lunge"
    case .splitSquatHold: "Split-squat hold"
    case .splitSquatJump: "Split-squat jump"
    case .lyingLegCurl: "Lying leg curl (machine)"
    case .copenhagenHold: "Copenhagen hold"
    case .calfRaiseHold: "Calf-raise hold"
    case .hollowHold: "Hollow hold"
    case .pallofHold: "Pallof hold"
    case .cableWoodchop: "Cable woodchop"
    case .medBallSlam: "Medicine-ball slam"
    case .barbellBenchPress: "Bench press (barbell)"
    case .dumbbellBenchPress: "Dumbbell bench press"
    case .inclineDumbbellPress: "Incline dumbbell press"
    case .pushUp: "Push-up"
    case .plyoPushUp: "Plyometric push-up"
    case .medBallChestPass: "Medicine-ball chest pass"
    case .pushUpHold: "Push-up hold"
    case .chestFly: "Chest fly (dumbbells or cable)"
    case .dips: "Dips"
    case .pullUp: "Pull-up or chin-up"
    case .latPulldown: "Lat pulldown"
    case .chinUpHold: "Chin-up hold"
    case .barbellRow: "Barbell row"
    case .dumbbellRow: "One-arm dumbbell row"
    case .seatedCableRow: "Seated cable row"
    case .invertedRow: "Inverted row (under a bar)"
    case .dumbbellShoulderPress: "Dumbbell shoulder press"
    case .pushPress: "Push press"
    case .lateralRaise: "Lateral raise"
    case .facePull: "Face pull"
    case .bandPullApart: "Band pull-apart"
    case .underhandChinUp: "Chin-up (palms facing you)"
    case .closeGripPushUp: "Close-grip push-up"
    case .bicepsCurl: "Dumbbell biceps curl"
    case .hammerCurl: "Hammer curl"
    case .tricepsPushdown: "Triceps pushdown (cable or band)"
    case .overheadTricepsExtension: "Overhead triceps extension"
    case .ankleEversionPress: "Outward foot press without movement"
    case .ankleEversionBand: "Outward foot turn with a band"
    case .adductorSqueeze: "Knee squeeze lying on your back"
    case .bandAdduction: "Standing leg pull inwards with a band"
    case .sideLyingAbduction: "Side-lying top-leg raise"
    case .bandSideWalk: "Side steps with a loop band"
    case .bridgeWalkout: "Bridge walkout on your heels"
    case .slidingLegCurl: "Sliding leg curl on a towel"
    case .bandLegCurl: "Lying leg curl with a loop band"
    }
}
