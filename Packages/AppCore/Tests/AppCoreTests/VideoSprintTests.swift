@testable import AppCore
import Foundation
import Testing

struct VideoSprintTests {
    // MARK: Samozino model, against the shorts package's published example

    /// shorts (Jovanović & Vescovi), package site, athlete "Kimberley": splits 1.16, 1.89, 2.54, 3.15,
    /// 4.31, 5.44 s at 5–40 m give MSS 8.591 m/s, TAU 0.811 s, MAC 10.589 m/s², PMAX 22.743 W/kg, RMSE 0.02779 s.
    static let kimberley: [(distance: Double, time: Double)] = [
        (5, 1.16), (10, 1.89), (15, 2.54), (20, 3.15), (30, 4.31), (40, 5.44),
    ]

    @Test func fitsThePublishedSplitTimeExample() throws {
        let fit = try #require(SprintModel.fit(Self.kimberley))
        // The page prints the split times rounded to 0.01 s; fitted to those, the estimates land within
        // 0.02 m/s, 0.005 s and 0.03 m/s² of the published ones.
        #expect(abs(fit.vmax - 8.591) < 0.02, "\(fit)")
        #expect(abs(fit.tau - 0.811) < 0.005)
        #expect(abs(fit.vmax / fit.tau - 10.589) < 0.03)
        #expect(abs(fit.vmax / fit.tau * fit.vmax / 4 - 22.743) < 0.05)
        #expect(abs(fit.rmse - 0.02779) < 0.0005)
    }

    /// shorts' `create_FVP` for the same fit with 60 kg and 1.70 m (25 °C, 760 Torr defaults):
    /// F0 635 N (10.6 N/kg), V0 8.85 m/s, Pmax 1405 W (23.4 W/kg), slope −1.2.
    @Test func forceVelocityProfileMatchesThePublishedExample() {
        let fit = SprintModel.Fit(vmax: 8.591, tau: 8.591 / 10.589, rmse: 0)
        let profile = SprintModel.profile(fit, bodyMassKg: 60, heightM: 1.7, temperatureC: 25, pressureTorr: 760)
        #expect(abs(profile.f0 - 635) < 1)
        #expect(abs(profile.f0PerKg - 10.6) < 0.05)
        #expect(abs(profile.v0 - 8.85) < 0.01)
        #expect(abs(profile.pmax - 1405) < 2)
        #expect(abs(profile.pmaxPerKg - 23.4) < 0.05)
        #expect(abs(profile.slopePerKg - -1.2) < 0.01)
        // Air resistance makes V0 a little higher than the model's top speed.
        #expect(profile.v0 > fit.vmax)
    }

    @Test func timeAndDistanceAreInverse() {
        for d in [0.5, 5, 10, 30, 60.0] {
            let t = SprintModel.time(at: d, vmax: 8.4, tau: 1.1)
            #expect(isClose(SprintModel.distance(at: t, vmax: 8.4, tau: 1.1), d, tolerance: 1e-9))
        }
    }

    @Test func recoversTheModelFromItsOwnSplits() throws {
        let splits = [5.0, 10, 15, 20, 25, 30].map { (distance: $0, time: SprintModel.time(at: $0, vmax: 8.5, tau: 1.1)) }
        let fit = try #require(SprintModel.fit(splits))
        #expect(abs(fit.vmax - 8.5) < 1e-3)
        #expect(abs(fit.tau - 1.1) < 1e-3)
    }

    // MARK: Splits and results

    func test(start: Double?, watch: Bool = false, spacing: Double = 5, setup: SprintSetup = .wholeRun,
              vmax: Double = 8.5, tau: Double = 1.1) -> SprintTest {
        let t0 = 2.0
        let gates = SprintTest.markers(setup: setup, spacing: spacing).map { d in
            SprintGateTime(distance: d, time: d == 0 ? t0 + 0.3 : t0 + SprintModel.time(at: d, vmax: vmax, tau: tau))
        }
        return SprintTest(date: Date(), setup: setup, spacing: spacing, fps: 240, gates: gates,
                          videoStart: watch ? nil : start, watchStart: watch ? start : nil)
    }

