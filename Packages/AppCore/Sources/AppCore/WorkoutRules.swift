import Foundation

// Which library workouts fit a day (docs/research/algorithms/WORKOUTS.md §3.2–3.5). Every row of the
// decision table is checked and the most restrictive one wins: the match calendar, then the state of
// the player (readiness, residual fatigue and hard-day streak from LOAD.md 3.6 / PLANNING.md R3, the
// weekly load), the sore-region gate and the in-season weekly caps. Thresholds without a study are app
// defaults (evidence D in the research). Product decisions: a low-volume speed session on MD-2, hard intervals after team
// training for players with one team session a week at most, and (4 Dec 2026) the running plan's week (G16), mobility and
// the recovery routines on MD+2 with team training (G18), upper-body sessions counted by day (G15).

/// Why a workout does not fit; the first rule that applies.
public enum WorkoutBlock: Sendable, Hashable {
    /// Marked ill in today's check-in: rest, nothing from the library (as on Today).
    case ill
    case painStop
    /// An emergency answer or a knock to the head in the pain log: no training suggestion at all, not even recovery.
    case painLogStop
    case sore(BodyRegion)
    case matchDay
    case matchTomorrow
    case congested
    case teamAfterMatch
    case dayAfterMatch
    /// Needs this many days before the next match.
    case beforeMatch(needed: Int)
    /// Needs this many days after the last match.
    case afterMatch(needed: Int)
    case notReadyAfterMatch
    case speedLiteNeedsGreen
    case notShortAppearance
    case teamDay
    /// Three or more team sessions a week carry the hard running.
    case teamCarriesIntervals(teamSessions: Int)
    /// Three or more team sessions a week: plyometrics only in a week without lower-body strength (§3.2 D).
    case jumpsAfterStrength(teamSessions: Int)
    case readinessRed
    case readinessOrange
    /// Readiness off on several of the last mornings (PLANNING.md R13): no hard extras for three days, as Today says.
    case readinessTrend
    case shortNight
    case soreLegs
    case restDay(TrainingType)
    case hardStreak(Int)
    case loadHigh
    case oneHardPerDay
    case weeklyLimit(Int)
    /// R11 (20-s all-out runs) only while a preparation plan runs (P18, decided 19 Dec 2026).
    case preparationOnly
    /// The Nordic limit, reached with the Nordic of the FIFA 11+ part 2 counted in (P49, Dec 2026).
    case weeklyLimitElevenPlus(Int)
    /// MD-1: the mobility sets done today used up this many minutes of mobility for the day.
    case dayLimit(Int)
    case newExercise
    case alreadyDone
    /// G16: the running plan's week leaves it out ("Your plan this week …"): a comeback week without intervals, a break's
    /// rest week.
    case planWeek(PlanLibraryLimit)

    /// A sore area is the reason: the screens give no "next possible" day for it.
    public var dependsOnSoreness: Bool {
        switch self {
        case .painStop, .painLogStop, .sore: true
        default: false
        }
    }

    /// Calendar reasons pass by themselves; the others depend on how the player is.
    public var isCalendar: Bool {
        switch self {
        case .matchDay, .matchTomorrow, .congested, .teamAfterMatch, .dayAfterMatch, .beforeMatch, .afterMatch,
             .speedLiteNeedsGreen, .teamDay, .oneHardPerDay, .weeklyLimit, .weeklyLimitElevenPlus, .preparationOnly, .jumpsAfterStrength, .dayLimit, .newExercise, .alreadyDone,
             .planWeek:
            true
        default:
            false
        }
    }
}

public enum WorkoutVariant: String, Sendable, Hashable {
    case standard
    /// R7-lite on MD-2 (product decision; evidence D).
    case speedLite
    /// R6-lite on MD-2: two or three flying runs, the other half of the choice (P17, decided 19 Dec 2026; evidence D).
    case flyingLite
    /// NHE after the build-up: 2 × 5 once a week.
    case maintenance
}

extension WorkoutVariant {
    /// The short MD-2 speed sessions: accelerations (`speedLite`) or flying runs (`flyingLite`).
    public var isMatchMinus2Primer: Bool { self == .speedLite || self == .flyingLite }
}

public enum WorkoutTiming: String, Sendable, Hashable {
    case afterTeam, afterTeamOrApart, afterTeamWithoutSprints
}

public enum WorkoutNote: String, Sendable, Hashable {
    case considerBike, firstSessions
    /// G16: "keep up" and no intervals in this week's plan; the session stays open.
    case keepUpWeek
}

public struct WorkoutPermit: Sendable, Hashable {
    public var variant: WorkoutVariant = .standard
    /// Today at most this long (MD-1 mobility 15, MD-2 easy 30, MD+1 spin 25).
    public var minutesCap: Int?
    /// LOAD.md 3.7: 0.8 after a light-fatigue day, 0.9 with the week well above usual: the shorter day (L14, `trimsSets`).
    public var minutesScale: Double = 1
    public var timing: WorkoutTiming?
    public var notes: [WorkoutNote] = []

    public init() {}

    /// The planned length, after the cap and the scale.
    public func minutes(for workout: Workout) -> ClosedRange<Int> {
        func adjust(_ value: Int) -> Int {
            let scaled = Int((Double(value) * minutesScale).rounded())
            return minutesCap.map { min($0, scaled) } ?? scaled
        }
        if variant.isMatchMinus2Primer { return 20...25 }
        let low = adjust(workout.minutes.lowerBound), high = adjust(workout.minutes.upperBound)
        return min(low, high)...high
    }

