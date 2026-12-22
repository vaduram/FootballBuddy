@testable import AppCore
import Foundation
import Testing

/// Pace taps in a guided run (`PaceNudger`, `PaceGuide.steadySpeedKmh`, WORKOUTS.md §5.4), from synthetic speed
/// traces and from synthetic GPS tracks with noise, drop-outs and a tunnel.
struct PaceNudgerTests {
    typealias Tap = (time: Double, cue: PaceCue)

    /// One block of `seconds`, ticked every 0.2 s like the watch; `speed` is the smoothed km/h at a time in the block.
    func taps(_ seconds: Int, target: ClosedRange<Double> = 9...9, nudger: inout PaceNudger, start: Double = 0,
              speed: (Double) -> Double?) -> [Tap] {
        var out: [Tap] = []
        for tick in 0...(seconds * 5) {
            let t = Double(tick) / 5
            if let tap = nudger.check(speed(t), target: target, elapsedInBlock: t, blockSeconds: seconds, now: start + t) {
                out.append((t, tap.cue))
            }
        }
        return out
    }

    func taps(_ seconds: Int, target: ClosedRange<Double> = 9...9, speed: (Double) -> Double?) -> [Tap] {
        var nudger = PaceNudger()
        return taps(seconds, target: target, nudger: &nudger, speed: speed)
    }

    // MARK: The rule, on speed traces

    @Test func onPaceOrWobblingAtTheEdgeNeverTaps() {
        // 9 km/h: the band is 8.5–9.5, off means past 8.0 or 10.0.
        #expect(taps(1800) { _ in 9 }.isEmpty)
        #expect(taps(1800) { t in Int(t) % 2 == 0 ? 8.3 : 9.7 }.isEmpty)
        // Past the margin for 15 s at a time: never held long enough.
        #expect(taps(1800) { t in Int(t) % 60 < 15 ? 7.5 : 9 }.isEmpty)
    }

    @Test func slowerTapsSpeedUpFasterTapsSlowDown() {
        let slow = taps(1800) { _ in 7.8 }
        let firstTap: Double? = PaceNudger.settleSeconds
        #expect(slow.first?.time == firstTap)
        #expect(slow.allSatisfy { $0.cue == .speedUp })
        // The same direction again every minute while the player stays slow (Martin: once a minute or two).
        #expect(zip(slow, slow.dropFirst()).allSatisfy { $1.time - $0.time >= PaceNudger.repeatSeconds })
        let fast = taps(600) { _ in 10.4 }
        #expect(fast.first?.cue == .slowDown)
        #expect(fast.allSatisfy { $0.cue == .slowDown })
    }

    @Test func noTapWhileGettingUpToSpeedOrJustBeforeTheBlockEnds() {
        // Accelerating from a walk over the first 20 s: still slow at 15 s, on pace from 20 s.
        #expect(taps(240) { t in min(9, 4 + t / 4) }.isEmpty)
        // Slow all through a 4-min bout: taps at 30, 90, 150, 210 s, never in its last 10 s.
        let bout = taps(240) { _ in 7.5 }
        #expect(bout.map(\.time) == [30, 90, 150, 210])
        #expect(bout.allSatisfy { $0.time <= 240 - PaceNudger.quietEndSeconds })
        // Short bouts (15/15, 30/30) only get colour.
        #expect(taps(15) { _ in 6 }.isEmpty)
        #expect(taps(30) { _ in 6 }.isEmpty)
        #expect(taps(59) { _ in 6 }.isEmpty)
    }

    @Test func noGPSOrAStopNeverTaps() {
        // No speed at all (indoors, GPS off).
        #expect(taps(1200) { _ in nil }.isEmpty)
        // Waiting at a crossing: standing or walking is a choice, not a pace to correct.
        #expect(taps(600) { _ in 2.5 }.isEmpty)
        // A tunnel from 100 to 160 s in a slow run: nothing inside it, and the excursion starts again after it.
        let tunnel = taps(400) { t in t >= 100 && t < 160 ? nil : 7.5 }
        #expect(tunnel.allSatisfy { $0.time < 100 || $0.time >= 160 + PaceNudger.holdSeconds })
        #expect(tunnel.map(\.time) == [30, 90, 180, 240, 300, 360])
    }

