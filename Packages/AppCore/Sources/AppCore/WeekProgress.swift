import Foundation

/// The sessions of one kind the week asks for and how many of them are done.
public struct WeekGoal: Sendable, Equatable, Identifiable, Codable {
    public var slot: ActivitySlot
    public var done: Int
    public var planned: Int
    public var id: ActivitySlot { slot }

    public init(slot: ActivitySlot, done: Int, planned: Int) {
        self.slot = slot
        self.done = done
        self.planned = planned
    }
}

/// This calendar week, Monday to Sunday: what was and will be on each day, and the planned extras that fill up.
public struct WeekProgress: Sendable, Equatable, Codable {
    public var days: [WeekDayMark]
    public var goals: [WeekGoal]

    public init(days: [WeekDayMark], goals: [WeekGoal]) {
        self.days = days
        self.goals = goals
    }

    /// The circles added up, for the places that say "1 of 3".
    public var total: (done: Int, planned: Int) {
        goals.reduce((0, 0)) { ($0.0 + $1.done, $0.1 + $1.planned) }
    }

    /// `plan` is the week plan from today on; `target` the running training plan's week, without one the week asks
    /// for what is done and what the week plan still suggests until Sunday.
    public init(plan: [PlannedDay], target: PlanWeekTarget?, sessions: [SessionSummary], runs: [GuidedRunRecord],
                log: [ActivityLogEntry], now: Date, calendar: Calendar = Trends.weekCalendar()) {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else {
            self.init(days: [], goals: [])
            return
        }
        let today = calendar.startOfDay(for: now)
        let days = WeekDayMark.week(week, sessions: sessions.filter { week.start <= $0.startDate && $0.startDate < week.end },
                                    runs: runs, extras: log, now: now, calendar: calendar).map { mark in
            guard !mark.kind.isActive, mark.day >= today else { return mark }
            guard let planned = plan.first(where: { calendar.isDate($0.day, inSameDayAs: mark.day) }) else {
                return WeekDayMark(day: mark.day, kind: .ahead)
            }
            var next = WeekDayMark.planned(planned)
            next.day = mark.day
            return next
        }
        // The same entries the week plan's own limits count (`ActivitySuggester`).
        let done = log.filter { entry in
            let day = entry.day(in: calendar)
            return entry.done && entry.countsTowardWeeklyLimits && !entry.isAbortedAttempt && day >= week.start && day < week.end
        }
        let remaining = plan.filter { $0.day >= today && $0.day < week.end }.flatMap(\.suggestions)
        let goals = ActivitySlot.allCases.compactMap { slot -> WeekGoal? in
            let count = done.filter { $0.kind.slot == slot }.count
            let asked = target?.count(slot) ?? count + remaining.filter { $0.kind.slot == slot }.count
            let planned = max(asked, count)
            return planned > 0 ? WeekGoal(slot: slot, done: count, planned: planned) : nil
        }
        self.init(days: days, goals: goals)
    }
}

extension PhoneDay {
    /// What a running plan asks of this week, eased before an important match; `nil` without one.
    public func weekGoal(plan: PlanSnapshot?, adjustment: TrainingAdjustment) -> PlanWeekTarget? {
        plan?.isRunning == true ? weekPlanTarget(plan: plan, adjustment: adjustment) : nil
    }

    /// The one count of this week's sessions; `week` is the week plan from today on.
    public func weekProgress(week: [PlannedDay], plan: PlanSnapshot?, adjustment: TrainingAdjustment,
                             runs: [GuidedRunRecord]) -> WeekProgress {
        WeekProgress(plan: week, target: weekGoal(plan: plan, adjustment: adjustment), sessions: summaries, runs: runs,
                     log: activityLog, now: now, calendar: Trends.weekCalendar(timeZone: calendar.timeZone))
    }
}