    /// L14 (decided 4 Dec 2026): a shorter day (`minutesScale` below 1) also takes one set, or one bout, off each step of a
    /// set-based strength or interval workout (`WorkoutProgression.shorterDayStep`). Recovery and easy workouts keep their
    /// sets; their continuous parts are cut to the minutes (`GuidedPlan.fit`).
    public func trimsSets(_ workout: Workout) -> Bool {
        minutesScale < 1 && ![.recovery, .easy].contains(workout.workoutClass)
    }
}

public enum WorkoutAvailability: Sendable, Hashable {
    case allowed(WorkoutPermit)
    case blocked(WorkoutBlock)

    public var permit: WorkoutPermit? {
        if case .allowed(let permit) = self { return permit }
        return nil
    }

    public var block: WorkoutBlock? {
        if case .blocked(let block) = self { return block }
        return nil
    }

    public var isAllowed: Bool { permit != nil }
}

/// One day as the rules see it.
public struct WorkoutDayContext: Sendable, Hashable {
    public var day: Date
    /// 0 = today. Readiness, sleep, soreness and the streak are only known for today.
    public var offset: Int
    public var daysToMatch: Int?
    public var daysSinceMatch: Int?
    public var teamSession: Bool
    public var teamSessionsPerWeek: Int
    public var readiness: ReadinessLevel
    public var lastNightHours: Double?
    /// The check-in's soreness item, 1–5 with 5 = not sore.
    public var soreness: Int?
    /// The rest-day ceiling (`RestDayCall`): light keeps hard extras out today and tomorrow, recovery
    /// leaves only recovery today.
    public var restCeiling: TrainingType?
    /// Residual fatigue reached the recovery tier today: no hard intervals for the rest of the week.
    public var fatigueRecoveryThisWeek: Bool
    public var hardDayStreak: Int
    /// Hard days in a row from which today is at most light: the player's own limit (`TrainingMemory.limits.light`, 1–3).
    public var hardStreakLimit: Int
    /// The last 7 days against the usual (A7/U7), for days of the current week.
    public var loadRatio: Double?
    /// The last two weeks were well below the usual: one more conditioning extra (LOAD.md 3.7).
    public var lowLoadTwoWeeks: Bool
    /// The last match was a short appearance (< 45 min or < half the usual match load).
    public var shortAppearance: Bool
    /// Current pain per region, 0–10.
    public var pain: [BodyRegion: Int]
    /// Marked ill in today's check-in (today only): rest.
    public var ill = false
    /// The day falls in the three days without hard extras after a run of off mornings (PLANNING.md R13).
    public var readinessTrend = false
    /// The day falls in a running preparation (pre-season) plan: R11 is offered only then.
    public var inPreparation = false
    /// G16: what the running plan's week leaves out on this day (`WorkoutPlanner.planWeeks`), or `.keepUp` today.
    public var planLimit: PlanLibraryLimit?

    public init(day: Date, offset: Int = 0, daysToMatch: Int?, daysSinceMatch: Int?, teamSession: Bool = false,
                teamSessionsPerWeek: Int = 2, readiness: ReadinessLevel = .green, lastNightHours: Double? = nil,
                soreness: Int? = nil, restCeiling: TrainingType? = nil, fatigueRecoveryThisWeek: Bool = false,
                hardDayStreak: Int = 0, hardStreakLimit: Int = StreakLimits.typical.light, loadRatio: Double? = nil,
                lowLoadTwoWeeks: Bool = false, shortAppearance: Bool = false, pain: [BodyRegion: Int] = [:]) {
        self.day = day
        self.offset = offset
        self.daysToMatch = daysToMatch
        self.daysSinceMatch = daysSinceMatch
        self.teamSession = teamSession
        self.teamSessionsPerWeek = teamSessionsPerWeek
        self.readiness = readiness
        self.lastNightHours = lastNightHours
        self.soreness = soreness
        self.restCeiling = restCeiling
        self.fatigueRecoveryThisWeek = fatigueRecoveryThisWeek
        self.hardDayStreak = hardDayStreak
        self.hardStreakLimit = hardStreakLimit
        self.loadRatio = loadRatio
        self.lowLoadTwoWeeks = lowLoadTwoWeeks
        self.shortAppearance = shortAppearance
        self.pain = pain
    }

    /// Some region at 4/10 or more: recovery only, and "see a professional if it persists".
    public var painStop: Bool { pain.values.contains { $0 >= WorkoutRules.painStopLevel } }

    /// Every area at the stop level: the pain log's way of saying "no suggestions at all" (emergency, head knock).
    public var painBlocksAll: Bool { BodyRegion.allCases.allSatisfy { (pain[$0] ?? 0) >= WorkoutRules.painStopLevel } }

    public var soreRegions: [BodyRegion] { BodyRegion.allCases.filter { (pain[$0] ?? 0) >= 1 } }

    /// "MD-3", "MD+1" for the screens.
    public var matchDayCode: String? { ActivitySuggester.code(to: daysToMatch, since: daysSinceMatch) }
}

