import AppCore
import Foundation
import Testing

/// A night's sleep is everything one source slept in the 24 hours up to the wake-up, naps included.
struct SleepNapTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// 2026-11-28 00:00 UTC.
    private let day0 = Date(timeIntervalSince1970: 1_795_824_000)
    private let watch = HealthSource(id: "com.apple.health.A1", name: "Martin's Apple Watch", isAppleWatch: true)
    private let oura = HealthSource(id: "com.ouraring.oura", name: "Oura", isAppleWatch: false)

    private func asleep(_ source: HealthSource, _ from: Double, _ to: Double, day: Int = 0) -> HealthSleepSample {
        HealthSleepSample(source: source, start: day0.addingTimeInterval(Double(day) * 86_400 + from * 3600),
                          end: day0.addingTimeInterval(Double(day) * 86_400 + to * 3600), isAsleep: true)
    }

    private func nights(_ samples: [HealthSleepSample]) -> [Date: Double] {
        Dictionary(uniqueKeysWithValues: HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar)
            .map { ($0.day, $0.hours) })
    }

    private func day(_ offset: Int) -> Date { day0.addingTimeInterval(Double(offset) * 86_400) }

    @Test func yesterdaysAfternoonNapCountsTowardsLastNight() throws {
        let samples = [
            asleep(watch, -1, 6, day: -1),      // the night before: 7 h, ends yesterday 06:00
            asleep(watch, 14, 15, day: -1),     // yesterday's nap: 1 h
            asleep(watch, 23, 30, day: -1),     // last night: 23:00 to 06:00 today, 7 h
        ]
        let byDay = nights(samples)
        let lastNight = try #require(byDay[day(0)])
        let nightBefore = try #require(byDay[day(-1)])
        #expect(isClose(lastNight, 8))
        #expect(isClose(nightBefore, 7))
    }

    @Test func aSplitNightCountsBothParts() throws {
        // 22:00–01:00, awake three hours, 04:00–07:00.
        let night = try #require(nights([asleep(watch, -2, 1), asleep(watch, 4, 7)])[day(0)])
        #expect(isClose(night, 6))
    }

    /// The wake-up and the stage window come from the whole night, not from the first of two equally long parts.
    @Test func aSplitNightWakesAtTheEndOfItsLastPartAndStagesBothParts() throws {
        func staged(_ from: Double, _ to: Double, _ stage: SleepStage) -> HealthSleepSample {
            HealthSleepSample(source: watch, start: day0.addingTimeInterval(from * 3600), end: day0.addingTimeInterval(to * 3600),
                              isAsleep: true, stage: stage)
        }
        let samples = [staged(-2, 1, .core), staged(4, 5, .core), staged(5, 7, .rem)]
        let night = try #require(HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).first)
        #expect(night.day == day(0))
        #expect(night.endedAt == day0.addingTimeInterval(7 * 3600))
        let stages = try #require(night.stages)
        let hour: Double = 3600
        #expect(stages.coreSeconds == 4 * hour && stages.remSeconds == 2 * hour)
    }

    /// An afternoon nap of the day before is part of the night's sleep time, but not of its span.
    @Test func anAfternoonNapDoesNotMoveTheWakeUpOrTheStageWindow() throws {
        let samples = [asleep(watch, -1, 6, day: -1), asleep(watch, 14, 15, day: -1), asleep(watch, 23, 30, day: -1)]
        let night = try #require(HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar)
            .first { $0.day == day(0) })
        #expect(isClose(night.hours, 8))
        #expect(night.endedAt == day0.addingTimeInterval(6 * 3600))
    }

    @Test func anEpisodeCountsTowardsOneNightOnly() throws {
        // Woke at 09:00 yesterday, at 06:00 today: yesterday's night must not slip into today's 24 hours.
        let byDay = nights([asleep(watch, 1, 9, day: -1), asleep(watch, -1, 6)])
        let today = try #require(byDay[day(0)])
        let yesterday = try #require(byDay[day(-1)])
        #expect(isClose(today, 7))
        #expect(isClose(yesterday, 8))
    }

    /// 25 Oct 2026 lasts 25 hours in Prague: noon is still 12:00 on the clock.
    @Test func aMorningNapBeforeNoonStaysWithItsNightOnTheAutumnClockChange() throws {
        var prague = Calendar(identifier: .gregorian)
        prague.timeZone = TimeZone(identifier: "Europe/Prague")!
        func at(_ day: Int, _ hour: Int, _ minute: Int = 0) throws -> Date {
            try #require(prague.date(from: DateComponents(year: 2026, month: 10, day: day, hour: hour, minute: minute)))
        }
        let samples = [
            HealthSleepSample(source: watch, start: try at(24, 23), end: try at(25, 6), isAsleep: true),
            HealthSleepSample(source: watch, start: try at(25, 10, 30), end: try at(25, 11, 30), isAsleep: true),
            HealthSleepSample(source: watch, start: try at(25, 23), end: try at(26, 6), isAsleep: true),
        ]
        let byDay = Dictionary(uniqueKeysWithValues: HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: prague)
            .map { ($0.day, $0.hours) })
        let sunday = try #require(byDay[prague.startOfDay(for: try at(25, 12))])
        let monday = try #require(byDay[prague.startOfDay(for: try at(26, 12))])
        // 23:00 summer time to 06:00 winter time is 8 hours, plus the hour's nap.
        #expect(isClose(sunday, 9))
        #expect(isClose(monday, 7))
    }

    @Test func aMorningNapAfterTheNightIsPartOfIt() throws {
        let night = try #require(nights([asleep(watch, -1, 6), asleep(watch, 9, 10)])[day(0)])
        #expect(isClose(night, 8))
    }

    @Test func theSourceIsStillPickedByItsMainSleep() throws {
        // The watch's night is shorter but it adds a 2 h nap; the ring's longer night still wins.
        let samples = [asleep(watch, 14, 16, day: -1), asleep(watch, -1, 6), asleep(oura, -1.5, 6)]
        let night = try #require(HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).last)
        #expect(night.source == oura)
        #expect(isClose(night.hours, 7.5))
    }

    @Test func aNapLiftsAShortNightOverTheSleepSign() {
        let samples = [asleep(watch, -1, 6.5, day: -1), asleep(watch, 14, 15, day: -1), asleep(watch, 0, 6.5)]
        let nights = HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar)
        let sign = ReadinessCalculator.sleep(today: day(0).addingTimeInterval(9 * 3600), nights: nights, calendar: calendar)
        #expect(sign.status == .normal)
    }
}
