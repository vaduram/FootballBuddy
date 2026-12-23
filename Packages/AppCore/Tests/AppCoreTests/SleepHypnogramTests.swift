@testable import AppCore
import Foundation
import Testing

/// Last night's stages over time, for Today's picture.
struct SleepHypnogramTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let day0 = Date(timeIntervalSince1970: 1_795_824_000)
    private let watch = HealthSource(id: "com.apple.health.A1", name: "Watch", isAppleWatch: true)
    private let ring = HealthSource(id: "com.ouraring.oura", name: "Oura", isAppleWatch: false)

    private func sample(_ stage: SleepStage?, _ from: Double, _ to: Double, source: HealthSource? = nil) -> HealthSleepSample {
        HealthSleepSample(source: source ?? watch, start: day0.addingTimeInterval(from * 3600), end: day0.addingTimeInterval(to * 3600),
                          isAsleep: stage != nil && stage != .awake, stage: stage)
    }

    private var night: [HealthSleepSample] {
        [sample(.core, -1, 0.5), sample(.deep, 0.5, 1.5), sample(.core, 1.5, 3), sample(.rem, 3, 3.5),
         sample(.awake, 3.5, 3.75), sample(.core, 3.75, 5), sample(.rem, 5, 6)]
    }

    private func lastNight(_ samples: [HealthSleepSample]) throws -> SleepNight {
        try #require(HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).last)
    }

    @Test func runsFollowTheSamplesInOrder() throws {
        let samples = night
        let hypnogram = try #require(SleepHypnogram.lastNight(samples: samples, night: try lastNight(samples)))
        #expect(hypnogram.segments.map(\.stage) == [.core, .deep, .core, .rem, .awake, .core, .rem])
        #expect(hypnogram.start == day0.addingTimeInterval(-3600))
        #expect(hypnogram.end == day0.addingTimeInterval(6 * 3600))
    }

    @Test func adjacentSamplesOfOneStageMakeOneRun() throws {
        let samples = [sample(.core, -1, 0), sample(.core, 0, 1), sample(.deep, 1, 2), sample(.rem, 2, 3)]
        let hypnogram = try #require(SleepHypnogram.lastNight(samples: samples, night: try lastNight(samples)))
        #expect(hypnogram.segments.map(\.stage) == [.core, .deep, .rem])
        #expect(hypnogram.segments[0].seconds == 7200)
    }

    @Test func onlyTheDeviceThatWroteTheStagesCounts() throws {
        let samples = night + [sample(.deep, -1, 6, source: ring)]
        let hypnogram = try #require(SleepHypnogram.lastNight(samples: samples, night: try lastNight(samples)))
        #expect(hypnogram.segments.count == 7)
    }

    @Test func aNightWithoutStagesHasNoPicture() throws {
        let samples = [sample(nil, -1, 6)].map { var s = $0; s.isAsleep = true; return s }
        let night = try lastNight(samples)
        #expect(night.stages == nil)
        #expect(SleepHypnogram.lastNight(samples: samples, night: night) == nil)
    }

    @Test func demoRunsAddUpToTheNightsStages() throws {
        let nights = DemoData.sleepNights(now: day0.addingTimeInterval(12 * 3600), calendar: calendar)
        let night = try #require(nights.first)
        let stages = try #require(night.stages)
        let hypnogram = try #require(DemoData.hypnogram(of: night))
        for stage in SleepStage.allCases {
            let seconds = hypnogram.segments.filter { $0.stage == stage }.map(\.seconds).reduce(0, +)
            #expect(abs(seconds - stages.seconds(stage)) < 1)
        }
        #expect(abs(hypnogram.end.timeIntervalSince(try #require(night.endedAt))) < 1)
        #expect(hypnogram.segments.first?.stage != .awake)
    }
}
