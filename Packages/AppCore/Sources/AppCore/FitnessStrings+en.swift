import Foundation

extension FitnessStrings {
    static let en = FitnessStrings(
        title: "Fitness test",
        submaxName: "Submax run",
        submaxSubtitle: "3 × 3 min at 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Maximal shuttle test with beeps",

        submaxSteps: [
            "Warm up the same 10 minutes before every test and start once you have your breath back: your heart rate is the result.",
            "Run on a flat, open route: a track or laps around the pitch.",
            "The watch taps when to speed up or slow down.",
            "Stand still in the 1-minute breaks and for 1 minute at the end.",
        ],
        iftSteps: [
            "Mark three lines: 0, 20 and 40 m.",
            "Run so you reach the next line at each beep; turn at the ends.",
            "After 30 s walk to the nearest line and wait for the start beep.",
            "When you can no longer keep up, stop running: the watch ends the test and asks you to confirm the stage.",
        ],
        iftSafety: "This test is maximal. Only do it when you are healthy, rested and warmed up.",
        start: "Start",
        stop: "Stop test",
        done: "Done",
        endQuestion: "End the test?",
        endAndSave: "End and save",
        discard: "Discard",

        stageOf: { "Stage \($0) of \($1)" },
        target: { "Target \($0)" },
        paceSlow: "Faster",
        paceFast: "Slower",
        paceOK: "On pace",
        paceNoGPS: "Waiting for GPS",
        measuring: "Measuring heart rate",
        restStill: "Rest – stand still",
        next: { "Next: \($0)" },
        recoveryStill: "Stand still – measuring recovery",

        iftStage: { "Stage \($0) · \($1)" },
        iftRun: "Run",
        iftWalk: "Walk to the line",
        iftEnterStage: "Last stage completed",

        courseTitle: "Course: 40 m",
        coursePenaltyArea: "Use the long line of the penalty area: 40.32 m from corner to corner. Put the middle cone level with the penalty spot.",
        courseTape: "No full-size pitch? Measure 40 m with a tape.",
        courseZones: "Mark a 3 m zone in front of each line: be inside it at every beep.",
        autoEndRule: "The watch ends the test when you stop running. Missing the 3 m zone three beeps in a row also ends it, but GPS is a few metres off, as much as the zone, so you or a partner call that.",
        courseCheck: "Check the cones with GPS",
        courseAtFirst: "Stand at the first cone for a few seconds, then tap.",
        courseAtFar: "Walk to the far cone, wait a few seconds, then tap.",
        courseHere: "I'm at the cone",
        courseMeasured: { "GPS: about \($0) m ± \($1) m" },
        courseOK: "Looks right. GPS can't measure 40 m exactly: the line or the tape decides.",
        courseTooShort: "Much shorter than 40 m. Check the cones.",
        courseTooLong: "Much longer than 40 m. Check the cones.",
        courseWeakGPS: "GPS is too imprecise here to check the course.",
        autoEndQuestion: { "Test ended at stage \($0) (\($1))?" },
        autoEndReason: "You stopped running.",
        save: "Save",
        change: "Change",
        stillRunning: "Still running",
        doubleTapHint: "Apple Watch Series 9, Ultra 2 and later: double tap to save.",
        sourceStrap: "Heart rate from the chest strap",
        sourceWatch: "Heart rate from the watch sensor",
        trendSources: "Tests with the other heart-rate sensor are left out: chest strap and watch sensor are never compared.",

        heartRateAt: { "Heart rate at \($0)" },
        offPace: { "Ran \($0) – off pace, not counted" },
        noHeartRate: "No heart rate",
        recoveryDrop: { "Heart rate fell \($0) bpm in the minute after" },
        recoveryInfo: "Recovery is for information only: it varies too much from day to day to judge single tests.",
        partial: "Not all stages were run; only the finished ones count.",
        vift: { "VIFT \($0)" },
        viftNote: "VIFT is the speed of your last completed stage. Coaches use it to set interval running speeds.",
        sentToPhone: "Saved. It goes to your iPhone when it is near.",
        correctedAt: { "At \($0), corrected for pace" },
        lessPreciseShort: "Only one stage counted, so this value is less precise.",

        trendLine: { speed, before, after, period in "Heart rate at \(speed): \(before) → \(after) bpm in \(period)." },
        trendFitter: { "\($0) lower at the same speed: you are fitter." },
        trendProbablyFitter: { "\($0) lower: probably fitter, but close to the test's own variation. The next test will tell." },
        trendWithin: { "A change of \($0) is within the test's day-to-day variation: no clear change." },
        trendProbablyLessFit: { "\($0) higher: possibly less fit, but close to the test's own variation. Heat, fatigue or a short night can do this too." },
        trendLessFit: { "\($0) higher at the same speed. That doesn't always mean less fitness: fatigue, illness, heat or less training can all raise it." },
        trendBasisStrap: { "Based on \($0) \($0 == 1 ? "test" : "tests") with the chest strap." },
        trendBasisWatch: { "Based on \($0) \($0 == 1 ? "test" : "tests") with the watch sensor." },
        trendLessPrecise: "One test had only one usable stage, so its value is less precise.",
        trendConditions: "The conditions differed (temperature, humidity or time of day), so read the change with care.",
        trendNeedsMore: "Run the test again in 3–6 weeks, at the same time of day, to see a trend.",
        period: { $0 < 14 ? "\($0) \($0 == 1 ? "day" : "days")" : "\($0 / 7) weeks" },

        capacityTitle: "Running capacity (30-15 IFT)",
        viftFaster: { stages, speed, period in "\(stages) \(stages == 1 ? "stage" : "stages") higher than the previous test \(period) earlier: \(speed) faster." },
        viftSlower: { stages, speed, period in "\(stages) \(stages == 1 ? "stage" : "stages") lower than the previous test \(period) earlier: \(speed) slower." },
        viftSame: { "The same stage as the previous test \($0) earlier." },
        viftNeedsMore: "Run the 30-15 IFT again in a few weeks to see how your capacity changes.",
        viftEmpty: "No 30-15 IFT yet. It measures your running capacity: on the watch, Fitness test → 30-15 IFT.",
        viftChangeNote: "One stage (0.5 km/h) is the usual error of the test. A change of 1 to 1.5 km/h (2 to 3 stages) counts as real for one player. These limits come from pro and semi-pro players; no study gives them for amateurs.",
        viftWithinError: "Within the usual error of the test: not a real change yet.",
        viftLikelyChange: "Probably a real change (1 km/h, 2 stages).",
        viftClearChange: "A clear change (1.5 km/h, 3 stages or more).",
        viftFamiliarisation: "Your first test was a trial run and judges nothing, so this change is not judged.",
        viftFirstTest: "This is your first test, a trial run: it judges nothing. Repeat it in a few weeks.",

        steadyTitle: "Heart rate at running speed",
        steadyExplain: "From steady runs of 3 minutes or more at 7–13 km/h in your sessions, such as a warm-up jog: the heart rate in each run's last minute, converted to one speed. Lower usually means fitter.",
        steadyNeedsMore: "Not enough steady running yet: the trend needs 3 steady runs in each of the last two 4-week periods. A steady warm-up jog of 3 minutes or more helps.",
        steadyTrend: { speed, recent, earlier, runs in "In steady runs at \(speed) your heart rate averaged \(recent) bpm over the last 4 weeks, against \(earlier) bpm in the 4 weeks before (\(runs) \(runs == 1 ? "run" : "runs"))." },
        steadyLower: "The drop is bigger than your usual variation, so your aerobic fitness has likely improved.",
        steadyHigher: "The rise is bigger than your usual variation. Heat, fatigue, illness or less training can all do this.",
        steadySame: { "The change is within your usual variation (±\($0) bpm): no clear change." },
        steadyWatchSensor: "Measured with the watch sensor. Runs with a chest strap form their own line; the two are never mixed.",

        morning: "Morning",
        afternoon: "Afternoon",
        evening: "Evening",
        temperature: "Temperature",
        notNoted: "Not noted",
        conditionsHint: "Compare like with like: same time of day, similar temperature, rested and not right after a match.",
        explanation: "Your heart rate at a fixed running speed falls as your aerobic fitness improves. Each test is corrected for the pace you actually ran and read at 11 km/h. One test varies by about 3 %, so a change counts from 4.5 %; 3–4.5 % is a probable change.",
        sources: "Protocol: Shushan et al. 2022 (Sports Med), Buchheit 2014 (Front Physiol); change thresholds: Altmann et al. 2021 (Int J Sports Physiol Perform); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
        empty: "No fitness test yet. Start one on your watch: Fitness test → Submax run.",
        latest: "Latest test",
        history: "All tests",

        benchmarkTitle: "From the literature",
        positionPlural: { position in
            switch position {
            case .goalkeeper: "goalkeepers"
            case .defender: "defenders"
            case .midfielder: "midfielders"
            case .forward: "forwards"
            }
        },
        benchmarkMatchLine: { yours, position, low, high in
            "You ran \(yours) m/min. Amateur \(position) in one study ran \(low)–\(high) m/min."
        },
        benchmarkSeasonLine: { yours, matches, position, low, high in
            "Your average over \(matches) \(matches == 1 ? "match" : "matches"): \(yours) m/min. Amateur \(position) in one study: \(low)–\(high) m/min."
        },
        benchmarkSource: { citation, sample in
            "For context only, not a rating: \(citation); \(sample). The watch measures with 1 Hz GPS, so values can differ."
        }
    )
}
