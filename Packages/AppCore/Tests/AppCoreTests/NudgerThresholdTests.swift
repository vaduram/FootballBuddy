@testable import AppCore
import Foundation
import Testing

// Edge tests for the guided-run nudgers and the warm-up reminder time, each one step below, on and one step above (#507).
// WORKOUTS.md 5.2 (heart rate), 5.4 (pace), 5.5 (heart-rate rest); every number there is a design choice (D).
//
// | Threshold                                              | Code                                        |
// |--------------------------------------------------------|---------------------------------------------|
// | pace tap: speed more than 0.5 km/h past the band       | `PaceNudger.marginKmh`                      |
// | pace tap: speed of at least 4 km/h (a stop is no tap)  | `PaceNudger.stoppedKmh`                     |
// | pace tap: held 30 s, from 30 s into the block, until 10 s before its end | `holdSeconds`, `settleSeconds`, `quietEndSeconds` |
// | pace tap: same direction again after 60 s              | `PaceNudger.repeatSeconds`                  |
// | pace taps only in blocks of 60 s or more               | `PaceNudger.minimumBlockSeconds`            |
// | steady speed: chords cover at least 60 % of 15 s       | `PaceGuide.steadyCoverage`                  |
// | heart-rate tap: more than 3 bpm past the band, held 15 s, same direction again after 180 s | `GuidedNudger` |
// | heart-rate rest ends: 5 s at or under target, from 5 s before the shortest rest, before the longest | `HeartRateRestMonitor` |
// | warm-up reminder only while ahead (date > now); the week's dose is 2 days | `FIFA11Plus.reminders`, `sessionsPerWeek` |
// Already probed elsewhere: the block-length rule for heart-rate taps (GuidedWorkoutTests.settleSeconds 179/180/599/600), the
// 60 s without GPS (PaceFallbackTests), 15 hard-HR minutes (HardDayThresholdTests), the evening reminder at 09:00 / 09:01
// (WarmUpEveningReminderTests.nineOClockIsTheLatestEarlyStart).
struct PaceNudgerThresholdTests {
    /// 9 km/h: the band is 8.5–9.5.
    let target = 9.0...9.0

    /// The tap a speed held since `now = 1000` gets `held` seconds later, `elapsed` seconds into a block of `block` seconds.
    func cue(_ speed: Double, held: Double = 30, elapsed: Double = 100, block: Int = 600) -> PaceCue? {
        var nudger = PaceNudger()
        _ = nudger.check(speed, target: target, elapsedInBlock: elapsed, blockSeconds: block, now: 1000)
        return nudger.check(speed, target: target, elapsedInBlock: elapsed, blockSeconds: block, now: 1000 + held)?.cue
    }

    @Test func offPaceMeansMoreThanHalfAKmhPastTheBand() {
        #expect(cue(8.01) == nil)
        #expect(cue(8.0) == nil, "exactly the margin past the band")
        #expect(cue(7.99) == .speedUp)
        #expect(cue(9.99) == nil)
        #expect(cue(10.0) == nil)
        #expect(cue(10.01) == .slowDown)
    }

    @Test func aSpeedUnderFourKmhIsAStopNotAPaceError() {
        #expect(cue(3.99) == nil)
        #expect(cue(4.0) == .speedUp)
        #expect(cue(4.01) == .speedUp)
    }

    @Test func theExcursionIsHeldForTwentySeconds() {
        #expect(cue(7, held: 19.9) == nil)
        #expect(cue(7, held: 20) == .speedUp)
        #expect(cue(7, held: 20.1) == .speedUp)
    }

    @Test func noTapBeforeThirtySecondsIntoTheBlockOrInItsLastTenSeconds() {
        #expect(cue(7, elapsed: 29.9) == nil)
        #expect(cue(7, elapsed: 30) == .speedUp)
        #expect(cue(7, elapsed: 290, block: 300) == .speedUp, "10 s before the end")
        #expect(cue(7, elapsed: 290.1, block: 300) == nil)
    }

