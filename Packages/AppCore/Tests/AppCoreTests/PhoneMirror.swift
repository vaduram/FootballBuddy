import Foundation
@testable import AppCore

/// The iPhone `AppModel`'s derived values, for measuring what `reload()` and a Today redraw cost
/// (iOSApp/AppModel.swift, PlanningModel.swift, PlanViews.swift, DayPlanViews.swift, WidgetBridge.swift).
/// The day advice, the week plan, the training step, the load target, the match days and the watch settings come from
/// `PhoneDay`, which the app calls too; what stays here is the caching around them.
/// `Date()` and `Calendar.current` in the app are `now` and `calendar` here. The app's caches are kept with their keys:
/// `loadState` (learned once, the key hashed on every read), `readiness`, `recoveryTrends`, `trainingAdjustment` and
/// `planSnapshot` (PERFORMANCE.md V3, V4, V8: the key built and compared on every read), and the past mornings' levels
/// (V8). `plannerHistory` is not mirrored. `counts` says how often each value was worked out, and for the cached ones
/// how often their key was built.
final class PhoneMirror {
    var settings: AppSettings
    var summaries: [SessionSummary]
    var wellness: [WellnessEntry]
    var sleepNights: [SleepNight]
    var restingHeartRate: [DailyValue]
    var morningHRV: [DailyValue]
    var morningHeartRate: [DailyValue]
    var fixtures: [AppCore.Fixture]
    var warmUps: [Date]
    var activityLog: [ActivityLogEntry]
    var painLog: PainLog
    var videoTests: VideoTestLog
    var now: Date
    var calendar: Calendar
    /// The app's default `Trends.weekCalendar()`: Monday weeks in the phone's time zone, which is `calendar`'s here. The
    /// defaults themselves would follow the machine running the tests.
    var weekCalendar: Calendar { Trends.weekCalendar(timeZone: calendar.timeZone) }
    var counts: [String: Int] = [:]
    private var loadCache: (key: Int, calibration: LoadCalibration, memory: TrainingMemory)?
    private var readinessCache: (key: ReadinessInput.Key, readiness: Readiness)?
    private var recoveryCache: (key: ReadinessInput.Key, series: [RecoverySeries])?
    private var adjustmentCache: (key: AdjustmentKey, adjustment: TrainingAdjustment)?
    private var planCache: (key: PlanKey, snapshot: PlanSnapshot)?
    private var levelMemory = ReadinessLevelMemory()

    init(settings: AppSettings, summaries: [SessionSummary], wellness: [WellnessEntry], sleepNights: [SleepNight],
         restingHeartRate: [DailyValue], morningHRV: [DailyValue], morningHeartRate: [DailyValue], fixtures: [AppCore.Fixture],
         warmUps: [Date], activityLog: [ActivityLogEntry], painLog: PainLog, videoTests: VideoTestLog, now: Date,
         calendar: Calendar) {
        self.settings = settings
        self.summaries = summaries
        self.wellness = wellness
        self.sleepNights = sleepNights
        self.restingHeartRate = restingHeartRate
        self.morningHRV = morningHRV
        self.morningHeartRate = morningHeartRate
        self.fixtures = fixtures
        self.warmUps = warmUps
        self.activityLog = activityLog
        self.painLog = painLog
        self.videoTests = videoTests
        self.now = now
        self.calendar = calendar
    }

    /// Forgets every cached value, as a reload with changed summaries does.
    func invalidate() {
        loadCache = nil
        forgetReadiness()
        counts = [:]
    }

    /// Forgets the readiness, Recovery charts, adjustment step, plan and mornings only; the learned load stays.
    func forgetReadiness() {
        readinessCache = nil
        recoveryCache = nil
        adjustmentCache = nil
        planCache = nil
        levelMemory = ReadinessLevelMemory()
    }

    private func count(_ name: String) {
        counts[name, default: 0] += 1
    }

    static func perf(summaries: [SessionSummary] = PerfData.summaries) -> PhoneMirror {
        let mirror = PhoneMirror(settings: PerfData.settings, summaries: summaries, wellness: PerfData.wellness,
                                 sleepNights: PerfData.sleepNights, restingHeartRate: PerfData.restingHeartRate,
                                 morningHRV: PerfData.morningHRV, morningHeartRate: PerfData.morningHeartRate,
                                 fixtures: PerfData.fixtures, warmUps: PerfData.warmUps, activityLog: PerfData.activityLog,
                                 painLog: PerfData.painLog, videoTests: PerfData.videoTests, now: PerfData.now,
                                 calendar: PerfData.calendar)
        // The app has evaluated the badges before: the saved dates and the ledger are in the settings.
        let report = mirror.achievements
        mirror.settings.achievementDates = report.saved
        mirror.settings.achievementLedger = report.ledger
        mirror.invalidate()
        return mirror
    }

