import Foundation

private func nights(_ n: Int) -> String { n == 1 ? "1 night" : "\(n) nights" }
private func sessions(_ n: Int) -> String { n == 1 ? "1 session" : "\(n) sessions" }

extension DayPlanStrings {
    static let en = DayPlanStrings(
        clock: { hour, minute in
            let h = hour % 12 == 0 ? 12 : hour % 12
            return "\(h):\(minute < 10 ? "0" : "")\(minute) \(hour < 12 ? "am" : "pm")"
        },

        targetRange: { "Load today \($0)–\($1)" },
        targetRest: { "Rest, or load up to \($0)" },
        targetHint: { "for example \($0) min at effort \($1)–\($2)" },
        targetRestHint: { "or up to \($0) min very easy (effort 1–2)" },
        basisSameDay: { "From your usual load on this kind of day (\(sessions($0)))." },
        basisUsual: { "From your usual training session (\(sessions($0)) in 6 weeks)." },
        basisTypical: "Typical values until you have rated the effort of 3 sessions.",
        targetLowered: "Several signs are off your usual, so only the lower half.",
        outcomeOnTarget: { "Today's load \($0): on target." },
        outcomeOver: { "Today's load \($0): above today's target." },
        outcomeUnder: { "Today's load \($0): below today's target." },
        outcomeNeedsEffort: "Rate today's effort to compare it with the target.",

        bedtimeHeadline: { "In bed by \($0)" },
        bedtimeDetail: { "\($0) of sleep before you wake at \($1)" },
        bedtimeMatch: { opponent, kickoff in
            "Match tomorrow" + (kickoff.map { " at \($0)" } ?? "") + " against \(opponent): 30 minutes earlier tonight."
        },
        wakeForKickoff: "Wake-up set 3 hours before kickoff.",
        needGoodNights: { "Your sleep need comes from \(nights($0)) after which you rated your sleep 4 or 5." },
        needAllNights: { "Your sleep need comes from your usual sleep (\(nights($0))). Rating your sleep in the check-in fine-tunes it." },
        needTypical: "8 hours of sleep until the watch has recorded a week of your nights.",
        needFloor: "Never planned under 7 hours: the athletes' sleep consensus calls less too little.",
        wakeUsual: { "Wake-up from your last \($0) mornings of the same kind." },
        wakeTypical: "Wake-up at 7:00 until the watch knows your mornings.",
        shortfall: { "The last 3 nights were \($0) short of your need: an earlier night helps you catch up." },
        reminderTitle: "Bedtime soon",
        reminderBody: { "In bed by \($0) for \($1) of sleep." },
        reminderMatchBody: { "Match tomorrow: in bed by \($0)." },

        statusHeadline: { "Last 4 weeks: \($0)." },
        fragLoadRising: "load rising",
        fragLoadSteady: "load steady",
        fragLoadFalling: "load falling",
        fragFitnessLower: { "heart rate at \($0) km/h lower" },
        fragFitnessHigher: { "heart rate at \($0) km/h higher" },
        fragFitnessSame: { "heart rate at \($0) km/h unchanged" },
        fragSessions: { "\($0) sessions a week" },
        fragLearning: "the trend appears after 8 weeks of sessions",
        detailLoad: { "Load per week \($0), the 4 weeks before \($1)." },
        detailLoadNoHistory: { "Load per week \($0)." },
        detailFitness: { "Heart rate at \($0) km/h: \($1) → \($2) bpm. Lower at the same speed usually means fitter." },
        statusNote: "A description of your recent weeks, not a warning or a forecast.",

        habitTitleAlcohol: "Alcohol",
        habitTitleCaffeine: "Caffeine after 2 pm",
        habitTitleStress: "Stress outside football",
        condAlcohol: "after alcohol",
        condNoAlcohol: "without",
        condCaffeine: "after late caffeine",
        condNoCaffeine: "without",
        condStressHigh: "on stressful days",
        condStressLow: "on calm days",
        metricSleep: "Sleep",
        metricSleepQuality: "Sleep quality",
        habitGroup: { "\($0) \($1) (\(nights($2)))" },
        habitLine: { "\($0): \($1), \($2)." },
        habitSame: "No clear difference in your data so far.",
        habitNeedMore: { "Not enough nights yet: at least 4 with and 4 without (now \($0) and \($1))." },
        habitNote: "Patterns in your own data, not proof of cause. Your answers stay on your iPhone and in your own backups; they are never sent anywhere.",
        ofFive: { "\($0) of 5" }
    )
}
