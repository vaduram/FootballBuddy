import Foundation

// Monday to Sunday told back with the numbers the app already computes, each the way the screen it
// comes from computes it (Today, Trends, Recovery, the plan screens), and next week from the planners
// (docs/research/WEEKLY_REVIEW.md). No metric or advice of its own, and the pain log is not an input.

public struct WeeklyReviewInput: Sendable {
    public var now: Date
    public var sessions: [SessionSummary]
    /// The activity log: rated extras count in the load, done extras as extras.
    public var extras: [ActivityLogEntry]
    public var calibration: LoadCalibration
    /// Check-ins, sleep and heart rate, for the readiness light and the nights.
    public var readiness: ReadinessInput
    public var fixtures: [Fixture]
    /// The date the player set by hand; pass it only when no fixture is known, as the day advice does.
    public var manualNextMatch: Date?
    /// The team's week as set; a break plan in `plan` pauses it (`TrainingPlanner.pausesTeam`).
    public var schedule: WeeklySchedule
    public var warmUps: [Date]
    /// The running plan with its anchor.
    public var plan: TrainingPlan?
    /// Shapes the in-season plan's extras as on the plan screen (`AppSettings.ambition`).
    public var ambition: LevelAmbition
    /// Guided and Apple Health runs; only their distance enters the week's totals.
    public var runs: [GuidedRunRecord]

    public init(now: Date, sessions: [SessionSummary], extras: [ActivityLogEntry] = [], calibration: LoadCalibration = LoadCalibration(),
                readiness: ReadinessInput? = nil, fixtures: [Fixture] = [], manualNextMatch: Date? = nil,
                schedule: WeeklySchedule = WeeklySchedule(sessions: []), warmUps: [Date] = [], plan: TrainingPlan? = nil,
                ambition: LevelAmbition = .improve, runs: [GuidedRunRecord] = []) {
        self.now = now
        self.sessions = sessions
        self.extras = extras
        self.calibration = calibration
        self.readiness = readiness ?? ReadinessInput(now: now)
        self.fixtures = fixtures
        self.manualNextMatch = manualNextMatch
        self.schedule = schedule
        self.warmUps = warmUps
        self.plan = plan
        self.ambition = ambition
        self.runs = runs
    }
}

public struct WeeklyReview: Sendable {
    public struct Totals: Sendable, Equatable {
        public var matches = 0
        public var trainings = 0
        public var minutes = 0.0
        /// Matches and trainings.
        public var meters = 0.0
        public var runMeters = 0.0
        public var sprints = 0
        /// m/s, the 2-s value records and the season use.
        public var topSpeed: Double?
        /// `nil` when no session of the week has them (older indexes).
        public var accelerations: Int?

        public var sessions: Int { matches + trainings }
    }

    /// Mornings of the week by the colour Today showed (past days judged on the whole day's data).
    public struct ReadinessDays: Sendable, Equatable {
        public var green = 0
        public var orange = 0
        public var red = 0
        public var unknown = 0
    }

    public struct Sleep: Sendable, Equatable {
        /// Nights of 3 hours or more only, as Recovery and the sleep sign count them.
        public var averageHours: Double?
        public var nights: Int
        /// The median of the 28 nights before the week, as the sleep sign uses it.
        public var usualHours: Double?
    }

    public enum Fitness: Sendable, Equatable {
        /// A submax test this week and its trend.
        case test(FitnessTestComparison)
        /// A 30-15 test this week against the previous one.
        case ift(IFTComparison)
        /// Heart rate at the reference speed in steady runs, last 4 weeks against the 4 before.
        case steadyRuns(HeartRateAtSpeed)
    }

    public struct Plan: Sendable {
        /// The reviewed week inside the plan; `nil` when the plan started after it.
        public var week: PlanWeekProgress?
        /// The verdict on the reviewed week, for plans that advance by it.
        public var gate: PlanGate?
        /// The plan as it will stand on Monday; `isFinished` when it ends with the reviewed week.
        public var next: PlanSnapshot
    }

    public struct Day: Sendable, Identifiable {
        public var day: Date
        public var fixtures: [Fixture]
        /// The match date the player set by hand falls on this day.
        public var manualMatch: Bool
        public var teamSessions: [TeamSession]

        public var id: Date { day }
        public var isEmpty: Bool { fixtures.isEmpty && !manualMatch && teamSessions.isEmpty }
    }

