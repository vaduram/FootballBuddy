@testable import AppCore
import Foundation
import Testing

struct WhenWherePlanTests {
    static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()

    /// September 2026: the 7th is a Monday, the 12th a Saturday, the 13th a Sunday.
    func at(_ day: Int, _ hour: Int = 0, month: Int = 9) -> Date {
        Self.utc.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    let plan = WhenWherePlan(item: .nordic, weekday: 7, part: .morning, place: .home, fallbackWeekday: 1, fallbackPart: .evening)

    @Test func oneReminderAWeekAtThePlannedSlot() {
        let dates = WhenWherePlan.reminderDates(plan, now: at(7, 9), calendar: Self.utc)
        #expect(dates == [at(12, 8), at(19, 8), at(26, 8), at(3, 8, month: 10)])
    }

    @Test func aSlotThatHasPassedThisWeekGivesNoReminderThisWeek() {
        let dates = WhenWherePlan.reminderDates(plan, now: at(12, 10), calendar: Self.utc)
        #expect(dates.first == at(19, 8))
        #expect(dates.count == 4)
    }

    @Test func aMatchDayOrTheDayBeforeMovesTheReminderToTheFallback() {
        // A match on Sunday 13th: Saturday is the day before, Sunday itself a match day, so that week has none.
        let sunday = WhenWherePlan.reminderDates(plan, now: at(7, 9), calendar: Self.utc, matchDays: [at(13, 15)])
        #expect(sunday.first == at(19, 8))
        // A match on Saturday 12th: the fallback, Sunday evening, is free.
        let saturday = WhenWherePlan.reminderDates(plan, now: at(7, 9), calendar: Self.utc, matchDays: [at(12, 15)])
        #expect(saturday.first == at(13, 19))
        #expect(saturday.count == 4)
    }

    @Test func neverMoreThanOnePerWeek() {
        let dates = WhenWherePlan.reminderDates(plan, now: at(7, 9), calendar: Self.utc, weeks: 8, matchDays: [at(12, 15)])
        let weeks = Set(dates.map { Self.utc.dateInterval(of: .weekOfYear, for: $0)!.start })
        #expect(weeks.count == dates.count)
    }

    @Test func thePlanReminderThinsLikeTheOthers() {
        var e = ReminderEngagement()
        for week in 0..<3 {
            let fires = at(7 + 7 * week, 8, month: 7)
            e.addPending(.plan, identifier: PhoneReminder.identifier(PhoneReminder.planPrefix, at: fires), fires: fires)
        }
        e.settle(now: at(7, 9), calendar: Self.utc)
        let dates = WhenWherePlan.reminderDates(plan, now: at(7, 9), calendar: Self.utc, weeks: 8)
        let kept = e.thinned(.plan, dates)
        #expect(kept.count == dates.count / 2)
        #expect(Set(kept).isSubset(of: Set(dates)))
    }

    @Test func aPlanNeedsADifferentFallbackSlot() {
        var same = plan
        same.fallbackWeekday = 7
        same.fallbackPart = .morning
        #expect(!same.isValid)
        same.fallbackPart = .evening
        #expect(same.isValid)
        #expect(WhenWherePlan.reminderDates(WhenWherePlan(item: .copenhagen, weekday: 9, part: .morning, place: .gym,
                                                           fallbackWeekday: 1, fallbackPart: .evening),
                                            now: at(7, 9), calendar: Self.utc).isEmpty)
    }

    @Test func settingsSavedBeforeThePlanExistedLoadWithoutOne() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"weeklyReviewReminder":false}"#.utf8))
        #expect(old.whenWherePlan == nil)
        #expect(old.onboardingDone && !old.weeklyReviewReminder)
    }

    @Test func aSavedPlanRoundTripsAndAnUnknownOneIsDropped() throws {
        var settings = AppSettings()
        settings.whenWherePlan = plan
        let again = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(again.whenWherePlan == plan)

        let unknown = #"{"whenWherePlan":{"item":"splits","weekday":7,"part":"morning","place":"home","fallbackWeekday":1,"fallbackPart":"evening"}}"#
        #expect(try JSONDecoder().decode(AppSettings.self, from: Data(unknown.utf8)).whenWherePlan == nil)
        let same = #"{"whenWherePlan":{"item":"nordic","weekday":7,"part":"morning","place":"home","fallbackWeekday":7,"fallbackPart":"morning"}}"#
        #expect(try JSONDecoder().decode(AppSettings.self, from: Data(same.utf8)).whenWherePlan == nil)
    }

    @Test func theNotificationTextNamesTheSlotAndTheFallback() {
        for language in AppLanguage.allCases {
            let s = ReminderPlanStrings.strings(language)
            let line = s.planSummary(s.itemName(plan.item), "DAY", s.partName(plan.part), s.placeName(plan.place))
            #expect(line.contains("DAY") && line.contains(s.itemName(.nordic)) && line.contains(s.placeName(.home)))
            #expect(s.planFallbackLine("DAY", s.partName(.evening)).contains(s.partName(.evening)))
        }
    }
}
