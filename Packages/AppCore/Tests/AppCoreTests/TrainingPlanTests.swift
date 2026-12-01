@testable import AppCore
import Foundation
import Testing

/// Week of Monday 30 Nov 2026 (UTC), the team trains Tuesday and Thursday at 18:00.
struct TrainingPlanTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    func day(_ offset: Int, hour: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(offset * 86_400 + hour * 3600)) }

    var tueThu: WeeklySchedule {
        WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
    }

    func match(_ offset: Int) -> AppCore.Fixture { AppCore.Fixture(kickoff: day(offset, hour: 15), opponent: "FK Dubina", isHome: true) }

    func context(fixtures: [AppCore.Fixture] = [], plan: PlanWeekTarget?, readiness: ReadinessLevel = .green,
                 log: [ActivityLogEntry] = []) -> ActivityPlanContext {
        ActivityPlanContext(today: day(0, hour: 8), schedule: tueThu, fixtures: fixtures, recordedMatches: [], manualNextMatch: nil,
                            available: Set(ActivityKind.allCases), readiness: readiness, lastNightHours: 7.5, loadWellAbove: false,
                            log: log, plan: plan)
    }

    func suggestions(_ days: [PlannedDay]) -> [ActivitySuggestion] { days.flatMap(\.suggestions) }

    func suggest(fixtures: [AppCore.Fixture] = [], matches: [Date] = [], lastFootball: Date? = nil, current: TrainingPlan? = nil,
                 dismissed: PlanDismissal? = nil) -> PlanSuggestion? {
        TrainingPlanner.suggest(today: day(0, hour: 9), fixtures: fixtures, recordedMatches: matches, lastFootball: lastFootball,
                                current: current, dismissed: dismissed, calendar: calendar, language: .en)
    }

    // MARK: Templates

    @Test func preseasonBuildsUpAndEndsLighter() {
        func focuses(_ n: Int) -> [PlanFocus] {
            (0..<n).map { TrainingPlanner.week(.preseason, index: $0, of: n, teamPerWeek: 2).focus }
        }
        #expect(focuses(5) == [.base, .base, .build, .build, .sharpen])
        // PLANNING.md R8: two base weeks (strength re-introduced twice a week) before intervals.
        #expect(focuses(4) == [.base, .base, .build, .sharpen])
        #expect(focuses(3) == [.base, .build, .sharpen])
        let build = TrainingPlanner.week(.preseason, index: 2, of: 5, teamPerWeek: 2).target
        let sharpen = TrainingPlanner.week(.preseason, index: 4, of: 5, teamPerWeek: 2).target
        let base = TrainingPlanner.week(.preseason, index: 0, of: 5, teamPerWeek: 2).target
        #expect(build.intervals && !base.intervals)
        #expect(sharpen.total < build.total)
        #expect(sharpen.intervals)
        #expect(sharpen.minutesScale < 1)
    }

    @Test func manyTeamSessionsLeaveTheRunningToTheTeam() {
        let three = TrainingPlanner.week(.preseason, index: 2, of: 5, teamPerWeek: 3).target
        let four = TrainingPlanner.week(.preseason, index: 2, of: 5, teamPerWeek: 4).target
        #expect(three.conditioning == 1)
        #expect(four.conditioning == 0)
        #expect(!three.intervals)
        #expect(three.strength == 2)
    }

    @Test func inSeasonMatchesTheUsualWeek() {
        let two = TrainingPlanner.week(.inSeason, index: 7, of: nil, teamPerWeek: 2)
        let one = TrainingPlanner.week(.inSeason, index: 0, of: nil, teamPerWeek: 1).target
        #expect(two.focus == .maintain)
        #expect(two.target.strength == 1 && two.target.conditioning == 1 && !two.target.intervals)
        #expect(one.strength == 2 && one.intervals)
    }

    @Test func breakStartsWithARestWeekAndKeepsIntensity() {
        let first = TrainingPlanner.week(.seasonBreak, index: 0, of: nil, teamPerWeek: 2)
        let later = TrainingPlanner.week(.seasonBreak, index: 3, of: nil, teamPerWeek: 4)
        #expect(first.focus == .recharge)
        #expect(first.target.strength == 0 && !first.target.intervals)
        #expect(later.focus == .keepFit)
        // LEVEL_AND_OFFSEASON.md §2.3: the minimal dose, two short hard sessions and one strength session.
        #expect(later.target.intervals && later.target.strength == 1 && later.target.conditioning == 2 && later.target.upperCore == 0)
        #expect(later.target.hardSessions == 2)
        #expect(first.target.teamPaused && later.target.teamPaused)
    }

    @Test func comebackStartsShortAndEasy() {
        let focuses = (0..<3).map { TrainingPlanner.week(.comeback, index: $0, of: 3, teamPerWeek: 2).focus }
        let short = (0..<2).map { TrainingPlanner.week(.comeback, index: $0, of: 2, teamPerWeek: 2).focus }
        #expect(focuses == [.easeIn, .rebuild, .backToNormal])
        #expect(short == [.easeIn, .backToNormal])
        let first = TrainingPlanner.week(.comeback, index: 0, of: 3, teamPerWeek: 2).target
        #expect(!first.intervals && first.minutesScale == 0.7)
    }

    @Test func easingRemovesIntervalsAndASession() {
        let build = TrainingPlanner.week(.preseason, index: 2, of: 5, teamPerWeek: 2).target
        let (load, loadEase) = TrainingPlanner.ease(build, readiness: .green, loadWellAbove: true)
        #expect(loadEase == .load)
        #expect(load.conditioning == build.conditioning - 1 && load.strength == 1 && !load.intervals)
        let (red, redEase) = TrainingPlanner.ease(build, readiness: .red, loadWellAbove: false)
        #expect(redEase == .readinessRed)
        // Graded (PLANNING.md R13): red takes out the hardest extras (intervals, a second strength, one run) and shortens.
        #expect(red.conditioning == build.conditioning - 1 && red.upperCore == build.upperCore && !red.intervals && red.strength == 1)
        #expect(red.minutesScale < build.minutesScale)
        let (orange, orangeEase) = TrainingPlanner.ease(build, readiness: .orange, loadWellAbove: false)
        #expect(orangeEase == .readinessOrange)
        #expect(!orange.intervals && orange.conditioning == build.conditioning)
        let (same, noEase) = TrainingPlanner.ease(build, readiness: .green, loadWellAbove: false)
        #expect(noEase == nil)
        #expect(same == build)
    }

    // MARK: Week plan with a plan

    @Test func aBuildWeekAsksForMoreThanTheDefaults() {
        let build = TrainingPlanner.week(.preseason, index: 2, of: 5, teamPerWeek: 2).target
        let withPlan = suggestions(ActivitySuggester.week(context(plan: build), calendar: calendar, language: .en))
        let without = suggestions(ActivitySuggester.week(context(plan: nil), calendar: calendar, language: .en))
        #expect(withPlan.filter { $0.kind == .gymStrength }.count == 2)
        #expect(withPlan.filter { $0.kind == .intervals }.count == 1)
        #expect(withPlan.filter { $0.kind.slot == .conditioning }.count == 2)
        #expect(without.filter { $0.kind == .gymStrength }.count == 1)
        #expect(without.filter { $0.kind == .intervals }.isEmpty)
        let reason = withPlan.first { $0.kind == .intervals }?.reason
        #expect(reason == L10n.plans(.en).reasonIntervals)
    }

    @Test func shorterSessionsInAnEaseInWeek() {
        let easeIn = TrainingPlanner.week(.comeback, index: 0, of: 3, teamPerWeek: 2).target
        let days = ActivitySuggester.week(context(plan: easeIn), calendar: calendar, language: .en)
        let strength = suggestions(days).first { $0.kind == .gymStrength }
        #expect(strength?.minutes == 30)
        #expect(!suggestions(days).contains { $0.kind == .intervals })
    }

    @Test func aBreakLeavesTheTeamScheduleOut() {
        let keepFit = TrainingPlanner.week(.seasonBreak, index: 1, of: nil, teamPerWeek: 2).target
        let days = ActivitySuggester.week(context(plan: keepFit), calendar: calendar, language: .en)
        #expect(days.allSatisfy { $0.teamSessions.isEmpty })
        #expect(suggestions(days).filter { $0.kind == .intervals }.count == 1)
    }

    @Test func thePlanStillKeepsMatchDayRules() {
        let build = TrainingPlanner.week(.preseason, index: 2, of: 5, teamPerWeek: 2).target
        let days = ActivitySuggester.week(context(fixtures: [match(5)], plan: build), calendar: calendar, language: .en)
        #expect(days[5].suggestions.isEmpty)
        let hardNearMatch = days[3...6].flatMap(\.suggestions).filter { $0.kind == .gymStrength || $0.kind == .intervals }
        #expect(hardNearMatch.isEmpty)
    }

    // MARK: Progress

    @Test func progressCountsDoneSessionsPerWeek() {
        let plan = TrainingPlan(kind: .preseason, start: day(-14), weeks: 5)
        var log: [ActivityLogEntry] = []
        for (offset, kind) in [(-14, ActivityKind.gymStrength), (-13, .easyRun), (-12, .cycling), (-11, .gymUpperCore),
                               (-10, .gymStrength), (-9, .mobility), (-8, .mobility)] {
            log.append(ActivityLogEntry(day: day(offset), kind: kind, done: true))
        }
        log.append(ActivityLogEntry(day: day(-7), kind: .gymStrength, done: true))
        log.append(ActivityLogEntry(day: day(-5), kind: .easyRun, done: false))
        log.append(ActivityLogEntry(day: day(0), kind: .gymStrength, done: true))
        let snapshot = TrainingPlanner.snapshot(plan, today: day(1, hour: 9), teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                                log: log, calendar: calendar, language: .en)
        #expect(snapshot.weekIndex == 2)
        #expect(snapshot.week.focus == .build)
        #expect(snapshot.weeks.map(\.state) == [.done, .partial, .current, .upcoming, .upcoming])
        let first = snapshot.weeks[0]
        #expect(first.done == first.planned)
        #expect(snapshot.weeks[1].done == 1 && snapshot.weeks[1].skipped == 1)
        #expect(snapshot.weeks[2].done == 1)
        #expect(snapshot.weekText(in: .en) == "Week 3 of 5")
        #expect(snapshot.todayLine(in: .en) == "Pre-season build-up · Week 3 of 5")
        #expect(!snapshot.isFinished)
    }

    @Test func aFinishedPlanSaysSo() {
        let plan = TrainingPlan(kind: .comeback, start: day(-28), weeks: 3)
        let snapshot = TrainingPlanner.snapshot(plan, today: day(0, hour: 9), teamPerWeek: 2, readiness: .red, loadWellAbove: true,
                                                log: [], calendar: calendar, language: .en)
        #expect(snapshot.isFinished)
        #expect(snapshot.ease == nil)
        #expect(snapshot.weeks.count == 3)
        #expect(snapshot.weeks.allSatisfy { $0.state == .missed })
        #expect(snapshot.todayLine(in: .en) == "Back after a break · Plan finished")
    }

    @Test func todayEasesTheCurrentWeekOnly() {
        let plan = TrainingPlan(kind: .preseason, start: day(-7), weeks: 5)
        let snapshot = TrainingPlanner.snapshot(plan, today: day(2, hour: 9), teamPerWeek: 2, readiness: .orange, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en)
        #expect(snapshot.ease == .readinessOrange)
        #expect(!snapshot.target.intervals)
        #expect(snapshot.week.target.intervals == false)
        let open = TrainingPlanner.snapshot(TrainingPlan(kind: .inSeason, start: day(-70), weeks: nil), today: day(0), teamPerWeek: 2,
                                            readiness: .green, loadWellAbove: false, log: [], calendar: calendar, language: .en)
        #expect(open.weekText(in: .en) == "Week 11")
        #expect(open.weeks.count == 9)
        #expect(open.weeks.last?.state == .upcoming)
    }

    // MARK: Suggestion from the fixtures

    @Test func aLongGapIsABreakUntilPreseason() throws {
        let suggestion = try #require(suggest(fixtures: [match(70)], matches: [day(-2)], lastFootball: day(-2)))
        #expect(suggestion.plan.kind == .seasonBreak)
        #expect(suggestion.plan.weeks == 5)
        #expect(suggestion.plan.start == monday)
        #expect(suggestion.title == "Winter break")
        #expect(suggestion.reason.contains("10 weeks"))
    }

    @Test func noUpcomingMatchesIsAnOpenBreak() throws {
        let suggestion = try #require(suggest(fixtures: [match(-10)]))
        #expect(suggestion.plan.kind == .seasonBreak)
        #expect(suggestion.plan.weeks == nil)
        #expect(suggestion.reason == L10n.plans(.en).reasonBreak)
    }

    @Test func aFirstMatchInFiveWeeksStartsPreseason() throws {
        let suggestion = try #require(suggest(fixtures: [match(40)]))
        #expect(suggestion.plan.kind == .preseason)
        #expect(suggestion.plan.weeks == 5)
        let short = try #require(suggest(fixtures: [match(26)]))
        #expect(short.plan.weeks == 3)
        let long = try #require(suggest(fixtures: [match(48)]))
        #expect(long.plan.weeks == 6)
    }

    @Test func weeksWithoutFootballSuggestAComeback() throws {
        let suggestion = try #require(suggest(fixtures: [match(8)], lastFootball: day(-24)))
        #expect(suggestion.plan.kind == .comeback)
        #expect(suggestion.plan.weeks == 3)
        #expect(suggestion.reason == "24 days without football: ease back in over 3 weeks.")
        let regular = try #require(suggest(fixtures: [match(5)], lastFootball: day(-3)))
        #expect(regular.plan.kind == .inSeason)
        let newPlayer = try #require(suggest(fixtures: [match(5)]))
        #expect(newPlayer.plan.kind == .inSeason)
    }

    @Test func aRunningPlanIsNotInterrupted() {
        let preseason = TrainingPlan(kind: .preseason, start: day(-21), weeks: 5)
        let midway = suggest(fixtures: [match(12)], lastFootball: day(-1), current: preseason)
        #expect(midway == nil)
        let inSeason = TrainingPlan(kind: .inSeason, start: day(-60), weeks: nil)
        let same = suggest(fixtures: [match(5)], lastFootball: day(-1), current: inSeason)
        #expect(same == nil)
        let breakComing = suggest(fixtures: [match(70)], matches: [day(-2)], current: inSeason)
        #expect(breakComing?.plan.kind == .seasonBreak)
        let finished = TrainingPlan(kind: .preseason, start: day(-35), weeks: 5)
        let after = suggest(fixtures: [match(5)], lastFootball: day(-1), current: finished)
        #expect(after?.plan.kind == .inSeason)
    }

    @Test func aDismissedSuggestionStaysQuietForTwoWeeks() {
        let recent = suggest(fixtures: [match(70)], dismissed: PlanDismissal(kind: .seasonBreak, day: day(-3)))
        let old = suggest(fixtures: [match(70)], dismissed: PlanDismissal(kind: .seasonBreak, day: day(-20)))
        let other = suggest(fixtures: [match(70)], dismissed: PlanDismissal(kind: .preseason, day: day(-1)))
        #expect(recent == nil)
        #expect(old?.plan.kind == .seasonBreak)
        #expect(other?.plan.kind == .seasonBreak)
    }

    @Test func anEmptyOrStaleCalendarSuggestsNothing() {
        let empty = suggest()
        let stale = suggest(fixtures: [match(-100)])
        #expect(empty == nil)
        #expect(stale == nil)
    }

    @Test func breakTitleFollowsTheSeason() {
        let summer = Date(timeIntervalSince1970: 1_782_000_000)
        #expect(TrainingPlanner.title(.seasonBreak, start: summer, calendar: calendar, language: .en) == "Off-season")
        #expect(TrainingPlanner.title(.seasonBreak, start: monday, calendar: calendar, language: .cs) == "Zimní přestávka")
    }

    // MARK: Settings and text

    @Test func planSurvivesSettingsRoundTrip() throws {
        var settings = AppSettings()
        settings.trainingPlan = TrainingPlan(kind: .preseason, start: monday, weeks: 5)
        settings.dismissedPlanSuggestion = PlanDismissal(kind: .seasonBreak, day: day(-1))
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(decoded.trainingPlan == settings.trainingPlan)
        #expect(decoded.dismissedPlanSuggestion == settings.dismissedPlanSuggestion)
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))
        #expect(old.trainingPlan == nil)
        let unknown = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"trainingPlan":{"kind":"marathon","start":0}}"#.utf8))
        #expect(unknown.trainingPlan == nil)
        #expect(unknown.onboardingDone)
    }

    @Test func everyLanguageCoversEveryPlan() {
        let english = L10n.plans(.en)
        for language in AppLanguage.allCases {
            let s = L10n.plans(language)
            for kind in TrainingPlanKind.allCases {
                let parts = [s.titles[kind], s.summaries[kind], s.bases[kind]]
                #expect(parts.allSatisfy { !($0 ?? "").isEmpty }, "\(language) \(kind)")
                if language != .en {
                    #expect(s.summaries[kind] != english.summaries[kind], "\(language) \(kind) is not translated")
                }
            }
            for focus in PlanFocus.allCases {
                #expect(!(s.focusTitles[focus] ?? "").isEmpty && !(s.focusDetails[focus] ?? "").isEmpty, "\(language) \(focus)")
            }
            #expect(ActivitySlot.allCases.allSatisfy { !(s.slotTitles[$0] ?? "").isEmpty }, "\(language)")
            let all = (Array(s.titles.values) + Array(s.summaries.values) + Array(s.bases.values) + Array(s.focusDetails.values)
                + [s.easeOrange, s.easeRed, s.easeLoad, s.reasonInSeason, s.reasonBreak, s.reasonIntervals, s.teamPaused,
                   s.reasonPreseason(5), s.reasonBreakUntil(9), s.reasonComeback(16, 2)]).joined(separator: " ").lowercased()
            for phrase in forbiddenClaimPhrases[language] ?? [] {
                #expect(!all.contains(phrase), "\(language): \(phrase)")
            }
        }
    }

    @Test func slavicPluralsForWeeks() {
        let cs = L10n.plans(.cs), pl = L10n.plans(.pl)
        #expect(cs.reasonPreseason(3).contains("3 týdny"))
        #expect(cs.reasonPreseason(5).contains("5 týdnů"))
        #expect(pl.reasonPreseason(3).contains("3 tygodnie"))
        #expect(pl.reasonPreseason(5).contains("5 tygodni"))
        #expect(cs.reasonComeback(16, 2).hasPrefix("16 dní"))
    }
}
