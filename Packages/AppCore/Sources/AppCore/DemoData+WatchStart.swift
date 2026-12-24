import Foundation

extension DemoData {
    /// The watch's start screen and "All workouts" in the demo: team training and a core circuit today, a match the day
    /// after tomorrow; `rest`: nothing planned.
    public static func watchCatalogue(now: Date, rest: Bool, calendar: Calendar = .current) -> WatchCatalogue {
        let start = calendar.startOfDay(for: now)
        let days = (0..<WatchCatalogue.dayCount).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        let planner = WorkoutPlanner(today: now, calendar: calendar, matchDays: Set(days.dropFirst(2).prefix(1)),
                                     schedule: WeeklySchedule(sessions: []), readiness: .green)
        let week = days.enumerated().map { offset, day in
            var planned = PlannedDay(day: day, isMatchDay: offset == 2, matchLabel: nil, matchDayCode: nil, teamSessions: [],
                                     suggestions: [], logged: [], note: nil)
            if offset == 0 && !rest {
                planned.teamSessions = [TeamSession(weekday: calendar.component(.weekday, from: day), startMinutes: 18 * 60,
                                                    durationMinutes: 90)]
                planned.suggestions = [ActivitySuggestion(day: day, kind: WorkoutID.coreCircuit.workout.logKind, minutes: 20,
                                                          reason: "", timing: nil, workout: .coreCircuit)]
            }
            return planned
        }
        let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)
        return WatchCatalogue.build(planner: planner, anchors: anchors, week: week, done: [])
    }
}
