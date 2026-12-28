@testable import AppCore
import Foundation
import Testing

struct WatchCatalogueTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        return calendar
    }()

    private var today: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 10))! }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: today))!
    }

    private let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)

    private func planner(log: [ActivityLogEntry] = [], matchDays: Set<Date> = []) -> WorkoutPlanner {
        WorkoutPlanner(today: today, calendar: calendar, matchDays: matchDays, schedule: WeeklySchedule(sessions: []),
                       readiness: .green, log: log)
    }

    private func planned(_ offset: Int, match: Bool = false, teams: [TeamSession] = [],
                         suggestions: [ActivitySuggestion] = [], label: String? = nil) -> PlannedDay {
        PlannedDay(day: day(offset), isMatchDay: match, matchLabel: label, matchDayCode: nil, teamSessions: teams,
                   suggestions: suggestions, logged: [], note: nil)
    }

    private func suggestion(_ offset: Int, _ workout: WorkoutID) -> ActivitySuggestion {
        ActivitySuggestion(day: day(offset), kind: workout.workout.logKind, minutes: 40, reason: "", timing: nil, workout: workout)
    }

    private func build(_ planner: WorkoutPlanner, week: [PlannedDay]? = nil, gym: GymWatchPlan? = nil,
                       recorded: Set<SessionKind> = []) -> WatchCatalogue {
        WatchCatalogue.build(planner: planner, anchors: anchors, week: week ?? (0..<7).map { planned($0) }, done: [],
                             recorded: recorded, gym: gym, language: .en)
    }

    @Test func onlyShortMobilityWithoutPlus() {
        let planner = self.planner()
        let all = build(planner)
        let short = WatchCatalogue.build(planner: planner, anchors: anchors, week: (0..<7).map { planned($0) }, done: [],
                                         longMobility: false, language: .en)
        #expect(all.items.contains { $0.mobility?.length == .long })
        #expect(short.items.compactMap(\.mobility).allSatisfy { $0.length == .short })
        #expect(short.items.filter { $0.mobility == nil } == all.items.filter { $0.mobility == nil })
    }

    private func gymPlan() -> GymWatchPlan {
        let set = GymGenerator.generate(GymSetRequest(part: .shoulders, variant: .strength, mechanics: .mix, place: .gym),
                                        disliked: [], recent: [:])
        return GymWatchPlan(GymSessionState(plan: set, started: day(0), id: UUID()), log: GymLog(), sent: day(0), calendar: calendar)
    }

    // MARK: What is on

    @Test func theDayIsTheWatchsOwnAlsoOverMidnight() {
        let catalogue = build(planner(), week: (0..<7).map { planned($0, suggestions: $0 == 1 ? [suggestion(1, .easyRun)] : []) })
        let lateTonight = day(1).addingTimeInterval(-60)
        let afterMidnight = day(1).addingTimeInterval(60)
        #expect(catalogue.dayIndex(now: lateTonight, calendar: calendar) == 0)
        #expect(catalogue.dayIndex(now: afterMidnight, calendar: calendar) == 1)
        #expect(WatchToday.of(catalogue, now: lateTonight, calendar: calendar, done: WatchDoneLog(), matchNow: false) == .rest)
        #expect(WatchToday.of(catalogue, now: afterMidnight, calendar: calendar, done: WatchDoneLog(), matchNow: false)
            .entries.map(\.workout) == [.easyRun])
    }

    @Test func pastTheLastDayNothingIsShown() {
        let catalogue = build(planner(), week: (0..<7).map { planned($0, suggestions: [suggestion($0, .easyRun)]) })
        #expect(WatchToday.of(catalogue, now: day(6), calendar: calendar, done: WatchDoneLog(), matchNow: false).entries.count == 1)
        #expect(WatchToday.of(catalogue, now: day(7), calendar: calendar, done: WatchDoneLog(), matchNow: false) == .expired)
        #expect(WatchToday.of(nil, now: day(0), calendar: calendar, done: WatchDoneLog(), matchNow: false) == .noData)
    }

    @Test func matchTeamTrainingAndWorkoutEachShowOnce() throws {
        let team = TeamSession(weekday: 2, startMinutes: 18 * 60, durationMinutes: 90)
        let catalogue = build(planner(), week: [
            planned(0, match: true, teams: [team], label: "vs FK Dubina"),
            planned(1, teams: [team], suggestions: [suggestion(1, .coreCircuit)]),
        ])
        #expect(catalogue.days[0].entries.map(\.kind) == [.match])
        #expect(catalogue.days[1].entries.map(\.kind) == [.training, .workout])
        #expect(catalogue.days[1].entries[0].minutes == 90)
        // The match-now tile already shows the match.
        #expect(WatchToday.of(catalogue, now: day(0), calendar: calendar, done: WatchDoneLog(), matchNow: true) == .entries([]))
    }

    @Test func aRecordedMatchIsNotOfferedAgain() {
        let catalogue = build(planner(), week: [planned(0, match: true)], recorded: [.match])
        #expect(WatchToday.of(catalogue, now: day(0), calendar: calendar, done: WatchDoneLog(), matchNow: false) == .done)
    }

    @Test func whatWasDoneOnTheWatchTodayIsNotOfferedAgainUntilTomorrow() {
        let catalogue = build(planner(), week: (0..<7).map { planned($0, suggestions: [suggestion($0, .easyRun)]) })
        var done = WatchDoneLog()
        done.add("w.easyRun", complete: true, now: day(0), calendar: calendar)
        #expect(WatchToday.of(catalogue, now: day(0), calendar: calendar, done: done, matchNow: false) == .done)
        #expect(WatchToday.of(catalogue, now: day(1), calendar: calendar, done: done, matchNow: false).entries.count == 1)
        #expect(done.today(now: day(1), calendar: calendar).complete.isEmpty)
    }

    // MARK: The library

    @Test func everyGuidableWorkoutAndEveryMobilitySetIsThereOnce() {
        let catalogue = build(planner())
        let workouts = catalogue.items.filter { $0.mobility == nil }.map(\.workout)
        #expect(Set(workouts) == Set(WorkoutCatalog.all.filter { GuidedPlan.supports($0) }.map(\.id)))
        #expect(workouts.count == Set(workouts).count)
        #expect(!workouts.contains(.easySwim))
        let sets = catalogue.items.compactMap(\.mobility)
        #expect(sets.count == MobilitySetID.allCases.reduce(0) { $0 + $1.lengths.count })
        #expect(Set(catalogue.items.map(\.id)).count == catalogue.items.count)
    }

    @Test func thePlanIsTheOneStartOnWatchSends() throws {
        let planner = self.planner()
        let catalogue = build(planner)
        for id in [WorkoutID.fourByFour, .heavyLegs] {
            let item = try #require(catalogue.item(id))
            let id1 = UUID()
            let started = try #require(catalogue.startPlan(item, now: today, calendar: calendar, id: id1))
            #expect(started == planner.watchPlan(id, anchors: anchors, id: id1, created: today))
        }
        let item = try #require(catalogue.item(.fourByFour))
        #expect(catalogue.startPlan(item, now: today, calendar: calendar)?.addable?.isEmpty == false)
        #expect(catalogue.startPlan(item, now: day(1), calendar: calendar)?.addable == nil)
    }

    @Test func everyStartHasItsOwnIdAndTime() throws {
        let catalogue = build(planner())
        let item = try #require(catalogue.item(.coreCircuit))
        let first = try #require(catalogue.startPlan(item, now: today, calendar: calendar))
        let second = try #require(catalogue.startPlan(item, now: day(1), calendar: calendar))
        #expect(first.id != second.id)
        #expect(second.created == day(1))
    }

    /// The same workout on two days makes two entries; twice on one day only when the watch says it is a second one.
    @Test func resultsFromTheCatalogueAreLoggedOncePerStart() {
        func result(_ end: Date, again: Bool? = nil) -> GuidedResult {
            var result = GuidedResult(planID: UUID(), workout: .coreCircuit, end: end, minutes: 20, effort: 5,
                                      completedWork: 4, totalWork: 4)
            result.again = again
            return result
        }
        let first = result(today), tomorrow = result(day(1).addingTimeInterval(36_000))
        var log = first.adding(to: [], calendar: calendar)
        log = first.adding(to: log, calendar: calendar)
        #expect(log.count == 1)
        log = tomorrow.adding(to: log, calendar: calendar)
        #expect(log.count == 2)
        let second = result(today.addingTimeInterval(3_600), again: true)
        log = second.adding(to: log, calendar: calendar, again: second.again == true)
        log = second.adding(to: log, calendar: calendar, again: true)
        #expect(log.count == 3)
    }

    // MARK: Advice

    @Test func aWorkoutNotAdvisedYetSaysWhyAndCanStartAnyway() throws {
        let catalogue = build(planner(matchDays: [day(1)]))
        let item = try #require(catalogue.item(.heavyLegs))
        let advice = try #require(catalogue.advice(for: item, now: today, calendar: calendar))
        #expect(advice.anyway)
        #expect(!advice.reason.isEmpty)
        #expect(advice.next.map { $0 > day(1) } == true)
        #expect(catalogue.startPlan(item, now: today, calendar: calendar) != nil)
    }

    @Test func adviceFollowsTheDay() throws {
        let catalogue = build(planner(matchDays: [day(3)]))
        let item = try #require(catalogue.item(.heavyLegs))
        #expect(catalogue.advice(for: item, now: day(2), calendar: calendar) != nil)
        #expect(item.adviceOfDay.count == WatchCatalogue.dayCount)
        #expect(catalogue.advice(for: item, now: day(10), calendar: calendar) == nil)
    }

    // MARK: Gym

    @Test func theGymSetStartsAfreshEachTime() throws {
        let catalogue = build(planner(), gym: gymPlan())
        let first = try #require(catalogue.gymStart(now: today, calendar: calendar))
        let second = try #require(catalogue.gymStart(now: day(2), calendar: calendar))
        #expect(first.state.id != second.state.id)
        #expect(second.state.started == day(2))
        #expect(second.state.setsDone == 0)
        #expect(second.isFresh(now: day(2)))
        #expect(catalogue.gymStart(now: day(7), calendar: calendar) == nil)
    }

    // MARK: Transfer

    @Test func unchangedDataBuildsAnEqualCatalogueThatSurvivesTheTransfer() throws {
        let gym = gymPlan()
        let first = build(planner(), gym: gym), second = build(planner(), gym: gym)
        #expect(first == second)
        #expect(WatchCatalogue.decode(try first.encoded()) == first)
    }

    /// The catalogue goes as a compressed file; the limit keeps it from growing unnoticed.
    @Test func theEncodedSizeStaysReasonable() throws {
        let size = try build(planner(matchDays: [day(3)]), gym: gymPlan()).encoded().count
        print("watch catalogue: \(size) bytes")
        #expect(size > 1_000)
        #expect(size < 250_000)
    }

    @Test func whatANewerPhoneSendsIsLeftOutNotFatal() throws {
        let catalogue = build(planner(), week: [planned(0, suggestions: [suggestion(0, .easyRun)])])
        var object = try #require(JSONSerialization.jsonObject(with: catalogue.encoded()) as? [String: Any])
        var items = try #require(object["items"] as? [[String: Any]])
        items[0]["group"] = "climbing"
        object["items"] = items
        var days = try #require(object["days"] as? [[String: Any]])
        var entries = try #require(days[0]["entries"] as? [[String: Any]])
        entries.append(["kind": "regatta"])
        days[0]["entries"] = entries
        object["days"] = days
        object["somethingNew"] = 1
        object["gym"] = ["state": 1]
        let read = try #require(WatchCatalogue.decode(JSONSerialization.data(withJSONObject: object)))
        #expect(read.items.count == catalogue.items.count - 1)
        #expect(read.days[0].entries == catalogue.days[0].entries)
        #expect(read.gym == nil)
        #expect(WatchCatalogue.decode(Data("{}".utf8)) == nil)
    }

    @Test func aResultWithoutTheNewFieldStillReads() throws {
        let result = GuidedResult(planID: UUID(), workout: .easyRun, end: today, minutes: 30, effort: 4, completedWork: 1, totalWork: 1)
        let data = try JSONEncoder().encode(result)
        #expect(!String(decoding: data, as: UTF8.self).contains("again"))
        #expect(try JSONDecoder().decode(GuidedResult.self, from: data).again == nil)
    }
}