/// What the player has done that counts against the rules for a day.
public struct WorkoutHistory: Sendable {
    /// Done extras in the day's calendar week, the day itself included; short mobility sets and breathing stay out
    /// (`ActivityLogEntry.countsTowardWeeklyLimits`).
    public var week: [ActivityLogEntry]
    /// Done extras on the day itself.
    public var today: [ActivityLogEntry]
    /// Done extras in the 24 hours before the day (yesterday and today).
    public var lastDay: [ActivityLogEntry]
    /// The phase of the NHE and Copenhagen done on the day, which sets their class (§4.1).
    public var phases: [WorkoutID: WorkoutPhase]
    /// G15 (decided 4 Dec 2026): days of the day's calendar week before the day itself with an upper-body session. Two
    /// parts on one day are one session, and another part on a day that has one joins it. Set by `WorkoutPlanner.history`;
    /// `nil` (a history built by hand) counts every logged upper-body session.
    public var upperBodyDaysBefore: Int?
    /// P49 (decided 19 Dec 2026): days of the day's calendar week, up to the day itself, with the FIFA 11+ part 2 done
    /// (a full session or part 2 after training); its exercise 9 is the Nordic, so each day counts as one Nordic
    /// against the same weekly limit as the library card and a gym set. Set by `WorkoutPlanner.history`.
    public var elevenPlusNordic = 0
    /// The day is inside a strength block for a player without a strength base (`StrengthBlock`): two lower-body
    /// strength sessions a week with two team sessions. Set by `WorkoutPlanner.history`.
    public var strengthBlock = false

    public init(week: [ActivityLogEntry] = [], today: [ActivityLogEntry] = [], lastDay: [ActivityLogEntry] = [],
                phases: [WorkoutID: WorkoutPhase] = [:], upperBodyDaysBefore: Int? = nil) {
        self.week = week
        self.today = today
        self.lastDay = lastDay
        self.phases = phases
        self.upperBodyDaysBefore = upperBodyDaysBefore
    }

    /// The history without the day's crashed or abandoned watch attempts (`isWatchAttempt`) at what is being started again: the
    /// new run replaces the entry, so it uses up no cap, no hard session of the day and no minutes. Everything else still
    /// counts them.
    func withoutAttempts(where same: (ActivityLogEntry) -> Bool) -> WorkoutHistory {
        let attempts = today.filter { $0.isWatchAttempt && same($0) }
        guard !attempts.isEmpty else { return self }
        var history = self
        history.week.removeAll(where: attempts.contains)
        history.today.removeAll(where: attempts.contains)
        history.lastDay.removeAll(where: attempts.contains)
        return history
    }

    /// A logged entry's category: from its workout, a gym set's own, or from the old activity kinds.
    static func category(_ entry: ActivityLogEntry) -> WorkoutCategory {
        if entry.workout == .ownRun { return isHardRun(entry) ? .hardMetabolic : .easy }
        if let workout = entry.workout { return WorkoutCatalog.workout(workout).category }
        if let gym = entry.gym { return gym.category }
        if isHardHealthRun(entry) { return .hardMetabolic }
        switch entry.kind {
        case .gymStrength: return .lowerStrength
        case .intervals: return .hardMetabolic
        case .gymUpperCore: return .upperBody
        case .easyRun: return .easy
        case .swimming, .cycling, .mobility: return .recovery
        }
    }

    static func isHard(_ entry: ActivityLogEntry) -> Bool {
        if entry.workout == .ownRun { return isHardRun(entry) }
        if let workout = entry.workout { return WorkoutCatalog.workout(workout).workoutClass.isHard }
        if let gym = entry.gym { return gym.workoutClass.isHard }
        return entry.kind == .gymStrength || entry.kind == .intervals || isHardHealthRun(entry)
    }

    private static func isHardHealthRun(_ entry: ActivityLogEntry) -> Bool {
        entry.healthRun != nil && isHardRun(entry)
    }

    /// A run with no class of its own (from Health, or the player's own) is hard by its effort.
    private static func isHardRun(_ entry: ActivityLogEntry) -> Bool { (entry.effort ?? 0) >= HealthRunLoad.hardEffort }

    /// Like `isHard`, with the class of the phase the workout was in: NHE maintenance is low leg cost.
    func countsAsHard(_ entry: ActivityLogEntry) -> Bool {
        guard let id = entry.workout, let phase = phases[id] else { return Self.isHard(entry) }
        return WorkoutRules.effective(WorkoutCatalog.workout(id), phase: phase).0.isHard
    }

    /// A gym set with the Nordic or Copenhagen inside counts against that programme's cap too.
    func count(_ category: WorkoutCategory) -> Int {
        week.filter { entry in
            Self.category(entry) == category
                || entry.gym?.includes.contains { WorkoutCatalog.workout($0).category == category } == true
                || category == .copenhagen && entry.home?.copenhagen == true
        }.count
    }

    /// Logged as the programme, or a gym set or home session with its exercise inside.
    static func counts(_ entry: ActivityLogEntry, as id: WorkoutID) -> Bool {
        entry.counts(as: id) || id == .copenhagen && entry.home?.copenhagen == true
    }
    func count(_ id: WorkoutID) -> Int { week.filter { $0.counts(as: id) }.count }

    /// Minutes of the mobility and yoga sets done on the day (MD-1 shares 15 min between them and M1).
    var mobilitySetMinutesToday: Int { today.filter { $0.mobility != nil }.reduce(0) { $0 + ($1.minutes ?? 0) } }
}

