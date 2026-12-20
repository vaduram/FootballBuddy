import Foundation

extension PlanningStrings {
    static let en = PlanningStrings(
        easeOffMornings: "Your readiness has been below usual on \(PlanningNumbers.offLimit) or more of the last \(PlanningNumbers.offWindow) mornings: a lighter week, no hard extras for 3 days.",
        easeRedTwoMornings: "Several readiness signs off two mornings in a row: only one strength session and mobility this week, and shorter.",
        easeAddBack: "Two weeks under your usual load and your signs are normal: one extra session is back this week.",

        baselineOwn: { "Your baseline week: about \($0) (effort × minutes), the middle of your last \($1) normal \(simplePlural($1, "week", "weeks")) before the break." },
        baselineTypical: { "Baseline week: about \($0), a typical amateur week (two trainings and a match). After three normal weeks with the app it becomes your own." },
        weekGoal: { "This week: about \($0)–\($1)." },
        lastWeek: { "Last week: \($0)." },
        gateMovesOn: { "Last week you did \($0) % of the plan and your readiness held, so the plan moves on." },
        gateTooLittle: { "Last week reached \($0) % of the plan (\(PlanningNumbers.completionPercent) % moves it on), so this week repeats its level." },
        gateRedDays: { "Last week had \($0) \(simplePlural($0, "morning", "mornings")) with several readiness signs off, so this week repeats its level." },
        gateEffort: { "Your trainings felt like a \($0) instead of your usual \($1) of 10, so this week repeats its level." },
        taperWeek: "Final week: about \(PlanningNumbers.taperCutLow)–\(PlanningNumbers.taperCutHigh) % less volume at the same intensity, so you start fresh.",
        driftStart: { "Nothing logged for \($0) \(simplePlural($0, "day", "days")) before the start, so week 1 begins at \(PlanningNumbers.driftPercent) % of your baseline instead of \(PlanningNumbers.weekOnePercent) %." },
        compressed: "Only three weeks to the first match: the plan keeps the lighter last week and has one build week less.",
        comebackWeekOne: "Week 1: no intervals and nothing above effort 6. A full match fits from week 2, once you have done two team sessions.",
        fitnessMarker: { "Heart rate at \($0) km/h: \($1) → \($2) bpm since the start (lower usually means fitter)." },
        rechargeWeek: "A week off is fine: easy movement only if you feel like it.",
        keepFitWeek: "Two short hard sessions a week keep most of your running fitness; in studies, two weeks of complete rest cost players measurable fitness.",
        twoMatchWeek: { "Two matches this week (\($0)): no extra running, the matches carry the load. Gym only on a day at least three days from both." },
        lowExposureWeek: "No match this week and little hard football lately: one hard session (intervals or a small-sided game) keeps your speed and fitness.",
        repeatedWeek: "repeated",
        hardSessions: { "incl. \($0) short hard \(simplePlural($0, "session", "sessions"))" },

        reasonTaper: { "Important match in \($0) \(simplePlural($0, "day", "days"))\($1): the week before it aims at about \(PlanningNumbers.taperPercent) % of your usual load with the intensity kept, so shorter sessions and fewer extras." },
        reasonTeamCeiling: { "Team training \($0) \(simplePlural($0, "day", "days")) before the match: go, and keep your own effort to about \($1) % of your hardest training of the week." },
        reasonSoloActivation: "On your own: 15–25 minutes with 4–6 short accelerations at effort 4–5, or rest.",
        reasonRedTwoMornings: "Several readiness signs off two mornings in a row: take a recovery day. This week's extras drop to one strength session and mobility.",
        reasonOffMornings: { "Your readiness was below usual on \($0) of the last \(PlanningNumbers.offWindow) mornings: a lighter week, so no main day and no hard extras for the next 3 days." },
        reasonAddBack: "Two weeks below your usual load and your readiness signs are normal: today can be a harder session again.",

        taperTrimmed: { "Trimmed for the important match: the 7 days before it would reach about \($0); the taper aims at about \($1)." },
        budgetOverPlan: { "Lower than this day type alone: with the team sessions still ahead, this week would reach about \($0) against this week's plan of about \($1)." },
        teamCeiling: { "Team training this close to the match: up to about \($0), \($1) % of your main training day." },

        extrasTrend: "No gym or intervals for 3 days: your readiness has been below usual.",

        extrasAddBack: "Two weeks under your usual load and your signs are normal: one interval session brings the intensity back.",

        importantMatch: "Important match",
        importantMatchFooter: "The 7 days before an important match aim at about \(PlanningNumbers.taperPercent) % of your usual load with the intensity kept.",

        warmUpModeTraining: { "Training · \($0) min" },
        warmUpModeMatch: { "Before a match · \($0) min" },
        warmUpModeSplit: { "Before training, split · \($0) min" },
        warmUpModeAfter: { "After training · \($0) min" },
        warmUpFooter: "FIFA 11+ is the football warm-up with the best trial evidence for amateur players. Twice a week before training; before a match only the running parts. The FIFA 11+ manual shows how to do each exercise.",
        warmUpAfterNote: "Part 2 after training, 10 minutes. Done after parts 1 and 3 before the same training, it counts as one of the two full sessions; on its own it does not. A trial with semi-professional players found the split version worked as well as doing all three parts before training.",
        teamDidWarmUp: "The team did the 11+ today",
        teamWarmUpCounted: "Team warm-up counted for today",
        postTrainingThisWeek: { "Part 2 after training this week: \($0)" },
        levelSuggestion: { "\($0) \(simplePlural($0, "session", "sessions")) since you chose this level: try level \($1) of part 2 if you can keep good form." },
        lowAdherence: "Fewer than two a week for three weeks: try it at the start of every team training, or ask your coach to run it with the team.",
        teamLedNoReminders: { "No reminders on \($0): your team usually does the warm-up." },

        warmUpSummary: "A 20-minute warm-up with the best trial evidence among football warm-ups for amateur players.",
        warmUpHowItWorks: "The app counts the full warm-ups you mark as done this week, including the ones your team leads; the aim is \(FIFA11Plus.sessionsPerWeek). Before a match only parts 1 and 3 are done, and they don't count. With the reminder on, it reminds you on your training days until you reach that, but not on a weekday where your team led it on \(FIFA11Plus.teamLedMinimum) of the last \(FIFA11Plus.teamLedOccasions) occasions. A \(FIFA11Plus.postTrainingMinutes)-minute part 2 after training is counted on its own. After \(FIFA11Plus.sessionsPerLevel) sessions at one level, the app offers the next level of part 2.",
        dayAdviceAddendum: "Before a match you mark as important, the 7 days before it aim at about \(PlanningNumbers.taperPercent) % of your usual load with the intensity kept. At team training two days before a match keep your own effort to about \(PlanningNumbers.mdMinus2Percent) % of your main training day, the day before to about \(PlanningNumbers.mdMinus1Percent) %. Several readiness signs off two mornings in a row make a recovery day; below usual on \(PlanningNumbers.offLimit) of the last \(PlanningNumbers.offWindow) mornings rules out a main day and keeps hard extras out for 3 days. After \(PlanningNumbers.underLoadDays) days clearly below your usual load with every sign normal, a free day can be a harder one again.",
        metrics: { PlanningStrings.englishMetrics() }
    )

