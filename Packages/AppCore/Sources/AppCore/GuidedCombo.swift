import Foundation

// Several running workouts in one guided session (Martin, 22 Dec 2026): one warm-up, the main parts one after the other
// with a transition between them, one cool-down, then the open end of a GPS run (WORKOUTS.md §5.8). Every number here
// is a design choice (D) unless a source is named.

/// One library workout as a part of a combined session: its whole single plan's steps, to be cut and joined.
public struct GuidedSegment: Codable, Sendable, Hashable, Identifiable {
    public var workout: WorkoutID
    public var level: Int?
    public var levels: Int
    public var variant: WorkoutVariant
    public var deload: Bool
    public var steps: [GuidedStep]
    /// Workouts the rules do not allow in the same session as this one, given the parts it was offered for.
    public var excludes: [WorkoutID]
    public var oldTestDate: Date?

    public var id: WorkoutID { workout }

    enum CodingKeys: String, CodingKey {
        case workout = "w", level = "l", levels = "n", variant = "v", deload = "d", steps = "s", excludes = "x", oldTestDate = "ot"
    }

    public init(plan: GuidedPlan, excludes: [WorkoutID] = []) {
        workout = plan.workout
        level = plan.level
        levels = plan.levels
        variant = plan.variant
        deload = plan.deload
        steps = plan.steps
        oldTestDate = plan.oldTestDate
        self.excludes = excludes
    }

    var warmUp: [GuidedStep] { steps.filter { $0.part == .warmUp } }
    var coolDown: [GuidedStep] { steps.filter { $0.part == .coolDown } }
    var main: [GuidedStep] { steps.filter { $0.part == .main } }

    /// The part of this workout's warm-up that is its own, not the shared jog and drills: the progressive runs and
    /// build-ups its protocol runs before the first fast work (WORKOUTS.md §4).
    var drills: [GuidedStep] { warmUp.filter { $0.exercise == .progressiveRuns || $0.exercise == .buildUps } }

    /// What this part adds behind an earlier one: a walk, its own drills, its main set.
    func following(as index: Int) -> [GuidedStep] {
        var walk = GuidedStep(part: .main, exercise: .walk)
        walk.seconds = GuidedCombo.transitionSeconds
        walk.restKind = .walk
        var out = [walk] + drills.map { step in
            var step = step
            step.part = .main
            return step
        }
        for i in out.indices {
            out[i].segment = index
            out[i].isTransition = true
        }
        return out + marked(main, index)
    }

    func marked(_ steps: [GuidedStep], _ index: Int) -> [GuidedStep] {
        steps.map { step in
            var step = step
            step.segment = index
            return step
        }
    }
}

/// What a combined plan was made of, in order.
public struct GuidedPlanPart: Codable, Sendable, Hashable {
    public var workout: WorkoutID
    public var level: Int?
    public var levels: Int

    public init(workout: WorkoutID, level: Int?, levels: Int) {
        self.workout = workout
        self.level = level
        self.levels = levels
    }
}

public enum GuidedCombo {
    /// The easy walk between two parts (D): long enough to get the breath back and change pace; no study sets it.
    public static let transitionSeconds = 180
    /// Parts in one session (D): more would not fit an amateur's evening.
    public static let maxParts = 3

    /// The parts joined into one plan. `base` gives the id, the date and the max heart rate.
    public static func plan(_ segments: [GuidedSegment], base: GuidedPlan) -> GuidedPlan {
        guard let first = segments.first else { return base }
        var plan = base
        plan.workout = first.workout
        plan.level = first.level
        plan.levels = first.levels
        plan.variant = first.variant
        plan.deload = segments.contains(where: \.deload)
        plan.oldTestDate = segments.compactMap(\.oldTestDate).first
        plan.rounds = nil
        plan.exerciseRest = nil
        plan.roundRest = nil
        guard segments.count > 1 else {
            plan.steps = first.steps
            plan.parts = nil
            return plan
        }
        var steps = first.warmUp + first.marked(first.main, 0)
        for (index, segment) in segments.enumerated().dropFirst() {
            steps += segment.following(as: index)
        }
        if let last = segments.lastIndex(where: { !$0.coolDown.isEmpty }) {
            steps += segments[last].marked(segments[last].coolDown, segments.count - 1)
        }
        plan.steps = steps
        plan.level = nil
        plan.parts = segments.map { GuidedPlanPart(workout: $0.workout, level: $0.level, levels: $0.levels) }
        return plan
    }