    @Test func splitsTopSpeedAndProfileFromTheGates() throws {
        let result = try #require(test(start: 2.0, watch: true).result)
        let time30 = try #require(result.time30)
        #expect(abs(time30 - SprintModel.time(at: 30, vmax: 8.5, tau: 1.1)) < 1e-9)
        #expect(result.splits.count == 6)
        // The fastest segment is the last one, 25–30 m, never the one from the start marker.
        let from = result.topSpeedFrom ?? -1
        #expect(from == 25)
        let speed = try #require(result.topSpeed)
        let expected = 5 / (SprintModel.time(at: 30, vmax: 8.5, tau: 1.1) - SprintModel.time(at: 25, vmax: 8.5, tau: 1.1))
        #expect(isClose(speed, expected))
        let profile = try #require(result.profile)
        #expect(abs(profile.vmax - 8.5) < 1e-3)
        #expect(!result.profileApproximate)
    }

    @Test func videoStartMakesTheProfileApproximate() throws {
        let result = try #require(test(start: 2.0).result)
        #expect(result.startSource == .video)
        #expect(result.profileApproximate)
    }

    /// Morin: at least 4 splits (5, 10, 20, 30 m); 10 m markers give 3, so no profile.
    @Test func tenMetreMarkersGiveNoProfile() throws {
        let result = try #require(test(start: 2.0, watch: true, spacing: 10).result)
        #expect(result.profile == nil)
        #expect(result.splits.count == 3)
        let time30 = result.time30
        #expect(time30 != nil)
    }

    /// The finish-zone camera without a start: segment speeds only.
    @Test func finishZoneWithoutStartGivesTopSpeedOnly() throws {
        let result = try #require(test(start: nil, setup: .finishZone).result)
        #expect(result.time30 == nil)
        #expect(result.profile == nil)
        #expect(result.topSpeed != nil)
        #expect(SprintTest.markers(setup: .finishZone, spacing: 5) == [20, 25, 30])
    }

    /// Under 18 the setup shows and pre-fills no kilograms, not even the scale's (BODY_COMPOSITION.md
    /// §4 rule 7, as on the after-training card). The test is saved without a mass and keeps its profile per kg.
    @Test func noBodyMassForPlayersUnder18() throws {
        #expect(SprintTest.setupBodyMass(isMinor: true, scaleKg: 61, previousTestKg: 60) == nil)
        #expect(SprintTest.setupBodyMass(isMinor: false, scaleKg: 61, previousTestKg: 60) == 61)
        #expect(SprintTest.setupBodyMass(isMinor: false, scaleKg: nil, previousTestKg: 60) == 60)
        #expect(SprintTest.setupBodyMass(isMinor: false, scaleKg: nil, previousTestKg: nil) == SprintTest.defaultBodyMassKg)
        var young = test(start: 2.0, watch: true)
        young.bodyMassKg = nil
        let profile = try #require(young.result?.profile)
        let adult = try #require(test(start: 2.0, watch: true).result?.profile)
        #expect(isClose(profile.f0PerKg, adult.f0PerKg, tolerance: 1e-9))
        let read = try JSONDecoder().decode(SprintTest.self, from: JSONEncoder().encode(young))
        #expect(read.bodyMassKg == nil)
        let earlier = try JSONDecoder().decode(SprintTest.self, from: JSONEncoder().encode(test(start: 2.0)))
        #expect(earlier.bodyMassKg == SprintTest.defaultBodyMassKg)
    }

    @Test func impossibleSegmentsAreRejected() {
        var bad = test(start: 2.0)
        bad.gates[3].time = bad.gates[2].time.map { $0 + 0.1 }
        #expect(bad.result == nil)
    }

    // MARK: Image to metres and gate crossings

    @Test func laneMappingFollowsTheTappedMarkers() throws {
        // A slightly tilted lane, 60 px per metre, perspective stretching the far end.
        let markers = [0.0, 10, 20, 30].map { d in (point: ImagePoint(x: 100 + 60 * d + 0.3 * d * d, y: 500 + 2 * d), distance: d) }
        let lane = try #require(LaneMapping(markers: markers))
        for (point, distance) in markers {
            #expect(abs(lane.meters(point) - distance) < 1e-9)
        }
        let between = lane.meters(ImagePoint(x: (markers[1].point.x + markers[2].point.x) / 2, y: 520))
        #expect(abs(between - 15) < 0.05)
        let swapped = [markers[0], (point: markers[2].point, distance: 10.0), (point: markers[1].point, distance: 20.0)]
        #expect(LaneMapping(markers: swapped) == nil)
    }

