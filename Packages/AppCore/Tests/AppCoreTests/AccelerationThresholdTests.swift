@testable import AppCore
import Foundation
import Testing

/// The speed-change rule (FITNESS.md 2.8; our choice, not a study): a gain of at least 2.5 m/s within 3 s, starting under 50 %
/// of the player's top speed, reaching 60 % of it and still there a second later, from fixes no worse than 10 m. Each edge is
/// probed one step below, on and one step above, on exact one-second speed profiles (the top speed is 7.5 m/s: 3.75 and 4.5).
struct AccelerationThresholdTests {
    /// Contiguous one-second segments with these speeds in m/s.
    func segments(_ speeds: [Double], accuracy: Double? = nil) -> [TrackSegment] {
        speeds.enumerated().map { TrackSegment(start: Double($0.offset), end: Double($0.offset + 1), meters: $0.element, accuracy: accuracy) }
    }

    /// Ten seconds at `from`, the ramp, then ten seconds at the last value of the ramp.
    func accelerations(from: Double, ramp: [Double], accuracy: Double? = nil, rule: SpeedChangeRule = SpeedChangeRule()) -> Int {
        let speeds = [Double](repeating: from, count: 10) + ramp + [Double](repeating: ramp.last ?? from, count: 10)
        return AccelerationAnalyzer.changes(segments(speeds, accuracy: accuracy), rule: rule).accelerations.count
    }

    @Test func theGainIsAtLeastTwoAndAHalfMetresPerSecond() {
        #expect(accelerations(from: 2.01, ramp: [4.5]) == 0, "2.49 m/s")
        #expect(accelerations(from: 2.0, ramp: [4.5]) == 1, "2.50 m/s")
        #expect(accelerations(from: 1.99, ramp: [4.5]) == 1, "2.51 m/s")
    }

    @Test func theEffortStartsUnderHalfOfTheTopSpeed() {
        #expect(accelerations(from: 3.74, ramp: [6.3]) == 1)
        #expect(accelerations(from: 3.75, ramp: [6.3]) == 0, "50 % is not under 50 %")
        #expect(accelerations(from: 3.76, ramp: [6.3]) == 0)
    }

    @Test func theEffortReachesSixtyPercentOfTheTopSpeed() {
        #expect(accelerations(from: 1.0, ramp: [4.49]) == 0)
        #expect(accelerations(from: 1.0, ramp: [4.5]) == 1, "60 % is reached")
        #expect(accelerations(from: 1.0, ramp: [4.51]) == 1)
        #expect(accelerations(from: 1.0, ramp: [4.2], rule: SpeedChangeRule(topSpeedKmh: 25)) == 1, "60 % of 25 km/h is 4.17 m/s")
        #expect(accelerations(from: 1.0, ramp: [4.1], rule: SpeedChangeRule(topSpeedKmh: 25)) == 0)
    }

    /// 1.0, 2.0, 3.0, 4.5: the gain is complete in the third second after the last slow one.
    @Test func theGainMustComeWithinThreeSeconds() {
        #expect(accelerations(from: 1.0, ramp: [2.0, 3.0, 4.5]) == 1, "3 s: inside the window")
        #expect(accelerations(from: 1.0, ramp: [2.1, 3.0, 3.7, 4.5]) == 0, "4 s: outside, the 3-s gain is only 2.4")
        #expect(accelerations(from: 1.0, ramp: [1.8, 2.6, 3.4, 4.2, 5.0, 5.8]) == 0, "0.8 m/s per second is 2.4 in 3 s")
        #expect(accelerations(from: 1.0, ramp: [1.9, 2.8, 3.7, 4.6, 5.5, 6.4]) == 1, "0.9 m/s per second is 2.7 in 3 s")
    }

    @Test func fixesNoWorseThanTenMetresCount() {
        #expect(accelerations(from: 1.0, ramp: [2.0, 3.0, 4.5], accuracy: 10) == 1)
        #expect(accelerations(from: 1.0, ramp: [2.0, 3.0, 4.5], accuracy: 10.1) == 0)
    }
}
