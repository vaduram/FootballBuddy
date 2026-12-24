import Foundation

private typealias N = ScoreNumbers

extension ScoreStrings {
    static let en = ScoreStrings(
        name: "Football readiness",
        outOf100: { "\($0)/100" },
        usualDay: { "Usual day: \($0)" },
        withLevel: { "\($0) · \($1)" },
        accessibility: { "Football readiness \($0) out of 100, \($1), based on \($2) of \($3) signs." },

        todayAbove: { "Today \($0), above your usual day (\($1))." },
        todayNear: { "Today \($0), close to your usual day (\($1))." },
        todayBelow: { "Today \($0), below your usual day (\($1))." },
        off: { "Today \($1): \($0) outside your normal, so below \($2)." },
        expectedAfterMatch: { "As usual for you after a match: \($0) \($1)." },
        adding: { "Adding points: \($0)." },
        taking: { "Taking points: \($0)." },
        allNearUsual: "All signs are close to your usual values.",
        restNearUsual: "The other signs are close to your usual values.",
        provisional: "Provisional: today's check-in is missing and can still change the number a lot.",
        learning: { "The number appears once at least \($0) signs have a result (now \($1) of \($2))." },
        affectedInside: { "Marked as affected today, so it moves the number only within its colour: \($0)." },
        ill: "You marked yourself ill: no number today. Rest.",
        changeUp: { "\($0) more than yesterday. Biggest change: \($1)." },
        changeDown: { "\($0) less than yesterday. Biggest change: \($1)." },

        barsTitle: { "Points against your usual day (\($0))" },
        notCounted: "not counted",
        offTag: "outside your normal",
        afterMatchTag: "usual after a match",
        illName: "ill",

        trendNote: "The same signs as the charts below, as one number.",
        trendCaption: { "Days with a number: \($0). Green \($1), orange \($2), red \($3)." },
        trendEmpty: "No days with a number yet. It appears once enough signs have a result.",
        trendLines: { "Dashed lines at \($0) and \($1): where the colour changes." },
        legendNumber: "Number",
        legendProvisional: "No check-in",

        metrics: { [english] }
    )

    static var english: MetricExplanation {
        MetricExplanation(
            id: "readinessScore",
            title: "Football readiness (0–100)",
            summary: "The traffic light's four signs as one number: \(N.usual) is your usual day.",
            what: "One number from 0 to 100 built from your morning check-in, last night's sleep, your resting heart rate and, with a chest strap, your morning HRV. Each sign adds or takes points against your own usual values, and the card lists them: \(N.usual) plus those points is the number. It is not a percentage of recovery, and it is not Apple's Readiness (0–10).",
            why: "One number is quick to read, but it can hide which sign is off. That is why the points of every sign are always shown, and why the number keeps exactly the colours of the traffic light.",
            howItWorks: "Each sign is placed in the band you see on the Recovery charts: 0 is your usual value, −1 the line below which the sign is off, +1 the top of the band. Going past the top adds nothing more. The check-in counts 1/3, sleep 1/3 and the heart 1/3 (resting heart rate and HRV 1/6 each; without a strap resting heart rate takes the whole third). A sign without a result is left out and the others share its weight. The number is \(N.usual) + \(N.spread) × the weighted average − \(N.penalty) for each sign off (at most two). So a green day is always \(N.low(.green))–\(N.high(.green)), orange \(N.low(.orange))–\(N.high(.orange)) and red \(N.low(.red))–\(N.high(.red)): the number never says anything else than the colour. The day after a match the check-in is placed against your usual day, so the number shows you are less fresh while the colour can stay green. The number appears once at least \(N.minimum) signs have a result; without today's check-in it is provisional; on a day you mark yourself ill there is no number. Today's suggestion and your plans follow the colour, not the number.",
            whatToDo: "Read the colour first, then the points: they show which sign moved. Changes under about \(N.change) points from one day to the next are mostly noise, so the app comments only on bigger ones. \(N.usual) is your normal day and 100 a rare one, not a goal.",
            limits: "It describes your recovery against your own normal. It is not validated, it does not predict performance, injuries or illness, and it cannot be compared with other players or with readiness scores from Oura, WHOOP, Garmin or Apple. It stays on your devices and is never shared.",
            evidence: "No composite readiness score has been validated, and manufacturers do not publish their formulas. The parts follow research: the check-in is the most sensitive sign, and HRV trials held back hard training when a sign was off instead of averaging it away. The numbers \(N.usual), \(N.spread) and \(N.penalty), the weights and the minimum are the app's own choices."
        )
    }
}
