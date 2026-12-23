@testable import AppCore
import Foundation
import Testing

struct BloodOxygenTests {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        return calendar
    }()

    static let watch = HealthSource(id: "watch", name: "Apple Watch", isAppleWatch: true)

    static func date(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    static func sample(_ date: Date, _ percent: Double) -> HealthValueSample {
        HealthValueSample(source: watch, date: date, value: percent)
    }

    /// Asleep from 23:00 of the evening before until 7:00 of `day`.
    static func night(_ month: Int, _ day: Int) -> SleepNight {
        var night = SleepNight(day: calendar.startOfDay(for: date(month, day, 12)), asleepSeconds: 7.5 * 3600,
                               endedAt: date(month, day, 7))
        night.startedAt = date(month, day, 7).addingTimeInterval(-8 * 3600)
        return night
    }

    static func report(_ samples: [HealthValueSample], nights: [SleepNight] = [], now: Date) -> BloodOxygenReport {
        BloodOxygen.report(samples: samples, nights: nights, now: now, calendar: calendar)
    }

    @Test func nothingMeasured() {
        let report = Self.report([], nights: [Self.night(5, 20)], now: Self.date(5, 20, 12))
        let empty = BloodOxygenReport(latest: nil, today: [], usual: nil, lastNight: nil)
        #expect(report == empty)
        #expect(report.isEmpty)
        #expect(!report.offersSteps)
    }

    @Test func onlyNightReadingsGiveTheNightAverageAndNoLatest() {
        let samples = [Self.sample(Self.date(5, 19, 23, 30), 95), Self.sample(Self.date(5, 20, 3), 97)]
        let report = Self.report(samples, nights: [Self.night(5, 20)], now: Self.date(5, 20, 12))
        let average = 96.0
        #expect(report.latest == nil)
        #expect(report.today.isEmpty)
        #expect(report.lastNight == average)
        #expect(!report.isEmpty)
    }

    @Test func theLatestIsTheNewestOutsideSleep() {
        let samples = [Self.sample(Self.date(5, 20, 9), 98), Self.sample(Self.date(5, 20, 3), 92),
                       Self.sample(Self.date(5, 20, 7), 94), Self.sample(Self.date(5, 19, 18), 99)]
        let report = Self.report(samples, nights: [Self.night(5, 20)], now: Self.date(5, 20, 12))
        let latest = BloodOxygenReading(date: Self.date(5, 20, 9), percent: 98)
        #expect(report.latest == latest)
        // The wake-up itself is awake.
        #expect(report.today.map(\.percent) == [94, 98])
    }

    @Test func impossibleAndFutureValuesAreLeftOut() {
        let samples = [Self.sample(Self.date(5, 20, 8), 101), Self.sample(Self.date(5, 20, 9), 0),
                       Self.sample(Self.date(5, 20, 10), .nan), Self.sample(Self.date(5, 20, 11), 49),
                       Self.sample(Self.date(5, 20, 13), 97)]
        #expect(Self.report(samples, now: Self.date(5, 20, 12)).isEmpty)
    }

    @Test func theUsualRangeNeedsSevenDaysNotSevenReadings() {
        let six = (10..<16).map { Self.sample(Self.date(5, $0, 12), 97) }
        let many = six + (0..<10).map { Self.sample(Self.date(5, 15, 13, $0), 97) }
        #expect(Self.report(many, now: Self.date(5, 20, 12)).usual == nil)

        let seven = six + [Self.sample(Self.date(5, 16, 12), 97)]
        let steady = 96.5...97.5
        #expect(Self.report(seven, now: Self.date(5, 20, 12)).usual == steady)
    }

    @Test func theUsualRangeStopsAtHundredAndAt42Days() {
        let high = (10..<17).map { Self.sample(Self.date(5, $0, 12), 100) }
        let range = 99.5...100.0
        #expect(Self.report(high, now: Self.date(5, 20, 12)).usual == range)

        // 8 April is the 43rd day back from 20 May, 9 April the 42nd.
        let old = Self.sample(Self.date(4, 8, 23, 59), 97)
        let six = (10..<16).map { Self.sample(Self.date(5, $0, 12), 97) }
        #expect(Self.report(six + [old], now: Self.date(5, 20, 12)).usual == nil)
        let inside = Self.sample(Self.date(4, 9, 0, 0), 97)
        #expect(Self.report(six + [inside], now: Self.date(5, 20, 12)).usual != nil)
    }

    @Test func todayStartsAtMidnightAlsoWhenTheClockChanges() {
        // Prague moves to summer time on 29 March 2026: that day has 23 hours.
        let samples = [Self.sample(Self.date(3, 28, 23, 59), 96), Self.sample(Self.date(3, 29, 0, 0), 97),
                       Self.sample(Self.date(3, 29, 23, 30), 98)]
        let report = Self.report(samples, now: Self.date(3, 29, 23, 45))
        #expect(report.today.map(\.percent) == [97, 98])
    }

    @Test func lowIsUnder95AsShownAndOnlyTodayOffersTheSteps() {
        let now = Self.date(5, 20, 12)
        #expect(Self.report([Self.sample(Self.date(5, 20, 9), 94)], now: now).offersSteps)
        // Shown as 95 %.
        #expect(!Self.report([Self.sample(Self.date(5, 20, 9), 94.6)], now: now).offersSteps)
        #expect(!Self.report([Self.sample(Self.date(5, 19, 18), 92)], now: now).offersSteps)
    }

    @Test func lowIsAlsoUnderTheUsualRange() {
        let usual = (10..<17).map { Self.sample(Self.date(5, $0, 12), 99) }
        let now = Self.date(5, 20, 12)
        #expect(Self.report(usual + [Self.sample(Self.date(5, 20, 9), 97)], now: now).offersSteps)
        #expect(!Self.report([Self.sample(Self.date(5, 20, 9), 97)], now: now).offersSteps)
    }

    @Test func aReadingSoonAfterALowOneIsPairedWithIt() {
        let low = Self.sample(Self.date(5, 20, 9), 93)
        let report = Self.report([low, Self.sample(Self.date(5, 20, 9, 6), 97)], now: Self.date(5, 20, 12))
        let pair = BloodOxygenFollowUp(before: BloodOxygenReading(date: Self.date(5, 20, 9), percent: 93),
                                       after: BloodOxygenReading(date: Self.date(5, 20, 9, 6), percent: 97))
        let minutes = 6
        #expect(report.followUp == pair)
        #expect(report.followUp?.minutesBetween == minutes)
        #expect(!report.offersSteps)
    }

    @Test func thePairNeedsALowReadingWithinHalfAnHourBefore() {
        let now = Self.date(5, 20, 12)
        let low = Self.sample(Self.date(5, 20, 9), 93)
        #expect(Self.report([low, Self.sample(Self.date(5, 20, 9, 30), 97)], now: now).followUp != nil)
        #expect(Self.report([low, Self.sample(Self.date(5, 20, 9, 31), 97)], now: now).followUp == nil)
        #expect(Self.report([Self.sample(Self.date(5, 20, 9), 97), Self.sample(Self.date(5, 20, 9, 6), 98)], now: now).followUp == nil)
        // Still low: paired, and the steps stay.
        let still = Self.report([low, Self.sample(Self.date(5, 20, 9, 6), 94)], now: now)
        #expect(still.followUp != nil)
        #expect(still.offersSteps)
        // Only a reading of today gets a pair.
        let yesterday = [Self.sample(Self.date(5, 19, 18), 93), Self.sample(Self.date(5, 19, 18, 5), 97)]
        #expect(Self.report(yesterday, now: now).followUp == nil)
    }

    @Test func theShortBreathingSetTakesThreeMinutes() {
        let three = 3
        #expect(MobilityCatalog.set(MobilitySetKey(.breathing, .short)).plannedMinutes == three)
    }

    @Test func theMatchRowShowsUntilTheKickoff() {
        let match = AppCore.Fixture(id: "m", kickoff: Self.date(5, 20, 15), opponent: "A", isHome: true, competition: "L")
        #expect(BloodOxygen.matchAhead(fixtures: [match], now: Self.date(5, 20, 14, 59), calendar: Self.calendar))
        #expect(!BloodOxygen.matchAhead(fixtures: [match], now: Self.date(5, 20, 15), calendar: Self.calendar))
        #expect(!BloodOxygen.matchAhead(fixtures: [match], now: Self.date(5, 19, 20), calendar: Self.calendar))
    }
}
