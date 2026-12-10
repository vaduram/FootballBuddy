@testable import AppCore
import Foundation
import Testing

/// WORKOUTS.md §3.2 and §4.1 as a table of inputs and literal answers, with the history the weekly caps and the
/// one-hard-extra rule need. The numbers are the document's (minutes, thresholds), not the code's constants.
struct WorkoutRulesLiteralTests {
    static let day = AdviceWorld.now

    static func context(to: Int? = nil, since: Int? = nil, team: Bool = false, perWeek: Int = 2, _ readiness: ReadinessLevel = .green,
                        night: Double? = nil, soreness: Int? = nil, rest: TrainingType? = nil, fatigue: Bool = false, streak: Int = 0,
                        load: Double? = nil, pain: [BodyRegion: Int] = [:]) -> WorkoutDayContext {
        WorkoutDayContext(day: day, daysToMatch: to, daysSinceMatch: since, teamSession: team, teamSessionsPerWeek: perWeek,
                          readiness: readiness, lastNightHours: night, soreness: soreness, restCeiling: rest,
                          fatigueRecoveryThisWeek: fatigue, hardDayStreak: streak, loadRatio: load, pain: pain)
    }

    static func done(_ id: WorkoutID, hoursAgo: Int = 30) -> ActivityLogEntry {
        let workout = WorkoutCatalog.workout(id)
        return ActivityLogEntry(day: day.addingTimeInterval(-Double(hoursAgo) * 3600), kind: workout.logKind, done: true, workout: id, minutes: 30)
    }

    static func evaluate(_ id: WorkoutID, _ c: WorkoutDayContext, week: [ActivityLogEntry] = [], today: [ActivityLogEntry] = [],
                         lastDay: [ActivityLogEntry] = []) -> WorkoutAvailability {
        WorkoutRules.evaluate(WorkoutCatalog.workout(id), on: c, progress: WorkoutProgress(level: 1, levels: 3, exposures: 6, lastDone: nil,
                                                                                         step: .start, phase: .standard, deloadWeek: false),
                              history: WorkoutHistory(week: week, today: today, lastDay: lastDay))
    }

    struct Row: Sendable, CustomTestStringConvertible {
        var id: WorkoutID
        var context: WorkoutDayContext
        var week: [ActivityLogEntry] = []
        var today: [ActivityLogEntry] = []
        var expected: WorkoutBlock?
        var label: String
        var testDescription: String { "\(id.code) \(label)" }
    }