public enum WorkoutRules {
    /// WORKOUTS.md §3.3: any region at 4/10 or more stops everything but recovery.
    public static let painStopLevel = PainGuard.stopAbove + 1
    /// Easy extras on MD-2 stay at 30 minutes or less (§3.2 A).
    public static let matchMinus2EasyMinutes = 30
    public static let matchMinus1MobilityMinutes = 15
    /// The shortest a capped extra gets (`GuidedPlan.fit`); with less left of a day's limit it waits.
    public static let shortestCappedMinutes = 5
    public static let dayAfterMatchSpinMinutes = 25
    public static let lightFatigueScale = 0.8
    public static let highLoadScale = 0.9
    /// Readiness soreness item at or below this counts as sore legs (§3.2 B).
    public static let soreLegsItem = 2
    /// Recovery extras a week in total (§3.2 D); each also keeps its own `weeklyMax`.
    public static let recoveryWeeklyMax = 3
    /// The recovery options left when something hurts at 4/10 or more.
    public static let painStopOptions: [WorkoutID] = [.mobility, .easySpin, .easySwim]
    /// G18 (decided 4 Dec 2026): two days after a match with team training only these fit: M1 and the recovery routines B1
    /// and B4, light on the legs, as the mobility and yoga sets on the same screen.
    public static let teamAfterMatchOptions: Set<WorkoutID> = [.mobility, .ankleBalance, .backTrunk]
    /// The MD-2 flying runs are flat out, so they wait until the player is past R6's first level, which is still run at
    /// 90-95 % (index into `Workout.levels`; the app's caution, D).
    public static let flyingLiteMinLevel = 1

    /// The class and match window after the build-up phase is taken into account (§4.1: NHE build-up is
    /// hard on the legs, its maintenance is not; Copenhagen's first two weeks keep 3 days to matches).
    public static func effective(_ workout: Workout, phase: WorkoutPhase) -> (WorkoutClass, MatchWindow) {
        switch (workout.id, phase) {
        case (.nordic, .maintenance): (.lowLeg, MatchWindow(before: 2, after: 2))
        case (.copenhagen, .buildUp): (.lowLeg, MatchWindow(before: 3, after: 3))
        default: (workout.workoutClass, workout.window)
        }
    }

    /// The whole watch plan of the workout, in minutes (M1 on MD-1).
    static func mobilityPlanMinutes(_ workout: Workout, progress: WorkoutProgress) -> Int {
        GuidedPlanner.plan(workout, progress: progress, permit: nil, anchors: WorkoutAnchors(maxHeartRate: nil),
                           id: UUID(uuidString: "00000000-0000-0000-0000-000000000000")!, created: .distantPast).plannedMinutes
    }

    /// WORKOUTS.md §3.2 D, in-season, with T team sessions a week.
    public static func weeklyCap(_ workout: Workout, teamSessions t: Int, goal: WorkoutGoal?, phase: WorkoutPhase,
                                 lowLoadTwoWeeks: Bool, history: WorkoutHistory) -> Int {
        let extra = lowLoadTwoWeeks ? 1 : 0
        switch workout.category {
        case .lowerStrength: return t <= 1 ? 2 : t == 2 ? (goal == .legStrength || history.strengthBlock ? 2 : 1) : 1
        case .hardMetabolic: return (t <= 1 ? 2 : t == 2 ? 1 : 0) + extra
        case .plyometrics: return t <= 1 ? 2 : t == 2 ? 1 : (history.count(.lowerStrength) == 0 ? 1 : 0)
        case .sprints: return t <= 1 ? 2 : 1
        case .nordic, .copenhagen: return phase == .buildUp ? 2 : 1
        case .upperBody: return t <= 1 ? 2 : 1
        case .easy: return workout.weeklyMax + extra
        case .recovery: return recoveryWeeklyMax
        case .core, .topUp, .bodyArea: return workout.weeklyMax
        }
    }

    /// How many done entries count against the cap.
    static func used(_ workout: Workout, history: WorkoutHistory) -> Int {
        switch workout.category {
        case .core, .easy, .topUp: history.count(workout.id)
        // A home strength session of the card's area counts as one of the card's.
        case .bodyArea: history.count(workout.id)
            + history.week.filter { entry in HomeStrength.area(of: workout.id).map { entry.home?.areas.contains($0) == true } == true }.count
        case .recovery: history.count(.recovery)
        // G15: by day; a part on a day that already has an upper-body session joins it.
        case .upperBody: history.upperBodyDaysBefore ?? history.count(WorkoutCategory.upperBody)
        case .nordic: history.count(WorkoutCategory.nordic) + history.elevenPlusNordic
        default: history.count(workout.category)
        }
    }

