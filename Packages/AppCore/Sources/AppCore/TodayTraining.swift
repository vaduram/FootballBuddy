import Foundation

// Today's training on the Today tab: what was done today (runs, gym sessions, library workouts, mobility) and what the
// plan still has for today, each with the place it opens. The watch's run is in the activity log and in the run log; the
// gym session is in the diary and in the activity log: each shows once.

/// Where a planned session is started.
public enum ActivityStart: Sendable, Hashable {
    /// The library workout's page: the details and Start on watch.
    case workout(WorkoutID)
    case gym
    case mobility
}

extension ActivitySuggestion {
    /// The place to start it: the plan's own library card, else the card its kind stands for (as `ActivityKind.regions`).
    public var start: ActivityStart {
        if let workout { return .workout(workout) }
        switch kind {
        case .gymStrength, .gymUpperCore: return .gym
        case .mobility: return .mobility
        case .swimming: return .workout(.easySwim)
        case .cycling: return .workout(.easySpin)
        case .easyRun: return .workout(.easyRun)
        case .intervals: return .workout(.fourByFour)
        }
    }
}

/// One finished training of the day.
public enum TodayDone: Sendable, Hashable, Identifiable {
    case run(GuidedRunRecord)
    case gym(GymSessionLog)
    case entry(ActivityLogEntry)

    public var id: String {
        switch self {
        case .run(let run): "run-\(run.id)"
        case .gym(let session): "gym-\(session.id)"
        case .entry(let entry): "entry-\(entry.day.timeIntervalSince1970)-\(entry.kind.rawValue)-\(entry.workout?.rawValue ?? "")"
        }
    }

    public var date: Date {
        switch self {
        case .run(let run): run.start
        case .gym(let session): session.date
        case .entry(let entry): entry.day
        }
    }
}

public enum TodayTraining {
    /// The day's finished trainings, oldest first. An entry the run log or the gym diary already shows is left out, and so are
    /// dismissed suggestions. A running entry stands for one Health run without a workout, as in `SessionListing`.
    public static func done(log: [ActivityLogEntry], runs: GuidedRunLog, gym: GymLog, on day: Date,
                            calendar: Calendar = .current) -> [TodayDone] {
        // A broken-off unrated attempt shows as its log entry, not as a finished run, even when the watch sent a recording.
        let aborted = Set(log.filter { $0.isAbortedAttempt && calendar.isDate($0.day(in: calendar), inSameDayAs: day) }.compactMap(\.workout))
        var todayRuns = runs.runs.filter { run in
            calendar.isDate(run.start, inSameDayAs: day) && !run.allWorkouts.contains(where: aborted.contains)
        }
        let todayGym = gym.sessions.filter { calendar.isDate($0.date, inSameDayAs: day) }
        let entries = log.filter { entry in
            guard entry.done, calendar.isDate(entry.day(in: calendar), inSameDayAs: day) else { return false }
            if entry.gym != nil && !todayGym.isEmpty { return false }
            if let run = entry.healthRun, runs.run(run) != nil { return false }
            if entry.fromWatch == true, let workout = entry.workout, todayRuns.contains(where: { $0.allWorkouts.contains(workout) }) { return false }
            return true
        }
        let counted = Set(log.compactMap(\.healthRun))
        for entry in entries where OtherActivity(id: UUID(), entry: entry).family == .running {
            if let index = todayRuns.firstIndex(where: { $0.isFromHealth && $0.workout == nil && !counted.contains($0.id) }) { todayRuns.remove(at: index) }
        }
        let items = todayRuns.map(TodayDone.run) + todayGym.map(TodayDone.gym) + entries.map(TodayDone.entry)
        return items.sorted { $0.date < $1.date }
    }

    /// The suggestions for the day that nothing finished today covers: same library card, or same kind. `log` tells which
    /// Health runs count (`HealthRunLoad`).
    public static func planned(_ suggestions: [ActivitySuggestion], done: [TodayDone], log: [ActivityLogEntry]) -> [ActivitySuggestion] {
        suggestions.filter { suggestion in
            !done.contains { item in
                switch item {
                case .run(let run):
                    log.first { $0.healthRun == run.id }.map { covers($0, suggestion) } ?? run.allWorkouts.contains { id in suggestion.workout.map { id == $0 } ?? (id.workout.logKind == suggestion.kind) }
                case .gym: suggestion.kind == .gymStrength || suggestion.kind == .gymUpperCore
                case .entry(let entry): !entry.isAbortedAttempt && covers(entry, suggestion)
                }
            }
        }
    }

    /// The entry is this suggestion's session: its library card, or without one its kind. A Health run has no card, so its kind
    /// decides (an easy run).
    public static func covers(_ entry: ActivityLogEntry, _ suggestion: ActivitySuggestion) -> Bool {
        if entry.healthRun != nil && entry.workout == nil { return entry.kind == (suggestion.workout?.workout.logKind ?? suggestion.kind) }
        return suggestion.workout.map { entry.workout == $0 } ?? (entry.kind == suggestion.kind)
    }

    /// The day's latest guided workout that still has no effort, so it is in no load: the Load card offers to rate it.
    public static func awaitingEffort(log: [ActivityLogEntry], on day: Date, calendar: Calendar = .current) -> ActivityLogEntry? {
        log.last { $0.awaitsEffort && calendar.isDate($0.day(in: calendar), inSameDayAs: day) }
    }

    /// The finished work that closes the day for another extra: PLANNING.md L21 (decided 4 Dec 2026), the rule the week plan
    /// already applies (`ActivitySuggester`): a day with an extra done gets no other one, whether or not the effort is rated
    /// yet. A short mobility set or breathing aside does not close it (`countsTowardWeeklyLimits`), so it stays offered, and a
    /// broken-off unrated attempt does not either (`isAbortedAttempt`), nor a Health run that is not in
    /// the log (the player took it out of the load).
    public static func closing(_ done: [TodayDone], log: [ActivityLogEntry]) -> [TodayDone] {
        done.filter { item in
            switch item {
            case .entry(let entry): entry.countsTowardWeeklyLimits && !entry.isAbortedAttempt
            case .run(let run): run.workout != nil || log.contains { $0.healthRun == run.id }
            case .gym: true
            }
        }
    }
}

extension GuidedRunRecord {
    /// Every library workout the run was of: the parts of a combined session, else its one; none for a plain Health run.
    var allWorkouts: [WorkoutID] { workouts ?? workout.map { [$0] } ?? [] }
}