    private var year: Int { calendar.component(.year, from: now) }

    /// What the app builds `PhoneDay` from, at `now`.
    var day: PhoneDay {
        PhoneDay(now: now, calendar: calendar, settings: settings, summaries: summaries, fixtures: fixtures,
                 sleepNights: sleepNights, activityLog: activityLog, painLog: painLog)
    }

    // MARK: AppModel.swift

    var playedMatches: [PlayedMatch] {
        count("playedMatches")
        return PlayedMatch.from(sessions: summaries, fixtures: fixtures, now: now, calendar: calendar)
    }

    var readinessInput: ReadinessInput {
        count("readinessInput")
        return ReadinessInput(now: now, wellness: wellness, sleep: sleepNights, restingHeartRate: restingHeartRate,
                       morningHeartRate: morningHeartRate, morningHRV: morningHRV, matches: playedMatches)
    }

    var readinessContext: ReadinessContext { readinessInput.context(calendar: calendar) }

    var readiness: Readiness {
        count("readinessKey")
        let input = readinessInput
        let key = input.key(calendar: calendar)
        if let readinessCache, readinessCache.key == key { return readinessCache.readiness }
        count("readiness")
        let light = ReadinessCalculator.evaluate(input, calendar: calendar)
        readinessCache = (key, light)
        return light
    }

    var recoveryTrends: [RecoverySeries] {
        count("recoveryTrendsKey")
        let input = readinessInput
        let key = input.key(calendar: calendar)
        if let recoveryCache, recoveryCache.key == key { return recoveryCache.series }
        count("recoveryTrends")
        let series = RecoveryTrends.all(input, calendar: calendar)
        recoveryCache = (key, series)
        return series
    }

    var loadTrend: LoadTrend {
        count("loadTrend")
        return ReadinessCalculator.loadTrend(loads: loadState.memory.loads,
                                             activity: summaries.map(\.startDate) + activityLog.filter(\.done).map { $0.day(in: calendar) }, now: now,
                                             calendar: weekCalendar)
    }

    var measuredMaxHeartRate: Double? {
        count("measuredMaxHeartRate")
        return PlayerProfile(summaries, now: now, ageEstimate: settings.estimatedMaxHeartRate(currentYear: year)).maxHeartRate
    }

    var currentMaxHeartRate: Double { settings.maxHeartRate(currentYear: year, measured: measuredMaxHeartRate) }

    /// The key `AppModel.loadState` hashes on every read.
    var loadStateKey: Int {
        var hasher = Hasher()
        hasher.combine(summaries)
        hasher.combine(activityLog)
        hasher.combine(wellness)
        hasher.combine(fixtures)
        hasher.combine(restingHeartRate)
        hasher.combine(currentMaxHeartRate)
        hasher.combine(settings.position)
        hasher.combine(settings.loadWeighting)
        hasher.combine(calendar.component(.hour, from: now))
        hasher.combine(calendar.startOfDay(for: now))
        return hasher.finalize()
    }

    var loadState: (calibration: LoadCalibration, memory: TrainingMemory) {
        count("loadStateKey")
        let key = loadStateKey
        if let loadCache, loadCache.key == key { return (loadCache.calibration, loadCache.memory) }
        count("loadState")
        let calibration = LoadCalibration.learn(sessions: summaries, restingHeartRates: restingHeartRate,
                                                maxHeartRate: currentMaxHeartRate, weighting: settings.loadWeighting, position: settings.position,
                                                wellness: wellness, fixtures: fixtures, now: now, calendar: calendar)
        let memory = TrainingMemory.build(sessions: summaries, calibration: calibration, now: now, calendar: calendar,
                                          extras: WorkoutLoad.sessionLoads(activityLog))
        loadCache = (key, calibration, memory)
        return (calibration, memory)
    }

    var plannedAdvice: TrainingAdvice {
        day.plannedAdvice(readiness: readiness, load: loadTrend, memory: loadState.memory, teamPaused: teamPaused,
                          adjustment: dayAdjustment, plan: planSnapshot)
    }

    var advice: TrainingAdvice {
        count("advice")
        return day.advice(planned: plannedAdvice)
    }

    var weekPlan: [PlannedDay] {
        count("weekPlan")
        return day.weekPlan(readiness: readiness, load: loadTrend, memory: loadState.memory, plan: planSnapshot,
                            adjustment: trainingAdjustment)
    }

