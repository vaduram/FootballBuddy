import Foundation

private func hardDays(_ n: Int) -> String { "\(n) hard \(simplePlural(n, "day", "days"))" }

/// Numbers the metric explanations quote, taken from the calculation so text and code agree.
enum LoadGuideNumbers {
    static var hardReservePercent: Int { Int((BanisterTRIMP.hardReserve * 100).rounded()) }
    static var lightPercent: Int { Int((FatigueParameters.typical.lightThreshold * 100).rounded()) }
    static var recoveryPercent: Int { Int((FatigueParameters.typical.recoveryThreshold * 100).rounded()) }
    static var matchSharePercent: Int { Int((HardDays.matchShare * 100).rounded()) }
    static func halfLife(_ intensity: IntensityClass) -> Int { LoadText.halfLifeHours(FatigueParameters.typical.tau(intensity)) }
    static var mechanicalHalfLife: Int { LoadText.halfLifeHours(FatigueParameters.mechanicalTau) }
}

extension LoadStrings {
    static let en = LoadStrings(
        reasonStreakLight: { "\(hardDays($0)) in a row (\($1)): keep today light." },
        reasonStreakRecovery: { "Rest day due: \(hardDays($0)) in a row (\($1)). Easy movement is fine." },
        reasonFatigueLight: { "Your recent sessions still leave about \($0) % of the fatigue of the morning after a typical match: keep today light." },
        reasonFatigueRecovery: { "Rest day due: your recent sessions leave you about as tired as the morning after a match, or more (\($0) %)." },
        reasonLegsLight: { "Your legs still carry about \($0) % of the fast running and accelerations left the morning after a typical match: keep today light." },
        reasonLegsRecovery: { "Rest day due: your legs carry as much fast running as the morning after a match, or more (\($0) %)." },
        reasonCoping: "Your readiness signs are all normal, so a light session is fine instead of rest.",
        reasonSignOff: "With a readiness sign off as well, take a recovery day.",
        reasonMatchAfterStreak: { "\(hardDays($0)) in a row before today's match: tomorrow is a rest day." },

        reasonTopUp: { "You played \($0) \(simplePlural($0, "minute", "minutes")) yesterday: an optional top-up session at moderate effort is fine today." },
        reasonTeamAfterMatch: "Team training two days after the match: go, at a moderate effort of your own.",
        reasonTeamHardDay: "Today's team training is the hardest session of your week.",
        reasonTeamNormalDay: "Today's team training is a normal session, not the week's hardest.",
        reasonFreeDay: "No team training today: an optional session at moderate effort, or rest.",
        reasonNoPlanKnown: "No match and no team schedule known, so today is a moderate day. Add them for a sharper plan.",
        reasonUsualHardWeekday: "This weekday is usually your hardest training day.",
        reasonMatchInDaysPlain: { "Match in \($0) days\($1)." },
        reasonTeamOwnEffort: { "At team training keep your own effort around \($0)–\($1) of 10: sit out the hardest drill or game, skip extras today and tell your coach." },
        reasonTeamRecovery: "If you go to team training, do the warm-up and keep the rest very easy; no extras today.",
        weekdays: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"],
        dayWithMatch: { "\($0) match" },

        hardMinutesRange: { "with \($0)–\($1) hard minutes" },
        hardMinutesMax: { "no more than \($0) hard minutes" },
        hardMinutesBursts: { "no more than \($0) hard minutes, in short bursts" },
        hardMinutesNone: "no hard minutes",
        highSpeedRange: { "high-speed running \($0)–\($1) of a typical match" },
        highSpeedMax: { "high-speed running up to \($0) of a typical match" },
        budgetLowered: { "Lower than this day type alone: with the team sessions still ahead, this week would reach about \($0) against your usual \($1)." },
        fatigueLowered: "Lowered for the hard days behind you.",

        hardDaysTitle: "Hard days",
        hardDaysWeek: { "\(hardDays($0)) in the last 7 days" },
        hardDaysUsual: { "usually \($0)" },
        hardDaysStreak: { "\($0) in a row up to yesterday" },
        ledgerNote: "Load counts how much you trained, hard days how hard. Four easy sessions can add up to the load of two hard ones, but they don't tire you or keep your speed the same way.",
        noHardDays: "Nothing hard in the last 7 days: one hard session keeps your speed and fitness.",
        manyHardDays: { "More hard days than usual (\($0), usually \($1)), even if the load looks normal." },
        manyHardDaysLoadHigh: { "More hard days than usual (\($0), usually \($1)), and the load is well above usual too." },
        manyHardDaysPlain: { "More hard days than usual (\($0), usually \($1))." },
        freshnessLine: { "Leftover fatigue: about \($0) % of the morning after your typical match." },
        freshnessLow: "Leftover fatigue: low, you are fresh.",
        freshnessTypical: "Based on typical recovery times until the app has learned yours from your check-ins.",
        freshnessPersonal: { "Recovery times fitted to your \($0) check-ins after training days." },

        sessionRated: { "Load \($0): effort \($1) × \($2) min." },
        sessionFromHeartRate: { "Load about \($0), estimated from heart rate: rate the effort for accuracy." },
        sessionFromHeartRateApprox: { "Load about \($0), approximate, estimated from the wrist heart rate: rate the effort for accuracy." },
        sessionFromDuration: { "Load about \($0), estimated from the duration: rate the effort for accuracy." },
        sessionHardMinutes: { "\($0) hard minutes made up \($1) % of the heart-rate load." },
        sessionNoHardMinutes: "No hard minutes by heart rate.",
        sessionHighSpeed: { "High-speed running: \($0) of your typical match." },
        sessionHighSpeedTypical: { "High-speed running: \($0) of a typical amateur match (yours after three matches)." },
        sensorOptical: "Heart-rate load from the wrist sensor is approximate: the sensor is less exact at high intensity.",
        sensorOpticalWhy: "Errors in heart rate grow in the load: with the same ECG sensor in a vest instead of a chest strap, a 3.3 % error in heart rate became a 9.0 % error in the heart-rate load, the TRIMP (Parak 2021, one study by the sensor's maker). The effort rating stays the main load number.",
        restingAssumed: "Resting heart rate is taken as 60 bpm until Health has two weeks of it.",

        metrics: { LoadStrings.englishMetrics($0) },
        dayAdviceAddendum: { "Hard days in a row: from \($0), or with leftover fatigue close to the morning after a match, the day is at most light; from \($1), or with more fatigue than after a match, it becomes a recovery day. Without a match close by, the team's hardest training is the main day, other team days are normal sessions and free days are optional. On team days the suggestion says how hard to go; it never replaces the coach's session." },
        extrasRestDay: "Rest day due after your hard days: mobility at most today.",
        extrasNoHard: "No gym or intervals today and tomorrow: let the hard days settle first."
    )

