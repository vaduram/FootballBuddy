import Foundation

// A missed day in the off-season plan (22 Dec 2026, Martin's request: "when a day is missed the plan changes at once and the
// player is told to train today"). Supersedes "nothing moved to make up a missed one" of LEVEL_AND_OFFSEASON.md §3.2. Every
// number and rule here is a design choice (D); no study tested them. See docs/research/LEVEL_AND_OFFSEASON.md "Missed days".

public enum BreakMissed {
    /// D: a day holds at most this many sessions, as the plan's own days do (§3.2 table).
    static let sessionsPerDay = 2
    /// D: the evening reminder on a planned day, and the morning one after a missed day (local time).
    public static let eveningHour = 18
    public static let morningHour = 8

    /// D: which session goes first when there is no room. The break's main goal, then the other hard work, then easy
    /// endurance, upper body and core, mobility, and the weaker-foot ball work last (the plan's own order of importance:
    /// `BreakPlanner.layout` lists the main goal's session first). Higher stays.
    static func rank(_ slot: BreakSlot, focus: BreakFocus?) -> Int {
        let main: BreakSlot
        switch focus {
        case .strength?: main = .strength
        case .speed?: main = .speed
        case .endurance?, nil: main = .intense
        }
        if slot == main { return 5 }
        switch slot {
        case .intense, .strength, .speed: return 4
        case .easy: return 3
        case .upperCore: return 2
        case .mobility: return 1
        case .ball: return 0
        }
    }

    /// The week's sessions that have a library card, with what the log says about them.
    struct Reading {
        var dates: [Date]
        var todayIndex: Int?
        /// Per day index: the sessions' positions that are not done (the day's own, or made up on a later day).
        var open: [[Int]]
        var missed: [(day: Int, session: Int)]
    }

    /// `day`'s day-index in `dates`, `nil` outside the week.
    private static func index(of day: Date, in dates: [Date], _ calendar: Calendar) -> Int? {
        let start = calendar.startOfDay(for: day)
        return dates.firstIndex(of: start)
    }

    /// An entry that did the session: done (a partly done guided workout counts as in the plan's week counts, a broken-off unrated one does not), and the same card
    /// or the same kind of work.
    static func counts(_ entry: ActivityLogEntry, for session: BreakSession) -> Bool {
        guard entry.done, !entry.isAbortedAttempt, let id = session.workout else { return false }
        return entry.counts(as: id) || entry.kind == id.workout.logKind
    }

