@testable import AppCore
import Foundation
import Testing

/// Sweeps the GPS session analysis over synthetic recordings with a known truth (`SessionSim`):
/// invariants that hold for any track, accuracy against the truth, and robustness to GPS errors.
struct SessionScenarioTests {
    typealias Sim = SessionSim

    func movement(_ samples: [LocationSample], sprint: SprintRule = SprintRule(),
                  speedChange: SpeedChangeRule = SpeedChangeRule()) -> MovementSummary {
        MovementAnalyzer.summarize(MovementAnalyzer.segments(samples), sprint: sprint, speedChange: speedChange)
    }

    /// What must hold for any track, whatever the noise; one line per broken rule.
    func violations(_ s: MovementSummary, samples: [LocationSample], sprint rule: SprintRule = SprintRule(),
                    speedChange: SpeedChangeRule = SpeedChangeRule()) -> [String] {
        var broken: [String] = []
        func check(_ ok: Bool, _ rule: String) { if !ok { broken.append(rule) } }
        let eps = 1e-6
        check([s.meters, s.trackedSeconds, s.topSpeed, s.sustainedTopSpeed].allSatisfy { $0.isFinite && $0 >= 0 },
              "totals are finite and not negative")
        let times = samples.map(\.time)
        check(s.trackedSeconds <= (times.max() ?? 0) - (times.min() ?? 0) + eps, "tracked time fits the recording")
        check(abs(s.zones.reduce(0) { $0 + $1.meters } - s.meters) < eps, "zone metres add up to the distance")
        check(abs(s.zones.reduce(0) { $0 + $1.seconds } - s.trackedSeconds) < eps, "zone seconds add up to the tracked time")
        check(s.topSpeed <= TrackFilter().maxPlausibleSpeed + eps, "top speed passes the track filter")
        check(s.sustainedTopSpeed <= s.topSpeed + eps, "2-s top speed is at most the 1-s one")
        check(zip(s.sprints, s.sprints.dropFirst()).allSatisfy { $0.end <= $1.start }, "sprints in order, not overlapping")
        for sprint in s.sprints {
            check(sprint.duration >= rule.minDuration - eps, "a sprint lasts the minimum")
            check(sprint.meters / sprint.duration >= rule.thresholdKmh / 3.6 - eps, "a sprint's mean speed reaches the threshold")
            check(sprint.topSpeed >= rule.thresholdKmh / 3.6 - eps, "a sprint's peak reaches the threshold")
            check(sprint.topSpeed <= s.sustainedTopSpeed + eps, "a sprint's peak is at most the session's 2-s top speed")
        }
        let first = ZoneScale.footballSpeedKmh.bandIndex(for: rule.thresholdKmh) ?? 0
        let fastMeters = s.zones[first...].reduce(0) { $0 + $1.meters }
        check(s.sprints.reduce(0) { $0 + $1.meters } <= fastMeters + eps, "sprint metres fit inside the fast zones")
        check(zip(s.accelerations, s.accelerations.dropFirst()).allSatisfy { $0.end < $1.start }, "accelerations in order, apart")
        // A rise whose last steps are under 0.1 m/s reports an empty span with peak 0; only the count is shown.
        check(s.accelerations.allSatisfy { $0.start <= $0.end && $0.peak >= 0 }, "accelerations speed up")
        check(s.decelerations.allSatisfy { $0.start <= $0.end && $0.peak <= 0 }, "decelerations slow down")
        return broken
    }

    // MARK: Any track