    static func englishMetrics(_ limits: StreakLimits = .typical) -> [MetricExplanation] {
        let n = LoadGuideNumbers.self
        return [
            MetricExplanation(
                id: "heartRateLoad",
                title: "Heart-rate load and hard minutes",
                summary: "Not every minute weighs the same: heart rate shows which minutes of a session were hard.",
                what: "From your heart rate the app weighs every second of a session: the higher it sits between your resting and maximum heart rate, the more that minute counts. Hard minutes are those above \(n.hardReservePercent) % of that range. With GPS, high-speed running (19.8 km/h and faster) and accelerations are compared with your typical match.",
                why: "Effort × minutes is one average for the whole session, so 30 minutes of tactics and 20 minutes of conditioning running blur together. In the heart-rate weighting a minute at 90 % of the range counts almost four times as much as a minute at 50 %. Fast running tires the legs most, and effort ratings capture it only partly.",
                howItWorks: "Effort × minutes stays the headline load. A session without an effort rating gets an estimate from heart rate, using your own ratio of effort × minutes to heart-rate load (the middle value of your rated sessions with heart rate, once there are \(LoadCalibration.minimumRatioSessions); a typical value before that), and is marked as estimated. Without heart rate the estimate comes from the duration. Heart rate counts only with few gaps and no implausible spikes. Resting heart rate comes from Apple Health (60 bpm until it has \(LoadCalibration.restingMinimumDays) days).",
                whatToDo: "Keep rating your effort: it is still the most reliable number. If you train with zones or intervals or take the fitness test, a chest strap or an arm-worn optical sensor makes the hard minutes more exact than the wrist sensor; for everything else the watch is enough.",
                limits: "The wrist sensor is less exact at high intensity, exactly the minutes that count most, and heat raises heart rate. Watch GPS reads short sprints and accelerations low, so compare yourself only with yourself, on the same device. The weighting is a general formula, not a lab-tested curve of your own.",
                evidence: "Strong for effort × minutes. The heart-rate weighting is a published formula, and adding it up sample by sample follows a published method. The thresholds and the match comparison are the app's own defaults."
            ),
            MetricExplanation(
                id: "freshness",
                title: "Leftover fatigue",
                summary: "How much of your recent sessions you still carry, compared with the morning after a typical match.",
                what: "Every session leaves fatigue that fades over the next days. The app adds up what is left this morning and compares it with the morning after your typical match: 100 % means about as tired as after a match.",
                why: "Recovery takes about a day after easy training, at least two after hard training and three or more after a match. So two or three hard days in a row add up, even when each one alone was fine.",
                howItWorks: "What is left halves in about \(n.halfLife(.easy)) hours after an easy session, \(n.halfLife(.moderate)) hours after a moderate one and \(n.halfLife(.hard)) hours after a hard one; fast running and accelerations fade more slowly (\(n.mechanicalHalfLife) hours). From \(n.lightPercent) % today's suggestion is at most light, from \(n.recoveryPercent) % a recovery day, unless all your readiness signs are normal. After \(FatigueCalibration.minimumCheckIns) check-ins on mornings after training, the app fits how fast you recover to your own answers.",
                whatToDo: "Use it to place your hard sessions: after two hard days an easy one lets the fatigue fade. Answer the morning check-in, so the app can learn how quickly you recover.",
                limits: "The recovery times come from studies, mostly of trained and professional players, not from your body, until the app has learned from your check-ins. Training without the watch and sessions without a rating make you look fresher than you are. It describes fatigue; it does not predict injuries.",
                evidence: "Moderate for how long recovery takes; low for the exact recovery times and thresholds, which are the app's own defaults."
            ),
            MetricExplanation(
                id: "hardDays",
                title: "Hard days",
                summary: "How hard your week was, counted separately from how much you trained.",
                what: "A day is hard with a match of \(Int(HardDays.matchMinutes)) minutes or more, a session at effort \(HardDays.hardEffort) or more lasting at least \(Int(HardDays.hardEffortMinutes)) minutes, or a day's load of at least \(n.matchSharePercent) % of your typical match. \(Int(HardDays.heartRateHardMinutes)) or more hard minutes by heart rate count too, rated or not.",
                why: "Four easy sessions can add up to the same load as two hard ones, but they don't tire you the same way, and they don't keep your speed and fitness the same way either. So the app keeps two ledgers: load for how much, hard days for how hard.",
                howItWorks: "Hard days in a row: from \(limits.light) today's suggestion is at most light, from \(limits.recovery) a rest day is due. These limits follow from the leftover-fatigue model, so the two never disagree, and they move by one day once the app has learned how fast you recover. On a team-training day the app never tells you to skip the session: it says how hard to go there and whether to add extras.",
                whatToDo: "Keep hard days hard and easy days easy. When the coach runs a hard session on a day the app suggests easy, train, but sit out the hardest drill and skip extras.",
                limits: "No study has tested a rule like 'rest after three hard days' in amateur football; it is a careful default built from recovery research. Matches and sessions you did not record don't count.",
                evidence: "Moderate that intensity matters more than volume for fatigue and fitness; low for the exact definition and limits, which are the app's own defaults."
            ),
        ]
    }
}
