@testable import AppCore
import Foundation
import Testing

/// When the watch taps the wrist for a heart rate off the band (`GuidedNudger`, WORKOUTS.md §5.2).
struct GuidedNudgerTests {
    /// One block of `seconds`, ticked every 0.2 s like the watch; `bpm` is the reading at a time in the block.
    /// Returns the taps as (seconds into the block, direction).
    func taps(_ seconds: Int, target: ClosedRange<Int>, nudger: inout GuidedNudger, start: Double = 0,
              bpm: (Double) -> Double?) -> [(time: Double, status: GuidedHeartStatus)] {
        var out: [(time: Double, status: GuidedHeartStatus)] = []
        for tick in 0...(seconds * 5) {
            let t = Double(tick) / 5
            if let tap = nudger.check(bpm(t), target: target, elapsedInBlock: t, blockSeconds: seconds, now: start + t) {
                out.append((t, tap.status))
            }
        }
        return out
    }

    func taps(_ seconds: Int, target: ClosedRange<Int>, bpm: (Double) -> Double?) -> [(time: Double, status: GuidedHeartStatus)] {
        var nudger = GuidedNudger()
        return taps(seconds, target: target, nudger: &nudger, bpm: bpm)
    }

    @Test func aHeartRateStillRisingNeverTaps() {
        // 4 × 4 at 171–181: from 120 bpm up into the band by 110 s, then on it.
        let rising = taps(240, target: 171...181) { t in min(176, 120 + t / 2) }
        #expect(rising.isEmpty)
        // Below the band all through the first 2 min: nothing before the bout is judged (R3), then a tap every minute.
        let low = taps(240, target: 171...181) { _ in 160 }
        #expect(low.map(\.time) == [120, 180, 240])
        #expect(low.map(\.status) == [.below, .below, .below])
        // Bouts under 3 min get colour only.
        #expect(taps(170, target: 171...181) { _ in 150 }.isEmpty)
        #expect(taps(15, target: 171...181) { _ in 150 }.isEmpty)
    }

    @Test func aReadingAtTheEdgeOrASpikeNeverTaps() {
        // Wobbling 3 bpm past either edge every second: inside the margin, so never off the band.
        let edge = taps(1800, target: 171...181) { t in Int(t) % 2 == 0 ? 168 : 184 }
        #expect(edge.isEmpty)
        // A 10-s spike well above the band, and a dropout of the signal.
        let spike = taps(240, target: 171...181) { t in t >= 150 && t < 160 ? 196 : t >= 200 && t < 230 ? nil : 176 }
        #expect(spike.isEmpty)
    }

    @Test func aLongRunOffTheBandTapsEveryMinuteNotContinuously() {
        // R1 at 114–143 bpm, the player 12 bpm too high for the whole 30 min.
        let high = taps(1800, target: 114...143) { _ in 155 }
        let firstTap: Double? = 180
        #expect(high.first?.time == firstTap)
        #expect(high.allSatisfy { $0.status == .above })
        #expect(zip(high, high.dropFirst()).allSatisfy { $1.time - $0.time >= GuidedNudger.repeatSeconds })
        #expect(high.count == 28)
        // Back on the band re-arms the tap; the next one still waits for the minimum gap.
        let back = taps(600, target: 114...143) { t in t >= 200 && t < 230 ? 130 : 155 }
        #expect(back.map(\.time) == [180, 245, 305, 365, 425, 485, 545])
        // Recovery jog with only an upper limit ("below 124"): never a tap for being lower.
        #expect(taps(1200, target: 0...124) { _ in 95 }.isEmpty)
    }

    @Test func aSwitchFromAboveToBelowKeepsAMinuteBetweenTaps() {
        let flip = taps(240, target: 171...181) { t in t < 130 ? 190 : 150 }
        #expect(flip.map(\.status) == [.above, .below, .below])
        #expect(flip.map(\.time) == [120, 180, 240])
    }

    @Test func everyBoutIsJudgedOnItsOwn() {
        // 4 × 4 with the heart rate low in every bout: taps from the start of its last 2 min, every minute.
        var nudger = GuidedNudger()
        var times: [Double] = []
        for bout in 0..<4 {
            nudger.reset()
            let start = Double(bout) * 420
            times += taps(240, target: 171...181, nudger: &nudger, start: start) { _ in 160 }.map { start + $0.time }
        }
        #expect(times == [120, 180, 240, 540, 600, 660, 960, 1020, 1080, 1380, 1440, 1500])
    }

    /// 171–181: a heart rate 8 and 15 bpm beyond the edge gets level 2 and 3, and the tap says which way (D).
    @Test func aTapSaysHowFarOffTheBandTheHeartRateIs() {
        func tap(_ bpm: Double) -> HeartTap? {
            var nudger = GuidedNudger()
            _ = nudger.check(bpm, target: 171...181, elapsedInBlock: 130, blockSeconds: 240, now: 1000)
            return nudger.check(bpm, target: 171...181, elapsedInBlock: 130, blockSeconds: 240, now: 1015)
        }
        #expect(tap(186) == HeartTap(status: .above, level: 1))
        #expect(tap(189) == HeartTap(status: .above, level: 2))
        #expect(tap(196) == HeartTap(status: .above, level: 3))
        #expect(tap(150) == HeartTap(status: .below, level: 3))
        #expect(tap(150)?.cue == .speedUp)
        #expect(tap(196)?.cue == .slowDown)
        #expect(HeartTap(status: .inRange, level: 1).cue == nil)
    }

    /// Random heart rates over many blocks: the rule's promises hold whatever the sensor does.
    @Test func randomHeartRatesKeepTheRulesPromises() {
        var seed: UInt64 = 0x9E3779B97F4A7C15
        func next() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 11) / Double(UInt64(1) << 53)
        }
        var failures: [String] = []
        var checkedTaps = 0
        var nudger = GuidedNudger()
        var start = 0.0
        for block in 0..<300 {
            let seconds = [60, 150, 180, 240, 300, 600, 1500][block % 7]
            let target = [171...181, 114...143, 0...124, 162...181][block % 4]
            // A reading that jumps to a new value every 1–20 s, now and then missing.
            var changes: [(Double, Double?)] = []
            var t = 0.0
            while t <= Double(seconds) {
                changes.append((t, next() < 0.05 ? nil : 100 + next() * 100))
                t += 1 + (next() * 19).rounded()
            }
            let reading = { (time: Double) in changes.last { $0.0 <= time }?.1 ?? nil }
            nudger.reset()
            let blockTaps = taps(seconds, target: target, nudger: &nudger, start: start, bpm: reading)
            checkedTaps += blockTaps.count
            for tap in blockTaps {
                guard let settle = GuidedGuide.settleSeconds(blockSeconds: seconds), tap.time >= settle else {
                    failures.append("block \(block): tap at \(tap.time) s before the heart rate settles"); continue
                }
                if GuidedGuide.heart(reading(tap.time), target: target) != tap.status {
                    failures.append("block \(block): \(tap.status) tap with \(reading(tap.time) ?? -1) bpm for \(target)")
                }
            }
            for (a, b) in zip(blockTaps, blockTaps.dropFirst()) where b.time - a.time < GuidedNudger.minimumGapSeconds {
                failures.append("block \(block): taps \(a.time) and \(b.time)")
            }
            start += Double(seconds) + 60
        }
        #expect(failures.isEmpty, "\(failures.prefix(10).joined(separator: "\n"))")
        #expect(checkedTaps > 500, "too few taps checked: \(checkedTaps)")
    }
}