    /// `currentWatchSettings` from `reload()`: the anchors from the summaries it just read (`summaries`).
    func watchSettings(library: SessionLibrary) -> WatchSettings {
        day.watchSettings(maxHeartRate: currentMaxHeartRate,
                          analysis: library.context(now: now, settings: settings, summaries: summaries), weekCalendar: weekCalendar)
    }

    var achievementInput: AchievementInput {
        AchievementInput(
            today: now, sessions: summaries, wellness: wellness, sleep: sleepNights, morningHRV: morningHRV,
            warmUps: warmUps, hasPitch: settings.pitches.contains { $0.source != .estimated },
            saved: settings.achievementDates, activities: activityLog,
            videoTests: videoTests.jumps.map(\.date) + videoTests.sprints.map(\.date), fixtures: fixtures.map { $0.kickoff(in: calendar) },
            pain: settings.painLogConsent == nil ? [] : painLog.entries, plan: settings.trainingPlan,
            position: settings.position, extrasOn: settings.suggestExtraActivities, community: nil,
            ledger: settings.achievementLedger
        )
    }

    var achievements: AchievementReport {
        count("achievements")
        return Achievements.evaluate(achievementInput, calendar: calendar)
    }

    var nextFixture: AppCore.Fixture? { MatchSchedule.nextFixture(fixtures, now: now, calendar: calendar) }

    /// `AppModel.personalHint`: the row hints never read the advice or the memory.
    func personalHint(_ id: String) -> String? {
        let input = PersonalInsightInput(today: now, wellness: wellness, sleep: sleepNights, restingHeartRate: restingHeartRate,
                                         morningHRV: morningHRV, sessions: summaries, fixtures: fixtures, warmUps: warmUps,
                                         warmUpReminder: settings.warmUpReminder, morningHeartRate: morningHeartRate)
        return PersonalInsights.rowHint(component: id, input, calendar: calendar)
    }

    var insightInput: PersonalInsightInput {
        count("insightInput")
        return PersonalInsightInput(today: now, wellness: wellness, sleep: sleepNights, restingHeartRate: restingHeartRate,
                             morningHRV: morningHRV, sessions: summaries, fixtures: fixtures, warmUps: warmUps,
                             warmUpReminder: settings.warmUpReminder, advice: advice, morningHeartRate: morningHeartRate,
                             memory: loadState.memory, load: loadTrend)
    }

    // MARK: WidgetBridge.swift

    var readinessSnapshot: ReadinessSnapshot {
        count("readinessSnapshot")
        let matches = ReadinessSnapshot.matches(fixtures: fixtures, manual: settings.nextMatchDate, now: now, calendar: calendar)
        let light = readiness
        return ReadinessSnapshot(readiness: light, advice: advice, nextMatch: matches.next, followingMatch: matches.following,
                                 load: loadTrend, checkInDone: wellness.contains { calendar.isStoredDay($0.day, sameDayAs: now) },
                                 now: now, score: ReadinessScoring.score(light, input: readinessInput, calendar: calendar))
    }

    // MARK: PlanningModel.swift

    func readinessLevels(from start: Date) -> [Date: ReadinessLevel] {
        ReadinessCalculator.levels(readinessInput, from: start, calendar: calendar, memory: &levelMemory)
    }

    /// `AppModel.AdjustmentKey` (PlanningModel.swift).
    struct AdjustmentKey: Equatable {
        var readiness: ReadinessInput.Key
        var loads: [SessionLoad]
        var summaries: [SessionSummary]
        var activityLog: [ActivityLogEntry]
        var fixtures: [AppCore.Fixture]
        var settings: AppSettings
        var nextMatchDay: Date?
    }

    var adjustmentKey: AdjustmentKey {
        AdjustmentKey(readiness: readinessInput.key(calendar: calendar), loads: loadState.memory.loads, summaries: summaries,
                      activityLog: activityLog, fixtures: fixtures, settings: settings, nextMatchDay: nextMatchDay)
    }

    var trainingAdjustment: TrainingAdjustment {
        count("trainingAdjustmentKey")
        let key = adjustmentKey
        if let adjustmentCache, adjustmentCache.key == key { return adjustmentCache.adjustment }
        let adjustment = freshTrainingAdjustment
        adjustmentCache = (key, adjustment)
        return adjustment
    }

    private var freshTrainingAdjustment: TrainingAdjustment {
        count("trainingAdjustment")
        return day.trainingAdjustment(readiness: readiness, load: loadTrend, memory: loadState.memory, wellness: wellness,
                                      levels: { readinessLevels(from: $0) })
    }

