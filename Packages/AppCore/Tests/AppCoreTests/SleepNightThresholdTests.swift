import AppCore
import Foundation
import Testing

/// How samples from Health become one night (`HealthSourceSelector`, IMPLEMENTED_READINESS.md section 3, SLEEP_STAGES.md 6.7), each
/// edge probed one second below, on and one second above: parts of a night further apart than 2 h are separate episodes; a part
/// that ends before 12:00 stays with its night; a later part joins the next night only when that night's wake-up is within 24 h;
/// two sources whose main sleep differs by 10 min or less are tied (the Apple Watch wins).
struct SleepNightThresholdTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// 2026-11-28 00:00 UTC.
    private let day0 = Date(timeIntervalSince1970: 1_795_824_000)
    private let watch = HealthSource(id: "com.apple.health.A1", name: "Martin's Apple Watch", isAppleWatch: true)
    private let ring = HealthSource(id: "com.ouraring.oura", name: "Oura", isAppleWatch: false)
    private let hour = 3600.0

    /// Seconds from `day0`.
    private func asleep(_ source: HealthSource, _ from: Double, _ to: Double) -> HealthSleepSample {
        HealthSleepSample(source: source, start: day0.addingTimeInterval(from), end: day0.addingTimeInterval(to), isAsleep: true)
    }

    private func nights(_ samples: [HealthSleepSample]) -> [SleepNight] {
        HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar)
    }

    private func hours(_ samples: [HealthSleepSample], dayOffset: Int) -> Double? {
        nights(samples).first { $0.day == day0.addingTimeInterval(Double(dayOffset) * 86_400) }?.hours
    }

    /// The watch sleeps 22:00–01:00 and again for 3 h after `gap`; the ring sleeps 5 h in one piece. Joined, the watch's main sleep
    /// is 6 h and wins; separated, its main sleep is 3 h and the ring wins.
    @Test func partsOfANightMoreThanTwoHoursApartAreSeparateEpisodes() {
        func winner(gap: Double) -> HealthSource? {
            let first = asleep(watch, -2 * hour, hour)
            let second = asleep(watch, hour + gap, 4 * hour + gap)
            return nights([first, second, asleep(ring, 0, 5 * hour)]).first { $0.day == day0 }?.source
        }
        #expect(winner(gap: 2 * hour - 1) == watch)
        #expect(winner(gap: 2 * hour) == watch, "a gap of exactly 2 h still joins")
        #expect(winner(gap: 2 * hour + 1) == ring)
    }

    @Test func nightsOfTenMinutesDifferenceAreTiedAndTheWatchWins() {
        func winner(watchSeconds: Double) -> HealthSource? {
            nights([asleep(watch, 6 * hour - watchSeconds, 6 * hour), asleep(ring, -hour, 6 * hour)]).first { $0.day == day0 }?.source
        }
        let ringSeconds = 7 * hour
        #expect(winner(watchSeconds: ringSeconds - 599) == watch)
        #expect(winner(watchSeconds: ringSeconds - 600) == watch, "10 min shorter is still a tie")
        #expect(winner(watchSeconds: ringSeconds - 601) == ring)
    }

    /// A 3-h nap from 09:00 (after a 7-h night ending at 06:00), then the next night 23:00–06:00.
    func napEnding(at end: Double) -> [HealthSleepSample] {
        [asleep(watch, -hour, 6 * hour), asleep(watch, end - 3 * hour, end), asleep(watch, 23 * hour, 30 * hour)]
    }

    @Test func aPartEndingBeforeNoonStaysWithItsNightAndALaterOneJoinsTheNextNight() {
        let before = napEnding(at: 12 * hour - 1)
        #expect(abs((hours(before, dayOffset: 0) ?? 0) - 10) < 1e-9, "ends 11:59:59: with last night")
        #expect(abs((hours(before, dayOffset: 1) ?? 0) - 7) < 1e-9)
        for end in [12 * hour, 12 * hour + 1] {
            let later = napEnding(at: end)
            #expect(abs((hours(later, dayOffset: 0) ?? 0) - 7) < 1e-9, "ends \(end / hour) h: not with last night")
            #expect(abs((hours(later, dayOffset: 1) ?? 0) - 10) < 1e-9, "it joins the next night")
        }
    }

    /// A nap ending at 12:00 counts for the next night only when that night's wake-up is within 24 h of the nap's end.
    @Test func aNapJoinsTheNextNightOnlyWithinTwentyFourHours() {
        func nextNight(wakesAt: Double) -> Double? {
            let samples = [asleep(watch, -hour, 6 * hour), asleep(watch, 9 * hour, 12 * hour), asleep(watch, 28 * hour, wakesAt)]
            return hours(samples, dayOffset: 1)
        }
        #expect(abs((nextNight(wakesAt: 36 * hour - 1) ?? 0) - (8 - 1 / hour + 3)) < 1e-9)
        #expect(abs((nextNight(wakesAt: 36 * hour) ?? 0) - 11) < 1e-9, "exactly 24 h later: counts")
        #expect(abs((nextNight(wakesAt: 36 * hour + 1) ?? 0) - (8 + 1 / hour)) < 1e-9, "24 h and a second: the nap counts nowhere")
    }
}
