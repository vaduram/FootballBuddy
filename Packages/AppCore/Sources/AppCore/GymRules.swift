import Foundation

// A custom gym set goes through the same rules as the library (docs/research/GYM.md §6.3): its class is worked
// out from its exercises, a `Workout` value is built from that, and `WorkoutRules.evaluate` decides as for any
// library workout (match calendar, readiness, fatigue, hard-day streak, weekly caps, new eccentric work, sore
// regions). A Nordic or Copenhagen inside the set is also checked as its own programme, and counts as one when
// logged (§6.6 decision 11). Windows per class follow GYM.md §1.3; effort targets per class are app defaults.

/// What a logged gym set is for the rules; stored on its activity-log entry.
public struct GymEntryTag: Codable, Sendable, Hashable {
    /// The library workout the set is evaluated as (S1 legs, S3 plyometrics, S8 upper body, C2 core, B2 light legs).
    public var template: WorkoutID
    public var workoutClass: WorkoutClass
    public var category: WorkoutCategory
    /// The Nordic and Copenhagen programmes the set contained.
    public var includes: [WorkoutID]
    /// The session in the gym diary.
    public var session: UUID
    /// The body part chosen in the builder; `nil` on entries logged before it was kept.
    public var part: GymPart?

    public init(template: WorkoutID, workoutClass: WorkoutClass, category: WorkoutCategory, includes: [WorkoutID], session: UUID,
                part: GymPart? = nil) {
        self.template = template
        self.workoutClass = workoutClass
        self.category = category
        self.includes = includes
        self.session = session
        self.part = part
    }
}

/// The class of a set and everything the rules need with it.
public struct GymSetClass: Sendable, Hashable {
    public var kind: Kind
    public var workoutClass: WorkoutClass
    public var category: WorkoutCategory
    public var template: WorkoutID
    public var window: MatchWindow
    public var teamDay: TeamDayRule
    public var weeklyMax: Int
    public var targetEffort: ClosedRange<Int>
    public var logKind: ActivityKind
    public var regions: Set<BodyRegion>
    public var includes: [WorkoutID]

    public enum Kind: String, Sendable, Hashable, CaseIterable {
        /// Squat, hinge, single-leg, Nordic or jumps as strength or power: hard on the legs.
        case heavyLegs
        /// Mostly jumps.
        case plyometrics
        /// Leg isometrics only.
        case isometricLegs
        /// Calves, groin and knee extension only: light on the legs.
        case lightLegs
        case upperBody
        case core
    }
}

public struct GymVerdict: Sendable, Hashable {
    public var setClass: GymSetClass
    public var availability: WorkoutAvailability
    /// The Nordic or Copenhagen inside the set that decided it, when it was one of them.
    public var limitedBy: Exercise?

    /// The Start button: a sore area, pain, illness or (with decision 7 on) any rule keeps the set out.
    public var blocksStart: Bool {
        guard let block = availability.block else { return false }
        return GymDefaults.customSetsFollowLimits || block.dependsOnSoreness || block == .ill
    }
}

public enum GymRules {
    // swiftlint:disable:next function_body_length
    public static func classify(_ plan: GymSetPlan) -> GymSetClass {
        let items = plan.exercises.compactMap { item in item.info.map { (item, $0) } }
        let regions = items.reduce(into: Set<BodyRegion>()) { $0.formUnion($1.1.regions) }
        let includes = GymDefaults.programmesCountInsideSets
            ? Array(Set(items.compactMap { GymCatalog.programme(of: $0.1.exercise) })).sorted { $0.rawValue < $1.rawValue } : []
        let hardLegs = items.filter { $0.1.pattern.isHardOnLegs && $0.0.variant != .isometric }
        let isoLegs = items.filter { $0.1.parts.contains(.legs) && $0.0.variant == .isometric }
        let anyLegs = items.contains { $0.1.parts.contains(.legs) }
        let anyUpper = items.contains { item in item.1.parts.contains { part in part.isUpperBody } }
        let jumps = items.filter { $0.1.pattern == .jump }.count
        func make(_ kind: GymSetClass.Kind, _ cls: WorkoutClass, _ category: WorkoutCategory, _ template: WorkoutID,
                  _ window: MatchWindow, _ team: TeamDayRule, weekly: Int, effort: ClosedRange<Int>, log: ActivityKind) -> GymSetClass {
            GymSetClass(kind: kind, workoutClass: cls, category: category, template: template, window: window, teamDay: team,
                        weeklyMax: weekly, targetEffort: effort, logKind: log, regions: regions, includes: includes)
        }
        let hard = MatchWindow(before: 3, after: 3)
        if !hardLegs.isEmpty {
            return jumps * 2 > items.count
                ? make(.plyometrics, .hardNeuromuscular, .plyometrics, .plyometrics, hard, .after, weekly: 2, effort: 5...7, log: .gymStrength)
                : make(.heavyLegs, .hardNeuromuscular, .lowerStrength, .heavyLegs, hard, .afterOrApart, weekly: 2, effort: 7...8,
                       log: .gymStrength)
        }
        if !isoLegs.isEmpty {
            return GymDefaults.isometricLegsAsLowLeg
                ? make(.isometricLegs, .lowLeg, .bodyArea, .calfStrength, MatchWindow(before: 2, after: 2), .yes, weekly: 3, effort: 5...7,
                       log: .gymUpperCore)
                : make(.isometricLegs, .hardNeuromuscular, .lowerStrength, .heavyLegs, hard, .afterOrApart, weekly: 2, effort: 5...7,
                       log: .gymStrength)
        }
        if anyLegs {
            return make(.lightLegs, .lowLeg, .bodyArea, .calfStrength, MatchWindow(before: 2, after: 2), .yes, weekly: 3, effort: 4...6,
                        log: .gymUpperCore)
        }
        if anyUpper || plan.request.part.isUpperBody {
            return make(.upperBody, .lowLeg, .upperBody, .upperBody, MatchWindow(before: 2, after: 1), .yes, weekly: 2, effort: 6...7,
                        log: .gymUpperCore)
        }
        return make(.core, .lowLeg, .core, .loadedTrunk, MatchWindow(before: 2, after: 1), .yes, weekly: 2, effort: 4...6,
                    log: .gymUpperCore)
    }

