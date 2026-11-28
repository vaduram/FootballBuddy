import AppCore
import Foundation
import Testing

struct MotionWindowTests {
    @Test func roundTripWithinQuantisation() throws {
        let input = (0..<100).map { i in (x: sin(Double(i) / 10), y: 1.0, z: -Double(i) / 50) }

        let window = MotionWindow(start: 12, sampleRate: 800, accelerations: input)
        let output = try window.accelerations()

        #expect(output.count == 100)
        for (a, b) in zip(input, output) {
            #expect(abs(a.x - b.x) <= MotionWindow.scale && abs(a.y - b.y) <= MotionWindow.scale && abs(a.z - b.z) <= MotionWindow.scale)
        }
        // smooth motion compresses to a few bytes per sample
        #expect(window.samples.count < 100 * 6)
    }

    @Test func detectorKeepsOneSecondAroundASpike() throws {
        var detector = KickCandidateDetector(sampleRate: 100, thresholdG: 3, refractory: 1, windowSeconds: 2)
        var windows: [MotionWindow] = []
        for i in 0..<500 {
            let t = Double(i) / 100
            let spike = i == 250 ? 6.0 : 0
            if let w = detector.add(time: t, x: spike, y: 1, z: 0) {
                windows.append(w)
            }
        }

        let window = try #require(windows.first)
        #expect(windows.count == 1)
        #expect(window.count == 200)
        #expect(abs(window.start - 1.51) < 0.011)
    }

    @Test func refractoryMergesCloseSpikes() {
        var detector = KickCandidateDetector(sampleRate: 100, thresholdG: 3, refractory: 1, windowSeconds: 2)
        var count = 0
        for i in 0..<800 {
            let spike = (i == 250 || i == 300 || i == 600) ? 6.0 : 0
            if detector.add(time: Double(i) / 100, x: spike, y: 1, z: 0) != nil {
                count += 1
            }
        }
        // 250 and 300 fall into one window; 600 makes a second
        #expect(count == 2)
    }

    /// The array-shifting detector before the ring buffer, kept as the oracle.
    private struct ShiftingDetector {
        let sampleRate: Double, thresholdG: Double, refractory: Double, half: Int
        var history: [(time: Double, a: (x: Double, y: Double, z: Double))] = []
        var pending: [(time: Double, a: (x: Double, y: Double, z: Double))]?
        var lastTrigger = -Double.infinity

        init(sampleRate: Double, thresholdG: Double, refractory: Double, windowSeconds: Double) {
            self.sampleRate = sampleRate
            self.thresholdG = thresholdG
            self.refractory = refractory
            half = Int(sampleRate * windowSeconds / 2)
        }

        mutating func add(time: Double, x: Double, y: Double, z: Double) -> MotionWindow? {
            let sample = (time: time, a: (x: x, y: y, z: z))
            if var open = pending {
                open.append(sample)
                if open.count >= 2 * half {
                    pending = nil
                    history = Array(open.suffix(half))
                    return MotionWindow(start: open[0].time, sampleRate: sampleRate, accelerations: open.map(\.a))
                }
                pending = open
                return nil
            }
            history.append(sample)
            if history.count > half { history.removeFirst(history.count - half) }
            if (x * x + y * y + z * z).squareRoot() >= thresholdG, time - lastTrigger >= refractory {
                lastTrigger = time
                pending = history
            }
            return nil
        }
    }

    @Test func ringBufferGivesTheSameWindowsAsTheShiftingDetector() {
        let rate = 800.0
        // A spike right after the start (history not full yet), two within the refractory time,
        // one inside an open window, back-to-back windows, and one too close to the end to finish.
        let spikes: Set<Int> = [100, 4000, 4400, 4900, 9000, 9900, 10_700, 15_500, 23_900]
        var ring = KickCandidateDetector(sampleRate: rate, thresholdG: 3, refractory: 1, windowSeconds: 2)
        var oracle = ShiftingDetector(sampleRate: rate, thresholdG: 3, refractory: 1, windowSeconds: 2)
        var fromRing: [MotionWindow] = []
        var fromOracle: [MotionWindow] = []
        for i in 0..<24_000 {
            let t = Double(i) / rate
            let x = spikes.contains(i) ? 5.5 : 0.3 * sin(Double(i) * 0.07)
            let y = 1 + 0.2 * sin(Double(i) * 0.013)
            let z = 0.1 * cos(Double(i) * 0.031)
            if let w = ring.add(time: t, x: x, y: y, z: z) { fromRing.append(w) }
            if let w = oracle.add(time: t, x: x, y: y, z: z) { fromOracle.append(w) }
        }

        let ringCount = fromRing.count
        let oracleCount = fromOracle.count
        #expect(oracleCount >= 5)
        #expect(ringCount == oracleCount)
        #expect(fromRing == fromOracle)
    }

    @Test func marksLabelNearbyWindows() {
        let window = MotionWindow(start: 100, sampleRate: 100, accelerations: Array(repeating: (x: 0, y: 1, z: 0), count: 200))
        let marks = [SessionMark(time: 103, kind: .shot), SessionMark(time: 200, kind: .goal)]

        #expect(window.labels(from: marks) == [.shot])
    }
}
