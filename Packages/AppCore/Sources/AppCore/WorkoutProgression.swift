import Foundation

// Progression over weeks (docs/research/algorithms/WORKOUTS.md §3.6, app defaults unless cited): a level
// goes up only after two completed sessions at or under the target effort with no red readiness the
// next morning and no sore region the workout loads; after 14 days without it, one level lower (NHE,
// Copenhagen and plyometrics back to level 1); every fourth week of a block is lighter.

public enum WorkoutPhase: String, Sendable, Hashable {
    case standard
    /// NHE's first 4 weeks and Copenhagen's first 2 (again after 14 days off): kept 3 days from matches.
    case buildUp
    case maintenance
}

/// What changed for the next session.
public enum ProgressStep: Sendable, Hashable {
    case start
    case advance
    case repeatLevel
    /// After 14 days or more without it; `toFirst` for NHE, Copenhagen and plyometrics.
    case restart(toFirst: Bool)
    case top
}

public struct WorkoutProgress: Sendable, Hashable {
    /// Index into `Workout.levels` for the next session.
    public var level: Int
    public var levels: Int
    /// Sessions since the last break of 14 days or more.
    public var exposures: Int
    public var lastDone: Date?
    public var step: ProgressStep
    public var phase: WorkoutPhase
    /// Week 4 of a 4-week block: about a third less volume, same intensity.
    public var deloadWeek: Bool

    public init(level: Int, levels: Int, exposures: Int, lastDone: Date?, step: ProgressStep, phase: WorkoutPhase,
                deloadWeek: Bool) {
        self.level = level
        self.levels = levels
        self.exposures = exposures
        self.lastDone = lastDone
        self.step = step
        self.phase = phase
        self.deloadWeek = deloadWeek
    }

    public static let fresh = WorkoutProgress(level: 0, levels: 1, exposures: 0, lastDone: nil, step: .start,
                                              phase: .standard, deloadWeek: false)
}

public enum WorkoutProgression {
    public static let restartGapDays = 14
    public static let sessionsToAdvance = 2
    public static let blockWeeks = 4
    public static let nordicBuildUpDays = 28
    public static let copenhagenBuildUpDays = 14
    /// Volume kept in the lighter fourth week (30–40 % less).
    public static let deloadShare = 0.65

    public static func progress(_ workout: Workout, log: [ActivityLogEntry], on day: Date, pain: [BodyRegion: Int] = [:],
                                redMornings: Set<Date> = [], calendar: Calendar) -> WorkoutProgress {
        let today = calendar.startOfDay(for: day)
        let mornings = Set(redMornings.map { calendar.startOfDay(for: $0) })
        let done = log.filter { $0.done && !$0.isShortTry && $0.counts(as: workout.id) && calendar.startOfDay(for: $0.day(in: calendar)) <= today }
            .sorted { $0.day < $1.day }
        let top = max(0, workout.levels.count - 1)
        func days(_ a: Date, _ b: Date) -> Int {
            calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
        }
        func lower(_ level: Int) -> Int { workout.restartsAtFirstLevel ? 0 : max(0, level - 1) }

        var level = 0, streak = 0, exposures = 0
        var runStart: Date?, last: Date?
        var advancedLast = false
        for entry in done {
            let date = calendar.startOfDay(for: entry.day(in: calendar))
            if let last, days(last, date) >= restartGapDays {
                level = lower(level)
                streak = 0
                exposures = 0
                runStart = nil
            }
            runStart = runStart ?? date
            exposures += 1
            let nextMorning = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            // The effort of a gym set is the whole set's, not the Nordic's or Copenhagen's inside it (decision G11).
            let inside = entry.gym.map { $0.template != workout.id && $0.includes.contains(workout.id) } ?? false
            // An effort filled in from the data is no rating: the player's progression does not learn from it.
            let rating = entry.effortEstimated == true ? nil : entry.effort
            let withinTarget = inside || (rating.map { $0 <= workout.targetEffort.upperBound } ?? true)
            let unrated = !inside && rating == nil
            let completed = entry.partial != true
            if !withinTarget || !completed || mornings.contains(nextMorning) {
                streak = 0
            } else if !unrated {
                // A session without a rating is neither a step up nor a failed one (WORKOUTS.md §3.6).
                streak += 1
            }
            advancedLast = false
            if streak >= sessionsToAdvance && level < top {
                level += 1
                streak = 0
                advancedLast = true
            }
            last = date
        }

        var step: ProgressStep
        if let lastDone = last, days(lastDone, today) >= restartGapDays {
            level = lower(level)
            exposures = 0
            runStart = nil
            step = .restart(toFirst: workout.restartsAtFirstLevel)
        } else if last == nil {
            step = .start
        } else if advancedLast && workout.regions.contains(where: { (pain[$0] ?? 0) >= 1 }) {
            level -= 1
            step = .repeatLevel
        } else if advancedLast {
            step = .advance
        } else {
            step = level == top ? .top : .repeatLevel
        }

        let runDays = runStart.map { days($0, today) }
        var phase = WorkoutPhase.standard
        switch workout.id {
        case .nordic: phase = (runDays ?? 0) >= nordicBuildUpDays && exposures > 0 ? .maintenance : .buildUp
        case .copenhagen: phase = (runDays ?? 0) >= copenhagenBuildUpDays && exposures > 0 ? .maintenance : .buildUp
        default: break
        }
        let isDeload = runDays.map { ($0 / 7) % blockWeeks == blockWeeks - 1 } ?? false
        return WorkoutProgress(level: level, levels: workout.levels.count, exposures: exposures, lastDone: last, step: step,
                               phase: phase, deloadWeek: isDeload)
    }

