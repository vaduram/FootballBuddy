@testable import AppCore
import Foundation
import Testing

/// Training rules the December 2026 research corrected (package B6): the Nordic limit shared with the FIFA 11+, the
/// strength block, the MD-2 flying runs, the 20-s all-out runs (R11) and the wording of the bike and the gap.
/// Week of Monday 30 November 2026, UTC; the first day is Tuesday 1 December.
struct TrainingRulesTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    /// Monday plus `offset` days, at `hour` UTC.
    func day(_ offset: Int, hour: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(offset * 86_400 + hour * 3600)) }

    /// Tuesday and Thursday at 18:00.
    var tueThu: WeeklySchedule {
        WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
    }

    func strength(_ offset: Int) -> ActivityLogEntry {
        ActivityLogEntry(day: day(offset, hour: 18), kind: .gymStrength, done: true, workout: .heavyLegs, minutes: 45, effort: 7)
    }

    func planner(today offset: Int, matches: [Int] = [], schedule: WeeklySchedule? = nil, log: [ActivityLogEntry] = [],
                 pain: [BodyRegion: Int] = [:]) -> WorkoutPlanner {
        WorkoutPlanner(today: day(offset, hour: 9), calendar: calendar, matchDays: Set(matches.map { day($0) }),
                       schedule: schedule ?? tueThu, readiness: .green, lastNightHours: 8, pain: pain, log: log)
    }

    /// Calendar week number of a day offset (weeks start on Monday, offset 0).
    func week(_ offset: Int) -> Int { Int((Double(offset) / 7).rounded(.down)) }

    // MARK: Strength block

    @Test func aStrengthBlockRunsSixWeeksFromTheFirstSessionAndStartsAgainAfterEightWeeksOff() {
        func active(_ sessions: [Int], on offset: Int = 0, startedOnly: Bool = false) -> Bool {
            StrengthBlock.isActive(log: sessions.map(strength), on: day(offset), calendar: calendar, startedOnly: startedOnly)
        }
        // Nothing logged: no base, so a block would start with the first session; the week plan waits for that session.
        #expect(active([]))
        #expect(!active([], startedOnly: true))
        // Six weeks (42 days) from the first session of the run.
        #expect(active([-41]))
        #expect(!active([-42]))
        #expect(!active([-42, -30, -1]))
        // A run with gaps under eight weeks stays one run; a gap of eight weeks or more starts a new block.
        #expect(!active([-100, -60, -30]))
        #expect(active([-100, -60, -1]))
        #expect(active([-100, -3]))
        #expect(active([-100]))
        // Lower-body strength only: an upper-body session starts nothing.
        let upper = ActivityLogEntry(day: day(-60, hour: 18), kind: .gymUpperCore, done: true, workout: .upperBody, minutes: 40, effort: 6)
        #expect(StrengthBlock.isActive(log: [upper], on: day(0), calendar: calendar, startedOnly: true) == false)
    }

    /// A player who lifts whenever the rules allow, with two team sessions and a match every Saturday: two sessions a week
    /// for six weeks, then one.
    @Test func aStrengthBlockGivesTwoSessionsAWeekAndThenOne() {
        let matches = (0..<14).map { 5 + 7 * $0 }
        var log: [ActivityLogEntry] = []
        var perWeek: [Int: Int] = [:]
        for offset in 0..<91 {
            let p = planner(today: offset, matches: matches, log: log)
            if p.availability(.heavyLegs).isAllowed {
                log.append(strength(offset))
                perWeek[week(offset), default: 0] += 1
            }
        }
        // Weeks 0 to 5 hold the block (day 0 is the first session, day 42 the first day after it).
        #expect(perWeek[0, default: 0] >= 1)
        for w in 1...5 { #expect(perWeek[w] == 2, "week \(w): \(perWeek[w] ?? 0)") }
        for w in 7...12 { #expect(perWeek[w] == 1, "week \(w): \(perWeek[w] ?? 0)") }
        #expect(perWeek.values.allSatisfy { $0 <= 2 })
        // The page says what the rules apply.
        #expect(planner(today: 0, matches: matches).weeklyCap(.heavyLegs) == 2)
        #expect(planner(today: 60, matches: matches, log: log).weeklyCap(.heavyLegs) == 1)
    }

    @Test func aStrengthBlockDoesNotRaiseTheCapWithThreeTeamSessions() {
        let three = WeeklySchedule(sessions: [2, 4, 6].map { TeamSession(weekday: $0, startMinutes: 18 * 60) })
        #expect(planner(today: 0, matches: [11], schedule: three).weeklyCap(.heavyLegs) == 1)
        let two = tueThu
        #expect(planner(today: 0, matches: [11], schedule: two).weeklyCap(.heavyLegs) == 2)
    }

    @Test func theLegStrengthSetStartsWithAJumpOnlyInABlock() throws {
        let request = GymSetRequest(part: .legs)
        let plain = GymGenerator.generate(request)
        let withJump = GymGenerator.generate(request, jumpFirst: true)
        #expect(plain.exercises.first?.info?.pattern != .jump)
        let first = try #require(withJump.exercises.first)
        #expect(first.info?.pattern == .jump)
        // The rest is the usual set, in its places.
        #expect(Array(withJump.exercises.dropFirst()) == plain.exercises)
        // Not in the power, isometric or hypertrophy variants, nor for other parts.
        for variant in [GymVariant.hypertrophy, .isometric] {
            let other = GymGenerator.generate(GymSetRequest(part: .legs, variant: variant), jumpFirst: true)
            #expect(other == GymGenerator.generate(GymSetRequest(part: .legs, variant: variant)))
        }
        #expect(GymGenerator.generate(GymSetRequest(part: .core), jumpFirst: true) == GymGenerator.generate(GymSetRequest(part: .core)))
        // A swap keeps the jump a jump and the main lift its main dose.
        let swapped = GymGenerator.swap(withJump, replacing: first.exercise, with: .boxJump)
        #expect(swapped.exercises.first?.exercise == .boxJump || swapped.exercises.first?.exercise == first.exercise)
        #expect(swapped.exercises.filter { $0.prescription.role == .primary }.count == 1)
        // Still a strength set for the rules, not a jump session.
        #expect(GymRules.classify(withJump).kind == .heavyLegs)
    }

    // MARK: Nordic and Copenhagen, one limit

    func maintenanceNordic(_ elevenPlus: Int) -> WorkoutAvailability {
        let maintenance = WorkoutProgress(level: 0, levels: 4, exposures: 8, lastDone: nil, step: .repeatLevel, phase: .maintenance,
                                          deloadWeek: false)
        var history = WorkoutHistory()
        history.elevenPlusNordic = elevenPlus
        let context = WorkoutDayContext(day: day(1), offset: 0, daysToMatch: 6, daysSinceMatch: nil, teamSession: false,
                                        teamSessionsPerWeek: 2, readiness: .green)
        return WorkoutRules.evaluate(WorkoutCatalog.workout(.nordic), on: context, progress: maintenance, history: history)
    }

    @Test func theNordicOfTheElevenPlusCountsAgainstTheNordicLimit() {
        #expect(maintenanceNordic(0).isAllowed)
        #expect(maintenanceNordic(1).block == .weeklyLimitElevenPlus(1))
        // The sentence says the 11+ counted, in every language, with the number.
        for language in AppLanguage.allCases {
            let text = WorkoutFormat.block(.weeklyLimitElevenPlus(1), language: language)
            #expect(text != WorkoutFormat.block(.weeklyLimit(1), language: language), "\(language)")
            #expect(text.contains("11+"), "\(language)")
        }
    }

    @Test func aGymSetWithNordicSharesTheLimitWithTheElevenPlus() {
        let set = GymGenerator.generate(GymSetRequest(part: .legs))
        let nordicSets = set.exercises.contains { $0.exercise == .nordic }
        #expect(nordicSets)
        var p = planner(today: 1, matches: [11])
        // Fresh: the set fits (build-up cap two a week); with two 11+ days this week the Nordic cap is used up.
        p.elevenPlusDays = [day(0, hour: 18), day(1, hour: 8)]
        let verdict = GymRules.evaluate(set, planner: p)
        #expect(verdict.availability.block == .weeklyLimitElevenPlus(2))
        #expect(verdict.limitedBy == .nordic)
        p.elevenPlusDays = [day(-3, hour: 18)]
        #expect(GymRules.evaluate(set, planner: p).availability.isAllowed)
    }

    /// Seven weeks of a player who does the 11+ on Tuesdays and Thursdays and takes the Nordic card whenever it is offered:
    /// the card is offered only while the 11+ days and the cards so far stay under the week's Nordic cap.
    @Test func noWeekHoldsMoreNordicThanTheLimitAllows() {
        let matches = (0..<8).map { 5 + 7 * $0 }
        var log: [ActivityLogEntry] = []
        var elevenPlus: [Date] = []
        var cards: [Int: Int] = [:]
        var elevenDays: [Int: Int] = [:]
        for offset in 0..<49 {
            var p = planner(today: offset, matches: matches, log: log)
            p.elevenPlusDays = elevenPlus
            if [1, 3].contains(offset % 7) {
                elevenPlus.append(day(offset, hour: 17))
                elevenDays[week(offset), default: 0] += 1
                continue
            }
            if p.availability(.nordic).isAllowed {
                let before = (elevenDays[week(offset)] ?? 0) + (cards[week(offset)] ?? 0)
                #expect(before < p.weeklyCap(.nordic), "day \(offset): \(before) used, cap \(p.weeklyCap(.nordic))")
                log.append(ActivityLogEntry(day: day(offset, hour: 18), kind: .gymStrength, done: true, workout: .nordic, minutes: 6, effort: 5))
                cards[week(offset), default: 0] += 1
            }
        }
        #expect(cards.values.reduce(0, +) > 0)
    }

    @Test func copenhagenKeepsItsOwnLimitBetweenTheCardAndTheGym() {
        let set = GymGenerator.generate(GymSetRequest(part: .legs))
        let copenhagenInSet = set.exercises.contains { GymCatalog.programme(of: $0.exercise) == .copenhagen }
        #expect(copenhagenInSet)
        // One Copenhagen set logged this week (inside a gym set) uses up the maintenance limit of the card too.
        let entry = GymRules.logEntry(GymSessionLog(id: UUID(), date: day(0, hour: 18), request: set.request, exercises: set.exercises.map {
            GymExerciseLog(exercise: $0.exercise, prescription: $0.prescription, sets: [GymSetLog(reps: 5, rating: .right, target: 5)])
        }, minutes: 45, effort: 7), plan: set)
        let p = planner(today: 1, matches: [11], log: [entry])
        #expect(p.history(0).count(WorkoutCategory.copenhagen) == 1)
    }

    // MARK: MD-2 sprint choice and R11

    func context(to: Int, since: Int? = nil, readiness: ReadinessLevel = .green, preparation: Bool = false,
                 pain: [BodyRegion: Int] = [:]) -> WorkoutDayContext {
        var c = WorkoutDayContext(day: day(1), offset: 0, daysToMatch: to, daysSinceMatch: since, teamSession: false,
                                  teamSessionsPerWeek: 2, readiness: readiness, pain: pain)
        c.inPreparation = preparation
        return c
    }

    /// `level` is the index of the workout's next level (0 = the first).
    func evaluate(_ id: WorkoutID, _ c: WorkoutDayContext, level: Int = 0, history: WorkoutHistory = WorkoutHistory()) -> WorkoutAvailability {
        var progress = WorkoutProgress.fresh
        progress.level = level
        return WorkoutRules.evaluate(WorkoutCatalog.workout(id), on: c, progress: progress, history: history)
    }

    @Test func twoDaysBeforeAMatchTheSpeedChoiceIsAccelerationsOrFlyingRuns() {
        let c = context(to: 2)
        #expect(evaluate(.acceleration, c).permit?.variant == .speedLite)
        #expect(evaluate(.maxSpeed, c, level: 1).permit?.variant == .flyingLite)
        // R6's first level is still run at 90-95 %: no flat-out runs two days before a match yet.
        #expect(evaluate(.maxSpeed, c).block == .beforeMatch(needed: 3))
        // Flat out, so after R6's own warm-up with its build-ups, not the shorter one of the accelerations.
        let r6 = WorkoutCatalog.workout(.maxSpeed)
        var second = WorkoutProgress.fresh
        second.level = 1
        var permit = WorkoutPermit()
        permit.variant = .flyingLite
        let anchors = WorkoutAnchors(maxHeartRate: 190)
        let flying = WorkoutFormat.detail(r6, permit: permit, progress: second, anchors: anchors, language: .en)
        let standard = WorkoutFormat.detail(r6, permit: nil, progress: second, anchors: anchors, language: .en)
        #expect(flying.warmUp.map(\.exercise) == standard.warmUp.map(\.exercise))
        #expect(flying.warmUp.count == WorkoutCatalog.warmUpRuns.count + 1)
        #expect(flying.main.count == 1)
        let steps = WorkoutCatalog.flyingLite
        #expect(steps.count == 1 && steps[0].exercise == .flyingSprint && steps[0].reps == 2...3)
        // Not on a day the accelerations are out either, and never an injury promise in any language.
        #expect(evaluate(.maxSpeed, context(to: 2, readiness: .orange), level: 1).block == .speedLiteNeedsGreen)
        for language in AppLanguage.allCases {
            let text = L10n.workouts(language).flyingLite.lowercased()
            for word in ["prevent", "předchá", "verhind", "prévien", "previen", "zapobie", "injury", "zranění", "verletz", "blessure", "lesion", "kontuz"] {
                #expect(!text.contains(word), "\(language): \(word)")
            }
        }
    }

    @Test func theTwentySecondRunsComeOnlyInAPreparationPlanAndNeverWithASoreHamstring() {
        let far = context(to: 8, preparation: true)
        #expect(evaluate(.sprintEndurance, far).isAllowed)
        #expect(evaluate(.sprintEndurance, context(to: 8)).block == .preparationOnly)
        #expect(evaluate(.sprintEndurance, context(to: 8, preparation: true, pain: [.hamstring: 1])).block == .sore(.hamstring))
        // The usual match window of a hard session still holds.
        #expect(evaluate(.sprintEndurance, context(to: 2, preparation: true)).block == .beforeMatch(needed: 3))
        // 6, 7 and 8 runs of 20 s with 2 min rest.
        let workout = WorkoutCatalog.workout(.sprintEndurance)
        #expect(workout.levels.map { $0[0].reps } == [6...6, 7...7, 8...8])
        #expect(workout.levels.allSatisfy { $0[0].work == .seconds(20...20) && $0[0].rest?.seconds == 120...120 })
        #expect(workout.id.code == "R11")
        #expect(WorkoutGoal.repeatedSprints.workouts.contains(.sprintEndurance))
        // Once a week, even where the cap of the hard conditioning sessions is two (one team session a week).
        var oneTeam = far
        oneTeam.teamSessionsPerWeek = 1
        let done = ActivityLogEntry(day: day(0, hour: 18), kind: workout.logKind, done: true, workout: .sprintEndurance, minutes: 40, effort: 9)
        #expect(evaluate(.sprintEndurance, oneTeam).isAllowed)
        #expect(evaluate(.sprintEndurance, oneTeam, history: WorkoutHistory(week: [done])).block == .weeklyLimit(1))
    }

    @Test func thePreparationWeeksComeFromARunningPreSeasonPlan() {
        func snapshot(_ plan: TrainingPlan, at today: Date) -> PlanSnapshot {
            TrainingPlanner.snapshot(plan, today: today, teamPerWeek: 2, readiness: .green, loadWellAbove: false, log: [],
                                     calendar: calendar, language: .en, ambition: .improve)
        }
        let pre = TrainingPlan(kind: .preseason, start: monday, weeks: 4)
        let weeks = snapshot(pre, at: day(2, hour: 10)).preparationWeeks(calendar: calendar)
        #expect(weeks.count == 4)
        #expect(weeks.first == DateInterval(start: day(0), end: day(7)))
        #expect(snapshot(TrainingPlan(kind: .inSeason, start: monday, weeks: nil), at: day(2, hour: 10)).preparationWeeks(calendar: calendar).isEmpty)
        #expect(snapshot(TrainingPlan(kind: .comeback, start: monday, weeks: 3), at: day(2, hour: 10)).preparationWeeks(calendar: calendar).isEmpty)
        #expect(snapshot(pre, at: day(60, hour: 10)).preparationWeeks(calendar: calendar).isEmpty)
        var p = planner(today: 2, matches: [])
        #expect(p.availability(.sprintEndurance).block == .preparationOnly)
        p.preparationWeeks = weeks
        #expect(p.availability(.sprintEndurance).isAllowed)
        #expect(p.availability(.sprintEndurance, offset: 40).block == .preparationOnly)
    }

    // MARK: Wording

    @Test func theBikeIsTheGentleChoiceNotTheLessInterferingOne() {
        for language in AppLanguage.allCases {
            let text = L10n.workouts(language).noteConsiderBike
            #expect(!text.isEmpty)
        }
        let en = L10n.workouts(.en).noteConsiderBike
        #expect(en.contains("spares your legs"))
        #expect(en.contains("Running suits football fitness better"))
        #expect(!en.contains("in the way of strength"))
        #expect(!L10n.workouts(.cs).noteConsiderBike.contains("se silou"))
    }

    @Test func theGapBetweenStrengthAndConditioningIsThreeHoursAndSixIsBetter() {
        for language in AppLanguage.allCases {
            for text in [L10n.workouts(language).timingAfterTeamOrApart, L10n.schedule(language).timingAfterTeamTraining] {
                let numbers = AdviceWorld.numbers(text)
                #expect(numbers.contains(3) && numbers.contains(6), "\(language): \(text)")
                #expect((numbers.firstIndex(of: 3) ?? 9) < (numbers.firstIndex(of: 6) ?? 0), "\(language): \(text)")
            }
        }
    }
}
