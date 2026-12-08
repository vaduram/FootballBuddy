@testable import AppCore
import Foundation
import Testing

/// S5 (decided 4 Dec 2026; docs/PAIN_LOG.md): the week plan keeps its extras off the areas the pain log protects: today
/// every logged area, on the following days the areas at 4/10 or more. Every week-plan extra knows the areas it loads.
struct PainWeekPlanTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    /// Monday 7 Dec 2026, 12:00 UTC.
    let monday = Date(timeIntervalSince1970: 1_796_644_800)

    func day(_ offset: Int, hour: Int = 12) -> Date {
        monday.addingTimeInterval(Double(offset * 86_400 + (hour - 12) * 3600))
    }

    func log(_ entries: PainEntry...) -> PainLog {
        var log = PainLog()
        for e in entries { log.add(e, now: monday, calendar: calendar) }
        return log
    }

    func pain(_ region: BodyRegion, _ level: Int, hour: Int = 8, flags: Set<PainQuestion> = []) -> PainEntry {
        PainEntry(region: region, level: level, onset: .gradual, since: day(-1), recordedAt: day(0, hour: hour), flags: flags,
                  asked: true)
    }

    /// No match, no team training (T = 0), green, no plan: the suggester's own caps (2 strength, 1 conditioning, 1 upper
    /// body, 3 mobility a week); Monday to Sunday is one week.
    func week(_ filter: PainAreaFilter, recoveryToday: Bool = false,
              available: Set<ActivityKind> = [.gymStrength, .cycling, .swimming, .gymUpperCore]) -> [PlannedDay] {
        var c = ActivityPlanContext(today: monday, schedule: WeeklySchedule(sessions: []), fixtures: [], recordedMatches: [],
                                    manualNextMatch: nil, available: available, readiness: .green, lastNightHours: 8,
                                    loadWellAbove: false, log: [])
        if recoveryToday {
            c.restDay = .recovery
            c.painRecovery = true
        }
        c.painFilter = filter
        return ActivitySuggester.week(c, calendar: calendar, language: .en)
    }

    func kinds(_ days: [PlannedDay]) -> [[ActivityKind]] { days.map { $0.suggestions.map(\.kind) } }

    @Test func everyWeekPlanExtraKnowsTheAreasItLoads() {
        let expected: [ActivityKind: Set<BodyRegion>] = [
            .gymStrength: [.ankle, .calf, .knee, .hamstring, .hip, .lowerBack],
            .gymUpperCore: [.lowerBack, .other],
            .swimming: [.other],
            .cycling: [.knee],
            .mobility: [],
            .easyRun: [.ankle, .calf],
            .intervals: [.hamstring, .calf, .ankle],
        ]
        for kind in ActivityKind.allCases {
            #expect(kind.regions == expected[kind], "\(kind)")
        }
        let generic = ActivitySuggestion(day: monday, kind: .gymStrength, minutes: 45, reason: "")
        #expect(generic.regions == ActivityKind.gymStrength.regions)
        let planned = ActivitySuggestion(day: monday, kind: .gymStrength, minutes: 12, reason: "", workout: .nordic)
        #expect(planned.regions == [.hamstring, .knee])
    }

    @Test func theFilterTakesTodayFromEveryLoggedAreaAndLaterDaysFromFourOutOfTen() {
        let filter = PainAreaFilter(levels: [.ankle: 2, .knee: 4, .hamstring: 10])
        #expect(filter.today == [.ankle, .knee, .hamstring])
        #expect(filter.later == [.knee, .hamstring])
        #expect(filter.regions(dayOffset: 0) == filter.today)
        #expect((1...6).allSatisfy { filter.regions(dayOffset: $0) == filter.later })
        #expect(filter.blocked([.calf, .knee, .ankle], dayOffset: 0) == .ankle)
        #expect(filter.blocked([.calf, .knee, .ankle], dayOffset: 3) == .knee)
        #expect(filter.allows([.calf], dayOffset: 0))
        #expect(PainAreaFilter(levels: [:]) == PainAreaFilter.none)
    }

    @Test func theFilterFollowsThePainLog() {
        #expect(log(pain(.ankle, 2)).areaFilter(now: monday, calendar: calendar) == PainAreaFilter(today: [.ankle], later: []))
        let sore = log(pain(.knee, 5))
        #expect(sore.areaFilter(now: monday, calendar: calendar) == PainAreaFilter(today: [.knee], later: [.knee]))
        // Clearly better and below 4/10: only today again.
        var better = sore
        better.add(pain(.knee, 2, hour: 10), now: monday, calendar: calendar)
        #expect(better.areaFilter(now: monday, calendar: calendar) == PainAreaFilter(today: [.knee], later: []))
        // A referral counts as 10 whatever the level.
        #expect(log(pain(.calf, 2, flags: [.calfKick])).areaFilter(now: monday, calendar: calendar).later == [.calf])
        // A knock to the head: every area.
        #expect(log(pain(.other, 2, flags: [.headKnock])).areaFilter(now: monday, calendar: calendar).later
                == Set(BodyRegion.allCases))
        // Gone: nothing.
        var gone = sore
        gone.add(pain(.knee, 0, hour: 11), now: monday, calendar: calendar)
        #expect(gone.areaFilter(now: monday, calendar: calendar) == PainAreaFilter.none)
    }

    @Test func theWeekPlanLeavesOutWhatLoadsAProtectedArea() {
        // The usual week: strength Monday and Wednesday, cycling Tuesday, upper body Thursday.
        #expect(kinds(week(PainAreaFilter.none)) == [[.gymStrength], [.cycling], [.gymStrength], [.gymUpperCore], [], [], []])

        // Knee 5/10: today recovery only; no strength or cycling on any day; swimming and upper body take their places.
        let knee = week(PainAreaFilter(levels: [.knee: 5]), recoveryToday: true)
        #expect(kinds(knee) == [[], [.swimming], [.gymUpperCore], [], [], [], []])
        #expect(knee[0].note == L10n.workouts(.en).painStopMessage)

        // Lower back 6/10: no strength and no upper body & core (rows, planks) on any day.
        #expect(kinds(week(PainAreaFilter(levels: [.lowerBack: 6]), recoveryToday: true)) == [[], [.cycling], [], [], [], [], []])

        // Knee 2/10: only today keeps off it; strength is back from tomorrow.
        #expect(kinds(week(PainAreaFilter(levels: [.knee: 2])))
                == [[.swimming], [.gymStrength], [.gymUpperCore], [.gymStrength], [], [], []])

        // Whatever is suggested never loads an area protected on its day.
        for filter in [PainAreaFilter(levels: [.knee: 5]), PainAreaFilter(levels: [.ankle: 2, .hamstring: 10])] {
            for (i, day) in week(filter).enumerated() {
                for suggestion in day.suggestions {
                    #expect(filter.allows(suggestion.regions, dayOffset: i), "\(i) \(suggestion.kind)")
                }
            }
        }
    }

    @Test func mobilityLoadsNoAreaAndStays() {
        let everything = PainAreaFilter(levels: Dictionary(uniqueKeysWithValues: BodyRegion.allCases.map { ($0, 10) }))
        let days = week(everything, available: [.mobility, .gymStrength, .swimming])
        #expect(kinds(days) == [[.mobility], [.mobility], [.mobility], [], [], [], []])
    }

    @Test func theBreakPlanHoldsASessionThatLoadsAProtectedArea() {
        var target = PlanWeekTarget(strength: 0, conditioning: 2, upperCore: 1, mobility: 0, intervals: true, teamPaused: true)
        target.layout = [
            BreakDay(weekday: 3, sessions: [BreakSession(slot: .intense, workout: .fourByFour, minutes: 45)]),
            BreakDay(weekday: 5, sessions: [BreakSession(slot: .upperCore, workout: .upperBody, minutes: 41)]),
            BreakDay(weekday: 7, sessions: [BreakSession(slot: .easy, workout: .easyRun, minutes: 40)]),
        ]
        func plan(_ filter: PainAreaFilter) -> [PlannedDay] {
            var c = ActivityPlanContext(today: monday, schedule: WeeklySchedule(sessions: []), fixtures: [], recordedMatches: [],
                                        manualNextMatch: nil, available: [], readiness: .green, lastNightHours: 8,
                                        loadWellAbove: false, log: [], plan: target)
            c.painFilter = filter
            return ActivitySuggester.week(c, calendar: calendar, language: .en)
        }
        func workouts(_ days: [PlannedDay]) -> [[WorkoutID]] { days.map { $0.suggestions.compactMap(\.workout) } }
        #expect(workouts(plan(PainAreaFilter.none)) == [[], [.fourByFour], [], [.upperBody], [], [.easyRun], []])
        let held = plan(PainAreaFilter(today: [], later: [.hamstring]))
        #expect(workouts(held) == [[], [], [], [.upperBody], [], [.easyRun], []])
        #expect(held[1].note == L10n.workouts(.en).blockSore(BodyRegion.hamstring.title(in: .en)))
        #expect(held[0].note == BreakStrings.strings(.en).noteFreeDay)
    }
}