    /// A team training of the schedule on a past day of the week with no recorded session that day (decision C8): the
    /// review asks whether the player trained without the watch.
    public struct MissingSession: Sendable, Identifiable, Equatable {
        public var day: Date
        /// The planned start, when the schedule has one.
        public var start: Date?
        public var minutes: Int

        public var id: Date { day }
    }

    /// Monday 00:00 to the next Monday 00:00.
    public var week: DateInterval
    /// Effort × minutes of the week (rated and estimated sessions and logged extras) against the usual 7 days of the
    /// four weeks before, as on Today's load card.
    public var load: LoadTrend
    public var hardDays: Int
    /// Median hard days per week over the six weeks before; `nil` with less than four.
    public var usualHardDays: Double?
    /// Leftover fatigue on the Monday morning after the week, from the sessions up to Sunday.
    public var fatigue: FatigueState
    /// The week's sessions, oldest first.
    public var sessions: [SessionSummary]
    public var totals: Totals
    public var extrasDone: Int
    public var readinessDays: ReadinessDays
    public var sleep: Sleep
    public var fitness: Fitness?
    public var plan: Plan?
    /// Monday to Sunday after the reviewed week.
    public var nextWeek: [Day]
    public var highlights: [WeeklyHighlight]
    /// Planned team trainings of the reviewed week without a recorded session on their day, oldest first.
    public var missingSessions: [MissingSession] = []
    /// Monday to Sunday of the reviewed week.
    public var days: [WeekDayMark] = []

    public static let maximumHighlights = 3
    /// Weeks in a row with a session before the run is a highlight: the first active-weeks badge.
    public static let activeWeeksHighlight = AchievementKind.activeWeeks4.target
    /// Nights with data before "7 hours or more on all of them" is a highlight.
    public static let sleepHighlightNights = 5
    /// How far back the plan gate reads readiness, as the plan screens do.
    static let planReadinessDays = 63

    // MARK: Which week

