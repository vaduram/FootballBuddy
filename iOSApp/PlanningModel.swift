import AppCore
import SwiftUI

// Wiring for the planning recommendations R7–R13 (docs/research/algorithms/PLANNING.md): the readiness
// history the plan gate and the trend read, the plan anchor, important matches and the FIFA 11+ credit.
// The rules live in AppCore (MatchTaper, PlanProgress, ReadinessAdjustment, WarmUpCredit).

extension AppModel {
    // MARK: Readiness history and the shared adjustment (R13)

    /// Each morning's readiness level from `start` to today, keyed by the start of the day. The past mornings stay in
    /// `levelMemory` while their data does (PERFORMANCE.md V8): the step and the plan share them, and a new hour or day
    /// only adds the mornings not worked out yet and today's.
    func readinessLevels(from start: Date) -> [Date: ReadinessLevel] {
        ReadinessCalculator.levels(readinessInput, from: start, calendar: .current, memory: &levelMemory)
    }

    /// One graded step for today: the day advice, the week plan and the training plan all use it. The training
    /// plan leaves out the work a comeback or break would add back itself (`TrainingPlanner.snapshot`).
    /// Worked out once per change of its key; Today reads it three times per redraw, six with a running plan.
    var trainingAdjustment: TrainingAdjustment {
        let key = adjustmentKey
        if let adjustmentCache, adjustmentCache.key == key { return adjustmentCache.adjustment }
        let adjustment = freshTrainingAdjustment
        adjustmentCache = (key, adjustment)
        return adjustment
    }

    /// Everything `freshTrainingAdjustment` reads (PERFORMANCE.md V3). The readiness key holds the check-ins, Health and
    /// strap values, the matches over by now, the day, the hour and the calendar; `loads` is the memory as its own cache
    /// gives it; the summaries and the extras feed the load trend, whose windows start at midnight. The next match day
    /// changes with the clock inside an hour (a fixture is over at its assumed end). The step's other comparisons with
    /// the clock are "not after now" against a load's start or a check-in's day, which are stored once they happened.
    struct AdjustmentKey: Equatable {
        var readiness: ReadinessInput.Key
        var loads: [SessionLoad]
        var summaries: [SessionSummary]
        var activityLog: [ActivityLogEntry]
        var fixtures: [Fixture]
        var settings: AppSettings
        var nextMatchDay: Date?
    }

    var adjustmentKey: AdjustmentKey {
        AdjustmentKey(readiness: readinessInput.key(calendar: .current), loads: trainingMemory.loads, summaries: summaries,
                      activityLog: activityLog, fixtures: fixtures, settings: settings, nextMatchDay: nextMatchDay)
    }

