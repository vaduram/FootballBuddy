import Foundation

extension WeekReviewStrings {
    static let en = WeekReviewStrings(
        title: "Your week",
        note: "Your own numbers against your usual weeks: a description of your training, not a verdict.",
        sectionLoad: "Load",
        sectionSessions: "Matches and trainings",
        sectionRecovery: "Readiness and sleep",
        sectionFitness: "Fitness",
        sectionPlan: "Training plan",
        sectionNextWeek: "Next week",
        sectionHighlights: "Highlights",

        hardDays: { "\($0) hard \(simplePlural($0, "day", "days")) this week" },
        fatigueTitle: "Monday morning",

        matches: "Matches",
        trainings: "Trainings",
        minutes: "Minutes",
        distance: "Distance",
        sprints: "Sprints",
        topSpeed: "Top speed",
        accelerations: "Accelerations",
        extrasDone: { "\($0) \(simplePlural($0, "extra", "extras")) done" },
        noSessions: "No session recorded this week.",

        readinessMornings: "Readiness mornings",
        levelGreen: "Ready",
        levelOrange: "Go easier",
        levelRed: "Easy day",
        levelUnknown: "No light",
        sleepAverage: { "\($0) a night on average (\($1) \(simplePlural($1, "night", "nights")))" },
        sleepUsual: { "usually \($0)" },
        sleepNone: "No sleep data this week.",

        gateMovesOn: { "You did \($0) % of the plan week and your readiness held: next week moves on." },
        gateTooLittle: { "The plan week reached \($0) % (\(PlanningNumbers.completionPercent) % moves it on): next week repeats its level." },
        gateRedDays: { "\($0) \(simplePlural($0, "morning", "mornings")) with several readiness signs off: next week repeats its level." },
        gateEffort: { "Your trainings felt like a \($0) instead of your usual \($1) of 10: next week repeats its level." },

        nextWeekEmpty: "No match or team training set for next week.",
        matchNoOpponent: "Match",
        openWeekPlan: "Day-by-day suggestions",

        highlightTopSpeed: { "New top speed: \($0)" },
        highlightLongestSprint: { "Longest sprint so far: \($0)" },
        highlightPlan: "Plan week done: next week moves on",
        highlightActiveWeeks: { "\($0) \(simplePlural($0, "week", "weeks")) in a row with football" },
        highlightCheckIns: "Checked in every morning",
        highlightWarmUps: { "FIFA 11+ warm-up \($0) \(simplePlural($0, "time", "times"))" },
        highlightSleep: { "7 hours or more on all \($0) \(simplePlural($0, "night", "nights"))" },

        loadValue: { "load \($0)" },
        usual: { "usually \($0)" },

        notificationBody: "Monday to Sunday at a glance, and what next week holds.",
        reminderToggle: "Weekly review",
        reminderFollows: { "This Sunday at \($0): after your last session of the week. Change the time to set it yourself." },
        reminderAutomatic: "After my last session",
        reminderFooter: "Sunday evening: your week in numbers and what next week holds."
    )
}
