@testable import AppCore
import Foundation
import Testing

struct TimeLeftoversTests {
    static let prague = TimeZone(identifier: "Europe/Prague")!
    static let chicago = TimeZone(identifier: "America/Chicago")!

    static func calendar(_ zone: TimeZone) -> Calendar {
        Trends.weekCalendar(timeZone: zone)
    }

    static func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0, _ zone: TimeZone = prague) -> Date {
        var c = DateComponents()
        c.year = y; c.month = m; c.day = d; c.hour = h; c.minute = min
        return calendar(zone).date(from: c)!
    }

    // MARK: Half-open week (#546)

    @Test func nextMondayIsNotInThisWeekAndSundayIs() throws {
        let cal = Self.calendar(Self.prague)
        let week = try #require(Trends.week(containing: Self.date(2026, 12, 9, 12), calendar: cal))
        #expect(week.lowerBound == Self.date(2026, 12, 7))
        #expect(week.upperBound == Self.date(2026, 12, 14))
        #expect(week.contains(Self.date(2026, 12, 7)))
        #expect(week.contains(Self.date(2026, 12, 13)))
        #expect(!week.contains(Self.date(2026, 12, 14)))
    }

    @Test(arguments: [(2026, 3, 29), (2026, 10, 25)])
    func theWeeksOfTheClockChangesHaveSevenDaysAndExcludeNextMonday(_ y: Int, _ m: Int, _ d: Int) throws {
        let cal = Self.calendar(Self.prague)
        let week = try #require(Trends.week(containing: Self.date(y, m, d, 12), calendar: cal))
        var day = week.lowerBound
        var count = 0
        while week.contains(day) {
            count += 1
            day = try #require(cal.date(byAdding: .day, value: 1, to: day))
        }
        #expect(count == 7)
        #expect(day == week.upperBound)
        #expect(cal.component(.weekday, from: day) == 2)
        #expect(!week.contains(day))
        #expect(week.contains(Self.date(y, m, d)))
    }

    @Test func aWeekPlanOfSevenDaysFromWednesdayKeepsSixInThisWeek() throws {
        let cal = Self.calendar(Self.prague)
        let today = Self.date(2026, 12, 9)
        let plan = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: today) }
        let week = try #require(Trends.week(containing: today, calendar: cal))
        #expect(plan.filter { week.contains($0) }.count == 5)
        #expect(!plan.filter { week.contains($0) }.contains(Self.date(2026, 12, 14)))
    }

    // MARK: Local date in file names (#547)

    @Test func theDayInAFileNameIsTheLocalOne() {
        let justPastMidnight = Self.date(2026, 12, 12, 0, 30)
        #expect(Self.calendar(Self.prague).isoDay(justPastMidnight) == "2026-12-12")
        let evening = Self.date(2026, 12, 11, 20)
        #expect(Self.calendar(Self.prague).isoDay(evening) == "2026-12-11")
        let chicago = Self.date(2026, 12, 10, 19, 30, Self.chicago)
        #expect(Self.calendar(Self.chicago).isoDay(chicago) == "2026-12-10")
    }

    @Test func theDayKeepsTheGregorianYearOnAnotherPhoneCalendar() {
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = Self.prague
        #expect(buddhist.isoDay(Self.date(2026, 7, 1, 1)) == "2026-07-01")
    }

    // MARK: Pain CSV (#548)

    @Test(arguments: [(2026, 12, 11), (2026, 7, 11)])
    func theCsvWritesTheStoredSinceDayAsItsLocalDate(_ y: Int, _ m: Int, _ d: Int) {
        let cal = Self.calendar(Self.prague)
        let since = Self.date(y, m, d)
        let recorded = Self.date(y, m, d, 18)
        let entry = PainEntry(region: .ankle, level: 3, onset: .gradual, since: since, recordedAt: recorded)
        var log = PainLog()
        log.add(entry, now: recorded, calendar: cal)
        let lines = log.csv(calendar: cal).split(separator: "\n")
        #expect(lines[0] == "recorded,area,level,onset,since,yes_answers,checked_by_professional,note")
        let columns = lines[1].split(separator: ",", omittingEmptySubsequences: false)
        #expect(columns[4] == Substring(cal.isoDay(since)))
        #expect(columns[4].hasPrefix("\(y)-"))
        #expect(columns[4].hasSuffix(String(format: "-%02d", d)))
    }
}
