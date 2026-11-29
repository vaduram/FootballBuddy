import AppCore
import Foundation
import Testing

/// A sprint needs two consecutive fast segments from accurate fixes and a humanly possible change of speed.
struct SprintGateTests {
    func sprints(_ speeds: [Double], accuracy: Double? = 5) -> [SprintEvent] {
        MovementAnalyzer.summarize(MovementAnalyzer.segments(Fixture.run(speeds: speeds, accuracy: accuracy))).sprints
    }

    @Test func oneFastFixIsNotASprint() {
        #expect(sprints([3, 3, 7.5, 3, 3]).isEmpty)
    }

    @Test func twoFastSegmentsAreASprint() throws {
        let found = sprints([3, 4, 7.2, 7.4, 4, 3])
        let sprint = try #require(found.first)
        #expect(found.count == 1)
        #expect(sprint.start == 2 && sprint.end == 4)
        #expect(isClose(sprint.topSpeed, 7.2))
    }

    @Test func aJumpFromStandingIsNotASprint() {
        // 0.5 → 8.5 m/s within a second is a position jump, not a player.
        #expect(sprints([0.5, 0.5, 8.5, 8.5, 0.5, 0.5]).isEmpty)
    }

    @Test func aFixThatJumpsAheadDoesNotStretchARealSprint() throws {
        // A real sprint at 7–7.5 m/s, then one fix jumps 4 m ahead and the next falls back.
        let sprint = try #require(sprints([3, 5, 7, 7.5, 11.5, 3.5, 3]).first)
        #expect(sprint.end == 4)
        #expect(isClose(sprint.topSpeed, 7))
    }

    @Test func inaccurateFixesMakeNoSprint() {
        let run: [Double] = [3, 5, 7.2, 7.5, 7.4, 5, 3]
        #expect(sprints(run, accuracy: 15).isEmpty)
        #expect(sprints(run, accuracy: 5).count == 1)
        #expect(sprints(run, accuracy: nil).count == 1)
    }

    @Test func oneLongSegmentIsStillOneFix() {
        let fixes = [
            LocationSample(time: 0, coordinate: Fixture.north(0), horizontalAccuracy: 5),
            LocationSample(time: 1, coordinate: Fixture.north(4), horizontalAccuracy: 5),
            LocationSample(time: 3, coordinate: Fixture.north(19), horizontalAccuracy: 5),
            LocationSample(time: 4, coordinate: Fixture.north(23), horizontalAccuracy: 5),
        ]
        #expect(MovementAnalyzer.summarize(MovementAnalyzer.segments(fixes)).sprints.isEmpty)
    }

    @Test func settingsNeverAllowOneFixSprints() throws {
        #expect(SprintRule().minDuration == 2)
        #expect(AppSettings().sprintMinDuration == 2)
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"sprintMinDuration": 1}"#.utf8))
        #expect(old.sprintMinDuration == 2)
        let longer = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"sprintMinDuration": 3}"#.utf8))
        #expect(longer.sprintMinDuration == 3)
    }
}