    private var freshTrainingAdjustment: TrainingAdjustment {
        let calendar = Calendar.current
        let now = Date()
        let start = calendar.date(byAdding: .day, value: -(ReadinessTrend.offMorningsWindow - 1), to: now) ?? now
        let trend = ReadinessTrend.from(readinessLevels(from: start), today: now, calendar: calendar)
        let trendLoad = loadTrend
        let underLoaded = TrainingAdjustment.underLoaded(trainingMemory.loads, trend: trendLoad, now: now, calendar: calendar)
        let toImportantMatch = nextMatchImportant ? nextMatchDay.flatMap {
            calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: $0)).day
        } : nil
        return TrainingAdjustment.decide(readiness: readiness.level, trend: trend, loadWellAbove: trendLoad.isWellAbove,
                                         underLoaded: underLoaded)
            .respectingBreaks(running: nil, wellness: wellness, now: now, calendar: calendar)
            .respectingTaper(daysToImportantMatch: toImportantMatch)
    }

    /// The step for the day advice and the extras library: no work comes back while a comeback or break plan runs.
    var dayAdjustment: TrainingAdjustment {
        let adjustment = trainingAdjustment
        guard adjustment.addBack, let kind = settings.trainingPlan?.kind, kind == .comeback || kind == .seasonBreak,
              planSnapshot?.isRunning == true else { return adjustment }
        return adjustment.respectingBreaks(running: kind, wellness: wellness, now: Date(), calendar: .current)
    }

    // MARK: The team's week during a break

    /// A break plan runs: the team does not train (WEEK_PLANNING.md §6), as the week plan already shows.
    var teamPaused: Bool {
        TrainingPlanner.pausesTeam(settings.trainingPlan, today: Date())
    }

    /// The team's week for the day advice, the extras library, the load target and the after-training card.
    var teamSchedule: WeeklySchedule {
        teamPaused ? .paused : settings.schedule
    }

    // MARK: Plan anchor and history (R8–R11)

    /// Every session in its load channels, for the plan's baseline week.
    private var allSessionLoads: [SessionLoad] {
        let calibration = loadCalibration
        return summaries.map(calibration.load)
    }

    /// The plan with its baseline week; plans saved by an older version get one from the history before their start.
    func anchoredPlan(_ plan: TrainingPlan) -> TrainingPlan {
        guard plan.anchor == nil else { return plan }
        return TrainingPlanner.anchored(plan, loads: allSessionLoads, extras: activityLog,
                                        usualWeek: ReadinessCalculator.loadTrend(summaries, calibration: loadCalibration, extras: activityLog, now: plan.start).usual,
                                        fitness: HeartRateAtSpeedTrend.compute(summaries: summaries, now: plan.start),
                                        teamPerWeek: settings.teamPerWeek)
    }

    /// Saves the anchor of a plan started before anchors existed, so its baseline stays put.
    func migrateTrainingPlan() {
        guard let plan = settings.trainingPlan, plan.anchor == nil else { return }
        let anchored = anchoredPlan(plan)
        updateClub { $0.trainingPlan = anchored }
    }

    func planHistory(_ plan: TrainingPlan) -> PlanHistory {
        let calendar = Calendar.current
        let earliest = calendar.date(byAdding: .day, value: -63, to: Date()) ?? Date()
        let fitnessNow = plan.anchor?.fitnessAtStart == nil ? nil
            : HeartRateAtSpeedTrend.compute(summaries: summaries, now: Date())?.recentMean
        return PlanHistory(loads: trainingMemory.loads, readiness: readinessLevels(from: max(plan.start, earliest)),
                           matchDays: matchDays, matchLoad: loadCalibration.match.load, fitnessNow: fitnessNow)
    }

    // MARK: Important matches (R7)

    /// The next match day: the next fixture, or the date the player set.
    var nextMatchDay: Date? {
        nextFixture.map { $0.kickoff(in: .current) } ?? settings.nextMatchDate.map { MatchSchedule.manualDate($0, calendar: .current) }
    }

    var nextMatchImportant: Bool {
        MatchTaper.isImportant(nextMatchDay, important: settings.importantMatchDays, calendar: .current)
    }

    func isImportantMatch(_ day: Date) -> Bool {
        MatchTaper.isImportant(day, important: settings.importantMatchDays, calendar: .current)
    }

    func setImportantMatch(_ day: Date, _ important: Bool) {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: day)
        let today = calendar.startOfDay(for: Date())
        updateWithoutReindex { settings in
            settings.importantMatchDays.removeAll { calendar.isStoredDay($0, sameDayAs: start) || calendar.storedDay($0) < today }
            if important { settings.importantMatchDays.append(start) }
        }
    }

    /// The week plan's caps: the plan's eased week, or the usual caps eased the same way; tapered before an important match.
    var weekPlanTarget: PlanWeekTarget? {
        let calendar = Calendar.current
        let taper = nextMatchImportant && (nextMatchDay.flatMap {
            calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: calendar.startOfDay(for: $0)).day
        }.map { (1...MatchTaper.windowDays).contains($0) } ?? false)
        if let plan = activePlanTarget { return taper ? MatchTaper.ease(plan) : plan }
        let adjustment = trainingAdjustment
        // Keeping up with the competition asks for fewer extras than the suggester's own caps (LEVEL_AND_OFFSEASON.md L3).
        guard adjustment.step != .none || adjustment.addBack || taper || settings.ambition == .keepUp else { return nil }
        let eased = adjustment.apply(.unplanned(teamPerWeek: settings.schedule.perWeek, ambition: settings.ambition))
        return taper ? MatchTaper.ease(eased) : eased
    }

    /// Without a running plan the eased caps still reach the suggester as a plan week; its interval reason
    /// ("Your plan has…") is swapped for one that fits.
    func unplannedReasons(_ days: [PlannedDay], adjustment: TrainingAdjustment) -> [PlannedDay] {
        guard activePlanTarget == nil else { return days }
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

    // MARK: FIFA 11+ (R12)

    var teamWarmUpToday: Bool {
        settings.teamWarmUpDays.contains { Calendar.current.isStoredDay($0, sameDayAs: Date()) }
    }

    var hasTeamTrainingToday: Bool {
        !teamSchedule.sessions(on: Date(), calendar: .current).isEmpty
    }

    /// The team led the full warm-up today: it counts as a completion.
    func recordTeamWarmUp() {
        guard !teamWarmUpToday else { return }
        let today = Calendar.current.startOfDay(for: Date())
        updateWithoutReindex { settings in
            settings.teamWarmUpDays = Array((settings.teamWarmUpDays + [today]).suffix(100))
        }
        recordWarmUp()
    }

    func recordPostTrainingWarmUp() {
        updateWithoutReindex { settings in
            settings.postTrainingWarmUps = Array((settings.postTrainingWarmUps + [Date()]).suffix(100))
        }
    }

    var postTrainingWarmUpsThisWeek: Int {
        FIFA11Plus.completionsThisWeek(settings.postTrainingWarmUps, now: Date())
    }

    func setWarmUpLevel(_ level: Int) {
        guard level != settings.warmUpLevel else { return }
        updateWithoutReindex { settings in
            settings.warmUpLevel = level
            settings.warmUpLevelSince = Date()
        }
    }

    var suggestedWarmUpLevel: Int? {
        FIFA11Plus.suggestedLevel(current: settings.warmUpLevel, since: settings.warmUpLevelSince, completions: warmUps)
    }

    var warmUpLowAdherence: Bool {
        FIFA11Plus.lowAdherence(warmUps, now: Date())
    }

    /// "Tue, Thu" for weekdays where the team leads the warm-up, `nil` when there are none.
    var teamLedWarmUpDays: String? {
        let calendar = Calendar.current
        let days = FIFA11Plus.teamLedWeekdays(schedule: settings.schedule, teamDays: settings.teamWarmUpDays,
                                              matchDays: fixtures.map { $0.kickoff(in: calendar) }, now: Date(), calendar: calendar)
        guard !days.isEmpty else { return nil }
        let names = L10n.load.weekdays
        return days.sorted { ($0 + 5) % 7 < ($1 + 5) % 7 }.map { names[$0 - 1] }.joined(separator: ", ")
    }
}

