@testable import AppCore
import Foundation
import Testing

struct ReminderEngagementTests {
    static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()

    /// 7 September 2026 is a Monday.
    func at(_ day: Int, _ hour: Int = 8, month: Int = 9) -> Date {
        Self.utc.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    /// A check-in reminder for each of `days`, at 22:00, which came and was left alone, but for the days in `opened`.
    func thinnable(_ days: [Int], opened: Set<Int> = []) -> ReminderEngagement {
        var e = ReminderEngagement()
        for day in days {
            let fires = at(day, 22)
            let id = PhoneReminder.identifier(PhoneReminder.checkInOneOffPrefix, at: fires)
            e.addPending(.checkIn, identifier: id, fires: fires)
            if opened.contains(day) { e.acted(identifier: id, firedAt: fires, now: fires) }
        }
        e.settle(now: at(days.max()! + 1, 6), calendar: Self.utc)
        return e
    }

    // MARK: Thinning

    @Test func twoIgnoredRemindersChangeNothing() {
        let e = thinnable([7, 8])
        #expect(e.ignoredInARow(.checkIn) == 2)
        #expect(!e.isThinned(.checkIn))
        let candidates = (9...12).map { at($0, 22) }
        #expect(e.thinned(.checkIn, candidates) == candidates)
    }

    @Test func threeIgnoredRemindersHalveTheRate() {
        let e = thinnable([7, 8, 9])
        #expect(e.isThinned(.checkIn))
        let candidates = (10...17).map { at($0, 22) }
        // The last one was sent on the 9th: the next comes after twice the daily interval, then again after twice.
        #expect(e.thinned(.checkIn, candidates) == [at(11, 22), at(13, 22), at(15, 22), at(17, 22)])
    }

    @Test func thinningNeverAddsAReminderOrMovesOneEarlier() {
        let e = thinnable([7, 8, 9])
        let candidates = (10...30).map { at($0 % 28 + 1, 22, month: 9 + $0 / 28) }.sorted()
        let kept = e.thinned(.checkIn, candidates)
        #expect(Set(kept).isSubset(of: Set(candidates)))
        #expect(kept.count <= candidates.count / 2 + 1)
        for pair in zip(kept, kept.dropFirst()) {
            #expect(pair.1.timeIntervalSince(pair.0) >= 2 * 86_400 - ReminderEngagement.slack)
        }
    }

    @Test func aDaylightSavingHourDoesNotCostAReminder() {
        var prague = Calendar(identifier: .gregorian)
        prague.timeZone = TimeZone(identifier: "Europe/Prague")!
        var e = ReminderEngagement()
        // 29 March 2026: the clocks go forward, so two days after 22:00 on the 27th is 47 hours on, not 48.
        for day in [25, 26, 27] {
            let fires = prague.date(from: DateComponents(year: 2026, month: 3, day: day, hour: 22))!
            e.addPending(.checkIn, identifier: "morning-check-in-\(day)", fires: fires)
        }
        e.settle(now: prague.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 6))!, calendar: prague)
        #expect(e.isThinned(.checkIn))
        let next = prague.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 22))!
        let after = prague.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 22))!
        #expect(e.thinned(.checkIn, [after, next]) == [next])
    }

    @Test func openingOneReminderBringsTheOldRateBack() {
        var e = thinnable([7, 8, 9])
        #expect(e.isThinned(.checkIn))
        let fires = at(11, 22)
        let id = PhoneReminder.identifier(PhoneReminder.checkInOneOffPrefix, at: fires)
        e.addPending(.checkIn, identifier: id, fires: fires)
        e.acted(identifier: id, firedAt: fires, now: fires.addingTimeInterval(60))
        #expect(e.ignoredInARow(.checkIn) == 0)
        #expect(!e.isThinned(.checkIn))
        let candidates = (12...14).map { at($0, 22) }
        #expect(e.thinned(.checkIn, candidates) == candidates)
    }

    @Test func aTapOnAReminderSettledAsIgnoredStillCounts() {
        var e = thinnable([7, 8, 9])
        let fires = at(9, 22)
        let id = PhoneReminder.identifier(PhoneReminder.checkInOneOffPrefix, at: fires)
        e.acted(identifier: id, firedAt: fires, now: at(10, 7))
        #expect(e.ignoredInARow(.checkIn) == 0)
        #expect(e.sent.filter { $0.identifier == id }.count == 1)
    }

    @Test func eachKindThinsOnItsOwn() {
        var e = thinnable([7, 8, 9])
        let fires = at(10, 18)
        let id = PhoneReminder.identifier(PhoneReminder.weeklyReviewPrefix, at: fires)
        e.addPending(.weeklyReview, identifier: id, fires: fires)
        e.settle(now: at(11, 8), calendar: Self.utc)
        #expect(e.thinnedKinds == [.checkIn])
        #expect(e.thinned(.weeklyReview, [at(17, 18)]) == [at(17, 18)])
    }

    @Test func aWeeklyKindWaitsTwoWeeks() {
        var e = ReminderEngagement()
        for week in 0..<3 {
            let fires = at(6 + 7 * week, 19, month: 9)
            e.addPending(.weeklyReview, identifier: PhoneReminder.identifier(PhoneReminder.weeklyReviewPrefix, at: fires), fires: fires)
        }
        e.settle(now: at(28, 8), calendar: Self.utc)
        #expect(e.isThinned(.weeklyReview))
        let sundays = [at(27, 19), at(4, 19, month: 10), at(11, 19, month: 10), at(18, 19, month: 10)]
        #expect(e.thinned(.weeklyReview, sundays) == [at(4, 19, month: 10), at(18, 19, month: 10)])
    }

    // MARK: The daily check-in

    @Test func theRepeatingCheckInIsCountedByTheDay() {
        var e = ReminderEngagement()
        e.setRepeatingCheckIn(hour: 8, now: at(7, 6))
        e.settle(now: at(10, 9), calendar: Self.utc)
        #expect(e.sent.map(\.at) == [at(7), at(8), at(9), at(10)])
        #expect(e.ignoredInARow(.checkIn) == 4)
        e.settle(now: at(10, 12), calendar: Self.utc)
        #expect(e.sent.count == 4)
    }

    @Test func aCheckInFilledInThatDayIsActingOnTheReminder() {
        var e = ReminderEngagement()
        e.setRepeatingCheckIn(hour: 8, now: at(7, 6))
        let done = Set([at(8), at(9)].map { Self.utc.startOfDay(for: $0) })
        e.settle(now: at(10, 9), calendar: Self.utc) { done.contains(Self.utc.startOfDay(for: $0.at)) }
        #expect(e.sent.map(\.acted) == [false, true, true, false])
        #expect(e.ignoredInARow(.checkIn) == 1)
        let counts = e.counts(now: at(10, 9))
        #expect(counts.sent == 4 && counts.acted == 2)
    }

    @Test func turningTheCheckInOffStopsCounting() {
        var e = ReminderEngagement()
        e.setRepeatingCheckIn(hour: 8, now: at(7, 6))
        e.setRepeatingCheckIn(hour: nil, now: at(8, 6))
        e.settle(now: at(12, 9), calendar: Self.utc)
        #expect(e.sent.isEmpty)
    }

    // MARK: Counts and storage

    @Test func theCountsLookBackFourWeeks() {
        var e = ReminderEngagement()
        for (day, month) in [(1, 8), (20, 8), (10, 9), (12, 9)] {
            let fires = at(day, 8, month: month)
            let id = PhoneReminder.identifier(PhoneReminder.weeklyReviewPrefix, at: fires)
            e.addPending(.weeklyReview, identifier: id, fires: fires)
            if day == 12 { e.acted(identifier: id, firedAt: fires, now: fires) }
        }
        e.settle(now: at(14, 8), calendar: Self.utc)
        // 1 August is older than 28 days before 14 September; 20 August is inside.
        let counts = e.counts(now: at(14, 8))
        #expect(counts.sent == 3 && counts.acted == 1)
    }

    @Test func aRemovedReminderWasNeverSent() {
        var e = ReminderEngagement()
        let fires = at(7, 20)
        let id = PhoneReminder.effortIdentifier(UUID())
        e.addPending(.effort, identifier: id, fires: fires)
        e.removePending(identifiers: [id])
        e.settle(now: at(8, 8), calendar: Self.utc)
        #expect(e.sent.isEmpty && e.pending.isEmpty)
    }

    @Test func rebuildingAKindReplacesItsWaitingReminders() {
        var e = ReminderEngagement()
        e.setPending(.bedtime, [("bedtime-1", at(20, 22)), ("bedtime-2", at(21, 22))])
        e.setPending(.weeklyReview, [("weekly-review-1", at(20, 19))])
        e.setPending(.bedtime, [("bedtime-3", at(22, 22))])
        #expect(e.pending.map(\.identifier).sorted() == ["bedtime-3", "weekly-review-1"])
    }

    @Test func theNewestIgnoredOnesOfAKindSurviveTrimming() {
        var e = thinnable([7, 8, 9])
        e.settle(now: at(7, month: 12), calendar: Self.utc)
        #expect(e.isThinned(.checkIn))
        let counts = e.counts(now: at(7, month: 12))
        #expect(counts.sent == 0 && counts.acted == 0)
    }

    @Test func aRecordSavedByNoVersionOrDamagedLoadsEmpty() throws {
        let empty = try JSONDecoder().decode(ReminderEngagement.self, from: Data("{}".utf8))
        #expect(empty.sent.isEmpty && empty.pending.isEmpty)
        let damaged = try JSONDecoder().decode(ReminderEngagement.self, from: Data(#"{"sent":[{"kind":"nope"}],"repeatingCheckInHour":8}"#.utf8))
        #expect(damaged.sent.isEmpty)
        #expect(damaged.repeatingCheckInHour == 8)
    }

    @Test func theRecordRoundTrips() throws {
        var e = thinnable([7, 8, 9])
        e.setRepeatingCheckIn(hour: 7, now: at(9))
        let again = try JSONDecoder().decode(ReminderEngagement.self, from: JSONEncoder().encode(e))
        #expect(again == e)
    }

    @Test func everyIdentifierTheAppSchedulesHasAKind() {
        let now = at(7)
        #expect(ReminderKind(identifier: PhoneReminder.checkInIdentifier) == .checkIn)
        #expect(ReminderKind(identifier: PhoneReminder.identifier(PhoneReminder.warmUpPrefix, at: now)) == .warmUp)
        #expect(ReminderKind(identifier: PhoneReminder.identifier(PhoneReminder.bedtimePrefix, at: now)) == .bedtime)
        #expect(ReminderKind(identifier: PhoneReminder.identifier(PhoneReminder.weeklyReviewPrefix, at: now)) == .weeklyReview)
        #expect(ReminderKind(identifier: PhoneReminder.identifier(PhoneReminder.planPrefix, at: now)) == .plan)
        #expect(ReminderKind(identifier: PhoneReminder.effortIdentifier(UUID())) == .effort)
        #expect(ReminderKind(identifier: PhoneReminder.guidedEffortIdentifier(.easyRun, end: now)) == .effort)
        #expect(ReminderKind(identifier: "something-else") == nil)
    }

    // MARK: What counts as acting, and what never thins

    @Test func bedtimeAndPlanNeverThinButAreCounted() {
        var e = ReminderEngagement()
        for kind in [ReminderKind.bedtime, .plan] {
            for day in [7, 8, 9] {
                e.addPending(kind, identifier: "\(kind.rawValue)-\(day)", fires: at(day, 22))
            }
        }
        e.settle(now: at(10, 6), calendar: Self.utc)
        #expect(!ReminderKind.bedtime.canThin && !ReminderKind.plan.canThin)
        #expect(e.ignoredInARow(.bedtime) == 3 && e.ignoredInARow(.plan) == 3)
        #expect(!e.isThinned(.bedtime) && !e.isThinned(.plan) && e.thinnedKinds.isEmpty)
        let dates = [at(11, 22), at(12, 22)]
        #expect(e.thinned(.bedtime, dates) == dates && e.thinned(.plan, dates) == dates)
        #expect(e.counts(now: at(10, 6)).sent == 6)
    }

    @Test func doingWhatItAsksCountsWithoutATap() {
        var e = ReminderEngagement()
        e.addPending(.warmUp, identifier: "warm-up-1", fires: at(7, 16))
        e.addPending(.warmUp, identifier: "warm-up-2", fires: at(8, 16))
        e.addPending(.effort, identifier: "effort-x", fires: at(8, 17))
        let done = at(7, 18)
        e.settle(now: at(9, 8), calendar: Self.utc) { $0.kind == .warmUp && $0.at < done && done.timeIntervalSince($0.at) <= 86_400 }
        #expect(e.sent.filter(\.acted).map(\.identifier) == ["warm-up-1"])
        #expect(e.ignoredInARow(.warmUp) == 1)
        #expect(e.ignoredInARow(.effort) == 1)
    }

    @Test func openingTheWeeklyReviewActsOnTheLastDaysReminder() {
        var e = ReminderEngagement()
        e.addPending(.weeklyReview, identifier: "weekly-review-1", fires: at(6, 19))
        e.addPending(.weeklyReview, identifier: "weekly-review-2", fires: at(13, 19))
        e.addPending(.warmUp, identifier: "warm-up-1", fires: at(13, 16))
        e.settle(now: at(13, 20), calendar: Self.utc)
        e.opened(.weeklyReview, now: at(14, 9))
        #expect(e.sent.filter(\.acted).map(\.identifier) == ["weekly-review-2"])
        // Two days later the reminder is too old to be the reason, and an unsent one is untouched.
        e.opened(.weeklyReview, now: at(16, 9))
        #expect(e.sent.filter(\.acted).count == 1)
        #expect(e.ignoredInARow(.weeklyReview) == 0)
    }
}
