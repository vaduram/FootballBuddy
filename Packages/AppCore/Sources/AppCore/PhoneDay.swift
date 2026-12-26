import Foundation

/// How the iPhone puts the day together: the day advice, the week plan, the load target, the training step, the match
/// days and the watch settings, from the values `AppModel` holds. The app and the performance tests both call it, so a
/// change here reaches both. The derived values (readiness, load trend, training memory, plan snapshot) are passed in,
/// since the app caches them and the caller decides when to work them out.
public struct PhoneDay {
    public var now: Date
    public var calendar: Calendar
    public var settings: AppSettings
    public var summaries: [SessionSummary]
    public var fixtures: [Fixture]
    public var sleepNights: [SleepNight]
    public var activityLog: [ActivityLogEntry]
    public var painLog: PainLog

    public init(now: Date, calendar: Calendar, settings: AppSettings, summaries: [SessionSummary], fixtures: [Fixture],
                sleepNights: [SleepNight], activityLog: [ActivityLogEntry], painLog: PainLog) {
        self.now = now
        self.calendar = calendar
        self.settings = settings
        self.summaries = summaries
        self.fixtures = fixtures
        self.sleepNights = sleepNights
        self.activityLog = activityLog
        self.painLog = painLog
    }

    // MARK: Matches

    public var recordedMatches: [Date] { summaries.filter { $0.kind == .match }.map(\.startDate) }

    /// Recorded matches, fixtures and the date set by hand (`MatchSchedule.matchDays`).
    public var matchDays: [Date] {
        MatchSchedule.matchDays(fixtures: fixtures, recordedMatches: recordedMatches, manual: settings.nextMatchDate,
                                now: now, calendar: calendar)
    }

    /// The days of matches still to come or just played, for the reminders and the team's warm-up days.
    public var scheduledMatchDays: [Date] {
        MatchSchedule.matchDays(fixtures: fixtures, recordedMatches: [], manual: settings.nextMatchDate, now: now,
                                calendar: calendar)
    }

    public var nextMatchDay: Date? {
        MatchSchedule.nextMatch(fixtures: fixtures, manual: settings.nextMatchDate, now: now, calendar: calendar)
    }

    public var nextMatchImportant: Bool {
        MatchTaper.isImportant(nextMatchDay, important: settings.importantMatchDays, calendar: calendar)
    }

