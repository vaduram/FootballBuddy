import Foundation

extension ActivitySuggester {
    /// The off-season plan's week: its sessions on the days the player chose, nothing moved to make up a missed one
    /// (LEVEL_AND_OFFSEASON.md §3.2). The day's gates still hold: ill or red today leaves mobility at most, hard work
    /// waits while the load is well above usual, on an orange morning or after a short night, the week's eased
    /// counts cap each slot, a match on the calendar keeps its days around it (`nearMatch`), and a session that loads an area the pain log keeps extras off waits (S5, `PainAreaFilter`). Days that fall into the plan's next week follow that week (a week away stays empty); once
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
        for entry in c.log where entry.done && entry.countsTowardWeeklyLimits && !entry.isAbortedAttempt {
            used[weekKey(entry.day(in: calendar)), default: [:]][entry.kind.slot, default: 0] += 1
        }
        let todayRed = c.readiness == .red
        let todayEasyOnly = c.readiness == .orange || (c.lastNightHours.map(ReadinessCalculator.isShortNight) ?? false)
        let restToday = c.restDay == .recovery

        return dates.enumerated().map { i, day in
            let logged = c.log.filter { calendar.isDate($0.day(in: calendar), inSameDayAs: day) }
            let fixture = c.fixtures.first { calendar.isDate($0.kickoff(in: calendar), inSameDayAs: day) }
            if matches.contains(day) {
                return PlannedDay(day: day, isMatchDay: true, matchLabel: fixture?.label, matchDayCode: "MD", teamSessions: [],
                                  suggestions: [], logged: logged, note: s.noteMatchDay)
            }
            let to = matches.filter { $0 > day }.min().flatMap { gap(from: day, to: $0, calendar) }
            let since = matches.filter { $0 < day }.max().flatMap { gap(from: $0, to: day, calendar) }
            var week = plan
            var weekLayout = layout
            if let layoutWeek, let nextWeek = plan.nextLayout, let next, weekKey(day) > layoutWeek {
                if nextWeek.breakOver {
                    return PlannedDay(day: day, isMatchDay: false, matchLabel: nil, matchDayCode: code(to: to, since: since),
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
            var heldForMatch = false
            var heldForRecoveryWeek = false
            var heldForPain: BodyRegion?
            for session in planned {
                guard let id = session.workout, session.isOpenPlan else { continue }
                let workout = id.workout
                let kind = workout.logKind
                guard !logged.contains(where: { $0.kind == kind && !$0.isAbortedAttempt }) else { continue }
                let hard = workout.workoutClass == .hardMetabolic || workout.workoutClass == .hardNeuromuscular
                guard let minutes = nearMatch(kind, hard: hard, minutes: week.scaled(session.minutes), to: to, since: since) else {
                    heldForMatch = true
                    continue
                }
                let heldByRecoveryWeek = c.recoveryWeek(on: day, calendar: calendar)
                    && (kind == .intervals || (hard && (kind.slot != .strength || (used[weekKey(day)]?[.strength, default: 0] ?? 0) >= 1)))
                let blocked = (i == 0 && c.ill)
                    || (i == 0 && (todayRed || restToday) && kind != .mobility)
                    || (hard && (c.loadWellAbove || (i == 0 && todayEasyOnly) || (i <= 1 && c.restDay != nil)))
                    || (kind == .intervals && !week.intervals)
                    || heldByRecoveryWeek
                    || (used[weekKey(day)]?[kind.slot, default: 0] ?? 0) >= week.count(kind.slot)
                if blocked {
                    held = true
                    heldForRecoveryWeek = heldForRecoveryWeek || heldByRecoveryWeek
                    continue
                }
                // S5: a session that loads an area the pain log keeps extras off on this day waits.
                if let region = c.painFilter.blocked(workout.regions, dayOffset: i) {
                    heldForPain = heldForPain ?? region
                    continue
                }
                used[weekKey(day), default: [:]][kind.slot, default: 0] += 1
                suggestions.append(ActivitySuggestion(day: day, kind: kind, minutes: minutes, reason: b.reason(session.slot),
                                                      timing: nil, workout: id))
            }
            var note: String?
            if i == 0 && c.ill {
                note = L10n.readiness(language).reasonIll
            } else if suggestions.isEmpty {
                if planned.isEmpty {
                    note = b.noteFreeDay
                } else if heldForMatch {
                    note = matchNote(to: to, since: since, language: language)
                } else if held && i == 0 && todayRed {
                    note = s.reasonTodayRed
                } else if held && i == 0 && c.painRecovery {
                    note = L10n.workouts(language).painStopMessage
                } else if let region = heldForPain {
                    note = L10n.workouts(language).blockSore(region.title(in: language))
                } else if held && i == 0 && c.restDay != nil {
                    note = restToday ? L10n.load(language).extrasRestDay : L10n.load(language).extrasNoHard
                } else if held && i == 0 && todayEasyOnly {
                    note = c.readiness == .orange ? s.reasonTodayOrange : s.reasonShortNight
                } else if held && c.loadWellAbove {
                    note = s.reasonLoadHigh
                } else if heldForRecoveryWeek {
                    note = b.noteRecoveryWeek
                } else if held {
                    note = b.noteWeekDone
                }
            }
            return PlannedDay(day: day, isMatchDay: false, matchLabel: nil, matchDayCode: code(to: to, since: since), teamSessions: [],
                              suggestions: suggestions, logged: logged, note: note)
        }
    }

    /// The rules around a match hold in a break too, for a friendly or an indoor tournament on the calendar (WEEK_PLANNING.md
    /// §4 and §6; LEVEL_AND_OFFSEASON.md §3.2 drops them only because a break has no matches): the day before it at most
    /// 15 minutes of mobility, the day after it easy recovery only, two days after it no session (the day advice calls it a light session, L12), strength and hard work at
    /// least three days from both matches, other extras at least two days before the next. The minutes the session keeps,
    /// or `nil` when it waits.
    static func nearMatch(_ kind: ActivityKind, hard: Bool, minutes: Int, to: Int?, since: Int?) -> Int? {
        let to = to ?? 99, since = since ?? 99
        if to == 1 { return kind == .mobility ? min(minutes, WorkoutRules.matchMinus1MobilityMinutes) : nil }
        if since == 2 { return nil }
        if since == 1 {
            guard !hard, [.mobility, .swimming, .cycling].contains(kind) else { return nil }
            return kind == .mobility ? minutes : min(minutes, WorkoutRules.dayAfterMatchSpinMinutes)
        }
        if hard || kind == .gymStrength || kind == .intervals { return to >= 3 && since >= 3 ? minutes : nil }
        return kind == .mobility || to >= 2 ? minutes : nil
    }

    /// Why a break session waits for a match, in the library's words.
    static func matchNote(to: Int?, since: Int?, language: AppLanguage) -> String {
        let w = L10n.workouts(language)
        if to == 1 { return w.blockMatchTomorrow }
        if since == 1 { return w.blockDayAfterMatch }
        if since == 2 { return L10n.schedule(language).noteLightAfterMatch }
        return (to ?? 99) < 3 ? w.blockBeforeMatch(3) : w.blockAfterMatch(3)
    }
}
