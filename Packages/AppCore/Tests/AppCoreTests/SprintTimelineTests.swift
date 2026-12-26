import Testing
@testable import AppCore

struct SprintTimelineTests {
    func sprint(_ start: Double, speed: Double = 7) -> SprintDetail {
        SprintDetail(minute: Int(start / 60) + 1, period: nil, meters: 15, topSpeed: speed, start: start)
    }

    /// Two halves of 100 s with a 50 s break.
    let halves = [ActiveInterval(period: 0, start: 0, end: 100), ActiveInterval(period: 1, start: 150, end: 250)]

    @Test func theBreakTakesOnlyTheGap() {
        let timeline = SprintTimeline(sprints: [sprint(0), sprint(100), sprint(150), sprint(250)], intervals: halves,
                                      activeSeconds: 200)
        let positions = timeline.marks.map { ($0.position * 1000).rounded() / 1000 }
        #expect(positions == [0, 0.475, 0.525, 1])
        #expect(timeline.periods.map(\.index) == [0, 1])
    }

    @Test func aPauseInsideAPeriodIsLeftOut() {
        let paused = [ActiveInterval(period: 0, start: 0, end: 50), ActiveInterval(period: 0, start: 80, end: 130)]
        let timeline = SprintTimeline(sprints: [sprint(90)], intervals: paused, activeSeconds: 100)
        let position = timeline.marks.first?.position ?? 0
        #expect(abs(position - 0.6) < 0.001)
    }

    @Test func theFastestIsTheTallest() {
        let timeline = SprintTimeline(sprints: [sprint(10, speed: 7), sprint(20, speed: 8)], intervals: halves, activeSeconds: 200)
        #expect(timeline.fastest == 1)
        let heights = timeline.marks.map(\.height)
        #expect(heights[1] == 1)
        #expect(heights[0] > 0 && heights[0] < 1)
    }

    @Test func aTapPicksTheNearest() {
        let timeline = SprintTimeline(sprints: [sprint(10), sprint(200)], intervals: halves, activeSeconds: 200)
        let early = timeline.nearest(to: 0.2), late = timeline.nearest(to: 0.9)
        #expect(early == 0)
        #expect(late == 1)
    }

    @Test func withoutIntervalsTheSessionIsOnePeriod() {
        let timeline = SprintTimeline(sprints: [sprint(30)], intervals: [], activeSeconds: 60)
        #expect(timeline.periods.count == 1)
        let position = timeline.marks.first?.position ?? 0
        #expect(abs(position - 0.5) < 0.001)
        #expect(SprintTimeline(sprints: [], intervals: [], activeSeconds: 0).marks.isEmpty)
    }
}