    @Test func theSameDirectionAgainNeedsSixtySeconds() {
        var nudger = PaceNudger()
        func check(_ now: Double) -> PaceCue? {
            nudger.check(7, target: target, elapsedInBlock: 100, blockSeconds: 600, now: now)?.cue
        }
        _ = check(1000)
        #expect(check(1020) == .speedUp)
        #expect(check(1079.9) == nil)
        #expect(check(1080) == .speedUp)
    }

    @Test func onlyBlocksOfAMinuteOrMoreGetTaps() {
        #expect(!PaceNudger.guides(blockSeconds: 59))
        #expect(PaceNudger.guides(blockSeconds: 60))
        #expect(PaceNudger.guides(blockSeconds: 61))
        #expect(!PaceNudger.guides(blockSeconds: nil))
        #expect(cue(7, elapsed: 40, block: 59) == nil)
        #expect(cue(7, elapsed: 40, block: 60) == .speedUp)
    }

    /// Fixes every 3 s along a line at 3 m/s: three chords cover 9 s, and the window of 15 s reaches back to `now - 15`.
    func steadySpeed(now: Double) -> Double? {
        let metersPerDegree = 111_319.49
        let fixes = (0...3).map { LocationSample(time: Double($0) * 3, coordinate: GeoCoordinate(latitude: 0, longitude: Double($0) * 9 / metersPerDegree)) }
        return PaceGuide.steadySpeedKmh(fixes, now: now)
    }

    @Test func aSteadySpeedNeedsChordsOverSixtyPercentOfTheWindow() {
        #expect(steadySpeed(now: 14.9) != nil, "9.0 s of 15 s")
        #expect(steadySpeed(now: 15.0) != nil, "9.0 s of 15 s: exactly 60 %")
        #expect(steadySpeed(now: 15.1) == nil, "8.9 s of 15 s")
    }
}

struct GuidedNudgerThresholdTests {
    /// 171–181 bpm in a bout of 240 s: judged from 120 s on.
    let target = 171...181

    func tap(_ bpm: Double, held: Double = 15, elapsed: Double = 130) -> GuidedHeartStatus? {
        var nudger = GuidedNudger()
        _ = nudger.check(bpm, target: target, elapsedInBlock: elapsed, blockSeconds: 240, now: 1000)
        return nudger.check(bpm, target: target, elapsedInBlock: elapsed, blockSeconds: 240, now: 1000 + held)?.status
    }

    @Test func offTheBandMeansMoreThanThreeBpmPastIt() {
        #expect(tap(168.1) == nil)
        #expect(tap(168.0) == nil, "exactly the margin under the band")
        #expect(tap(167.9) == .below)
        #expect(tap(183.9) == nil)
        #expect(tap(184.0) == nil)
        #expect(tap(184.1) == .above)
    }

    @Test func theExcursionIsHeldForFifteenSeconds() {
        #expect(tap(190, held: 14.9) == nil)
        #expect(tap(190, held: 15) == .above)
    }

    @Test func noTapBeforeTheBoutIsJudgedAtTwoMinutes() {
        #expect(tap(190, elapsed: 119.9) == nil)
        #expect(tap(190, elapsed: 120) == .above)
    }

    @Test func theSameDirectionAgainNeedsOneMinute() {
        var nudger = GuidedNudger()
        func check(_ now: Double) -> GuidedHeartStatus? {
            nudger.check(190, target: target, elapsedInBlock: 130, blockSeconds: 240, now: now)?.status
        }
        _ = check(1000)
        #expect(check(1015) == .above)
        #expect(check(1074.9) == nil)
        #expect(check(1075) == .above)
    }
}

struct HeartRateRestMonitorThresholdTests {
    let rest = HeartRateRest(targetBpm: 120, minSeconds: 60, maxSeconds: 180, plannedSeconds: 90)

