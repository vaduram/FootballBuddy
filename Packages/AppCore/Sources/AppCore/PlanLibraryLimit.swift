import Foundation

/// What the running plan's week leaves out of the extras library (G16, decided 4 Dec 2026; WORKOUTS.md §7 (9), PLANNING.md
/// R8, R10, R11): the library blocks it with "Your plan this week …", or, keeping up, only says so on the page.
public enum PlanLibraryLimit: String, Sendable, Hashable, CaseIterable {
    /// A comeback week without intervals (ease-in, rebuild): no interval or sprint session.
    case comeback
    /// A rest week of a season break: no hard session.
    case restWeek
    /// "Keep up with my competition" and no intervals in this week's plan: interval and sprint sessions stay open with a
    /// sentence on their page (the ambition is the player's wish, not safety).
    case keepUp

    /// Interval and sprint sessions (the week plan logs them as intervals) for `comeback` and `keepUp`; every hard session,
    /// in its current phase or as the MD-2 speed primer (`hard`), for `restWeek`.
    func applies(to workout: Workout, hard: Bool) -> Bool {
        switch self {
        case .restWeek: hard
        case .comeback, .keepUp: [.hardMetabolic, .sprints].contains(workout.category)
        }
    }

    /// "Keep up" and this week's plan has no intervals. The ambition shapes only the in-season week, so a running pre-season,
    /// comeback or break plan decides alone (`false`); a running in-season plan gives its week's target (the R9 low-exposure
    /// week adds intervals); without a running plan the ambition's own week counts (no intervals when the team trains twice
    /// or more).
    public static func keepUpWithoutIntervals(_ snapshot: PlanSnapshot?, ambition: LevelAmbition, teamPerWeek: Int) -> Bool {
        guard ambition == .keepUp else { return false }
        guard let snapshot, snapshot.isRunning else {
            return !PlanWeekTarget.unplanned(teamPerWeek: teamPerWeek, ambition: .keepUp).intervals
        }
        return snapshot.plan.kind == .inSeason && !snapshot.target.intervals
    }
}

/// One plan week that limits the library, `start..<end`.
public struct PlanLibraryWeek: Sendable, Hashable {
    public var start: Date
    public var end: Date
    public var limit: PlanLibraryLimit

    public init(start: Date, end: Date, limit: PlanLibraryLimit) {
        self.start = start
        self.end = end
        self.limit = limit
    }

    /// Half open: the next week's Monday belongs to the next week.
    public func contains(_ day: Date) -> Bool { day >= start && day < end }
}

extension PlanSnapshot {
    /// The weeks of a pre-season plan that is not finished, for the library's preparation-only workout (R11).
    public func preparationWeeks(calendar: Calendar) -> [DateInterval] {
        guard plan.kind == .preseason, !isFinished else { return [] }
        return weeks.compactMap { week in
            calendar.date(byAdding: .day, value: 7, to: week.start).map { DateInterval(start: week.start, end: $0) }
        }
    }

    /// G16: the plan's weeks in which the library blocks what the week plan does not have: a comeback's ease-in and rebuild
    /// weeks (no intervals) and a season break's rest weeks (nothing hard). Past and coming weeks are included, so "the
    /// nearest day it fits" crosses into the next week correctly; a finished plan has none.
    public func libraryWeeks(calendar: Calendar) -> [PlanLibraryWeek] {
        guard !isFinished else { return [] }
        return weeks.compactMap { week in
            let limit: PlanLibraryLimit
            switch (plan.kind, week.focus) {
            case (.comeback, .easeIn), (.comeback, .rebuild): limit = .comeback
            case (.seasonBreak, .recharge): limit = .restWeek
            default: return nil
            }
            guard let end = calendar.date(byAdding: .day, value: 7, to: week.start) else { return nil }
            return PlanLibraryWeek(start: week.start, end: end, limit: limit)
        }
    }
}
