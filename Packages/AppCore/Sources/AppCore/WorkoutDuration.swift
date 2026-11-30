import Foundation

/// How long a library workout takes today: the watch plan's timeline (work, rests, the moves between exercises)
/// at the player's level, after today's limit. The library card, the workout page and the watch show these
/// minutes. Swimming has no watch plan and keeps the catalogue's range.
public enum WorkoutDuration {
    public static func minutes(_ workout: Workout, progress: WorkoutProgress, permit: WorkoutPermit?,
                               anchors: WorkoutAnchors) -> ClosedRange<Int> {
        guard GuidedPlan.supports(workout) else { return permit?.minutes(for: workout) ?? workout.minutes }
        let minutes = GuidedPlanner.plan(workout, progress: progress, permit: permit, anchors: anchors, id: planID,
                                         created: .distantPast).plannedMinutes
        return minutes...minutes
    }

    /// The same workout without today's cap or shorter-day scale, to tell whether today cut it.
    public static func fullMinutes(_ workout: Workout, progress: WorkoutProgress, permit: WorkoutPermit?,
                                   anchors: WorkoutAnchors) -> ClosedRange<Int> {
        var full = permit
        full?.minutesCap = nil
        full?.minutesScale = 1
        return minutes(workout, progress: progress, permit: full, anchors: anchors)
    }

    private static let planID = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
}

extension WorkoutPlanner {
    /// Today's minutes of a library workout at the player's level.
    public func plannedMinutes(_ id: WorkoutID, anchors: WorkoutAnchors) -> ClosedRange<Int> {
        let workout = id.workout
        return WorkoutDuration.minutes(workout, progress: progress(workout), permit: availability(id).permit, anchors: anchors)
    }
}