    /// 120 random tracks: walking to sprinting, 0.5–5 s between fixes, no noise to heavy noise,
    /// jumped and missing fixes, every accuracy the watch reports.
    @Test func invariantsHoldOnRandomTracks() {
        var failures: [String] = []
        var checkedTracks = 0
        for seed in UInt64(1)...120 {
            checkedTracks += 1
            var random = Sim.Random(seed: seed)
            var mover = Sim.Mover(seed: seed, bounds: (50, 32))
            let seconds = random.uniform(30...240)
            while mover.path.duration < seconds { Sim.play(Sim.footballBout(&random, sprintShare: 0.15), on: &mover) }
            let watch = Sim.Watch(interval: [0.5, 1, 1, 1, 2, 5][random.int(0...5)],
                                  noise: [0, 0, 1, 2, 4][random.int(0...4)],
                                  correlation: [0, 0.9, 0.95, 0.99][random.int(0...3)],
                                  jumps: [0, 0, 0.02, 0.1][random.int(0...3)],
                                  dropouts: [0, 0, 0.1, 0.3][random.int(0...3)],
                                  accuracy: [nil, 5, 8, 12, 25][random.int(0...4)])
            let samples = watch.record(mover.path, seed: seed &+ 1000)
            let rule = SprintRule(thresholdKmh: random.uniform(18...28), minDuration: random.uniform(2...4))
            let speedChange = SpeedChangeRule(topSpeedKmh: random.chance(0.5) ? nil : random.uniform(20...34))
            let s = movement(samples, sprint: rule, speedChange: speedChange)
            failures += violations(s, samples: samples, sprint: rule, speedChange: speedChange).map { "seed \(seed): \($0)" }

            if let accuracy = watch.accuracy, accuracy > SprintRule.maxHorizontalAccuracy {
                if !s.sprints.isEmpty || !s.accelerations.isEmpty { failures.append("seed \(seed): sprint or acceleration from imprecise fixes") }
            }
            if let accuracy = watch.accuracy, accuracy > TrackFilter().maxHorizontalAccuracy, s.meters != 0 {
                failures.append("seed \(seed): distance from fixes the filter drops")
            }
            if watch.noise == 0, watch.jumps == 0 {
                // Straight lines between fixes are never longer than the path, nor faster than the player.
                if s.meters > mover.path.distance + 0.01 { failures.append("seed \(seed): noise-free distance above the truth") }
                if s.topSpeed > mover.path.maxSpeed + 0.01 { failures.append("seed \(seed): noise-free top speed above the truth") }
            }
        }
        #expect(failures.isEmpty, "\(failures.prefix(10))")
        #expect(checkedTracks > 96, "the loops reached their check only \(checkedTracks) times")
    }

    /// Zero, one and two fixes, duplicates and fixes out of order.
    @Test func degenerateTracksGiveEmptyButValidSummaries() {
        let fix = LocationSample(time: 5, coordinate: Sim.coordinate(0, 0), horizontalAccuracy: 5)
        let cases: [[LocationSample]] = [
            [],
            [fix],
            [fix, fix],
            [fix, LocationSample(time: 5, coordinate: Sim.coordinate(30, 0), horizontalAccuracy: 5)],
            [LocationSample(time: 6, coordinate: Sim.coordinate(3, 0), horizontalAccuracy: 5), fix],
        ]
        for samples in cases {
            let s = movement(samples)
            #expect(violations(s, samples: samples).isEmpty)
            #expect(s.sprints.isEmpty && s.accelerations.isEmpty && s.sustainedTopSpeed == 0)
        }
        let reversed = movement(cases[4])
        #expect(isClose(reversed.meters, 3, tolerance: 0.01))
    }

    /// Fixes off the globe (a broken file, the invalid coordinate CoreLocation reports with a negative
    /// accuracy) cost at most the 10 s until the track restarts, and never add distance or speed.
    @Test func fixesOffTheGlobeDoNotPoisonTheTrack() {
        for seed in UInt64(1)...30 {
            var random = Sim.Random(seed: seed)
            var mover = Sim.Mover(seed: seed, bounds: (50, 32))
            while mover.path.duration < 180 { Sim.play(Sim.footballBout(&random), on: &mover) }
            var samples = Sim.Watch().record(mover.path, seed: seed)
            let clean = movement(samples)
            let bad = [GeoCoordinate(latitude: -180, longitude: -180), GeoCoordinate(latitude: 120, longitude: 15),
                       GeoCoordinate(latitude: 50, longitude: 400)]
            var spoiled = 0
            for _ in 0..<random.int(1...4) {
                let i = random.int(0...(samples.count - 1))
                samples[i].coordinate = bad[random.int(0...2)]
                samples[i].horizontalAccuracy = random.chance(0.5) ? -1 : nil
                spoiled += 1
            }
            let s = movement(samples)
            #expect(violations(s, samples: samples).isEmpty, "seed \(seed)")
            #expect(s.meters <= clean.meters + 0.01, "seed \(seed)")
            #expect(s.meters >= clean.meters - Double(spoiled) * 10 * mover.path.maxSpeed, "seed \(seed)")
            #expect(s.sustainedTopSpeed <= clean.sustainedTopSpeed + 0.01, "seed \(seed)")
        }
    }

