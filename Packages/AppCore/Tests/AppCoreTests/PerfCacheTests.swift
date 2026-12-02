import Foundation
import Testing
@testable import AppCore

/// The follow-ups of review wave 8 (PERFORMANCE.md V3, V4, V6, V7): the phone keeps the readiness light, the Recovery
/// charts and the adjustment step until their key changes, `reload()` reads the summaries once, and the post-match
/// band no longer depends on the order of a set. Each keeps the results of the code it replaced.
struct PerfCacheTests {
    static let calendar = PerfData.calendar
    /// Sunday 29 November 2026, 10:20: over at 12:20, inside an hour.
    static let sundayKickoff = PerfData.now.addingTimeInterval(-26 * 3600 + 20 * 60)
    static let sundayFixture = AppCore.Fixture(id: "sunday", kickoff: sundayKickoff, opponent: "Sunday", isHome: true)
    static let fixtures = PerfData.fixtures + [sundayFixture]
    /// Apple's resting heart rate, today's value well up: from 14:00 the sign reads it and the light says so.
    static let restingHeartRate: [DailyValue] = PerfData.restingHeartRate.dropLast()
        + [DailyValue(day: PerfData.restingHeartRate[PerfData.restingHeartRate.count - 1].day, value: 75)]

    /// Two months of check-ins, sleep, resting heart rate and HRV; no strap heart rate, so Apple's value and its
    /// 14:00 rule decide the resting sign.
    static func readinessInput(at now: Date) -> ReadinessInput {
        ReadinessInput(now: now, wellness: Array(PerfData.wellness.suffix(60)), sleep: PerfData.sleepNights,
                       restingHeartRate: restingHeartRate, morningHRV: Array(PerfData.morningHRV.suffix(60)),
                       matches: PlayedMatch.from(sessions: PerfData.lightSummaries, fixtures: fixtures, now: now, calendar: calendar))
    }

    // MARK: V3, V4: the readiness key