    /// The runner stands 0.3 m behind the start line, goes at 2.0 s and runs the model.
    func torso(fps: Double = 240, start: Double = 2.0, noise: Double = 0, leanBack: Bool = false, seed: UInt64 = 5) -> [Double?] {
        var random = DemoRandom(seed: seed)
        return (0..<Int(8 * fps)).map { i in
            let t = Double(i) / fps
            // Leaning back 0.1 m in the quarter second before going forward.
            let lean = leanBack ? 0.1 * min(1, max(0, (t - start + 0.25) / 0.25)) : 0
            var x = -0.3 - lean
            if t > start { x += SprintModel.distance(at: t - start, vmax: 8.5, tau: 1.1) }
            let gaussian = (-2 * log(max(random.next(), 1e-12))).squareRoot() * cos(2 * .pi * random.next())
            return x + noise * gaussian
        }
    }

    @Test func gateCrossingsOnASyntheticRun() {
        let clock = FrameClock(fps: 240)
        let markers = [5.0, 10, 20, 30]
        let clean = SprintDetector.crossings(positions: torso(), clock: clock, markers: markers, after: 2.0)
        let noisy = SprintDetector.crossings(positions: torso(noise: 0.02), clock: clock, markers: markers, after: 2.0)
        for (k, d) in markers.enumerated() {
            let truth = 2.0 + SprintModel.time(at: d + 0.3, vmax: 8.5, tau: 1.1)
            #expect(abs((clean[k] ?? 0) - truth) < 0.001, "\(d) m clean")
            #expect(abs((noisy[k] ?? 0) - truth) < 0.006, "\(d) m noisy")
        }
    }

    /// Every 50th frame dropped: the crossings follow the frames' own times, while a fixed 240 fps
    /// clock would put the 30 m line about 0.13 s early (31 frames dropped before it).
    @Test func crossingsUseTheFramesOwnTimes() {
        let fps = 240.0
        let kept = (0..<Int(8 * fps)).filter { $0 % 50 != 49 }
        let all = torso()
        let positions = kept.map { all[$0] }
        let clock = FrameClock(times: kept.map { Double($0) / fps }, fps: fps)
        #expect(clock.frame(atOrBefore: 2.0) == 471)
        let markers = [5.0, 10, 20, 30]
        let found = SprintDetector.crossings(positions: positions, clock: clock, markers: markers, after: 2.0)
        let fixedRate = SprintDetector.crossings(positions: positions, clock: FrameClock(fps: fps), markers: markers, after: 2.0)
        for (k, d) in markers.enumerated() {
            let truth = 2.0 + SprintModel.time(at: d + 0.3, vmax: 8.5, tau: 1.1)
            #expect(abs((found[k] ?? 0) - truth) < 0.001, "\(d) m")
        }
        let truth30 = 2.0 + SprintModel.time(at: 30.3, vmax: 8.5, tau: 1.1)
        #expect(truth30 - (fixedRate[3] ?? truth30) > 0.1)
    }

    /// The clap scrubber opens on the found clap, also when the clap came in the first 1.5 s.
    @Test func clapScrubberOpensOnTheCandidate() {
        let early = SprintDetector.clapScrubber(candidate: 0.8, videoStart: 9, span: 1.5, fps: 240)
        #expect(early.start == 0)
        #expect(early.frame == 192)
        let later = SprintDetector.clapScrubber(candidate: 6, videoStart: 9, span: 1.5, fps: 240)
        #expect(later.start == 4.5)
        #expect(later.frame == 360)
        let none = SprintDetector.clapScrubber(candidate: nil, videoStart: nil, span: 1.5, fps: 240)
        #expect(none.start == 0 && none.frame == 0)
    }