    /// From a few seconds to a three-hour session, the same rules hold and the distance follows the truth.
    @Test func veryShortAndVeryLongSessions() {
        for seconds in [2.0, 5, 12, 10_800] {
            var random = Sim.Random(seed: UInt64(seconds))
            var mover = Sim.Mover(seed: 9, bounds: (50, 32))
            while mover.path.duration < seconds { Sim.play(Sim.footballBout(&random), on: &mover) }
            let samples = Sim.Watch(noise: 0.5).record(mover.path, seed: 4, to: seconds)
            let s = movement(samples)
            #expect(violations(s, samples: samples).isEmpty, "\(seconds) s")
            let truth = mover.path.distance(from: 0, to: seconds)
            #expect(abs(s.meters - truth) <= max(3, 0.05 * truth), "\(seconds) s: \(s.meters) of \(truth)")
        }
    }

    // MARK: Against the truth

    /// Steady jogging and running with the slow-drifting error of filtered watch GPS: the distance stays
    /// within 5 % and nothing fast appears.
    @Test func watchNoiseKeepsDistanceAndInventsNoSprints() {
        for seed in UInt64(1)...24 {
            var random = Sim.Random(seed: seed)
            var mover = Sim.Mover(seed: seed)
            let speed = random.uniform(2.2...5.4)
            mover.move(seconds: 300, speed: speed, turn: random.uniform(-0.15...0.15))
            let sigma = [0.5, 1.0, 2.0][Int(seed % 3)]
            // From 5 s on: the start from standing is a real acceleration.
            let samples = Sim.Watch(noise: sigma, correlation: 0.95).record(mover.path, seed: seed, from: 5)
            let s = movement(samples)
            let truth = mover.path.distance - movement(Sim.Watch().record(mover.path, seed: seed, to: 5)).meters
            let ratio = s.meters / truth
            #expect(abs(ratio - 1) < 0.05, "seed \(seed) speed \(speed) noise \(sigma): distance ratio \(ratio)")
            #expect(s.sprints.isEmpty, "seed \(seed)")
            #expect(s.accelerations.isEmpty, "seed \(seed)")
            // The noise adds at most about its own size per second to the speed.
            #expect(s.sustainedTopSpeed <= speed + sigma, "seed \(seed): top \(s.sustainedTopSpeed) for \(speed)")
        }
    }

