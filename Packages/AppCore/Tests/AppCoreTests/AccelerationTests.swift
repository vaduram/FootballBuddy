@testable import AppCore
import Foundation
import Testing

struct AccelerationTests {
    /// Average speed over each second of a continuous speed profile, as 1 Hz GPS sees it.
    private func perSecond(_ seconds: Int, _ speed: (Double) -> Double) -> [Double] {
        (0..<seconds).map { s in
            (0..<100).map { speed(Double(s) + (Double($0) + 0.5) / 100) }.reduce(0, +) / 100
        }
    }

    private func changes(_ samples: [LocationSample]) -> (accelerations: [SpeedChange], decelerations: [SpeedChange]) {
        AccelerationAnalyzer.changes(MovementAnalyzer.segments(samples))
    }

    @Test func sprintStartAndStopCountOnce() throws {
        // Jog at 2 m/s, 2.5 m/s² to 7 m/s, hold, brake at 3 m/s² to 1 m/s, walk.
        let speeds = perSecond(30) { t in
            switch t {
            case ..<10: 2
            case ..<12: 2 + 2.5 * (t - 10)
            case ..<18: 7
            case ..<20: 7 - 3 * (t - 18)
            default: 1
            }
        }

        let result = changes(Fixture.run(speeds: speeds))

        #expect(result.accelerations.count == 1)
        #expect(result.decelerations.count == 1)
        let acceleration = try #require(result.accelerations.first)
        let deceleration = try #require(result.decelerations.first)
        #expect(acceleration.fromSpeed < 3 && acceleration.toSpeed > 6.5)
        #expect(acceleration.start > 9 && acceleration.end < 13)
        #expect(deceleration.peak < -2)
        #expect(deceleration.fromSpeed > 6.5 && deceleration.toSpeed < 2)
    }

    @Test func gradualSpeedUpIsNotAnEffort() {
        let speeds = perSecond(30) { t in min(7, max(2, 2 + (t - 10))) }

        let result = changes(Fixture.run(speeds: speeds))

        #expect(result.accelerations.isEmpty)
        #expect(result.decelerations.isEmpty)
    }

    @Test func gpsJitterAtSteadyPaceCountsNothing() {
        // Ten minutes at 3 m/s; every fix off by up to a meter in any direction.
        var state: UInt64 = 42
        func noise() -> Double {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Double(state >> 11) / Double(1 << 53) * 2 - 1
        }
        let metersPerDegreeLongitude = Fixture.metersPerDegreeLatitude * cos(Fixture.origin.latitude * .pi / 180)
        let samples = (0...600).map { second -> LocationSample in
            let north = 3.0 * Double(second) + noise()
            let east = noise()
            return LocationSample(
                time: Double(second),
                coordinate: GeoCoordinate(
                    latitude: Fixture.origin.latitude + north / Fixture.metersPerDegreeLatitude,
                    longitude: Fixture.origin.longitude + east / metersPerDegreeLongitude
                ),
                horizontalAccuracy: 5
            )
        }

        let result = changes(samples)

        #expect(result.accelerations.isEmpty)
        #expect(result.decelerations.isEmpty)
    }

    @Test func oneFixThatJumpsAwayCountsNothing() {
        var samples = Fixture.run(speeds: Array(repeating: 3, count: 30))
        samples[15].coordinate = Fixture.north(3 * 15 + 8)

        let result = changes(samples)

        #expect(result.accelerations.isEmpty)
        #expect(result.decelerations.isEmpty)
    }

    @Test func gpsGapBreaksTheTrack() {
        // Standing, then no fixes for 15 s, then running: the change happened unseen.
        var samples = Fixture.run(speeds: Array(repeating: 0.5, count: 10))
        let later = Fixture.run(speeds: Array(repeating: 7, count: 10)).map { sample -> LocationSample in
            var moved = sample
            moved.time += 25
            moved.coordinate = Fixture.north(5 + sample.time * 7)
            return moved
        }
        samples += later

        let result = changes(samples)

        #expect(result.accelerations.isEmpty)
    }

    @Test func summaryCarriesTheCountsAndOldIndexesStillLoad() throws {
        let match = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_870_800), effort: 7, seed: 18)
        let analysis = SessionAnalysis(record: match, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        let summary = SessionSummary(record: match, analysis: analysis)

        let accelerations = try #require(summary.accelerations)
        let decelerations = try #require(summary.decelerations)
        #expect(accelerations == analysis.report.movement.accelerations.count)
        #expect(decelerations == analysis.report.movement.decelerations.count)
        let halves = analysis.periods.map(\.movement.accelerations.count).reduce(0, +)
        #expect(abs(halves - accelerations) <= 2)

        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(summary)) as! [String: Any]
        json["accelerations"] = nil
        json["decelerations"] = nil
        let old = try JSONDecoder().decode(SessionSummary.self, from: JSONSerialization.data(withJSONObject: json))
        let missing = old.accelerations == nil && old.decelerations == nil
        #expect(missing)
        #expect(old.sprints == summary.sprints)
    }
}
