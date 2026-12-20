import Foundation

// Personal intensity for a workout (docs/research/algorithms/WORKOUTS.md §5): heart-rate ranges from the
// player's max HR, run distances from VIFT (never from MAS = VIFT − 2), effort and reps in reserve
// otherwise, and every text a detail screen shows.

/// What the app knows to personalise the numbers.
public struct WorkoutAnchors: Sendable, Hashable {
    public var maxHeartRate: Double?
    /// Where `maxHeartRate` came from (`AppSettings.maxHeartRateBasis`); the note under the numbers names it.
    public var maxHeartRateBasis: MaxHeartRateBasis
    /// The latest plausible 30-15 IFT result (`latestVIFT`).
    public var viftKmh: Double?
    /// When that test was run (`latestVIFTTest`).
    public var viftDate: Date?
    /// G17 (decided 4 Dec 2026): that test is older than 12 weeks (`isOld`). Its distances still apply; the page and the
    /// watch show its date and "repeat the test".
    public var viftOld: Bool

    public init(maxHeartRate: Double?, maxHeartRateBasis: MaxHeartRateBasis = .ageEstimate, viftKmh: Double? = nil,
                viftDate: Date? = nil, viftOld: Bool = false) {
        self.maxHeartRate = maxHeartRate
        self.maxHeartRateBasis = maxHeartRateBasis
        self.viftKmh = viftKmh
        self.viftDate = viftDate
        self.viftOld = viftOld
    }

    /// The VIFT of the latest 30-15 IFT that is not a failed test: under `PersonalSpeeds.minimumPlausibleViftKmh`
    /// the speed zones ignore a result too, and its distances would be a jog.
    public static func latestVIFT(_ summaries: [SessionSummary]) -> Double? { latestVIFTTest(summaries)?.kmh }

    /// `latestVIFT` with the test's start.
    public static func latestVIFTTest(_ summaries: [SessionSummary]) -> (kmh: Double, date: Date)? {
        let latest = summaries
            .filter { $0.fitnessTest?.kind == .ift3015 && ($0.fitnessTest?.viftKmh ?? 0) >= PersonalSpeeds.minimumPlausibleViftKmh }
            .max { $0.startDate < $1.startDate }
        guard let latest, let kmh = latest.fitnessTest?.viftKmh else { return nil }
        return (kmh, latest.startDate)
    }

    /// G17: older than 12 weeks on `now`, the age at which the speed zones stop using a test
    /// (`PersonalSpeeds.masMaximumAgeDays`, the same strict comparison as `PersonalSpeeds.viftStale`).
    public static func isOld(_ date: Date, now: Date) -> Bool {
        now.timeIntervalSince(date) > Double(PersonalSpeeds.masMaximumAgeDays) * 86_400
    }
}

public struct WorkoutStepLine: Sendable, Hashable, Identifiable {
    public var exercise: String
    /// "4 × 4 min", "3 × 6 per leg".
    public var dose: String
    public var intensity: [String]
    public var rest: [String]
    /// Our drawing of the exercise, when there is one.
    public var animation: ExerciseAnimationID?

    public var id: String { exercise + dose + intensity.joined() }
}

/// Everything the detail screen shows, already in the player's language.
public struct WorkoutDetail: Sendable {
    public var title: String
    public var code: String
    public var purpose: String
    public var minutes: String
    /// "Up to 2× a week" from the cap the rules apply; `nil` when the cap is 0 this week.
    public var frequency: String?
    public var classLabel: String
    public var equipment: [String]
    public var warmUp: [WorkoutStepLine]
    public var main: [WorkoutStepLine]
    public var mainNotes: [String]
    public var coolDown: [WorkoutStepLine]
    public var coolDownNote: String
    /// Where the numbers come from: VIFT, max HR, or "no test yet".
    public var anchorNotes: [String]
    /// The 30-15 IFT would make this workout's distances personal.
    public var suggestsFitnessTest: Bool
    public var feel: String
    public var why: String
    public var whyNotes: [String]
    public var source: String
    public var evidence: String
    public var level: String?
    public var levelNote: String?
    /// Timing, length and notes for today.
    public var today: [String]
    public var safety: String
}