    @Test func backOnPaceReArmsTheTapButKeepsTheGap() {
        // Slow, back on pace from 50 to 70 s, slow again: the tap after it needs only the 30-s gap and its own hold.
        let back = taps(300) { t in t >= 50 && t < 70 ? 9 : 7.5 }
        #expect(back.map(\.time) == [30, 90, 150, 210, 270])
        // Too slow, then too fast at 60 s: the other direction after the hold.
        let flip = taps(300) { t in t < 60 ? 7.5 : 10.5 }
        #expect(flip.map(\.cue) == [.speedUp, .slowDown, .slowDown, .slowDown, .slowDown])
        #expect(flip.map(\.time) == [30, 80, 140, 200, 260])
    }

    @Test func everyBlockSettlesOnItsOwn() {
        // 4 × 4 min run 1 km/h too slow, 3 min jog between: taps in every bout, none in the jog.
        var nudger = PaceNudger()
        var times: [Double] = []
        for bout in 0..<4 {
            nudger.reset()
            let start = Double(bout) * 420
            times += taps(240, target: 13...13, nudger: &nudger, start: start) { _ in 11.6 }.map { start + $0.time }
        }
        #expect(times.count == 16)
        #expect(Array(times.prefix(5)) == [30, 90, 150, 210, 450])
    }

    @Test func aPauseEndsTheExcursion() {
        /// A 5-min run, slow from 80 s, paused at 100 s of active time. The speed window still holds the walk of the
        /// pause for a while after it.
        func pausedRun(after: (Double) -> Double) -> [Tap] {
            var nudger = PaceNudger()
            var out: [Tap] = []
            for tick in 0...(300 * 5) {
                let t = Double(tick) / 5
                if tick == 100 * 5 { nudger.resume() }
                let speed = t < 80 ? 9 : t < 100 ? 7.5 : after(t)
                if let tap = nudger.check(speed, target: 9...9, elapsedInBlock: t, blockSeconds: 300, now: t) {
                    out.append((t, tap.cue))
                }
            }
            return out
        }
        // Getting going again for 15 s, then on pace: the 20 s before the pause do not add up to a tap.
        #expect(pausedRun { $0 < 115 ? 5 : 9 }.isEmpty)
        // Still slow after the pause: the first tap after a full hold from the restart, then every minute.
        #expect(pausedRun { _ in 7.5 }.map(\.time) == [120, 180, 240])
    }

    /// Random smoothed speeds over many blocks: the rule's promises hold whatever the GPS does.
    @Test func randomSpeedsKeepTheRulesPromises() {
        var random = SeededRandom(seed: 0x5EED_0F_FA57)
        var failures: [String] = []
        var checkedTaps = 0
        var nudger = PaceNudger()
        var start = 0.0
        for block in 0..<300 {
            let seconds = [15, 30, 60, 120, 240, 600, 1500][block % 7]
            let target = [9.0...9.0, 13.0...13.0, 18.0...19.0, 7.0...7.0][block % 4]
            var changes: [(Double, Double?)] = []
            var t = 0.0
            while t <= Double(seconds) {
                changes.append((t, random.next() < 0.08 ? nil : 2 + random.next() * 20))
                t += 1 + (random.next() * 25).rounded()
            }
            let reading = { (time: Double) in changes.last { $0.0 <= time }?.1 ?? nil }
            nudger.reset()
            let blockTaps = taps(seconds, target: target, nudger: &nudger, start: start, speed: reading)
            checkedTaps += blockTaps.count
            for tap in blockTaps {
                if tap.time < PaceNudger.settleSeconds || tap.time > Double(seconds) - PaceNudger.quietEndSeconds {
                    failures.append("block \(block): tap at \(tap.time) s of \(seconds)")
                }
                guard let speed = reading(tap.time) else {
                    failures.append("block \(block): tap without a speed"); continue
                }
                let band = GuidedGuide.paceBand(target)
                let expected: PaceCue? = speed < band.lowerBound - PaceNudger.marginKmh ? .speedUp
                    : speed > band.upperBound + PaceNudger.marginKmh ? .slowDown : nil
                // Past the band but inside the margin is still the excursion that started beyond it.
                let side: PaceCue? = speed < band.lowerBound ? .speedUp : speed > band.upperBound ? .slowDown : nil
                if side != tap.cue || (expected != nil && expected != tap.cue) || speed < PaceNudger.stoppedKmh {
                    failures.append("block \(block): \(tap.cue) at \(speed) km/h for \(target)")
                }
            }
            for (a, b) in zip(blockTaps, blockTaps.dropFirst()) where b.time - a.time < PaceNudger.minimumGapSeconds {
                failures.append("block \(block): taps \(a.time) and \(b.time)")
            }
            start += Double(seconds) + 60
        }
        #expect(failures.isEmpty, "\(failures.prefix(10).joined(separator: "\n"))")
        #expect(checkedTaps > 400, "too few taps checked: \(checkedTaps)")
    }