    @Test func theHeartRateMustStayAtOrUnderTheTargetForFiveSeconds() {
        func end(at elapsed: Double, bpm: Double = 120) -> Double? {
            var monitor = HeartRateRestMonitor()
            _ = monitor.check(bpm, rest: rest, elapsedInBlock: 70)
            return monitor.check(bpm, rest: rest, elapsedInBlock: elapsed)
        }
        #expect(end(at: 74.9) == nil)
        #expect(end(at: 75) == 80, "5 s at the target, then the countdown")
        #expect(end(at: 75, bpm: 121) == nil, "one bpm above the target is not at it")
    }

    @Test func theRepNeverStartsBeforeTheShortestRestMinusTheCountdown() {
        var monitor = HeartRateRestMonitor()
        _ = monitor.check(100, rest: rest, elapsedInBlock: 40)
        #expect(monitor.check(100, rest: rest, elapsedInBlock: 54.9) == nil)
        #expect(monitor.check(100, rest: rest, elapsedInBlock: 55) == 60)
    }

    @Test func theNewEndMustBeEarlierThanTheLongestRest() {
        func end(at elapsed: Double) -> Double? {
            var monitor = HeartRateRestMonitor()
            _ = monitor.check(100, rest: rest, elapsedInBlock: 160)
            return monitor.check(100, rest: rest, elapsedInBlock: elapsed)
        }
        #expect(end(at: 174.9) != nil, "ends at 179.9")
        #expect(end(at: 175) == nil, "would end at 180, the longest rest, which ends it anyway")
    }

    @Test func withoutAHeartRateThePlannedRestMinusTheCountdownDecides() {
        func end(at elapsed: Double) -> Double? {
            var monitor = HeartRateRestMonitor()
            return monitor.check(nil, rest: rest, elapsedInBlock: elapsed)
        }
        #expect(end(at: 84.9) == nil)
        #expect(end(at: 85) == 90)
    }
}

struct WarmUpReminderThresholdTests {
    let calendar = AdviceWorld.prague

    func at(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute, second: second))!
    }

    func reminders(_ schedule: WeeklySchedule, now: Date, completions: [Date] = []) -> [Date] {
        FIFA11Plus.warmUpReminders(now: now, schedule: schedule, defaultHour: 9, completions: completions, matchDays: [], teamDays: [],
                                   calendar: calendar, horizonDays: 7).map(\.date)
    }

    /// Wednesday 08:00: the reminder goes at 20:00 on Tuesday 1 December.
    let wednesdayMorning = WeeklySchedule(sessions: [TeamSession(weekday: 4, startMinutes: 480)])

    @Test func aReminderGoesOnlyWhileItIsStillAhead() {
        #expect(reminders(wednesdayMorning, now: at(12, 1, 19, 59, 59)) == [at(12, 1, 20)])
        #expect(reminders(wednesdayMorning, now: at(12, 1, 20)).isEmpty, "now is not ahead")
        #expect(reminders(wednesdayMorning, now: at(12, 1, 20, 0, 1)).isEmpty)
    }

    /// Thursday 18:00 training; this week's warm-ups were on Monday and Tuesday.
    @Test func theWeeksDoseIsTwoWarmUpDays() {
        let thursday = WeeklySchedule(sessions: [TeamSession(weekday: 5, startMinutes: 1080)])
        let now = at(12, 2, 12)
        let oneDay = [at(11, 30, 18), at(11, 30, 19)]
        let twoDays = [at(11, 30, 18), at(12, 1, 18)]
        #expect(reminders(thursday, now: now, completions: oneDay) == [at(12, 3, 16)], "two on one day are one warm-up")
        #expect(reminders(thursday, now: now, completions: twoDays).isEmpty, "two days: the week is done")
        #expect(reminders(thursday, now: now, completions: [at(11, 29, 18)]) == [at(12, 3, 16)], "Sunday belongs to last week")
    }
}
