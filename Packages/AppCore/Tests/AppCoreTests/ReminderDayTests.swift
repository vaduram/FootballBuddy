@testable import AppCore
import Foundation
import Testing

struct ReminderDayTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }

    private func at(_ hour: Int, _ minute: Int = 0) -> Date {
        Date(timeIntervalSince1970: TimeInterval(hour * 3600 + minute * 60))
    }

    @Test func onlyTheRemindersThatAreOnAreOnTheAxisInTimeOrder() {
        let marks = ReminderDay.marks(checkInHour: 7, warmUp: at(16), bedtime: at(22, 15), weeklyReview: nil,
                                      missedDay: false, calendar: calendar)
        #expect(marks.map(\.item) == [.checkIn, .warmUp, .bedtime])
        #expect(marks.map(\.minutes) == [420, 960, 1335])
        #expect(ReminderDay.span(marks) == 360...1440)
        let none = ReminderDay.marks(checkInHour: nil, warmUp: nil, bedtime: nil, weeklyReview: nil, missedDay: false,
                                     calendar: calendar)
        #expect(none.isEmpty)
    }

    @Test func aMissedDayRingsMorningAndEveningOnlyIfSomethingWasMissed() {
        let marks = ReminderDay.marks(checkInHour: nil, warmUp: nil, bedtime: nil, weeklyReview: nil, missedDay: true,
                                      calendar: calendar)
        #expect(marks.map(\.minutes) == [BreakMissed.morningHour * 60, BreakMissed.eveningHour * 60])
        #expect(marks.map(\.conditional) == [true, true])
    }

    @Test func aBedtimeAfterMidnightEndsTheAxis() {
        let marks = ReminderDay.marks(checkInHour: 5, warmUp: nil, bedtime: at(0, 30), weeklyReview: nil, missedDay: false,
                                      calendar: calendar)
        #expect(marks.map(\.item) == [.checkIn, .bedtime])
        #expect(marks.last?.clockMinutes == 30)
        #expect(ReminderDay.span(marks) == 300...1500)
    }

    @Test func closeTimesGoToAnotherRow() {
        let marks = ReminderDay.marks(checkInHour: 8, warmUp: at(8, 30), bedtime: at(22), weeklyReview: at(9),
                                      missedDay: false, calendar: calendar)
        #expect(ReminderDay.rows(marks, gap: 120) == [0, 1, 2, 0])
    }
}

extension LocalizationAuditTests {
    static func fields(of s: ReminderDayStrings) -> [String: [String]] {
        ["title": [s.title], "noneOn": [s.noneOn], "beforeTraining": [s.beforeTraining(Probe.ints[0])],
         "beforeBed": [s.beforeBed(Probe.ints[0])], "sunday": [s.sunday], "ifMissed": [s.ifMissed],
         "reacted": [s.reacted(Probe.ints[0], Probe.ints[1])], "noneSent": [s.noneSent]]
    }
}
