import Foundation
import Testing
@testable import AppCore

struct KickRecordingTests {
    @Test func threeMinutesOfBothStreamsComeBackAndStayUnderTwoMegabytes() throws {
        let acceleration = (0..<144_000).map { i -> (time: Double, x: Double, y: Double, z: Double) in
            let t = Double(i) / 800
            return (0.25 + t, sin(t * 9) * 2, cos(t * 31), i % 4000 == 0 ? 11.5 : 1)
        }
        let motion = (0..<36_000).map { i -> RepMotionSample in
            let t = Double(i) / 200
            return RepMotionSample(time: 0.5 + t, acceleration: MotionVector(sin(t), 0.2, -0.1), gravity: MotionVector(0, 0, -1),
                                   rotationRate: MotionVector(cos(t * 5) * 12, 0, 3))
        }
        let recording = KickRecording(drill: .shot, start: Date(timeIntervalSince1970: 1_796_000_000), duration: 180, kicks: 31, wrist: "left",
                                      watchModel: "Watch7,5", acceleration: acceleration, motion: motion)
        let data = try recording.encoded()
        #expect(data.count < 2_000_000)
        let back = try #require(KickRecording.decode(data))
        #expect(back == recording)
        let window = try #require(back.acceleration)
        #expect(window.start == 0.25 && abs(window.sampleRate - 800) < 0.01)
        let samples = try window.accelerations()
        #expect(samples.count == 144_000 && abs(samples[4000].z - 11.5) < 0.001)
        let moved = try back.motionSamples()
        #expect(moved.count == 36_000 && abs(moved[200].time - 1.5) < 0.001 && abs(moved[200].rotationRate.x - motion[200].rotationRate.x) < 0.002)
    }

    @Test func anOlderWatchHasOnlyDeviceMotionAndAnEmptyRecordingSaysSo() {
        let start = Date(timeIntervalSince1970: 1_796_000_000)
        let one = RepMotionSample(time: 0, acceleration: .zero, gravity: .zero)
        #expect(!KickRecording(drill: .noKicks, start: start, duration: 3, kicks: nil, wrist: nil, watchModel: nil, acceleration: [], motion: [one]).isEmpty)
        let empty = KickRecording(drill: .longPass, start: start, duration: 3, kicks: nil, wrist: nil, watchModel: nil, acceleration: [], motion: [])
        #expect(empty.isEmpty)
        #expect(empty.fileName.hasPrefix("FootballBuddy-kick-2026-11-") && empty.fileName.contains("-longPass-"))
    }

    @Test func everyLanguageNamesEveryDrill() {
        for language in AppLanguage.allCases {
            let titles = KickDrill.allCases.map { KickStrings.strings(language).title($0) }
            #expect(Set(titles).count == KickDrill.allCases.count && titles.allSatisfy { !$0.isEmpty })
            #expect(!KickStrings.strings(language).nothingToShare.isEmpty)
        }
    }
}
