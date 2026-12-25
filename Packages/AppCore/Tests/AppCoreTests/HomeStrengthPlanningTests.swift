@testable import AppCore
import Foundation
import Testing

/// Home strength in the week (docs/research/HOME_STRENGTH.md §4). Day 0 is Monday 1 June 2026; "Saturdays" are days 5, 12, …
struct HomeStrengthPlanningTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)

    func day(_ offset: Int, hour: Int = 0) -> Date {
        let monday = calendar.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: hour))!
        return calendar.date(byAdding: .day, value: offset, to: monday)!
    }

    static let saturdays = [-9, -2, 5, 12, 19, 26]
    let settings = HomeStrengthSettings(areas: HomeStrength.areas)

    func planner(_ today: Int = 0, matches: [Int] = saturdays, team: [Int] = [], log: [ActivityLogEntry] = [],
                 pain: [BodyRegion: Int] = [:], red: [Int] = []) -> WorkoutPlanner {
        let sessions = team.map { TeamSession(weekday: $0, startMinutes: 18 * 60) }
        return WorkoutPlanner(today: day(today, hour: 9), calendar: calendar, matchDays: Set(matches.map { day($0) }),
                              schedule: WeeklySchedule(sessions: sessions), readiness: .green, pain: pain, log: log,
                              redMornings: Set(red.map { day($0) }))
    }

    func home(_ areas: [BodyRegion], _ offset: Int, level: Int = 1, effort: Int? = 4, partial: Bool? = nil,
              copenhagen: Bool = false) -> ActivityLogEntry {
        ActivityLogEntry(day: day(offset, hour: 8), kind: .gymUpperCore, done: true, workout: .homeRoutine, minutes: 17, effort: effort,
                         partial: partial, home: HomeStrengthTag(areas: areas, levels: areas.map { _ in level }, copenhagen: copenhagen))
    }

    func card(_ id: WorkoutID, _ offset: Int) -> ActivityLogEntry {
        ActivityLogEntry(day: day(offset, hour: 8), kind: .gymUpperCore, done: true, workout: id, minutes: 12, effort: 4)
    }

    func gymLegs(_ offset: Int) -> ActivityLogEntry {
        ActivityLogEntry(day: day(offset, hour: 8), kind: .gymStrength, done: true, workout: .heavyLegs, minutes: 40, effort: 7)
    }

    func block(_ area: BodyRegion, _ planner: WorkoutPlanner) -> HomeBlock? {
        planner.homeAvailability(area, settings: settings).block
    }

    func fits(_ area: BodyRegion, _ planner: WorkoutPlanner) -> Bool { block(area, planner) == nil }

    // MARK: Windows

    /// Monday is MD+2 (and MD-5); Sunday MD+1; the next match is on day 5.
    @Test func theSessionDaysOfASaturdayPlayer() {
        // With two earlier groin sessions, so the first-sessions window is past.
        let past = [home([.groin], -12), home([.groin], -5)]
        let expected: [BodyRegion: [Int]] = [
            .ankle: [-1, 0, 1, 2, 3], .lowerBack: [-1, 0, 1, 2, 3], .hip: [0, 1, 2, 3], .calf: [0, 1, 2, 3], .groin: [0, 1, 2, 3],
            .knee: [1, 2], .hamstring: [1, 2],
        ]
        for (area, days) in expected {
            let got = (-1...5).filter { fits(area, planner($0, log: past)) }
            #expect(got == days, "\(area): \(got)")
        }
    }

    @Test func theFirstGroinSessionsKeepFourDaysToTheMatch() {
        #expect((0...4).filter { fits(.groin, planner($0)) } == [0, 1])
    }

    @Test func nothingTheDayBeforeOrOnAMatchDay() {
        for area in HomeStrength.areas {
            #expect(!fits(area, planner(4)) && !fits(area, planner(5)), "\(area)")
        }
    }

    @Test func twoDaysAfterAMatchWithTrainingOnlyAnkleAndTrunkWithoutHops() throws {
        let p = planner(0, team: [2])
        #expect(HomeStrength.areas.filter { fits($0, p) } == [.ankle, .lowerBack])
        let level3 = levelled(.ankle, to: 3)
        let limited = planner(0, team: [2], log: level3)
        #expect(limited.homeProgress(.ankle).level == 3)
        let routine = try #require(limited.homeSession(HomeStrengthSettings(areas: [.ankle])).routine)
        #expect(routine.items.contains { $0.slot == .ankleControl && $0.dose.exercise == .singleLegDeadlift })
        let later = try #require(planner(1, team: [2], log: level3).homeSession(HomeStrengthSettings(areas: [.ankle])).routine)
        #expect(later.items.contains { $0.dose.exercise == .smallHops })
    }

    @Test func theCalfBackpackStaysThreeDaysFromTheMatch() throws {
        let log = levelled(.calf, to: 3)
        let settings = HomeStrengthSettings(areas: [.calf], equipment: [.household])
        func first(_ today: Int) throws -> HomeItem {
            try #require(planner(today, log: log).homeSession(settings).routine?.items.first)
        }
        #expect(try first(2).dose.load == .backpack)
        #expect(try first(3).dose.load == .ownWeight && first(3).dose.exercise == .stepCalfRaise)
    }

    // MARK: Weekly maximums and consecutive days

    @Test func noTwoDaysInARowForOneArea() {
        for area in [BodyRegion.ankle, .hip] {
            #expect(block(area, planner(2, log: [home([area], 1)])) == .areaRecently)
            #expect(fits(area, planner(3, log: [home([area], 1)])))
        }
        // The area's card counts too.
        #expect(block(.ankle, planner(2, log: [card(.ankleBalance, 1)])) == .areaRecently)
    }

    @Test func theWeeksMaximumPerArea() {
        #expect(block(.hip, planner(3, matches: [5, 12], log: [home([.hip], -1)])) == nil)
        #expect(block(.knee, planner(2, log: [home([.knee], 0)])) == .workout(.weeklyLimit(1)))
        #expect(block(.knee, planner(2, log: [card(.kneeStrength, 0)])) == .workout(.weeklyLimit(1)))
        #expect(block(.hip, planner(3, log: [home([.hip], 0), home([.hip], 1)])) == .workout(.weeklyLimit(2)))
        // Without matches: hip three times, knee twice.
        #expect(fits(.hip, planner(4, matches: [], log: [home([.hip], 0), home([.hip], 2)])))
        #expect(fits(.knee, planner(4, matches: [], log: [home([.knee], 0)])))
        #expect(block(.knee, planner(4, matches: [], log: [home([.knee], 0), home([.knee], 2)])) == .workout(.weeklyLimit(2)))
    }

    @Test func threeSessionsAWeekTwoWithABusyTeam() {
        let two = [home([.ankle], 0), home([.lowerBack], 0)]
        #expect(fits(.hip, planner(2, matches: [], log: two)))
        #expect(block(.hip, planner(3, matches: [], log: two + [home([.calf], 1)])) == .weekDone)
        #expect(block(.hip, planner(2, matches: [], team: [2, 4, 6], log: two)) == .weekDone)
    }

    @Test func theCardsCountHomeSessionsOfTheirArea() {
        let log = [home([.knee], 0), home([.knee], 2)]
        let p = planner(4, matches: [], log: log)
        #expect(p.availability(.kneeStrength).block == .weeklyLimit(2))
        #expect(planner(4, matches: [], log: [home([.hip], 0), home([.hip], 2)]).availability(.kneeStrength).isAllowed)
    }

    // MARK: Nordic, gym legs, Copenhagen

    @Test func noHamstringOnTheNordicDayOrTheDayAfter() {
        let nordic = card(.nordic, 1)
        #expect(block(.hamstring, planner(1, matches: [], log: [nordic])) == .nordic)
        #expect(block(.hamstring, planner(2, matches: [], log: [nordic])) == .nordic)
        #expect(fits(.hamstring, planner(3, matches: [], log: [nordic])))
        var withElevenPlus = planner(2, matches: [])
        withElevenPlus.elevenPlusDays = [day(1)]
        #expect(block(.hamstring, withElevenPlus) == .nordic)
    }

    @Test func gymLegsReplaceTheWeeksKneeAndHamstringSession() {
        for area in [BodyRegion.knee, .hamstring] {
            #expect(block(area, planner(1, log: [gymLegs(0)])) == .gymLegs)
            #expect(block(area, planner(2, log: [gymLegs(0)])) == .workout(.weeklyLimit(1)))
            #expect(fits(area, planner(3, matches: [], log: [gymLegs(0)])))
        }
        for area in [BodyRegion.ankle, .hip, .groin, .lowerBack] {
            #expect(fits(area, planner(1, log: [gymLegs(0)])), "\(area)")
        }
    }

    @Test func copenhagenInLevelThreeFollowsItsOwnLimit() throws {
        let log = levelled(.groin, to: 3)
        let settings = HomeStrengthSettings(areas: [.groin], equipment: [.household])
        func moving(_ extra: [ActivityLogEntry], today: Int = 1) throws -> Exercise {
            let p = planner(today, log: log + extra)
            return try #require(p.homeSession(settings).routine?.items.first?.dose.exercise)
        }
        #expect(try moving([]) == .copenhagenShort)
        // Too near the match, or the week's one Copenhagen used: side-lying adduction.
        #expect(try moving([], today: 3) == .sideLyingAdduction)
        #expect(try moving([home([.groin], 0, level: 3, copenhagen: true)], today: 2) == .sideLyingAdduction)
        #expect(planner(2, log: [home([.groin], 0, copenhagen: true)]).history(0).count(WorkoutCategory.copenhagen) == 1)
        // The card's build-up allows two a week, so the home one leaves room for one.
        let twice = [home([.groin], 0, copenhagen: true), card(.copenhagen, 1)]
        #expect(planner(2, matches: [], log: twice).availability(.copenhagen).block == .weeklyLimit(2))
        // Side-lying adduction at home is not a Copenhagen; in a gym set it still is.
        #expect(planner(2, log: [home([.groin], 0)]).history(0).count(WorkoutCategory.copenhagen) == 0)
        #expect(GymCatalog.programme(of: .sideLyingAdduction) == .copenhagen)
    }

    @Test func noGroinOnTheDayOfTheCopenhagenCard() {
        #expect(block(.groin, planner(1, matches: [], log: [card(.copenhagen, 1)])) == .copenhagenDay)
    }

    // MARK: Pain and the day

    @Test func painOnlyBlocks() {
        #expect(block(.ankle, planner(1, pain: [.ankle: 1])) == .workout(.sore(.ankle)))
        // The hinge loads the back of the thigh and the ankle.
        #expect(block(.ankle, planner(1, pain: [.hamstring: 2])) == .workout(.sore(.hamstring)))
        #expect(fits(.lowerBack, planner(1, pain: [.ankle: 2])))
        for area in HomeStrength.areas { #expect(block(area, planner(1, pain: [.other: 4])) == .workout(.painStop), "\(area)") }
        // A sore area never picks or opens anything.
        let off = planner(1, pain: [.knee: 3]).homeSession(HomeStrengthSettings())
        #expect(off.routine == nil && off.blocked.isEmpty)
        let picked = planner(1, pain: [.knee: 3]).homeSession(HomeStrengthSettings(areas: [.calf]))
        #expect(picked.routine?.areas == [.calf])
    }

    @Test func illnessRests() {
        var p = planner(1)
        p.ill = true
        for area in HomeStrength.areas { #expect(block(area, p) == .workout(.ill)) }
    }

    @Test func theDayOverridesAsForOtherExtras() throws {
        var tired = planner(1)
        tired.restCeiling = .light
        let lighter = try #require(tired.homeSession(HomeStrengthSettings(areas: [.hip])).routine)
        #expect(lighter.items.map(\.dose.sets) == [1, 2, 1, 1])
        var red = planner(1)
        red.readiness = .red
        #expect(block(.hip, red) == .workout(.readinessRed))
        #expect(fits(.ankle, red))
    }

    @Test func noHopsTheDayAfterAMatch() throws {
        let p = planner(-1, log: levelled(.ankle, to: 3).map { entry in
            var entry = entry
            entry.day = calendar.date(byAdding: .day, value: -1, to: entry.day)!
            return entry
        })
        let routine = try #require(p.homeSession(HomeStrengthSettings(areas: [.ankle])).routine)
        #expect(routine.levels == [3] && !routine.items.contains { $0.dose.exercise == .smallHops })
    }

    @Test func threeOrMoreAreasTakeTurns() throws {
        let three = HomeStrengthSettings(areas: [.ankle, .hip, .lowerBack])
        let first = planner(0, matches: []).homeSession(three)
        #expect(first.routine?.areas == [.ankle, .hip])
        let second = planner(2, matches: [], log: [home([.ankle, .hip], 0)]).homeSession(three)
        #expect(second.routine?.areas == [.lowerBack, .ankle])
    }

    @Test func aBlockedAreaLeavesTheOtherItsFullSession() throws {
        let session = planner(3).homeSession(HomeStrengthSettings(areas: [.knee, .ankle]))
        #expect(session.routine?.areas == [.ankle] && session.routine?.items.count == 4)
        #expect(session.blocked[.knee] != nil)
    }

    @Test func aTeamDaySaysAfterTraining() {
        let p = planner(1, team: [3])
        #expect(p.homeSession(HomeStrengthSettings(areas: [.ankle])).timing == .afterTeam)
    }

    // MARK: Progression

    /// Enough completed sessions, two weeks apart at most, to reach `level`; the last one a week before day 0.
    func levelled(_ area: BodyRegion, to level: Int) -> [ActivityLogEntry] {
        let count = (level - 1) * 4
        return (0..<count).map { n in home([area], -7 * (count - n) - 1, level: 1 + n / 4) }
    }

    @Test func fourCompletedSessionsMoveOneLevelUp() {
        let three = (1...3).map { home([.ankle], -3 * $0) }
        #expect(planner(log: three).homeProgress(.ankle).level == 1)
        #expect(planner(log: three).homeProgress(.ankle).completed == 3)
        let four = three + [home([.ankle], -12)]
        #expect(planner(log: four).homeProgress(.ankle).level == 2)
        #expect(planner(log: levelled(.ankle, to: 3)).homeProgress(.ankle).level == 3)
        #expect(planner(log: levelled(.ankle, to: 3) + (1...6).map { home([.ankle], -$0, level: 3) }).homeProgress(.ankle).level == 3)
    }

    @Test func aSessionThatWasTooMuchStartsTheCountAgain() {
        let start = [home([.ankle], -12), home([.ankle], -10), home([.ankle], -8)]
        func level(_ last: ActivityLogEntry, red: [Int] = [], pain: [BodyRegion: Int] = [:]) -> Int {
            planner(pain: pain, red: red, log: start + [last]).homeProgress(.ankle).level
        }
        #expect(level(home([.ankle], -3)) == 2)
        #expect(level(home([.ankle], -3, effort: 6)) == 1)
        #expect(level(home([.ankle], -3, effort: nil)) == 1)
        #expect(level(home([.ankle], -3, partial: true)) == 1)
        #expect(level(home([.ankle], -3), red: [-2]) == 1)
        #expect(level(home([.ankle], -3), pain: [.ankle: 1]) == 1)
    }

    func planner(pain: [BodyRegion: Int] = [:], red: [Int] = [], log: [ActivityLogEntry]) -> WorkoutPlanner {
        planner(0, log: log, pain: pain, red: red)
    }

    @Test func fourteenDaysWithoutTheAreaDropOneLevel() {
        let level3 = levelled(.hip, to: 3)
        // The last one is eight days before day 0.
        #expect(planner(5, log: level3).homeProgress(.hip).level == 3)
        #expect(planner(6, log: level3).homeProgress(.hip).level == 2)
        // The card keeps the area going.
        #expect(planner(6, log: levelled(.knee, to: 3) + [card(.kneeStrength, 0)]).homeProgress(.knee).level == 3)
    }

    @Test func theCardsKeepTheirOwnProgression() {
        let log = (1...4).map { home([.knee], -3 * $0) }
        #expect(planner(log: log).progress(WorkoutCatalog.workout(.kneeStrength)).exposures == 0)
        #expect(planner(log: log).progress(WorkoutCatalog.workout(.copenhagen)).exposures == 0)
    }
}