    /// The set as a library workout for `WorkoutRules.evaluate`: id of its template, class and the rest from content.
    public static func workout(_ plan: GymSetPlan, setClass: GymSetClass? = nil) -> Workout {
        let c = setClass ?? classify(plan)
        let template = WorkoutCatalog.workout(c.template)
        let minutes = estimatedMinutes(plan)
        let steps = plan.exercises.map { item in
            WorkoutStep(item.exercise, sets: item.prescription.sets...item.prescription.sets,
                        reps: item.prescription.reps.map { $0...$0 }, item.prescription.seconds.map { StepWork.seconds($0...$0) },
                        side: item.prescription.perSide ? .perSide : nil, [])
        }
        return Workout(id: c.template, activity: c.kind == .core ? .core : .gym, workoutClass: c.workoutClass, category: c.category,
                       minutes: minutes...minutes, warmUp: [], levels: [steps], coolDown: [], targetEffort: c.targetEffort,
                       weeklyMax: c.weeklyMax, window: c.window, teamDay: c.teamDay, regions: c.regions, equipment: [.gym],
                       sources: template.sources, populations: template.populations, evidence: .d, logKind: c.logKind,
                       isNovelEccentric: c.workoutClass.isHard, restartsAtFirstLevel: false, isBodyArea: false)
    }

    /// Whether the set fits the day `offset` days from today.
    public static func evaluate(_ plan: GymSetPlan, planner: WorkoutPlanner, offset: Int = 0) -> GymVerdict {
        let setClass = classify(plan)
        let workout = workout(plan, setClass: setClass)
        var history = planner.history(offset)
        if setClass.kind == .upperBody {
            // Phase 1 builds one part per set: chest in the morning does not make back in the evening "the same thing twice".
            history.today.removeAll { entry in
                guard let gym = entry.gym, let part = gym.part else { return false }
                return gym.template == .upperBody && part != plan.request.part
            }
        }
        let result = WorkoutRules.evaluate(workout, on: planner.context(offset), progress: planner.progress(workout, offset: offset),
                                           history: history)
        if !result.isAllowed { return GymVerdict(setClass: setClass, availability: result, limitedBy: nil) }
        for item in plan.exercises {
            guard GymDefaults.programmesCountInsideSets, let id = GymCatalog.programme(of: item.exercise) else { continue }
            let own = planner.availability(id, offset: offset)
            if !own.isAllowed { return GymVerdict(setClass: setClass, availability: own, limitedBy: item.exercise) }
        }
        return GymVerdict(setClass: setClass, availability: result, limitedBy: nil)
    }

    /// The nearest later day within two weeks the set fits.
    public static func nextDay(_ plan: GymSetPlan, planner: WorkoutPlanner) -> Date? {
        (1...WorkoutPlanner.horizonDays).lazy.first { evaluate(plan, planner: planner, offset: $0).availability.isAllowed }
            .map { planner.day($0) }
    }

    /// The activity-log entry of a finished session: it counts in load, fatigue, the weekly caps and the hard days.
    /// Class and programmes come from the exercises that have a set, so a skipped Nordic is not a Nordic session.
    public static func logEntry(_ session: GymSessionLog, plan: GymSetPlan) -> ActivityLogEntry {
        let c = classify(plan.keeping(Set(session.exercises.filter { !$0.sets.isEmpty }.map(\.exercise))))
        let planned = plan.exercises.reduce(0) { $0 + $1.prescription.sets }
        let done = session.exercises.reduce(0) { $0 + $1.sets.count }
        return ActivityLogEntry(day: session.date, kind: c.logKind, done: true, minutes: session.minutes, effort: session.effort,
                                gym: GymEntryTag(template: c.template, workoutClass: c.workoutClass, category: c.category,
                                                 includes: c.includes, session: session.id, part: session.request.part),
                                effortEstimated: session.effortEstimated, workShare: GuidedResult.share(done, of: planned))
    }

    /// Minutes for the plan: a warm-up, then every set's work and rest and a minute to set up each exercise (D).
    public static func estimatedMinutes(_ plan: GymSetPlan) -> Int {
        let parts = plan.request.parts
        let warmUp = parts.contains(.legs) || parts.contains(.fullBody) ? 13 * 60 : parts == [.core] ? 3 * 60 : 5 * 60
        let work = plan.exercises.reduce(0) { total, item in
            let p = item.prescription
            let sides = p.perSide ? 2 : 1
            let perSet = (p.reps.map { $0 * 4 } ?? p.seconds ?? (p.meters.map { $0 * 3 / 2 } ?? 30)) * sides
            return total + 60 + p.sets * perSet + max(0, p.sets - 1) * p.restSeconds
        }
        return max(10, Int((Double(warmUp + work) / 60).rounded()))
    }
}
