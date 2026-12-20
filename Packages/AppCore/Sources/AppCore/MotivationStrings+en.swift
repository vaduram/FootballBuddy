import Foundation

private func unit(_ n: Int, _ unit: AchievementUnit) -> String {
    let one = n == 1
    return switch unit {
    case .days: one ? "day" : "days"
    case .weeks: one ? "week" : "weeks"
    case .nights: one ? "night" : "nights"
    case .sessions: one ? "session" : "sessions"
    case .kilometres: "km"
    case .mornings: one ? "morning" : "mornings"
    case .matches: one ? "match" : "matches"
    case .pitches: one ? "pitch" : "pitches"
    case .seasons: one ? "season" : "seasons"
    case .tests: one ? "test" : "tests"
    case .friends: one ? "friend" : "friends"
    case .challenges: one ? "challenge" : "challenges"
    }
}

private func quantity(_ n: Int, _ u: AchievementUnit) -> String { "\(n) \(unit(n, u))" }

extension MotivationStrings {
    static let en = MotivationStrings(
        title: { kind in
            switch kind {
            case .checkIn7: "Check-in week"
            case .checkIn4Weeks: "Check-in month"
            case .warmUp4: "FIFA 11+ habit"
            case .activeWeeks4: "Every week"
            case .activeWeeks12: "Season rhythm"
            case .sleep7: "Sleep week"
            case .firstMatch: "First match"
            case .firstCheckIn: "First check-in"
            case .firstWarmUp: "First FIFA 11+"
            case .firstPitch: "Home ground"
            case .firstHRV: "First morning HRV"
            case .wholePitch: "Whole pitch"
            case .fullMonth: "Full month"
            case .returns: "Returns"
            case .communityJoined: "Community member"
            case .firstFriend: "First friend"
            case .competitionComparison: "In your competition"
            case .topSpeed: "Top speed record"
            case .longestSprint: "Longest sprint record"
            }
        },
        rule: { kind in
            switch kind {
            case .checkIn7: "Check in 7 days in a row."
            case .checkIn4Weeks: "Check in on at least 5 days of the week, 4 weeks in a row."
            case .warmUp4: "Do the FIFA 11+ warm-up twice a week, 4 weeks in a row."
            case .activeWeeks4: "Record at least one session every week, 4 weeks in a row."
            case .activeWeeks12: "Record at least one session every week, 12 weeks in a row."
            case .sleep7: "Sleep 7 hours or more, 7 nights in a row."
            case .firstMatch: "Record your first match."
            case .firstCheckIn: "Fill in your first morning check-in."
            case .firstWarmUp: "Do the FIFA 11+ warm-up for the first time."
            case .firstPitch: "Let the app find your first pitch, or mark it yourself."
            case .firstHRV: "Take your first morning HRV measurement."
            case .wholePitch: "Spend at least 30 s in each of the nine pitch zones in one session (on a saved pitch)."
            case .fullMonth: "Complete every challenge of one month."
            case .returns: "Counts each session you record after 14 days or more without one. There is nothing to reach: it only counts."
            case .communityJoined: "You share with other players in the community."
            case .firstFriend: "Follow a friend or let one follow you."
            case .competitionComparison: "Appear in your competition's comparison."
            case .topSpeed: "Comes on its own when a session beats your best top speed by about 1 km/h, after 5 sessions. Never a target."
            case .longestSprint: "Comes on its own when a session beats your longest sprint by 5 m, after 5 sessions. Never a target."
            }
        },
        category: { category in
            switch category {
            case .streak: "Streaks"
            case .milestone: "Milestones"
            case .community: "Community"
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
        zonesOutside: { "\($0) min off the pitch not counted." },

        ladderTitle: { kind in
            switch kind {
            case .sessions: "Sessions"
            case .matches: "Matches"
            case .distance: "Distance"
            case .activeWeeks: "Active weeks"
            case .seasons: "Seasons"
            case .pitches: "Pitches"
            case .checkIns: "Check-ins"
            case .warmUps: "FIFA 11+"
            case .ratedSessions: "Rated sessions"
            case .matchNotes: "Match diary"
            case .hrvMornings: "Morning HRV"
            case .challenges: "Monthly challenges"
            case .goodNights: "Sleep 7 h+"
            case .mobility: "Mobility"
            case .recoveryAfterMatches: "Recovery after matches"
            case .guidedWeeks: "Guided workouts"
            case .fitnessTests: "Fitness tests"
            case .friends: "Friends"
            }
        },
        ladderRule: { kind in
            switch kind {
            case .sessions: "Every recorded training and match counts."
            case .matches: "Every recorded match counts."
            case .distance: "The distance of all your recorded sessions, added up for good."
            case .activeWeeks: "Every week with at least one recorded session. A missed week takes nothing away."
            case .seasons: "Every season (July to June) with sessions in 8 different weeks."
            case .pitches: "Every saved pitch you have a session on."
            case .checkIns: "Every morning with a check-in."
            case .warmUps: "Every day with the FIFA 11+ warm-up."
            case .ratedSessions: "Every session with an effort rating."
            case .matchNotes: "Every match with a diary entry."
            case .hrvMornings: "Every morning HRV measurement."
            case .challenges: "Every monthly challenge completed."
            case .goodNights: "Every night of 7 hours or more."
            case .mobility: "Every day with mobility."
            case .recoveryAfterMatches: "Every match followed within 2 days by something light: mobility, an easy run, a swim or a ride."
            case .guidedWeeks: "Every week with a completed guided workout or a mobility or yoga set over 10 minutes. One a week is enough."
            case .fitnessTests: "Every fitness or camera test at least 3 weeks after the previous one. Tests count, not scores."
            case .friends: "Every friend you follow or who follows you."
            }
        },
        ladderGroup: { group in
            switch group {
            case .football: "Football"
            case .habits: "Habits"
            case .recovery: "Recovery"
            case .extras: "Extras"
            case .community: "Community"
            }
        },
        tier: { level in
            switch level {
            case ...1: "Bronze"
            case 2: "Silver"
            case 3: "Gold"
            case 4: "Platinum"
            default: "Level \(level)"
            }
        },
        amount: quantity,
        nextTier: { "Next: \($0)" },
        newLevel: "New level",
        levelsHeading: "Levels",
        levelsNote: "Levels never end and never reset: every session, morning and night adds up.",

        challengeTitle: { kind in
            switch kind {
            case .checkIns: "Morning check-ins"
            case .hrvMornings: "Morning HRV"
            case .goodNights: "7-hour nights"
            case .mobility: "Mobility"
            case .recoveryAfterMatches: "Recover after matches"
            case .restWeeks: "A rest day every week"
            case .warmUpWeeks: "FIFA 11+ twice a week"
            case .ratedSessions: "Rate your sessions"
            case .matchNotes: "Match diary"
            }
        },
        challengeRule: { kind, n in
            switch kind {
            case .checkIns: "Check in on \(quantity(n, .mornings)) this month."
            case .hrvMornings: "Measure your morning HRV on \(quantity(n, .mornings)) this month."
            case .goodNights: "Sleep 7 hours or more on \(quantity(n, .nights)) this month."
            case .mobility: "Do mobility on \(quantity(n, .days)) this month."
            case .recoveryAfterMatches: "After \(quantity(n, .matches)), do something light within 2 days: mobility, an easy run, a swim or a ride."
            case .restWeeks: "Keep at least one day without training in \(quantity(n, .weeks)) of this month. Mobility is fine."
            case .warmUpWeeks: "Do the FIFA 11+ warm-up twice a week in \(quantity(n, .weeks)) of this month."
            case .ratedSessions: "Give an effort rating to \(quantity(n, .sessions))."
            case .matchNotes: "Fill in the match diary after \(quantity(n, .matches))."
            }
        },
        challengesHeading: "This month's challenges",
        daysLeft: { $0 == 1 ? "1 day left" : "\($0) days left" },
        pausedNote: { "Adjusted for \(quantity($0, .days)) of illness, pain or a break." },
        challengeComplete: "Challenge complete",
        challengeDone: "Done",
        monthResult: { done, total in "\(done) of \(total) done" },
        pastMonths: "Past months",
        noPastMonths: "Finished months appear here.",

        earnedTotal: { "Earned: \($0)" },
        principle: "Badges, endless levels and monthly challenges reward the basics: turning up, sleep, check-ins, warm-ups and recovery. None of them asks you to train harder.",
        streakPauseNote: "Days you mark ill, log pain or spend on a break never end a streak: they are skipped."
    )
}
