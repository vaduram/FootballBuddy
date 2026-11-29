import AppCore
import Testing

struct MovementAnalyzerTests {
    @Test func oneSegmentPerConsecutiveFix() {
        let segments = MovementAnalyzer.segments(Fixture.run(speeds: [5, 5, 5]))

        #expect(segments.count == 3)
        #expect(isClose(segments.reduce(0) { $0 + $1.meters }, 15))
    }

    @Test func dropsInaccurateFixes() {
        let samples = [
            LocationSample(time: 0, coordinate: Fixture.north(0), horizontalAccuracy: 5),
            LocationSample(time: 1, coordinate: Fixture.north(40), horizontalAccuracy: 50),
            LocationSample(time: 2, coordinate: Fixture.north(8), horizontalAccuracy: 5),
        ]

        let segments = MovementAnalyzer.segments(samples)

        #expect(segments.count == 1)
        #expect(segments[0].start == 0 && segments[0].end == 2)
        #expect(isClose(segments[0].meters, 8))
    }

    @Test func negativeAccuracyMeansInvalidFix() {
        let samples = [
            LocationSample(time: 0, coordinate: Fixture.north(0), horizontalAccuracy: 5),
            LocationSample(time: 1, coordinate: Fixture.north(40), horizontalAccuracy: -1),
            LocationSample(time: 2, coordinate: Fixture.north(8), horizontalAccuracy: 5),
        ]

        #expect(MovementAnalyzer.segments(samples).count == 1)
    }

    @Test func skipsImplausibleJump() {
        let samples = [
            LocationSample(time: 0, coordinate: Fixture.north(0)),
            LocationSample(time: 1, coordinate: Fixture.north(100)),
            LocationSample(time: 2, coordinate: Fixture.north(10)),
        ]

        let segments = MovementAnalyzer.segments(samples)

        #expect(segments == [TrackSegment(start: 0, end: 2, meters: segments.first?.meters ?? 0)])
        #expect(isClose(segments[0].meters, 10))
    }

    @Test func longGapSplitsTrack() {
        let samples = [
            LocationSample(time: 0, coordinate: Fixture.north(0)),
            LocationSample(time: 1, coordinate: Fixture.north(3)),
            LocationSample(time: 20, coordinate: Fixture.north(30)),
            LocationSample(time: 21, coordinate: Fixture.north(33)),
        ]

        let segments = MovementAnalyzer.segments(samples)

        #expect(segments.map(\.start) == [0, 20])
        #expect(segments.map(\.end) == [1, 21])
    }

    @Test func unsortedInputIsSortedByTime() {
        let samples = Fixture.run(speeds: [2, 2, 2]).reversed()

        #expect(MovementAnalyzer.segments(Array(samples)).map(\.start) == [0, 1, 2])
    }

    @Test func zoneTotalsSplitTimeAndDistance() {
        // 1 m/s = 3.6 km/h (walk), 3 m/s = 10.8 km/h (jog), 7.5 m/s = 27 km/h (sprint)
        let summary = MovementAnalyzer.summarize(MovementAnalyzer.segments(Fixture.run(speeds: [1, 3, 7.5])))

        let byId = Dictionary(uniqueKeysWithValues: summary.zones.map { ($0.band.id, $0) })
        #expect(isClose(byId["walk"]!.seconds, 1) && isClose(byId["walk"]!.meters, 1))
        #expect(isClose(byId["jog"]!.seconds, 1) && isClose(byId["jog"]!.meters, 3))
        #expect(isClose(byId["sprint"]!.seconds, 1) && isClose(byId["sprint"]!.meters, 7.5))
        #expect(byId["run"]!.seconds == 0 && byId["hsr"]!.seconds == 0)
        #expect(isClose(summary.meters, 11.5))
        #expect(summary.trackedSeconds == 3)
        #expect(isClose(summary.topSpeed, 7.5))
    }

    @Test func consecutiveFastSegmentsFormOneSprint() {
        let summary = MovementAnalyzer.summarize(MovementAnalyzer.segments(Fixture.run(speeds: [3, 7.5, 8, 7.5, 3])))

        #expect(summary.sprints.count == 1)
        let sprint = summary.sprints[0]
        #expect(sprint.start == 1 && sprint.end == 4)
        #expect(isClose(sprint.meters, 23))
        // Held over two segments, like the session top speed: the single 8 m/s second does not count.
        #expect(isClose(sprint.topSpeed, 7.5))
    }

    @Test func sprintShorterThanMinimumIsIgnored() {
        let segments = MovementAnalyzer.segments(Fixture.run(speeds: [3, 7.5, 3, 7.5, 7.5, 3]))

        let summary = MovementAnalyzer.summarize(segments, sprint: SprintRule(thresholdKmh: 25.2, minDuration: 2))

        #expect(summary.sprints.map(\.start) == [3])
    }

    @Test func sustainedTopSpeedNeedsTwoSegments() {
        // A single 11 m/s segment (GPS jump that passed the filter) between normal running
        let summary = MovementAnalyzer.summarize(MovementAnalyzer.segments(Fixture.run(speeds: [4, 7, 11, 6, 7.5, 7.4, 3])))

        #expect(isClose(summary.topSpeed, 11))
        #expect(isClose(summary.sustainedTopSpeed, 7.4))
    }

    /// FITNESS.md 2.9: the 2-s top speed skips speeds that jump faster than 6 m/s² (the sprint rule's gate),
    /// so a fix that jumps out and back (two fast segments) does not set it.
    @Test func sustainedTopSpeedIgnoresAJumpOutAndBack() {
        let jump = MovementAnalyzer.summarize(MovementAnalyzer.segments(Fixture.run(speeds: [0.5, 0.5, 8.5, 8.5, 0.5, 0.5])))
        let run = MovementAnalyzer.summarize(MovementAnalyzer.segments(Fixture.run(speeds: [3, 7.5, 7.5, 3], accuracy: 15)))

        #expect(isClose(jump.sustainedTopSpeed, 0.5))
        #expect(isClose(run.sustainedTopSpeed, 7.5))
    }

    @Test func emptyTrackGivesZeroSummary() {
        let summary = MovementAnalyzer.summarize([])

        #expect(summary.meters == 0 && summary.topSpeed == 0 && summary.sprints.isEmpty)
        #expect(summary.zones.count == ZoneScale.footballSpeedKmh.bands.count)
    }
}