    static func read(_ days: [BreakDay], weekStart: Date, today: Date, eligibleFrom: Date?, log: [ActivityLogEntry],
                     calendar: Calendar) -> Reading {
        let first = calendar.startOfDay(for: weekStart)
        let dates = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: first).map { calendar.startOfDay(for: $0) } }
        let todayIndex = index(of: today, in: dates, calendar)
        let todayStart = calendar.startOfDay(for: today)
        var sessions = [[BreakSession]](repeating: [], count: dates.count)
        for day in days {
            guard let i = dates.firstIndex(where: { calendar.component(.weekday, from: $0) == day.weekday }) else { continue }
            sessions[i] = day.sessions
        }
        let entryDays = log.map { index(of: $0.day(in: calendar), in: dates, calendar) }
        var used = Set<Int>()
        func claim(_ session: BreakSession, on day: Int) -> Bool {
            guard let j = log.indices.first(where: { !used.contains($0) && entryDays[$0] == day && counts(log[$0], for: session) })
            else { return false }
            used.insert(j)
            return true
        }
        var open = [[Int]](repeating: [], count: dates.count)
        for i in dates.indices where dates[i] <= todayStart {
            for (k, session) in sessions[i].enumerated() where session.workout != nil && !session.dropped && session.movedFrom == nil {
                if !claim(session, on: i) { open[i].append(k) }
            }
        }
        // The moved copies are today's or later days' own sessions, not claimed before their day is over.
        for i in dates.indices where dates[i] <= todayStart {
            for (k, session) in sessions[i].enumerated() where session.workout != nil && !session.dropped && session.movedFrom != nil {
                if !claim(session, on: i) { open[i].append(k) }
            }
        }
        // A session made up on a later day (an entry left over after that day's own sessions) is not missed.
        var missed: [(day: Int, session: Int)] = []
        for i in dates.indices where dates[i] < todayStart {
            for k in open[i] {
                if (i + 1..<dates.count).contains(where: { later in dates[later] <= todayStart && claim(sessions[i][k], on: later) }) {
                    continue
                }
                if let eligibleFrom, dates[i] < calendar.startOfDay(for: eligibleFrom) { continue }
                missed.append((i, k))
            }
        }
        return Reading(dates: dates, todayIndex: todayIndex, open: open, missed: missed)
    }

    /// The day from which a planned day can be missed: the day the plan was made. A plan saved before that was recorded has
    /// no first week to judge (its days before the first look are unknown) and counts from its second.
    public static func eligibleFrom(_ plan: TrainingPlan, weekIndex: Int) -> Date? {
        plan.created ?? (weekIndex == 0 ? Date.distantFuture : nil)
    }

    /// The week as it stands today. A planned session whose day is over with nothing matching logged is missed: it stays on its
    /// day, marked, and moves to the nearest day from today on that the rules allow (a match on the calendar keeps its days
    /// around it, `ActivitySuggester.nearMatch`; no hard session next to another; at most two sessions a day). The rest of
    /// the week stays as it was; with no room the lowest-ranked session of the week is dropped (`rank`). A session moves
    /// within its own week only. `eligibleFrom`: the day the plan was made; earlier days are never missed.
    public static func adapt(_ days: [BreakDay], weekStart: Date, today: Date, eligibleFrom: Date?, log: [ActivityLogEntry],
                             matchDays: [Date], focus: BreakFocus?, calendar: Calendar) -> [BreakDay] {
        let reading = read(days, weekStart: weekStart, today: today, eligibleFrom: eligibleFrom, log: log, calendar: calendar)
        guard !reading.missed.isEmpty else { return days }
        let dates = reading.dates
        var grid = [[BreakSession]](repeating: [], count: dates.count)
        for day in days {
            guard let i = dates.firstIndex(where: { calendar.component(.weekday, from: $0) == day.weekday }) else { continue }
            grid[i] = day.sessions
        }
        let todayStart = calendar.startOfDay(for: today)
        let firstOpen = dates.firstIndex { $0 >= todayStart } ?? dates.count
        let matches = Set(matchDays.map { calendar.startOfDay(for: $0) })
        let loggedHard: [Int: Bool] = {
            var result: [Int: Bool] = [:]
            for entry in log where entry.done && entry.usesUpLimits && WorkoutHistory.isHard(entry) {
                if let i = index(of: entry.day(in: calendar), in: dates, calendar) { result[i] = true }
            }
            return result
        }()

        func isHard(_ session: BreakSession) -> Bool {
            session.slot.isHard || (session.workout?.workout.workoutClass.isHard ?? false)
        }
        func standing(_ i: Int) -> [BreakSession] { grid[i].filter(\.isOpenPlan) }
        func fits(_ session: BreakSession, at i: Int) -> Bool {
            guard let id = session.workout, !matches.contains(dates[i]) else { return false }
            let hard = isHard(session)
            let to = matches.filter { $0 > dates[i] }.min().flatMap { ActivitySuggester.gap(from: dates[i], to: $0, calendar) }
            let since = matches.filter { $0 < dates[i] }.max().flatMap { ActivitySuggester.gap(from: $0, to: dates[i], calendar) }
            guard ActivitySuggester.nearMatch(id.workout.logKind, hard: id.workout.workoutClass.isHard, minutes: session.minutes,
                                              to: to, since: since) != nil else { return false }
            guard standing(i).count < sessionsPerDay else { return false }
            if hard {
                for j in max(0, i - 1)...min(dates.count - 1, i + 1) {
                    if standing(j).contains(where: isHard) || (j < firstOpen && loggedHard[j] == true) { return false }
                }
            }
            return true
        }
        func place(_ session: BreakSession) -> Int? {
            (firstOpen..<dates.count).first { fits(session, at: $0) }
        }

        for (day, k) in reading.missed {
            var original = grid[day][k]
            original.missed = true
            var copy = original
            copy.missed = false
            copy.movedFrom = calendar.component(.weekday, from: dates[day])
            grid[day][k] = original
            if let target = place(copy) {
                grid[target].append(copy)
                continue
            }
            // No room: the lowest-ranked session of the rest of the week goes, if its place lets this one in.
            let rankOfCopy = rank(copy.slot, focus: focus)
            let candidates = (firstOpen..<dates.count).flatMap { i in grid[i].indices.map { (day: i, session: $0) } }
                .filter { grid[$0.day][$0.session].isOpenPlan && grid[$0.day][$0.session].workout != nil }
                .filter { rank(grid[$0.day][$0.session].slot, focus: focus) < rankOfCopy }
                .sorted { a, b in
                    let (ra, rb) = (rank(grid[a.day][a.session].slot, focus: focus), rank(grid[b.day][b.session].slot, focus: focus))
                    return ra != rb ? ra < rb : a.day > b.day
                }
            var settled = false
            for candidate in candidates {
                grid[candidate.day][candidate.session].dropped = true
                if let target = place(copy) {
                    grid[target].append(copy)
                    settled = true
                    break
                }
                grid[candidate.day][candidate.session].dropped = false
            }
            if !settled {
                grid[day][k].dropped = true
            }
        }
        return dates.indices.compactMap { i in
            grid[i].isEmpty ? nil : BreakDay(weekday: calendar.component(.weekday, from: dates[i]), sessions: grid[i])
        }.sorted { BreakPlanner.mondayFirst($0.weekday) < BreakPlanner.mondayFirst($1.weekday) }
    }
}