    /// One line of advice (D, no study): all-out speed work is done fresh, so before the rest. Returns the order with the
    /// speed parts first, or `nil` when they already are.
    public static func speedFirst(_ parts: [WorkoutID]) -> [WorkoutID]? {
        let speed = { (id: WorkoutID) in id.workout.workoutClass == .hardNeuromuscular }
        let ordered = parts.filter(speed) + parts.filter { !speed($0) }
        return ordered == parts ? nil : ordered
    }

    /// "4 × 4 min + Sprints".
    public static func title(_ parts: [WorkoutID], language: AppLanguage = .current) -> String {
        parts.map { $0.title(in: language) }.joined(separator: " + ")
    }
}

extension GuidedPlan {
    /// The workouts of the session in order; one for a plain plan.
    public var workoutIDs: [WorkoutID] { parts?.map(\.workout) ?? [workout] }

    public var isCombined: Bool { (parts?.count ?? 0) > 1 }

    public func workout(of step: GuidedStep) -> WorkoutID {
        guard let parts, let index = step.segment, parts.indices.contains(index) else { return workout }
        return parts[index].workout
    }

    /// The parts the watch can add without the phone: offered by the phone for the day it sent the plan, allowed with
    /// everything already in it.
    public func addableSegments(now: Date, calendar: Calendar = .current) -> [GuidedSegment] {
        let taken = workoutIDs
        guard mobility == nil, taken.count < GuidedCombo.maxParts, calendar.isDate(created, inSameDayAs: now) else { return [] }
        return (addable ?? []).filter { !taken.contains($0.workout) && Set($0.excludes).isDisjoint(with: taken) }
    }

    /// The plan with `segment` behind everything in it, for a part added when the plan is already running or done: the
    /// steps so far keep their places, so the blocks already run still point at them.
    public func appending(_ segment: GuidedSegment) -> GuidedPlan {
        var plan = self
        var parts = self.parts ?? [GuidedPlanPart(workout: workout, level: level, levels: levels)]
        let index = parts.count
        parts.append(GuidedPlanPart(workout: segment.workout, level: segment.level, levels: segment.levels))
        if self.parts == nil {
            plan.steps = steps.map { step in
                var step = step
                if step.part != .warmUp { step.segment = 0 }
                return step
            }
        }
        plan.steps += segment.following(as: index) + segment.marked(segment.coolDown, index)
        plan.parts = parts
        plan.level = nil
        return plan
    }

    /// The plan with `segment` added before it starts: one cool-down, the newest part's when it has one.
    public func adding(_ segment: GuidedSegment) -> GuidedPlan {
        var base = self
        if !segment.coolDown.isEmpty { base.steps.removeAll { $0.part == .coolDown } }
        return base.appending(segment)
    }

    /// The workout whose stored pace the plan screen's picker sets: the first part with a steady run it can pace.
    public var paceWorkout: WorkoutID {
        steps.first { $0.part == .main && $0.exercise.isSteadyRun && $0.paceKmh == nil && PaceNudger.guides(blockSeconds: $0.seconds) }
            .map(workout(of:)) ?? workout
    }

    /// The blocks of the steps from `first` on (what `appending` added), pointing at this plan's steps.
    public func blocks(fromStep first: Int, restUntil targetBpm: Int?) -> [GuidedBlock] {
        var tail = self
        tail.steps = Array(steps[min(first, steps.count)...])
        return tail.blocks(restUntil: targetBpm).map { block in
            var block = block
            block.step += first
            return block
        }
    }
}