    /// H9: at the lowest pace offered (6 km/h) a runner down at 4.6 km/h still gets "speed up": 4 km/h is a stop.
    @Test func theLowestPaceOfferedCanStillSayFaster() {
        let lowest = GuidedOptions.paceRange.lowerBound
        #expect(lowest == 6)
        let first = taps(600, target: lowest...lowest) { _ in 4.6 }.first?.cue
        let up: PaceCue? = .speedUp
        #expect(first == up)
    }

    // MARK: Haptic patterns

    func ms(_ steps: [HapticStep]) -> [Int] { steps.map { Int(($0.offset * 1000).rounded()) } }

    /// Too fast: a buzz of one strong tap every 0.2 s, 3 s, 2 s, then 1 s of clicks.
    @Test func slowDownIsABuzzThatShrinksAsTheRunnerNearsTheBand() {
        let far = PaceHaptics.pattern(.slowDown, level: 3)
        #expect(far.count == 16)
        #expect(ms(far).last == 3000)
        #expect(far.allSatisfy { $0.atom == .strong })
        let middle = PaceHaptics.pattern(.slowDown, level: 2)
        #expect(middle.count == 11)
        #expect(middle.allSatisfy { $0.atom == .strong })
        let near = PaceHaptics.pattern(.slowDown, level: 1)
        #expect(near.count == 6)
        #expect(ms(near).last == 1000)
        #expect(near.allSatisfy { $0.atom == .light })
        #expect(zip(ms(far), ms(far).dropFirst()).allSatisfy { $1 - $0 == 200 })
    }

    /// Too slow: double taps 0.18 s apart, a pair every 0.7 s: 3 strong, 2 strong, 1 light.
    @Test func speedUpIsDoubleTapsThatShrinkAsTheRunnerNearsTheBand() {
        #expect(ms(PaceHaptics.pattern(.speedUp, level: 3)) == [0, 180, 700, 880, 1400, 1580])
        #expect(ms(PaceHaptics.pattern(.speedUp, level: 2)) == [0, 180, 700, 880])
        let near = PaceHaptics.pattern(.speedUp, level: 1)
        #expect(ms(near) == [0, 180])
        #expect(near.allSatisfy { $0.atom == .light })
        #expect(PaceHaptics.pattern(.speedUp, level: 3).allSatisfy { $0.atom == .strong })
        // Out of range levels clamp.
        #expect(PaceHaptics.pattern(.speedUp, level: 9) == PaceHaptics.pattern(.speedUp, level: 3))
        #expect(PaceHaptics.pattern(.slowDown, level: 0) == PaceHaptics.pattern(.slowDown, level: 1))
    }

    @Test func screenOnlyPlaysNothing() {
        #expect(PaceHaptics.pattern(.slowDown, level: 3, style: .off).isEmpty)
        #expect(!PaceHaptics.pattern(.slowDown, level: 3, style: .taps).isEmpty)
    }

    /// The level follows how far beyond the band edge the runner is (D): 2 and 1 km/h, 15 and 8 bpm.
    @Test func theLevelFollowsTheDistanceBeyondTheBand() {
        #expect(PaceHaptics.level(kmhBeyondBand: 0.5) == 1)
        #expect(PaceHaptics.level(kmhBeyondBand: 0.99) == 1)
        #expect(PaceHaptics.level(kmhBeyondBand: 1.0) == 2)
        #expect(PaceHaptics.level(kmhBeyondBand: 1.99) == 2)
        #expect(PaceHaptics.level(kmhBeyondBand: 2.0) == 3)
        #expect(PaceHaptics.level(bpmBeyondBand: 7.9) == 1)
        #expect(PaceHaptics.level(bpmBeyondBand: 8) == 2)
        #expect(PaceHaptics.level(bpmBeyondBand: 14.9) == 2)
        #expect(PaceHaptics.level(bpmBeyondBand: 15) == 3)
    }