    /// `expected == nil` means allowed.
    static let rows: [Row] = [
        // A. Match calendar
        Row(id: .easyRun, context: context(to: 0), expected: .matchDay, label: "match day"),
        Row(id: .easySpin, context: context(since: 0), expected: .matchDay, label: "day of the last match"),
        Row(id: .mobility, context: context(to: 1), expected: nil, label: "MD-1 mobility"),
        Row(id: .easyRun, context: context(to: 1), expected: .matchTomorrow, label: "MD-1 run"),
        Row(id: .easySpin, context: context(to: 1), expected: .matchTomorrow, label: "MD-1 spin"),
        Row(id: .easyRun, context: context(to: 2), expected: nil, label: "MD-2 easy run"),
        Row(id: .heavyLegs, context: context(to: 2), expected: .beforeMatch(needed: 3), label: "MD-2 heavy legs"),
        Row(id: .fourByFour, context: context(to: 2), expected: .beforeMatch(needed: 3), label: "MD-2 intervals"),
        Row(id: .upperBody, context: context(to: 2), expected: nil, label: "MD-2 upper body"),
        Row(id: .heavyLegs, context: context(to: 3), expected: nil, label: "MD-3 heavy legs"),
        Row(id: .fourByFour, context: context(to: 3), expected: nil, label: "MD-3 intervals"),
        Row(id: .heavyLegs, context: context(to: 3), today: [done(.fourByFour, hoursAgo: 4)], expected: .oneHardPerDay,
            label: "MD-3 second hard extra the same day"),
        Row(id: .heavyLegs, context: context(to: 4), today: [done(.fourByFour, hoursAgo: 4)], expected: nil,
            label: "MD-4 two hard extras are fine"),
        Row(id: .easyRun, context: context(since: 1), expected: .dayAfterMatch, label: "MD+1 easy run"),
        Row(id: .easySpin, context: context(since: 1), expected: nil, label: "MD+1 spin"),
        Row(id: .upperBody, context: context(since: 1), expected: .dayAfterMatch, label: "MD+1 upper body"),
        Row(id: .upperBody, context: context(since: 2), expected: nil, label: "MD+2 upper body"),
        Row(id: .heavyLegs, context: context(since: 2), expected: .afterMatch(needed: 3), label: "MD+2 heavy legs"),
        Row(id: .upperBody, context: context(since: 2, team: true), expected: .teamAfterMatch, label: "MD+2 team day upper body"),
        Row(id: .mobility, context: context(since: 2, team: true), expected: nil, label: "MD+2 team day mobility"),
        Row(id: .heavyLegs, context: context(since: 3), expected: nil, label: "MD+3 green"),
        Row(id: .heavyLegs, context: context(since: 3, .orange), expected: .notReadyAfterMatch, label: "MD+3 orange"),
        Row(id: .heavyLegs, context: context(since: 3, soreness: 2), expected: .notReadyAfterMatch, label: "MD+3 soreness 2/5"),
        Row(id: .heavyLegs, context: context(since: 3, soreness: 3), expected: nil, label: "MD+3 soreness 3/5"),
        Row(id: .easyRun, context: context(to: 3, since: 1), expected: .congested, label: "matches 4 days apart"),
        Row(id: .easyRun, context: context(to: 4, since: 1), expected: .dayAfterMatch, label: "matches 5 days apart are not congested"),
        Row(id: .upperBody, context: context(to: 2, since: 2), expected: nil, label: "congested: upper body stays"),
        // R7-lite
        Row(id: .acceleration, context: context(to: 2, since: 3), expected: nil, label: "MD-2 speed primer, green"),
        Row(id: .acceleration, context: context(to: 2, since: 3, .orange), expected: .speedLiteNeedsGreen, label: "MD-2 speed primer, orange"),
        Row(id: .acceleration, context: context(to: 2, since: 2), expected: .congested, label: "MD-2 speed primer, matches 4 days apart"),
        Row(id: .acceleration, context: context(to: 2, since: 4, soreness: 2), expected: .soreLegs,
            label: "MD-2 speed primer, sore legs"),
        // B. State overlays
        Row(id: .easySpin, context: context(.red), expected: nil, label: "red: recovery stays"),
        Row(id: .easyRun, context: context(.red), expected: .readinessRed, label: "red: easy run"),
        Row(id: .fourByFour, context: context(.orange), expected: .readinessOrange, label: "orange: intervals"),
        Row(id: .easyRun, context: context(.orange), expected: nil, label: "orange: easy run"),
        Row(id: .fourByFour, context: context(night: 6), expected: .shortNight, label: "6 h of sleep: intervals"),
        Row(id: .fourByFour, context: context(night: 6.5), expected: nil, label: "6.5 h of sleep: intervals"),
        Row(id: .fourByFour, context: context(soreness: 2), expected: .soreLegs, label: "soreness 2/5: intervals"),
        Row(id: .fourByFour, context: context(soreness: 3), expected: nil, label: "soreness 3/5: intervals"),
        Row(id: .easySpin, context: context(rest: .recovery), expected: nil, label: "rest day: spin"),
        Row(id: .easyRun, context: context(rest: .recovery), expected: .restDay(.recovery), label: "rest day: easy run"),
        Row(id: .fourByFour, context: context(rest: .light), expected: .restDay(.light), label: "light ceiling: intervals"),
        Row(id: .easyRun, context: context(rest: .light), expected: nil, label: "light ceiling: easy run"),
        Row(id: .heavyLegs, context: context(fatigue: true), expected: nil, label: "recovery week: the first strength stays"),
        Row(id: .heavyLegs, context: context(fatigue: true), week: [done(.heavyLegs, hoursAgo: 80)], expected: .restDay(.recovery),
            label: "recovery week: the second strength goes"),
        Row(id: .fourByFour, context: context(fatigue: true), expected: .restDay(.recovery), label: "recovery week: intervals"),
        Row(id: .plyometrics, context: context(fatigue: true), expected: .restDay(.recovery), label: "recovery week: jumps"),
        Row(id: .fourByFour, context: context(load: 1.3), expected: nil, label: "load exactly 1.3"),
        Row(id: .fourByFour, context: context(load: 1.31), expected: .loadHigh, label: "load above 1.3: intervals"),
        Row(id: .heavyLegs, context: context(load: 1.31), expected: nil, label: "load above 1.3: the one strength stays"),
        Row(id: .heavyLegs, context: context(load: 1.31), week: [done(.heavyLegs, hoursAgo: 80)], expected: .loadHigh,
            label: "load above 1.3: the second strength goes"),
        Row(id: .fourByFour, context: context(streak: 1), expected: nil, label: "one hard day behind"),
        Row(id: .fourByFour, context: context(streak: 2), expected: .hardStreak(2), label: "two hard days behind"),
        Row(id: .easyRun, context: context(streak: 3), expected: nil, label: "streak does not stop easy work"),
        // Team days
        Row(id: .fourByFour, context: context(team: true, perWeek: 2), expected: .teamDay, label: "team day: intervals"),
        Row(id: .fourByFour, context: context(team: true, perWeek: 3), expected: .teamCarriesIntervals(teamSessions: 3),
            label: "three team sessions: intervals"),
        Row(id: .heavyLegs, context: context(team: true), expected: nil, label: "team day: strength"),
        // D. Weekly caps
        Row(id: .heavyLegs, context: context(perWeek: 1), week: [done(.heavyLegs, hoursAgo: 80)], expected: nil, label: "T=1: second strength"),
        Row(id: .heavyLegs, context: context(perWeek: 1), week: [done(.heavyLegs, hoursAgo: 80), done(.heavyLegs, hoursAgo: 150)],
            expected: .weeklyLimit(2), label: "T=1: third strength"),
        Row(id: .heavyLegs, context: context(perWeek: 2), week: [done(.heavyLegs, hoursAgo: 80)], expected: .weeklyLimit(1),
            label: "T=2: second strength"),
        Row(id: .heavyLegs, context: context(perWeek: 3), week: [done(.heavyLegs, hoursAgo: 80)], expected: .weeklyLimit(1),
            label: "T=3: second strength"),
        Row(id: .fourByFour, context: context(perWeek: 1), week: [done(.fifteenFifteen, hoursAgo: 80)], expected: nil,
            label: "T=1: second intervals"),
        Row(id: .fourByFour, context: context(perWeek: 2), week: [done(.fifteenFifteen, hoursAgo: 80)], expected: .weeklyLimit(1),
            label: "T=2: second intervals"),
        Row(id: .easyRun, context: context(), today: [done(.easyRun, hoursAgo: 3)], expected: .alreadyDone, label: "the same workout twice"),
        // C. Pain gate
        Row(id: .easyRun, context: context(pain: [.calf: 3]), expected: .sore(.calf), label: "calf 3/10: run"),
        Row(id: .easyRun, context: context(pain: [.calf: 4]), expected: .painStop, label: "calf 4/10: run"),
        Row(id: .easySpin, context: context(pain: [.calf: 4]), expected: nil, label: "calf 4/10: spin is a recovery option that spares the calf"),
        Row(id: .mobility, context: context(pain: [.calf: 4]), expected: nil, label: "calf 4/10: mobility"),
        Row(id: .upperBody, context: context(pain: [.calf: 1]), expected: nil, label: "calf 1/10: upper body"),
    ]