    /// On Sunday the week ending today; on any other day the last full week.
    public static func reviewedWeek(now: Date, calendar: Calendar = Trends.weekCalendar()) -> DateInterval {
        let current = calendar.dateInterval(of: .weekOfYear, for: now) ?? DateInterval(start: calendar.startOfDay(for: now), duration: 7 * 86_400)
        if calendar.component(.weekday, from: now) == 1 { return current }
        let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: current.start) ?? current.start
        return calendar.dateInterval(of: .weekOfYear, for: previous) ?? DateInterval(start: previous, end: current.start)
    }

    /// Today shows the review's card on Sunday and Monday.
    public static func showsOnToday(_ now: Date, calendar: Calendar = Trends.weekCalendar()) -> Bool {
        [1, 2].contains(calendar.component(.weekday, from: now))
    }

    // MARK: Building

    public static func build(_ input: WeeklyReviewInput, calendar: Calendar = Trends.weekCalendar(),
                             language: AppLanguage = .current) -> WeeklyReview {
        let week = reviewedWeek(now: input.now, calendar: calendar)
        let lastDay = calendar.date(byAdding: .day, value: -1, to: week.end) ?? week.start
        let reference = min(input.now, week.end.addingTimeInterval(-1))
        let past = input.sessions.filter { $0.startDate < week.end }
        let inWeek = past.filter { $0.startDate >= week.start }.sorted { $0.startDate < $1.startDate }
        let calibration = input.calibration

        let loads = (past.map(calibration.load) + WorkoutLoad.sessionLoads(input.extras).filter { $0.start < week.end })
            .sorted { $0.start < $1.start }
        let load = ReadinessCalculator.loadTrend(loads: loads, activity: past.map(\.startDate) + input.extras.filter(\.done).map { $0.day(in: calendar) },
                                                 now: lastDay, calendar: calendar)
        let ledger = HardDays.ledger(loads, matchLoad: calibration.match.load, now: reference, calendar: calendar)
        let fatigue = ResidualFatigue.state(loads, at: ResidualFatigue.morning(of: week.end, calendar: calendar),
                                            parameters: calibration.fatigue, matchLoad: calibration.match.load,
                                            typicalMatch: calibration.match.loadMatches == 0)

        var readinessInput = input.readiness
        readinessInput.now = reference
        let planStart = input.plan.map { max($0.startWeek(calendar), week.end.addingTimeInterval(-Double(planReadinessDays) * 86_400)) }
        let levels = ReadinessCalculator.levels(readinessInput, from: min(week.start, planStart ?? week.start), calendar: calendar)

        var review = WeeklyReview(
            week: week, load: load, hardDays: ledger.lastSevenDays, usualHardDays: ledger.usualPerWeek, fatigue: fatigue,
            sessions: inWeek, totals: totals(inWeek, runs: input.runs.filter { $0.start >= week.start && $0.start < week.end }),
            extrasDone: input.extras.filter { $0.done && $0.day(in: calendar) >= week.start && $0.day(in: calendar) < week.end }.count,
            readinessDays: readinessDays(levels, week: week),
            sleep: sleep(readinessInput, week: week, calendar: calendar),
            fitness: fitness(past, week: week, reference: reference, calendar: calendar),
            plan: nil, nextWeek: nextWeek(input, after: week, calendar: calendar), highlights: []
        )
        if let plan = input.plan {
            let history = PlanHistory(
                loads: loads, readiness: levels.filter { $0.key >= (planStart ?? week.start) },
                matchDays: past.filter { $0.kind == .match }.map(\.startDate) + input.fixtures.map { $0.kickoff(in: calendar) }
                    + [input.manualNextMatch].compactMap { $0 }.map { MatchSchedule.manualDate($0, calendar: calendar) },
                matchLoad: calibration.match.load,
                fitnessNow: plan.anchor?.fitnessAtStart == nil ? nil
                    : HeartRateAtSpeedTrend.compute(summaries: past, now: reference)?.recentMean
            )
            review.plan = planReview(plan, history: history, input: input, week: week, calendar: calendar, language: language)
        }
        review.highlights = highlights(review, input: input, past: past, calendar: calendar)
        review.missingSessions = missingSessions(input, week: week, sessions: inWeek, calendar: calendar)
        review.days = WeekDayMark.week(week, sessions: inWeek, runs: input.runs, extras: input.extras, now: input.now, calendar: calendar)
        return review
    }

    /// Team trainings of the schedule on days before today with no session (of any kind) and no logged extra on them; none
    /// on the days a break plan pauses the team.
    static func missingSessions(_ input: WeeklyReviewInput, week: DateInterval, sessions: [SessionSummary],
                                calendar: Calendar) -> [MissingSession] {
        let today = calendar.startOfDay(for: input.now)
        return (0..<7).flatMap { offset -> [MissingSession] in
            guard let day = calendar.date(byAdding: .day, value: offset, to: week.start), day < today,
                  !TrainingPlanner.pausesTeam(input.plan, today: day, calendar: calendar),
                  !sessions.contains(where: { calendar.isDate($0.startDate, inSameDayAs: day) }),
                  !input.extras.contains(where: { $0.done && calendar.isDate($0.day(in: calendar), inSameDayAs: day) }),
                  !input.fixtures.contains(where: { calendar.isDate($0.kickoff(in: calendar), inSameDayAs: day) }) else { return [] }
            return input.schedule.sessions(on: day, calendar: calendar).prefix(1).map {
                MissingSession(day: day, start: input.schedule.start(of: $0, on: day, calendar: calendar), minutes: $0.durationMinutes)
            }
        }
    }

    static func totals(_ sessions: [SessionSummary], runs: [GuidedRunRecord] = []) -> Totals {
        var totals = Totals()
        totals.runMeters = runs.reduce(0) { $0 + ($1.meters ?? 0) }
        for session in sessions {
            if session.kind == .match { totals.matches += 1 } else { totals.trainings += 1 }
            totals.minutes += session.activeSeconds / 60
            totals.meters += session.meters
            totals.sprints += session.sprints
            if session.robustTopSpeed > 0 { totals.topSpeed = max(totals.topSpeed ?? 0, session.robustTopSpeed) }
            if let accelerations = session.accelerations { totals.accelerations = (totals.accelerations ?? 0) + accelerations }
        }
        return totals
    }

    static func readinessDays(_ levels: [Date: ReadinessLevel], week: DateInterval) -> ReadinessDays {
        var days = ReadinessDays()
        for (day, level) in levels where day >= week.start && day < week.end {
            switch level {
            case .green: days.green += 1
            case .orange: days.orange += 1
            case .red: days.red += 1
            case .unknown: days.unknown += 1
            }
        }
        return days
    }

    static func sleep(_ input: ReadinessInput, week: DateInterval, calendar: Calendar) -> Sleep {
        let nights = input.sleep.filter { $0.countsAsNight && Days.noon($0.day) >= week.start && Days.noon($0.day) < week.end && calendar.storedDay($0.day) <= input.now }
        let average = nights.isEmpty ? nil : nights.reduce(0) { $0 + $1.hours } / Double(nights.count)
        let usual = ReadinessCalculator.sleepMedian(day: week.start, nights: input.sleep, context: input.context(calendar: calendar),
                                                    calendar: calendar)
        return Sleep(averageHours: average, nights: nights.count, usualHours: usual)
    }

    /// A test done this week first, then the steady-run marker the Trends card shows.
    static func fitness(_ past: [SessionSummary], week: DateInterval, reference: Date, calendar: Calendar) -> Fitness? {
        let tests = past.compactMap { s in s.fitnessTest.map { DatedFitnessTest(date: s.startDate, outcome: $0) } }
        if let latest = FitnessTestTrend.scored(tests).last, latest.date >= week.start,
           let comparison = FitnessTestTrend.trend(tests, calendar: calendar) {
            return .test(comparison)
        }
        if tests.contains(where: { $0.outcome.kind == .ift3015 && $0.date >= week.start }),
           let comparison = IFTTrend.latest(tests, calendar: calendar) {
            return .ift(comparison)
        }
        if let steady = HeartRateAtSpeedTrend.compute(summaries: past, now: reference), steady.direction != nil {
            return .steadyRuns(steady)
        }
        return nil
    }

    /// The plan as the plan screens will show it on Monday: its gate judges the reviewed week.
    static func planReview(_ plan: TrainingPlan, history: PlanHistory, input: WeeklyReviewInput, week: DateInterval,
                           calendar: Calendar, language: AppLanguage) -> Plan? {
        guard let weekAfter = calendar.date(byAdding: .day, value: 7, to: week.end), plan.startWeek(calendar) < weekAfter else { return nil }
        let next = TrainingPlanner.snapshot(plan, today: week.end, teamPerWeek: input.schedule.perWeek, readiness: .unknown,
                                            loadWellAbove: false, log: input.extras, calendar: calendar, language: language,
                                            history: history, ambition: input.ambition)
        let reviewed = plan.startWeek(calendar) < week.end ? next.weeks.first { $0.start == week.start } : nil
        return Plan(week: reviewed, gate: reviewed == nil ? nil : next.gate, next: next)
    }

    /// No team sessions on the days a break plan pauses the team (`TrainingPlanner.pausesTeam`), as in the week plan.
    static func nextWeek(_ input: WeeklyReviewInput, after week: DateInterval, calendar: Calendar) -> [Day] {
        (0..<7).compactMap { offset -> Day? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: week.end) else { return nil }
            let fixtures = input.fixtures.filter { calendar.isDate($0.kickoff(in: calendar), inSameDayAs: day) }.sorted { $0.kickoff < $1.kickoff }
            let manual = fixtures.isEmpty && (input.manualNextMatch.map { calendar.isDate(MatchSchedule.manualDate($0, calendar: calendar), inSameDayAs: day) } ?? false)
            let team = TrainingPlanner.pausesTeam(input.plan, today: day, calendar: calendar)
                ? [] : input.schedule.sessions(on: day, calendar: calendar)
            return Day(day: day, fixtures: fixtures, manualMatch: manual, teamSessions: team)
        }
    }

    // MARK: Highlights

    /// Fixed order: clear personal bests (the achievements' margins), the plan moving on, then regularity.
    /// Nothing rewards more load.
    static func highlights(_ review: WeeklyReview, input: WeeklyReviewInput, past: [SessionSummary],
                           calendar: Calendar) -> [WeeklyHighlight] {
        let week = review.week
        let sorted = past.sorted { $0.startDate < $1.startDate }
        var list: [WeeklyHighlight] = []
        let speed = Achievements.personalBest(sorted, margin: Achievements.topSpeedMargin) { $0.robustTopSpeed }
        if let record = speed.record, record >= week.start, let best = speed.best { list.append(.topSpeed(best)) }
        let sprint = Achievements.personalBest(sorted, margin: Achievements.sprintMargin) { $0.longestSprintMeters }
        if let record = sprint.record, record >= week.start, let best = sprint.best { list.append(.longestSprint(best)) }
        if review.plan?.gate?.advances == true { list.append(.planMovesOn) }

        let activeWeeks = Set(past.map { Days.week(Days.day($0.startDate, calendar)) })
        var key = Days.week(Days.day(week.start, calendar))
        var run = 0
        while activeWeeks.contains(key) {
            run += 1
            key -= 1
        }
        if run >= activeWeeksHighlight { list.append(.activeWeeks(run)) }

        let checkIns = Set(input.readiness.wellness.filter { Days.noon($0.day) >= week.start && Days.noon($0.day) < week.end }
            .map { Days.stampDay($0.day, calendar) })
        if checkIns.count == 7 { list.append(.checkInEveryDay) }

        let warmUps = FIFA11Plus.completionsThisWeek(input.warmUps, now: week.start, calendar: calendar)
        if warmUps >= FIFA11Plus.sessionsPerWeek { list.append(.warmUps(warmUps)) }

        let nights = input.readiness.sleep.filter { $0.countsAsNight && Days.noon($0.day) >= week.start && Days.noon($0.day) < week.end }
        if nights.count >= sleepHighlightNights, nights.allSatisfy({ $0.hours >= Achievements.sleepHours }) {
            list.append(.sleep(nights.count))
        }
        return Array(list.prefix(maximumHighlights))
    }

    // MARK: Today card

    /// "3 sessions · load 1640 · usually 1580" for the card on Today and the link on Trends.
    public static func teaser(sessions: [SessionSummary], extras: [ActivityLogEntry], calibration: LoadCalibration, now: Date,
                              calendar: Calendar = Trends.weekCalendar(), language: AppLanguage = .current) -> String {
        let week = reviewedWeek(now: now, calendar: calendar)
        let lastDay = calendar.date(byAdding: .day, value: -1, to: week.end) ?? week.start
        let past = sessions.filter { $0.startDate < week.end }
        let count = past.filter { $0.startDate >= week.start }.count
        let load = ReadinessCalculator.loadTrend(past, calibration: calibration, extras: extras, now: lastDay, calendar: calendar)
        let w = L10n.weekReview(language)
        var parts = [L10n.strings(language).sessionsCount(count), w.loadValue(Int(load.lastSevenDays.rounded()))]
        if let usual = load.usual { parts.append(w.usual(Int(usual.rounded()))) }
        return parts.joined(separator: " · ")
    }
}

