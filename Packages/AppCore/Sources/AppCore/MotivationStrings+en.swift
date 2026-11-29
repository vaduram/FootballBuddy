import Foundation

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    switch unit {
    case .days: n == 1 ? "day" : "days"
    case .weeks: n == 1 ? "week" : "weeks"
    case .nights: n == 1 ? "night" : "nights"
    case .sessions: n == 1 ? "session" : "sessions"
    case .kilometres: "km"
    }
}

extension MotivationStrings {
    static let en = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Check-in week"
            case .checkIn30: "Check-in month"
            case .warmUp4: "FIFA 11+ habit"
            case .activeWeeks4: "Every week"
            case .activeWeeks12: "Season rhythm"
            case .sleep7: "Sleep week"
            case .firstMatch: "First match"
            case .sessions10: "10 sessions"
            case .sessions50: "50 sessions"
            case .sessions100: "100 sessions"
            case .distance100: "100 km"
            case .distance500: "500 km"
            case .firstPitch: "Home ground"
            case .firstHRV: "First morning HRV"
            case .topSpeed: "Top speed record"
            case .longestSprint: "Longest sprint record"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Check in 7 days in a row."
            case .checkIn30: "Check in 30 days in a row."
            case .warmUp4: "Do the FIFA 11+ warm-up twice a week, 4 weeks in a row."
            case .activeWeeks4: "Record at least one session every week, 4 weeks in a row."
            case .activeWeeks12: "Record at least one session every week, 12 weeks in a row."
            case .sleep7: "Sleep 7 hours or more, 7 nights in a row."
            case .firstMatch: "Record your first match."
            case .sessions10: "Record 10 sessions."
            case .sessions50: "Record 50 sessions."
            case .sessions100: "Record 100 sessions."
            case .distance100: "Cover 100 km in recorded sessions."
            case .distance500: "Cover 500 km in recorded sessions."
            case .firstPitch: "Let the app find your first pitch, or mark it yourself."
            case .firstHRV: "Take your first morning HRV measurement."
            case .topSpeed: "Beat your best top speed by about 1 km/h, once you have 5 sessions."
            case .longestSprint: "Beat your longest sprint by 5 m, once you have 5 sessions."
            }
        },
        category: { category in
            switch category {
            case .streak: "Streaks"
            case .milestone: "Milestones"
            case .personalBest: "Personal bests"
            }
        },
        progress: { done, target, u in "\(done) of \(target) \(unit(target, u))" },
        streakNow: { n, u in "Current streak: \(n) \(unit(n, u))" },
        bestSoFar: { "Best so far: \($0)" },
        unlocked: "Achievement unlocked",
        newBest: "New personal best",

        third: { third in
            switch third {
            case .defensive: "Defensive third"
            case .middle: "Middle third"
            case .attacking: "Attacking third"
            }
        },
        channel: { channel in
            switch channel {
            case .left: "Left"
            case .centre: "Centre"
            case .right: "Right"
            }
        },
        zoneSentence: { percent, third, side, distance in
            let zone = switch third {
            case .defensive: "the defensive third"
            case .middle: "the middle third"
            case .attacking: "the attacking third"
            }
            let lean = switch side {
            case .left: "more on the left"
            case .right: "more on the right"
            case .even: "evenly across the width"
            }
            return distance
                ? "You covered \(percent) % of your distance in \(zone), \(lean)."
                : "You spent \(percent) % of your time in \(zone), \(lean)."
        },
        zonesEstimated: "The pitch outline is estimated from your track, so the zones are approximate.",
        zonesOutside: { "\($0) min off the pitch not counted." }
    )
}