    /// The main set for the next session: its level, the NHE maintenance dose, or R7-lite; on a shorter day one set or one
    /// bout fewer per step (L14, `WorkoutPermit.trimsSets`).
    public static func mainSet(_ workout: Workout, progress: WorkoutProgress, variant: WorkoutVariant = .standard,
                               shorterDay: Bool = false) -> [WorkoutStep] {
        let steps: [WorkoutStep]
        switch variant {
        case .speedLite:
            steps = WorkoutCatalog.speedLite
        case .flyingLite:
            steps = WorkoutCatalog.flyingLite
        case .maintenance where workout.id == .nordic:
            steps = WorkoutCatalog.nordicMaintenance
        default:
            let level = min(max(0, progress.level), workout.levels.count - 1)
            steps = progress.deloadWeek ? workout.levels[level].map(deload) : workout.levels[level]
        }
        return shorterDay ? steps.map(shorterDayStep) : steps
    }

    /// The lighter week: fewer sets (or reps when there is one set), same intensity.
    static func deload(_ step: WorkoutStep) -> WorkoutStep {
        var step = step
        func cut(_ range: ClosedRange<Int>) -> ClosedRange<Int> {
            let low = max(1, Int((Double(range.lowerBound) * deloadShare).rounded()))
            let high = max(low, Int((Double(range.upperBound) * deloadShare).rounded()))
            return low...high
        }
        if let sets = step.sets, sets.upperBound > 1 {
            step.sets = cut(sets)
        } else if let reps = step.reps, reps.upperBound > 2 {
            step.reps = cut(reps)
        } else if case .minutes(let minutes) = step.work, step.sets == nil {
            step.work = .minutes(cut(minutes))
        }
        return step
    }

    /// L14 (decided 4 Dec 2026): a shorter day's step: one set fewer; with a single set, one timed or distance bout fewer
    /// (4 × 4 min → 3 × 4 min, 6 hill sprints → 5). A single strength set keeps its reps. Never below 1.
    static func shorterDayStep(_ step: WorkoutStep) -> WorkoutStep {
        var step = step
        func oneFewer(_ range: ClosedRange<Int>) -> ClosedRange<Int> {
            let high = max(1, range.upperBound - 1)
            return min(max(1, range.lowerBound - 1), high)...high
        }
        if let sets = step.sets, sets.upperBound > 1 {
            step.sets = oneFewer(sets)
        } else if step.work != nil, let reps = step.reps, reps.upperBound > 1 {
            step.reps = oneFewer(reps)
        }
        return step
    }
}