    static func englishMetrics() -> [MetricExplanation] {
        let n = PlanningNumbers.self
        return [
            MetricExplanation(
                id: "trainingPlan",
                title: "Training plans",
                summary: "Pre-season and comeback plans sized from your own weeks before the break, moving on only when a week went well.",
                what: "A plan sets the extras for each week (strength, running, mobility) and, in pre-season and after a break, a load goal for the week: effort × minutes of team training, matches and extras together. The goal is a share of your baseline week, the middle of your last 3–4 normal weeks before the break.",
                why: "After two to twelve weeks off, players lose aerobic fitness, jump height and repeated sprints, and off-season programmes only partly make up for it. Building up from your own level is safer ground than a fixed number, and a week that went badly is better repeated than pushed through.",
                howItWorks: "Pre-season: week 1 at about \(n.weekOnePercent) % of your baseline (\(n.driftPercent) % after ten days or more without anything logged), rising toward \(n.peakPercent) %, each week at most 1.3 × the average of the plan's earlier weeks; the last week cuts \(n.taperCutLow)–\(n.taperCutHigh) % of the volume and keeps the intensity. Comeback: about 50–60 %, 70–80 % and 90–100 % of your baseline. The plan moves on only when last week reached \(n.completionPercent) % of the plan (extras or load), had at most one morning with several readiness signs off, and your trainings felt no more than \(Format.number(PlanProgress.maximumEffortRise, digits: 1, language: .en)) effort points harder than before the break; otherwise it repeats the week. A winter break starts with one or two weeks off, then two short hard sessions and one or two strength sessions a week.",
                whatToDo: "Log your extras and rate your sessions: the plan can only judge what it sees. A repeated week is not a failure; it is the plan fitting your pace.",
                limits: "No study sets weekly progression rates for amateur footballers, and a fixed 10 % rule did no better than a standard programme in a trial with novice runners. The shares and the gate are the app's own defaults. After an injury or illness, follow your doctor or physio: these plans are for time off without injury.",
                evidence: "Strong that time off costs fitness and that keeping the intensity holds it; low for the exact shares and thresholds."
            ),
        ]
    }
}