    // swiftlint:disable:next cyclomatic_complexity
    public static func evaluate(_ workout: Workout, on c: WorkoutDayContext, goal: WorkoutGoal? = nil,
                                progress: WorkoutProgress = .fresh, history: WorkoutHistory = WorkoutHistory()) -> WorkoutAvailability {
        let history = history.withoutAttempts { $0.counts(as: workout.id) }
        let (cls, window) = effective(workout, phase: progress.phase)
        let to = c.daysToMatch, since = c.daysSinceMatch
        var permit = WorkoutPermit()
        if progress.phase == .maintenance && workout.id == .nordic { permit.variant = .maintenance }

        // C. Sore regions first: safety wins over everything (§3.3).
        let sore = Set(c.soreRegions)
        if c.painBlocksAll { return .blocked(.painLogStop) }
        if c.painStop {
            guard painStopOptions.contains(workout.id), workout.regions.isDisjoint(with: sore) else {
                return .blocked(.painStop)
            }
        } else if let region = BodyRegion.allCases.first(where: { sore.contains($0) && workout.regions.contains($0) }) {
            return .blocked(.sore(region))
        }
        // V8: only general exercises. These two are left out, with the same neutral line as any other sore area.
        if sore.contains(.groin) && [.easySwim, .swimIntervals].contains(workout.id) { return .blocked(c.painStop ? .painStop : .sore(.groin)) }
        if sore.contains(.knee) && workout.id == .copenhagen { return .blocked(c.painStop ? .painStop : .sore(.knee)) }

        // Ill today: rest, as the day advice says; nothing from the library, not even a recovery spin.
        if c.offset == 0 && c.ill { return .blocked(.ill) }

        // A. Match calendar.
        if to == 0 || since == 0 { return .blocked(.matchDay) }
        if to == 1 {
            guard workout.id == .mobility else { return .blocked(.matchTomorrow) }
            let left = matchMinus1MobilityMinutes - history.mobilitySetMinutesToday
            // The plan has no continuous part to cut (`GuidedPlan.fit`), so M1 runs whole or waits.
            guard left >= mobilityPlanMinutes(workout, progress: progress) else {
                return .blocked(.dayLimit(matchMinus1MobilityMinutes))
            }
            permit.minutesCap = left
        }
        if let to, let since, to + since <= DayPlanner.congestedMatchDays, ![.recovery, .lowLeg].contains(cls) {
            return .blocked(.congested)
        }
        if since == 2 && c.teamSession && !teamAfterMatchOptions.contains(workout.id) { return .blocked(.teamAfterMatch) }
        if since == 1 {
            if cls == .topUp {
                guard c.shortAppearance else { return .blocked(.notShortAppearance) }
            } else if cls != .recovery {
                return .blocked(.dayAfterMatch)
            }
            if workout.id == .easySpin { permit.minutesCap = dayAfterMatchSpinMinutes }
        }
        if since == 2 {
            if cls == .topUp {
                guard c.shortAppearance else { return .blocked(.notShortAppearance) }
            } else if ![.recovery, .lowLeg].contains(cls) {
                return .blocked(.afterMatch(needed: max(3, window.after)))
            }
        }
        if cls == .topUp && !(c.shortAppearance && (1...2).contains(since ?? 0)) { return .blocked(.notShortAppearance) }
        var speedLite = false
        if to == 2 {
            if workout.id == .acceleration || (workout.id == .maxSpeed && progress.level >= flyingLiteMinLevel) {
                // A later day's readiness is not known yet: it fits if that morning turns out green.
                let morningOK = c.offset == 0 ? c.readiness == .green : ![.orange, .red].contains(c.readiness)
                guard morningOK, (since ?? 99) >= 3 else { return .blocked(.speedLiteNeedsGreen) }
                speedLite = true
                permit.variant = workout.id == .acceleration ? .speedLite : .flyingLite
            } else if cls.isHard {
                return .blocked(.beforeMatch(needed: max(3, window.before)))
            } else if cls == .easy {
                permit.minutesCap = matchMinus2EasyMinutes
            }
        }
        // §3.2 A: MD+3 takes hard work only with readiness green; unknown today is not green. Later days are not
        // known yet, so "the nearest day it fits" counts them as fitting if that morning turns out green.
        let notGreen = c.offset == 0 ? c.readiness != .green : [.orange, .red].contains(c.readiness)
        if since == 3 && cls.isHard && (notGreen || (c.soreness ?? 5) <= soreLegsItem) {
            return .blocked(.notReadyAfterMatch)
        }
        if let to, to < window.before, !speedLite { return .blocked(.beforeMatch(needed: window.before)) }
        if let since, since < window.after { return .blocked(.afterMatch(needed: window.after)) }

        // Team-training day (§3.2 B, §4.1, product decision 2).
        if c.teamSession {
            switch workout.teamDay {
            case .no:
                return .blocked(.teamDay)
            case .afterIfSingleTeamWeek:
                guard c.teamSessionsPerWeek <= 1 else {
                    return .blocked(c.teamSessionsPerWeek >= 3 ? .teamCarriesIntervals(teamSessions: c.teamSessionsPerWeek) : .teamDay)
                }
                guard (to ?? 99) >= 3, (since ?? 99) >= 3 else { return .blocked(.beforeMatch(needed: 3)) }
                permit.timing = .afterTeam
            case .after: permit.timing = .afterTeam
            case .afterOrApart: permit.timing = .afterTeamOrApart
            case .afterWithoutTeamSprints: permit.timing = .afterTeamWithoutSprints
            case .yes: break
            }
        }

        // A2. G16: what the running plan's week leaves out (a comeback week without intervals, a break's rest week); keeping
        // up, only a note.
        if let limit = c.planLimit, limit.applies(to: workout, hard: cls.isHard || speedLite) {
            guard limit == .keepUp else { return .blocked(.planWeek(limit)) }
            permit.notes.append(.keepUpWeek)
        }

        // B. State overlays (readiness and fatigue are known for today only).
        let hardLike = cls.isHard || speedLite
        if c.readiness == .red && cls != .recovery { return .blocked(.readinessRed) }
        if hardLike {
            if c.readiness == .orange { return .blocked(.readinessOrange) }
            if c.readinessTrend { return .blocked(.readinessTrend) }
            if let hours = c.lastNightHours, ReadinessCalculator.isShortNight(hours) { return .blocked(.shortNight) }
            if let soreness = c.soreness, soreness <= soreLegsItem { return .blocked(.soreLegs) }
        }
        if c.offset == 0 && c.restCeiling == .recovery && cls != .recovery { return .blocked(.restDay(.recovery)) }
        if c.restCeiling != nil && c.offset <= 1 {
            if hardLike { return .blocked(.restDay(.light)) }
            permit.minutesScale = min(permit.minutesScale, lightFatigueScale)
        }
        // This week (§3.2 B): no intervals, strength at most once, no jumps or sprints; the one strength session stays.
        let maintenanceStrength = workout.category == .lowerStrength && history.count(.lowerStrength) == 0
        if c.fatigueRecoveryThisWeek && hardLike && !maintenanceStrength { return .blocked(.restDay(.recovery)) }
        if c.offset == 0 && hardLike && c.hardDayStreak >= c.hardStreakLimit { return .blocked(.hardStreak(c.hardDayStreak)) }
        if LoadTrend.isWellAbove(ratio: c.loadRatio) {
            // The weekly strength session stays: one a week is the maintenance dose (Rønnestad 2011).
            if hardLike && !maintenanceStrength { return .blocked(.loadHigh) }
            permit.minutesScale = min(permit.minutesScale, highLoadScale)
        }

        if workout.id == .sprintEndurance && !c.inPreparation { return .blocked(.preparationOnly) }

        // D. One hard extra on MD-3, weekly caps, new eccentric work, the same workout twice.
        if to == 3 && hardLike && history.today.contains(where: history.countsAsHard) { return .blocked(.oneHardPerDay) }
        let cap = weeklyCap(workout, teamSessions: c.teamSessionsPerWeek, goal: goal, phase: progress.phase,
                            lowLoadTwoWeeks: c.lowLoadTwoWeeks, history: history)
        if cap == 0 && workout.category == .hardMetabolic { return .blocked(.teamCarriesIntervals(teamSessions: c.teamSessionsPerWeek)) }
        if cap == 0 && workout.category == .plyometrics { return .blocked(.jumpsAfterStrength(teamSessions: c.teamSessionsPerWeek)) }
        let usedCount = used(workout, history: history)
        if usedCount >= cap {
            return .blocked(workout.category == .nordic && history.elevenPlusNordic > 0 ? .weeklyLimitElevenPlus(usedCount) : .weeklyLimit(usedCount))
        }
        if workout.category == .recovery, history.count(workout.id) >= workout.weeklyMax {
            return .blocked(.weeklyLimit(history.count(workout.id)))
        }
        // R11 once a week whatever the cap of the hard conditioning sessions is (the app's choice, D).
        if workout.id == .sprintEndurance, history.count(workout.id) >= workout.weeklyMax {
            return .blocked(.weeklyLimit(history.count(workout.id)))
        }
        if workout.isNovelEccentric && progress.exposures < 2 {
            if (to ?? 99) < 4 { return .blocked(.newExercise) }
            permit.notes.append(.firstSessions)
        }
        if history.today.contains(where: { $0.counts(as: workout.id) }) { return .blocked(.alreadyDone) }
        if workout.activity == .running && hardLike && history.lastDay.contains(where: { WorkoutHistory.category($0) == .lowerStrength }) {
            permit.notes.append(.considerBike)
        }
        return .allowed(permit)
    }
}

