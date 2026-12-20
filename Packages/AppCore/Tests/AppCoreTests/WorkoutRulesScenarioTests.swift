@testable import AppCore
import Foundation
import Testing

/// The extras library's decision table (WORKOUTS.md §3.2–3.3) for every workout over the match calendar,
/// team days, 0–3 team sessions a week and every readiness level, with seeded overlays for sleep, soreness,
/// the rest-day call, leftover fatigue, the hard-day streak, the weekly load, the short-appearance top-up and
/// pain: what is allowed must be safe, every block must name its real reason, and worse inputs never open
/// anything up.
struct WorkoutRulesScenarioTests {
    static let day = AdviceWorld.now
    static let seasoned = WorkoutProgress(level: 1, levels: 3, exposures: 6, lastDone: nil, step: .start, phase: .standard, deloadWeek: false)

    struct Case {
        var workout: Workout
        var context: WorkoutDayContext
        var result: WorkoutAvailability
    }

    static func overlay(_ c: inout WorkoutDayContext, _ rng: inout AdviceRNG) {
        c.offset = rng.pick([0, 0, 0, 1, 3])
        c.lastNightHours = rng.pick([nil, 8, 5.5])
        c.soreness = rng.pick([nil, 5, 3, 2, 1])
        c.restCeiling = rng.pick([nil, nil, nil, .light, .recovery])
        c.fatigueRecoveryThisWeek = rng.int(0...5) == 0
        c.hardDayStreak = rng.pick([0, 0, 1, 2, 3])
        c.loadRatio = rng.pick([nil, 0.6, 1.0, 1.31, 2.5])
        c.lowLoadTwoWeeks = rng.int(0...5) == 0
        c.inPreparation = rng.int(0...1) == 0
        c.shortAppearance = rng.int(0...2) == 0
        c.pain = rng.pick([[:], [:], [:], [.hamstring: 3], [.knee: 2, .ankle: 1], [.groin: 5], [.lowerBack: 3],
                           Dictionary(uniqueKeysWithValues: BodyRegion.allCases.map { ($0, 10) })])
    }

    /// Every workout × days to and since a match × team day × team sessions a week × readiness, overlays seeded.
    static let cases: [Case] = {
        var rng = AdviceRNG(seed: 0xB0D1)
        var out: [Case] = []
        for workout in WorkoutCatalog.all {
            for to in [nil, 0, 1, 2, 3, 4, 5, 7] as [Int?] {
                for since in [nil, 0, 1, 2, 3, 4, 6] as [Int?] {
                    for (team, perWeek) in [(false, 0), (false, 2), (true, 1), (true, 2), (true, 3)] {
                        for readiness in [ReadinessLevel.green, .orange, .red, .unknown] {
                            var c = WorkoutDayContext(day: day, daysToMatch: to, daysSinceMatch: since, teamSession: team,
                                                      teamSessionsPerWeek: perWeek, readiness: readiness)
                            overlay(&c, &rng)
                            let progress = workout.id == .nordic && rng.bool()
                                ? WorkoutProgress(level: 2, levels: 3, exposures: 12, lastDone: nil, step: .start, phase: .maintenance, deloadWeek: false)
                                : seasoned
                            out.append(Case(workout: workout, context: c, result: WorkoutRules.evaluate(workout, on: c, progress: progress)))
                        }
                    }
                }
            }
        }
        return out
    }()

    static func describe(_ c: WorkoutDayContext) -> String {
        "to \(c.daysToMatch.map(String.init) ?? "-") since \(c.daysSinceMatch.map(String.init) ?? "-") team \(c.teamSession)/\(c.teamSessionsPerWeek) "
            + "\(c.readiness) off \(c.offset) night \(c.lastNightHours.map { String($0) } ?? "-") sore \(c.soreness.map(String.init) ?? "-") "
            + "rest \(c.restCeiling.map { "\($0)" } ?? "-") fatigue \(c.fatigueRecoveryThisWeek) streak \(c.hardDayStreak) "
            + "load \(c.loadRatio.map { String($0) } ?? "-") short \(c.shortAppearance) pain \(c.pain.filter { $0.value > 0 }.map { "\($0.key.rawValue)\($0.value)" })"
    }