public enum WeeklyHighlight: Sendable, Equatable {
    /// m/s
    case topSpeed(Double)
    /// Metres.
    case longestSprint(Double)
    case planMovesOn
    case activeWeeks(Int)
    case checkInEveryDay
    case warmUps(Int)
    /// Nights with data, all at 7 hours or more.
    case sleep(Int)

    public func text(in language: AppLanguage = .current) -> String {
        let w = L10n.weekReview(language)
        switch self {
        case .topSpeed(let speed): return w.highlightTopSpeed(Format.speedKmh(speed, language: language))
        case .longestSprint(let meters): return w.highlightLongestSprint(Format.number(meters, digits: 0, language: language) + " m")
        case .planMovesOn: return w.highlightPlan
        case .activeWeeks(let weeks): return w.highlightActiveWeeks(weeks)
        case .checkInEveryDay: return w.highlightCheckIns
        case .warmUps(let count): return w.highlightWarmUps(count)
        case .sleep(let nights): return w.highlightSleep(nights)
        }
    }
}

extension WeeklyReview {
    /// The plan's gate on the reviewed week in the review's words.
    public func gateText(in language: AppLanguage = .current) -> String? {
        guard let gate = plan?.gate else { return nil }
        let w = L10n.weekReview(language)
        switch gate.reason {
        case .completed: return w.gateMovesOn(Int((min(gate.completedShare, 1) * 100).rounded()))
        case .tooLittle: return w.gateTooLittle(Int((gate.completedShare * 100).rounded()))
        case .redDays: return w.gateRedDays(gate.redDays)
        case .effort: return w.gateEffort(Int((gate.effort ?? 0).rounded()), Int((gate.usualEffort ?? 0).rounded()))
        }
    }

