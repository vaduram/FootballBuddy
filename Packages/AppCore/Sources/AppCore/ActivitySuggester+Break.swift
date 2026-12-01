import Foundation

extension ActivitySuggester {
    /// The off-season plan's week: its sessions on the days the player chose, nothing moved to make up a missed one
    /// (LEVEL_AND_OFFSEASON.md §3.2). The day's gates still hold: ill or red today leaves mobility at most, hard work
    /// waits while the load is well above usual, on an orange morning or after a short night, and the week's eased
    /// counts cap each slot. Days that fall into the plan's next week follow that week (a week away stays empty); once
    /// the break is over they show the team's trainings again. The weaker-foot add-on has no library card and stays on
    /// the plan screen.
    static func breakWeek(_ c: ActivityPlanContext, plan: PlanWeekTarget, layout: [BreakDay], calendar: Calendar, days: Int,
                          language: AppLanguage) -> [PlannedDay] {
        let s = L10n.schedule(language)
        let b = BreakStrings.strings(language)
        let today = calendar.startOfDay(for: c.today)
        let dates = (0..<days).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        let matches = matchDays(c, calendar: calendar)
        let weekCalendar = Trends.weekCalendar(timeZone: calendar.timeZone)
        func weekKey(_ day: Date) -> Date { weekCalendar.dateInterval(of: .weekOfYear, for: day)?.start ?? day }
        let layoutWeek = plan.layoutWeek.map(weekKey)
        let next = plan.nextLayout.map { week -> PlanWeekTarget in
            var counts: [ActivitySlot: Int] = [:]
            for session in week.days.flatMap(\.sessions) {
                if let id = session.workout { counts[id.workout.logKind.slot, default: 0] += 1 }
            }
            return PlanWeekTarget(strength: counts[.strength] ?? 0, conditioning: counts[.conditioning] ?? 0,
                                  upperCore: counts[.upperCore] ?? 0, mobility: counts[.mobility] ?? 0, intervals: true,
                                  minutesScale: week.minutesScale, teamPaused: true)
        }
        var used: [Date: [ActivitySlot: Int]] = [:]
        for entry in c.log where entry.done && entry.countsTowardWeeklyLimits {
            used[weekKey(entry.day), default: [:]][entry.kind.slot, default: 0] += 1
        }
        let todayRed = c.readiness == .red
        let todayEasyOnly = c.readiness == .orange || (c.lastNightHours.map(ReadinessCalculator.isShortNight) ?? false)
        let restToday = c.restDay == .recovery

        return dates.enumerated().map { i, day in
            let logged = c.log.filter { calendar.isDate($0.day, inSameDayAs: day) }
            let fixture = c.fixtures.first { calendar.isDate($0.kickoff, inSameDayAs: day) }
            if matches.contains(day) {
                return PlannedDay(day: day, isMatchDay: true, matchLabel: fixture?.label, matchDayCode: "MD", teamSessions: [],
                                  suggestions: [], logged: logged, note: s.noteMatchDay)
            }
            var week = plan
            var weekLayout = layout
            if let layoutWeek, let nextWeek = plan.nextLayout, let next, weekKey(day) > layoutWeek {
                if nextWeek.breakOver {
                    return PlannedDay(day: day, isMatchDay: false, matchLabel: nil, matchDayCode: nil,
                                      teamSessions: c.schedule.sessions(on: day, calendar: calendar), suggestions: [], logged: logged,
                                      note: nil)
                }
                week = next
                weekLayout = nextWeek.days
            }
            let weekday = calendar.component(.weekday, from: day)
            let planned = weekLayout.first { $0.weekday == weekday }?.sessions ?? []
            var suggestions: [ActivitySuggestion] = []
            var held = false
            for session in planned {
                guard let id = session.workout else { continue }
                let workout = id.workout
                let kind = workout.logKind
                guard !logged.contains(where: { $0.kind == kind }) else { continue }
                let hard = workout.workoutClass == .hardMetabolic || workout.workoutClass == .hardNeuromuscular
                let blocked = (i == 0 && c.ill)
                    || (i == 0 && (todayRed || restToday) && kind != .mobility)
                    || (hard && (c.loadWellAbove || (i == 0 && todayEasyOnly) || (i <= 1 && c.restDay != nil)))
                    || (kind == .intervals && !week.intervals)
                    || (used[weekKey(day)]?[kind.slot, default: 0] ?? 0) >= week.count(kind.slot)
                if blocked {
                    held = true
                    continue
                }
                used[weekKey(day), default: [:]][kind.slot, default: 0] += 1
                suggestions.append(ActivitySuggestion(day: day, kind: kind, minutes: week.scaled(session.minutes), reason: b.reason(session.slot),
                                                      timing: nil, workout: id))
            }
            var note: String?
            if i == 0 && c.ill {
                note = L10n.readiness(language).reasonIll
            } else if suggestions.isEmpty {
                if planned.isEmpty {
                    note = b.noteFreeDay
                } else if held && i == 0 && todayRed {
                    note = s.reasonTodayRed
                } else if held && i == 0 && c.restDay != nil {
                    note = restToday ? L10n.load(language).extrasRestDay : L10n.load(language).extrasNoHard
                } else if held && i == 0 && todayEasyOnly {
                    note = c.readiness == .orange ? s.reasonTodayOrange : s.reasonShortNight
                } else if held && c.loadWellAbove {
                    note = s.reasonLoadHigh
                } else if held {
                    note = b.noteWeekDone
                }
            }
            return PlannedDay(day: day, isMatchDay: false, matchLabel: nil, matchDayCode: nil, teamSessions: [],
                              suggestions: suggestions, logged: logged, note: note)
        }
    }
}