    var dayAdjustment: TrainingAdjustment {
        count("dayAdjustment")
        return day.dayAdjustment(trainingAdjustment, plan: planSnapshot, wellness: wellness)
    }

    var teamPaused: Bool { TrainingPlanner.pausesTeam(settings.trainingPlan, today: now, calendar: weekCalendar) }

    var teamSchedule: WeeklySchedule { teamPaused ? .paused : settings.schedule }

    func anchoredPlan(_ plan: TrainingPlan) -> TrainingPlan {
        guard plan.anchor == nil else { return plan }
        let calibration = loadState.calibration
        return TrainingPlanner.anchored(plan, loads: summaries.map(calibration.load), extras: activityLog,
                                        usualWeek: ReadinessCalculator.loadTrend(summaries, calibration: calibration, extras: activityLog, now: plan.start, calendar: weekCalendar).usual,
                                        fitness: HeartRateAtSpeedTrend.compute(summaries: summaries, now: plan.start),
                                        teamPerWeek: settings.teamPerWeek, calendar: weekCalendar)
    }

    var matchDays: [Date] { day.matchDays }

    func planHistory(_ plan: TrainingPlan) -> PlanHistory {
        let earliest = calendar.date(byAdding: .day, value: -63, to: now) ?? now
        let fitnessNow = plan.anchor?.fitnessAtStart == nil ? nil
            : HeartRateAtSpeedTrend.compute(summaries: summaries, now: now)?.recentMean
        let state = loadState
        return PlanHistory(loads: state.memory.loads, readiness: readinessLevels(from: max(plan.start, earliest)),
                           matchDays: matchDays, matchLoad: state.calibration.match.load, fitnessNow: fitnessNow)
    }

    var nextMatchDay: Date? { day.nextMatchDay }

    var nextMatchImportant: Bool { day.nextMatchImportant }

    var weekPlanTarget: PlanWeekTarget? {
        count("weekPlanTarget")
        return day.weekPlanTarget(plan: planSnapshot, adjustment: trainingAdjustment)
    }

    // MARK: PlanViews.swift

    /// `AppModel.PlanKey` (PlanViews.swift).
    struct PlanKey: Equatable {
        var adjustment: AdjustmentKey
        var calibration: LoadCalibration
        var fitnessNow: Double?
        var weekCalendar: Calendar
    }

    var planSnapshot: PlanSnapshot? {
        count("planSnapshotKey")
        guard let stored = settings.trainingPlan else { return nil }
        let plan = anchoredPlan(stored)
        let fitnessNow = plan.anchor?.fitnessAtStart == nil ? nil
            : HeartRateAtSpeedTrend.compute(summaries: summaries, now: now)?.recentMean
        // The app's `Trends.weekCalendar()` follows the device's time zone, which is `calendar`'s here; the default
        // would follow the machine running the tests (UTC on CI) and move the plan's weeks.
        let weekCalendar = Trends.weekCalendar(timeZone: calendar.timeZone)
        let key = PlanKey(adjustment: adjustmentKey, calibration: loadState.calibration, fitnessNow: fitnessNow,
                          weekCalendar: weekCalendar)
        if let planCache, planCache.key == key { return planCache.snapshot }
        count("planSnapshot")
        let snapshot = TrainingPlanner.snapshot(plan, today: now, teamPerWeek: settings.schedule.perWeek,
                                                readiness: readiness.level, loadWellAbove: loadTrend.isWellAbove,
                                                log: activityLog, calendar: weekCalendar, history: planHistory(plan),
                                                adjustment: trainingAdjustment, ambition: settings.ambition)
        planCache = (key, snapshot)
        return snapshot
    }

    var activePlanTarget: PlanWeekTarget? { PhoneDay.activePlanTarget(planSnapshot) }

    // MARK: DayPlanViews.swift

    var painBlocksSuggestions: Bool { painLog.dayEffect(now: now, calendar: calendar).blocksAllSuggestions }

    func loadTarget(for advice: TrainingAdvice) -> LoadTarget? {
        count("loadTarget")
        return day.loadTarget(for: advice, readiness: readiness, load: loadTrend, memory: loadState.memory, plan: planSnapshot,
                              teamPaused: teamPaused)
    }

    var bedtimePlan: BedtimePlan? {
        count("bedtimePlan")
        let night = calendar.component(.hour, from: now) < 4 ? calendar.date(byAdding: .day, value: -1, to: now) ?? now : now
        return SleepPlanner.plan(night: night, nights: sleepNights, wellness: wellness, fixtures: fixtures, today: now,
                                 calendar: calendar, context: readinessContext)
    }
}
