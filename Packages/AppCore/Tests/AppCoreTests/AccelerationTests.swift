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

    @Test func theSpeedGainedCountsNotTheRate() {
        // 1 m/s² from 2 to 7 m/s gains 3 m/s within 3 s: one acceleration, though under 2 m/s².
        let steady = perSecond(30) { t in min(7, max(2, 2 + (t - 10))) }
        #expect(changes(Fixture.run(speeds: steady)).accelerations.count == 1)

        // 0.6 m/s² gains only 1.8 m/s within 3 s.
        let slow = perSecond(40) { t in min(7, max(2, 2 + 0.6 * (t - 10))) }
        #expect(changes(Fixture.run(speeds: slow)).accelerations.isEmpty)
    }

    @Test func aSpeedUpThatStaysSlowIsNotAnEffort() {
        // 0.5 → 4 m/s gains 3.5 m/s but never reaches 60 % of a 7.5 m/s top speed (4.5 m/s).
        let speeds = perSecond(30) { t in t < 10 ? 0.5 : t < 12 ? 0.5 + 1.75 * (t - 10) : 4 }
        #expect(changes(Fixture.run(speeds: speeds)).accelerations.isEmpty)
        // A slower player's own top speed moves the bar: 25 km/h → 60 % is 4.2 m/s.
        let faster = perSecond(30) { t in t < 10 ? 0.5 : t < 12 ? 0.5 + 2 * (t - 10) : 4.5 }
        let rule = SpeedChangeRule(topSpeedKmh: 25)
        #expect(AccelerationAnalyzer.changes(MovementAnalyzer.segments(Fixture.run(speeds: faster)), rule: rule).accelerations.count == 1)
    }

    @Test func imprecisePositionsAreLeftOut() {
        let speeds = perSecond(30) { t in t < 10 ? 2 : t < 12 ? 2 + 2.5 * (t - 10) : 7 }
        #expect(changes(Fixture.run(speeds: speeds, accuracy: 15)).accelerations.isEmpty)
        #expect(changes(Fixture.run(speeds: speeds, accuracy: 8)).accelerations.count == 1)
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

    @Test func theUsualCountComesFromTheSameKindOfSession() throws {
        let base = Date(timeIntervalSince1970: 1_795_000_000)
        func summary(_ day: Int, _ kind: SessionKind, _ count: Int?, version: Int? = SessionSummary.currentAnalysisVersion) -> SessionSummary {
            var record = SessionRecord(kind: kind, startDate: base.addingTimeInterval(Double(day) * 86_400))
            record.intervals = [ActiveInterval(period: 0, start: 0, end: 3600)]
            var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                                  context: AnalysisContext(currentYear: 2026)))
            summary.accelerations = count
            summary.analysisVersion = version
            return summary
        }
        let matches = [12, 20, 18, 25, 16].enumerated().map { summary($0.offset * 7, .match, $0.element) }
        let trainings = (0..<6).map { summary($0 * 7 + 2, .training, 40) }
        let latest = summary(40, .match, 30)
        #expect(AccelerationHistory.usual(before: latest, in: matches + trainings + [latest]) == 18)
        #expect(AccelerationHistory.usual(before: latest, in: Array(matches.prefix(4)) + trainings) == nil)
        // Counted the old way: not comparable.
        let old = summary(1, .match, 90, version: nil)
        #expect(AccelerationHistory.usual(before: latest, in: Array(matches.prefix(4)) + [old]) == nil)
    }

    // MARK: Thresholds, one step either side (FITNESS.md §2.8: at least 9 km/h = 2.5 m/s within 3 s, 60 % of the top speed)

    /// One-second segments at exact speeds, so a threshold is hit exactly and not through GPS positions.
    private func segments(_ speeds: [Double]) -> [TrackSegment] {
        speeds.enumerated().map { TrackSegment(start: Double($0.offset), end: Double($0.offset + 1), meters: $0.element) }
    }

    /// Eight slow seconds at `start`, then a rise of `gain` m/s over `seconds` seconds in equal steps, held for six seconds.
    private func rise(from start: Double = 0.5, gain: Double, seconds: Int = 3) -> [Double] {
        Array(repeating: start, count: 8) + (1...seconds).map { $0 == seconds ? start + gain : start + gain * Double($0) / Double(seconds) }
            + Array(repeating: start + gain, count: 6)
    }

    /// A top speed of 9 km/h (2.5 m/s) puts the reach (1.5 m/s) and the start (1.25 m/s) far from a 0.5 → 3 m/s rise: only the gain counts.
    private let gainOnly = SpeedChangeRule(topSpeedKmh: 9)

    @Test func theGainThresholdIsTwoAndAHalfMetresPerSecond() {
        for (gain, expected) in [(2.49, 0), (2.5, 1), (2.51, 1), (1.0, 0)] {
            let found = AccelerationAnalyzer.changes(segments(rise(gain: gain)), rule: gainOnly).accelerations.count
            #expect(found == expected, "gain \(gain) m/s in 3 s")
        }
    }

    @Test func theGainMustComeWithinThreeSeconds() {
        // 2.8 m/s in 4 s: 2.1 m/s after 3 s, so nothing; the same 2.8 m/s in 3 s counts.
        #expect(AccelerationAnalyzer.changes(segments(rise(gain: 2.8, seconds: 4)), rule: gainOnly).accelerations.isEmpty)
        #expect(AccelerationAnalyzer.changes(segments(rise(gain: 2.8, seconds: 3)), rule: gainOnly).accelerations.count == 1)
        // 2.6 m/s in 3 s on the second step of the ramp (a faster start, slower finish) still counts.
        #expect(AccelerationAnalyzer.changes(segments(rise(gain: 2.6, seconds: 2)), rule: gainOnly).accelerations.count == 1)
    }

    /// Top speed 5 m/s (18 km/h): the target is 60 % of it (3.0 m/s), and the effort starts below 50 % of it (2.5 m/s).
    @Test func theTargetIsSixtyPercentOfTheTopSpeed() {
        let rule = SpeedChangeRule(topSpeedKmh: 18)
        for (target, expected) in [(2.99, 0), (3.0, 1), (3.01, 1)] {
            let found = AccelerationAnalyzer.changes(segments(rise(from: 0.2, gain: target - 0.2)), rule: rule).accelerations.count
            #expect(found == expected, "reaches \(target) m/s of a 5 m/s top speed")
        }
    }

    @Test func theEffortMustStartBelowHalfTheTopSpeed() {
        let rule = SpeedChangeRule(topSpeedKmh: 18)
        for (start, expected) in [(2.45, 1), (2.55, 0)] {
            let found = AccelerationAnalyzer.changes(segments(rise(from: start, gain: 2.6)), rule: rule).accelerations.count
            #expect(found == expected, "starts at \(start) m/s of a 5 m/s top speed")
        }
    }

    /// The same rise counts for a player whose own top speed is 18 km/h and not for the 27 km/h default, so the usual count
    /// of one session cannot be compared with another player's.
    @Test func thePersonalTopSpeedMovesTheBarInTheSessionAnalysis() {
        let speeds = perSecond(40) { t in t < 10 ? 0.5 : t < 12 ? 0.5 + 1.5 * (t - 10) : 3.5 }
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_795_000_000))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 40)]
        record.locations = Fixture.run(speeds: speeds)
        let byDefault = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        let personal = SessionAnalysis(record: record, settings: AppSettings(),
                                       context: AnalysisContext(currentYear: 2026, personalTopSpeedKmh: 18))
        #expect(byDefault.report.movement.accelerations.isEmpty)
        #expect(personal.report.movement.accelerations.count == 1)
    }

    /// The start and target of an effort are shares of the MSS, so counts made with another MSS do not compare (#410).
    @Test func theUsualCountSkipsSessionsAnalysedWithAnotherTopSpeed() {
        let base = Date(timeIntervalSince1970: 1_795_000_000)
        func summary(_ day: Int, _ count: Int, mss: Double?) -> SessionSummary {
            var record = SessionRecord(kind: .match, startDate: base.addingTimeInterval(Double(day) * 86_400))
            record.intervals = [ActiveInterval(period: 0, start: 0, end: 3600)]
            var summary = SessionSummary(record: record, analysis: SessionAnalysis(
                record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026, personalTopSpeedKmh: mss)))
            summary.accelerations = count
            return summary
        }
        let standard = (0..<5).map { summary($0 * 7, 22, mss: nil) }
        let own = (5..<10).map { summary($0 * 7, 14, mss: 31) }
        let latest = summary(80, 15, mss: 31.4)

        #expect(AccelerationHistory.usual(before: latest, in: standard + own + [latest]) == 14)
        #expect(AccelerationHistory.usual(before: latest, in: standard + Array(own.prefix(3)) + [latest]) == nil)
        #expect(AccelerationHistory.usual(before: summary(80, 20, mss: nil), in: standard + own) == 22)
    }
}
