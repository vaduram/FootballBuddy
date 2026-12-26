@testable import AppCore
import Foundation
import Testing

struct FormOverviewTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)

    private func daysAgo(_ days: [Int]) -> [Date] { days.map { now.addingTimeInterval(-Double($0) * 86_400) } }

    @Test func countsTheLastFourWeeksAgainstTheFourBefore() {
        let form = FootballForm.compute(matches: daysAgo([2, 9, 16, 23, 30, 37, 44, 53]),
                                        trainings: daysAgo([3, 10, 17, 31, 33, 38, 40, 45, 47, 52, 54]), now: now)
        #expect(form.matches == FootballForm.Count(now: 4, before: 4))
        #expect(form.trainings == FootballForm.Count(now: 3, before: 8))
        #expect(form.headline(language: .en) == "You play as much, you train less")
        #expect(form.headline(language: .cs) == "Hraješ stejně, trénuješ méně")
    }

    @Test func aShortHistoryIsNotCompared() {
        let form = FootballForm.compute(matches: daysAgo([2, 9]), trainings: daysAgo([20]), now: now)
        #expect(form.matches == FootballForm.Count(now: 2, before: nil))
        #expect(form.headline(language: .en) == "Still learning your usual")
    }

    @Test func nothingRecentIsSaidAsSuch() {
        let form = FootballForm.compute(matches: daysAgo([55]), trainings: [], now: now)
        #expect(form.headline(language: .en) == "Nothing recorded in 4 weeks")
    }

    @Test func oneSessionOfFourOrMoreIsTheSame() {
        #expect(FootballForm.Count(now: 3, before: 4).change == .same)
        #expect(FootballForm.Count(now: 2, before: 3).change == .less)
        #expect(FootballForm.Count(now: 1, before: 0).change == .more)
        #expect(FootballForm.Count(now: 6, before: 4).change == .more)
    }

    private func series(_ status: ComponentStatus, daysOld: Int = 0) -> RecoverySeries {
        let day = calendar.date(byAdding: .day, value: -daysOld, to: calendar.startOfDay(for: now))!
        return RecoverySeries(id: "sleep", title: "", unit: "", valueLabel: "",
                              points: [RecoveryPoint(day: day, value: 7, usual: nil, status: status)], references: [], caption: "")
    }

    @Test func theBodySentenceFollowsTheLatestFreshValues() {
        func state(_ series: [RecoverySeries]) -> BodySignsState { .of(series, now: now, calendar: calendar) }
        #expect(state([series(.normal), series(.expected)]) == .usual)
        #expect(state([series(.normal), series(.deviation)]) == .off)
        #expect(state([series(.insufficientData)]) == .learning)
        #expect(state([series(.deviation, daysOld: 10)]) == .noData)
        #expect(state([]) == .noData)
    }
}
