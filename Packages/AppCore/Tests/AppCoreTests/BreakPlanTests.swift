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
        #expect(plan.start == day(-21))
        #expect(plan.weeks == 9)
        #expect(plan.breakSetup?.firstMatch == winter.firstMatch)
        // Started later: from this week, rest already behind.
        let late = BreakPlanner.plan(winter, today: day(2), calendar: calendar)
        #expect(late.start == monday && late.weeks == 6)
        #expect(phases(BreakPlanner.phases(late, setup: winter, calendar: calendar)) == ["b1", "b2", "b3", "d", "br", "br"])
        // Without a team start: five weeks before the first match.
        var noStart = winter
        noStart.teamStart = nil
        #expect(BreakPlanner.plan(noStart, today: day(-21), calendar: calendar).weeks == 12)
        noStart.firstMatch = nil
        let open = BreakPlanner.plan(noStart, today: day(-21), nextMatch: day(104, hour: 15), calendar: calendar)
        #expect(open.weeks == 12 && open.breakSetup?.firstMatch == day(104, hour: 15))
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

    func done(_ offset: Int, _ kind: ActivityKind) -> ActivityLogEntry { ActivityLogEntry(day: day(offset, hour: 18), kind: kind, done: true) }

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
        #expect(good.target.layout?.flatMap(\.sessions).count == 3)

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

    // MARK: Text

    @Test func everyTextIsThereAndMakesNoClaims() {
        for language in AppLanguage.allCases {
            let s = BreakStrings.strings(language)
            let all = BreakGoal.allCases.flatMap { [s.goalTitle($0), s.goalDetail($0)] }
                + BreakFocus.allCases.flatMap { [s.focusTitle($0), s.focusDetail($0)] }
                + BreakPhase.allCases.flatMap { [s.phaseTitle($0), s.phaseNote($0, 2)] }
                + BreakSlot.allCases.flatMap { [s.slotTitle($0), s.reason($0)] }
                + BreakTest.allCases.map(s.testTitle) + BreakPlace.allCases.map(s.placeTitle) + BreakSport.allCases.map(s.sportTitle)
                + [s.offerLighter, s.basis, s.sportFooter, s.datesFooter, s.reasonTeamPreseason(8), s.weekGoesOn(40)]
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
}