/// Today's planner input: the match calendar, the team week, the player's state and the log.
public struct WorkoutPlanner: Sendable {
    public var today: Date
    public var calendar: Calendar
    public var matchDays: Set<Date>
    public var schedule: WeeklySchedule
    public var readiness: ReadinessLevel
    public var lastNightHours: Double?
    public var soreness: Int?
    public var restCeiling: TrainingType?
    public var fatigueLevel: FatigueLevel
    /// The highest level a morning of this week reached so far (`TrainingMemory.fatigueWeekPeak`); a recovery level holds the week rules to the week's end.
    public var fatigueWeekPeak: FatigueLevel = .none
    public var hardDayStreak: Int
    /// The player's own light limit of hard days in a row, as the day advice uses it.
    public var hardStreakLimit: Int
    public var loadRatio: Double?
    public var lowLoadTwoWeeks: Bool
    public var lastMatch: MatchExposure?
    public var pain: [BodyRegion: Int]
    public var log: [ActivityLogEntry]
    /// Mornings with red readiness, for the progression gate.
    public var redMornings: Set<Date>
    /// Marked ill in today's check-in (`Readiness.ill`): today rests.
    public var ill = false
    /// Hard extras stay out for this many days from today after a run of off mornings (`TrainingAdjustment.hardExtrasOffDays`),
    /// as the day advice and the week plan say.
    public var hardExtrasOffDays = 0
    /// G16: the running plan's weeks that keep workouts out of the library (`PlanSnapshot.libraryWeeks`).
    public var planWeeks: [PlanLibraryWeek] = []
    /// G16: "keep up" and no intervals in this week's plan (`PlanLibraryLimit.keepUpWithoutIntervals`): today's interval and
    /// sprint pages say so.
    public var keepUpWithoutIntervals = false
    /// Days with the FIFA 11+ part 2 done (full sessions, the team's and part 2 after training): each is a Nordic for the
    /// Nordic limit. The 11+ has no Copenhagen.
    public var elevenPlusDays: [Date] = []
    /// The weeks of a running preparation (pre-season) plan (`PlanSnapshot.preparationWeeks`).
    public var preparationWeeks: [DateInterval] = []

