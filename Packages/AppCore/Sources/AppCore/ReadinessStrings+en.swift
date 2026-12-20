import Foundation

private func days(_ n: Int) -> String { n == 1 ? "1 day" : "\(n) days" }
private func matches(_ n: Int) -> String { n == 1 ? "1 match" : "\(n) matches" }
private func mornings(_ n: Int) -> String { n == 1 ? "1 morning" : "\(n) mornings" }
private func afterMatch(_ offset: Int) -> String { offset == 1 ? "the day after a match" : "two days after a match" }

extension ReadinessStrings {
    static let en = ReadinessStrings(
        checkInLearningSpan: { "Today \($0)/25. Learning your usual: check-ins over \($1) of \($2) days." },
        checkInExpectedAfterMatch: { "Today \($0)/25. Your usual \(afterMatch($3)) is \($1)–\($2): as expected." },
        checkInBelowPostMatch: { "Today \($0)/25, lower than your usual \(afterMatch($3)) (\($1)–\($2))." },
        checkInLowestItem: { "Lowest: \($0) \($1)/5." },
        checkInFocal: { "\($0.prefix(1).uppercased() + $0.dropFirst()) \($1)/5, usually \($2)." },
        playedDaysAgo: { $0 == 1 ? "You played yesterday." : "You played two days ago." },

        sleepShortNight: { last, usual in
            "Last night \(last)" + (usual.map { " (usually \($0))" } ?? "")
                + ". Nights of 6 hours or less lower performance by several percent on average, most in the afternoon and evening."
        },
        sleepDebt: { "Last night \($0). The last 3 nights were \($1) short of your need of about \($2)." },
        sleepExpectedAfterEveningMatch: { "Last night \($0): after evening matches your nights are usually \($1)–\($2), so this is as expected." },
        sleepDebtAfterEveningMatch: { "The last 3 nights were still \($0) short of your need of about \($1)." },

        restingAcute: { "\($0) bpm, above your usual \($2)–\($3) on \($1) of the last 3 days." },
        restingAcuteCause: "A rise like this comes with illness, alcohol, poor sleep, heat or stress more often than with training.",
        restingSustained: { "7-day average \($0) bpm, above your usual \($1)–\($2)." },
        restingNormal: { "7-day average \($0) bpm, usual \($1)–\($2)." },
        restingFromStrap: "From your morning strap measurement.",

        hrvLearningSpan: { "Learning your usual HRV: measurements over \($0) of \($1) days." },
        hrvNotEnoughThisWeek: { n, needed, last in
            "Not enough measurements this week (\(n) of \(needed))" + (last.map { "; last \($0) ms" } ?? "") + "."
        },
        hrvLow: { "7-day average \($0) ms, below your usual \($1)–\($2) ms." },
        hrvAlsoSharpDrop: "Today and yesterday both well below.",
        hrvSharpDrop: { "Today \($0) ms and yesterday \($1) ms, both well below your usual \($2)–\($3) ms." },
        hrvHigh: { "7-day average \($0) ms, above your usual \($1)–\($2) ms. Not counted as off." },
        hrvNormal: { "7-day average \($0) ms, usual \($1)–\($2) ms." },
        hrvFewThisWeek: { "\($0) measurements this week; reliable from \($1)." },

        illRest: "You feel ill: rest and check again tomorrow. Today stays out of your usual values.",
        reasonIll: "You marked yourself ill in the check-in: rest today and check again tomorrow.",
        signNames: [.wellness: "check-in", .sleep: "sleep", .restingHR: "resting heart rate", .hrv: "HRV"],
        causes: [
            "alcohol": "3 or more drinks yesterday",
            "eveningMatch": "yesterday's evening match",
            "match": "yesterday's match",
            "shortNight": "a short night",
        ],
        sharedCause: { signs, cause in
            let text = "\(signs) are off, most likely for one shared reason: \(cause)."
            return text.prefix(1).uppercased() + text.dropFirst()
        },
        joinAnd: { names in
            names.count <= 1 ? names.first ?? "" : names.dropLast().joined(separator: ", ") + " and " + (names.last ?? "")
        },
        offForDays: { "\($0.prefix(1).uppercased() + $0.dropFirst()) off for \(days($1)) in a row." },
        provisional: "Provisional: fill in your check-in, the most sensitive sign.",
        basedOn: { "Based on \($0) of \($1) signs." },

        needGoodRange: { "Your good nights: \($0)–\($1)." },
        planBanking: { "Match in two days: \($0) minutes earlier tonight and tomorrow banks a little extra sleep." },
        planEveningMatchTonight: "Evening match today: a later night is normal afterwards, so tomorrow's plan makes up for it.",
        planAfterEveningMatch: { "After yesterday's evening match: \($0) minutes earlier tonight, and a 20–45 minute early-afternoon nap helps if your day allows." },
        planWeekDebt: { "Over the last 7 nights you slept \($0) less than your need. Studies suggest about four days of slightly longer nights make up 1 hour." },
        planEarlyKickoff: "Go to bed earlier rather than cutting the end of the night: waking early costs more performance than a late bedtime.",

        recoveryNeed: { "need \($0)" },
        recoveryExpectedDays: { "\($0) as expected after a match" },

        lateMeasurement: { "Measured \($0) minutes after you woke up. Right after waking, still lying down, keeps your trend comparable." },

        patternClear: "Clear in your data.",
        patternHint: "A hint, not yet clear.",
        habitualShortSleep: { "Your average over the last \($1) nights is \($0). The athletes' sleep consensus counts less than 7 hours as a habit as too little; one short night is not the problem, the habit is." },
        hrvAfterMatch: { percent, back, n in
            "The day after matches your HRV is \(percent) % below your usual"
                + (back <= 4 ? ", back in range by day \(back)" : " and still below on day 4") + " (\(matches(n)))."
        },
        restingAfterMatch: { bpm, back, n in
            "The day after matches your resting heart rate is \(bpm) bpm above your usual"
                + (back <= 4 ? ", back in range by day \(back)" : " and still above on day 4") + " (\(matches(n)))."
        },
        loadNextMorning: { "After your hardest third of days your next-morning check-in is \($0) points lower than after the easiest third (\($1) and \($2) days)." },

        caffeineTitle: "Late caffeine",
        condOneOrTwo: "after 1–2 drinks",
        condThreeOrMore: "after 3 or more drinks",
        metricCheckInWithoutStress: "Check-in without the stress answer",
        habitHRV: { cond, percent, with, without in
            "Next-morning HRV \(cond): \(abs(percent)) % \(percent >= 0 ? "lower" : "higher") than without (\(mornings(with)) and \(mornings(without)))."
        },
        habitHeartRate: { cond, bpm, with, without in
            "Next-morning heart rate \(cond): \(abs(bpm)) bpm \(bpm >= 0 ? "higher" : "lower") than without (\(mornings(with)) and \(mornings(without)))."
        },
        habitGroupMornings: { "\($0) \($1) (\(mornings($2)))" },
        habitWeekendOnly: "Most of these mornings were weekends, so they are compared with weekend mornings only.",
        habitContextAlcohol: "In large studies, more alcohol was followed by lower overnight HRV and a higher heart rate, even at low amounts.",
        habitNeedMore: { "Not enough mornings yet: at least \($2) with and \($2) without (now \($0) and \($1))." },
        habitExcluded: "Ill days are left out of both groups. Mornings after a match are left out too, unless most evenings with alcohol follow a match and there are enough such mornings with and without alcohol.",
        condAlcoholAfterMatch: "after a match with alcohol",
        condNoAlcoholAfterMatch: "after a match without",
        habitAfterMatchOnly: "Most of the evenings with alcohol followed a match, so mornings after a match are compared with each other.",
        habitNeedMoreAfterMatch: { "Not enough mornings after matches yet: at least \($2) with alcohol and \($2) without (now \($0) and \($1))." },
        habitAlcoholSleepWeak: "Sleep length shows alcohol poorly: a review of 27 studies in healthy adults found its effect on how long people sleep uncertain, so no clear difference here does not mean no effect.",
        eveningMatchExpected: "After an evening match the night is usually shorter, the heart rate higher and the HRV lower. That is expected.",
        eveningMatchWithAlcohol: "Yesterday was an evening match, and alcohol is logged for yesterday. After an evening match the night tends to be shorter, the heart rate higher and the HRV lower; after alcohol the heart rate tends to be higher and the HRV lower. Last night's numbers cannot say which of the two it was.",
        hrvExpectedAfterEveningMatch: "After an evening match this is expected and is not counted as a second sign off beside the resting heart rate.",

        recoveryCheckInAbove: "Latest above your usual range",
        recoveryCheckInFocal: "Latest: one answer well below its usual",
        recoverySleepDebt: "Short of your sleep need over the last 3 nights",
        recoverySleepExpected: "Last night as expected after an evening match",
        recoverySleepLonger: "Last night longer than usual",
        recoveryRestingAcute: { "Above your usual on \($0) of the last 3 days" },
        recoveryRestingBelow: "7-day average below your usual range (not counted as off)",
        recoveryHRVSharpDrop: "Today and yesterday well below your usual",
        recoveryHRVAbove: "7-day average above your usual range (not counted as off)",

        recoveryDayInside: "Inside your usual range",
        recoveryDayAbove: "Above your usual range",
        recoveryDayBelow: "Below your usual range",
        recoveryDayBelowNotOff: "Below your usual range (not counted as off)",
        recoveryDayFocal: "One answer well below its usual",
        recoveryDayBelowPostMatch: "Lower than your usual after a match",
        recoveryDayExpectedAfterMatch: "Lower, as usual after a match",
        recoveryDayShortNight: { "Short night: \($0) or less" },
        recoveryDaySleepBelowUsual: { "Under \($0) and more than \($1) under your usual" },
        recoveryDaySleepExpected: "As expected after an evening match",
        recoveryDaySleepLonger: "Longer than usual",
        recoveryDayHRVSharpDrop: "That morning and the one before well below your usual",
        recoveryDayLearning: "Still learning your usual",
        recoveryDayNotJudged: "Not judged: too few values in the last 7 days"
    )
}
