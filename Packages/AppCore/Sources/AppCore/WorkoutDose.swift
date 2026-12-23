import Foundation

// Whether a logged extra was enough of a session to use up the limits of the library (weekly caps, one hard extra a day,
// already done, the days between hard ones). Martin, 23 Dec 2026: trying a workout for a moment must not close it until next
// Monday. The thresholds are design choices (D), not from a study; the load itself always counts as it was (`WorkoutLoad`).

extension ActivityLogEntry {
    /// Under this share of the main work, or of the workout's shortest length, it was a try.
    static let shortTryShare = 0.5
    /// Hard conditioning rated (or estimated from the heart rate) at most this was not hard; `LoadCalibration.intensity` calls it easy.
    static let easyEffort = 4

    /// As hard and as long as the hard-day rule asks, however little of the plan it was.
    private var wasHardAnyway: Bool {
        (effort ?? 0) >= HardDays.hardEffort && Double(minutes ?? 0) >= HardDays.hardEffortMinutes
    }

    /// Less than half of the workout: a look at how it works, or one broken off early. Entries without minutes (a ticked
    /// suggestion) are what the player said they are.
    public var isShortTry: Bool {
        guard done, mobility == nil, healthRun == nil, let minutes, !wasHardAnyway else { return false }
        if let workShare, workShare < Self.shortTryShare { return true }
        // A part of a combined session has no warm-up of its own, and a gym set is as long as the player made it.
        guard let workout, gym == nil, session == nil else { return false }
        return Double(minutes) < Self.shortTryShare * Double(workout.workout.minutes.lowerBound)
    }

    /// Counts against the limits and the days between hard sessions: not a short try, and not intervals that stayed easy.
    /// Sprints, jumps and strength count at any effort: they load the legs without feeling hard.
    public var usesUpLimits: Bool {
        guard !isShortTry else { return false }
        guard let workout, workout.workout.category == .hardMetabolic, let effort else { return true }
        return effort > Self.easyEffort
    }
}

extension WorkoutBlock {
    /// The player may start it all the same: every reason but illness and pain is advice.
    public var allowsAnyway: Bool { !dependsOnSoreness && self != .ill }
}

extension WorkoutPlanner {
    /// A session of the workout that counted is in today's log, so another one is logged beside it.
    public func isDoneToday(_ id: WorkoutID) -> Bool {
        log.contains { $0.done && $0.workout == id && !$0.isWatchAttempt && $0.usesUpLimits && calendar.isDate($0.day(in: calendar), inSameDayAs: today) }
    }
}