    @Test func aTapCarriesTheLevelOfItsMoment() {
        // 9 km/h, band 8.5-9.5: 7.4 is 1.1 under the band, 6.4 is 2.1 under, 10.7 is 1.2 over.
        func tap(_ speed: Double) -> PaceTap? {
            var nudger = PaceNudger()
            _ = nudger.check(speed, target: 9...9, elapsedInBlock: 100, blockSeconds: 600, now: 1000)
            return nudger.check(speed, target: 9...9, elapsedInBlock: 100, blockSeconds: 600, now: 1020)
        }
        #expect(tap(7.9) == PaceTap(cue: .speedUp, level: 1))
        #expect(tap(7.4) == PaceTap(cue: .speedUp, level: 2))
        #expect(tap(6.4) == PaceTap(cue: .speedUp, level: 3))
        #expect(tap(10.7) == PaceTap(cue: .slowDown, level: 2))
    }

    /// Whatever the level, a pattern is over long before anything else can tap: no pace tap within 30 s of another, none in a
    /// block's last 10 s (where the block's own haptic comes).
    @Test func aPatternEndsBeforeTheNextHapticCanCome() {
        for cue in [PaceCue.slowDown, .speedUp] {
            for level in PaceHaptics.levels {
                #expect(PaceHaptics.duration(cue, level: level) < PaceNudger.quietEndSeconds)
            }
        }
        #expect(PaceNudger.quietEndSeconds < PaceNudger.minimumGapSeconds)
        #expect(PaceNudger.repeatSeconds == 60)
    }