    /// The fitness line in the wording of the Fitness test screen and the Trends card.
    public func fitnessText(in language: AppLanguage = .current) -> String? {
        let s = L10n.fitness(language)
        switch fitness {
        case .test(let comparison): return s.trend(comparison, language: language)
        case .ift(let comparison): return s.vift(FitnessStrings.kmh(comparison.latestKmh, language: language)) + " · "
            + s.viftChange(comparison, language: language) + " " + s.viftVerdict(comparison)
        case .steadyRuns(let trend): return s.steadyTrendText(trend, language: language)
        case nil: return nil
        }
    }

    /// "7 h 5 min a night on average (6 nights)" and "usually 7 h 20 min".
    public func sleepLines(in language: AppLanguage = .current) -> [String] {
        let w = L10n.weekReview(language)
        guard let average = sleep.averageHours else { return [w.sleepNone] }
        var lines = [w.sleepAverage(ReadinessCalculator.hoursText(average, language: language), sleep.nights)]
        if let usual = sleep.usualHours { lines.append(w.sleepUsual(ReadinessCalculator.hoursText(usual, language: language))) }
        return lines
    }

    /// "3 hard days this week · usually 2".
    public func hardDaysLine(in language: AppLanguage = .current) -> String {
        let line = L10n.weekReview(language).hardDays(hardDays)
        guard let usual = usualHardDays else { return line }
        let text = usual == usual.rounded() ? "\(Int(usual))" : LoadText.decimal(usual, language: language)
        return line + " · " + L10n.load(language).hardDaysUsual(text)
    }

