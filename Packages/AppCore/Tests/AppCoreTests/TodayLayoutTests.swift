@testable import AppCore
import Foundation
import Testing

/// Today in the order of the part of the day. Monday 30 Nov 2026, UTC.
struct TodayLayoutTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    func at(_ hour: Int, _ minute: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(hour * 3600 + minute * 60)) }

    @Test func thePartsChangeAtFiveElevenAndSix() {
        #expect(DayPart(hour: 0) == .evening)
        #expect(DayPart(hour: 4) == .evening)
        #expect(DayPart(hour: 5) == .morning)
        #expect(DayPart(hour: 10) == .morning)
        #expect(DayPart(hour: 11) == .day)
        #expect(DayPart(hour: 17) == .day)
        #expect(DayPart(hour: 18) == .evening)
        #expect(DayPart(hour: 23) == .evening)
        #expect(DayPart.at(at(10, 59), calendar: calendar) == .morning)
        #expect(DayPart.at(at(18, 0), calendar: calendar) == .evening)
    }

    @Test func anEveningTrainingKeepsTheDayOrderUntilItEnds() {
        let trainingEnd = at(19, 30)
        #expect(DayPart.at(at(18, 15), calendar: calendar, busyUntil: [trainingEnd]) == .day)
        #expect(DayPart.at(at(19, 29), calendar: calendar, busyUntil: [trainingEnd]) == .day)
        #expect(DayPart.at(at(19, 30), calendar: calendar, busyUntil: [trainingEnd]) == .evening)
        #expect(DayPart.at(at(20, 0), calendar: calendar, busyUntil: [trainingEnd]) == .evening)
    }

    @Test func aMorningTrainingOrTomorrowsMatchChangesNothing() {
        #expect(DayPart.at(at(8), calendar: calendar, busyUntil: [at(9, 30)]) == .morning)
        #expect(DayPart.at(at(13), calendar: calendar, busyUntil: [at(9, 30)]) == .day)
        // Ends after midnight: not today's, so the evening stays the evening.
        #expect(DayPart.at(at(19), calendar: calendar, busyUntil: [at(24 + 1)]) == .evening)
        // After midnight it is night whatever is planned.
        #expect(DayPart.at(at(24 + 1), calendar: calendar, busyUntil: [at(24 + 2)]) == .evening)
    }

    @Test func everyCardIsInEveryOrderOnce() {
        for part in DayPart.allCases {
            for painLogged in [true, false] {
                let order = TodayLayout.order(part, painLogged: painLogged)
                #expect(order.count == TodayCardID.allCases.count, "\(part)")
                #expect(Set(order) == Set(TodayCardID.allCases), "\(part)")
            }
        }
    }

    @Test func anEmptyPainLogWaitsNextToTheBodyNote() {
        for part in DayPart.allCases {
            let order = TodayLayout.order(part, painLogged: false)
            let pain = order.firstIndex(of: .pain) ?? 0
            #expect(order[pain + 1] == .body, "\(part)")
            #expect(Array(order.prefix(3)) == [.welcomeBack, .illnessStopped, .illnessReturn], "\(part)")
        }
        #expect(TodayLayout.order(.morning, painLogged: false)[3] == .checkIn)
        #expect(TodayLayout.order(.evening, painLogged: false)[3] == .bedtime)
    }

    @Test func safetyFirstThenWhatTheHourIsAbout() {
        let first: [TodayCardID] = [.welcomeBack, .illnessStopped, .illnessReturn, .pain]
        for part in DayPart.allCases { #expect(Array(TodayLayout.order(part).prefix(4)) == first, "\(part)") }
        #expect(TodayLayout.order(.morning)[4...5] == [.checkIn, .readiness])
        #expect(TodayLayout.order(.day)[4] == .advice)
        #expect(TodayLayout.order(.evening)[4] == .bedtime)
        #expect(TodayLayout.order(.morning).last == .bedtime)
    }

    @Test func theWideLayoutKeepsItsTwoColumns() {
        let leading = TodayCardID.allCases.filter(TodayLayout.isLeading)
        #expect(leading.contains(.advice) && leading.contains(.readiness))
        #expect(!leading.contains(.checkIn) && !leading.contains(.bedtime))
    }
}