extension WorkoutPlanner {
    /// The planner as if these workouts were already done today, which is how the rules see the parts before a new one.
    private func after(_ parts: [WorkoutID]) -> WorkoutPlanner {
        var copy = self
        copy.log += parts.map { id in
            ActivityLogEntry(day: today, kind: id.workout.logKind, done: true, workout: id,
                             minutes: id.workout.minutes.lowerBound, effort: id.workout.targetEffort.upperBound)
        }
        return copy
    }

    /// Whether `id` may follow `parts` today: every rule of the day (match day, the day before, weekly and daily hard
    /// limits, pain, illness), with the earlier parts counted as done. The capped easy minutes of MD-2 are for the
    /// session as a whole, so a second capped part does not fit.
    public func availability(_ id: WorkoutID, after parts: [WorkoutID], goal: WorkoutGoal? = nil) -> WorkoutAvailability {
        let result = after(parts).availability(id, goal: goal)
        if let cap = result.permit?.minutesCap, parts.contains(where: { availability($0).permit?.minutesCap != nil }) {
            return .blocked(.dayLimit(cap))
        }
        // One hard workout of a kind in a session (D): two interval workouts, or two speed ones, are not one session even
        // when the weekly cap of a week without team training would take both.
        let workout = id.workout
        if result.isAllowed, workout.workoutClass.isHard,
           parts.contains(where: { $0 != id && $0.workout.category == workout.category }) {
            return .blocked(.oneHardPerDay)
        }
        return result
    }

    /// The first part that does not fit behind the ones before it, or `nil` when the whole session does.
    public func block(forParts parts: [WorkoutID]) -> (workout: WorkoutID, block: WorkoutBlock)? {
        for (index, id) in parts.enumerated() {
            if let block = availability(id, after: Array(parts[..<index])).block { return (id, block) }
        }
        return nil
    }

    /// The running workouts that can be added to `parts` today.
    public func addableWorkouts(to parts: [WorkoutID]) -> [WorkoutID] {
        guard parts.count < GuidedCombo.maxParts else { return [] }
        return WorkoutCatalog.all
            .filter { $0.activity == .running && GuidedPlan.supports($0) && !parts.contains($0.id) }
            .map(\.id)
            .filter { availability($0, after: parts).isAllowed }
    }

    private func segment(_ id: WorkoutID, after parts: [WorkoutID], goal: WorkoutGoal?, anchors: WorkoutAnchors,
                         excludes: [WorkoutID] = []) -> GuidedSegment {
        let workout = id.workout
        let plan = GuidedPlanner.plan(workout, progress: progress(workout),
                                      permit: availability(id, after: parts, goal: goal).permit, anchors: anchors)
        return GuidedSegment(plan: plan, excludes: excludes)
    }

    /// The plan the phone sends for one or more running workouts, with what the watch may add to it.
    public func guidedPlan(_ parts: [WorkoutID], anchors: WorkoutAnchors, goal: WorkoutGoal? = nil,
                           id: UUID = UUID(), created: Date = Date()) -> GuidedPlan? {
        guard let first = parts.first else { return nil }
        let base = GuidedPlanner.plan(first.workout, progress: progress(first.workout),
                                      permit: availability(first, goal: goal).permit, anchors: anchors, id: id, created: created)
        let segments = parts.enumerated().map { index, part in
            index == 0 ? GuidedSegment(plan: base)
                : segment(part, after: Array(parts[..<index]), goal: nil, anchors: anchors)
        }
        var plan = GuidedCombo.plan(segments, base: base)
        if first.workout.activity == .running {
            let offered = addableWorkouts(to: parts)
            plan.addable = offered.map { candidate in
                let excluded = offered.filter { $0 != candidate && !availability($0, after: parts + [candidate]).isAllowed }
                return segment(candidate, after: parts, goal: nil, anchors: anchors, excludes: excluded)
            }
        }
        return plan
    }
}