    /// A field added to `ReadinessInput` needs its place in the key; each field, the hour, the day, the calendar and the
    /// language move it, the minutes inside an hour do not.
    @Test func readinessKeyCoversEveryInput() throws {
        let input = Self.readinessInput(at: PerfData.now)
        #expect(Mirror(reflecting: input).children.compactMap(\.label)
                == ["now", "wellness", "sleep", "restingHeartRate", "morningHeartRate", "morningHRV", "matches"])
        let key = input.key(calendar: Self.calendar, language: .en)
        var changed: [ReadinessInput] = []
        func change(_ edit: (inout ReadinessInput) -> Void) {
            var copy = input
            edit(&copy)
            changed.append(copy)
        }
        change { $0.wellness[$0.wellness.count - 1].mood -= 1 }
        change { $0.sleep[$0.sleep.count - 1].asleepSeconds += 60 }
        change { $0.restingHeartRate[$0.restingHeartRate.count - 1].value += 1 }
        change { $0.morningHeartRate = [DailyValue(day: PerfData.now, value: 50)] }
        change { $0.morningHRV[$0.morningHRV.count - 1].value += 0.01 }
        change { $0.matches.removeLast() }
        change { $0.now = PerfData.now.addingTimeInterval(3600) }
        change { $0.now = PerfData.now.addingTimeInterval(86_400) }
        for other in changed {
            #expect(other.key(calendar: Self.calendar, language: .en) != key)
        }
        #expect(input.key(calendar: Self.calendar, language: .cs) != key)
        var london = Self.calendar
        london.timeZone = try #require(TimeZone(identifier: "Europe/London"))
        #expect(input.key(calendar: london, language: .en) != key)
        var later = input
        later.now = PerfData.now.addingTimeInterval(59 * 60)
        #expect(later.key(calendar: Self.calendar, language: .en) == key)
    }

    /// In 10-minute steps over the moments the clock matters (the fixture's end on Sunday, midnight, 14:00 on Monday):
    /// wherever the key stays the same, the light is the same at every step, and the mornings' levels and the Recovery
    /// charts at its first and last. The key changes every hour and at 12:20 on Sunday, when the fixture is over.
    @Test func equalReadinessKeysGiveEqualResults() throws {
        let calendar = Self.calendar
        let monday = calendar.startOfDay(for: PerfData.now)
        let windows: [(from: Double, hours: Int)] = [(-13, 2), (-1, 2), (12, 3)]
        var groups: [(key: ReadinessInput.Key, steps: [Date])] = []
        for window in windows {
            for step in 0..<(window.hours * 6) {
                let now = monday.addingTimeInterval(window.from * 3600 + Double(step) * 600)
                let key = Self.readinessInput(at: now).key(calendar: calendar, language: .en)
                if let last = groups.last, last.key == key {
                    groups[groups.count - 1].steps.append(now)
                } else {
                    groups.append((key, [now]))
                }
            }
        }
        try #require(groups.map(\.steps.count) == [6, 2, 4, 6, 6, 6, 6, 6])
        var lights: [Readiness] = []
        for group in groups {
            guard let firstStep = group.steps.first, let lastStep = group.steps.last else { continue }
            let first = Self.readinessInput(at: firstStep), last = Self.readinessInput(at: lastStep)
            let light = ReadinessCalculator.evaluate(first, calendar: calendar, language: .en)
            for step in group.steps.dropFirst() {
                let other = ReadinessCalculator.evaluate(Self.readinessInput(at: step), calendar: calendar, language: .en)
                #expect(other == light, "\(step)")
            }
            let from = calendar.date(byAdding: .day, value: -4, to: firstStep) ?? firstStep
            #expect(ReadinessCalculator.levels(first, from: from, calendar: calendar)
                    == ReadinessCalculator.levels(last, from: from, calendar: calendar))
            #expect(RecoveryTrends.all(first, calendar: calendar, days: 2) == RecoveryTrends.all(last, calendar: calendar, days: 2))
            lights.append(light)
        }
        // The sweep reaches the rule that reads the hour: Monday's light changes at 14:00.
        #expect(lights[6] != lights[7])
    }

    // MARK: V3, V4: the phone's caches

    /// Sunday's match, recorded and synced before the fixture's assumed end.
    static let sundayMatch: SessionSummary? = PerfData.lightSummaries.first { $0.kind == .match }.map { match in
        var copy = match
        copy.id = UUID(uuidString: "00000000-0000-0000-0000-0000000005D1") ?? copy.id
        copy.startDate = sundayKickoff
        return copy
    }

    static func phone(now: Date) -> PhoneMirror {
        PhoneMirror(settings: PerfData.settings, summaries: [sundayMatch].compactMap { $0 } + PerfData.lightSummaries,
                    wellness: Array(PerfData.wellness.suffix(60)), sleepNights: PerfData.sleepNights,
                    restingHeartRate: restingHeartRate, morningHRV: Array(PerfData.morningHRV.suffix(60)), morningHeartRate: [],
                    fixtures: fixtures, warmUps: [], activityLog: PerfData.activityLog, painLog: PainLog(),
                    videoTests: VideoTestLog(), now: now, calendar: calendar)
    }

    /// A phone with nothing cached yet and the same state.
    static func fresh(_ phone: PhoneMirror) -> PhoneMirror {
        PhoneMirror(settings: phone.settings, summaries: phone.summaries, wellness: phone.wellness, sleepNights: phone.sleepNights,
                    restingHeartRate: phone.restingHeartRate, morningHRV: phone.morningHRV, morningHeartRate: phone.morningHeartRate,
                    fixtures: phone.fixtures, warmUps: phone.warmUps, activityLog: phone.activityLog, painLog: phone.painLog,
                    videoTests: phone.videoTests, now: phone.now, calendar: phone.calendar)
    }

    /// The phone keeps its caches through the clock and every kind of change Today sees. After each change the adjustment
    /// step is worked out again (each changes something it reads) and the light only when its own data, matches or
    /// clock moved; the second reads come from the caches; and the light, the step and the Recovery charts are what a
    /// phone without caches works out. Sunday's match is recorded, so the fixture's end at 12:20 moves only the next
    /// match day, not the matches played.
    @Test func phoneCachesFollowEveryChange() {
        let calendar = Self.calendar
        let monday = calendar.startOfDay(for: PerfData.now)
        let phone = Self.phone(now: monday.addingTimeInterval(-11 * 3600 - 50 * 60))
        let steps: [(name: String, lightMoves: Bool, change: (PhoneMirror) -> Void)] = [
            ("Sunday 12:10", true, { _ in }),
            ("Sunday 12:30, the fixture is over", false, { $0.now = monday.addingTimeInterval(-11 * 3600 - 30 * 60) }),
            ("Monday 13:50", true, { $0.now = monday.addingTimeInterval(13 * 3600 + 50 * 60) }),
            ("Monday 14:10, today's resting value counts", true, { $0.now = monday.addingTimeInterval(14 * 3600 + 10 * 60) }),
            ("a check-in edited", true, { $0.wellness[$0.wellness.count - 1].soreness = 1 }),
            ("a shorter night", true, { $0.sleepNights[$0.sleepNights.count - 1].asleepSeconds -= 2 * 3600 }),
            ("a lower HRV", true, { $0.morningHRV[$0.morningHRV.count - 1].value -= 0.3 }),
            ("an extra logged", false, {
                $0.activityLog.append(ActivityLogEntry(day: $0.now.addingTimeInterval(-3600), kind: .easyRun, done: true,
                                                       minutes: 50, effort: 7))
            }),
            ("a training arrived", false, {
                var session = $0.summaries[0]
                session.id = UUID(uuidString: "00000000-0000-0000-0000-00000000C0DE") ?? session.id
                session.kind = .training
                session.startDate = $0.now.addingTimeInterval(-3 * 3600)
                $0.summaries.insert(session, at: 0)
            }),
            ("the next match marked important", false, { phone in
                let saturday = MatchSchedule.nextFixture(phone.fixtures, now: phone.now, calendar: calendar)?.kickoff ?? phone.now
                phone.settings.importantMatchDays = [calendar.startOfDay(for: saturday)]
            }),
            ("the coming fixtures deleted", false, { phone in phone.fixtures.removeAll { $0.kickoff > phone.now } }),
            ("a match date set by hand", false, { $0.settings.nextMatchDate = monday.addingTimeInterval(2 * 86_400) }),
            ("marked ill today", true, { $0.wellness[$0.wellness.count - 1].ill = true }),
            ("Tuesday 9:00", true, { $0.now = monday.addingTimeInterval(33 * 3600) }),
        ]
        var lights: Set<String> = []
        for (index, step) in steps.enumerated() {
            let before = phone.counts
            step.change(phone)
            let light = phone.readiness, adjustment = phone.trainingAdjustment
            let lightAgain = phone.readiness, adjustmentAgain = phone.trainingAdjustment
            #expect(lightAgain == light && adjustmentAgain == adjustment, "\(step.name)")
            func worked(_ name: String) -> Int { (phone.counts[name] ?? 0) - (before[name] ?? 0) }
            #expect(worked("readiness") == (step.lightMoves ? 1 : 0), "\(step.name)")
            #expect(worked("trainingAdjustment") == 1, "\(step.name)")
            let fresh = Self.fresh(phone)
            let expectedLight = fresh.readiness, expectedAdjustment = fresh.trainingAdjustment
            #expect(light == expectedLight, "\(step.name)")
            #expect(adjustment == expectedAdjustment, "\(step.name)")
            // The charts cost the most: filled first, then checked after the hour moved and after all the changes.
            if index == 0 {
                _ = phone.recoveryTrends
            } else if index == 3 || index == steps.count - 1 {
                let charts = phone.recoveryTrends, expectedCharts = fresh.recoveryTrends
                #expect(charts == expectedCharts, "\(step.name)")
                #expect(worked("recoveryTrends") == 1, "\(step.name)")
            }
            lights.insert(String(describing: light))
        }
        // The changes reached the light, not only its key.
        #expect(lights.count > 5)
    }

    // MARK: V6: the watch context from the summaries already read

    @Test func watchContextFromLoadedSummariesReadsNothing() throws {
        let (library, store) = try PerfGuardTests.outdatedLibrary()
        let settings = PerfData.settings
        let expected = try library.context(now: PerfData.now, settings: settings)
        let summaries = try library.summaries()
        let before = store.summaryReads
        let context = library.context(now: PerfData.now, settings: settings, summaries: summaries)
        #expect(store.summaryReads == before)
        #expect(context == expected)
    }

    // MARK: V7: the post-match band in a fixed order

    /// The same match days in a set of another size iterate in another order; the totals and the band they give stay
    /// the same to the last bit.
    @Test func postMatchBandDoesNotDependOnTheOrderOfMatchDays() throws {
        let calendar = Self.calendar
        let input = ReadinessInput(now: PerfData.now, wellness: PerfData.wellness,
                                   matches: PlayedMatch.from(sessions: PerfData.lightSummaries, fixtures: [], now: PerfData.now,
                                                             calendar: calendar))
        let context = input.context(calendar: calendar)
        var reordered = Set<Date>(minimumCapacity: 4_096)
        for day in context.matchDays.sorted(by: >) { reordered.insert(day) }
        let other = ReadinessContext(matchDays: reordered, eveningMatchDays: context.eveningMatchDays, illDays: context.illDays)
        try #require(other.matchDays == context.matchDays)
        try #require(Array(other.matchDays) != Array(context.matchDays))
        var checked = 0
        for back in 0..<60 {
            guard let day = calendar.date(byAdding: .day, value: -back, to: calendar.startOfDay(for: PerfData.now)),
                  let offset = context.daysAfterMatch(day, calendar: calendar) else { continue }
            let totals = ReadinessCalculator.postMatchTotals(offset: offset, before: day, entries: input.wellness, context: context,
                                                             calendar: calendar)
            #expect(ReadinessCalculator.postMatchTotals(offset: offset, before: day, entries: input.wellness, context: other,
                                                        calendar: calendar) == totals)
            #expect(RecoveryTrends.checkInBand(day: day, input: input, context: other, calendar: calendar)
                    == RecoveryTrends.checkInBand(day: day, input: input, context: context, calendar: calendar))
            if totals.count >= ReadinessCalculator.postMatchMinMatches { checked += 1 }
        }
        #expect(checked > 3)
    }
}