public enum WorkoutFormat {
    /// The 30-15 IFT allows 0.7 s per turn (FITNESS_TESTS.md); the shuttle formats use the same.
    public static let turnSeconds = IFT3015.turnSeconds
    public static let shuttleMeters = 40.0

    public static func range(_ r: ClosedRange<Int>) -> String {
        r.lowerBound == r.upperBound ? "\(r.lowerBound)" : "\(r.lowerBound)–\(r.upperBound)"
    }

    /// G17: the day of a 30-15 IFT with its year ("September 3, 2026"): a test older than 12 weeks can be from last year.
    public static func testDay(_ date: Date, language: AppLanguage = .current, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language.clockLocaleIdentifier)
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("dMMMMy")
        return formatter.string(from: date)
    }

    /// Beats per minute for a percentage range of max HR.
    public static func beats(_ percent: ClosedRange<Int>, max: Double) -> ClosedRange<Int> {
        let low = Int((max * Double(percent.lowerBound) / 100).rounded())
        let high = Int((max * Double(percent.upperBound) / 100).rounded())
        return low...high
    }

    /// The card's metres for a percent range: the turns make shuttle metres uneven across percents, so every
    /// percent counts, not only the ends. The watch plan uses the same range.
    public static func meterRange(_ percent: ClosedRange<Int>, viftKmh: Double, seconds: Int, shuttle: Bool) -> ClosedRange<Int> {
        let metres = percent.map { meters(percent: $0, viftKmh: viftKmh, seconds: seconds, shuttle: shuttle) }
        return (metres.min() ?? 0)...(metres.max() ?? 0)
    }

    /// Metres to cover in `seconds` at `percent` of VIFT; a 40-m shuttle loses 0.7 s per turn.
    public static func meters(percent: Int, viftKmh: Double, seconds: Int, shuttle: Bool) -> Int {
        let speed = Double(percent) / 100 * viftKmh / 3.6
        var distance = speed * Double(seconds)
        if shuttle {
            for _ in 0..<6 {
                let turns = (distance / shuttleMeters).rounded(.down)
                distance = speed * (Double(seconds) - turns * turnSeconds)
            }
        }
        return Int(distance.rounded())
    }

    static func duration(_ seconds: ClosedRange<Int>, _ s: WorkoutStrings) -> String {
        if seconds.lowerBound >= 60 && seconds.lowerBound % 60 == 0 && seconds.upperBound % 60 == 0 {
            return range((seconds.lowerBound / 60)...(seconds.upperBound / 60)) + " " + s.unitMinutes
        }
        return range(seconds) + " s"
    }

    static func work(_ work: StepWork, _ s: WorkoutStrings) -> String {
        switch work {
        case .minutes(let r): range(r) + " " + s.unitMinutes
        case .seconds(let r): range(r) + " s"
        case .meters(let r): range(r) + " m"
        }
    }

    static func anchor(_ anchor: IntensityAnchor, _ anchors: WorkoutAnchors, _ s: WorkoutStrings) -> String {
        switch anchor {
        case .heartRate(let percent):
            let text = s.percentMaxHR(range(percent))
            guard let max = anchors.maxHeartRate else { return text }
            return text + " (" + s.bpm(range(beats(percent, max: max))) + ")"
        case .heartRateBelow(let percent):
            let text = s.belowPercentMaxHR("\(percent)")
            guard let max = anchors.maxHeartRate else { return text }
            return text + " (" + s.bpm("< \(Int((max * Double(percent) / 100).rounded()))") + ")"
        case .vift(let percent, let seconds, let shuttle):
            guard let vift = anchors.viftKmh else { return s.fastNotSprint }
            let distance = range(meterRange(percent, viftKmh: vift, seconds: seconds, shuttle: shuttle))
            return s.percentVIFT(range(percent)) + ": " + s.metersIn(distance, seconds) + (shuttle ? " " + s.shuttleNote : "")
        case .effort(let r): return s.effort(range(r))
        case .repsInReserve(let r): return s.repsInReserve(range(r))
        case .percentEffort(let r): return s.percentEffort(range(r))
        case .maxIntent: return s.maxIntent
        case .talkTest: return s.talkTest
        case .lowering(let seconds): return s.lowering(seconds)
        case .hold(let seconds): return s.hold(seconds)
        case .cadence(let r): return s.cadence(range(r))
        }
    }

    public static func lines(_ steps: [WorkoutStep], anchors: WorkoutAnchors, language: AppLanguage = .current) -> [WorkoutStepLine] {
        let s = L10n.workouts(language)
        return steps.map { step in
            var dose = [step.sets.map(range), step.reps.map(range), step.work.map { work($0, s) }].compactMap { $0 }.joined(separator: " × ")
            if let side = step.side { dose += " " + (side == .perLeg ? s.perLeg : s.perSide) }
            var rest: [String] = []
            for (value, between) in [(step.rest, false), (step.setRest, true)] {
                guard let value else { continue }
                var text = duration(value.seconds, s)
                if value.kind != .passive { text += ", " + s.restKind(value.kind) }
                let extra = value.anchors.map { anchor($0, anchors, s) }
                if !extra.isEmpty { text += " (" + extra.joined(separator: ", ") + ")" }
                rest.append(between ? s.betweenSets(text) : s.rest(text))
            }
            return WorkoutStepLine(exercise: s.exercise(step.exercise), dose: dose,
                                   intensity: step.anchors.map { anchor($0, anchors, s) }, rest: rest,
                                   animation: ExerciseAnimationID(exercise: step.exercise))
        }
    }

    public static func block(_ block: WorkoutBlock, language: AppLanguage = .current) -> String {
        let s = L10n.workouts(language)
        switch block {
        case .painStop: return s.blockPainStop
        case .painLogStop: return L10n.mobility(language).blockNothingToday
        case .ill: return L10n.readiness(language).reasonIll
        case .sore(let region): return s.blockSore(region.title(in: language))
        case .matchDay: return s.blockMatchDay
        case .matchTomorrow: return s.blockMatchTomorrow
        case .congested: return s.blockCongested
        case .teamAfterMatch: return s.blockTeamAfterMatch
        case .dayAfterMatch: return s.blockDayAfterMatch
        case .beforeMatch(let needed): return s.blockBeforeMatch(needed)
        case .afterMatch(let needed): return s.blockAfterMatch(needed)
        case .notReadyAfterMatch: return s.blockNotReadyAfterMatch
        case .speedLiteNeedsGreen: return s.blockSpeedLite
        case .notShortAppearance: return s.blockNotShortAppearance
        case .teamDay: return s.blockTeamDay
        case .teamCarriesIntervals(let teamSessions): return s.blockTeamCarries(teamSessions)
        case .jumpsAfterStrength(let teamSessions): return s.blockJumpsAfterStrength(teamSessions)
        case .readinessRed: return s.blockReadinessRed
        case .readinessOrange: return s.blockReadinessOrange
        case .readinessTrend: return L10n.planning(language).extrasTrend
        case .shortNight: return s.blockShortNight
        case .soreLegs: return s.blockSoreLegs
        case .restDay(let ceiling): return ceiling == .recovery ? s.blockRestRecovery : s.blockRestLight
        case .hardStreak(let days): return s.blockHardStreak(days)
        case .loadHigh: return s.blockLoadHigh
        case .oneHardPerDay: return s.blockOneHardPerDay
        case .weeklyLimit(let done): return s.blockWeeklyLimit(done)
        case .preparationOnly: return s.blockPreparationOnly
        case .weeklyLimitElevenPlus(let done): return s.blockWeeklyLimitElevenPlus(done)
        case .dayLimit(let minutes): return L10n.mobility(language).blockDayLimit(minutes)
        case .newExercise: return s.blockNewExercise
        case .alreadyDone: return s.blockAlreadyDone
        case .planWeek(let limit): return limit == .restWeek ? s.blockPlanRestWeek : s.blockPlanComeback
        }
    }

    /// "Next possible: on Friday" or "in 9 days"; "not in the next two weeks" without a day.
    public static func next(_ date: Date?, today: Date, calendar: Calendar, language: AppLanguage = .current) -> String {
        let s = L10n.workouts(language)
        guard let date,
              let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: calendar.startOfDay(for: date)).day
        else { return s.notSoon }
        let when = days <= 6 ? s.onWeekday(calendar.component(.weekday, from: date)) : s.inDays(days)
        return s.nextPossible(when)
    }

    /// Today's headline; the day after a short appearance it names the top-up when that fits (§3.2 A, X5).
    public static func headline(_ planner: WorkoutPlanner, calendar: Calendar, language: AppLanguage = .current) -> String {
        let today = planner.context(0)
        if today.daysSinceMatch == 1 && planner.availability(.topUp).isAllowed {
            return L10n.workouts(language).dayAfterShortMatchHeadline
        }
        return headline(today, calendar: calendar, language: language)
    }

    /// "Match on Sunday, in 5 days." and similar, for the top of "Add a training".
    public static func headline(_ context: WorkoutDayContext, calendar: Calendar, language: AppLanguage = .current) -> String {
        let s = L10n.workouts(language)
        if context.daysToMatch == 0 || context.daysSinceMatch == 0 { return s.matchTodayHeadline }
        if context.daysToMatch == 1 { return s.matchTomorrowHeadline }
        if context.daysSinceMatch == 1 { return s.dayAfterMatchHeadline }
        if let to = context.daysToMatch, let match = calendar.date(byAdding: .day, value: to, to: context.day) {
            return s.matchIn(s.onWeekday(calendar.component(.weekday, from: match)), to)
        }
        return s.noMatchHeadline
    }

    /// The line under the headline: hard sessions fit, only easy ones (and why), nothing (and why), or the pain stop.
    /// `nil` on match day and the day before, where the headline says it all.
    public static func summary(_ planner: WorkoutPlanner, language: AppLanguage = .current) -> String? {
        let s = L10n.workouts(language)
        let today = planner.context(0)
        if today.ill { return L10n.readiness(language).reasonIll }
        if today.painBlocksAll { return L10n.mobility(language).blockNothingToday }
        if today.painStop { return s.painStopMessage }
        if today.daysToMatch == 0 || today.daysSinceMatch == 0 || today.daysToMatch == 1 { return nil }
        guard let block = planner.hardBlockToday else { return s.hardFitsToday }
        let reason = WorkoutFormat.block(block, language: language)
        return planner.anythingFitsToday ? s.easyOnlyToday(reason) : reason
    }

    /// `weeklyCap` is `WorkoutPlanner.weeklyCap`; without it the page names the catalogue's `weeklyMax`.
    public static func detail(_ workout: Workout, permit: WorkoutPermit?, progress: WorkoutProgress,
                              anchors: WorkoutAnchors, weeklyCap: Int? = nil, language: AppLanguage = .current,
                              timeZone: TimeZone = .current) -> WorkoutDetail {
        let s = L10n.workouts(language)
        let text = s.workout(workout.id)
        let variant = permit?.variant ?? (progress.phase == .maintenance && workout.id == .nordic ? .maintenance : .standard)
        let main = WorkoutProgression.mainSet(workout, progress: progress, variant: variant,
                                              shorterDay: permit?.trimsSets(workout) == true)
        let planned = WorkoutDuration.minutes(workout, progress: progress, permit: permit, anchors: anchors)

        var mainNotes: [String] = []
        if workout.id == .plyometrics || main.contains(where: { $0.exercise == .countermovementJump }) {
            mainNotes.append(s.contactsTotal(main.reduce(0) { $0 + $1.contacts }))
        }
        if workout.id == .bikeFourByFour { mainNotes.append(s.bikeHeartRate) }

        var anchorNotes: [String] = []
        let usesVIFT = !variant.isMatchMinus2Primer && main.contains { $0.anchors.contains { if case .vift = $0 { true } else { false } } }
        let oldTest = usesVIFT && anchors.viftKmh != nil && anchors.viftOld
        if usesVIFT {
            anchorNotes.append(anchors.viftKmh.map { s.viftBasis(FitnessStrings.kmh($0, language: language)) } ?? s.noVIFT)
        }
        if oldTest, let date = anchors.viftDate {
            anchorNotes.append(s.viftOld(testDay(date, language: language, timeZone: timeZone)))
        }
        if workout.usesHeartRate, let max = anchors.maxHeartRate {
            let bpm = Int(max.rounded())
            switch anchors.maxHeartRateBasis {
            case .measured, .custom: anchorNotes.append(s.maxHRMeasured(bpm))
            case .ageEstimate: anchorNotes.append(s.maxHREstimated(bpm))
            case .fallback: anchorNotes.append(s.maxHRFallback(bpm))
            }
        }

        var whyNotes = workout.populations.map(s.population)
        if variant == .speedLite { whyNotes.insert(s.speedLite, at: 0) }
        if variant == .flyingLite { whyNotes.insert(s.flyingLite, at: 0) }
        if workout.workoutClass == .recovery && !workout.isBodyArea { whyNotes.append(s.recoveryOptional) }
        if workout.activity == .swimming { whyNotes.append(s.swimmingNote) }

        var level: String?
        var levelNote: String?
        if variant == .maintenance {
            levelNote = s.maintenance
        } else if variant == .standard && workout.levels.count > 1 {
            level = s.level(min(progress.level, workout.levels.count - 1) + 1, workout.levels.count)
            switch progress.step {
            case .start: levelNote = s.levelStart
            case .advance: levelNote = s.levelAdvance
            case .repeatLevel: levelNote = s.levelRepeat
            case .restart(let toFirst): levelNote = toFirst ? s.levelRestartFirst : s.levelRestart
            case .top: levelNote = s.levelTop
            }
        }
        if progress.deloadWeek && variant == .standard {
            levelNote = [levelNote, s.deloadWeek].compactMap { $0 }.joined(separator: " ")
        }

        var today: [String] = []
        if let permit {
            switch permit.timing {
            case .afterTeam: today.append(s.timingAfterTeam)
            case .afterTeamOrApart: today.append(s.timingAfterTeamOrApart)
            case .afterTeamWithoutSprints: today.append(s.timingAfterTeamWithoutSprints)
            case nil: break
            }
            if planned != WorkoutDuration.fullMinutes(workout, progress: progress, permit: permit, anchors: anchors) {
                today.append(s.minutesToday(range(planned)))
            }
            for note in permit.notes {
                switch note {
                case .avoidBreaststrokeKick: today.append(s.noteBreaststroke)
                case .shortLever: today.append(s.noteShortLever)
                case .considerBike: today.append(s.noteConsiderBike)
                case .firstSessions: today.append(s.noteFirstSessions)
                case .keepUpWeek: today.append(s.noteKeepUpWeek)
                }
            }
        }

        let warmUp = variant.isMatchMinus2Primer ? WorkoutCatalog.warmUpRuns : workout.warmUp
        let cap = weeklyCap ?? workout.weeklyMax
        return WorkoutDetail(
            title: text.title, code: workout.id.code, purpose: text.purpose, minutes: s.duration(range(planned)),
            frequency: cap > 0 ? s.perWeek(cap) : nil, classLabel: s.workoutClass(WorkoutRules.effective(workout, phase: progress.phase).0),
            equipment: WorkoutEquipment.allCases.filter(workout.equipment.contains).map(s.equipment),
            warmUp: lines(warmUp, anchors: anchors, language: language),
            main: lines(main, anchors: anchors, language: language), mainNotes: mainNotes,
            coolDown: lines(workout.coolDown, anchors: anchors, language: language), coolDownNote: s.coolDownNote,
            anchorNotes: anchorNotes, suggestsFitnessTest: usesVIFT && (anchors.viftKmh == nil || oldTest),
            feel: text.feel, why: text.why, whyNotes: whyNotes, source: s.source(workout.sources),
            evidence: s.evidence(variant.isMatchMinus2Primer ? .d : workout.evidence), level: level, levelNote: levelNote,
            today: today, safety: s.safetyNote)
    }
}