    /// The old rhythm style is gone: a stored one reads as nothing (GuidedOptions then takes the default, on).
    @Test func onlyTapsAndScreenOnlyRemain() {
        #expect(PaceHapticStyle.allCases == [.taps, .off])
        let old = try? JSONDecoder().decode(PaceHapticStyle.self, from: Data(#""rhythm""#.utf8))
        let none: PaceHapticStyle? = nil
        #expect(old == none)
    }

    // MARK: GPS tracks

    /// Laps of a 400-m track at `speed(t)` m/s with 1 Hz fixes. The fix error is a slow drift (2.5 m, about a minute
    /// to change) plus 0.5 m of jitter: an assumption for open sky, not a measured Apple Watch figure.
    func track(seconds: Int, speed: (Double) -> Double, drift: Double = 2.5, jitter: Double = 0.5, seed: UInt64 = 7,
               missing: (Double) -> Bool = { _ in false }, accuracy: Double = 5) -> [LocationSample] {
        var random = SeededRandom(seed: seed)
        let rho = exp(-1.0 / 60)
        var error = (x: random.gaussian() * drift, y: random.gaussian() * drift)
        var meters = 0.0
        var fixes: [LocationSample] = []
        for second in 0...seconds {
            let t = Double(second)
            error.x = rho * error.x + sqrt(1 - rho * rho) * drift * random.gaussian()
            error.y = rho * error.y + sqrt(1 - rho * rho) * drift * random.gaussian()
            if !missing(t) {
                let p = TrackLap.point(meters)
                fixes.append(LocationSample(time: t, coordinate: TrackLap.coordinate(
                    x: p.x + error.x + jitter * random.gaussian(), y: p.y + error.y + jitter * random.gaussian()),
                    horizontalAccuracy: accuracy))
            }
            meters += speed(t)
        }
        return fixes
    }

    /// The watch's loop: every 0.2 s the steady speed of the fixes so far, into the nudger.
    func taps(_ fixes: [LocationSample], seconds: Int, target: ClosedRange<Double>) -> [Tap] {
        var nudger = PaceNudger()
        var out: [Tap] = []
        var seen = 0
        for tick in 0...(seconds * 5) {
            let t = Double(tick) / 5
            while seen < fixes.count && fixes[seen].time <= t { seen += 1 }
            let speed = PaceGuide.steadySpeedKmh(Array(fixes[max(0, seen - 40)..<seen]), now: t)
            if let tap = nudger.check(speed, target: target, elapsedInBlock: t, blockSeconds: seconds, now: t) {
                out.append((t, tap.cue))
            }
        }
        return out
    }

    /// With the 20-s hold of 22 Dec 2026 a steady runner on the synthetic track is tapped now and then: a diagnostic run
    /// counted 5 first taps in 6 h of steady running with this noise (0 with the 30-s hold before), 41 in 6 h with heavier noise
    /// (3.5-m drift, 1-m jitter). Bound: at most 8 in 6 h (the seeds 1 to 12).
    @Test func aSteadyRunnerOnATrackWithGPSNoiseIsRarelyTapped() {
        var total = 0
        for seed in UInt64(1)...12 {
            let found = taps(track(seconds: 1800, speed: { _ in 2.5 }, seed: seed), seconds: 1800, target: 9...9)
            total += found.count
        }
        #expect(total <= 8, "\(total) taps in 6 h of steady running")
        // The smoothed speed is centred on 9 km/h, bends included, and mostly within 0.8 km/h of it.
        let fixes = track(seconds: 600, speed: { _ in 2.5 })
        let speeds = stride(from: 30.0, through: 600, by: 5).compactMap { PaceGuide.steadySpeedKmh(fixes, now: $0) }
        #expect(speeds.count == 115)
        let mean = speeds.reduce(0, +) / Double(speeds.count)
        #expect(abs(mean - 9) < 0.3)
        #expect(speeds.filter { abs($0 - 9) < 0.8 }.count >= speeds.count * 8 / 10)
    }

    @Test func aRunnerFifteenPercentOffPaceIsTappedTheRightWay() {
        let slow = taps(track(seconds: 600, speed: { _ in 2.5 * 0.85 }), seconds: 600, target: 9...9)
        #expect(slow.count >= 5)
        #expect(slow.allSatisfy { $0.cue == .speedUp })
        let firstSlow = slow.first?.time ?? 0
        #expect(firstSlow < 120)
        let fast = taps(track(seconds: 600, speed: { _ in 2.5 * 1.15 }), seconds: 600, target: 9...9)
        #expect(!fast.isEmpty)
        #expect(fast.allSatisfy { $0.cue == .slowDown })
    }

    @Test func slowingDownHalfwayIsNoticedWithinTwoMinutes() {
        let fixes = track(seconds: 900, speed: { t in t < 400 ? 2.5 : 2.1 })
        let found = taps(fixes, seconds: 900, target: 9...9)
        let first = found.first
        #expect(first?.cue == .speedUp)
        let delay = (first?.time ?? 0) - 400
        #expect(delay > 20 && delay < 120)
    }

    @Test func dropOutsATunnelAndBadFixesGiveNoSpeedAndNoTap() {
        // A 60-s tunnel at 300 s in a slow run: no speed inside it, no tap until a new window and hold after it.
        let fixes = track(seconds: 600, speed: { _ in 2.0 }, missing: { $0 >= 300 && $0 < 360 })
        #expect(PaceGuide.steadySpeedKmh(fixes, now: 330) == nil)
        #expect(PaceGuide.steadySpeedKmh(fixes, now: 365) == nil)
        let found = taps(fixes, seconds: 600, target: 9...9)
        #expect(found.allSatisfy { $0.time < 300 || $0.time >= 360 + PaceGuide.steadyWindowSeconds * PaceGuide.steadyCoverage })
        // Every other fix missing still covers the window; four in five missing does not.
        let sparse = track(seconds: 120, speed: { _ in 2.5 }, missing: { Int($0) % 2 == 1 })
        let sparseSpeed = PaceGuide.steadySpeedKmh(sparse, now: 100) ?? 0
        #expect(abs(sparseSpeed - 9) < 0.8)
        let gappy = track(seconds: 120, speed: { _ in 2.5 }, missing: { Int($0) % 15 != 0 })
        #expect(PaceGuide.steadySpeedKmh(gappy, now: 100) == nil)
        // Fixes the watch rates worse than 20 m are not used.
        let poor = track(seconds: 120, speed: { _ in 2.5 }, accuracy: 35)
        #expect(PaceGuide.steadySpeedKmh(poor, now: 100) == nil)
    }

    @Test func aSingleGPSJumpDoesNotMoveTheMedian() {
        var fixes = track(seconds: 120, speed: { _ in 2.5 }, drift: 0.5, jitter: 0.2)
        let index = fixes.firstIndex { $0.time == 90 } ?? 0
        let c = fixes[index].coordinate
        fixes[index].coordinate = GeoCoordinate(latitude: c.latitude + 25 / Fixture.metersPerDegreeLatitude, longitude: c.longitude)
        for now in [92.0, 95, 100] {
            let speed = PaceGuide.steadySpeedKmh(fixes, now: now) ?? 0
            #expect(abs(speed - 9) < 0.6, "at \(now): \(speed)")
        }
    }
}

/// A 400-m track: two 84.39-m straights and two bends of 36.5 m radius, metres from the start of the first straight.
enum TrackLap {
    static let straight = 84.39
    static let radius = 36.5
    static var length: Double { 2 * straight + 2 * .pi * radius }

    static func point(_ distance: Double) -> (x: Double, y: Double) {
        var s = distance.truncatingRemainder(dividingBy: length)
        let bend = Double.pi * radius
        if s < straight { return (s, 0) }
        s -= straight
        if s < bend {
            let a = s / radius - .pi / 2
            return (straight + radius * cos(a), radius + radius * sin(a))
        }
        s -= bend
        if s < straight { return (straight - s, 2 * radius) }
        s -= straight
        let a = s / radius + .pi / 2
        return (radius * cos(a), radius + radius * sin(a))
    }

    static func coordinate(x: Double, y: Double) -> GeoCoordinate {
        let lat = Fixture.origin.latitude + y / Fixture.metersPerDegreeLatitude
        let lon = Fixture.origin.longitude + x / (Fixture.metersPerDegreeLatitude * cos(Fixture.origin.latitude * .pi / 180))
        return GeoCoordinate(latitude: lat, longitude: lon)
    }
}

/// Reproducible numbers for the synthetic traces.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    /// 0 ..< 1.
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 11) / Double(UInt64(1) << 53)
    }

    /// Standard normal (Box–Muller).
    mutating func gaussian() -> Double {
        let u = max(next(), 1e-12), v = next()
        return sqrt(-2 * log(u)) * cos(2 * .pi * v)
    }
}

