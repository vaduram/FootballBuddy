@testable import AppCore
import Foundation
import Testing

/// The app hands `Calendar.current` to AppCore, and the phone may run another calendar than the Gregorian one (Settings →
/// General → Language & Region → Calendar): 2026 is year 8 in the Japanese calendar and 2569 in the Buddhist one, whose
/// years also miss the Gregorian leap days, and the Hebrew months are not the Gregorian ones. Years, months, days and the
/// Monday weeks must stay the Gregorian ones in the phone's time zone.
struct PhoneCalendarTests {
    static let prague = TimeZone(identifier: "Europe/Prague")!

    static func phone(_ identifier: Calendar.Identifier, _ zone: TimeZone = prague) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = zone
        return calendar
    }

    static var gregorian: Calendar { phone(.gregorian) }

    func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0, minute: Int = 0) -> Date {
        Self.gregorian.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    @Test(arguments: [Calendar.Identifier.japanese, .buddhist, .hebrew])
    func gregorianYearInThePhonesTimeZone(_ identifier: Calendar.Identifier) {
        #expect(Self.phone(identifier).gregorian.component(.year, from: date(2026, 12, 2, hour: 12)) == 2026)
        // 31 December 11:30 UTC is already New Year's Day in Auckland.
        let auckland = Self.phone(identifier, TimeZone(identifier: "Pacific/Auckland")!)
        #expect(auckland.gregorian.component(.year, from: Date(timeIntervalSince1970: 1_798_716_600)) == 2027)
        #expect(auckland.gregorian.timeZone == auckland.timeZone)
    }

    /// Born in 1995: an adult, not 8 − 1995 years old.
    @Test(arguments: [Calendar.Identifier.japanese, .buddhist, .hebrew])
    func aPlayerBornIn1995IsNotAMinor(_ identifier: Calendar.Identifier) {
        let calendar = Self.phone(identifier)
        #expect(!BodyComposition.isMinor(birthYear: 1995, now: date(2026, 12, 2, hour: 12), calendar: calendar))
        #expect(BodyComposition.isMinor(birthYear: 2010, now: date(2026, 12, 2, hour: 12), calendar: calendar))
    }

    /// A break starting in July is the off-season, also when July is Tammuz on the phone.
    @Test(arguments: [Calendar.Identifier.japanese, .buddhist, .hebrew])
    func aJulyBreakIsTheOffSeason(_ identifier: Calendar.Identifier) {
        let calendar = Self.phone(identifier)
        #expect(TrainingPlanner.title(.seasonBreak, start: date(2026, 7, 6), calendar: calendar, language: .en) == "Off-season")
        #expect(TrainingPlanner.title(.seasonBreak, start: date(2026, 12, 7), calendar: calendar, language: .en) == "Winter break")
    }

    /// Weeks of two warm-ups from Monday to Sunday: Sunday 23:00 and Monday 00:30 fall in different weeks.
    @Test(arguments: [Calendar.Identifier.japanese, .buddhist])
    func warmUpWeeksStartOnMonday(_ identifier: Calendar.Identifier) throws {
        let warmUps = [
            date(2026, 11, 3, hour: 18), date(2026, 11, 8, hour: 23),
            date(2026, 11, 9, hour: 0, minute: 30), date(2026, 11, 12, hour: 18),
            date(2026, 11, 17, hour: 18), date(2026, 11, 19, hour: 18),
            date(2026, 11, 24, hour: 18), date(2026, 11, 26, hour: 18),
        ]
        let input = AchievementInput(today: date(2026, 11, 27, hour: 12), warmUps: warmUps)
        let habit = try #require(Achievements.evaluate(input, calendar: Self.phone(identifier)).achievement(.warmUp4))
        #expect(habit.earnedOn == warmUps[7])
        #expect(habit.currentStreak == 4)
    }

    /// Seven check-ins over 29 February 2024, a day the Gregorian rule gives neither Reiwa 6 nor Buddhist 2567.
    @Test(arguments: [Calendar.Identifier.japanese, .buddhist])
    func aCheckInStreakCountsTheLeapDay(_ identifier: Calendar.Identifier) throws {
        let days = [(2, 25), (2, 26), (2, 27), (2, 28), (2, 29), (3, 1), (3, 2)].map { date(2024, $0.0, $0.1) }
        let wellness = days.map { WellnessEntry(day: $0, fatigue: 4, sleepQuality: 4, soreness: 4, stress: 4, mood: 4) }
        let input = AchievementInput(today: date(2024, 3, 2, hour: 20), wellness: wellness, saved: [:])
        let week = try #require(Achievements.evaluate(input, calendar: Self.phone(identifier)).achievement(.checkIn7))
        #expect(week.earnedOn == days[6])
        #expect(week.currentStreak == 7)
    }
}