// MARK: The reminders

/// One local notification of the missed-day nudges: what the iPhone schedules (iOSApp/Reminders.swift).
public struct MissedDayReminder: Sendable, Hashable {
    public enum Kind: String, Sendable, Hashable { case evening, morning }

    public var kind: Kind
    public var date: Date
    public var title: String
    public var body: String

    public var identifier: String { PhoneReminder.missedDayIdentifier(kind.rawValue, at: date) }
}

extension BreakMissed {
    /// The evening reminder on each planned day from today on (a session still open) and the morning one after it, if it was
    /// missed: its text names what the plan would be then. The morning one is worked out as if the days before were done
    /// as planned and that day was not (`adapt` on the log plus those sessions), so nothing in it is a guess about earlier
    /// days. Within each week only: a Sunday session missed does not carry into next week. Dates in the past are left out.
    /// `weeks`: the plan's weeks from this one, each with its base days (before adapting) and minutes scale.
    public static func reminders(weeks: [(start: Date, days: [BreakDay], scale: Double)], now: Date, eligibleFrom: Date?,
                                 log: [ActivityLogEntry], matchDays: [Date], focus: BreakFocus?, calendar: Calendar,
                                 language: AppLanguage) -> [MissedDayReminder] {
        let strings = MissedDayStrings.strings(language)
        func minutes(_ session: BreakSession, _ scale: Double) -> Int {
            session.slot == .ball || scale == 1 ? session.minutes : max(10, Int((Double(session.minutes) * scale / 5).rounded()) * 5)
        }
        func line(_ sessions: [BreakSession], _ scale: Double) -> String {
            sessions.compactMap { session in
                session.workout.map { strings.session($0.title(in: language), minutes(session, scale)) }
            }.joined(separator: ", ")
        }
        func at(_ day: Date, hour: Int) -> Date? {
            calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)
        }
        let todayStart = calendar.startOfDay(for: now)
        var result: [MissedDayReminder] = []
        for week in weeks {
            let current = adapt(week.days, weekStart: week.start, today: now, eligibleFrom: eligibleFrom, log: log,
                                matchDays: matchDays, focus: focus, calendar: calendar)
            let reading = read(current, weekStart: week.start, today: now, eligibleFrom: eligibleFrom, log: log, calendar: calendar)
            var assumed = log
            for i in reading.dates.indices where reading.dates[i] >= todayStart {
                let date = reading.dates[i]
                let weekday = calendar.component(.weekday, from: date)
                let sessions = current.first { $0.weekday == weekday }?.sessions ?? []
                // Open now: the day's sessions that are still to do (an earlier day's past misses are in `current` already).
                let pending = i == reading.todayIndex
                    ? reading.open[i].map { sessions[$0] }.filter(\.isOpenPlan)
                    : sessions.filter { $0.workout != nil && $0.isOpenPlan }
                let evening = at(date, hour: eveningHour)
                if !pending.isEmpty, let evening, evening > now {
                    result.append(MissedDayReminder(kind: .evening, date: evening, title: strings.eveningTitle,
                                                    body: strings.eveningBody(line(pending, week.scale))))
                }
                if !pending.isEmpty, i + 1 < reading.dates.count, let morning = at(reading.dates[i + 1], hour: morningHour),
                   morning > now {
                    let next = adapt(week.days, weekStart: week.start, today: reading.dates[i + 1], eligibleFrom: eligibleFrom,
                                     log: assumed, matchDays: matchDays, focus: focus, calendar: calendar)
                    let nextWeekday = calendar.component(.weekday, from: reading.dates[i + 1])
                    let todays = (next.first { $0.weekday == nextWeekday }?.sessions ?? []).filter { $0.workout != nil && $0.isOpenPlan }
                    let body: String
                    if !todays.isEmpty {
                        body = strings.morningToday(line(todays, week.scale))
                    } else if let moved = next.flatMap(\.sessions).first(where: { $0.movedFrom == weekday && $0.isOpenPlan }),
                              let target = next.first(where: { $0.sessions.contains(moved) }) {
                        body = strings.morningLater(Self.weekdayName(target.weekday, language))
                    } else {
                        body = strings.morningDropped
                    }
                    result.append(MissedDayReminder(kind: .morning, date: morning, title: strings.morningTitle, body: body))
                }
                // The next days' scenarios take this day's sessions as done.
                for session in pending {
                    guard let id = session.workout else { continue }
                    let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
                    assumed.append(ActivityLogEntry(day: noon, kind: id.workout.logKind, done: true, workout: id, minutes: session.minutes))
                }
            }
        }
        return result.sorted { $0.date < $1.date }
    }

    static func weekdayName(_ weekday: Int, _ language: AppLanguage) -> String {
        let calendar = Calendar(identifier: .gregorian)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language.rawValue)
        formatter.calendar = calendar
        return formatter.weekdaySymbols[(weekday - 1) % 7]
    }
}
