import Foundation

extension FitnessStrings {
    static let en = FitnessStrings(
        title: "Fitness test",
        submaxName: "Submax run",
        submaxSubtitle: "3 × 3 min at 10, 11, 12 km/h",
        iftName: "30-15 IFT",
        iftSubtitle: "Maximal shuttle test with beeps",

        submaxSteps: [
            "Warm up for 10 minutes first.",
            "Run on a flat, open route: a track or laps around the pitch.",
            "The watch taps when to speed up or slow down.",
            "Stand still in the 1-minute breaks and for 1 minute at the end.",
        ],
        iftSteps: [
            "Mark three lines: 0, 20 and 40 m.",
            "Run so you reach the next line at each beep; turn at the ends.",
            "After 30 s walk to the nearest line and wait for the start beep.",
            "When you miss the line three times in a row, stop and enter the last stage you completed.",
        ],
        iftSafety: "This test is maximal. Only do it when you are healthy, rested and warmed up.",
        start: "Start",
        stop: "Stop test",
        done: "Done",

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

        heartRateAt: { "Heart rate at \($0)" },
        offPace: { "Ran \($0) – off pace, not counted" },
        noHeartRate: "No heart rate",
        recoveryDrop: { "Heart rate fell \($0) bpm in the minute after" },
        partial: "Not all stages were run; only the finished ones count.",
        vift: { "VIFT \($0)" },
        viftNote: "VIFT is the speed of your last completed stage. Coaches use it to set interval running speeds.",
        sentToPhone: "Saved. It goes to your iPhone when it is near.",

        trendLine: { speed, before, after, period in "Heart rate at \(speed): \(before) → \(after) bpm in \(period)." },
        trendFitter: "Lower at the same speed: you are fitter.",
        trendWithin: "Within normal day-to-day variation (±3.5 %).",
        trendLessFit: "Higher at the same speed: fatigue, illness, heat or less training can all do this.",
        trendConditions: "The conditions differed (temperature or time of day), so read the change with care.",
        trendNeedsMore: "Run the test again in 2–4 weeks to see a trend.",
        period: { $0 < 14 ? "\($0) \($0 == 1 ? "day" : "days")" : "\($0 / 7) weeks" },

        morning: "Morning",
        afternoon: "Afternoon",
        evening: "Evening",
        temperature: "Temperature",
        notNoted: "Not noted",
        conditionsHint: "Compare like with like: same time of day, similar temperature, rested and not right after a match.",
        explanation: "Your heart rate at a fixed running speed falls as your aerobic fitness improves. Changes smaller than about 3.5 % are normal day-to-day variation.",
        sources: "Protocol: Shushan et al. 2022 (Sports Med), Buchheit 2014 (Front Physiol); 30-15 IFT: Buchheit 2008 (J Strength Cond Res).",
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