    @Test func movementOnsetFromTheVideo() throws {
        let clock = FrameClock(fps: 240)
        let clean = try #require(SprintDetector.movementOnset(positions: torso(), clock: clock))
        #expect(abs(clean - 2.0) < 0.02)
        for seed in UInt64(1)...5 {
            let noisy = try #require(SprintDetector.movementOnset(positions: torso(noise: 0.01, seed: seed), clock: clock))
            #expect(abs(noisy - 2.0) < 0.03, "seed \(seed): \(noisy)")
        }
        // Leaning back first: the backward movement is the start.
        let lean = try #require(SprintDetector.movementOnset(positions: torso(leanBack: true), clock: clock))
        #expect(lean > 1.75 && lean < 1.9, "\(lean)")
    }

    @Test func clapCandidateIsTheClosestWristsBeforeTheRun() {
        let gaps: [Double?] = [80, 60, nil, 4, 50, 2]
        let times = [0.0, 1, 2, 3, 4, 5]
        let clap = SprintDetector.clapCandidate(wristGaps: gaps, times: times, before: 4.5) ?? -1
        #expect(clap == 3)
    }

    @Test func coarsePassFindsTheRunWindow() throws {
        // Walking from the phone's side (15 m) to the start first, then the sprint at 2.0 s.
        var coarse = torso(fps: 30)
        for i in 0..<30 { coarse[i] = 15 - Double(i) / 2 }
        let window = try #require(SprintDetector.runWindow(positions: coarse, clock: FrameClock(fps: 30), from: 0, to: 30))
        #expect(window.lowerBound > 2.0 && window.lowerBound < 2.8)
        #expect(window.upperBound > 2.0 + 4.0 && window.upperBound < 2.0 + 5.0)
    }

    /// 30 m × 1.1 across a 64° view needs about 26.5 m; an ultra-wide 108° view about 12 m.
    @Test func phoneDistanceFromTheFieldOfView() {
        #expect((SprintPlacement.distance(fieldOfViewDegrees: 64, setup: .wholeRun) ?? 0) == 26.5)
        #expect((SprintPlacement.distance(fieldOfViewDegrees: 108, setup: .wholeRun) ?? 0) == 12)
        #expect((SprintPlacement.distance(fieldOfViewDegrees: 64, setup: .finishZone) ?? 0) == 9)
        #expect(SprintPlacement.distance(fieldOfViewDegrees: 0, setup: .wholeRun) == nil)
    }

    @Test func trackerFollowsTheRunnerPastABystander() {
        // The runner moves right 10 px a frame; a bystander stands still nearby.
        let frames: [[ImagePoint]] = (0..<30).map { i in
            var people = [ImagePoint(x: 100 + 10 * Double(i), y: 300), ImagePoint(x: 260, y: 310)]
            if i == 12 { people.removeFirst() }
            return people
        }
        let track = PersonTracker.track(frames, near: ImagePoint(x: 95, y: 300), maxStep: 25)
        #expect((track[0]?.x ?? -1) == 100)
        #expect(track[12] == nil)
        #expect((track[20]?.x ?? -1) == 300)
        #expect((track[29]?.x ?? -1) == 390)
    }

    // MARK: Trend

    @Test func sprintTrendUsesItsOwnTypicalErrors() throws {
        let now = Date(timeIntervalSince1970: 1_795_608_000)
        func run(_ daysAgo: Double, vmax: Double) -> SprintTest {
            var t = test(start: 2.0, watch: true, vmax: vmax)
            t.date = now.addingTimeInterval(-daysAgo * 86_400)
            return t
        }
        let faster = try #require(SprintTrend.compare([run(30, vmax: 8.0), run(15, vmax: 8.0), run(0, vmax: 8.6)]))
        #expect(faster.baselineTests == 2)
        #expect((faster.timeVerdict ?? .worse) == .better)
        #expect((faster.speedVerdict ?? .worse) == .better)
        let same = try #require(SprintTrend.compare([run(10, vmax: 8.5), run(0, vmax: 8.52)]))
        #expect((same.timeVerdict ?? .worse) == .noClearChange)
        // A video start is never compared with a watch start.
        var video = run(0, vmax: 8.6)
        video.watchStart = nil
        video.videoStart = 2.0
        let mixed = SprintTrend.compare([run(10, vmax: 8.0), video])
        #expect(mixed == nil)
    }
}
