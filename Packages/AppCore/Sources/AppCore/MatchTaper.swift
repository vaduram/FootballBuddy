import Foundation

// Pre-match taper (docs/research/algorithms/PLANNING.md R7, R2). Before a match the player marked as
// important, the 7 days before it aim at about 0.8 × the usual week with the intensity kept: in professional
// teams about −20 % duration and frequency with intensity kept went with more high-intensity match running
// (Fessi 2016 [pro]); across sports a 2-week taper cut volume by 41–60 % (Bosquet 2007, mostly individual
// sports). On the two team days before any match the player's own effort has a ceiling relative to their
// main training day, from one elite team's sRPE (Oliveira 2019 [pro]: MD−2 274/342 = 0.80, MD−1 212/342 =
// 0.62). Medium-low confidence for amateurs; the app never tells the player to skip a team session.

/// The room left in the 7 days before an important match.
public struct TaperBudget: Sendable, Equatable {
    public var matchDay: Date
    /// Effort × minutes from 7 days before the match to yesterday.
    public var done: Double
    /// Usual sessions × team trainings from tomorrow to the day before the match.
    public var planned: Double
    public var usualWeek: Double
    /// 0.8 × the usual week.
    public var limit: Double
    public var projected: Double
    public var trimmed: Bool
}

public enum MatchTaper {
    public static let weekShare = 0.8
    public static let windowDays = 7
    public static let mdMinus2Share = 0.8
    public static let mdMinus1Share = 0.65
    /// The team session's range is the ceiling's upper quarter.
    static let ceilingFloor = 0.75

    /// The ceiling share for a team session `toMatch` days before a match; `nil` on other days.
    public static func teamCeilingShare(toMatch: Int?) -> Double? {
        switch toMatch {
        case 2?: mdMinus2Share
        case 1?: mdMinus1Share
        default: nil
        }
    }

    public static func isImportant(_ match: Date?, important: [Date], calendar: Calendar) -> Bool {
        guard let match else { return false }
        return important.contains { calendar.isStoredDay($0, sameDayAs: match) }
    }

    /// The week plan's extras before an important match: one conditioning session and the upper-body session
    /// fewer, sessions 20 % shorter; strength stays (the 3-day rule already keeps it away from the match).
    public static func ease(_ target: PlanWeekTarget) -> PlanWeekTarget {
        var t = target
        t.conditioning = max(0, t.conditioning - 1)
        t.upperCore = 0
        t.minutesScale *= weekShare
        // The taper covers the week plan's seven days, next week's days too.
        t.nextWeek = target.nextWeek.map(ease)
        return t
    }

    /// The median load of the player's rated trainings on main days (42 days), or the usual session.
    static func mainDayMedian(rated: [SessionSummary], matchDays: Set<Date>, usualLoad: Double, calendar: Calendar) -> Double {
        let main = rated.filter { TargetLoad.dayType(of: $0.startDate, matchDays: matchDays, calendar: calendar) == .main }
        guard main.count >= TargetLoad.minimumSessions, let median = Stats.median(main.compactMap(\.load)) else { return usualLoad }
        return median
    }

    static func budget(memory: TrainingMemory, schedule: WeeklySchedule?, usualWeek: Double, usualLoad: Double, high: Double,
                       match: Date, matchDays: Set<Date>, now: Date, calendar: Calendar) -> TaperBudget? {
        let today = calendar.startOfDay(for: now)
        guard let windowStart = calendar.date(byAdding: .day, value: -windowDays, to: match), today >= windowStart, today < match else {
            return nil
        }
        let done = memory.loads.filter { $0.start >= windowStart && $0.start < today }.reduce(0) { $0 + $1.load }
        var planned = 0.0
        if let schedule {
            var day = calendar.date(byAdding: .day, value: 1, to: today) ?? match
            while day < match {
                if !matchDays.contains(day) { planned += Double(schedule.sessions(on: day, calendar: calendar).count) * usualLoad }
                day = calendar.date(byAdding: .day, value: 1, to: day) ?? match
            }
        }
        let limit = weekShare * usualWeek
        let projected = done + high + planned
        return TaperBudget(matchDay: match, done: done, planned: planned, usualWeek: usualWeek, limit: limit, projected: projected,
                           trimmed: projected > limit)
    }
}
