@testable import AppCore
import Foundation
import Testing

/// The match-day card's time axis and the strip on top of Today. Saturday 5 December 2026, UTC, kickoff at 15:00.
struct MatchDayTimelineTests {
    let calendar = AdviceWorld.calendar

    func at(_ hour: Int, _ minute: Int = 0, day: Int = 5) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func entries(_ steps: [MatchDayStep], now: Date, timed: Bool = true, warmUpAllowed: Bool = true) -> [MatchDayTimelineEntry] {
        MatchDayTimeline.entries(steps: steps, now: now, kickoff: at(15), hasKickoffTime: timed, warmUpAllowed: warmUpAllowed,
                                 calendar: calendar)
    }

    @Test func theMorningAxisRunsFromTheMealToTheKickoff() {
        let rows = entries([.meal, .drink, .tried], now: at(10))
        #expect(rows.map(\.kind) == [.step(.meal), .step(.drink), .step(.tried), .step(.warmUp), .kickoff])
        #expect(rows.map(\.time) == [at(11), nil, nil, at(14, 45), at(15)])
        #expect(rows.allSatisfy { !$0.isNow })
    }

    @Test func aStepStandsOutInItsOwnTime() {
        #expect(entries([.meal], now: at(10, 59)).first?.isNow == false)
        #expect(entries([.meal], now: at(11)).first?.isNow == true)
        let last = entries([.routine, .goalAndCue, .breathing, .warmUp], now: at(14))
        #expect(last.map(\.time) == [at(13, 30), nil, nil, at(14, 45), at(15)])
        #expect(last.filter(\.isNow).map(\.kind) == [.step(.routine), .step(.warmUp)])
    }

    @Test func theTimesNeverGoBackOnAnyMinuteOfTheDay() {
        var settings = MatchDaySettings()
        settings.enabled = true
        settings.routine = "Boots on"
        for minute in 0..<(15 * 60) {
            let now = at(0).addingTimeInterval(TimeInterval(minute * 60))
            let steps = MatchDayCard.steps(now: now, kickoff: at(15), hasKickoffTime: true, competitive: true, checkInDone: false,
                                           settings: settings, calendar: calendar)
            let rows = entries(steps, now: now)
            let times = rows.compactMap(\.time)
            #expect(times == times.sorted(), "minute \(minute)")
            #expect(rows.last?.kind == .kickoff)
            #expect(Set(rows.map(\.id)).count == rows.count)
        }
    }

    @Test func noWarmUpWhenItIsNotAllowedOrOver() {
        #expect(!entries([.meal], now: at(10), warmUpAllowed: false).contains { $0.kind == .step(.warmUp) })
        #expect(!entries([.goalAndCue], now: at(14, 50)).contains { $0.kind == .step(.warmUp) })
    }

    @Test func withoutAnHourItIsTheStepsAlone() {
        for rows in [entries([.eveningBefore], now: at(18, day: 4)), entries([.eveningBefore], now: at(10), timed: false),
                     entries([.eveningBefore], now: at(17, 30))] {
            #expect(rows == [MatchDayTimelineEntry(kind: .step(.eveningBefore), time: nil, isNow: false)])
        }
    }

    @Test func theStripShowsTodaysMatchUntilItEnds() {
        let match = AppCore.Fixture(id: "a", kickoff: at(15), opponent: "Slavoj", isHome: true)
        func open(_ now: Date) -> AppCore.Fixture? { MatchDayCard.openToday(fixtures: [match], now: now, calendar: calendar) }
        #expect(open(at(18, day: 4)) == nil)
        #expect(open(at(8)) == match)
        #expect(open(at(16, 59)) == match)
        #expect(open(at(17)) == nil)
    }

    @Test func beforeTheMatchTheNightStandsRightAboveTheSteps() throws {
        for part in DayPart.allCases {
            let order = TodayLayout.order(part, beforeMatch: true)
            #expect(Set(order) == Set(TodayLayout.order(part)) && order.count == TodayLayout.order(part).count)
            let readiness = try #require(order.firstIndex(of: .readiness))
            #expect(order[readiness + 1] == .advice, "\(part)")
        }
        #expect(TodayLayout.order(.morning, beforeMatch: true) == TodayLayout.order(.morning))
    }

    @Test func everyStepHasShortWordsOrTextOfItsOwn() {
        let own: Set<MatchDayStep> = [.routine, .goalAndCue, .eveningAfter]
        for language in AppLanguage.allCases {
            let s = MatchDayTimelineStrings.strings(language)
            for step in MatchDayStep.allCases { #expect((s.words(step) == nil) == own.contains(step), "\(step) \(language)") }
            #expect(s.warmUpNote.contains("\(MatchDayTimeline.warmUpDoneMinutes)"))
        }
    }
}

extension LocalizationAuditTests {
    static func fields(of s: MatchDayTimelineStrings) -> [String: [String]] {
        [
            "countdown": [s.countdown("qxa")],
            "dinner": [s.dinner],
            "dinnerNote": [s.dinnerNote],
            "checkIn": [s.checkIn],
            "meal": [s.meal],
            "mealNote": [s.mealNote],
            "drink": [s.drink],
            "drinkNote": [s.drinkNote],
            "tried": [s.tried],
            "triedNote": [s.triedNote],
            "watch": [s.watch],
            "watchNote": [s.watchNote],
            "breathing": [s.breathing],
            "breathingNote": [s.breathingNote],
            "warmUp": [s.warmUp],
            "warmUpNote": [s.warmUpNote],
            "afterMatch": [s.afterMatch],
            "afterMatchNote": [s.afterMatchNote],
        ]
    }
}
