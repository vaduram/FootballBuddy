@testable import AppCore
import Foundation
import Testing

/// LEVEL_AND_OFFSEASON.md parts 2–3 (F2): the off-season questionnaire and plan. A Czech winter: last match Sunday
/// 8 Nov 2026, first team training Monday 11 Jan 2027, first league match Sunday 14 Mar 2027 (UTC).
struct BreakPlanTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    /// Monday 30 Nov 2026.
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    func day(_ offset: Int, hour: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(offset * 86_400 + hour * 3600)) }

    var winter: BreakPlanSetup {
        var setup = BreakPlanSetup()
        setup.lastMatch = day(-22, hour: 15)
        setup.teamStart = day(42, hour: 18)
        setup.firstMatch = day(104, hour: 15)
        return setup
    }

    func phases(_ list: [BreakPhaseWeek]) -> [String] {
        list.map { week in
            switch week.phase {
            case .block: "b\(week.blockWeek ?? 0)"
            case .deload: "d"
            case .rest: "r"
            case .maintain: "m"
            case .bridge: "br"
            case .away: "a"
            }
        }
    }

    func hardRun(_ days: [(weekday: Int, slots: [BreakSlot])]) -> Bool {
        let hard = Set(days.filter { $0.slots.contains(where: \.isHard) }.map { BreakPlanner.mondayFirst($0.weekday) })
        return hard.contains { hard.contains(($0 + 1) % 7) && hard.contains(($0 + 2) % 7) }
    }

    // MARK: Phases (§3.2)

    @Test func phasesFollowTheResearchExamples() {
        // Czech winter, L = 9: 2 weeks rest, a 4-week block, 1 week keeping fit, 2 weeks bridge.
        #expect(phases(BreakPlanner.phases(weeks: 9, breakLength: 9)) == ["r", "r", "b1", "b2", "b3", "d", "m", "br", "br"])
        // Summer, L = 4: 1 week rest, 2 weeks keeping fit, 1 week bridge.
        #expect(phases(BreakPlanner.phases(weeks: 4, breakLength: 4)) == ["r", "m", "m", "br"])
        // §3.3: away over Christmas (week 7) moves nothing out of the block, which sits before it.
        #expect(phases(BreakPlanner.phases(weeks: 9, breakLength: 9, away: [6])) == ["r", "r", "b1", "b2", "b3", "d", "a", "br", "br"])
        #expect(phases(BreakPlanner.phases(weeks: 2, breakLength: 2)) == ["r", "br"])
        #expect(phases(BreakPlanner.phases(weeks: 1, breakLength: 1)) == ["r"])
        #expect(phases(BreakPlanner.phases(weeks: 3, breakLength: 3)) == ["r", "m", "br"])
    }

    @Test func awayWeeksMoveTheBlockAndShortenTheBridge() {
        // Away in week 3: the block starts a week later.
        #expect(phases(BreakPlanner.phases(weeks: 10, breakLength: 10, away: [2])) == ["r", "r", "a", "b1", "b2", "b3", "d", "m", "br", "br"])
        // Away in the bridge: it gets shorter, not cancelled.
        let short = BreakPlanner.phases(weeks: 9, breakLength: 9, away: [8])
        #expect(phases(short) == ["r", "r", "b1", "b2", "b3", "d", "m", "br", "a"])
        #expect(short[7].bridgeWeek == 1 && short[7].bridgeWeeks == 1)
        // Both bridge weeks away: the last free week before them becomes the bridge.
        #expect(phases(BreakPlanner.phases(weeks: 9, breakLength: 9, away: [7, 8])) == ["r", "r", "b1", "b2", "b3", "d", "br", "a", "a"])
    }

    @Test func restAlreadyTakenIsNotRepeated() {
        // Started three weeks after the last match: the rest is over.
        #expect(phases(BreakPlanner.phases(weeks: 6, breakLength: 9, restDone: 3)) == ["b1", "b2", "b3", "d", "br", "br"])
        #expect(phases(BreakPlanner.phases(weeks: 8, breakLength: 9, restDone: 1)) == ["r", "b1", "b2", "b3", "d", "m", "br", "br"])
        // Open-ended: blocks repeat, no bridge.
        #expect(phases(BreakPlanner.phases(weeks: nil, breakLength: nil, count: 8)) == ["r", "r", "b1", "b2", "b3", "d", "b1", "b2"])
    }

    // MARK: The week (§3.2 table)

    @Test func everyRowKeepsTheMinimumAndTheDayCount() {
        let foci: [BreakFocus?] = [nil] + BreakFocus.allCases.map { Optional($0) }
        for focus in foci {
            for days in BreakPlanSetup.days {
                let rows = BreakPlanner.layout(focus, days: days)
                let slots = rows.flatMap { $0 }
                #expect(rows.count == days, "\(String(describing: focus)) \(days)")
                #expect(slots.filter { $0 == .strength }.count >= 1, "\(String(describing: focus)) \(days): strength")
                #expect(slots.filter { $0 == .intense || $0 == .speed }.count >= 1, "\(String(describing: focus)) \(days): intensity")
                if focus == nil || focus == .endurance {
                    #expect(slots.filter { $0 == .intense }.count >= 2, "\(String(describing: focus)) \(days): two hard sessions")
                }
            }
        }
        #expect(BreakPlanner.layout(nil, days: 3) == [[.intense], [.intense], [.strength]])
        #expect(BreakPlanner.layout(.speed, days: 4) == [[.speed], [.speed, .strength], [.intense], [.easy]])
        #expect(BreakPlanner.layout(nil, days: 9) == BreakPlanner.layout(nil, days: 5))
    }

    @Test func pickedDaysAreAlwaysTheOnesUsed() {
        func weekdays(_ picked: [Int], daysPerWeek: Int = 3) -> [Int] {
            var setup = BreakPlanSetup()
            setup.weekdays = picked
            setup.daysPerWeek = daysPerWeek
            return BreakPlanner.weekdays(setup)
        }
        // Monday to Saturday: five of those six, never the Sunday the player left out.
        let six = weekdays([2, 3, 4, 5, 6, 7], daysPerWeek: 5)
        #expect(six.count == 5)
        #expect(Set(six).isSubset(of: [2, 3, 4, 5, 6, 7]))
        let seven = weekdays([1, 2, 3, 4, 5, 6, 7], daysPerWeek: 5)
        #expect(seven.count == 5)
        #expect(Set(seven).isSubset(of: [1, 2, 3, 4, 5, 6, 7]))
        // One day: it stays, a second one is added.
        let one = weekdays([4])
        #expect(one.count == 2 && one.contains(4))
        // Two to five days are used as picked; nothing picked is spread.
        #expect(weekdays([7, 2]) == [2, 7])
        #expect(weekdays([]) == [2, 4, 6])
        #expect(weekdays([], daysPerWeek: 9) == [2, 3, 5, 6, 1])
    }

    @Test func noThreeHardDaysInARowAndStrengthDaysApart() {
        let foci: [BreakFocus?] = [nil] + BreakFocus.allCases.map { Optional($0) }
        for focus in foci {
            for days in BreakPlanSetup.days {
                var setup = BreakPlanSetup()
                setup.daysPerWeek = days
                let arranged = BreakPlanner.arrange(BreakPlanner.layout(focus, days: days), on: BreakPlanner.weekdays(setup))
                #expect(!hardRun(arranged), "\(String(describing: focus)) \(days)")
                let strength = arranged.filter { $0.slots.contains(.strength) }.map { BreakPlanner.mondayFirst($0.weekday) }
                for a in strength {
                    for b in strength where b > a {
                        #expect(min(b - a, 7 - (b - a)) >= 2, "\(String(describing: focus)) \(days): strength on \(a) and \(b)")
                    }
                }
            }
        }
        // Monday to Wednesday chosen: the middle short hard session turns easy rather than three hard days in a row.
        let forced = BreakPlanner.arrange(BreakPlanner.layout(nil, days: 3), on: [2, 3, 4])
        #expect(!hardRun(forced))
        #expect(forced.map(\.slots) == [[.intense], [.easy], [.strength]])
    }

    // MARK: Several goals (22 Dec 2026)

    var twoGoals: BreakPlanSetup {
        var setup = BreakPlanSetup()
        setup.goal = .improve
        setup.focus = .speed
        setup.moreFocus = [.endurance]
        return setup
    }

    @Test func goalsComeInTheirOrderAndToggle() {
        #expect(twoGoals.effectiveFocuses == [.endurance, .speed])
        var maintain = twoGoals
        maintain.goal = .maintain
        #expect(maintain.effectiveFocuses.isEmpty)
        var setup = BreakPlanSetup()
        setup.toggleFocus(.strength)
        setup.toggleFocus(.speed)
        setup.toggleFocus(.endurance)
        #expect(setup.focus == .strength && setup.moreFocus == [.speed, .endurance])
        setup.toggleFocus(.strength)
        #expect(setup.focus == .speed && setup.moreFocus == [.endurance])
        setup.toggleFocus(.speed)
        setup.toggleFocus(.endurance)
        #expect(setup.focus == .endurance && setup.moreFocus.isEmpty)
    }

    /// "Within each week": the base weeks first, speed from the second half of the middle weeks.
    @Test func severalGoalsShareEachWeekWithSpeedLater() throws {
        let phases = BreakPlanner.phases(weeks: 9, breakLength: 9)
        #expect(phases.compactMap(\.middleWeek) == [1, 2, 3, 4, 5] && phases.compactMap(\.middleWeeks).allSatisfy { $0 == 5 })
        let first = try #require(phases.first { $0.middleWeek == 1 })
        let late = try #require(phases.first { $0.middleWeek == 4 })
        #expect(BreakPlanner.weekFocuses(first, setup: twoGoals) == [.endurance])
        #expect(BreakPlanner.weekFocuses(late, setup: twoGoals) == [.endurance, .speed])
        let early = BreakPlanner.slots(first, setup: twoGoals, days: 3).flatMap { $0 }
        let later = BreakPlanner.slots(late, setup: twoGoals, days: 3).flatMap { $0 }
        #expect(!early.contains(.speed) && later.contains(.speed) && later.filter { $0 == .intense }.count == 2)
    }

    /// "One after another": endurance first, speed last; three goals in five weeks are too many for runs of two.
    @Test func goalsOneAfterAnotherFollowTheOrder() throws {
        var setup = twoGoals
        setup.mix = .blocks
        let phases = BreakPlanner.phases(weeks: 9, breakLength: 9)
        let order = phases.filter { $0.middleWeek != nil }.map { BreakPlanner.weekFocuses($0, setup: setup) }
        #expect(order == [[.endurance], [.endurance], [.endurance], [.speed], [.speed]])
        let last = try #require(phases.first { $0.middleWeek == 5 })
        #expect(BreakPlanner.slots(last, setup: setup, days: 3) == BreakPlanner.layout(.speed, days: 3))
        setup.moreFocus = [.endurance, .strength]
        let three = phases.filter { $0.middleWeek != nil }.map { BreakPlanner.weekFocuses($0, setup: setup) }
        #expect(three.first == [.endurance, .strength] && three.last == [.endurance, .strength, .speed])
    }

    /// Speed never shares a day with a run, in every combination and number of days.
    @Test func combinedWeeksKeepSpeedOffTheRunningDays() {
        let combos: [[BreakFocus]] = [[.endurance, .strength], [.endurance, .speed], [.strength, .speed], [.endurance, .strength, .speed]]
        for combo in combos {
            for days in BreakPlanSetup.days {
                let rows = BreakPlanner.layout(combo, days: days)
                #expect(rows.count == days, "\(combo) \(days)")
                #expect(rows.allSatisfy { !$0.contains(.speed) || !($0.contains(.intense) || $0.contains(.easy)) }, "\(combo) \(days)")
                for focus in combo {
                    let own: BreakSlot = focus == .endurance ? .intense : focus == .speed ? .speed : .strength
                    #expect(rows.flatMap { $0 }.contains(own), "\(combo) \(days) \(focus)")
                }
            }
        }
    }

    @Test func setupsFromBeforeSeveralGoalsStillLoad() throws {
        let old = #"{"goal":"improve","focus":"strength","daysPerWeek":3}"#
        let setup = try JSONDecoder().decode(BreakPlanSetup.self, from: Data(old.utf8))
        #expect(setup.effectiveFocuses == [.strength] && setup.mix == .week)
        let round = try JSONDecoder().decode(BreakPlanSetup.self, from: JSONEncoder().encode(twoGoals))
        #expect(round == twoGoals)
    }

    @Test func workoutsComeFromTheLibraryAndThePlaces() {
        var setup = BreakPlanSetup()
        let week = BreakPhaseWeek(phase: .block, blockWeek: 1)
        let plain = BreakPlanner.days(week, setup: setup)
        #expect(plain.map(\.weekday) == [2, 4, 6])
        let picked = plain.flatMap(\.sessions).compactMap(\.workout)
        #expect(picked == [.fourByFour, .fifteenFifteen, .singleLeg])
        #expect(picked.allSatisfy { $0.workout.equipment.isEmpty })

        setup.places = [.gym, .bike]
        setup.minutes = 20
        let short = BreakPlanner.days(week, setup: setup).flatMap(\.sessions).compactMap(\.workout)
        #expect(short == [.fifteenFifteen, .fourByFour, .minimalLegs])

        setup.goal = .improve
        setup.focus = .strength
        setup.minutes = 45
        let strength = BreakPlanner.days(week, setup: setup).flatMap(\.sessions)
        #expect(strength.filter { $0.slot == .strength }.compactMap(\.workout) == [.heavyLegs, .minimalLegs])
        #expect(strength.first { $0.slot == .intense }?.workout == .bikeFourByFour)
        #expect(strength.allSatisfy { session in session.workout.map { $0.workout.minutes.contains(session.minutes) } ?? true })

        // A focus only counts when the player works on themselves.
        setup.goal = .maintain
        #expect(BreakPlanner.days(week, setup: setup).flatMap(\.sessions).map(\.slot).filter { $0 == .strength }.count == 1)
    }

    @Test func theBridgeIsFootballAndTheRestOnlyMobility() {
        let setup = BreakPlanSetup()
        let bridge = BreakPlanner.days(BreakPhaseWeek(phase: .bridge, bridgeWeek: 1, bridgeWeeks: 2), setup: setup).flatMap(\.sessions)
        #expect(bridge.compactMap(\.workout) == [.repeatedSprints, .homeLegs, .fifteenFifteen])
        let rest = BreakPlanner.days(BreakPhaseWeek(phase: .rest), setup: setup).flatMap(\.sessions)
        #expect(rest.map(\.workout) == [.mobility, .mobility])
        let away = BreakPlanner.days(BreakPhaseWeek(phase: .away), setup: setup)
        #expect(away.allSatisfy { $0.sessions.isEmpty })
    }

    @Test func theTargetCountsWhatTheWeekPlanLogs() {
        let setup = BreakPlanSetup()
        for (week, step, scale) in [(BreakPhaseWeek(phase: .block, blockWeek: 1), 0, 0.8), (BreakPhaseWeek(phase: .block, blockWeek: 2), 1, 0.9),
                                    (BreakPhaseWeek(phase: .block, blockWeek: 3), 2, 1.0), (BreakPhaseWeek(phase: .deload, blockWeek: 4), 2, 0.65),
                                    (BreakPhaseWeek(phase: .rest), 0, 0.8), (BreakPhaseWeek(phase: .maintain), 0, 1.0)] {
            let target = BreakPlanner.target(BreakPlanner.days(week, setup: setup), week: week, step: step)
            #expect(target.minutesScale == scale, "\(week.phase)")
            #expect(target.teamPaused && target.layout != nil)
            #expect(target.hardSessions <= target.conditioning)
            #expect(target.intervals || target.hardSessions == 0)
        }
        let block = BreakPlanner.target(BreakPlanner.days(BreakPhaseWeek(phase: .block, blockWeek: 1), setup: setup),
                                        week: BreakPhaseWeek(phase: .block, blockWeek: 1), step: 0)
        #expect(block.strength == 1 && block.conditioning == 2 && block.upperCore == 0 && block.hardSessions == 2 && block.total == 3)
    }

    @Test func otherSportsAndTheWeakerFoot() {
        var setup = BreakPlanSetup()
        setup.sport = .futsal
        let week = BreakPhaseWeek(phase: .block, blockWeek: 1)
        var slots = BreakPlanner.days(week, setup: setup).flatMap(\.sessions).map(\.slot)
        #expect(slots.filter { $0 == .intense }.count == 1 && slots.contains(.strength))
        setup.sportPerWeek = 3
        slots = BreakPlanner.days(week, setup: setup).flatMap(\.sessions).map(\.slot)
        #expect(!slots.contains(.intense) && slots.filter { $0 == .strength }.count == 1)

        setup = BreakPlanSetup()
        setup.daysPerWeek = 4
        setup.sport = .crossCountrySkiing
        slots = BreakPlanner.days(week, setup: setup).flatMap(\.sessions).map(\.slot)
        #expect(!slots.contains(.easy) && slots.filter { $0 == .intense }.count == 2)

        setup = BreakPlanSetup()
        setup.goal = .improve
        setup.focus = .endurance
        setup.weakerFoot = true
        let days = BreakPlanner.days(week, setup: setup)
        #expect(days.filter { $0.sessions.contains { $0.slot == .ball } }.count == 2)
        let target = BreakPlanner.target(days, week: week, step: 0)
        #expect(target.total == days.flatMap(\.sessions).filter { $0.slot != .ball }.count)
        setup.goal = .maintain
        #expect(!BreakPlanner.days(week, setup: setup).flatMap(\.sessions).contains { $0.slot == .ball })
    }

    // MARK: Plan and tests

    @Test func thePlanEndsAtTheFirstTeamTraining() {
        let plan = BreakPlanner.plan(winter, today: day(-21), calendar: calendar)
        #expect(plan.kind == .seasonBreak)
        #expect(plan.start == day(-21, hour: 12))
        #expect(plan.weeks == 9)
        #expect(plan.breakSetup?.firstMatch == day(104, hour: 12))
        // Started later: from this week, rest already behind.
        let late = BreakPlanner.plan(winter, today: day(2), calendar: calendar)
        #expect(late.start == day(0, hour: 12) && late.weeks == 6)
        #expect(phases(BreakPlanner.phases(late, setup: winter, calendar: calendar)) == ["b1", "b2", "b3", "d", "br", "br"])
        // Without a team start: five weeks before the first match.
        var noStart = winter
        noStart.teamStart = nil
        #expect(BreakPlanner.plan(noStart, today: day(-21), calendar: calendar).weeks == 12)
        noStart.firstMatch = nil
        let open = BreakPlanner.plan(noStart, today: day(-21), nextMatch: day(104, hour: 15), calendar: calendar)
        #expect(open.weeks == 12 && open.breakSetup?.firstMatch == day(104, hour: 12))
        #expect(BreakPlanner.plan(noStart, today: day(-21), calendar: calendar).weeks == nil)
    }

    @Test func testsComeAfterTheRestInTheLighterWeekAndInTheBridge() {
        var setup = winter
        setup.awayWeeks = [day(-21 + 42)]
        let plan = BreakPlanner.plan(setup, today: day(-21), calendar: calendar)
        let timeline = BreakPlanner.timeline(plan, setup: setup, calendar: calendar)
        #expect(timeline.count == 9)
        #expect(timeline.map(\.test) == [nil, nil, .submax, nil, nil, .submax, nil, .submax, nil])
        #expect(timeline.map(\.scale) == [0.8, 0.8, 0.8, 0.9, 1.0, 0.65, 1, 1, 1])
        setup.goal = .improve
        setup.focus = .speed
        setup.test = .camera
        let speed = BreakPlanner.timeline(plan, setup: setup, calendar: calendar)
        #expect(speed[2].test == .camera && speed[7].test == .camera)
        setup.test = .noTest
        #expect(BreakPlanner.timeline(plan, setup: setup, calendar: calendar).allSatisfy { $0.test == nil })
        // Never two within two weeks.
        let short = BreakPlanner.tests(BreakPlanner.phases(weeks: 4, breakLength: 4), setup: BreakPlanSetup())
        #expect(short == [nil, .submax, nil, .submax])
    }

    // MARK: Snapshot and gate (§3.2 "Progrese", "Když hráč vynechává")

    func snapshot(_ plan: TrainingPlan, today: Date, log: [ActivityLogEntry], history: PlanHistory? = PlanHistory(loads: []),
                  readiness: ReadinessLevel = .unknown) -> PlanSnapshot {
        TrainingPlanner.snapshot(plan, today: today, teamPerWeek: 2, readiness: readiness, loadWellAbove: false, log: log,
                                 calendar: calendar, language: .en, history: history)
    }

    func done(_ offset: Int, _ kind: ActivityKind) -> ActivityLogEntry { ActivityLogEntry(day: day(offset), kind: kind, done: true) }

    @Test func anAbortedAttemptIsNotCountedInTheWeeksProgress() {
        let plan = BreakPlanner.plan(winter, today: day(-21), calendar: calendar)
        var entry = done(-6, .intervals)
        entry.fromWatch = true
        entry.partial = true
        #expect(snapshot(plan, today: day(1), log: [entry]).weeks[2].done == 0)
        entry.effort = 5
        #expect(snapshot(plan, today: day(1), log: [entry]).weeks[2].done == 1)
    }

    @Test func aWeekUnder70PercentRepeatsAndNothingIsMadeUp() {
        let plan = BreakPlanner.plan(winter, today: day(-21), calendar: calendar)
        // Block week 1 (23–29 Nov): one of three sessions.
        let weak = snapshot(plan, today: day(1), log: [done(-6, .intervals)])
        #expect(weak.weekIndex == 3 && weak.week.focus == .block)
        #expect(weak.isRepeating)
        #expect(weak.target.minutesScale == 0.8)
        #expect(weak.weeks[3].repeated && weak.weeks[3].state == .current)
        #expect(weak.target.total == 3)
        #expect(weak.notes.contains { $0.contains("33 %") && $0.contains("repeats") })
        #expect(weak.notes.first == "Block week 2 of 3: a little more than last week, if last week went well.")
        #expect(!weak.offerLighterBreak)

        let good = snapshot(plan, today: day(1), log: [done(-6, .intervals), done(-4, .intervals), done(-2, .gymStrength)])
        #expect(!good.isRepeating && good.target.minutesScale == 0.9)
        #expect(good.notes.contains { $0.contains("moves on") })
        #expect(good.target.layout?.flatMap(\.sessions).filter { $0.movedFrom == nil }.count == 3)

        // Without history the weeks follow the calendar.
        let calendarOnly = snapshot(plan, today: day(1), log: [], history: nil)
        #expect(!calendarOnly.isRepeating && calendarOnly.target.minutesScale == 0.9)
    }

    @Test func twoWeakWeeksOfferALighterPlan() {
        let plan = BreakPlanner.plan(winter, today: day(-21), calendar: calendar)
        let log = [done(-6, .intervals), done(1, .intervals)]
        let snap = snapshot(plan, today: day(8), log: log)
        #expect(snap.weekIndex == 4)
        #expect(snap.offerLighterBreak)
        #expect(snap.notes.contains(BreakStrings.strings(.en).offerLighter))
        // The block's third week waits until a week goes well.
        #expect(snap.target.minutesScale == 0.8 && snap.weeks[4].repeated)
        let deload = snapshot(plan, today: day(15), log: log)
        #expect(deload.week.focus == .deload && !deload.isRepeating && deload.target.minutesScale == 0.65)
        #expect(deload.notes.contains { $0.contains("goes on as planned") })
    }

    @Test func theBridgeAimsAtSixTenthsOfTheBaseline() {
        let plan = BreakPlanner.plan(winter, today: day(-21), calendar: calendar)
        let first = snapshot(plan, today: day(29), log: [])
        #expect(first.week.focus == .bridge)
        let b = first.anchor?.baseline ?? PlanProgress.typicalWeek
        #expect(abs((first.load?.low ?? 0) - 0.4 * b) < 0.001 && abs((first.load?.high ?? 0) - 0.5 * b) < 0.001)
        let full = (0..<4).map { done(29 + $0, $0 == 1 ? .gymStrength : .intervals) }
        let second = snapshot(plan, today: day(36), log: full)
        #expect(second.week.focus == .bridge && !second.isRepeating)
        #expect(abs((second.load?.high ?? 0) - 0.6 * b) < 0.001)
        let finished = snapshot(plan, today: day(43), log: full)
        #expect(finished.isFinished && finished.notes.isEmpty)
    }

    @Test func breakTargetsKeepTheirRulesEveryWeek() {
        let foci: [BreakFocus?] = [nil] + BreakFocus.allCases.map { Optional($0) }
        for focus in foci {
            for days in BreakPlanSetup.days {
                var setup = winter
                setup.goal = focus == nil ? .maintain : .improve
                setup.focus = focus
                setup.daysPerWeek = days
                setup.places = Set(BreakPlace.allCases)
                let plan = BreakPlanner.plan(setup, today: day(-21), calendar: calendar)
                for offset in stride(from: -21, through: 42, by: 7) {
                    let snap = snapshot(plan, today: day(offset, hour: 12), log: [])
                    let t = snap.target
                    #expect(t.teamPaused && t.hardSessions <= t.conditioning && t.minutesScale > 0 && t.minutesScale <= 1)
                    if snap.week.focus != .recharge && snap.week.focus != .away && !snap.isFinished {
                        #expect(t.strength >= 1, "\(String(describing: focus)) \(days) week \(snap.weekIndex)")
                    }
                    if let layout = t.layout {
                        let positions = layout.filter { $0.sessions.contains { $0.slot.isHard } }.map { BreakPlanner.mondayFirst($0.weekday) }
                        let hard = Set(positions)
                        #expect(!hard.contains { hard.contains(($0 + 1) % 7) && hard.contains(($0 + 2) % 7) })
                    }
                }
            }
        }
    }

    // MARK: The week plan follows the layout

    @Test func anAbortedAttemptLeavesTheBreakDaysSessionOpen() throws {
        var setup = BreakPlanSetup()
        setup.weekdays = [2, 4, 6]
        let week = BreakPhaseWeek(phase: .block, blockWeek: 1)
        let target = BreakPlanner.target(BreakPlanner.days(week, setup: setup), week: week, step: 0)
        func today(_ log: [ActivityLogEntry]) -> [ActivitySuggestion] {
            ActivitySuggester.week(ActivityPlanContext(today: monday, schedule: WeeklySchedule(sessions: []), fixtures: [],
                                                       recordedMatches: [], manualNextMatch: nil, available: [], readiness: .green,
                                                       lastNightHours: 8, loadWellAbove: false, log: log, plan: target),
                                   calendar: calendar, language: .en)[0].suggestions
        }
        let open = today([])
        let id = try #require(open.first?.workout)
        var entry = ActivityLogEntry(day: monday, kind: id.workout.logKind, done: true, workout: id, minutes: 5, partial: true,
                                     fromWatch: true)
        #expect(today([entry]) == open)
        entry.effort = 5
        // Rated but only a short try: still open. Most of it done and rated: done.
        #expect(today([entry]) == open)
        entry.minutes = id.workout.minutes.lowerBound
        #expect(!today([entry]).contains { $0.workout == id })
    }

    @Test func theWeekPlanShowsTheChosenDaysWithoutCatchingUp() {
        var setup = BreakPlanSetup()
        setup.weekdays = [3, 5, 7]
        let week = BreakPhaseWeek(phase: .block, blockWeek: 1)
        let target = BreakPlanner.target(BreakPlanner.days(week, setup: setup), week: week, step: 0)
        let tueThu = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60)])
        func plan(_ today: Date, log: [ActivityLogEntry] = [], readiness: ReadinessLevel = .green) -> [PlannedDay] {
            ActivitySuggester.week(ActivityPlanContext(today: today, schedule: tueThu, fixtures: [], recordedMatches: [], manualNextMatch: nil,
                                                       available: [], readiness: readiness, lastNightHours: 8, loadWellAbove: false,
                                                       log: log, plan: target), calendar: calendar, language: .en)
        }
        let days = plan(monday)
        #expect(days.allSatisfy { $0.teamSessions.isEmpty })
        let planned = days.filter { !$0.suggestions.isEmpty }.map { calendar.component(.weekday, from: $0.day) }
        #expect(planned == [3, 5, 7])
        #expect(days.flatMap(\.suggestions).allSatisfy { $0.workout != nil })
        #expect(days[1].suggestions.first?.workout == .fourByFour)
        #expect(days[0].note == BreakStrings.strings(.en).noteFreeDay)
        // Tuesday missed: Wednesday stays free, nothing moves.
        let wednesday = plan(day(2))
        #expect(wednesday[0].suggestions.isEmpty && wednesday[2].suggestions.isEmpty)
        #expect(wednesday.prefix(5).flatMap(\.suggestions).count == 2)
        // A red morning keeps today's hard session out.
        let red = plan(day(1), readiness: .red)
        #expect(red[0].suggestions.isEmpty)
        // Done already: not suggested again.
        let logged = plan(day(1), log: [ActivityLogEntry(day: day(1, hour: 7), kind: .intervals, done: true)])
        #expect(logged[0].suggestions.isEmpty && logged[0].logged.count == 1)
        #expect(Set(days.flatMap(\.suggestions).map(\.id)).count == days.flatMap(\.suggestions).count)
    }

    // MARK: Handover to pre-season (L5)

    @Test func theTeamStartHandsOverToPreSeason() {
        let plan = BreakPlanner.plan(winter, today: day(-21), calendar: calendar)
        let during = TrainingPlanner.suggest(today: day(20), fixtures: [], recordedMatches: [], lastFootball: nil, current: plan,
                                             dismissed: nil, calendar: calendar, language: .en)
        #expect(during == nil)
        let handover = TrainingPlanner.suggest(today: day(43), fixtures: [], recordedMatches: [], lastFootball: nil, current: plan,
                                               dismissed: nil, calendar: calendar, language: .en)
        #expect(handover?.plan.kind == .preseason)
        #expect(handover?.plan.start == day(42))
        #expect(handover?.plan.weeks == 8)
        #expect(handover?.reason.hasPrefix("Your team is back in training: 8 weeks") == true)
        var long = winter
        long.firstMatch = day(42 + 7 * 14)
        let capped = TrainingPlanner.suggest(today: day(43), fixtures: [], recordedMatches: [], lastFootball: nil,
                                             current: BreakPlanner.plan(long, today: day(-21), calendar: calendar), dismissed: nil,
                                             calendar: calendar, language: .en)
        #expect(capped?.plan.weeks == TrainingPlanKind.preseasonWeeksAfterBreak.upperBound)
        let dismissed = TrainingPlanner.suggest(today: day(43), fixtures: [], recordedMatches: [], lastFootball: nil, current: plan,
                                                dismissed: PlanDismissal(kind: .preseason, day: day(42)), calendar: calendar, language: .en)
        #expect(dismissed == nil)
    }

    // MARK: Storage

    @Test func theSetupTravelsWithThePlanAndOldPlansStillLoad() throws {
        var setup = winter
        setup.goal = .improve
        setup.focus = .speed
        setup.places = [.gym, .hill]
        setup.sport = .futsal
        setup.awayWeeks = [day(21)]
        let plan = BreakPlanner.plan(setup, today: day(-21), calendar: calendar)
        let decoded = try JSONDecoder().decode(TrainingPlan.self, from: JSONEncoder().encode(plan))
        #expect(decoded == plan)
        let old = try JSONDecoder().decode(TrainingPlan.self, from: Data(#"{"kind":"seasonBreak","start":0,"weeks":4}"#.utf8))
        #expect(old.breakSetup == nil)
        let odd = try JSONDecoder().decode(BreakPlanSetup.self,
                                           from: Data(#"{"goal":"sleep","places":["gym","moon"],"sport":"chess","daysPerWeek":"x"}"#.utf8))
        #expect(odd.goal == .maintain && odd.places == [.gym] && odd.sport == nil && odd.daysPerWeek == 3)
        #expect(BreakPlace.defaults(for: [.gymStrength, .cycling]) == [.pitch, .home, .gym, .bike])
    }

    @Test func aPlanSavedWithTheWithdrawnBodyGoalStillLoadsAsStrength() throws {
        let old = try JSONDecoder().decode(BreakPlanSetup.self, from: Data(#"{"goal":"improve","focus":"body","daysPerWeek":4}"#.utf8))
        #expect(old.goal == .improve && old.focus == .strength && old.effectiveFocus == .strength && old.daysPerWeek == 4)
        #expect(BreakFocus.allCases.map(\.rawValue) == ["endurance", "speed", "strength"])
        #expect(BreakFocus(rawValue: "body") == nil)
        let plan = BreakPlanner.plan(old, today: day(-21), calendar: calendar)
        #expect(!BreakPlanner.timeline(plan, setup: old, calendar: calendar).isEmpty)
        let unknown = try JSONDecoder().decode(BreakPlanSetup.self, from: Data(#"{"goal":"improve","focus":"weight"}"#.utf8))
        #expect(unknown.focus == nil)
    }

    @Test func noBreakTextTalksAboutWeight() {
        for language in AppLanguage.allCases {
            let s = BreakStrings.strings(language)
            let text = (BreakFocus.allCases.flatMap { [s.focusTitle($0), s.focusDetail($0)] }
                + BreakGoal.allCases.flatMap { [s.goalTitle($0), s.goalDetail($0)] }).joined(separator: " ")
            #expect(!text.contains("0,7") && !text.contains("0.7"), "\(language)")
        }
    }

    // MARK: Text

    @Test func everyTextIsThereAndMakesNoClaims() {
        for language in AppLanguage.allCases {
            let s = BreakStrings.strings(language)
            var all: [String] = BreakGoal.allCases.flatMap { [s.goalTitle($0), s.goalDetail($0)] }
            all += BreakFocus.allCases.flatMap { [s.focusTitle($0), s.focusDetail($0)] }
            all += BreakMix.allCases.flatMap { [s.mixTitle($0), s.mixDetail($0)] }
            all += [s.focusHint, s.mixQuestion]
            all += BreakPhase.allCases.flatMap { [s.phaseTitle($0), s.phaseNote($0, 2)] }
            all += BreakSlot.allCases.flatMap { [s.slotTitle($0), s.reason($0)] }
            all += BreakTest.allCases.map(s.testTitle) + BreakPlace.allCases.map(s.placeTitle)
            all += BreakSport.allCases.map(s.sportTitle)
            all += [s.offerLighter, s.basis, s.sportFooter, s.datesFooter, s.reasonTeamPreseason(8), s.weekGoesOn(40)]
            #expect(all.allSatisfy { !$0.isEmpty })
            let text = all.joined(separator: " ").lowercased()
            for phrase in forbiddenClaimPhrases[language] ?? [] {
                #expect(!text.contains(phrase), "\(language): \(phrase)")
            }
            for focus in PlanFocus.allCases {
                #expect(!(L10n.plans(language).focusTitles[focus] ?? "").isEmpty && !(L10n.plans(language).focusDetails[focus] ?? "").isEmpty)
            }
            func words(_ text: String, _ n: Int) -> String { text.replacingOccurrences(of: "\(n)", with: "#") }
            #expect(words(s.weeksCount(1), 1) != words(s.weeksCount(2), 2), "\(language)")
            #expect(words(s.reasonTeamPreseason(1), 1) != words(s.reasonTeamPreseason(2), 2), "\(language)")
            if language == .cs || language == .pl {
                #expect(words(s.weeksCount(2), 2) != words(s.weeksCount(5), 5), "\(language)")
            }
            if language == .cs {
                #expect(words(s.daysValue(2), 2) != words(s.daysValue(5), 5))
            }
        }
        #expect(BreakStrings.strings(.fr).goalQuestion.contains("veux-tu"))
        #expect(BreakStrings.strings(.cs).minutesValue(60) == "60+ min")
    }

    // MARK: Before the break, across weeks, after the season

    @Test func aBreakPlannedBeforeTheLastMatchLeavesThisWeekToTheTeam() {
        var setup = winter
        setup.lastMatch = day(5, hour: 15)
        let plan = BreakPlanner.plan(setup, today: monday, calendar: calendar)
        #expect(plan.start == day(7, hour: 12))
        let before = snapshot(plan, today: day(1), log: [])
        #expect(before.startsLater && !before.isRunning && !before.isFinished)
        #expect(before.weekIndex == 0 && before.weeks.allSatisfy { $0.state == .upcoming })
        #expect(before.ease == nil && before.target.layoutWeek == nil && before.target.nextLayout == nil)
        #expect(before.weekText(in: .en).hasPrefix("Starts "))
        let started = snapshot(plan, today: day(8), log: [])
        #expect(!started.startsLater && started.isRunning && started.weeks[0].state == .current)
        #expect(started.weekText(in: .en) == "Week 1 of 5")
    }

    @Test func onlyAFixtureAfterTheSeasonIsTheFirstMatch() {
        // "First league match" switched off, no team start, and the next fixture is the season's own last match.
        var setup = BreakPlanSetup()
        setup.lastMatch = day(6, hour: 14)
        let plan = BreakPlanner.plan(setup, today: monday, nextMatch: day(6, hour: 14), calendar: calendar)
        #expect(plan.weeks == nil && plan.breakSetup?.firstMatch == nil)
        #expect(BreakPlanner.end(of: plan, calendar: calendar) == .openEnded)
        #expect(BreakPlanner.timeline(plan, setup: plan.breakSetup ?? setup, calendar: calendar).count == 8)
        // An old manual match date says nothing either.
        var played = BreakPlanSetup()
        played.lastMatch = day(-2, hour: 14)
        #expect(BreakPlanner.plan(played, today: monday, nextMatch: day(-40), calendar: calendar).weeks == nil)
        #expect(BreakPlanner.firstMatch(from: day(0, hour: 20), after: played.lastMatch, today: monday, calendar: calendar) == nil)
        // A match a few days after the last one means the season still runs; three weeks after it, a break lies between.
        #expect(BreakPlanner.firstMatch(from: day(10, hour: 15), after: played.lastMatch, today: monday, calendar: calendar) == nil)
        #expect(BreakPlanner.firstMatch(from: day(19, hour: 15), after: played.lastMatch, today: monday, calendar: calendar)
            == day(19, hour: 12))
        #expect(BreakPlanner.firstMatch(from: day(5, hour: 15), after: nil, today: monday, calendar: calendar) == nil)
        #expect(BreakPlanner.firstMatch(from: day(30, hour: 15), after: nil, today: monday, calendar: calendar) == day(30, hour: 12))
        // A fixture after the season is the first match: the break ends five weeks before it.
        let spring = BreakPlanner.plan(played, today: monday, nextMatch: day(104, hour: 15), calendar: calendar)
        #expect(spring.breakSetup?.firstMatch == day(104, hour: 12) && spring.weeks == 9)
        #expect(BreakPlanner.end(of: spring, calendar: calendar) == .beforeFirstMatch(day(69, hour: 12)))
        var team = played
        team.teamStart = day(42)
        #expect(BreakPlanner.end(of: BreakPlanner.plan(team, today: monday, calendar: calendar), calendar: calendar)
            == .teamStart(day(42, hour: 12)))
    }

    @Test func noDayHasTwoSessionsLoggedAsTheSameKind() {
        let foci: [BreakFocus?] = [nil] + BreakFocus.allCases.map { Optional($0) }
        let places: [BreakPlace] = BreakPlace.allCases
        let weeks: [BreakPhaseWeek] = [BreakPhaseWeek(phase: .block, blockWeek: 1), BreakPhaseWeek(phase: .bridge, bridgeWeek: 1, bridgeWeeks: 2)]
        var clashes: [String] = []
        for focus in foci {
            for days in BreakPlanSetup.days {
                for mask in 0..<(1 << places.count) {
                    var setup = BreakPlanSetup()
                    setup.goal = focus == nil ? .maintain : .improve
                    setup.focus = focus
                    setup.daysPerWeek = days
                    setup.places = Set(places.indices.filter { mask & (1 << $0) != 0 }.map { places[$0] })
                    for week in weeks {
                        for day in BreakPlanner.days(week, setup: setup) {
                            let kinds: [ActivityKind] = day.sessions.compactMap { $0.workout?.workout.logKind }
                            if Set(kinds).count != kinds.count { clashes.append("\(String(describing: focus)) \(days) \(mask) \(day.weekday)") }
                        }
                    }
                }
            }
        }
        #expect(clashes.isEmpty, "\(clashes.prefix(5))")
    }

    @Test func aSpeedWeekLoggedAsTheWeekPlanLogsItMovesOn() {
        var setup = winter
        setup.goal = .improve
        setup.focus = .speed
        setup.daysPerWeek = 4
        let plan = BreakPlanner.plan(setup, today: day(-21), calendar: calendar)
        // Block week 1 (23–29 Nov), logged one entry per kind and day as "Done" in the week plan does.
        let first = snapshot(plan, today: day(-7), log: [])
        #expect(first.week.focus == .block)
        var log: [ActivityLogEntry] = []
        for planned in first.target.layout ?? [] {
            for kind in Set(planned.sessions.compactMap { $0.workout?.workout.logKind }) {
                log.append(ActivityLogEntry(day: day(-7 + BreakPlanner.mondayFirst(planned.weekday)), kind: kind, done: true))
            }
        }
        #expect(log.count == first.target.total)
        let next = snapshot(plan, today: day(1), log: log)
        #expect(!next.isRepeating && next.target.minutesScale == 0.9)
    }

    @Test func aFinishedBreakLeavesOnlyItsPreferences() {
        var old = winter
        old.goal = .improve
        old.focus = .strength
        old.daysPerWeek = 4
        old.places = [.gym, .bike]
        old.sport = .futsal
        old.awayWeeks = [day(21)]
        var winterPlan = BreakPlanner.plan(old, today: day(-21), calendar: calendar)
        winterPlan.anchor = PlanAnchor(baseline: 2_000, baselineWeeks: 3)
        // June 2027: the winter break finished long ago.
        let june = day(200)
        #expect(BreakPlanner.running(winterPlan, today: june, calendar: calendar) == nil)
        let draft = BreakPlanner.draft(current: winterPlan, today: june, lastMatch: day(195, hour: 17), nextMatch: day(250, hour: 17),
                                       places: [.pitch], calendar: calendar)
        #expect(draft.goal == .improve && draft.focus == .strength && draft.daysPerWeek == 4 && draft.places == [.gym, .bike])
        #expect(draft.teamStart == nil && draft.awayWeeks.isEmpty && draft.sport == nil)
        #expect(draft.lastMatch == day(195, hour: 12) && draft.firstMatch == day(250, hour: 12))
        let summer = BreakPlanner.replan(draft, current: winterPlan, today: june, nextMatch: nil, calendar: calendar)
        #expect(summer.start == day(196, hour: 12) && summer.anchor == nil)
        // While the winter break runs, its answers, start and baseline week stay.
        #expect(BreakPlanner.draft(current: winterPlan, today: day(1), lastMatch: nil, nextMatch: nil, places: [], calendar: calendar)
            == winterPlan.breakSetup)
        var fewer = winterPlan.breakSetup ?? old
        fewer.daysPerWeek = 2
        let kept = BreakPlanner.replan(fewer, current: winterPlan, today: day(1), nextMatch: nil, calendar: calendar)
        #expect(kept.start == winterPlan.start && kept.anchor == winterPlan.anchor && kept.breakSetup?.daysPerWeek == 2)
        // Without an earlier break the places follow the extras.
        #expect(BreakPlanner.draft(current: nil, today: june, lastMatch: nil, nextMatch: nil, places: [.pool], calendar: calendar).places
            == [.pool])
    }

    @Test func restAndAwayWeeksAreNeitherDoneNorMissed() {
        var setup = winter
        setup.awayWeeks = [day(-7)]
        let plan = BreakPlanner.plan(setup, today: day(-21), calendar: calendar)
        let snap = snapshot(plan, today: day(1), log: [])
        #expect(Array(snap.weeks.prefix(3).map(\.state)) == [.rest, .rest, .away])
        let plain = snapshot(TrainingPlan(kind: .seasonBreak, start: day(-14), weeks: 6), today: day(1), log: [])
        #expect(Array(plain.weeks.prefix(3).map(\.state)) == [.rest, .rest, .current])
        for language in AppLanguage.allCases {
            let s = BreakStrings.strings(language)
            #expect(!s.weekRest.isEmpty && !s.weekAway.isEmpty && s.weekRest != s.weekAway)
            #expect(s.startsOn("x").contains("x") && s.endsBeforeMatch("x").contains("x"))
        }
    }

    @Test func theWeekPlanFollowsNextWeekAndTheTeamAfterTheBreak() {
        var setup = winter
        setup.awayWeeks = [day(7)]
        let plan = BreakPlanner.plan(setup, today: day(-21), calendar: calendar)
        let tueThu = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        func weekPlan(_ today: Date) -> [PlannedDay] {
            let target = snapshot(plan, today: today, log: []).target
            return ActivitySuggester.week(ActivityPlanContext(today: today, schedule: tueThu, fixtures: [], recordedMatches: [],
                                                              manualNextMatch: nil, available: [], readiness: .green, lastNightHours: 8,
                                                              loadWellAbove: false, log: [], plan: target), calendar: calendar, language: .en)
        }
        // Friday of block week 2: Friday keeps its session; the next week is away, so Monday to Thursday stay empty.
        let friday = weekPlan(day(4))
        #expect(!friday[0].suggestions.isEmpty)
        #expect(friday[3...6].allSatisfy { $0.suggestions.isEmpty && $0.teamSessions.isEmpty })
        // The break's last week: from the first team training on, the team's week is back.
        let last = weekPlan(day(39))
        #expect(last[4].teamSessions.count == 1 && last[4].suggestions.isEmpty && last[6].teamSessions.count == 1)
        #expect(last[0].teamSessions.isEmpty)
    }

    @Test func breakDatesAreKeptAtNoon() {
        var setup = winter
        setup.awayWeeks = [day(14)]
        let plan = BreakPlanner.plan(setup, today: day(-21), calendar: calendar)
        let stored = plan.breakSetup ?? setup
        let dates: [Date] = [plan.start] + [stored.lastMatch, stored.teamStart, stored.firstMatch].compactMap { $0 } + stored.awayWeeks
        #expect(dates.count == 5 && dates.allSatisfy { calendar.component(.hour, from: $0) == 12 })
        // Seen seven hours further west, the plan keeps its weeks.
        let west = Trends.weekCalendar(timeZone: TimeZone(secondsFromGMT: -7 * 3600)!)
        func snap(_ calendar: Calendar) -> PlanSnapshot {
            TrainingPlanner.snapshot(plan, today: day(1, hour: 12), teamPerWeek: 2, readiness: .unknown, loadWellAbove: false, log: [],
                                     calendar: calendar, language: .en)
        }
        #expect(snap(west).weekIndex == snap(calendar).weekIndex && snap(west).week.focus == snap(calendar).week.focus)
        #expect(BreakPlanner.phases(plan, setup: stored, calendar: west).map(\.phase)
            == BreakPlanner.phases(plan, setup: stored, calendar: calendar).map(\.phase))
    }
}

/// The dates the questionnaire offers: a break never ends before it starts.
struct BreakReturnDateTests {
    let calendar = AdviceWorld.calendar
    /// Wednesday 2 December 2026.
    let today = AdviceWorld.now

    func start(_ setup: BreakPlanSetup) -> Date {
        BreakPlanner.plan(setup, today: today, calendar: calendar).startWeek(calendar)
    }

    @Test(arguments: [nil, -30, -24, -3, -1, 0, 2, 4, 10]) func theSuggestedReturnComesAfterTheStart(_ lastMatch: Int?) {
        var setup = BreakPlanSetup()
        setup.lastMatch = lastMatch.map { AdviceWorld.day($0, hour: 15) }
        let earliest = BreakPlanner.earliestReturn(after: setup.lastMatch, today: today, calendar: calendar)
        let team = BreakPlanner.suggestedTeamStart(setup, today: today, calendar: calendar)
        #expect(earliest > today)
        #expect(earliest >= start(setup))
        #expect(team >= earliest)
        setup.teamStart = team
        let match = BreakPlanner.suggestedFirstMatch(setup, today: today, calendar: calendar)
        #expect(calendar.dateComponents([.day], from: team, to: match).day == TrainingPlanner.preseasonLeadDays)
        #expect(team > start(setup))
        // Without a team date the first match alone must not end the break before it starts either.
        setup.teamStart = nil
        setup.firstMatch = BreakPlanner.suggestedFirstMatch(setup, today: today, calendar: calendar)
        let end = BreakPlanner.end(setup, calendar: calendar)
        #expect(end.map { $0 > start(setup) } == true)
    }

    @Test func theTeamIsBackThreeWeeksAfterALastMatchToday() {
        var setup = BreakPlanSetup()
        setup.lastMatch = today
        #expect(BreakPlanner.suggestedTeamStart(setup, today: today, calendar: calendar) == AdviceWorld.day(21, hour: 12))
    }
}
