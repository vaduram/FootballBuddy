@testable import AppCore
import Foundation
import Testing

/// PLANNING.md R7–R13: taper, load-anchored plans with a progression gate, FIFA 11+ credit and the
/// readiness-driven adjustment. Week of Monday 30 Nov 2026 (UTC); the team trains Tuesday and Thursday at 18:00.
struct PlanningResearchTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    func day(_ offset: Int, hour: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(offset * 86_400 + hour * 3600)) }

    var tueThu: WeeklySchedule {
        WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
    }

    func load(_ offset: Int, _ value: Double, kind: SessionKind = .training, effort: Int? = 6, minutes: Double = 75) -> SessionLoad {
        let start = day(offset, hour: 18)
        return SessionLoad(id: UUID(), kind: kind, start: start, end: start.addingTimeInterval(minutes * 60), activeMinutes: minutes,
                           load: value, source: effort == nil ? .duration : .rated, effort: effort, heartRate: nil, mechanical: nil,
                           highSpeedShare: nil, intensity: .moderate)
    }

    func summary(_ offset: Int, kind: SessionKind = .training, effort: Int? = 6, minutes: Double = 75) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: day(offset, hour: 18))
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: minutes * 60)]
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                       context: AnalysisContext(currentYear: 2026)))
    }

    let calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: false, maxHeartRate: 190)

    func memory(_ sessions: [SessionSummary], now: Date) -> TrainingMemory {
        TrainingMemory.build(sessions: sessions, calibration: calibration, now: now, calendar: calendar)
    }

    func readiness(normal: Int, off: Int = 0) -> Readiness {
        let components = (0..<normal).map { ReadinessComponent(id: "n\($0)", title: "", status: .normal, detail: "") }
            + (0..<off).map { ReadinessComponent(id: "o\($0)", title: "", status: .deviation, detail: "") }
        return ReadinessCalculator.readiness(components)
    }

    /// Six normal weeks (Tue + Thu, efforts 5 and 6) four to nine weeks before Monday, then three weeks of break.
    var preBreak: [SessionLoad] {
        let weeks: [(Int, Double, Double)] = [(-4, 700, 800), (-5, 800, 800), (-6, 850, 850), (-7, 700, 700), (-8, 800, 800), (-9, 800, 800)]
        return weeks.flatMap { week, tue, thu in
            [load(7 * week + 1, tue, effort: 5), load(7 * week + 3, thu, effort: 6)]
        }
    }

    // MARK: R7 taper

    @Test func importantMatchTrimsTheRangeButKeepsTheIntensity() throws {
        let now = day(2, hour: 10)
        let sessions = [summary(0, effort: 4), summary(1, effort: 4)]
        var context = TargetContext(memory: memory(sessions, now: now), readiness: readiness(normal: 2), schedule: tueThu, usualWeek: 1500)
        context.importantMatches = [day(6)]
        let target = try #require(TargetLoad.plan(for: .moderate, readiness: .green, sessions: sessions, matchDays: [day(6, hour: 15)],
                                                  now: now, calendar: calendar, context: context))
        #expect(target.type == .moderate)
        #expect(target.effort == 5...6)
        let taper = try #require(target.taper)
        #expect(taper.trimmed)
        #expect(taper.limit == 1200)
        #expect(target.high <= 340)
        #expect(target.basisLines(language: .en).contains(L10n.planning(.en).taperTrimmed(Int(taper.projected), 1200)))

        context.importantMatches = []
        let normal = try #require(TargetLoad.plan(for: .moderate, readiness: .green, sessions: sessions, matchDays: [day(6, hour: 15)],
                                                  now: now, calendar: calendar, context: context))
        #expect(normal.taper == nil)
        #expect(normal.high == 450)
    }

    @Test func teamSessionsBeforeAMatchGetACeiling() throws {
        let thursday = day(3, hour: 9)
        let context = TargetContext(memory: memory([], now: thursday), schedule: tueThu)
        let twoDays = try #require(TargetLoad.plan(for: .moderate, readiness: .green, sessions: [], matchDays: [day(5, hour: 15)],
                                                   now: thursday, calendar: calendar, context: context))
        #expect(twoDays.high == 360)
        #expect(twoDays.low == 270)
        #expect(twoDays.teamCeiling == 360 && twoDays.teamCeilingPercent == 80)
        let dayBefore = try #require(TargetLoad.plan(for: .activation, readiness: .green, sessions: [], matchDays: [day(4, hour: 15)],
                                                     now: thursday, calendar: calendar, context: context))
        #expect(dayBefore.high == 290)
        #expect(dayBefore.teamCeilingPercent == 65)
        let friday = day(4, hour: 9)
        let solo = try #require(TargetLoad.plan(for: .activation, readiness: .green, sessions: [], matchDays: [day(5, hour: 15)],
                                                now: friday, calendar: calendar, context: TargetContext(memory: memory([], now: friday), schedule: tueThu)))
        #expect(solo.teamCeiling == nil)
        #expect(solo.high == 230)
    }

    @Test func dayAdviceNamesTheTaperAndTheTeamCeiling() {
        let thursday = day(3, hour: 9)
        var context = DayContext(today: thursday, lastMatch: nil, nextMatch: day(5, hour: 15), readiness: readiness(normal: 2),
                                 lastNightHours: 8, load: LoadTrend(lastSevenDays: 0, usual: nil))
        context.schedule = tueThu
        context.teamSession = tueThu.sessions(on: thursday, calendar: calendar).first
        context.nextMatchImportant = true
        let advice = DayPlanner.advise(context, calendar: calendar, language: .en)
        let p = L10n.planning(.en)
        #expect(advice.type == .moderate)
        #expect(advice.reasons.contains(p.reasonTaper(2, "")))
        #expect(advice.reasons.contains(p.reasonTeamCeiling(2, 80)))

        var solo = DayContext(today: day(4, hour: 9), lastMatch: nil, nextMatch: day(5, hour: 15), readiness: readiness(normal: 2),
                              lastNightHours: 8, load: LoadTrend(lastSevenDays: 0, usual: nil))
        solo.schedule = tueThu
        let friday = DayPlanner.advise(solo, calendar: calendar, language: .en)
        #expect(friday.type == .activation)
        #expect(friday.reasons.contains(p.reasonSoloActivation))
        #expect(!friday.reasons.contains { $0.hasPrefix("Important match") })
    }

    @Test func taperTakesExtrasOutButKeepsStrength() {
        let week = PlanWeekTarget.unplanned(teamPerWeek: 1)
        let tapered = MatchTaper.ease(week)
        #expect(tapered.strength == week.strength)
        #expect(tapered.conditioning == week.conditioning - 1)
        #expect(tapered.upperCore == 0)
        #expect(tapered.minutesScale == 0.8)
    }

    // MARK: R8–R11 anchor and load targets

    @Test func baselineIsTheMiddleOfTheLastNormalWeeks() {
        let anchor = PlanProgress.anchor(start: monday, loads: preBreak, extras: [], usualWeek: 300, calendar: calendar)
        #expect(anchor.baselineWeeks == 4)
        #expect(anchor.baseline == 1550)
        #expect(anchor.effortByWeekday[3] == 5 && anchor.effortByWeekday[5] == 6)
        #expect(anchor.effortOverall == 5.5)
        // Nothing logged in the three weeks before the start: a drift, so pre-season week 1 starts at half.
        #expect(anchor.longestGapDays >= 10)
        #expect(anchor.weekOneShare == 0.5)

        let active = preBreak + [load(-17, 300), load(-10, 300), load(-3, 300)]
        #expect(PlanProgress.anchor(start: monday, loads: active, extras: [], usualWeek: nil, calendar: calendar).weekOneShare == 0.6)

        let newPlayer = PlanProgress.anchor(start: monday, loads: [load(-3, 450), load(-1, 450)], extras: [], usualWeek: nil, calendar: calendar)
        #expect(newPlayer.isTypical)
        #expect(newPlayer.baseline == 1620)
        #expect(newPlayer.weekOneShare == 0.6)
    }

    @Test func loggedExtrasCountInTheWeek() {
        let extras = [ActivityLogEntry(day: day(1), kind: .gymStrength, done: true), ActivityLogEntry(day: day(2), kind: .intervals, done: true),
                      ActivityLogEntry(day: day(3), kind: .mobility, done: false)]
        let week = PlanProgress.weekLoad(monday, loads: [load(3, 450)], extras: extras, calendar: calendar)
        #expect(week == 450 + 6 * 45 + 8 * 35)
    }

    /// A library extra logged with effort and minutes is already among the week's loads (`TrainingMemory` adds it):
    /// it counts once, at its own effort × minutes, and the gate's effort check compares trainings only.
    @Test func aRatedExtraCountsOnceInTheWeek() {
        let tuesday = ActivityLogEntry(day: day(1, hour: 20), kind: .intervals, done: true, workout: .fourByFour, minutes: 30, effort: 9)
        let thursday = ActivityLogEntry(day: day(3, hour: 20), kind: .intervals, done: true, workout: .fourByFour, minutes: 30, effort: 9)
        let extras = [tuesday, thursday]
        let loads = [load(1, 450, effort: 5)] + WorkoutLoad.sessionLoads(extras)

        #expect(PlanProgress.weekLoad(monday, loads: loads, extras: extras, calendar: calendar) == 450 + 2 * 270)
        #expect(PlanProgress.weekLoad(monday, loads: [load(1, 450, effort: 5)], extras: extras, calendar: calendar) == 450 + 2 * 270)

        let anchor = PlanAnchor(baseline: 1600, baselineWeeks: 4, effortByWeekday: [3: 5, 5: 6])
        let gate = PlanProgress.judge(weekIndex: 0, weekStart: monday, planned: 5, done: 2, target: PlanLoadTarget(low: 800, high: 960),
                                      anchor: anchor, history: PlanHistory(loads: loads), extras: extras, calendar: calendar)
        #expect(gate.reason == .completed)
    }

    @Test func preseasonRisesWithinOnePointThreeAndTapers() throws {
        let anchor = PlanAnchor(baseline: 1600, baselineWeeks: 4)
        let plan = TrainingPlan(kind: .preseason, start: monday, weeks: 5)
        let highs = (0..<4).compactMap { PlanProgress.loadTarget(plan, anchor: anchor, index: $0, level: $0)?.high }
        #expect(highs.map { Int($0.rounded()) } == [960, 1200, 1404, 1544])
        for k in 1..<highs.count {
            let previous = highs[max(0, k - 4)..<k]
            #expect(highs[k] <= 1.3 * previous.reduce(0, +) / Double(previous.count) + 0.001)
        }
        let taper = try #require(PlanProgress.loadTarget(plan, anchor: anchor, index: 4, level: 3))
        #expect(Int(taper.low.rounded()) == 927 && Int(taper.high.rounded()) == 1081)
        // A high usual week starts the plan where the player already is.
        let fit = PlanAnchor(baseline: 1600, baselineWeeks: 4, usualAtStart: 1300)
        #expect(PlanProgress.loadTarget(plan, anchor: fit, index: 0, level: 0)?.high == 1300)
    }

    @Test func comebackSharesOfTheBaseline() {
        let anchor = PlanAnchor(baseline: 1600, baselineWeeks: 4)
        let plan = TrainingPlan(kind: .comeback, start: monday, weeks: 3)
        let targets = (0..<3).compactMap { PlanProgress.loadTarget(plan, anchor: anchor, index: $0, level: $0) }
        #expect(targets.map { Int($0.low.rounded()) } == [800, 1120, 1440])
        #expect(targets.map { Int($0.high.rounded()) } == [960, 1280, 1600])
        #expect([14, 20, 21, 41, 42, 90].map { TrainingPlanner.comebackWeeks(daysOff: $0) } == [2, 2, 3, 3, 4, 4])
    }

    // MARK: Gate

    @Test func theGateNeedsSeventyPercentCalmMorningsAndUsualEffort() {
        let anchor = PlanAnchor(baseline: 1600, baselineWeeks: 4, effortByWeekday: [3: 5, 5: 6])
        let target = PlanLoadTarget(low: 800, high: 960)
        func judge(_ loads: [SessionLoad], red: [Int] = [], done: Int = 0) -> PlanGate {
            let history = PlanHistory(loads: loads, readiness: Dictionary(uniqueKeysWithValues: red.map { (day($0), ReadinessLevel.red) }))
            return PlanProgress.judge(weekIndex: 0, weekStart: monday, planned: 5, done: done, target: target, anchor: anchor,
                                      history: history, extras: [], calendar: calendar)
        }
        #expect(judge([load(1, 450, effort: 5), load(3, 450, effort: 6)]).reason == .completed)
        #expect(judge([load(1, 250, effort: 5), load(3, 250, effort: 6)], done: 1).reason == .tooLittle)
        // Enough extras alone also move the plan on.
        #expect(judge([load(1, 250, effort: 5)], done: 4).reason == .completed)
        #expect(judge([load(1, 450, effort: 5), load(3, 450, effort: 6)], red: [2, 4]).reason == .redDays)
        #expect(judge([load(1, 450, effort: 5), load(3, 450, effort: 6)], red: [2]).reason == .completed)
        let harder = judge([load(1, 490, effort: 7), load(3, 490, effort: 8)])
        #expect(harder.reason == .effort)
        #expect(harder.effort == 7.5 && harder.usualEffort == 5.5)
    }

    @Test func aBadWeekRepeatsAndTheComebackStretches() throws {
        let anchor = PlanAnchor(baseline: 1600, baselineWeeks: 4, effortByWeekday: [3: 5, 5: 6])
        let plan = TrainingPlan(kind: .comeback, start: day(-14), weeks: 3, anchor: anchor)
        let loads = [load(-13, 250, effort: 5), load(-11, 250, effort: 6), load(-6, 450, effort: 5), load(-4, 450, effort: 6)]
        let snapshot = TrainingPlanner.snapshot(plan, today: day(1, hour: 9), teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en, history: PlanHistory(loads: loads))
        #expect(snapshot.weekIndex == 2)
        #expect(snapshot.week.focus == .rebuild)
        #expect(snapshot.totalWeeks == 4)
        #expect(snapshot.weekText(in: .en) == "Week 3 of 4")
        #expect(snapshot.weeks.map(\.repeated) == [false, true, false, false])
        #expect(snapshot.gate?.advances == true)
        #expect(snapshot.load.map { Int($0.low.rounded()) } == 1120)
        #expect(snapshot.lastWeekLoad == 900)
        let p = L10n.planning(.en)
        #expect(snapshot.notes.first == p.baselineOwn(1600, 4))
        #expect(snapshot.notes.contains(p.weekGoal(1120, 1280) + " " + p.lastWeek(900)))
        #expect(snapshot.notes.contains(p.gateMovesOn(94)))
        #expect(!snapshot.isFinished)
    }

    @Test func aComebackShowsAtMostThreeExtraWeeks() {
        let anchor = PlanAnchor(baseline: 1600, baselineWeeks: 4)
        let plan = TrainingPlan(kind: .comeback, start: day(-28), weeks: 3, anchor: anchor)
        let snapshot = TrainingPlanner.snapshot(plan, today: day(1, hour: 9), teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en, history: PlanHistory(loads: []))
        #expect(snapshot.weekIndex == 4)
        #expect(snapshot.totalWeeks == 6)
        #expect(snapshot.weekText(in: .en) == "Week 5 of 6")
    }

    /// Under-load adds work back only without a break (WORKOUTS.md 3.2 B): a comeback or a break is one.
    @Test func workDoesNotComeBackInAComebackOrABreak() {
        let calm = ReadinessTrend(mornings: [.green, .green, .green, .green, .green])
        let back = TrainingAdjustment.decide(readiness: .green, trend: calm, loadWellAbove: false, underLoaded: true)
        let anchor = PlanAnchor(baseline: 1600, baselineWeeks: 4)
        for plan in [TrainingPlan(kind: .comeback, start: monday, weeks: 3, anchor: anchor),
                     TrainingPlan(kind: .seasonBreak, start: monday, weeks: 6)] {
            let snapshot = TrainingPlanner.snapshot(plan, today: day(1, hour: 9), teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                                    log: [], calendar: calendar, language: .en, history: PlanHistory(loads: []),
                                                    adjustment: back)
            let ease = snapshot.ease, addBack: PlanEase? = .addBack
            #expect(!snapshot.target.intervals)
            #expect(ease != addBack)
        }
    }

    /// LOAD.md 3.7: the day advice adds no work back while a comeback or break runs, or after an ill day in the window.
    @Test func theDayAdviceAddsNoWorkBackInAComebackOrAfterAnIllDay() {
        let now = day(0, hour: 9)
        let calm = ReadinessTrend(mornings: [.green, .green, .green, .green, .green])
        let back = TrainingAdjustment.decide(readiness: .green, trend: calm, loadWellAbove: false, underLoaded: true)
        var free = DayContext(today: now, lastMatch: nil, nextMatch: day(6, hour: 15), readiness: readiness(normal: 2), lastNightHours: 8,
                              load: LoadTrend(lastSevenDays: 0, usual: nil))
        free.schedule = tueThu
        for kind in [TrainingPlanKind.comeback, .seasonBreak] {
            free.adjustment = back.respectingBreaks(running: kind, wellness: [], now: now, calendar: calendar)
            #expect(DayPlanner.advise(free, calendar: calendar, language: .en).type == .moderate, "\(kind)")
        }
        func ill(_ offset: Int) -> [WellnessEntry] {
            [WellnessEntry(day: day(offset, hour: 7), fatigue: 3, sleepQuality: 3, soreness: 3, stress: 3, mood: 3, ill: true)]
        }
        #expect(!back.respectingBreaks(running: nil, wellness: ill(-6), now: now, calendar: calendar).addBack)
        #expect(back.respectingBreaks(running: .preseason, wellness: ill(-20), now: now, calendar: calendar).addBack)
    }

    @Test func noIntervalsAlsoMeansNoHardSessions() {
        let week = PlanWeekTarget(strength: 2, conditioning: 2, upperCore: 1, mobility: 1, intervals: true, hardSessions: 2)
        #expect(TrainingAdjustment.decide(readiness: .orange, loadWellAbove: false).apply(week).hardSessions == 0)
        #expect(TrainingAdjustment.decide(readiness: .red, loadWellAbove: false).apply(week).hardSessions == 0)
    }

    /// R13: work comes back only with today green; a morning without signs is unknown, never green.
    @Test func workDoesNotComeBackWithoutAGreenMorning() {
        let calm = ReadinessTrend(mornings: [.green, .green, .green, .green, .unknown])
        #expect(!TrainingAdjustment.decide(readiness: .unknown, trend: calm, loadWellAbove: false, underLoaded: true).addBack)
    }

    @Test func aComebackEndsWhenTheLastLevelPasses() {
        let anchor = PlanAnchor(baseline: 1600, baselineWeeks: 4)
        let plan = TrainingPlan(kind: .comeback, start: day(-21), weeks: 2, anchor: anchor)
        let loads = [load(-20, 500), load(-18, 500), load(-13, 800), load(-11, 800)]
        let snapshot = TrainingPlanner.snapshot(plan, today: day(1), teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en, history: PlanHistory(loads: loads))
        #expect(snapshot.isFinished)
        #expect(snapshot.totalWeeks == 2)
        #expect(snapshot.notes.isEmpty)
    }

    @Test func theLastPreseasonWeekTapersEvenAfterRepeats() throws {
        let anchor = PlanAnchor(baseline: 1600, baselineWeeks: 4)
        let plan = TrainingPlan(kind: .preseason, start: day(-21), weeks: 4, anchor: anchor)
        let snapshot = TrainingPlanner.snapshot(plan, today: day(1), teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en, history: PlanHistory(loads: []))
        #expect(snapshot.week.focus == .sharpen)
        // The taper week comes with the calendar, so it never shows as repeated or says it repeats its level.
        #expect(snapshot.weeks.map(\.repeated) == [false, true, true, false])
        #expect(snapshot.gate == nil)
        let load = try #require(snapshot.load)
        #expect(Int(load.high.rounded()) == 672)
        #expect(snapshot.notes.contains(L10n.planning(.en).taperWeek))
        #expect(!snapshot.notes.contains { $0.contains("repeats its level") })
        #expect(snapshot.totalWeeks == 4)
    }

    @Test func olderPlansDecodeAndGetAnAnchor() throws {
        let json = #"{"kind":"comeback","start":0,"weeks":3}"#
        let old = try JSONDecoder().decode(TrainingPlan.self, from: Data(json.utf8))
        #expect(old.anchor == nil)
        let anchored = TrainingPlanner.anchored(old, loads: preBreak, extras: [], usualWeek: nil, calendar: calendar)
        #expect(anchored.anchor != nil)
        #expect(TrainingPlanner.anchored(anchored, loads: [], extras: [], usualWeek: nil, calendar: calendar) == anchored)
        let round = try JSONDecoder().decode(TrainingPlan.self, from: JSONEncoder().encode(anchored))
        #expect(round == anchored)
    }

    // MARK: R9, R10 week shapes

    @Test func twoMatchWeeksDropExtraRunning() {
        let plan = TrainingPlan(kind: .inSeason, start: day(-28), weeks: nil)
        let history = PlanHistory(loads: [], matchDays: [day(2, hour: 19), day(6, hour: 15)])
        let snapshot = TrainingPlanner.snapshot(plan, today: day(0, hour: 9), teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en, history: history)
        #expect(snapshot.target.conditioning == 0)
        #expect(!snapshot.target.intervals)
        #expect(snapshot.target.strength == 1)
        #expect(snapshot.notes == [L10n.planning(.en).twoMatchWeek("Wed, Sun")])
    }

    @Test func quietWeeksGetOneHardSession() {
        let plan = TrainingPlan(kind: .inSeason, start: day(-56), weeks: nil)
        let loads = [load(-40, 450), load(-19, 450), load(-12, 450), load(-5, 450)]
        let snapshot = TrainingPlanner.snapshot(plan, today: day(0, hour: 9), teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en, history: PlanHistory(loads: loads))
        #expect(snapshot.target.intervals)
        #expect(snapshot.target.conditioning >= 1)
        #expect(snapshot.notes == [L10n.planning(.en).lowExposureWeek])
        let busy = TrainingPlanner.snapshot(plan, today: day(0, hour: 9), teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                            log: [], calendar: calendar, language: .en,
                                            history: PlanHistory(loads: loads + [load(-10, 700, kind: .match, effort: 8, minutes: 90)],
                                                                 matchDays: [day(-10), day(6)]))
        #expect(!busy.target.intervals)
        #expect(busy.notes.isEmpty)
    }

    @Test func breakLengthSetsTheWeeksOff() {
        func focuses(_ total: Int?) -> [PlanFocus] {
            (0..<3).map { TrainingPlanner.week(.seasonBreak, index: $0, of: total, teamPerWeek: 2).focus }
        }
        #expect(focuses(3) == [.recharge, .keepFit, .keepFit])
        #expect(focuses(6) == [.recharge, .recharge, .keepFit])
        #expect(focuses(nil) == [.recharge, .keepFit, .keepFit])
        let off = TrainingPlanner.week(.seasonBreak, index: 0, of: 6, teamPerWeek: 2).target
        #expect(off.total == off.mobility)
    }

    // MARK: R12 FIFA 11+

    @Test func aTeamThatLeadsTheWarmUpStopsThatDaysReminders() {
        let now = day(7, hour: 8)
        let teamDays = [day(1), day(-6), day(-20)]
        let led = FIFA11Plus.teamLedWeekdays(schedule: tueThu, teamDays: teamDays, now: now, calendar: calendar)
        #expect(led == [3])
        let dates = FIFA11Plus.reminderDates(now: now, schedule: tueThu, defaultHour: 9, completions: [], matchDays: [],
                                             teamDays: teamDays, calendar: calendar)
        #expect(!dates.isEmpty)
        #expect(dates.allSatisfy { calendar.component(.weekday, from: $0) == 5 })
        // Two of the last four Tuesdays are not enough.
        #expect(FIFA11Plus.teamLedWeekdays(schedule: tueThu, teamDays: [day(1), day(-6)], now: now, calendar: calendar).isEmpty)
    }

    @Test func partTwoAfterTrainingIsShortAndSeparate() {
        let after = FIFA11Plus.exercises(mode: .afterTraining, in: .en)
        #expect(after.count == 6 && after.allSatisfy { $0.part == 2 })
        #expect(FIFA11Plus.minutes(mode: .afterTraining) == 10)
        #expect(FIFA11Plus.minutes(mode: .training) == 20)
        #expect(FIFA11Plus.minutes(mode: .beforeMatch) == FIFA11Plus.minutes(beforeMatch: true))
    }

    @Test func theNextLevelIsOfferedAfterSixSessions() {
        let since = day(-30)
        let six = (0..<6).map { day(-25 + 3 * $0) }
        #expect(FIFA11Plus.suggestedLevel(current: 1, since: since, completions: six) == 2)
        #expect(FIFA11Plus.suggestedLevel(current: 1, since: since, completions: Array(six.prefix(5))) == nil)
        #expect(FIFA11Plus.suggestedLevel(current: 2, since: day(-10), completions: six) == nil)
        #expect(FIFA11Plus.suggestedLevel(current: 3, since: since, completions: six) == nil)
    }

    @Test func threeWeeksBelowTheDoseOffersHelp() {
        let now = day(2, hour: 9)
        #expect(FIFA11Plus.lowAdherence([day(-40), day(-20), day(-12)], now: now, calendar: calendar))
        #expect(!FIFA11Plus.lowAdherence([day(-40), day(-20), day(-19), day(-12)], now: now, calendar: calendar))
        #expect(!FIFA11Plus.lowAdherence([day(-12)], now: now, calendar: calendar))
    }

    /// The dose is two sessions a week: "Done" and "the team did the 11+ today" on one day are one session.
    @Test func twoCompletionsOnOneDayAreOneSession() {
        let tuesday = [day(1, hour: 17), day(1, hour: 20)]
        #expect(FIFA11Plus.completionsThisWeek(tuesday, now: day(2, hour: 9), calendar: calendar) == 1)
        let reminders = FIFA11Plus.reminderDates(now: day(2, hour: 8), schedule: tueThu, defaultHour: 9, completions: tuesday,
                                                 matchDays: [], teamDays: [day(1)], calendar: calendar)
        #expect(reminders.contains { calendar.isDate($0, inSameDayAs: day(3)) })
    }

    @Test func warmUpWordingMakesNoInjuryPromise() {
        for language in AppLanguage.allCases {
            let p = L10n.planning(language)
            let english = language == .en ? [p.warmUpFooter, p.warmUpSummary, p.warmUpHowItWorks].joined(separator: " ").lowercased() : ""
            #expect(!english.contains("injur"), "\(language)")
            #expect(MetricGuide.all(in: language).first { $0.id == "warmUp" }?.summary == p.warmUpSummary)
        }
    }

    // MARK: R13 readiness-driven adjustment

    @Test func easingIsGraded() {
        let build = TrainingPlanner.week(.preseason, index: 2, of: 5, teamPerWeek: 2).target
        let orange = TrainingAdjustment.decide(readiness: .orange, loadWellAbove: false)
        #expect(orange.step == .noIntervals)
        let offTrend = ReadinessTrend(mornings: [.orange, .green, .orange, .green, .orange])
        let off = TrainingAdjustment.decide(readiness: .orange, trend: offTrend, loadWellAbove: false)
        #expect(off.step == .fewer)
        #expect(off.planEase == .offMornings)
        #expect(off.hardExtrasOffDays == 3)
        let twoRed = TrainingAdjustment.decide(readiness: .red, trend: ReadinessTrend(mornings: [.green, .green, .green, .red, .red]),
                                               loadWellAbove: false)
        #expect(twoRed.step == .minimal)
        #expect(twoRed.planEase == .redTwoMornings)

        let a = orange.apply(build), b = off.apply(build), c = twoRed.apply(build)
        #expect(!a.intervals && a.conditioning == build.conditioning && a.strength == build.strength && a.minutesScale == build.minutesScale)
        #expect(!b.intervals && b.conditioning == build.conditioning - 1 && b.strength == 1 && b.upperCore == build.upperCore)
        #expect(b.minutesScale == build.minutesScale * 0.85)
        #expect(c.strength == 1 && c.conditioning == 0 && c.upperCore == 0 && c.mobility == build.mobility)
        #expect(c.minutesScale == build.minutesScale * 0.7)
        #expect(a.total >= b.total && b.total >= c.total)
        // TrainingPlanner.ease uses the same steps.
        #expect(TrainingPlanner.ease(build, adjustment: off).0 == b)
    }

    @Test func dayAdviceFollowsTheTrend() {
        let p = L10n.planning(.en)
        var red = DayContext(today: day(0, hour: 9), lastMatch: nil, nextMatch: day(5, hour: 15), readiness: readiness(normal: 0, off: 2),
                             lastNightHours: 8, load: LoadTrend(lastSevenDays: 0, usual: nil))
        red.adjustment = TrainingAdjustment.decide(readiness: .red, trend: ReadinessTrend(mornings: [.green, .red, .red]), loadWellAbove: false)
        let recovery = DayPlanner.advise(red, calendar: calendar, language: .en)
        #expect(recovery.type == .recovery)
        #expect(recovery.reasons.contains(p.reasonRedTwoMornings))

        var main = DayContext(today: day(0, hour: 9), lastMatch: nil, nextMatch: day(5, hour: 15), readiness: readiness(normal: 2),
                              lastNightHours: 8, load: LoadTrend(lastSevenDays: 0, usual: nil))
        #expect(DayPlanner.advise(main, calendar: calendar, language: .en).type == .main)
        main.adjustment = TrainingAdjustment.decide(readiness: .green, trend: ReadinessTrend(mornings: [.orange, .orange, .red, .green, .green]),
                                                    loadWellAbove: false)
        let lighter = DayPlanner.advise(main, calendar: calendar, language: .en)
        #expect(lighter.type == .moderate)
        #expect(lighter.reasons.contains(p.reasonOffMornings(3)))
    }

    @Test func workComesBackAfterTwoWeeksUnderLoad() {
        let now = day(0, hour: 9)
        let loads = [load(-12, 250), load(-5, 250)]
        #expect(TrainingAdjustment.underLoaded(loads, usualWeek: 1300, now: now, calendar: calendar))
        #expect(!TrainingAdjustment.underLoaded(loads + [load(-8, 900), load(-3, 900)], usualWeek: 1300, now: now, calendar: calendar))
        #expect(!TrainingAdjustment.underLoaded(loads, usualWeek: nil, now: now, calendar: calendar))

        let calm = ReadinessTrend(mornings: [.green, .green, .green, .green, .green])
        let back = TrainingAdjustment.decide(readiness: .green, trend: calm, loadWellAbove: false, underLoaded: true)
        #expect(back.addBack)
        #expect(back.planEase == .addBack)
        let inSeason = TrainingPlanner.week(.inSeason, index: 0, of: nil, teamPerWeek: 2).target
        let more = back.apply(inSeason)
        #expect(more.conditioning == inSeason.conditioning + 1 && more.intervals)
        #expect(!TrainingAdjustment.decide(readiness: .orange, trend: calm, loadWellAbove: false, underLoaded: true).addBack)

        var free = DayContext(today: now, lastMatch: nil, nextMatch: day(6, hour: 15), readiness: readiness(normal: 2), lastNightHours: 8,
                              load: LoadTrend(lastSevenDays: 0, usual: nil))
        free.schedule = tueThu
        #expect(DayPlanner.advise(free, calendar: calendar, language: .en).type == .moderate)
        free.adjustment = back
        let harder = DayPlanner.advise(free, calendar: calendar, language: .en)
        #expect(harder.type == .main)
        #expect(harder.reasons.contains(L10n.planning(.en).reasonAddBack))
    }

    @Test func morningLevelsCountAnIllDayAsRed() {
        let wellness = [WellnessEntry(day: day(-1), fatigue: 3, sleepQuality: 3, soreness: 3, stress: 3, mood: 3, ill: true)]
        let levels = ReadinessCalculator.levels(ReadinessInput(now: day(0, hour: 9), wellness: wellness), from: day(-2), calendar: calendar)
        let ill = levels[day(-1)], before = levels[day(-2)]
        let red: ReadinessLevel? = .red, unknown: ReadinessLevel? = .unknown
        #expect(levels.count == 3)
        #expect(ill == red)
        #expect(before == unknown)
        #expect(ReadinessTrend.from(levels, today: day(0, hour: 9), days: 3, calendar: calendar).mornings == [.unknown, .red, .unknown])
    }

    /// 28 Mar 2027 lasts 23 hours in Prague: a past morning is still judged on its own day, not on the next one.
    @Test func morningLevelsKeepTheirDayAcrossTheSpringClockChange() throws {
        var prague = Calendar(identifier: .gregorian)
        prague.timeZone = TimeZone(identifier: "Europe/Prague")!
        let monday = try #require(prague.date(from: DateComponents(year: 2027, month: 3, day: 29, hour: 9)))
        let sunday = try #require(prague.date(from: DateComponents(year: 2027, month: 3, day: 28)))
        let days = (0..<40).compactMap { prague.date(byAdding: .day, value: -$0, to: sunday) }
        let sleep = days.map { SleepNight(day: $0, asleepSeconds: 8 * 3600) }
        let resting = days.map { DailyValue(day: $0, value: 52) }

        let sundayEvening = ReadinessCalculator.evaluate(ReadinessInput(now: sunday.addingTimeInterval(20 * 3600), sleep: sleep,
                                                                        restingHeartRate: resting), calendar: prague).level
        // Monday's short night must not colour Sunday.
        let shortNight = SleepNight(day: prague.startOfDay(for: monday), asleepSeconds: 3 * 3600)
        let levels = ReadinessCalculator.levels(ReadinessInput(now: monday, sleep: sleep + [shortNight], restingHeartRate: resting),
                                                from: sunday, calendar: prague)

        let green: ReadinessLevel? = .green
        let judged = levels[sunday]
        #expect(sundayEvening == .green)
        #expect(judged == green)
    }

    @Test func theWeekPlanKeepsHardExtrasOutForThreeDays() {
        let build = TrainingPlanner.week(.preseason, index: 2, of: 5, teamPerWeek: 2).target
        let context = ActivityPlanContext(today: day(0, hour: 8), schedule: tueThu, fixtures: [], recordedMatches: [], manualNextMatch: nil,
                                          available: Set(ActivityKind.allCases), readiness: .green, lastNightHours: 7.5, loadWellAbove: false,
                                          log: [], plan: build)
        let week = ActivitySuggester.week(context, calendar: calendar, language: .en)
        let note = L10n.planning(.en).extrasTrend
        let filtered = ReadinessTrend.withoutHardExtras(week, days: 3, note: note)
        #expect(filtered.prefix(3).flatMap(\.suggestions).allSatisfy { $0.kind != .gymStrength && $0.kind != .intervals })
        #expect(Array(filtered.dropFirst(3).map(\.suggestions)) == Array(week.dropFirst(3).map(\.suggestions)))
        #expect(ReadinessTrend.withoutHardExtras(week, days: 0, note: note).map(\.suggestions) == week.map(\.suggestions))
    }

    @Test func unplannedCapsMatchTheSuggesterDefaults() {
        for team in [1, 2, 3] {
            let extra = team == 3 ? [TeamSession(weekday: 7, startMinutes: 600)] : []
            let schedule = WeeklySchedule(sessions: Array(tueThu.sessions.prefix(min(team, 2))) + extra)
            func week(_ plan: PlanWeekTarget?) -> [String] {
                let context = ActivityPlanContext(today: day(0, hour: 8), schedule: schedule, fixtures: [], recordedMatches: [],
                                                  manualNextMatch: nil, available: Set(ActivityKind.allCases), readiness: .green,
                                                  lastNightHours: 7.5, loadWellAbove: false, log: [], plan: plan)
                return ActivitySuggester.week(context, calendar: calendar, language: .en).flatMap(\.suggestions)
                    .map { "\($0.day.timeIntervalSince1970) \($0.kind.rawValue) \($0.minutes)" }
            }
            #expect(week(nil) == week(.unplanned(teamPerWeek: schedule.perWeek)), "\(team) team sessions")
        }
    }
}
