@testable import AppCore
import Foundation
import Testing

struct PlayerWidgetTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let now = Date(timeIntervalSince1970: 1_796_022_000)

    private func session(_ daysAgo: Int, _ kind: SessionKind = .training, meters: Double) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: now.addingTimeInterval(-Double(daysAgo) * 86_400))
        var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                              context: AnalysisContext(currentYear: 2026)))
        summary.meters = meters
        summary.gpsShare = 1
        summary.sustainedTopSpeed = 7
        return summary
    }

    @Test func theLastSessionComparesWithTheMedianOfItsKind() {
        let list = [session(1, meters: 6600), session(3, .match, meters: 10_000), session(5, meters: 5000),
                    session(8, meters: 6000), session(12, meters: 7000)]
        let last = PlayerWidgetData.last(list.reversed())
        let id: UUID? = list[0].id, share: Int? = 110
        #expect(last?.id == id)
        #expect(last?.distanceOfUsual == share)
    }

    @Test func tooFewSessionsAndHalfRecordedOnesAreNotCompared() {
        let few = PlayerWidgetData.last([session(1, meters: 6600), session(5, meters: 5000), session(8, meters: 6000)])
        let fewIsNil = few?.distanceOfUsual == nil
        #expect(fewIsNil)
        var partial = session(1, meters: 2000)
        partial.gpsShare = SeasonCalculator.minimumGPSShare - 0.1
        let half = PlayerWidgetData.last([partial, session(5, meters: 5000), session(8, meters: 6000), session(9, meters: 6000)])
        let halfIsNil = half?.distanceOfUsual == nil
        #expect(halfIsNil)
    }

    @Test func aSessionWithoutGPSHasNoDistance() {
        let last = PlayerWidgetData.last([session(1, meters: 0)])
        let bare = last != nil && last?.meters == nil && last?.topSpeed == nil && last?.sprints == nil
        #expect(bare)
        let none = PlayerWidgetData.last([]) == nil
        #expect(none)
    }

    /// Two days without the app: the widget starts at the new today.
    @Test func thePlanMovesOnWithoutTheApp() throws {
        let data = PlayerWidgetData.sample(now: now, calendar: calendar, language: .en)
        let later = now.addingTimeInterval(2 * 86_400)
        #expect(data.upcoming(now: now, calendar: calendar).count == 7)
        #expect(data.upcoming(now: later, calendar: calendar).count == 5)
        let mark: PlayerWidgetData.Mark? = .team, match: PlayerWidgetData.Mark? = .match
        #expect(data.nextBusyDay(now: later, calendar: calendar)?.items.first?.mark == mark)
        #expect(data.nextBusyDay(now: now.addingTimeInterval(3 * 86_400), calendar: calendar)?.items.first?.mark == match)
        let decoded = try #require(PlayerWidgetData.decode(try data.encoded()))
        #expect(decoded == data)
    }

    @Test func theMatchComesFirstOnItsDay() {
        let planned = PlannedDay(day: now, isMatchDay: true, matchLabel: "vs FK Dubina", matchDayCode: "MD", teamSessions: [],
                                 suggestions: [], logged: [], note: nil)
        let day = PlayerWidgetData.day(planned, language: .en)
        #expect(day.items == [PlayerWidgetData.Item(mark: .match, title: "vs FK Dubina")])
    }

    @Test func theSecondMatchShowsOnlyWhileTheFirstIsAhead() {
        var s = ReadinessSnapshot.sample(now: now)
        s.nextMatch = .init(date: now, hasKickoffTime: true, opponent: "A", isHome: true)
        s.followingMatch = .init(date: now.addingTimeInterval(7 * 86_400), hasKickoffTime: true, opponent: "B", isHome: false)
        let before = s.matchAfterUpcoming(now: now, calendar: calendar)?.opponent, second: String? = "B"
        #expect(before == second)
        let after = s.matchAfterUpcoming(now: now.addingTimeInterval(3 * 3600), calendar: calendar) == nil
        #expect(after)
    }
}