/// H8: a steady run without GPS speed taps by heart rate after a minute (`PaceFallback`), ticked every 0.2 s like the watch.
struct PaceFallbackTests {
    /// The block seconds at which `usesHeartRate` first turns true, or `nil`.
    func switchTime(_ seconds: Int, fallback: inout PaceFallback, speed: (Double) -> Double?) -> Double? {
        for tick in 0...(seconds * 5) {
            let t = Double(tick) / 5
            if fallback.usesHeartRate(speedKmh: speed(t), elapsedInBlock: t) { return t }
        }
        return nil
    }

    @Test func aRunWithoutGPSFromTheStartSwitchesAfterAMinute() {
        var fallback = PaceFallback()
        let at = switchTime(600, fallback: &fallback) { _ in nil }
        let expected: Double? = 60
        #expect(at == expected)
    }

    @Test func aLostSignalSwitchesAMinuteAfterTheLastSpeedAndASpeedSwitchesBack() {
        var fallback = PaceFallback()
        let at = switchTime(600, fallback: &fallback) { $0 <= 120 ? 9 : nil }
        let expected: Double? = 180
        #expect(at == expected)
        // A speed again, even a stop at a crossing (3 km/h): pace taps again, and a new minute without one.
        let stop = fallback.usesHeartRate(speedKmh: 3, elapsedInBlock: 200)
        let almost = fallback.usesHeartRate(speedKmh: nil, elapsedInBlock: 259.8)
        let minute = fallback.usesHeartRate(speedKmh: nil, elapsedInBlock: 260)
        #expect(!stop)
        #expect(!almost)
        #expect(minute)
    }

    @Test func aNewBlockCountsFromItsOwnStart() {
        var fallback = PaceFallback()
        let late = fallback.usesHeartRate(speedKmh: nil, elapsedInBlock: 75)
        fallback.reset()
        let early = fallback.usesHeartRate(speedKmh: nil, elapsedInBlock: 10)
        let minute = fallback.usesHeartRate(speedKmh: nil, elapsedInBlock: 60)
        #expect(late)
        #expect(!early)
        #expect(minute)
    }

    /// A steady GPS run never switches.
    @Test func aRunWithSpeedNeverSwitches() {
        var fallback = PaceFallback()
        let at = switchTime(1800, fallback: &fallback) { 8 + sin($0 / 30) }
        let none: Double? = nil
        #expect(at == none)
    }
}
