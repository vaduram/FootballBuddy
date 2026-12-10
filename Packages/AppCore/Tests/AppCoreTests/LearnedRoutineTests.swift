import AppCore
import Foundation
import Testing

struct LearnedRoutineTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()
    /// Saturday 2026-11-28 12:00 UTC.
    private let now = Date(timeIntervalSince1970: 1_795_824_000 + 12 * 3600)

    /// `weeksAgo` weeks before the week of `now`, on `weekday` (1 = Sunday) at `hour`:`minute`.
    private func session(weeksAgo: Int, weekday: Int, hour: Int, minute: Int = 0, kind: SessionKind = .training,
                         minutes: Double = 85) -> RoutineSession {
        let monday = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        let dayOffset = (weekday + 5) % 7 - 7 * weeksAgo
        let day = calendar.date(byAdding: .day, value: dayOffset, to: monday)!
        let start = calendar.date(byAdding: .minute, value: hour * 60 + minute, to: day)!
        return RoutineSession(start: start, kind: kind, durationMinutes: minutes)
    }

    @Test func tuesdayAndThursdayEveningsBecomeTheSchedule() {
        var sessions: [RoutineSession] = []
        for week in 1...4 {
            sessions.append(session(weeksAgo: week, weekday: 3, hour: 17, minute: 55 + week % 2 * 10))
            sessions.append(session(weeksAgo: week, weekday: 5, hour: 18, minute: week == 2 ? 10 : 0))
        }

        let learned = RoutineLearner.teamSessions(from: sessions, now: now, calendar: calendar)

        #expect(learned.map(\.weekday) == [3, 5])
        #expect(learned.map(\.startMinutes) == [18 * 60, 18 * 60])
        #expect(learned.allSatisfy { $0.durationMinutes == 90 })
    }

    @Test func twoWeeksAreNotAHabit() {
        let sessions = [session(weeksAgo: 1, weekday: 3, hour: 18), session(weeksAgo: 2, weekday: 3, hour: 18),
                        session(weeksAgo: 3, weekday: 4, hour: 18)]

        #expect(RoutineLearner.teamSessions(from: sessions, now: now, calendar: calendar).isEmpty)
    }

    @Test func twoSessionsInOneWeekCountAsOneWeek() {
        let sessions = [session(weeksAgo: 1, weekday: 3, hour: 9), session(weeksAgo: 1, weekday: 3, hour: 10),
                        session(weeksAgo: 2, weekday: 3, hour: 9)]

        #expect(RoutineLearner.teamSessions(from: sessions, now: now, calendar: calendar).isEmpty)
    }

    @Test func matchesAndOldSessionsAreIgnored() {
        var sessions = (1...4).map { session(weeksAgo: $0, weekday: 7, hour: 10, kind: .match) }
        sessions += (7...10).map { session(weeksAgo: $0, weekday: 2, hour: 18) }

        #expect(RoutineLearner.teamSessions(from: sessions, now: now, calendar: calendar).isEmpty)
    }

    @Test func morningAndEveningOnTheSameDayAreTwoSlots() {
        var sessions: [RoutineSession] = []
        for week in 1...3 {
            sessions.append(session(weeksAgo: week, weekday: 4, hour: 7, minutes: 45))
            sessions.append(session(weeksAgo: week, weekday: 4, hour: 19))
        }

        let learned = RoutineLearner.teamSessions(from: sessions, now: now, calendar: calendar)

        #expect(learned.map(\.startMinutes) == [7 * 60, 19 * 60])
        #expect(learned.map(\.durationMinutes) == [45, 90])
    }

    @Test func aDriftingStartTimeStillFormsOneSlot() {
        let sessions = [session(weeksAgo: 1, weekday: 3, hour: 17, minute: 30), session(weeksAgo: 2, weekday: 3, hour: 18),
                        session(weeksAgo: 3, weekday: 3, hour: 18, minute: 50)]

        let learned = RoutineLearner.teamSessions(from: sessions, now: now, calendar: calendar)

        #expect(learned.map(\.startMinutes) == [18 * 60])
    }

    @Test func learningTwiceGivesAnEqualSuggestion() {
        let sessions = (1...3).map { session(weeksAgo: $0, weekday: 3, hour: 18) }

        #expect(RoutineLearner.teamSessions(from: sessions, now: now, calendar: calendar)
            == RoutineLearner.teamSessions(from: sessions, now: now, calendar: calendar))
    }

    @Test func demoLibraryHasATrainingHabit() {
        let sessions = DemoData.library(now: now, calendar: calendar)
            .map { RoutineSession(start: $0.startDate, kind: $0.kind, durationMinutes: 70) }

        let learned = RoutineLearner.teamSessions(from: sessions, now: now, calendar: calendar)

        #expect(learned.count == 1)
        #expect(learned.first?.startMinutes == 18 * 60)
    }

    // MARK: Check-in hour

    private func wake(daysAgo: Int, hour: Int, minute: Int) -> Date {
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: now))!
        return calendar.date(byAdding: .minute, value: hour * 60 + minute, to: day)!
    }

    @Test func reminderComesAfterTheUsualWakeUp() {
        let wakes = [wake(daysAgo: 1, hour: 6, minute: 40), wake(daysAgo: 2, hour: 6, minute: 35),
                     wake(daysAgo: 3, hour: 6, minute: 50), wake(daysAgo: 4, hour: 9, minute: 30),
                     wake(daysAgo: 5, hour: 6, minute: 45)]

        #expect(RoutineLearner.usualWakeMinutes(wakeTimes: wakes, now: now, calendar: calendar) == 6 * 60 + 45)
        #expect(RoutineLearner.checkInHour(wakeTimes: wakes, now: now, calendar: calendar) == 7)
    }

    @Test func lateRiserGetsTheNextHour() {
        let wakes = (1...6).map { wake(daysAgo: $0, hour: 7, minute: 25) }

        #expect(RoutineLearner.checkInHour(wakeTimes: wakes, now: now, calendar: calendar) == 8)
    }

    /// 07:10 + 15 min is 07:25, which rounded to the nearest hour gave 07:00: before the wake-up.
    @Test func reminderNeverComesBeforeTheUsualWakeUp() {
        for (minute, hour) in [(1, 8), (10, 8), (44, 8), (45, 7), (59, 9)] {
            let wakes = (1...6).map { wake(daysAgo: $0, hour: 6 + (minute == 45 ? 0 : 1), minute: minute) }
            let usual = RoutineLearner.usualWakeMinutes(wakeTimes: wakes, now: now, calendar: calendar) ?? 0
            let result = RoutineLearner.checkInHour(wakeTimes: wakes, now: now, calendar: calendar) ?? 0
            #expect(result * 60 >= usual, "\(usual)")
            #expect(result == hour, "\(usual)")
        }
    }

    @Test func fewOrOddWakeUpsGiveNoHour() {
        let few = (1...4).map { wake(daysAgo: $0, hour: 7, minute: 0) }
        let nightShift = (1...7).map { wake(daysAgo: $0, hour: 14, minute: 30) }
        let old = (20...27).map { wake(daysAgo: $0, hour: 7, minute: 0) }

        #expect(RoutineLearner.checkInHour(wakeTimes: few, now: now, calendar: calendar) == nil)
        #expect(RoutineLearner.checkInHour(wakeTimes: nightShift, now: now, calendar: calendar) == nil)
        #expect(RoutineLearner.checkInHour(wakeTimes: old, now: now, calendar: calendar) == nil)
    }

    @Test func reminderHourStaysInTheOfferedRange() {
        let early = (1...6).map { wake(daysAgo: $0, hour: 3, minute: 30) }
        let late = (1...6).map { wake(daysAgo: $0, hour: 12, minute: 50) }

        #expect(RoutineLearner.checkInHour(wakeTimes: early, now: now, calendar: calendar) == 5)
        #expect(RoutineLearner.checkInHour(wakeTimes: late, now: now, calendar: calendar) == 11)
    }

    @Test func wakeTimesFollowTheSourceTheNightUses() {
        let watch = HealthSource(id: "com.apple.health.A1", name: "Apple Watch", isAppleWatch: true)
        let ring = HealthSource(id: "com.ouraring.oura", name: "Oura", isAppleWatch: false)
        let day = calendar.startOfDay(for: now)
        func asleep(_ source: HealthSource, _ from: Double, _ to: Double) -> HealthSleepSample {
            HealthSleepSample(source: source, start: day.addingTimeInterval(from * 3600), end: day.addingTimeInterval(to * 3600),
                              isAsleep: true)
        }
        // The ring has the longer night; a nap in the afternoon is a separate episode.
        let samples = [asleep(watch, -1, 5), asleep(ring, -1.5, 6.5), asleep(ring, 14, 15)]

        let automatic = HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).compactMap(\.endedAt)
        let chosenWatch = HealthSourceSelector.sleepNights(samples, choice: .source(watch.id), calendar: calendar).compactMap(\.endedAt)

        #expect(automatic == [day.addingTimeInterval(6.5 * 3600)])
        #expect(chosenWatch == [day.addingTimeInterval(5 * 3600)])
    }

    // MARK: Defaults from the phone and Health

    @Test func countryComesFromThePhoneRegion() {
        #expect(AppSettings.defaultCountry(regionIdentifier: "CZ") == "CZ")
        #expect(AppSettings.defaultCountry(regionIdentifier: "de") == "DE")
        #expect(AppSettings.defaultCountry(regionIdentifier: "001") == nil)
        #expect(AppSettings.defaultCountry(regionIdentifier: nil) == nil)
    }

    @Test func healthBirthYearMustBePlausible() {
        #expect(AppSettings.birthYear(fromHealthYear: 1995, currentYear: 2026) == 1995)
        #expect(AppSettings.birthYear(fromHealthYear: 1900, currentYear: 2026) == nil)
        #expect(AppSettings.birthYear(fromHealthYear: 2025, currentYear: 2026) == nil)
        #expect(AppSettings.birthYear(fromHealthYear: nil, currentYear: 2026) == nil)
    }

    // MARK: Max heart rate learned automatically

    @Test func automaticMaximumStartsFromAgeAndOnlyGoesUp() {
        var settings = AppSettings()
        settings.birthYear = 1996
        let estimate = 208 - 0.7 * 30

        #expect(settings.maxHeartRateSource == .automatic)
        #expect(isClose(settings.maxHeartRate(currentYear: 2026, measured: nil), estimate))
        #expect(isClose(settings.maxHeartRate(currentYear: 2026, measured: 176), estimate))
        #expect(settings.maxHeartRate(currentYear: 2026, measured: 197) == 197)
    }

    @Test func automaticWithoutBirthYearUsesTheFallback() {
        let settings = AppSettings()

        #expect(settings.maxHeartRate(currentYear: 2026, measured: 0) == AppSettings.fallbackMaxHeartRate)
        #expect(settings.maxHeartRate(currentYear: 2026, measured: 201) == 201)
    }

    @Test func newSettingsSurviveARoundTrip() throws {
        var settings = AppSettings()
        settings.checkInHourChosen = true
        settings.learnedScheduleDismissed = true
        settings.recordingSharingConsent = Date(timeIntervalSince1970: 1_795_824_000)

        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))

        #expect(decoded == settings)
        #expect(decoded.maxHeartRateSource == .automatic)
    }

    // MARK: HRV auto start

    @Test func hrvCountdownStartsTheMeasurementAfterTenSeconds() {
        var auto = HRVAutoStart(measuredToday: false)

        let started = auto.strapConnected()
        let countdown = auto.remaining
        var ticks: [Bool] = []
        for _ in 0..<HRVAutoStart.countdownSeconds { ticks.append(auto.tick()) }
        let again = auto.strapConnected()

        #expect(started)
        #expect(countdown == HRVAutoStart.countdownSeconds)
        #expect(ticks == Array(repeating: false, count: HRVAutoStart.countdownSeconds - 1) + [true])
        #expect(auto.remaining == nil)
        #expect(!again)
    }

    @Test func cancelledCountdownDoesNotComeBack() {
        var auto = HRVAutoStart(measuredToday: false)
        _ = auto.strapConnected()

        auto.cancel()
        let tick = auto.tick()
        let again = auto.strapConnected()

        #expect(!tick)
        #expect(!again)
    }

    @Test func strapDropOutPausesUntilItReconnects() {
        var auto = HRVAutoStart(measuredToday: false)
        _ = auto.strapConnected()
        _ = auto.tick()

        auto.strapLost()
        let tick = auto.tick()
        let again = auto.strapConnected()

        #expect(!tick)
        #expect(again)
        #expect(auto.remaining == HRVAutoStart.countdownSeconds)
    }

    @Test func noCountdownWhenTodayIsMeasured() {
        var auto = HRVAutoStart(measuredToday: true)

        let started = auto.strapConnected()

        #expect(!started)
        #expect(auto.remaining == nil)
    }
}