    public init(today: Date, calendar: Calendar, matchDays: Set<Date>, schedule: WeeklySchedule,
                readiness: ReadinessLevel = .unknown, lastNightHours: Double? = nil, soreness: Int? = nil,
                restCeiling: TrainingType? = nil, fatigueLevel: FatigueLevel = .none, hardDayStreak: Int = 0,
                hardStreakLimit: Int = StreakLimits.typical.light, loadRatio: Double? = nil, lowLoadTwoWeeks: Bool = false,
                lastMatch: MatchExposure? = nil, pain: [BodyRegion: Int] = [:], log: [ActivityLogEntry] = [],
                redMornings: Set<Date> = []) {
        self.today = today
        self.calendar = calendar
        self.matchDays = Set(matchDays.map { calendar.startOfDay(for: $0) })
        self.schedule = schedule
        self.readiness = readiness
        self.lastNightHours = lastNightHours
        self.soreness = soreness
        self.restCeiling = restCeiling
        self.fatigueLevel = fatigueLevel
        self.hardDayStreak = hardDayStreak
        self.hardStreakLimit = hardStreakLimit
        self.loadRatio = loadRatio
        self.lowLoadTwoWeeks = lowLoadTwoWeeks
        self.lastMatch = lastMatch
        self.pain = pain
        self.log = log
        self.redMornings = redMornings
    }

    /// The same match days the weekly suggester uses: fixtures, recorded matches and the manual date.
    public static func matchDays(_ context: ActivityPlanContext, calendar: Calendar) -> Set<Date> {
        ActivitySuggester.matchDays(context, calendar: calendar)
    }

    /// How far ahead the screens look for "the nearest day it fits".
    public static let horizonDays = 14

    var startOfToday: Date { calendar.startOfDay(for: today) }