    // MARK: Safety

    @Test func allowedWorkoutsAreSafe() {
        var failures: [String] = []
        var checkedPermits = 0
        var checked = 0
        for item in Self.cases {
            guard let permit = item.result.permit else { continue }
            checkedPermits += 1
            checked += 1
            let w = item.workout, c = item.context
            let cls = WorkoutRules.effective(w, phase: w.id == .nordic && permit.variant == .maintenance ? .maintenance : .standard).0
            let hard = cls.isHard || permit.variant.isMatchMinus2Primer
            let to = c.daysToMatch ?? 99, since = c.daysSinceMatch ?? 99
            var problems: [String] = []
            if to == 0 || since == 0 { problems.append("on a match day") }
            if to == 1 && (w.id != .mobility || permit.minutes(for: w).upperBound > 15) { problems.append("the day before a match") }
            if to + since <= DayPlanner.congestedMatchDays && ![.recovery, .lowLeg].contains(cls) { problems.append("between two close matches") }
            if since == 2 && c.teamSession && !WorkoutRules.teamAfterMatchOptions.contains(w.id) { problems.append("on a team day two days after a match") }
            if since == 1 && cls != .recovery && !(cls == .topUp && c.shortAppearance) { problems.append("the day after a match") }
            if hard && (to < 3 || since < 3) && !permit.variant.isMatchMinus2Primer { problems.append("hard within two days of a match") }
            if permit.variant.isMatchMinus2Primer && !(to == 2 && since >= 3 && (c.offset == 0 ? c.readiness == .green : ![.orange, .red].contains(c.readiness))
                && (w.id == .acceleration ? permit.variant == .speedLite : w.id == .maxSpeed && permit.variant == .flyingLite)) { problems.append("speed primer") }
            if w.id == .sprintEndurance && (!c.inPreparation || c.pain[.hamstring, default: 0] > 0) { problems.append("R11 outside preparation or with a sore hamstring") }
            // Later days' readiness is not known yet: they count as fitting unless that morning is orange or red.
            let notGreen = c.offset == 0 ? c.readiness != .green : [.orange, .red].contains(c.readiness)
            if since == 3 && hard && (notGreen || (c.soreness ?? 5) <= 2) { problems.append("hard on MD+3 without green") }
            if c.readiness == .red && cls != .recovery { problems.append("red readiness") }
            if hard && (c.readiness == .orange || (c.lastNightHours ?? 8) < 6 || (c.soreness ?? 5) <= 2) { problems.append("hard on an off morning") }
            if c.offset == 0 && c.restCeiling == .recovery && cls != .recovery { problems.append("rest day") }
            if c.offset <= 1 && c.restCeiling != nil && (hard || permit.minutesScale > 0.8) { problems.append("hard days still settling") }
            if c.fatigueRecoveryThisWeek && hard && w.category != .lowerStrength { problems.append("hard work in a recovery week") }
            if c.offset == 0 && hard && c.hardDayStreak >= 2 { problems.append("third hard day in a row") }
            if let ratio = c.loadRatio, ratio > ReadinessCalculator.wellAboveUsualLoad {
                if hard && w.category != .lowerStrength { problems.append("hard with the load well above") }
                if permit.minutesScale > 0.9 { problems.append("not shortened with the load well above") }
            }
            if c.teamSession && w.teamDay == .no { problems.append("not on team days") }
            if c.teamSession && w.teamDay == .afterIfSingleTeamWeek && c.teamSessionsPerWeek > 1 { problems.append("intervals on a team day") }
            if c.teamSessionsPerWeek >= 3 && w.category == .hardMetabolic && !c.lowLoadTwoWeeks { problems.append("intervals with 3 team sessions") }
            if c.painStop && !(WorkoutRules.painStopOptions.contains(w.id) && w.regions.isDisjoint(with: Set(c.soreRegions))) {
                problems.append("pain at 4/10 or more")
            }
            if c.painBlocksAll { problems.append("pain blocks everything") }
            if let region = c.soreRegions.first(where: w.regions.contains) { problems.append("loads sore \(region)") }
            let minutes = permit.minutes(for: w)
            if minutes.lowerBound <= 0 || minutes.lowerBound > minutes.upperBound { problems.append("minutes \(minutes)") }
            if to == 2 && cls == .easy && minutes.upperBound > 30 { problems.append("easy over 30 min on MD-2") }
            if since == 1 && w.id == .easySpin && minutes.upperBound > 25 { problems.append("spin over 25 min the day after") }
            if c.teamSession && [.after, .afterOrApart, .afterWithoutTeamSprints, .afterIfSingleTeamWeek].contains(w.teamDay) && permit.timing == nil {
                problems.append("no timing line on a team day")
            }
            if !problems.isEmpty && failures.count < 12 { failures.append("\(w.id.code) \(problems): \(Self.describe(c))") }
        }
        #expect(checked > 1000, "only \(checked) allowed cases were checked")
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedPermits > 3143, "the loops reached their check only \(checkedPermits) times")
    }

    // MARK: Blocks name the real reason

    @Test func everyBlockNamesARealReason() {
        var failures: [String] = []
        var checkedBlocks = 0
        var checked = 0
        for item in Self.cases {
            guard let block = item.result.block else { continue }
            checkedBlocks += 1
            checked += 1
            let w = item.workout, c = item.context
            let to = c.daysToMatch, since = c.daysSinceMatch
            let ok: Bool = switch block {
            case .ill: c.ill && c.offset == 0
            case .painStop: c.painStop && !c.painBlocksAll
            case .painLogStop: c.painBlocksAll
            case .sore(let region):
                // V8: the swims with a sore groin and the Copenhagen with a sore knee are left out instead of changed.
                (1..<WorkoutRules.painStopLevel).contains(c.pain[region] ?? 0)
                    && (w.regions.contains(region) || (region == .groin && [.easySwim, .swimIntervals].contains(w.id))
                        || (region == .knee && w.id == .copenhagen))
            case .matchDay: to == 0 || since == 0
            case .matchTomorrow: to == 1
            case .congested: (to ?? 99) + (since ?? 99) <= DayPlanner.congestedMatchDays
            case .teamAfterMatch: since == 2 && c.teamSession
            case .dayAfterMatch: since == 1
            case .beforeMatch(let needed): to.map { $0 < needed } ?? false
            case .afterMatch(let needed): since.map { $0 < needed } ?? false
            case .notReadyAfterMatch: since == 3 && (c.readiness != .green || (c.soreness ?? 5) <= 2)
            case .speedLiteNeedsGreen: to == 2 && (w.id == .acceleration || w.id == .maxSpeed) && (c.readiness != .green || (since ?? 99) < 3)
            case .notShortAppearance: w.workoutClass == .topUp
            case .teamDay: c.teamSession
            case .teamCarriesIntervals(let n): n == c.teamSessionsPerWeek && n >= 3
            case .jumpsAfterStrength(let n): w.category == .plyometrics && n == c.teamSessionsPerWeek && n >= 3
            case .readinessRed: c.readiness == .red
            case .readinessOrange: c.readiness == .orange
            case .readinessTrend: c.readinessTrend
            case .shortNight: ReadinessCalculator.isShortNight(c.lastNightHours ?? 8)
            case .soreLegs: (c.soreness ?? 5) <= WorkoutRules.soreLegsItem
            case .restDay(let ceiling): ceiling == .recovery ? (c.restCeiling == .recovery || c.fatigueRecoveryThisWeek) : c.restCeiling != nil
            case .hardStreak(let n): n == c.hardDayStreak && n >= c.hardStreakLimit
            case .loadHigh: (c.loadRatio ?? 0) > ReadinessCalculator.wellAboveUsualLoad
            case .oneHardPerDay: to == 3
            case .weeklyLimit(let done): done >= 1
            case .weeklyLimitElevenPlus(let done): done >= 1
            case .preparationOnly: w.id == .sprintEndurance && !c.inPreparation
            case .dayLimit: to == 1 && w.id == .mobility
            case .newExercise: w.isNovelEccentric
            case .planWeek(let limit): c.planLimit == limit
            case .alreadyDone: true
            }
            if !ok && failures.count < 12 { failures.append("\(w.id.code) blocked by \(block): \(Self.describe(c))") }
        }
        #expect(checked > 1000, "only \(checked) blocked cases were checked")
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedBlocks > 24632, "the loops reached their check only \(checkedBlocks) times")
    }

    /// The block sentences in six languages quote the same numbers as the rule (days needed, streak, sessions, count).
    @Test func blockSentencesQuoteTheRuleNumbers() {
        let blocks: [(WorkoutBlock, [Int])] = [(.beforeMatch(needed: 3), [3]), (.beforeMatch(needed: 4), [4]), (.afterMatch(needed: 3), [3]),
                                              (.hardStreak(2), [2]), (.hardStreak(5), [5]), (.teamCarriesIntervals(teamSessions: 3), [3]),
                                              (.teamCarriesIntervals(teamSessions: 4), [4]), (.weeklyLimit(1), [1]), (.weeklyLimit(3), [3]),
                                              (.jumpsAfterStrength(teamSessions: 3), [3])]
        for language in AppLanguage.allCases {
            for (block, numbers) in blocks {
                let text = WorkoutFormat.block(block, language: language)
                #expect(AdviceWorld.numbers(text) == numbers, "\(language): \(text)")
            }
            #expect(AdviceWorld.numbers(WorkoutFormat.block(.matchTomorrow, language: language)) == [WorkoutRules.matchMinus1MobilityMinutes])
        }
    }

    // MARK: Monotonicity

    /// Worse readiness, sorer legs, a longer streak, a stronger rest call, more load or more pain never opens a workout.
    @Test func worseStateNeverOpensAWorkout() {
        var failures: [String] = []
        var checkedCases = 0
        func check(_ item: Case, _ label: String, _ variants: [WorkoutDayContext]) {
            let open = variants.map { WorkoutRules.evaluate(item.workout, on: $0, progress: Self.seasoned).isAllowed }
            if zip(open, open.dropFirst()).contains(where: { !$0 && $1 }) && failures.count < 12 {
                failures.append("\(item.workout.id.code) \(label) \(open): \(Self.describe(item.context))")
            }
        }
        for (index, item) in Self.cases.enumerated() where index % 29 == 0 && item.workout.id != .nordic {
            checkedCases += 1
            let c = item.context
            func vary(_ change: (inout WorkoutDayContext) -> Void) -> WorkoutDayContext { var v = c; change(&v); return v }
            check(item, "readiness", [ReadinessLevel.green, .orange, .red].map { level in vary { $0.readiness = level } })
            check(item, "soreness", [5, 3, 2, 1].map { s in vary { $0.soreness = s } })
            check(item, "streak", [0, 1, 2, 4].map { n in vary { $0.hardDayStreak = n } })
            check(item, "rest", [nil, TrainingType.light, .recovery].map { r in vary { $0.restCeiling = r } })
            check(item, "load", [nil, 1.0, 1.31, 3].map { r in vary { $0.loadRatio = r } })
            check(item, "sleep", [8, 6, 5.9, 3].map { h in vary { $0.lastNightHours = h } })
            check(item, "pain", [0, 1, 3, 4, 7].map { p in vary { $0.pain = p == 0 ? [:] : [.hamstring: p] } })
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedCases > 928, "the loops reached their check only \(checkedCases) times")
    }

    // MARK: The pain log and the library agree

    /// Whatever the pain log leaves for today, "Add a training" offers no more: recovery-only days (4/10 or
    /// more, a worse trend, a morning that did not settle, a yes answer) allow only the recovery options, and
    /// emergency or head-knock days nothing (docs/PAIN_LOG.md).
    @Test func painLogDayAndLibraryAgree() {
        let calendar = AdviceWorld.calendar
        let now = AdviceWorld.now
        func entry(_ region: BodyRegion, _ level: Int, daysAgo: Int = 0, flags: Set<PainQuestion> = [], onset: PainOnset = .gradual) -> PainEntry {
            PainEntry(region: region, level: level, onset: onset, since: AdviceWorld.day(-daysAgo - 1), recordedAt: AdviceWorld.day(-daysAgo, hour: 8),
                      flags: flags, asked: true)
        }
        var logs: [(String, PainLog)] = []
        for level in 1...8 { logs.append(("hamstring \(level)", PainLog(entries: [entry(.hamstring, level)]))) }
        logs.append(("worse 1→3", PainLog(entries: [entry(.calf, 1, daysAgo: 2), entry(.calf, 3)])))
        var notSettled = PainLog(entries: [entry(.knee, 2, daysAgo: 1)])
        notSettled.recordMorningCheck(region: .knee, settled: false, now: now, calendar: calendar)
        logs.append(("knee 2 not settled", notSettled))
        logs.append(("ankle 2 bony", PainLog(entries: [entry(.ankle, 2, flags: [.bonyTenderness])])))
        logs.append(("sudden groin 5", PainLog(entries: [entry(.groin, 5, onset: .sudden)])))
        logs.append(("head knock", PainLog(entries: [entry(.other, 1, flags: [.headKnock])])))
        logs.append(("chest", PainLog(entries: [entry(.other, 1, flags: [.chestPain])])))
        var failures: [String] = []
        var checkedLogs = 0
        for (label, log) in logs {
            checkedLogs += 1
            let effect = log.dayEffect(now: now, calendar: calendar, language: .en)
            let planner = WorkoutPlanner(today: now, calendar: calendar, matchDays: [], schedule: WeeklySchedule(sessions: []), readiness: .green,
                                         lastNightHours: 8, soreness: 5, pain: log.extrasGate(now: now, calendar: calendar))
            let allowed = WorkoutCatalog.all.filter { planner.availability($0.id).isAllowed }
            if effect.blocksAllSuggestions && !allowed.isEmpty {
                failures.append("\(label): \(allowed.map(\.id.code)) allowed on a no-suggestion day")
            } else if effect.ceiling == .recovery, let wrong = allowed.first(where: { $0.workoutClass != .recovery }) {
                failures.append("\(label): \(wrong.id.code) (\(wrong.workoutClass)) allowed on a recovery-only day")
            }
            for (region, level) in log.extrasGate(now: now, calendar: calendar) where level > 0 {
                if let loading = allowed.first(where: { $0.regions.contains(region) }) { failures.append("\(label): \(loading.id.code) loads \(region)") }
            }
            if effect.ceiling == nil && effect.stepDown && allowed.isEmpty { failures.append("\(label): a mild day closes the whole library") }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedLogs > 11, "the loops reached their check only \(checkedLogs) times")
    }

    /// The pain-stop sentence is shown for yes answers and worse trends at any level, so it must not quote 4/10.
    @Test func painStopSentenceFitsEveryPainThatTriggersIt() {
        for language in AppLanguage.allCases {
            let text = WorkoutFormat.block(.painStop, language: language)
            #expect(!text.contains("4/10"), "\(language): \(text)")
        }
    }

    // MARK: Progression and weekly limits

    /// A red morning after a session, an effort above the target, a partial session or a sore area never gives a
    /// higher level; one more session moves at most one level; 14 days off take the level down.
    @Test func progressionNeverRewardsRedMorningsHardEffortOrPain() {
        let calendar = AdviceWorld.calendar
        var rng = AdviceRNG(seed: 0x9A0)
        var failures: [String] = []
        var checkedWeeks = 0
        let multiLevel = WorkoutCatalog.all.filter { $0.levels.count > 1 }
        for _ in 0..<150 {
            checkedWeeks += 1
            let workout = rng.pick(multiLevel)
            var log: [ActivityLogEntry] = []
            var day = -rng.int(20...60)
            while day < 0 {
                let effort = rng.pick([nil, workout.targetEffort.lowerBound, workout.targetEffort.upperBound, workout.targetEffort.upperBound + 1])
                log.append(ActivityLogEntry(day: AdviceWorld.day(day, hour: 18), kind: workout.logKind, done: true, workout: workout.id,
                                            minutes: 30, effort: effort, partial: rng.int(0...9) == 0 ? true : nil))
                day += rng.pick([1, 2, 3, 4, 7, 15])
            }
            let now = AdviceWorld.now
            let base = WorkoutProgression.progress(workout, log: log, on: now, calendar: calendar)
            let label = "\(workout.id.code) \(log.count) sessions"
            if !(0..<workout.levels.count).contains(base.level) { failures.append("\(label): level \(base.level)") }
            // Each change on its own may only keep or lower the level.
            if !log.isEmpty {
                let i = rng.int(0...(log.count - 1))
                let morning = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: log[i].day))!
                let red = WorkoutProgression.progress(workout, log: log, on: now, redMornings: [morning], calendar: calendar)
                var harder = log
                harder[i].effort = workout.targetEffort.upperBound + 2
                let hard = WorkoutProgression.progress(workout, log: harder, on: now, calendar: calendar)
                var cut = log
                cut[i].partial = true
                let partial = WorkoutProgression.progress(workout, log: cut, on: now, calendar: calendar)
                let sore = WorkoutProgression.progress(workout, log: log, on: now,
                                                       pain: Dictionary(uniqueKeysWithValues: workout.regions.map { ($0, 2) }), calendar: calendar)
                for (name, other) in [("red morning", red), ("effort above target", hard), ("partial", partial), ("sore area", sore)]
                    where other.level > base.level {
                    failures.append("\(label): \(name) raised the level \(base.level) → \(other.level)")
                }
            }
            var plusOne = log
            plusOne.append(ActivityLogEntry(day: AdviceWorld.day(0, hour: 8), kind: workout.logKind, done: true, workout: workout.id, minutes: 30,
                                            effort: workout.targetEffort.lowerBound))
            let next = WorkoutProgression.progress(workout, log: plusOne, on: now, calendar: calendar)
            if next.level > base.level + 1 { failures.append("\(label): one session moved \(next.level - base.level) levels") }
            let later = WorkoutProgression.progress(workout, log: log, on: AdviceWorld.day(WorkoutProgression.restartGapDays + 1), calendar: calendar)
            var alreadyRestarted = false
            if case .restart = base.step { alreadyRestarted = true }
            if later.level > base.level || (base.level > 0 && later.level == base.level && !alreadyRestarted) {
                failures.append("\(label): 14 days off kept level \(base.level) → \(later.level)")
            }
        }
        #expect(failures.isEmpty, "\(failures.prefix(12).joined(separator: "\n"))")
        #expect(checkedWeeks > 120, "the loops reached their check only \(checkedWeeks) times")
    }

    /// Recovery extras: three a week in total (mobility, easy spin, easy swim, recovery jog), each within its own
    /// maximum; the block quotes how many were done.
    @Test func recoveryExtrasStopAtThreeAWeek() {
        let c = WorkoutDayContext(day: AdviceWorld.now, daysToMatch: nil, daysSinceMatch: nil)
        let recovery = WorkoutCatalog.all.filter { $0.category == .recovery }
        for count in 0...5 {
            for done in recovery {
                let entries = (0..<count).map { ActivityLogEntry(day: AdviceWorld.day(-($0 % 2)), kind: done.logKind, done: true, workout: done.id) }
                let history = WorkoutHistory(week: entries, today: [], lastDay: [])
                for workout in recovery {
                    let result = WorkoutRules.evaluate(workout, on: c, progress: Self.seasoned, history: history)
                    let ownCount = workout.id == done.id ? count : 0
                    let expectedOpen = count < WorkoutRules.recoveryWeeklyMax && ownCount < workout.weeklyMax
                    #expect(result.isAllowed == expectedOpen, "\(workout.id.code) after \(count) × \(done.id.code)")
                    if case .weeklyLimit(let n)? = result.block {
                        #expect(n == (count >= WorkoutRules.recoveryWeeklyMax ? count : ownCount))
                    }
                }
            }
        }
    }

    // MARK: The planner over the calendar

    /// Today's state applies to today only; the planner's later days follow the calendar, and the nearest day it
    /// names for a blocked workout really allows it.
    @Test func plannerNextDayIsReallyAllowed() {
        let calendar = AdviceWorld.calendar
        var rng = AdviceRNG(seed: 0x7EA)
        var failures: [String] = []
        var checkedWorkouts = 0
        for _ in 0..<12 {
            let matches = Set((0..<rng.int(0...3)).map { _ in AdviceWorld.day(rng.int(-3...12), hour: 15) })
            let schedule = WeeklySchedule(sessions: (0..<rng.int(0...3)).map { _ in TeamSession(weekday: rng.int(1...7), startMinutes: 18 * 60) })
            let planner = WorkoutPlanner(today: AdviceWorld.now, calendar: calendar, matchDays: matches, schedule: schedule,
                                         readiness: rng.pick([.green, .orange, .red]), lastNightHours: rng.pick([nil, 5, 8]),
                                         soreness: rng.pick([nil, 2, 5]), restCeiling: rng.pick([nil, .light]), hardDayStreak: rng.int(0...3),
                                         loadRatio: rng.pick([nil, 1.0, 1.5]))
            for id in [WorkoutID.fourByFour, .heavyLegs, .acceleration, .easyRun, .upperBody, .easySpin, .topUp] {
                checkedWorkouts += 1
                let today = planner.availability(id)
                if let next = planner.nextDay(id) {
                    let offset = calendar.dateComponents([.day], from: calendar.startOfDay(for: AdviceWorld.now), to: next).day!
                    if !planner.availability(id, offset: offset).isAllowed { failures.append("\(id.code): next day \(offset) is blocked") }
                    if (1..<offset).contains(where: { planner.availability(id, offset: $0).isAllowed }) { failures.append("\(id.code): not the nearest day") }
                }
                if case .blocked(let block) = today, [.readinessOrange, .readinessRed, .shortNight, .soreLegs].contains(block) {
                    // Off-morning blocks are today's only: tomorrow's readiness is unknown.
                    if [.readinessOrange, .readinessRed, .shortNight, .soreLegs].contains(planner.availability(id, offset: 1).block ?? .alreadyDone) {
                        failures.append("\(id.code): today's \(block) carried into tomorrow")
                    }
                }
            }
            // The line under the headline and the activity rows agree on whether something hard fits today.
            let hardOpen = WorkoutCatalog.all.contains { planner.fitsHardToday($0.id) }
            if (planner.hardBlockToday == nil) != hardOpen { failures.append("hard block \(String(describing: planner.hardBlockToday)), hard open \(hardOpen)") }
            for activity in WorkoutActivity.allCases where planner.status(activity) == .open && !hardOpen {
                failures.append("\(activity) open without a hard workout")
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedWorkouts > 67, "the loops reached their check only \(checkedWorkouts) times")
    }
}
