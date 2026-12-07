import AppCore
import Foundation
import Testing

struct HealthSourcesTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// 2026-11-28 00:00 UTC.
    private let day0 = Date(timeIntervalSince1970: 1_795_824_000)
    private let watch = HealthSource(id: "com.apple.health.A1", name: "Martin's Apple Watch", isAppleWatch: true)
    private let oura = HealthSource(id: "com.ouraring.oura", name: "Oura", isAppleWatch: false)
    private let garmin = HealthSource(id: "com.garmin.connect.mobile", name: "Connect", isAppleWatch: false)

    private func at(_ hours: Double, day: Int = 0) -> Date {
        day0.addingTimeInterval(Double(day) * 86_400 + hours * 3600)
    }

    private func asleep(_ source: HealthSource, _ from: Double, _ to: Double, day: Int = 0) -> HealthSleepSample {
        HealthSleepSample(source: source, start: at(from, day: day), end: at(to, day: day), isAsleep: true)
    }

    @Test func watchAndRingOnTheSameNightAreNeverAddedUp() throws {
        let samples = [asleep(watch, -1, 5), asleep(oura, -1.5, 6)]

        let nights = HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar)

        let night = try #require(nights.first)
        let ringHours: Double = 7.5
        #expect(nights.count == 1)
        #expect(night.hours == ringHours)
        #expect(night.source == oura)
    }

    @Test func appleWatchWinsANearTie() throws {
        let samples = [asleep(watch, -1, 6), asleep(oura, -1, 6.1)]

        let night = try #require(HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).first)

        #expect(night.source == watch)
    }

    @Test func nightsWithOnlyTheRingStillCount() {
        let samples = [asleep(watch, -1, 6, day: 0), asleep(oura, -1, 7, day: 1), asleep(oura, -0.5, 6.5, day: 2)]

        let nights = HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar)

        let sources = nights.map { $0.source?.name ?? "" }
        #expect(sources == ["Martin's Apple Watch", "Oura", "Oura"])
    }

    @Test func chosenSourceWinsAndFallsBackWhenItHasNoNight() {
        let samples = [asleep(watch, -1, 7, day: 0), asleep(oura, -1, 6, day: 0), asleep(watch, -1, 7, day: 1)]

        let nights = HealthSourceSelector.sleepNights(samples, choice: .source(oura.id), calendar: calendar)

        let sources = nights.map { $0.source?.name ?? "" }
        #expect(sources == ["Oura", "Martin's Apple Watch"])
    }

    @Test func overlappingStageSamplesOfOneSourceAreMergedAndInBedIgnored() throws {
        let samples = [
            asleep(garmin, -1, 2), asleep(garmin, 1, 4), asleep(garmin, 3.5, 6),
            HealthSleepSample(source: garmin, start: at(-2), end: at(7), isAsleep: false),
        ]

        let night = try #require(HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).first)

        let expected: Double = 7
        #expect(night.hours == expected)
    }

    @Test func aNapIsNotPartOfTheNightButAShortWakeGapIs() throws {
        let samples = [asleep(watch, -1, 2), asleep(watch, 2.5, 7), asleep(watch, 14, 15)]

        let night = try #require(HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).first)

        let mainSleep: Double = 7.5
        #expect(night.hours == mainSleep)
    }

    @Test func usageCountsNightsPerSourceSinceADate() {
        let samples = [asleep(watch, -1, 6, day: 0), asleep(oura, -1, 6, day: 0), asleep(oura, -1, 6, day: 1),
                       asleep(oura, -1, 6, day: -10)]

        let usage = HealthSourceSelector.sleepUsage(samples, since: at(0, day: -3), calendar: calendar)

        let rows = usage.map { "\($0.source.name) \($0.count)" }
        #expect(rows == ["Oura 2", "Martin's Apple Watch 1"])
    }

    @Test func restingHeartRateTakesOneSourcePerDay() {
        let samples = [
            HealthValueSample(source: watch, date: at(8), value: 52),
            HealthValueSample(source: watch, date: at(20), value: 53),
            HealthValueSample(source: oura, date: at(7), value: 49),
            HealthValueSample(source: oura, date: at(7, day: 1), value: 50),
        ]

        let automatic = HealthSourceSelector.restingHeartRate(samples, choice: .automatic, calendar: calendar).map(\.value)
        let chosen = HealthSourceSelector.restingHeartRate(samples, choice: .source(oura.id), calendar: calendar).map(\.value)

        let expectedAutomatic: [Double] = [53, 50]
        let expectedChosen: [Double] = [49, 50]
        #expect(automatic == expectedAutomatic)
        #expect(chosen == expectedChosen)
    }

    @Test func readinessNamesARingNightButNotAWatchNight() {
        let ringNight = [SleepNight(day: day0, asleepSeconds: 7 * 3600, source: oura)]
        let watchNight = [SleepNight(day: day0, asleepSeconds: 7 * 3600, source: watch)]

        let ring = ReadinessCalculator.sleep(today: at(9), nights: ringNight, calendar: calendar).detail
        let fromWatch = ReadinessCalculator.sleep(today: at(9), nights: watchNight, calendar: calendar).detail

        #expect(ring == "Last night 7 h 0 min (source: Oura).")
        #expect(fromWatch == "Last night 7 h 0 min.")
    }

    @Test func olderSettingsUseAutomaticSources() throws {
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))

        #expect(settings.sleepSource == .automatic)
        #expect(settings.restingHeartRateSource == .automatic)

        var chosen = AppSettings()
        chosen.sleepSource = .source(oura.id)
        let roundTrip = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(chosen))
        #expect(roundTrip.sleepSource == .source("com.ouraring.oura"))
    }

    // MARK: Sleep stages (decision Z10)

    private func staged(_ source: HealthSource, _ from: Double, _ to: Double, _ stage: SleepStage) -> HealthSleepSample {
        HealthSleepSample(source: source, start: at(from), end: at(to), isAsleep: true, stage: stage)
    }

    /// The watch's staged night 23:00–05:00: core 2 h, deep 1 h, core 2 h, REM 1 h.
    private var watchNight: [HealthSleepSample] {
        [staged(watch, -1, 1, .core), staged(watch, 1, 2, .deep), staged(watch, 2, 4, .core), staged(watch, 4, 5, .rem)]
    }

    @Test func stagesComeFromTheWatchWhenTheRingSleptLonger() throws {
        let night = try #require(HealthSourceSelector.sleepNights(watchNight + [asleep(oura, -1.5, 6)], choice: .automatic,
                                                                 calendar: calendar).first)
        let ringHours: Double = 7.5
        #expect(night.hours == ringHours)
        #expect(night.source == oura)
        #expect(night.stageSource == watch)
        let stages = try #require(night.stages)
        let hour: Double = 3600
        #expect(stages.deepSeconds == hour && stages.remSeconds == hour && stages.coreSeconds == 4 * hour)
    }

    @Test func whenBothWriteStagesTheWatchsAreUsed() throws {
        let ring = [staged(oura, -1.5, 3, .core), staged(oura, 3, 6, .deep)]
        let night = try #require(HealthSourceSelector.sleepNights(watchNight + ring, choice: .automatic, calendar: calendar).first)
        #expect(night.source == oura)
        #expect(night.stageSource == watch)
    }

    @Test func aChosenSourceKeepsItsOwnStagesWhenItHasThem() throws {
        let ring = [staged(oura, -1.5, 3, .core), staged(oura, 3, 6, .deep)]
        let chosen = try #require(HealthSourceSelector.sleepNights(watchNight + ring, choice: .source(oura.id), calendar: calendar).first)
        #expect(chosen.stageSource == oura)
        let plain = try #require(HealthSourceSelector.sleepNights(watchNight + [asleep(oura, -1.5, 6)], choice: .source(oura.id),
                                                                 calendar: calendar).first)
        #expect(plain.source == oura)
        #expect(plain.stageSource == watch)
    }

    @Test func aNightOnlyTheRingRecordedTakesTheRingsStages() throws {
        let night = try #require(HealthSourceSelector.sleepNights([staged(oura, -1, 6, .core)], choice: .automatic, calendar: calendar).first)
        #expect(night.stageSource == oura)
    }

    @Test func withoutStagesANightHasNoStageSource() throws {
        let night = try #require(HealthSourceSelector.sleepNights([asleep(watch, -1, 5), asleep(oura, -1.5, 6)], choice: .automatic,
                                                                 calendar: calendar).first)
        let noStages: SleepStageBreakdown? = nil, noSource: HealthSource? = nil
        #expect(night.stages == noStages)
        #expect(night.stageSource == noSource)
    }
}