    /// Today's leftover-fatigue line, read on the Monday morning after the week.
    public func fatigueLine(in language: AppLanguage = .current) -> String {
        let l = L10n.load(language)
        return fatigue.level == .none && fatigue.index < 0.5 ? l.freshnessLow : l.freshnessLine(fatigue.percent)
    }
}

// MARK: Reminder

/// When the Sunday reminder goes off: the player's own time, or after the day's last fixture or team session.
public enum WeeklyReviewReminder {
    /// App default: Sunday evening, after most amateur Sunday matches are over.
    public static let defaultMinutes = 19 * 60
    /// A later session moves the reminder to this long after its end, on the quarter hour …
    public static let afterSessionMinutes = 60
    /// … but not later than this.
    public static let latestMinutes = 22 * 60
    /// Kickoff to the end of a match, half-time included.
    static let matchMinutes = 120
    /// One-off reminders reach this many Sundays ahead; opening the app tops them up.
    public static let sundaysAhead = 4

    /// Minutes after midnight on `sunday`. A team session the break `plan` pauses that Sunday (`TrainingPlanner.pausesTeam`)
    /// does not hold it back.
    public static func minutes(on sunday: Date, chosen: Int?, schedule: WeeklySchedule, fixtures: [Fixture], plan: TrainingPlan? = nil,
                               calendar: Calendar = Trends.weekCalendar()) -> Int {
        if let chosen { return chosen }
        let day = calendar.startOfDay(for: sunday)
        let team = TrainingPlanner.pausesTeam(plan, today: day, calendar: calendar) ? [] : schedule.sessions(on: day, calendar: calendar)
        var ends = team.compactMap { session in
            session.startMinutes.map { $0 + session.durationMinutes }
        }
        for fixture in fixtures where fixture.hasKickoffTime && calendar.isDate(fixture.kickoff, inSameDayAs: day) {
            let c = calendar.dateComponents([.hour, .minute], from: fixture.kickoff)
            ends.append((c.hour ?? 0) * 60 + (c.minute ?? 0) + matchMinutes)
        }
        guard let last = ends.max() else { return defaultMinutes }
        let after = (last + afterSessionMinutes + 14) / 15 * 15
        return min(latestMinutes, max(defaultMinutes, after))
    }

    /// The coming Sunday reminders still ahead of `now`.
    public static func dates(now: Date, chosen: Int?, schedule: WeeklySchedule, fixtures: [Fixture], plan: TrainingPlan? = nil,
                             calendar: Calendar = Trends.weekCalendar()) -> [Date] {
        let today = calendar.startOfDay(for: now)
        let toSunday = (8 - calendar.component(.weekday, from: today)) % 7
        return (0...sundaysAhead).compactMap { week -> Date? in
            guard let sunday = calendar.date(byAdding: .day, value: toSunday + 7 * week, to: today) else { return nil }
            let minutes = Self.minutes(on: sunday, chosen: chosen, schedule: schedule, fixtures: fixtures, plan: plan,
                                       calendar: calendar)
            return calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: sunday)
        }
        .filter { $0 > now }
        .prefix(sundaysAhead)
        .map { $0 }
    }
}