/// On the next-match card: mark the match as important, so the week before it tapers.
struct ImportantMatchToggle: View {
    @Environment(AppModel.self) private var model
    let day: Date

    var body: some View {
        let p = L10n.planning()
        VStack(alignment: .leading, spacing: 4) {
            Toggle(p.importantMatch, isOn: Binding(get: { model.isImportantMatch(day) },
                                                   set: { model.setImportantMatch(day, $0) }))
                .font(.subheadline.weight(.semibold))
                .tint(Theme.accent)
            Text(p.importantMatchFooter).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }
}

/// Under the warm-up row on Today: one tap when the team led the 11+.
struct TeamWarmUpRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let p = L10n.planning()
        if model.teamWarmUpToday {
            Label(p.teamWarmUpCounted, systemImage: "checkmark.circle.fill")
                .font(.footnote)
                .foregroundStyle(Theme.accent)
        } else if model.hasTeamTrainingToday {
            Button {
                model.recordTeamWarmUp()
            } label: {
                Label(p.teamDidWarmUp, systemImage: "person.3")
                    .font(.footnote.weight(.semibold))
            }
        }
    }
}

/// Under the plan's focus: baseline, the week's load goal and why the plan moved on or repeated.
struct PlanNoteRows: View {
    let notes: [String]

    var body: some View {
        ForEach(notes, id: \.self) { note in
            Text(note)
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
        }
    }
}