    func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: startOfToday) ?? startOfToday }

    private func gap(_ from: Date, _ to: Date) -> Int? {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day
    }

    private var weekCalendar: Calendar { Trends.weekCalendar(timeZone: calendar.timeZone) }

    private func sameWeek(_ a: Date, _ b: Date) -> Bool { weekCalendar.isDate(a, equalTo: b, toGranularity: .weekOfYear) }

    public func context(_ offset: Int) -> WorkoutDayContext {
        let date = day(offset)
        let next = matchDays.filter { $0 >= date }.min()
        let last = matchDays.filter { $0 < date }.max()
        let to = next.flatMap { gap(date, $0) }
        let since = last.flatMap { gap($0, date) }
        let team = to != 0 && !schedule.sessions(on: date, calendar: calendar).isEmpty
        let short = lastMatch.map { match in
            match.isShortAppearance && last.map { calendar.isDate($0, inSameDayAs: match.day) } == true
        } ?? false
        let thisWeek = sameWeek(date, startOfToday)
        var context = WorkoutDayContext(
            day: date, offset: offset, daysToMatch: to, daysSinceMatch: since, teamSession: team,
            teamSessionsPerWeek: schedule.perWeek, readiness: offset == 0 ? readiness : .unknown,
            lastNightHours: offset == 0 ? lastNightHours : nil, soreness: offset == 0 ? soreness : nil,
            restCeiling: offset <= 1 ? restCeiling : nil,
            fatigueRecoveryThisWeek: thisWeek && max(fatigueLevel, fatigueWeekPeak) == .recovery,
            hardDayStreak: offset == 0 ? hardDayStreak : 0, hardStreakLimit: hardStreakLimit, loadRatio: thisWeek ? loadRatio : nil,
            lowLoadTwoWeeks: thisWeek && lowLoadTwoWeeks, shortAppearance: short, pain: pain)
        context.ill = offset == 0 && ill
        context.readinessTrend = offset < hardExtrasOffDays
        context.inPreparation = preparationWeeks.contains { date >= $0.start && date < $0.end }
        context.planLimit = planWeeks.first { $0.contains(date) }?.limit ?? (offset == 0 && keepUpWithoutIntervals ? .keepUp : nil)
        return context
    }

    public func history(_ offset: Int) -> WorkoutHistory {
        let date = day(offset)
        let done = log.filter { $0.done && $0.usesUpLimits }
        let yesterday = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        let today = done.filter { calendar.isDate($0.day(in: calendar), inSameDayAs: date) }
        var phases: [WorkoutID: WorkoutPhase] = [:]
        for id in [WorkoutID.nordic, .copenhagen] where today.contains(where: { $0.counts(as: id) }) {
            phases[id] = progress(WorkoutCatalog.workout(id), offset: offset).phase
        }
        let week = done.filter { sameWeek($0.day(in: calendar), date) && calendar.startOfDay(for: $0.day(in: calendar)) <= date && $0.countsTowardWeeklyLimits }
        let upperBodyDays = Set(week.filter { WorkoutHistory.category($0) == .upperBody }.map { calendar.startOfDay(for: $0.day(in: calendar)) })
        let elevenPlus = Set(elevenPlusDays.map { calendar.startOfDay(for: $0) }).filter { sameWeek($0, date) && $0 <= date }.count
        var history = WorkoutHistory(
            week: week,
            today: today,
            lastDay: done.filter { calendar.isDate($0.day(in: calendar), inSameDayAs: date) || calendar.isDate($0.day(in: calendar), inSameDayAs: yesterday) },
            phases: phases,
            upperBodyDaysBefore: upperBodyDays.filter { $0 < date }.count)
        history.elevenPlusNordic = elevenPlus
        history.strengthBlock = StrengthBlock.isActive(log: log, on: date, calendar: calendar)
        return history
    }

    public func progress(_ workout: Workout, offset: Int = 0) -> WorkoutProgress {
        WorkoutProgression.progress(workout, log: log.filter { calendar.startOfDay(for: $0.day(in: calendar)) < day(offset) || offset == 0 },
                                    on: day(offset), pain: pain, redMornings: redMornings, calendar: calendar)
    }

    public func availability(_ id: WorkoutID, goal: WorkoutGoal? = nil, offset: Int = 0) -> WorkoutAvailability {
        let workout = WorkoutCatalog.workout(id)
        return WorkoutRules.evaluate(workout, on: context(offset), goal: goal, progress: progress(workout, offset: offset),
                                     history: history(offset))
    }

    /// The nearest later day within two weeks that the workout fits, from the calendar and the log.
    public func nextDay(_ id: WorkoutID, goal: WorkoutGoal? = nil) -> Date? {
        (1...Self.horizonDays).lazy.first { availability(id, goal: goal, offset: $0).isAllowed }.map(day)
    }

    /// Candidate workouts for a goal, ordered by WORKOUTS.md §3.5: allowed first in menu order, then
    /// the rest with their reason and the nearest day they fit.
    public func options(_ goal: WorkoutGoal) -> [WorkoutOption] {
        var order = goal.workouts
        if goal == .legStrength && schedule.perWeek >= 2 { order = [.minimalLegs, .heavyLegs] }
        let candidates = order.map { id in
            let workout = WorkoutCatalog.workout(id)
            let result = availability(id, goal: goal)
            return WorkoutOption(workout: workout, availability: result,
                                 nextDay: result.isAllowed ? nil : nextDay(id, goal: goal),
                                 progress: progress(workout))
        }
        return candidates.filter(\.availability.isAllowed) + candidates.filter { !$0.availability.isAllowed }
    }

    public func status(_ goal: WorkoutGoal) -> GoalStatus {
        let candidates = options(goal)
        let allowed = candidates.filter(\.availability.isAllowed)
        guard allowed.isEmpty else { return GoalStatus(goal: goal, options: candidates, block: nil, nextDay: nil, alternatives: []) }
        let nearest = candidates.compactMap(\.nextDay).min()
        let lead = candidates.first { $0.nextDay == nearest && nearest != nil } ?? candidates.first
        return GoalStatus(goal: goal, options: candidates, block: lead?.availability.block, nextDay: nearest,
                          alternatives: alternatives(for: goal.activity))
    }

    /// "Offers the nearest allowed item" (§3.4): easy work of the same activity first, then spin, core, mobility.
    public func alternatives(for activity: WorkoutActivity) -> [WorkoutID] {
        let sameActivity = WorkoutCatalog.all.filter { $0.activity == activity && !$0.isBodyArea && !$0.workoutClass.isHard }.map(\.id)
        let fallback: [WorkoutID] = [.easySpin, .coreCircuit, .easySwim, .mobility]
        var seen = Set<WorkoutID>()
        return (sameActivity + fallback).filter { seen.insert($0).inserted && availability($0).isAllowed }.prefix(2).map { $0 }
    }

    public func status(_ activity: WorkoutActivity) -> ActivityStatus {
        let ids = activity.goals.flatMap(\.workouts)
        if ids.contains(where: { fitsHardToday($0) }) { return .open }
        return ids.contains { availability($0).isAllowed } ? .easyOnly : .closed
    }

    /// Allowed today as a hard session: hard in its current phase (NHE maintenance is not), and not the short MD-2
    /// speed primer. The activity rows and the line under the headline both use it, so they never disagree.
    public func fitsHardToday(_ id: WorkoutID) -> Bool {
        let workout = WorkoutCatalog.workout(id)
        guard let permit = availability(id).permit, !permit.variant.isMatchMinus2Primer else { return false }
        return WorkoutRules.effective(workout, phase: progress(workout).phase).0.isHard
    }

    /// Some library workout fits today, easy or hard.
    public var anythingFitsToday: Bool {
        WorkoutCatalog.all.contains { availability($0.id).isAllowed }
    }

    /// The most informative reason hard extras are out today, when they are.
    public var hardBlockToday: WorkoutBlock? {
        guard !WorkoutCatalog.all.contains(where: { fitsHardToday($0.id) }) else { return nil }
        let probes: [WorkoutID] = [.fourByFour, .heavyLegs, .plyometrics, .maxSpeed, .bikeFourByFour]
        let blocks = probes.compactMap { availability($0).block }
        return blocks.first { !$0.isCalendar || [.matchDay, .matchTomorrow, .congested, .teamAfterMatch, .dayAfterMatch].contains($0) }
            ?? blocks.first
    }

    /// The weekly cap the rules apply to the workout today, for "Up to 2× a week" on its page: it follows the team
    /// sessions, the goal, the build-up phase and the weeks under the usual load (§3.2 D).
    public func weeklyCap(_ id: WorkoutID, goal: WorkoutGoal? = nil) -> Int {
        let workout = WorkoutCatalog.workout(id)
        let cap = WorkoutRules.weeklyCap(workout, teamSessions: schedule.perWeek, goal: goal, phase: progress(workout).phase,
                                         lowLoadTwoWeeks: context(0).lowLoadTwoWeeks, history: history(0))
        return workout.category == .recovery ? min(cap, workout.weeklyMax) : cap
    }
}

public struct WorkoutOption: Sendable, Identifiable {
    public var workout: Workout
    public var availability: WorkoutAvailability
    public var nextDay: Date?
    public var progress: WorkoutProgress

    public var id: WorkoutID { workout.id }
}

public struct GoalStatus: Sendable {
    public var goal: WorkoutGoal
    public var options: [WorkoutOption]
    /// Why nothing of this goal fits today; `nil` when something does.
    public var block: WorkoutBlock?
    public var nextDay: Date?
    public var alternatives: [WorkoutID]

    public var isAllowed: Bool { block == nil }
}

public enum ActivityStatus: String, Sendable, Hashable {
    /// Hard sessions fit too.
    case open
    case easyOnly
    case closed
}