    @Test(arguments: rows)
    func tableAnswer(_ row: Row) {
        let result = Self.evaluate(row.id, row.context, week: row.week + row.today, today: row.today)
        #expect(result.block == row.expected, "\(row.testDescription): \(String(describing: result))")
    }

    @Test func tableCoversBothAnswers() {
        #expect(Self.rows.filter { $0.expected == nil }.count >= 20)
        #expect(Self.rows.filter { $0.expected != nil }.count >= 35)
    }

    // MARK: Minutes and notes, with literal numbers

    @Test func minutesFollowTheDocument() throws {
        let easyRun = WorkoutCatalog.workout(.easyRun)
        let md2 = try #require(Self.evaluate(.easyRun, Self.context(to: 2)).permit)
        #expect(md2.minutes(for: easyRun).upperBound == 30, "MD-2 easy at most 30 min")
        let md1 = try #require(Self.evaluate(.mobility, Self.context(to: 1)).permit)
        #expect(md1.minutes(for: WorkoutCatalog.workout(.mobility)).upperBound <= 15, "MD-1 mobility at most 15 min")
        let spin = try #require(Self.evaluate(.easySpin, Self.context(since: 1)).permit)
        #expect(spin.minutes(for: WorkoutCatalog.workout(.easySpin)).upperBound <= 25)
        let light = try #require(Self.evaluate(.easyRun, Self.context(rest: .light)).permit)
        let free = try #require(Self.evaluate(.easyRun, Self.context()).permit)
        #expect(light.minutesScale == 0.8)
        #expect(free.minutesScale == 1)
        let loaded = try #require(Self.evaluate(.easyRun, Self.context(load: 1.5)).permit)
        #expect(loaded.minutesScale == 0.9)
        let lite = try #require(Self.evaluate(.acceleration, Self.context(to: 2, since: 3)).permit)
        #expect(lite.variant == .speedLite)
    }

