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

    @Test func theDayIsAboutThePlanAndTheEveningAboutTheBedtime() {
        for part in [DayPart.morning, .day] {
            #expect(TodayLayout.floors(part, bedtimePlanned: true).now == .advice, "\(part)")
        }
        #expect(TodayLayout.floors(.evening, bedtimePlanned: true).now == .bedtime)
        #expect(TodayLayout.floors(.evening, bedtimePlanned: false).now == .advice)
    }

    @Test func theFloorsHoldEveryCardOnce() {
        for part in DayPart.allCases {
            for painLogged in [true, false] {
                for beforeMatch in [true, false] {
                    let floors = TodayLayout.floors(part, painLogged: painLogged, beforeMatch: beforeMatch, bedtimePlanned: true,
                                                    attention: [.load], done: Set(TodayCardID.allCases))
                    let cards = floors.safety + [floors.now].compactMap { $0 } + floors.state + floors.later.map(\.card)
                    #expect(cards.count == TodayCardID.allCases.count, "\(part)")
                    #expect(Set(cards) == Set(TodayCardID.allCases), "\(part)")
                }
            }
        }
    }

    @Test func healthAndSafetyAreNeverFolded() {
        let health: Set<TodayCardID> = [.welcomeBack, .illnessStopped, .illnessReturn, .pain, .body]
        for part in DayPart.allCases {
            for painLogged in [true, false] {
                let floors = TodayLayout.floors(part, painLogged: painLogged, bedtimePlanned: true, done: Set(TodayCardID.allCases))
                for item in floors.later where health.contains(item.card) { #expect(item.form == .whole, "\(part) \(item.card)") }
            }
            let safety = TodayLayout.floors(part, painLogged: true).safety
            #expect(safety == [.welcomeBack, .illnessStopped, .illnessReturn, .pain], "\(part)")
        }
    }

    @Test func whatIsDoneShrinksToATickAtTheEndUnlessItWarns() {
        let floors = TodayLayout.floors(.day, done: [.supplements, .homeStrength])
        #expect(floors.later.suffix(2).map(\.card) == [.supplements, .homeStrength])
        #expect(floors.later.suffix(2).allSatisfy { $0.form == .tick })
        let warned = TodayLayout.floors(.day, attention: [.supplements], done: [.supplements])
        #expect(warned.later.contains(TodayItem(.supplements, .whole)))
    }

    @Test func theDoneCheckInTicksOnlyWhileThePlanIsFolded() {
        #expect(TodayLayout.floors(.morning, done: [.checkIn]).later.contains(TodayItem(.checkIn, .whole)))
        let evening = TodayLayout.floors(.evening, bedtimePlanned: true, done: [.checkIn])
        #expect(evening.later.contains(TodayItem(.checkIn, .tick)))
        #expect(evening.later.contains(TodayItem(.advice, .row)))
    }

    @Test func beforeAMatchTheDayStaysOneColumnOfWholeCards() {
        let floors = TodayLayout.floors(.morning, beforeMatch: true, done: Set(TodayCardID.allCases))
        #expect(floors.now == nil && floors.safety.isEmpty && floors.state.isEmpty)
        #expect(floors.later.map(\.card) == TodayLayout.order(.morning, beforeMatch: true))
        #expect(floors.later.allSatisfy { $0.form == .whole })
    }

    @Test func theTonightCardKeepsOneLineBeforeAMatch() throws {
        let match = AppCore.Fixture(kickoff: at(24 + 15), opponent: "FK Dubina", isHome: true)
        let plan = try #require(SleepPlanner.plan(night: monday, nights: [], wellness: [], fixtures: [match], today: at(20),
                                                  calendar: calendar))
        let lines = plan.lines(calendar: calendar, language: .en)
        #expect(plan.cardLine(calendar: calendar, language: .en).contains("FK Dubina"))
        #expect(lines.count > 1)
    }

    @Test func theWideLayoutKeepsItsTwoColumns() {
        let leading = TodayCardID.allCases.filter(TodayLayout.isLeading)
        #expect(leading.contains(.advice) && leading.contains(.readiness))
        #expect(!leading.contains(.checkIn) && !leading.contains(.bedtime))
    }
}