    /// One fix off by 3–12 m in any direction, at any speed below a sprint: no sprint, no
    /// acceleration, and no top speed beyond what a possible movement could explain.
    @Test func aSingleJumpedFixMakesNoSprintAccelerationOrTopSpeed() {
        var failures: [String] = []
        var checkedJumps = 0
        var sprints = 0, accelerations = 0, topSpeeds = 0, cases = 0
        for speed in [0.0, 0.5, 1.5, 3.0, 4.0, 5.0, 5.8] {
            var mover = Sim.Mover(seed: 1)
            mover.heading = .pi / 2
            mover.move(seconds: 40, speed: speed, acceleration: 4)
            let clean = Sim.Watch().record(mover.path, seed: 1)
            for meters in stride(from: 3.0, through: 12, by: 1) {
                for degrees in stride(from: 0.0, to: 360, by: 30) {
                    checkedJumps += 1
                    var samples = clean
                    let p = mover.path.position(at: 20)
                    let angle = degrees * .pi / 180
                    samples[20].coordinate = Sim.coordinate(p.x + meters * cos(angle), p.y + meters * sin(angle))
                    let s = movement(samples)
                    // Bending the path by up to 3 m in a second is a possible movement (6 m/s²).
                    let wrong = [!s.sprints.isEmpty, !s.accelerations.isEmpty, s.sustainedTopSpeed > speed + 3.01]
                    cases += 1
                    sprints += wrong[0] ? 1 : 0
                    accelerations += wrong[1] ? 1 : 0
                    topSpeeds += wrong[2] ? 1 : 0
                    if wrong.contains(true) { failures.append("speed \(speed) jump \(meters) m at \(degrees)°: \(wrong)") }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.count) of \(cases) cases: \(sprints) with a sprint, \(accelerations) with an acceleration, \(topSpeeds) with a top speed off; e.g. \(failures.prefix(6))")
        #expect(checkedJumps > 672, "the loops reached their check only \(checkedJumps) times")
    }

    /// 30–40 m sprints from standing at different accelerations, top speeds and fix timings: counted
    /// once, one acceleration, a peak never above the true one and close to it.
    @Test func aRealSprintCountsOnceWithAPlausiblePeak() {
        for acceleration in [2.5, 3.0, 4.0] {
            for top in [7.4, 8.0, 8.6] {
                for meters in [30.0, 40.0] {
                    var mover = Sim.Mover(seed: 3)
                    mover.move(seconds: 8, speed: 1)
                    mover.move(seconds: 4, speed: 0)
                    let start = mover.path.distance
                    while mover.path.distance - start < meters { mover.move(seconds: 0.1, speed: top, acceleration: acceleration) }
                    mover.move(seconds: 6, speed: 1, acceleration: 3)
                    mover.move(seconds: 10, speed: 1)
                    for phase in [0.0, 0.3, 0.7] {
                        for sigma in [0.0, 0.5] {
                            let s = movement(Sim.Watch(noise: sigma).record(mover.path, seed: 7, from: phase))
                            let label = "a \(acceleration) top \(top) \(meters) m phase \(phase) noise \(sigma)"
                            #expect(s.sprints.count == 1, "\(label): \(s.sprints.count) sprints")
                            #expect(s.accelerations.count == 1, "\(label): \(s.accelerations.count) accelerations")
                            let peak = s.sprints.first?.topSpeed ?? 0
                            #expect(peak <= top + sigma, "\(label): peak \(peak)")
                            #expect(peak >= top - 0.6 - sigma, "\(label): peak \(peak)")
                        }
                    }
                }
            }
        }
    }

    /// Missing fixes cost a little distance on turns; a gap longer than 10 s adds none.
    @Test func dropoutsAndGapsDoNotInventDistance() {
        for seed in UInt64(1)...20 {
            var random = Sim.Random(seed: seed)
            var mover = Sim.Mover(seed: seed, bounds: (50, 32))
            while mover.path.duration < 240 { Sim.play(Sim.footballBout(&random), on: &mover) }
            let dropouts = [0.1, 0.3][Int(seed % 2)]
            let s = movement(Sim.Watch(dropouts: dropouts).record(mover.path, seed: seed))
            #expect(s.meters <= mover.path.distance + 0.01, "seed \(seed)")
            #expect(s.meters >= mover.path.distance * 0.9, "seed \(seed): \(s.meters) of \(mover.path.distance)")

            // No fixes between 100 s and 130 s: nothing of that stretch counts.
            let all = Sim.Watch().record(mover.path, seed: seed)
            let gap = all.filter { $0.time < 100 || $0.time > 130 }
            let gapless = movement(all).meters
            let walked = movement(all.filter { $0.time >= 100 && $0.time <= 130 }).meters
            #expect(movement(gap).meters <= gapless - walked + 0.01, "seed \(seed)")
        }
    }

    /// Fixes every 0.5–2 s keep the distance within 7 % of the truth and below it. Every 5 s (files
    /// from other devices) the straight lines cut the turns of football running: up to about 20 % less.
    @Test func samplingRatesKeepTheDistance() {
        for seed in UInt64(1)...10 {
            var random = Sim.Random(seed: seed)
            var mover = Sim.Mover(seed: seed, bounds: (50, 32))
            while mover.path.duration < 300 { Sim.play(Sim.footballBout(&random), on: &mover) }
            for interval in [0.5, 1, 2, 5] {
                let s = movement(Sim.Watch(interval: interval).record(mover.path, seed: seed))
                #expect(s.meters <= mover.path.distance + 0.01, "seed \(seed) every \(interval) s")
                let floor = interval < 5 ? 0.93 : 0.78
                #expect(s.meters >= mover.path.distance * floor, "seed \(seed) every \(interval) s: \(s.meters / mover.path.distance)")
            }
        }
    }
}