    @Test func runningAfterHeavyLegsSuggestsTheBike() throws {
        let strength = Self.done(.heavyLegs, hoursAgo: 20)
        let permit = try #require(Self.evaluate(.fourByFour, Self.context(), lastDay: [strength]).permit)
        #expect(permit.notes.contains(.considerBike))
        let plain = try #require(Self.evaluate(.fourByFour, Self.context()).permit)
        #expect(!plain.notes.contains(.considerBike))
    }

    // MARK: Invariants without the code's constants

    /// With everything else equal, a worse morning never allows a longer workout, and never opens a blocked one.
    @Test func anOrangeMorningNeverGivesMoreThanAGreenOne() {
        var compared = 0
        for workout in WorkoutCatalog.all {
            for to in [nil, 2, 3, 5] as [Int?] {
                for since in [nil, 1, 3, 6] as [Int?] {
                    for rest in [nil, TrainingType.light] {
                        for load in [nil, 1.5] as [Double?] {
                            let green = WorkoutRules.evaluate(workout, on: Self.context(to: to, since: since, .green, rest: rest, load: load))
                            let orange = WorkoutRules.evaluate(workout, on: Self.context(to: to, since: since, .orange, rest: rest, load: load))
                            guard let orangePermit = orange.permit else { continue }
                            compared += 1
                            guard let greenPermit = green.permit else {
                                Issue.record("\(workout.id.code) to \(String(describing: to)) since \(String(describing: since)): open on orange, blocked on green")
                                continue
                            }
                            #expect(orangePermit.minutes(for: workout).upperBound <= greenPermit.minutes(for: workout).upperBound,
                                    "\(workout.id.code) to \(String(describing: to)) since \(String(describing: since))")
                        }
                    }
                }
            }
        }
        #expect(compared > 200)
    }

    // MARK: Progression: an unrated session is neither a step up nor a failure

    @Test func twoUnratedSessionsDoNotAdvanceButTwoRatedOnesDo() throws {
        let calendar = AdviceWorld.calendar
        let workout = try #require(WorkoutCatalog.all.first { $0.levels.count > 1 && !$0.restartsAtFirstLevel })
        func session(_ daysAgo: Int, effort: Int?) -> ActivityLogEntry {
            ActivityLogEntry(day: AdviceWorld.day(-daysAgo, hour: 18), kind: workout.logKind, done: true, workout: workout.id, minutes: 30, effort: effort)
        }
        let target = workout.targetEffort.lowerBound
        func level(_ log: [ActivityLogEntry]) -> Int {
            WorkoutProgression.progress(workout, log: log, on: AdviceWorld.now, calendar: calendar).level
        }
        #expect(level([]) == 0)
        #expect(level([session(6, effort: nil), session(3, effort: nil), session(1, effort: nil)]) == 0, "unrated sessions never advance")
        #expect(level([session(3, effort: target), session(1, effort: target)]) == 1, "two rated sessions at target advance one level")
        #expect(level([session(6, effort: target), session(3, effort: nil), session(1, effort: target)]) == 1, "an unrated one in between does not break the run")
        #expect(level([session(6, effort: target), session(3, effort: workout.targetEffort.upperBound + 1), session(1, effort: target)]) == 0,
                "a session above the target breaks the run")
    }
}