    private var daysToNextMatch: Int? {
        nextMatchDay.flatMap {
            calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: $0)).day
        }
    }

    // MARK: Day advice

    /// The day planner's advice before the pain log; the pain screens read its type.
    public func plannedAdvice(readiness: Readiness, load: LoadTrend, memory: TrainingMemory, teamPaused: Bool,
                              adjustment: TrainingAdjustment, plan: PlanSnapshot?) -> TrainingAdvice {
        let lastNight = ReadinessCalculator.lastNightHours(sleepNights, on: now, calendar: calendar)
        var context = DayContext(
            today: now, fixtures: fixtures, recordedMatches: recordedMatches, manualNextMatch: settings.nextMatchDate,
            readiness: readiness, lastNightHours: lastNight, load: load, calendar: calendar,
            schedule: settings.schedule, teamPaused: teamPaused
        ).with(memory: memory)
        context.nextMatchImportant = nextMatchImportant
        context.adjustment = adjustment
        context.breakDay = plan?.breakDay(today: now, calendar: calendar)
        context.illnessStage = illnessStage(readiness: readiness)
        return DayPlanner.advise(context, calendar: calendar)
    }

    /// Where the player is in an illness and the test session after it.
    public func illnessStage(readiness: Readiness) -> IllnessReturn.Stage {
        IllnessReturn.stage(settings.illnessReturn, todayIll: readiness.ill, now: now, calendar: calendar)
    }

    /// The rest-day ceiling of the day with the test session after an illness applied: at most light until it is done or declined.
    public func restCeiling(_ existing: TrainingType?, readiness: Readiness) -> TrainingType? {
        IllnessReturn.ceiling(illnessStage(readiness: readiness), existing: existing)
    }

    public func advice(planned: TrainingAdvice) -> TrainingAdvice {
        painLog.adjust(planned, now: now, calendar: calendar)
    }

    // MARK: Training step

    /// One graded step for today: the day advice, the week plan and the training plan all use it.
    /// `levels` gives the readiness level of each morning from a start day.
    public func trainingAdjustment(readiness: Readiness, load: LoadTrend, memory: TrainingMemory, wellness: [WellnessEntry],
                                   levels: (Date) -> [Date: ReadinessLevel]) -> TrainingAdjustment {
        let start = calendar.date(byAdding: .day, value: -(ReadinessTrend.offMorningsWindow - 1), to: now) ?? now
        let trend = ReadinessTrend.from(levels(start), today: now, calendar: calendar)
        let underLoaded = TrainingAdjustment.underLoaded(memory.loads, trend: load, now: now, calendar: calendar)
        let toImportantMatch = nextMatchImportant ? daysToNextMatch : nil
        return TrainingAdjustment.decide(readiness: readiness.level, trend: trend, loadWellAbove: load.isWellAbove,
                                         underLoaded: underLoaded)
            .respectingBreaks(running: nil, wellness: wellness, now: now, calendar: calendar)
            .respectingTaper(daysToImportantMatch: toImportantMatch)
    }

    /// The step for the day advice and the extras library: no work comes back while a comeback or break plan runs.
    public func dayAdjustment(_ adjustment: TrainingAdjustment, plan: PlanSnapshot?, wellness: [WellnessEntry]) -> TrainingAdjustment {
        guard adjustment.addBack, let kind = settings.trainingPlan?.kind, kind == .comeback || kind == .seasonBreak,
              plan?.isRunning == true else { return adjustment }
        return adjustment.respectingBreaks(running: kind, wellness: wellness, now: now, calendar: calendar)
    }

    // MARK: Week plan

    public static func activePlanTarget(_ plan: PlanSnapshot?) -> PlanWeekTarget? {
        plan.flatMap { $0.isRunning ? $0.target : nil }
    }

    /// The week plan's caps: the plan's eased week, or the usual caps eased the same way; tapered before an important match.
    public func weekPlanTarget(plan: PlanSnapshot?, adjustment: TrainingAdjustment) -> PlanWeekTarget? {
        let taper = nextMatchImportant && (daysToNextMatch.map { (1...MatchTaper.windowDays).contains($0) } ?? false)
        if let target = Self.activePlanTarget(plan) { return taper ? MatchTaper.ease(target) : target }
        // Keeping up with the competition asks for fewer extras than the suggester's own caps (LEVEL_AND_OFFSEASON.md L3).
        guard adjustment.step != .none || adjustment.addBack || taper || settings.ambition == .keepUp else { return nil }
        let eased = adjustment.apply(.unplanned(teamPerWeek: settings.schedule.perWeek, ambition: settings.ambition))
        return taper ? MatchTaper.ease(eased) : eased
    }

    /// The next seven days: matches, team trainings and, when the player opted in, extra activities.
    public func weekPlan(readiness: Readiness, load: LoadTrend, memory: TrainingMemory, plan: PlanSnapshot?,
                         adjustment: TrainingAdjustment) -> [PlannedDay] {
        let lastNight = ReadinessCalculator.lastNightHours(sleepNights, on: now, calendar: calendar)
        let activeTarget = Self.activePlanTarget(plan)
        var context = ActivityPlanContext(
            today: now, schedule: settings.schedule, fixtures: fixtures, recordedMatches: recordedMatches,
            manualNextMatch: settings.nextMatchDate,
            available: settings.suggestExtraActivities || activeTarget != nil ? settings.extraActivities : [],
            readiness: readiness.level, lastNightHours: lastNight, loadWellAbove: load.isWellAbove,
            log: activityLog, plan: weekPlanTarget(plan: plan, adjustment: adjustment)
        )
        context.restDay = restCeiling(RestDayCall.decide(memory, readiness: readiness)?.ceiling, readiness: readiness)
        context.fatigueWeekPeak = max(memory.fatigue.level, memory.fatigueWeekPeak)
        context.ill = readiness.ill
        let pain = painLog.dayEffect(now: now, calendar: calendar)
        if let ceiling = pain.ceiling {
            context.restDay = ceiling
            context.painRecovery = true
        }
        // S5: the areas the pain log keeps extras off, today and on the following days.
        context.painFilter = painLog.areaFilter(now: now, calendar: calendar)
        // PLANNING.md R13: a run of off mornings keeps gym and intervals out for three days.
        let week = ReadinessTrend.withoutHardExtras(
            Self.unplannedReasons(ActivitySuggester.week(context, calendar: calendar), adjustment: adjustment,
                                  planRunning: activeTarget != nil),
            days: adjustment.hardExtrasOffDays, note: L10n.planning().extrasTrend)
        return painLog.gate(week, now: now, calendar: calendar)
    }

    /// Why `week` has no extras, when only the app's guess at the team's trainings is the reason: with one training a week
    /// the same days would get some. `nil` when the player entered the number or something else keeps the week empty.
    public func emptyWeekNote(_ week: [PlannedDay], readiness: Readiness, load: LoadTrend, memory: TrainingMemory,
                              plan: PlanSnapshot?, adjustment: TrainingAdjustment, language: AppLanguage = .current) -> String? {
        let estimate = settings.teamSessionsEstimate
        guard settings.suggestExtraActivities, estimate.isEstimate, estimate.count >= 2,
              week.allSatisfy({ $0.suggestions.isEmpty && $0.logged.isEmpty }) else { return nil }
        var fewer = self
        fewer.settings.teamTrainingsPerWeek = 1
        let other = fewer.weekPlan(readiness: readiness, load: load, memory: memory, plan: plan, adjustment: adjustment)
        guard other.contains(where: { !$0.suggestions.isEmpty }) else { return nil }
        return TeamLevelStrings.strings(language).emptyWeek(estimate.count)
    }

    /// Without a running plan the eased caps still reach the suggester as a plan week; its interval reason
    /// ("Your plan has…") is swapped for one that fits.
    public static func unplannedReasons(_ days: [PlannedDay], adjustment: TrainingAdjustment, planRunning: Bool) -> [PlannedDay] {
        guard !planRunning else { return days }
        let planReason = L10n.plans().reasonIntervals
        let reason = adjustment.addBack ? L10n.planning().extrasAddBack : L10n.schedule().reasonIntervals
        return days.map { day in
            var copy = day
            copy.suggestions = day.suggestions.map { suggestion in
                var fixed = suggestion
                if fixed.reason == planReason { fixed.reason = reason }
                return fixed
            }
            return copy
        }
    }

    // MARK: Load target

    /// `advice` is the day advice the card already shows. The manual next-match date counts as a match day, as for the
    /// day advice.
    public func loadTarget(for advice: TrainingAdvice, readiness: Readiness, load: LoadTrend, memory: TrainingMemory,
                           plan: PlanSnapshot?, teamPaused: Bool) -> LoadTarget? {
        let running = plan.flatMap { $0.isRunning ? $0 : nil }
        var context = TargetContext(memory: memory, readiness: readiness, schedule: teamPaused ? .paused : settings.schedule,
                                    usualWeek: load.comparableUsual, planFactor: WeeklyBudget.planFactor(running?.week.focus))
        context.weekLimit = running?.load?.high
        context.importantMatches = settings.importantMatchDays
        context.noTraining = painLog.dayEffect(now: now, calendar: calendar).blocksAllSuggestions
        return TargetLoad.plan(for: advice.type, readiness: readiness.level, sessions: summaries, matchDays: matchDays,
                               now: now, calendar: calendar, context: context)
    }

    // MARK: Watch

    /// Settings for the watch, with the team's trainings, the weeks a break plan pauses them and the next two weeks of
    /// matches for the start prompt; a manual date counts when it has a kickoff time.
    public func watchSettings(maxHeartRate: Double, analysis: AnalysisContext?, weekCalendar: Calendar) -> WatchSettings {
        let horizon = now.addingTimeInterval(14 * 86_400)
        var matches = MatchSchedule.upcoming(fixtures, now: now, calendar: calendar).filter { $0.hasKickoffTime && $0.kickoff < horizon }
            .map { WatchMatch($0) }
        if matches.isEmpty, let manual = settings.nextMatchDate, manual > now, manual < horizon,
           MatchSchedule.hasClockTime(manual) {
            matches = [WatchMatch(kickoff: manual, label: nil)]
        }
        var watch = WatchSettings(settings: settings, maxHeartRate: maxHeartRate, upcomingMatches: matches, now: now,
                                  calendar: weekCalendar, analysis: analysis)
        // The next match is assumed to be like the last one (`MatchDefaults`), so its half length is the one entered for that format.
        watch.halfMinutes = settings.halfMinutes(for: MatchDefaults.setup(before: now, in: summaries).format)
        watch.pitches = PitchMemory.forWatch(settings.pitches, usage: PitchMemory.usage(of: settings.pitches, summaries: summaries))
        watch.footballBests = FootballBests(summaries)
        watch.matchDays = MatchSchedule.untimedMatchDays(fixtures, manual: settings.nextMatchDate, now: now, horizon: horizon,
                                                         calendar: calendar)
        return watch
    }
}
