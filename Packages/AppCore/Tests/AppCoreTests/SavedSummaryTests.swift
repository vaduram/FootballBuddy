import Foundation
import Testing
@testable import AppCore

struct SavedSummaryTests {
    private func summaries(_ count: Int) -> [SessionSummary] {
        (0..<count).map { index in
            let record = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_000_000 + Double(index) * 604_800),
                                          effort: 7, seed: 18)
            return SessionSummary(record: record, analysis: WatchSettings(maxHeartRate: 190, halfMinutes: 45).analysis(of: record, currentYear: 2026))
        }
    }

    private func result(done: Int = 4, total: Int = 4, effort: Int? = 8) -> GuidedResult {
        GuidedResult(planID: UUID(), workout: .fourByFour, end: Date(), minutes: 38, effort: effort,
                     completedWork: done, totalWork: total)
    }

    @Test func bestsNeedTheHistoryOfAPersonalBest() {
        let few = FootballBests(summaries(Achievements.personalBestHistory - 1))
        #expect(few == FootballBests())
        let enough = summaries(Achievements.personalBestHistory)
        let speed = enough.map(\.robustTopSpeed).max()
        let found = FootballBests(enough).topSpeed
        #expect(found == speed)
    }

    @Test func praiseOnlyAboveTheBadgeMargin() {
        let bests = FootballBests(topSpeed: 7, longestSprintMeters: 40)
        let cases: [(Double, Double, SavedSummary.Praise?)] = [
            (7.3, 40, .topSpeed), (7.2, 45, .longestSprint), (7.2, 44.9, nil), (0, 0, nil),
        ]
        for (speed, sprint, expected) in cases {
            let praise = SavedSummary.praise(topSpeed: speed, longestSprintMeters: sprint, bests: bests)
            #expect(praise == expected)
        }
        let unknown = SavedSummary.praise(topSpeed: 9, longestSprintMeters: 90, bests: nil)
        #expect(unknown == nil)
    }

    @Test func aMatchShowsDistanceThenSprintsAndTopSpeed() {
        let summary = SavedSummary.session(seconds: 5_400, meters: 10_220, sprints: 8, topSpeed: 7.9, heartRate: 153, praise: .topSpeed)
        let expected = SavedSummary(big: .distance(meters: 10_220), pair: [.sprints(8), .topSpeed(7.9)], praise: .topSpeed)
        #expect(summary == expected)
    }

    @Test func aMatchWithoutGPSShowsTheTimeAndPraisesNothing() {
        let summary = SavedSummary.session(seconds: 5_400, meters: 0, sprints: 0, topSpeed: 0, heartRate: 153, praise: .topSpeed)
        let expected = SavedSummary(big: .time(seconds: 5_400), pair: [.heartRate(153)])
        #expect(summary == expected)
    }

    @Test func aRunShowsDistanceTimeAndPace() {
        let run = GuidedRunRecord(id: UUID(), planID: UUID(), workout: .easyRun, start: Date(), seconds: 3_000, effort: 6,
                                  meters: 10_000, averageSpeedKmh: 12)
        let summary = SavedSummary.workout(result(), run: run, own: nil)
        #expect(summary.big == .distance(meters: 10_000))
        let pair: [SavedSummary.Figure] = [.time(seconds: 3_000), .pace(secondsPerKilometer: 300)]
        #expect(summary.pair == pair)
    }

    @Test func aWorkoutWithoutGPSShowsMinutesBlocksAndEffort() {
        let summary = SavedSummary.workout(result(), run: nil, own: nil)
        let expected = SavedSummary(big: .minutes(38), pair: [.blocks(done: 4, total: 4), .effort(8)], praise: .planDone)
        #expect(summary == expected)
        let cut = SavedSummary.workout(result(done: 3, effort: nil), run: nil, own: nil)
        let pair: [SavedSummary.Figure] = [.blocks(done: 3, total: 4)]
        #expect(cut.pair == pair)
        #expect(cut.praise == nil)
    }

    @Test func anOwnRunIsPraisedOnlyForAReachedGoal() {
        let done = result(done: 1, total: 1)
        let cases: [(RunGoal, SavedSummary.Praise?)] = [
            (.distance(meters: 5_000), .goalReached), (.time(seconds: 600), .goalReached), (.open, nil),
            (.pacer(meters: 5_000, seconds: 1_500), nil),
        ]
        for (goal, expected) in cases {
            let praise = SavedSummary.praise(done, own: MyRun.quick(goal))
            #expect(praise == expected)
        }
        let skipped = SavedSummary.praise(result(done: 0, total: 1), own: MyRun.quick(.distance(meters: 5_000)))
        #expect(skipped == nil)
    }

    @Test func figuresAreWrittenInTheLanguage() {
        let words = SavedSummaryStrings.strings(.cs)
        let distance = words.text(.distance(meters: 10_220), language: .cs)
        #expect(distance.value == "10,22")
        let sprints = words.text(.sprints(2), language: .cs)
        #expect(sprints.caption == "sprinty")
        let speed = words.text(.topSpeed(7.9), language: .cs)
        #expect(speed.value == "28,4")
    }

    @Test func thePhoneSendsTheBestsToTheWatch() throws {
        var settings = WatchSettings(maxHeartRate: 190, halfMinutes: 45)
        settings.footballBests = FootballBests(topSpeed: 7, longestSprintMeters: 40)
        let received = WatchSettings(context: try settings.context())
        #expect(received == settings)
    }
}
