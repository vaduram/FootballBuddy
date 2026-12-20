@testable import AppCore
import Foundation
import Testing

/// The extra-workout library (WORKOUTS.md §3–§6): catalogue, decision table, anchors, progression,
/// load and wording.
struct WorkoutLibraryTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    /// Tuesday 2026-12-01 plus `offset` days, at `hour` UTC.
    func day(_ offset: Int, hour: Int = 0) -> Date {
        let tuesday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1))!
        return calendar.date(byAdding: .hour, value: 24 * offset + hour, to: tuesday)!
    }

    func w(_ id: WorkoutID) -> Workout { WorkoutCatalog.workout(id) }

    func context(to: Int?, since: Int?, team: Bool = false, perWeek: Int = 2, readiness: ReadinessLevel = .green,
                 offset: Int = 0, pain: [BodyRegion: Int] = [:]) -> WorkoutDayContext {
        WorkoutDayContext(day: day(0), offset: offset, daysToMatch: to, daysSinceMatch: since, teamSession: team,
                          teamSessionsPerWeek: perWeek, readiness: readiness, pain: pain)
    }

    func block(_ id: WorkoutID, _ c: WorkoutDayContext, progress: WorkoutProgress? = nil,
               history: WorkoutHistory = WorkoutHistory()) -> WorkoutBlock? {
        WorkoutRules.evaluate(w(id), on: c, progress: progress ?? habituated(id), history: history).block
    }

    func permit(_ id: WorkoutID, _ c: WorkoutDayContext, history: WorkoutHistory = WorkoutHistory()) -> WorkoutPermit? {
        WorkoutRules.evaluate(w(id), on: c, progress: habituated(id), history: history).permit
    }

    /// A player who has done the workout for a while, so novelty and build-up rules stay out of the way.
    func habituated(_ id: WorkoutID) -> WorkoutProgress {
        WorkoutProgress(level: 0, levels: w(id).levels.count, exposures: 6, lastDone: day(-7), step: .repeatLevel,
                        phase: [.nordic, .copenhagen].contains(id) ? .maintenance : .standard, deloadWeek: false)
    }

    func done(_ id: WorkoutID, _ offset: Int, effort: Int? = nil, minutes: Int? = nil) -> ActivityLogEntry {
        ActivityLogEntry(day: day(offset, hour: minutes == nil ? 0 : 18), kind: w(id).logKind, done: true, workout: id, minutes: minutes,
                         effort: effort ?? w(id).targetEffort.upperBound)
    }

    // MARK: Catalogue

    @Test func catalogueHasAllTwentyEightResearchWorkoutsAndTheBodyAreaProgrammes() {
        let codes = Set(WorkoutCatalog.all.filter { !$0.id.code.hasPrefix("B") }.map(\.id.code))
        let expected = Set((1...11).map { "R\($0)" } + (1...8).map { "S\($0)" } + ["C1", "C2"] + (1...6).map { "X\($0)" } + ["M1"])
        #expect(expected.count == 28)
        #expect(codes == expected)
        #expect(WorkoutCatalog.bodyAreas == [.ankleBalance, .copenhagen, .nordic, .calfStrength, .kneeStrength, .backTrunk])
        for id in WorkoutCatalog.bodyAreas { #expect(w(id).isBodyArea, "\(id.code)") }
    }

    @Test func everyWorkoutHasStepsDoseSourcesAndAWindow() {
        for workout in WorkoutCatalog.all {
            let code = workout.id.code
            #expect(!workout.levels.isEmpty && workout.levels.allSatisfy { !$0.isEmpty }, "\(code) has no main set")
            #expect(!workout.sources.isEmpty, "\(code) has no source")
            #expect((0...10).contains(workout.targetEffort.lowerBound) && (0...10).contains(workout.targetEffort.upperBound))
            #expect(workout.weeklyMax >= 1, "\(code)")
            #expect(workout.minutes.lowerBound >= 1 && workout.minutes.upperBound <= 60, "\(code) \(workout.minutes)")
            #expect(workout.window.before >= 1 && workout.window.after >= 1, "\(code) may sit on match day")
            for step in workout.levels.joined() {
                #expect(step.sets != nil || step.reps != nil || step.work != nil, "\(code) \(step.exercise) has no dose")
            }
            for language in AppLanguage.allCases {
                let text = L10n.workouts(language).workout(workout.id)
                #expect(text.all.allSatisfy { !$0.isEmpty }, "\(code) \(language)")
            }
        }
    }

    @Test func everyWorkoutButTheBodyAreaOnesSitsInAGoalMenu() {
        let inMenus = Set(WorkoutGoal.allCases.flatMap(\.workouts))
        for workout in WorkoutCatalog.all where !workout.isBodyArea || workout.id == .nordic || workout.id == .copenhagen {
            #expect(inMenus.contains(workout.id), "\(workout.id.code) is unreachable")
        }
        for activity in WorkoutActivity.allCases { #expect(!activity.goals.isEmpty, "\(activity)") }
        #expect(WorkoutGoal.acceleration.workouts.first == .acceleration)
    }

    /// X6 is a hard class, so it keeps 3 days away like the others. R7-lite and
    /// NHE maintenance (low leg cost) are the two exceptions, tested with MD-2.
    @Test func hardWorkoutsKeepThreeDaysFromBothMatches() {
        for workout in WorkoutCatalog.all where workout.workoutClass.isHard && ![.acceleration, .nordic].contains(workout.id) {
            for c in [context(to: 2, since: nil), context(to: 6, since: 2)] {
                #expect(!WorkoutRules.evaluate(workout, on: c, progress: habituated(workout.id)).isAllowed, "\(workout.id.code)")
            }
        }
    }

    // MARK: Decision table A: match calendar

    @Test func matchDayAllowsNothing() {
        for workout in WorkoutCatalog.all {
            #expect(block(workout.id, context(to: 0, since: nil)) == .matchDay)
            #expect(block(workout.id, context(to: 6, since: 0)) == .matchDay)
        }
    }

    @Test func matchMinusOneAllowsOnlyShortMobility() {
        let c = context(to: 1, since: nil)
        #expect(permit(.mobility, c)?.minutesCap == 15)
        #expect(permit(.mobility, c)?.minutes(for: w(.mobility)) == 10...15)
        for workout in WorkoutCatalog.all where workout.id != .mobility {
            #expect(block(workout.id, c) == .matchTomorrow, "\(workout.id.code)")
        }
    }

    @Test func matchMinusTwoAllowsEasyLowLegAndTheSpeedLite() {
        let c = context(to: 2, since: nil)
        #expect(block(.fourByFour, c) == .beforeMatch(needed: 3))
        #expect(block(.heavyLegs, c) == .beforeMatch(needed: 3))
        #expect(permit(.easyRun, c)?.minutesCap == 30)
        #expect(permit(.easyRun, c)?.minutes(for: w(.easyRun)) == 30...30)
        #expect(permit(.upperBody, c) != nil)
        #expect(permit(.coreCircuit, c) != nil)
        #expect(permit(.easySpin, c) != nil)
        // NHE maintenance is low-leg; its build-up and Copenhagen's first weeks are not (§4.1).
        #expect(permit(.nordic, c) != nil)
        let buildUp = WorkoutProgress(level: 0, levels: 4, exposures: 3, lastDone: day(-3), step: .repeatLevel, phase: .buildUp,
                                      deloadWeek: false)
        #expect(block(.nordic, c, progress: buildUp) == .beforeMatch(needed: 3))
        #expect(block(.copenhagen, c, progress: buildUp) == .beforeMatch(needed: 3))
        // Product decision: R7-lite on MD-2 with green readiness and 3 days since the last match.
        #expect(permit(.acceleration, c)?.variant == .speedLite)
        #expect(permit(.acceleration, context(to: 2, since: 4))?.variant == .speedLite)
        #expect(block(.acceleration, context(to: 2, since: nil, readiness: .orange)) == .speedLiteNeedsGreen)
        #expect(block(.acceleration, context(to: 2, since: nil, readiness: .unknown)) == .speedLiteNeedsGreen)
        // A later MD-2 has no readiness yet: it fits if that morning turns out green; the search for the nearest day sees it.
        let later = context(to: 2, since: nil, readiness: .unknown, offset: 1)
        #expect(permit(.acceleration, later)?.variant == .speedLite)
        #expect(block(.acceleration, context(to: 2, since: nil, readiness: .orange, offset: 1)) == .speedLiteNeedsGreen)
        // P17 (Dec 2026): flying runs are the other half of the choice, under the same conditions, once the player is past
        // R6's first level (still run at 90-95 %).
        let second = WorkoutProgress(level: 1, levels: 3, exposures: 6, lastDone: day(-7), step: .repeatLevel, phase: .standard,
                                     deloadWeek: false)
        func flying(_ c: WorkoutDayContext) -> WorkoutAvailability { WorkoutRules.evaluate(w(.maxSpeed), on: c, progress: second) }
        #expect(flying(c).permit?.variant == .flyingLite)
        #expect(flying(c).permit?.minutes(for: w(.maxSpeed)) == 20...25)
        #expect(flying(context(to: 2, since: 4)).permit?.variant == .flyingLite)
        #expect(flying(context(to: 2, since: nil, readiness: .orange)).block == .speedLiteNeedsGreen)
        #expect(flying(context(to: 2, since: nil, readiness: .unknown)).block == .speedLiteNeedsGreen)
        #expect(flying(context(to: 2, since: 2)).block != nil)
        #expect(flying(context(to: 2, since: nil, pain: [.hamstring: 1])).block == .sore(.hamstring))
        #expect(block(.maxSpeed, c) == .beforeMatch(needed: 3))
        // The repeated sprints and the intervals are still kept three days away.
        #expect(block(.repeatedSprints, c) == .beforeMatch(needed: 3))
    }

    /// The page names the class of the phase: NHE maintenance is no longer "hard on the legs".
    @Test func theClassLabelFollowsThePhase() {
        func label(_ phase: WorkoutPhase) -> String {
            let progress = WorkoutProgress(level: 0, levels: 4, exposures: 5, lastDone: day(-3), step: .repeatLevel, phase: phase,
                                           deloadWeek: false)
            return WorkoutFormat.detail(w(.nordic), permit: nil, progress: progress, anchors: WorkoutAnchors(maxHeartRate: 190),
                                        language: .en).classLabel
        }
        #expect(label(.buildUp) == L10n.workouts(.en).workoutClass(.hardNeuromuscular))
        #expect(label(.maintenance) == L10n.workouts(.en).workoutClass(.lowLeg))
    }

    /// The window X6 declares is the one the rules apply (a hard class keeps 3 days from both matches).
    @Test func swimIntervalsDeclareTheWindowTheRulesApply() {
        #expect(w(.swimIntervals).window == MatchWindow(before: 3, after: 3))
        #expect(block(.swimIntervals, context(to: 2, since: nil)) == .beforeMatch(needed: 3))
        #expect(block(.swimIntervals, context(to: 6, since: 2)) == .afterMatch(needed: 3))
    }

    /// R7 protocol: 10–12 sprints in all on every level.
    @Test func accelerationLevelsHaveTenToTwelveSprints() {
        for level in w(.acceleration).levels {
            let sprints = level.compactMap(\.reps?.upperBound).reduce(0, +)
            #expect((10...12).contains(sprints))
        }
    }

    @Test func speedLiteIsShortAndSaysItIsInferred() {
        let workout = w(.acceleration)
        var permit = WorkoutPermit()
        permit.variant = .speedLite
        let detail = WorkoutFormat.detail(workout, permit: permit, progress: habituated(.acceleration),
                                          anchors: WorkoutAnchors(maxHeartRate: 190), language: .en)
        #expect(detail.main.count == 1)
        #expect(detail.main[0].dose == "4–6 × 10–20 m")
        #expect(detail.whyNotes.first?.contains("inferred") == true)
        #expect(detail.evidence == L10n.workouts(.en).evidence(.d))
    }

    @Test func matchMinusThreeAllowsOneHardExtra() {
        let c = context(to: 3, since: nil)
        #expect(permit(.fourByFour, c) != nil)
        #expect(permit(.heavyLegs, c) != nil)
        let history = WorkoutHistory(week: [done(.heavyLegs, 0)], today: [done(.heavyLegs, 0)])
        #expect(block(.fourByFour, c, history: history) == .oneHardPerDay)
        #expect(permit(.coreCircuit, c, history: history) != nil)
        #expect(permit(.fourByFour, context(to: 4, since: nil), history: history) != nil)
    }

    @Test func dayAfterMatchIsRecoveryAndTheTopUpForSubstitutes() {
        var c = context(to: 6, since: 1)
        #expect(block(.easyRun, c) == .dayAfterMatch)
        #expect(block(.coreCircuit, c) == .dayAfterMatch)
        #expect(permit(.easySpin, c)?.minutesCap == 25)
        #expect(permit(.easySwim, c) != nil)
        #expect(block(.topUp, c) == .notShortAppearance)
        c.shortAppearance = true
        #expect(permit(.topUp, c) != nil)
        // X5 still needs four days to the next match.
        var close = context(to: 3, since: 1)
        close.shortAppearance = true
        #expect(block(.topUp, close) == .congested || block(.topUp, close) == .beforeMatch(needed: 4))
    }

    @Test func twoDaysAfterMatchAllowsRecoveryAndLowLegUnlessTheTeamTrains() {
        let c = context(to: 5, since: 2)
        #expect(permit(.upperBody, c) != nil)
        #expect(permit(.coreCircuit, c) != nil)
        #expect(block(.fourByFour, c) == .afterMatch(needed: 3))
        #expect(block(.easyRun, c) == .afterMatch(needed: 3))
        #expect(block(.upperBody, context(to: 5, since: 2, team: true)) == .teamAfterMatch)
    }

    /// G18 (decided 4 Dec 2026): two days after a match with team training, M1 and the recovery routines B1 and B4 fit;
    /// everything else keeps the reason.
    @Test func teamTrainingTwoDaysAfterAMatchLeavesMobilityAndTheRecoveryRoutines() {
        let c = context(to: 5, since: 2, team: true)
        #expect(WorkoutRules.teamAfterMatchOptions == [.mobility, .ankleBalance, .backTrunk])
        for id in [WorkoutID.mobility, .ankleBalance, .backTrunk] {
            let open = permit(id, c) != nil
            #expect(open, "\(id.code)")
        }
        for id in [WorkoutID.calfStrength, .kneeStrength, .upperBody, .coreCircuit, .copenhagen, .nordic, .easySpin, .easySwim,
                   .recoveryJog, .easyRun] {
            let reason = block(id, c) == .teamAfterMatch
            #expect(reason, "\(id.code)")
        }
        #expect(WorkoutFormat.block(.teamAfterMatch, language: .en)
            == "Team training two days after the match: today only mobility, ankle balance or back and trunk.")
    }

    @Test func threeDaysAfterMatchNeedsNormalReadinessAndLegs() {
        #expect(permit(.fourByFour, context(to: 5, since: 3)) != nil)
        #expect(block(.fourByFour, context(to: 5, since: 3, readiness: .orange)) == .notReadyAfterMatch)
        var sore = context(to: 5, since: 3)
        sore.soreness = 2
        #expect(block(.heavyLegs, sore) == .notReadyAfterMatch)
        #expect(permit(.upperBody, sore) != nil)
        // WORKOUTS.md 3.2 A: hard work on MD+3 only with readiness green; unknown is not green.
        let unknown = context(to: 5, since: 3, readiness: .unknown)
        #expect(block(.fourByFour, unknown) == .notReadyAfterMatch)
        #expect(permit(.easyRun, unknown) != nil)
    }

    @Test func congestedWeekKeepsOnlyRecoveryAndLowLeg() {
        let c = context(to: 3, since: 1)
        #expect(block(.fourByFour, c) == .congested)
        #expect(block(.easyRun, c) == .congested)
        #expect(permit(.easySpin, c) != nil)
    }

    @Test func farFromMatchesEverythingFits() {
        let c = context(to: 5, since: 4)
        for id in [WorkoutID.fourByFour, .fifteenFifteen, .heavyLegs, .plyometrics, .maxSpeed, .acceleration, .easyRun,
                   .bikeFourByFour, .bikeSprints, .upperBody, .coreCircuit, .mobility, .ankleBalance, .kneeStrength] {
            #expect(permit(id, c) != nil, "\(id.code): \(String(describing: block(id, c)))")
        }
    }

    // MARK: Decision table B: state overlays

    @Test func readinessGatesHardWork() {
        let red = context(to: 6, since: nil, readiness: .red)
        #expect(block(.easyRun, red) == .readinessRed)
        #expect(block(.coreCircuit, red) == .readinessRed)
        #expect(permit(.easySpin, red) != nil)
        let orange = context(to: 6, since: nil, readiness: .orange)
        #expect(block(.heavyLegs, orange) == .readinessOrange)
        #expect(block(.fourByFour, orange) == .readinessOrange)
        #expect(permit(.easyRun, orange) != nil)
        var short = context(to: 6, since: nil)
        short.lastNightHours = 5
        #expect(block(.fourByFour, short) == .shortNight)
        var sore = context(to: 6, since: nil)
        sore.soreness = 2
        #expect(block(.plyometrics, sore) == .soreLegs)
        #expect(permit(.easySpin, sore) != nil)
    }

    @Test func residualFatigueAndHardStreakKeepHardExtrasOut() {
        var light = context(to: 6, since: nil)
        light.restCeiling = .light
        #expect(block(.fourByFour, light) == .restDay(.light))
        #expect(permit(.easyRun, light)?.minutesScale == WorkoutRules.lightFatigueScale)
        light.offset = 1
        #expect(block(.heavyLegs, light) == .restDay(.light))
        light.offset = 2
        light.restCeiling = nil
        #expect(permit(.heavyLegs, light) != nil)

        var recovery = context(to: 6, since: nil)
        recovery.restCeiling = .recovery
        #expect(block(.coreCircuit, recovery) == .restDay(.recovery))
        #expect(permit(.easySpin, recovery) != nil)
        var week = context(to: 6, since: nil, offset: 3)
        week.fatigueRecoveryThisWeek = true
        #expect(block(.fourByFour, week) == .restDay(.recovery))
        #expect(permit(.heavyLegs, week) != nil)
        // The week keeps one strength session; the second, jumps and sprints wait.
        let strength = WorkoutHistory(week: [done(.heavyLegs, -1)])
        #expect(block(.heavyLegs, week, history: strength) == .restDay(.recovery))
        #expect(block(.plyometrics, week) == .restDay(.recovery))
        #expect(block(.repeatedSprints, week) == .restDay(.recovery))

        var streak = context(to: 6, since: nil)
        streak.hardDayStreak = 2
        #expect(block(.fourByFour, streak) == .hardStreak(2))
        #expect(permit(.easySpin, streak) != nil)
    }

    @Test func weekWellAboveUsualKeepsOnlyTheWeeklyStrength() {
        var c = context(to: 6, since: nil)
        c.loadRatio = 1.4
        #expect(block(.fourByFour, c) == .loadHigh)
        #expect(block(.plyometrics, c) == .loadHigh)
        #expect(permit(.heavyLegs, c)?.minutesScale == WorkoutRules.highLoadScale)
        let history = WorkoutHistory(week: [done(.minimalLegs, -1)])
        #expect(block(.heavyLegs, c, history: history) == .loadHigh)
        #expect(permit(.easyRun, c) != nil)
    }

    // MARK: Team days and weekly caps

    @Test func hardIntervalsOnTeamDaysOnlyForSingleSessionWeeks() {
        let single = context(to: 4, since: nil, team: true, perWeek: 1)
        #expect(permit(.fourByFour, single)?.timing == .afterTeam)
        #expect(permit(.bikeFourByFour, single)?.timing == .afterTeam)
        #expect(block(.fourByFour, context(to: 4, since: nil, team: true, perWeek: 2)) == .teamDay)
        #expect(block(.fourByFour, context(to: 4, since: nil, team: true, perWeek: 3)) == .teamCarriesIntervals(teamSessions: 3))
        // Three days from both matches: MD+2 and MD-2 stay closed even for single-session weeks.
        #expect(block(.fourByFour, context(to: 2, since: nil, team: true, perWeek: 1)) == .beforeMatch(needed: 3))
        #expect(block(.fourByFour, context(to: 5, since: 2, team: true, perWeek: 1)) == .teamAfterMatch)
        #expect(block(.easyRun, single) == .teamDay)
        #expect(block(.smallSidedGame, single) == .teamDay)
        #expect(permit(.heavyLegs, context(to: 4, since: nil, team: true))?.timing == .afterTeamOrApart)
        #expect(permit(.maxSpeed, context(to: 4, since: nil, team: true))?.timing == .afterTeamWithoutSprints)
        #expect(permit(.coreCircuit, context(to: 4, since: nil, team: true))?.timing == nil)
    }

    /// Table D: recovery extras at most 3 a week in total, each within its own frequency.
    @Test func recoveryExtrasShareAWeeklyLimitOfThree() {
        let c = context(to: 5, since: nil)
        let twoMobility = WorkoutHistory(week: [done(.mobility, -2), done(.mobility, -1)])
        #expect(permit(.easySwim, c, history: twoMobility) != nil)
        let three = WorkoutHistory(week: [done(.mobility, -3), done(.mobility, -2), done(.easySpin, -1)])
        #expect(block(.easySwim, c, history: three) == .weeklyLimit(3))
        let twoSwims = WorkoutHistory(week: [done(.easySwim, -3), done(.easySwim, -1)])
        #expect(block(.easySwim, c, history: twoSwims) == .weeklyLimit(2))
    }

    @Test func weeklyCapsFollowTheTeamSessions() {
        let three = context(to: 5, since: nil, perWeek: 3)
        #expect(block(.fourByFour, three) == .teamCarriesIntervals(teamSessions: 3))
        let two = context(to: 5, since: nil, perWeek: 2)
        let oneHard = WorkoutHistory(week: [done(.bikeSprints, -1)])
        #expect(block(.fourByFour, two, history: oneHard) == .weeklyLimit(1))
        #expect(permit(.fourByFour, context(to: 5, since: nil, perWeek: 1), history: oneHard) != nil)
        let strength = WorkoutHistory(week: [done(.heavyLegs, -2)])
        #expect(block(.singleLeg, two, history: strength) == .weeklyLimit(1))
        #expect(WorkoutRules.evaluate(w(.singleLeg), on: two, goal: .legStrength, progress: habituated(.singleLeg),
                                      history: strength).isAllowed)
        var low = two
        low.lowLoadTwoWeeks = true
        #expect(permit(.fourByFour, low, history: oneHard) != nil)
    }

    @Test func newEccentricWorkNeedsFourDaysToTheMatch() {
        let fresh = WorkoutProgress.fresh
        #expect(WorkoutRules.evaluate(w(.heavyLegs), on: context(to: 3, since: nil), progress: fresh).block == .newExercise)
        let allowed = WorkoutRules.evaluate(w(.heavyLegs), on: context(to: 4, since: nil), progress: fresh).permit
        #expect(allowed?.notes.contains(.firstSessions) == true)
        #expect(WorkoutRules.evaluate(w(.fourByFour), on: context(to: 3, since: nil), progress: fresh).isAllowed)
    }

    // MARK: Decision table C: sore regions

    @Test func soreRegionExcludesTheWorkoutsThatLoadIt() {
        var c = context(to: 6, since: nil)
        c.pain = [.hamstring: 2]
        #expect(block(.fourByFour, c) == .sore(.hamstring))
        #expect(block(.nordic, c) == .sore(.hamstring))
        #expect(block(.maxSpeed, c) == .sore(.hamstring))
        #expect(block(.topUp, c) == .sore(.ankle) || block(.topUp, c) == .sore(.hamstring))
        #expect(permit(.bikeFourByFour, c) != nil)
        #expect(permit(.coreCircuit, c) != nil)
        #expect(permit(.ankleBalance, c) != nil)
        c.pain = [.groin: 1]
        #expect(block(.easySwim, c) == .sore(.groin))
        #expect(block(.copenhagen, c) == .sore(.groin))
        c.pain = [.ankle: 3]
        #expect(block(.easyRun, c) == .sore(.ankle))
        #expect(block(.ankleBalance, c) == .sore(.ankle))
        #expect(permit(.easySpin, c) != nil)
        c.pain = [.knee: 0]
        #expect(permit(.plyometrics, c) != nil)
    }

    @Test func aSoreAreaNeverChangesHowAnExerciseIsDone() {
        let calm = context(to: 6, since: nil)
        for region in BodyRegion.allCases {
            var sore = calm
            sore.pain = [region: 2]
            for workout in WorkoutCatalog.all {
                guard let permit = permit(workout.id, sore) else { continue }
                #expect(permit.notes == self.permit(workout.id, calm)?.notes, "\(workout.id.code) \(region)")
                #expect(permit.variant == self.permit(workout.id, calm)?.variant, "\(workout.id.code) \(region)")
            }
        }
        var knee = calm
        knee.pain = [.knee: 1]
        #expect(block(.copenhagen, knee) == .sore(.knee))
        var groin = calm
        groin.pain = [.groin: 1]
        #expect(block(.easySwim, groin) == .sore(.groin))
        #expect(block(.swimIntervals, groin) == .sore(.groin))
        for language in AppLanguage.allCases {
            let text = WorkoutFormat.block(.sore(.knee), language: language)
            #expect(!text.isEmpty)
        }
    }

    @Test func painAtFourOrMoreLeavesOnlyRecoveryAndAskForAProfessional() {
        var c = context(to: 6, since: nil)
        c.pain = [.ankle: 5]
        #expect(c.painStop)
        #expect(block(.easyRun, c) == .painStop)
        #expect(block(.coreCircuit, c) == .painStop)
        #expect(block(.ankleBalance, c) == .painStop)
        #expect(block(.recoveryJog, c) == .painStop)
        #expect(permit(.easySpin, c) != nil)
        #expect(permit(.easySwim, c) != nil)
        #expect(permit(.mobility, c) != nil)
        c.pain = [.knee: 4]
        #expect(block(.easySpin, c) == .painStop)
        // The pain log reports 10 for every area after an emergency answer or a head knock: nothing at all, and it says so.
        c.pain = Dictionary(uniqueKeysWithValues: BodyRegion.allCases.map { ($0, 10) })
        for workout in WorkoutCatalog.all { #expect(block(workout.id, c) == .painLogStop, "\(workout.id.code)") }
        for language in AppLanguage.allCases {
            #expect(WorkoutFormat.block(.painStop, language: language) == L10n.workouts(language).painStopMessage)
        }
        #expect(L10n.workouts(.en).painStopMessage.contains("See a professional if it persists"))
    }

    // MARK: Planner: nearest day, goals, activities

    func planner(matches: [Int], schedule: WeeklySchedule = WeeklySchedule(sessions: []), readiness: ReadinessLevel = .green,
                 log: [ActivityLogEntry] = [], pain: [BodyRegion: Int] = [:]) -> WorkoutPlanner {
        WorkoutPlanner(today: day(0, hour: 9), calendar: calendar, matchDays: Set(matches.map { day($0) }), schedule: schedule,
                       readiness: readiness, pain: pain, log: log)
    }

    /// §3.2 A and §4.1: MD-3 takes one hard extra; NHE maintenance is low leg cost, its build-up is hard.
    @Test func nordicMaintenanceIsNotTheHardExtraOfMatchDayMinusThree() {
        let morning = ActivityLogEntry(day: day(0, hour: 8), kind: .gymStrength, done: true, workout: .nordic, minutes: 6, effort: 5)
        let habituated = stride(from: -35, through: -3, by: 4).map { done(.nordic, $0, effort: 5) } + [morning]
        let maintenance = planner(matches: [3], log: habituated)
        #expect(maintenance.progress(w(.nordic)).phase == .maintenance)
        #expect(maintenance.availability(.fourByFour).isAllowed)

        let buildUp = planner(matches: [3], log: [done(.nordic, -6, effort: 5), morning])
        #expect(buildUp.availability(.fourByFour).block == .oneHardPerDay)
    }

    @Test func tuesdayBeforeASundayMatchOffersRunningAndStrength() {
        let p = planner(matches: [5])
        #expect(p.context(0).daysToMatch == 5)
        #expect(p.availability(.fourByFour).isAllowed)
        #expect(p.availability(.heavyLegs).isAllowed)
        #expect(p.status(.running) == .open)
        #expect(p.status(.gym) == .open)
        #expect(WorkoutFormat.headline(p.context(0), calendar: calendar, language: .en) == "Match on Sunday, in 5 days.")
        #expect(WorkoutFormat.headline(p.context(0), calendar: calendar, language: .cs) == "Zápas v neděli, za 5 dní.")
    }

    @Test func blockedGoalSaysWhyAndTheNearestDay() {
        // Match on Thursday: Tuesday is MD-2, intervals next fit on Sunday (MD+3).
        let p = planner(matches: [2], readiness: .unknown)
        let status = p.status(.vo2max)
        #expect(!status.isAllowed)
        #expect(status.block == .beforeMatch(needed: 3))
        #expect(status.nextDay == day(5))
        #expect(status.alternatives.contains(.easyRun))
        #expect(WorkoutFormat.next(status.nextDay, today: day(0), calendar: calendar, language: .en) == "Next possible: on Sunday.")
        #expect(WorkoutFormat.next(nil, today: day(0), calendar: calendar, language: .en) == "Not in the next two weeks.")
        #expect(p.status(.running) == .easyOnly)
        #expect(p.hardBlockToday == .beforeMatch(needed: 3))
        #expect(WorkoutFormat.summary(p, language: .en) == "Only easy sessions today. Needs 3 days before the match.")
        #expect(WorkoutFormat.summary(planner(matches: [5]), language: .en) == "Easy and hard sessions fit today.")
        #expect(WorkoutFormat.summary(planner(matches: [1]), language: .en) == nil)
        #expect(WorkoutFormat.summary(planner(matches: [5], pain: [.knee: 6]), language: .en) == L10n.workouts(.en).painStopMessage)
        #expect(p.status(.aerobicBase).isAllowed)
    }

    @Test func weeklyCapMovesTheNearestDayToNextWeek() {
        let p = planner(matches: [12], schedule: WeeklySchedule(sessions: [TeamSession(weekday: 4, startMinutes: 1080),
                                                                           TeamSession(weekday: 5, startMinutes: 1080)]),
                        log: [done(.fourByFour, -1)])
        #expect(p.availability(.fifteenFifteen) == .blocked(.weeklyLimit(1)))
        // Next Monday starts a new week (the week calendar starts on Monday).
        #expect(p.nextDay(.fifteenFifteen) == day(6))
    }

    @Test func plannerCarriesSoreRegionsAndNoDayWhileSore() {
        let p = planner(matches: [9], pain: [.hamstring: 2])
        #expect(p.availability(.nordic) == .blocked(.sore(.hamstring)))
        #expect(p.nextDay(.nordic) == nil)
    }

    @Test func shortAppearanceOpensTheTopUpTheDayAfter() {
        var p = planner(matches: [-1, 6])
        p.lastMatch = MatchExposure(day: day(-1), minutes: 30, load: nil, typicalLoad: 720)
        #expect(p.availability(.topUp).isAllowed)
        p.lastMatch = MatchExposure(day: day(-1), minutes: 80, load: nil, typicalLoad: 720)
        #expect(p.availability(.topUp) == .blocked(.notShortAppearance))
    }

    /// MD+1 after a short appearance: the headline doesn't say "recovery only" while the top-up fits (§3.2 A, X5).
    @Test func dayAfterAShortAppearanceTheHeadlineNamesTheTopUp() {
        let s = L10n.workouts(.en)
        var p = planner(matches: [-1, 6])
        p.lastMatch = MatchExposure(day: day(-1), minutes: 30, load: nil, typicalLoad: 720)
        #expect(WorkoutFormat.headline(p, calendar: calendar, language: .en) == s.dayAfterShortMatchHeadline)
        p.lastMatch = MatchExposure(day: day(-1), minutes: 80, load: nil, typicalLoad: 720)
        #expect(WorkoutFormat.headline(p, calendar: calendar, language: .en) == s.dayAfterMatchHeadline)
        // The next match in 3 days keeps the top-up out (MD-4 at the earliest).
        var near = planner(matches: [-1, 3])
        near.lastMatch = MatchExposure(day: day(-1), minutes: 30, load: nil, typicalLoad: 720)
        #expect(!near.availability(.topUp).isAllowed)
        #expect(WorkoutFormat.headline(near, calendar: calendar, language: .en) == s.dayAfterMatchHeadline)
        #expect(WorkoutFormat.headline(planner(matches: [5]), calendar: calendar, language: .en) == "Match on Sunday, in 5 days.")
    }

    /// §3.2 A: MD-2 allows no hard class. The short speed primer fits, but the running row and the line under the
    /// headline both say "easy only", not "Easy and hard" next to "Only easy sessions today".
    @Test func speedPrimerTwoDaysBeforeTheMatchIsNotAHardSession() {
        let p = planner(matches: [2])
        #expect(p.availability(.acceleration).permit?.variant == .speedLite)
        #expect(!p.fitsHardToday(.acceleration))
        #expect(p.status(.running) == .easyOnly)
        #expect(p.status(.gym) == .easyOnly)
        #expect(p.hardBlockToday == .beforeMatch(needed: 3))
        #expect(WorkoutFormat.summary(p, language: .en) == "Only easy sessions today. Needs 3 days before the match.")
    }

    /// NHE maintenance is low leg cost (§4.1): on its own it does not make the gym row "Easy and hard".
    @Test func nordicMaintenanceAloneDoesNotOpenHardSessions() {
        let habituated = stride(from: -35, through: -3, by: 4).map { done(.nordic, $0, effort: 5) }
        let p = planner(matches: [2], readiness: .unknown, log: habituated)
        #expect(p.availability(.nordic).isAllowed)
        #expect(!p.fitsHardToday(.nordic))
        #expect(p.status(.gym) == .easyOnly)
    }

    /// MD+2 with team training (§3.2 A, G18): only M1 and the recovery routines B1 and B4 fit, so the line says "easy only"
    /// with the reason, which names them.
    @Test func twoDaysAfterAMatchWithTeamTrainingLeavesMobility() {
        let tuesday = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 1080)])
        let p = planner(matches: [-2, 9], schedule: tuesday)
        #expect(p.anythingFitsToday)
        #expect(p.status(.mobility) == .easyOnly)
        #expect(p.status(.core) == .closed && p.status(.gym) == .closed && p.status(.running) == .closed)
        for language in AppLanguage.allCases {
            let s = L10n.workouts(language)
            let line = WorkoutFormat.summary(p, language: language) == s.easyOnlyToday(s.blockTeamAfterMatch)
            #expect(line, "\(language)")
        }
        // Readiness red still leaves recovery: easy only, with the reason.
        let red = planner(matches: [9], readiness: .red)
        #expect(red.anythingFitsToday)
        #expect(WorkoutFormat.summary(red, language: .en) == "Only easy sessions today. Several readiness signs are off: recovery only today.")
    }

    /// §3.2 D, T ≥ 3: jumps only in a week without leg strength; the reason says that, not "done 0 times".
    @Test func jumpsWaitForAWeekWithoutLegStrengthAtThreeTeamSessions() {
        let three = context(to: 5, since: nil, perWeek: 3)
        #expect(block(.plyometrics, three) == nil)
        let strength = WorkoutHistory(week: [done(.heavyLegs, -1)])
        #expect(block(.plyometrics, three, history: strength) == .jumpsAfterStrength(teamSessions: 3))
        #expect(WorkoutFormat.block(.jumpsAfterStrength(teamSessions: 3), language: .en)
            == "Leg strength is already done this week: with 3 team sessions a week, no jumps on top.")
    }

    /// The page's "Up to N× a week" is the cap the rules apply, not the catalogue's number.
    @Test func workoutPageNamesTheWeeklyCapTheRulesApply() {
        let two = WeeklySchedule(sessions: [TeamSession(weekday: 2, startMinutes: 1080), TeamSession(weekday: 4, startMinutes: 1080)])
        // Strength done seven weeks ago: the block is over and the in-season cap is one a week.
        let p = planner(matches: [12], schedule: two, log: [done(.heavyLegs, -49)])
        #expect(p.weeklyCap(.heavyLegs) == 1)
        #expect(p.weeklyCap(.heavyLegs, goal: .legStrength) == 2)
        #expect(p.weeklyCap(.copenhagen) == 2)
        #expect(p.weeklyCap(.recoveryJog) == 2)
        #expect(planner(matches: [12]).weeklyCap(.fourByFour) == 2)
        func frequency(_ cap: Int?) -> String? {
            WorkoutFormat.detail(w(.heavyLegs), permit: nil, progress: .fresh, anchors: WorkoutAnchors(maxHeartRate: nil),
                                 weeklyCap: cap, language: .en).frequency
        }
        #expect(frequency(p.weeklyCap(.heavyLegs)) == "Up to 1× a week")
        #expect(frequency(nil) == "Up to 2× a week")
        #expect(frequency(0) == nil)

        let three = WeeklySchedule(sessions: [2, 4, 6].map { TeamSession(weekday: $0, startMinutes: 1080) })
        let strengthDone = planner(matches: [12], schedule: three, log: [done(.heavyLegs, -1)])
        #expect(strengthDone.weeklyCap(.plyometrics) == 0)
        #expect(strengthDone.availability(.plyometrics) == .blocked(.jumpsAfterStrength(teamSessions: 3)))
    }

    /// From the leg-strength goal with two team sessions a week, the second strength session fits (§3.2 D);
    /// the page opened from that goal must evaluate it with the goal too.
    @Test func goalCarriesFromTheListToTheWorkoutPage() {
        let two = WeeklySchedule(sessions: [TeamSession(weekday: 2, startMinutes: 1080), TeamSession(weekday: 4, startMinutes: 1080)])
        let p = planner(matches: [12], schedule: two, log: [done(.heavyLegs, -49), done(.heavyLegs, -1)])
        let listed = p.options(.legStrength).first { $0.id == .heavyLegs }
        #expect(listed?.availability.isAllowed == true)
        #expect(p.availability(.heavyLegs, goal: .legStrength) == listed?.availability)
        #expect(p.availability(.heavyLegs) == .blocked(.weeklyLimit(1)))
    }

    // MARK: Anchors

    /// The note under the heart-rate numbers names where the max comes from (`AppSettings.maxHeartRateBasis`).
    @Test func maxHeartRateNoteNamesItsBasis() {
        func note(_ basis: MaxHeartRateBasis, _ language: AppLanguage) -> String? {
            let anchors = WorkoutAnchors(maxHeartRate: basis == .fallback ? 190 : 200, maxHeartRateBasis: basis)
            return WorkoutFormat.detail(w(.fourByFour), permit: nil, progress: .fresh, anchors: anchors, language: language)
                .anchorNotes.last
        }
        for language in AppLanguage.allCases {
            let s = L10n.workouts(language)
            #expect(note(.measured, language) == s.maxHRMeasured(200))
            // The player's own value is theirs, not an age estimate.
            #expect(note(.custom, language) == s.maxHRMeasured(200))
            #expect(note(.ageEstimate, language) == s.maxHREstimated(200))
            // No year of birth: an assumed 190, not "estimated from your age".
            #expect(note(.fallback, language) == s.maxHRFallback(190))
        }
    }

    /// A failed 30-15 IFT (VIFT under 12 km/h, as the speed zones treat it) doesn't set the run distances.
    @Test func failedThirtyFifteenDoesNotSetTheDistances() {
        func test(_ offset: Int, vift: Double?, kind: FitnessTestKind = .ift3015) -> SessionSummary {
            let record = SessionRecord(kind: .training, startDate: day(offset, hour: 18))
            var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                             context: AnalysisContext(currentYear: 2026)))
            s.fitnessTest = FitnessTestOutcome(kind: kind, viftKmh: vift, complete: true)
            return s
        }
        #expect(WorkoutAnchors.latestVIFT([test(-30, vift: 19), test(-2, vift: 10.5)]) == 19)
        #expect(WorkoutAnchors.latestVIFT([test(-30, vift: 18), test(-2, vift: 19.5)]) == 19.5)
        #expect(WorkoutAnchors.latestVIFT([test(-2, vift: 11)]) == nil)
        #expect(WorkoutAnchors.latestVIFT([test(-2, vift: nil), test(-1, vift: 19, kind: .submax)]) == nil)
    }

    @Test func viftDistancesUseVIFTNotMAS() {
        #expect(WorkoutFormat.meters(percent: 95, viftKmh: 19, seconds: 15, shuttle: false) == 75)
        #expect(WorkoutFormat.meters(percent: 100, viftKmh: 19, seconds: 15, shuttle: false) == 79)
        // 40-m shuttle: three turns at 0.7 s in 30 s at 92 % of 19 km/h.
        #expect(WorkoutFormat.meters(percent: 92, viftKmh: 19, seconds: 30, shuttle: true) == 135)
        let lines = WorkoutFormat.lines(w(.fifteenFifteen).levels[0], anchors: WorkoutAnchors(maxHeartRate: 190, viftKmh: 19),
                                        language: .en)
        #expect(lines[0].dose == "2 × 6 min")
        #expect(lines[0].intensity.first == "95 % of VIFT: 75 m in 15 s")
        #expect(lines[0].rest == ["Between sets: 3 min, walking"])
    }

    @Test func withoutVIFTTheRunsGoByEffortAndSuggestTheTest() {
        let detail = WorkoutFormat.detail(w(.fifteenFifteen), permit: WorkoutPermit(), progress: .fresh,
                                          anchors: WorkoutAnchors(maxHeartRate: 190), language: .en)
        #expect(detail.suggestsFitnessTest)
        #expect(detail.main[0].intensity.first == "fast but relaxed, not a sprint")
        #expect(detail.anchorNotes.contains(L10n.workouts(.en).noVIFT))
        let tested = WorkoutFormat.detail(w(.fifteenFifteen), permit: WorkoutPermit(), progress: .fresh,
                                          anchors: WorkoutAnchors(maxHeartRate: 190, viftKmh: 19), language: .en)
        #expect(!tested.suggestsFitnessTest)
        #expect(tested.anchorNotes.first == "Distances from your VIFT of 19 km/h (30-15 IFT).")
    }

    @Test func heartRateRangesComeFromMaxHeartRate() {
        #expect(WorkoutFormat.beats(90...95, max: 190) == 171...181)
        let lines = WorkoutFormat.lines(w(.fourByFour).levels[1], anchors: WorkoutAnchors(maxHeartRate: 190), language: .en)
        #expect(lines[0].dose == "4 × 4 min")
        #expect(lines[0].intensity == ["90–95 % of max HR (171–181 bpm)", "effort 8/10"])
        #expect(lines[0].rest == ["Rest 3 min, easy jog (70 % of max HR (133 bpm))"])
        let spin = WorkoutFormat.lines(w(.easySpin).levels[0], anchors: WorkoutAnchors(maxHeartRate: 190), language: .en)
        #expect(spin[0].intensity.first == "below 70 % of max HR (< 133 bpm)")
        let estimated = WorkoutFormat.detail(w(.fourByFour), permit: nil, progress: .fresh,
                                             anchors: WorkoutAnchors(maxHeartRate: 190), language: .en)
        #expect(estimated.anchorNotes.contains { $0.contains("estimated from your age") })
        let unknown = WorkoutFormat.lines(w(.fourByFour).levels[0], anchors: WorkoutAnchors(maxHeartRate: nil), language: .en)
        #expect(unknown[0].intensity.first == "90–95 % of max HR")
    }

    @Test func stepsReadInEveryLanguage() {
        for language in AppLanguage.allCases {
            let lines = WorkoutFormat.lines(w(.copenhagen).levels[2], anchors: WorkoutAnchors(maxHeartRate: 190), language: language)
            #expect(lines[0].dose.hasPrefix("2 × 8–10 "), "\(language): \(lines[0].dose)")
            #expect(lines[0].intensity.first?.contains("3") == true)
        }
        let plyo = WorkoutFormat.detail(w(.plyometrics), permit: nil, progress: .fresh, anchors: WorkoutAnchors(maxHeartRate: nil),
                                        language: .en)
        #expect(plyo.mainNotes.first == "About 49 foot contacts in total.")
    }

    // MARK: Progression

    func progress(_ id: WorkoutID, _ log: [ActivityLogEntry], pain: [BodyRegion: Int] = [:],
                  red: Set<Date> = []) -> WorkoutProgress {
        WorkoutProgression.progress(w(id), log: log, on: day(0, hour: 9), pain: pain, redMornings: red, calendar: calendar)
    }

    /// Sessions without a rating (a watch result nobody rated) neither move the level up nor take the streak away.
    @Test func unratedSessionsDoNotAdvanceTheLevel() {
        func unrated(_ offset: Int) -> ActivityLogEntry {
            ActivityLogEntry(day: day(offset), kind: w(.thirtyThirty).logKind, done: true, workout: .thirtyThirty)
        }
        #expect(progress(.thirtyThirty, [unrated(-10), unrated(-3)]).level == 0)
        #expect(progress(.thirtyThirty, [done(.thirtyThirty, -10), unrated(-6), done(.thirtyThirty, -3)]).level == 1)
        #expect(progress(.thirtyThirty, [done(.thirtyThirty, -10), done(.thirtyThirty, -3)]).level == 1)
    }

    /// S3: start at 40–60 foot contacts and add about 10 % a step, up to 80–100 a session, single-leg last.
    @Test func plyometricsRiseAboutTenPercentALevel() {
        let levels = w(.plyometrics).levels
        let totals = levels.map { $0.reduce(0) { $0 + $1.contacts } }
        #expect((40...60).contains(totals[0]))
        #expect((80...100).contains(totals[totals.count - 1]))
        for (a, b) in zip(totals, totals.dropFirst()) {
            let rise = Double(b - a) / Double(a)
            #expect(rise >= 0.05 && rise <= 0.15, "\(a) → \(b)")
        }
        #expect(!levels[0].contains { $0.exercise == .singleLegHop })
    }

    @Test func levelGoesUpAfterTwoSessionsAtTarget() {
        let start = progress(.fourByFour, [])
        #expect(start.level == 0 && start.step == .start)
        let two = progress(.fourByFour, [done(.fourByFour, -9, effort: 8), done(.fourByFour, -4, effort: 8)])
        #expect(two.level == 1 && two.step == .advance)
        let hard = progress(.fourByFour, [done(.fourByFour, -9, effort: 8), done(.fourByFour, -4, effort: 10)])
        #expect(hard.level == 0 && hard.step == .repeatLevel)
        let red = progress(.fourByFour, [done(.fourByFour, -9, effort: 8), done(.fourByFour, -4, effort: 8)], red: [day(-3)])
        #expect(red.level == 0)
        let sore = progress(.nordic, [done(.nordic, -9, effort: 5), done(.nordic, -4, effort: 5)], pain: [.hamstring: 2])
        #expect(sore.level == 0 && sore.step == .repeatLevel)
    }

    /// The app finds the red mornings after each logged workout (a day marked ill counts red) and hands them to the planner.
    @Test func aRedMorningAfterAnExposureHoldsThePlannersLevel() {
        let log = [done(.fourByFour, -9, effort: 8), done(.fourByFour, -4, effort: 8)]
        let ill = WellnessEntry(day: day(-3, hour: 7), fatigue: 3, sleepQuality: 3, soreness: 3, stress: 3, mood: 3, ill: true)
        let elsewhere = WellnessEntry(day: day(-6, hour: 7), fatigue: 3, sleepQuality: 3, soreness: 3, stress: 3, mood: 3, ill: true)
        let input = ReadinessInput(now: day(0, hour: 9), wellness: [ill, elsewhere])
        let red = WorkoutProgression.redMornings(after: log, readiness: input, calendar: calendar)
        #expect(red == [day(-3)])
        var p = planner(matches: [], log: log)
        #expect(p.progress(w(.fourByFour)).level == 1)
        p.redMornings = red
        #expect(p.progress(w(.fourByFour)).level == 0)
    }

    @Test func breakOfTwoWeeksStepsBack() {
        let log = (0..<4).map { done(.fifteenFifteen, -12 + 3 * $0, effort: 8) }
        #expect(progress(.fifteenFifteen, log).level == 2)
        let back = WorkoutProgression.progress(w(.fifteenFifteen), log: log, on: day(17), calendar: calendar)
        #expect(back.step == .restart(toFirst: false))
        #expect(back.level == 1)
        let nordic = (0..<4).map { done(.nordic, -12 + 3 * $0, effort: 5) }
        let nordicBack = WorkoutProgression.progress(w(.nordic), log: nordic, on: day(17), calendar: calendar)
        #expect(nordicBack.step == .restart(toFirst: true) && nordicBack.level == 0 && nordicBack.phase == .buildUp)
    }

    @Test func nordicMovesToMaintenanceAfterFourWeeks() {
        let log = stride(from: -35, through: -2, by: 4).map { done(.nordic, $0, effort: 5) }
        let p = progress(.nordic, log)
        #expect(p.phase == .maintenance)
        #expect(WorkoutProgression.mainSet(w(.nordic), progress: p, variant: .maintenance) == WorkoutCatalog.nordicMaintenance)
        let first = progress(.nordic, [done(.nordic, -3, effort: 5)])
        #expect(first.phase == .buildUp)
    }

    @Test func everyFourthWeekIsLighter() {
        let log = [done(.fourByFour, -24, effort: 9), done(.fourByFour, -17, effort: 9), done(.fourByFour, -10, effort: 9),
                   done(.fourByFour, -3, effort: 9)]
        let p = progress(.fourByFour, log)
        #expect(p.deloadWeek)
        let set = WorkoutProgression.mainSet(w(.fourByFour), progress: p)
        #expect(set[0].sets == 2...2)
        #expect(set[0].anchors == w(.fourByFour).levels[0][0].anchors)
    }

    // MARK: Load

    @Test func loggedExtrasCountInLoadAndFatigue() {
        let entry = done(.fourByFour, -1, effort: 8, minutes: 40)
        let loads = WorkoutLoad.sessionLoads([entry, ActivityLogEntry(day: day(-1), kind: .swimming, done: true)])
        #expect(loads.count == 1)
        #expect(loads[0].load == 320)
        #expect(loads[0].intensity == .hard)
        #expect(loads[0].end == entry.day)
        #expect(WorkoutLoad.sessionLoads([entry]) == loads)

        let trend = ReadinessCalculator.loadTrend(loads: loads, activity: [entry.day], now: day(0, hour: 9), calendar: calendar)
        #expect(trend.lastSevenDays == 320)
        #expect(trend.estimated == 0)

        let calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: false, maxHeartRate: 190)
        let memory = TrainingMemory.build(sessions: [], calibration: calibration, now: day(0, hour: 9), calendar: calendar,
                                          extras: loads)
        #expect(memory.hardDays.streak == 1)
        #expect(memory.fatigue.index > 0)
    }

    @Test func oldLogEntriesStillDecode() throws {
        let json = #"[{"day":786240000,"kind":"gymStrength","done":true}]"#
        let entries = try JSONDecoder().decode([ActivityLogEntry].self, from: Data(json.utf8))
        #expect(entries.first?.workout == nil)
        #expect(entries.first?.effort == nil)
        let logged = done(.copenhagen, 0, minutes: 5)
        let back = try JSONDecoder().decode(ActivityLogEntry.self, from: JSONEncoder().encode(logged))
        #expect(back == logged)
    }

    // MARK: Wording (WORKOUTS.md §6, PAIN.md §4.4)

    /// Treatment words and promises, per language; matched at the start of a word.
    static let banned: [AppLanguage: [String]] = [
        .en: ["treat", "heal ", "heals", "healing", "healed", "rehab", "therap", "relieve", "relief", "cure", "diagnos",
              "for your pain", "prevents injur", "prevent injur"],
        .cs: ["léč", "vyléč", "rehabilit", "terapi", "úlev", "na tvou bolest", "na bolest", "diagnó", "diagnos",
              "zabrání zraněn", "předejde zraněn"],
        .de: ["behandl", "heil", "reha", "therapie", "linder", "gegen deine schmerz", "diagnos", "verhindert verletzung"],
        .fr: ["trait", "guéri", "rééduc", "thérap", "soulag", "pour ta douleur", "diagnos", "évite les blessures"],
        .es: ["trat", "cura ", "curar", "cure", "rehabilit", "terapi", "alivi", "para tu dolor", "diagnós", "diagnos",
              "evita lesiones"],
        .pl: ["leczen", "leczy", "leczni", "wylecz", "rehabilit", "terapi", "uśmierz", "łagodz", "na twój ból", "diagnoz", "zapobiega uraz"],
    ]

    static func lower(_ text: String) -> String { " " + text.lowercased().map { $0.isLetter ? String($0) : " " }.joined() + " " }

    @Test func noTreatmentWordsInAnyLanguage() {
        let table = LocalizationAuditTests.tables.first { $0.name == "WorkoutStrings" }!
        for language in AppLanguage.allCases {
            let texts = LocalizationAuditTests.texts(table, language)
            #expect(texts.count > 300)
            for (key, text) in texts {
                let words = Self.lower(text)
                for stem in Self.banned[language]! where words.contains(" " + stem) {
                    Issue.record("\(language) \(key) uses “\(stem)”: \(text)")
                }
            }
        }
    }

    /// The body-area programmes are general fitness: their name, purpose and "why" never mention pain.
    @Test func bodyAreaProgrammesAreNotFramedAroundPain() {
        let pain: [AppLanguage: [String]] = [
            .en: ["pain", "hurt", "sore", "injured"], .cs: ["bol"], .de: ["schmerz", "verletzt"],
            .fr: ["douleur", "mal ", "blessé"], .es: ["dolor", "lesionad"], .pl: ["ból", "bol", "kontuzj"],
        ]
        for language in AppLanguage.allCases {
            let s = L10n.workouts(language)
            let framing = WorkoutCatalog.bodyAreas.flatMap { id in [s.workout(id).title, s.workout(id).purpose, s.workout(id).why] }
                + [s.bodyAreasTitle, s.bodyAreasIntro]
            for text in framing {
                let words = Self.lower(text)
                for stem in pain[language]! where words.contains(" " + stem) {
                    Issue.record("\(language): “\(stem)” in \(text)")
                }
            }
        }
    }

    @Test func injuryClaimsUseMayReduceWording() {
        #expect(L10n.workouts(.en).workout(.nordic).why.hasPrefix("May reduce the risk"))
        #expect(L10n.workouts(.en).workout(.copenhagen).why.hasPrefix("Reduced groin problems in a semi-professional trial"))
        #expect(L10n.workouts(.en).workout(.mobility).why.contains("doesn't claim"))
        #expect(L10n.workouts(.en).recoveryOptional == "Optional. Studies don't show that easy movement beats rest.")
        let swim = WorkoutFormat.detail(w(.easySwim), permit: nil, progress: .fresh, anchors: WorkoutAnchors(maxHeartRate: 190),
                                        language: .en)
        #expect(swim.whyNotes.contains(L10n.workouts(.en).swimmingNote))
        let pro = WorkoutFormat.detail(w(.heavyLegs), permit: nil, progress: .fresh, anchors: WorkoutAnchors(maxHeartRate: 190),
                                       language: .en)
        #expect(pro.whyNotes.contains("Study in professional players."))
    }
}
