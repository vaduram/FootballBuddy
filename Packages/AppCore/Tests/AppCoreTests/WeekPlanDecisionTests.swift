@testable import AppCore
import Foundation
import Testing

/// The week plan after the decisions of 4 Dec 2026: two days after a match it names Today's light session (L12), and a day
/// whose extra was done or turned down gets no other one (L21). Week of Monday 30 November 2026 (UTC).
struct WeekPlanDecisionTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    func day(_ offset: Int, hour: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(offset * 86_400 + hour * 3600)) }

    /// Tuesday and Thursday at 18:00.
    var tueThu: WeeklySchedule {
        WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
    }

    var saturdayMatch: AppCore.Fixture { AppCore.Fixture(kickoff: day(5, hour: 15), opponent: "FK Dubina", isHome: true) }

    /// Monday 08:00, two days after Saturday's match (recorded), the next one on Saturday.
    func afterMatchWeek(_ readiness: ReadinessLevel, language: AppLanguage = .en) -> [PlannedDay] {
        ActivitySuggester.week(ActivityPlanContext(today: day(0, hour: 8), schedule: tueThu, fixtures: [saturdayMatch],
                                                   recordedMatches: [day(-2, hour: 15)], manualNextMatch: nil,
                                                   available: Set(ActivityKind.allCases), readiness: readiness, lastNightHours: 7.5,
                                                   loadWellAbove: false, log: []),
                               calendar: calendar, language: language)
    }

    func afterMatchAdvice(_ readiness: ReadinessLevel) -> TrainingAdvice {
        let context = DayContext(today: day(0, hour: 8), fixtures: [saturdayMatch], recordedMatches: [day(-2, hour: 15)],
                                 manualNextMatch: nil, readiness: AdviceWorld.readiness(readiness), lastNightHours: 7.5,
                                 load: LoadTrend(lastSevenDays: 0, usual: nil), calendar: calendar, schedule: tueThu)
        return DayPlanner.advise(context, calendar: calendar, language: .en)
    }

    /// No match this week, the team on Tuesday and Thursday, every extra available, a green Monday morning.
    func freeWeek(log: [ActivityLogEntry] = []) -> [PlannedDay] {
        ActivitySuggester.week(ActivityPlanContext(today: day(0, hour: 8), schedule: tueThu, fixtures: [], recordedMatches: [],
                                                   manualNextMatch: nil, available: Set(ActivityKind.allCases), readiness: .green,
                                                   lastNightHours: 7.5, loadWellAbove: false, log: log),
                               calendar: calendar, language: .en)
    }

    func kinds(_ plan: [PlannedDay]) -> [ActivityKind?] { plan.map { $0.suggestions.first?.kind } }

    @Test func twoDaysAfterAMatchTheWeekPlanSaysWhatTodaySays() throws {
        let advice = afterMatchAdvice(.green)
        #expect(advice.type == .light)
        #expect(advice.reasons.contains(L10n.strings(.en).reasonTwoDaysAfterMatch))
        for language in AppLanguage.allCases {
            let first = try #require(afterMatchWeek(.green, language: language).first)
            let note = first.note ?? ""
            let code = first.matchDayCode ?? ""
            #expect(first.suggestions.isEmpty)
            #expect(code == "MD+2")
            #expect(note == L10n.schedule(language).noteLightAfterMatch)
            #expect(note.lowercased().contains(TrainingType.light.title(in: language).lowercased()))
        }
        let en = try #require(afterMatchWeek(.green).first).note ?? ""
        #expect(en == "Two days after the match: a light session, technique and ball work.")
    }

    @Test func anOrangeMorningTwoDaysAfterAMatchKeepsTodaysNote() throws {
        #expect(afterMatchAdvice(.orange).type == .recovery)
        let note = try #require(afterMatchWeek(.orange).first).note ?? ""
        #expect(note == L10n.schedule(.en).reasonTodayOrange)
    }

    @Test func aBreakSessionHeldTwoDaysAfterAFriendlySaysTheSame() {
        let note = ActivitySuggester.matchNote(to: 9, since: 2, language: .en)
        #expect(note == L10n.schedule(.en).noteLightAfterMatch)
    }

    @Test func aDoneExtraClosesItsDay() {
        let before: [ActivityKind?] = [.easyRun, .gymStrength, .gymUpperCore, nil, .mobility, .mobility, .mobility]
        #expect(kinds(freeWeek()) == before)
        let done = freeWeek(log: [ActivityLogEntry(day: day(0), kind: .easyRun, done: true)])
        // Before L21 the upper-body session moved onto Monday next to the run.
        let expected: [ActivityKind?] = [nil, .gymStrength, .gymUpperCore, nil, .mobility, .mobility, .mobility]
        #expect(kinds(done) == expected)
        #expect(done[0].logged.count == 1)
        #expect((done[0].note ?? "") == L10n.schedule(.en).noteRest)
    }

    @Test func aDeclinedExtraClosesItsDayAndTheRunMovesOn() {
        let plan = freeWeek(log: [ActivityLogEntry(day: day(0), kind: .easyRun, done: false)])
        // Before L21 Monday got cycling.
        let expected: [ActivityKind?] = [nil, .gymStrength, .easyRun, nil, .gymUpperCore, .mobility, .mobility]
        #expect(kinds(plan) == expected)
    }

    @Test func aShortMobilitySetLeavesTheDayOpen() {
        let breathing = ActivityLogEntry(day: day(0, hour: 7), kind: .mobility, done: true, minutes: 5,
                                         mobility: MobilitySetKey(.breathing, .extended))
        #expect(!breathing.countsTowardWeeklyLimits)
        let expected: [ActivityKind?] = [.easyRun, .gymStrength, .gymUpperCore, nil, .mobility, .mobility, .mobility]
        #expect(kinds(freeWeek(log: [breathing])) == expected)
    }

    @Test func aLaterDayClosesToo() {
        let plan = freeWeek(log: [ActivityLogEntry(day: day(2), kind: .gymUpperCore, done: false)])
        let expected: [ActivityKind?] = [.easyRun, .gymStrength, nil, nil, .gymUpperCore, .mobility, .mobility]
        #expect(kinds(plan) == expected)
    }

    @Test func noSuggestionNextToADoneOrDeclinedExtra() {
        var failures: [String] = []
        var logged = 0
        for (week, days) in WeekPlanScenarioTests.planned {
            logged += week.log.filter { (0..<days.count).contains($0.offset) }.count
            for entry in week.log where (0..<days.count).contains(entry.offset) && !days[entry.offset].suggestions.isEmpty {
                if failures.count < 12 { failures.append("day \(entry.offset): \(days[entry.offset].suggestions.map(\.kind)) — \(week)") }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(logged > 50, "too few logged days checked: \(logged)")
    }
}
