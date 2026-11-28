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

    @Test func marksLabelNearbyWindows() {
        let window = MotionWindow(start: 100, sampleRate: 100, accelerations: Array(repeating: (x: 0, y: 1, z: 0), count: 200))
        let marks = [SessionMark(time: 103, kind: .shot), SessionMark(time: 200, kind: .goal)]

        #expect(window.labels(from: marks) == [.shot])
    }
}
