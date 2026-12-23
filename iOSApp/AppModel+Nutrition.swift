import AppCore
import Foundation

/// The after-training card (AppCore RecoveryNutrition, docs/research/NUTRITION.md). It reads the
/// session, the team's week, fixtures, the bedtime plan and, when available, the body mass; nothing
/// leaves the iPhone, and the card never goes into the community, widgets or exports.
extension AppModel {
    /// The card's numbers for one session; `nil` while the card is turned off.
    func recoveryAdvice(for id: UUID, now: Date = Date()) -> RecoveryAdvice? {
        guard settings.nutrition.enabled else { return nil }
        guard let summary = summary(id) else { return guidedRun(id).flatMap { recoveryAdvice(for: $0, now: now) } }
        let calendar = Calendar.current
        let record = session(id)?.record
        let window = record?.bodySessionWindow ?? summary.bodySessionWindow
        // Rated effort, else the effort the load channels estimate from heart rate or the usual load per minute.
        let load = loadCalibration.load(summary)
        let effort = summary.effort.map(Double.init) ?? (load.activeMinutes > 0 ? load.load / load.activeMinutes : nil)
        // Tonight's plan only fits a session from this evening (one that ran past midnight included).
        let plan = bedtimePlan
        let bedtime = plan.flatMap { calendar.isDate(window.start, inSameDayAs: $0.night) ? $0.bedtime : nil }
        let context = RecoveryNutrition.context(
            window: window, kind: summary.kind, activeSeconds: summary.activeSeconds, effort: effort,
            minutesPlayed: (record?.details.diary ?? summary.diary)?.minutesPlayed, temperatureC: record?.details.feltTemperatureC,
            sessions: summaries, schedule: teamSchedule, fixtures: fixtures,
            manualNextMatch: MatchSchedule.manualMatch(settings.nextMatchDate, fixtures: fixtures, now: now),
            readings: bodyReadings, settings: settings, bedtime: bedtime, fuel: fuelInputs(averageHeartRate: summary.averageHeartRate, at: window.start),
            now: now, calendar: calendar
        )
        return RecoveryNutrition.advice(context, calendar: calendar)
    }

    private func recoveryAdvice(for run: GuidedRunRecord, now: Date) -> RecoveryAdvice {
        let calendar = Calendar.current
        let window = BodySessionWindow(id: run.id, start: run.start, end: run.start.addingTimeInterval(run.seconds), drankLitres: nil)
        let bedtime = bedtimePlan.flatMap { calendar.isDate(run.start, inSameDayAs: $0.night) ? $0.bedtime : nil }
        let context = RecoveryNutrition.context(
            window: window, kind: .training, activeSeconds: run.seconds, effort: effort(of: run).map(Double.init),
            minutesPlayed: nil, temperatureC: nil, sessions: summaries, schedule: teamSchedule, fixtures: fixtures,
            manualNextMatch: MatchSchedule.manualMatch(settings.nextMatchDate, fixtures: fixtures, now: now),
            readings: bodyReadings, settings: settings, bedtime: bedtime,
            fuel: fuelInputs(averageHeartRate: run.averageHeartRate, at: run.start), isRun: true, now: now, calendar: calendar
        )
        return RecoveryNutrition.advice(context, calendar: calendar)
    }

    /// The newest VO2max the watch had by then.
    private func fuelInputs(averageHeartRate: Double?, at date: Date) -> SessionFuelInputs {
        let vo2max = (watchNumbers[.vo2max] ?? []).filter { $0.day <= date }.max { $0.day < $1.day }?.value
        return SessionFuelInputs(averageHeartRate: averageHeartRate, maxHeartRate: currentMaxHeartRate, vo2max: vo2max)
    }

    /// The session or run whose card Today shows: until midnight, after an evening one until the morning.
    var todayRecoveryID: UUID? {
        let now = Date()
        let session = RecoveryNutrition.todaySession(summaries, settings: settings.nutrition, now: now, calendar: .current)
        guard settings.nutrition.enabled, let run = guidedRuns.runs.max(by: { $0.start < $1.start }),
              run.start > (summaries.map(\.startDate).max() ?? .distantPast) else { return session?.id }
        let end = run.start.addingTimeInterval(run.seconds)
        guard run.id != settings.nutrition.dismissedSessionID,
              now < RecoveryNutrition.todayVisibleUntil(end: end, start: run.start, calendar: .current) else { return nil }
        return run.id
    }

    func dismissTodayRecovery(_ id: UUID) {
        updateWithoutReindex { $0.nutrition.dismissedSessionID = id }
    }

    func setNutritionCard(_ on: Bool) {
        updateWithoutReindex { $0.nutrition.enabled = on }
    }

    /// In 5 kg steps; `nil` removes it.
    func setApproximateMass(_ kg: Int?) {
        updateWithoutReindex {
            $0.nutrition.approximateMassKg = kg
            $0.nutrition.approximateMassSetAt = kg == nil ? nil : Date()
            if kg == nil { $0.nutrition.massInBackups = false }
        }
    }

    func setNutritionMassInBackups(_ on: Bool) {
        updateWithoutReindex { $0.nutrition.massInBackups = on }
    }

    func setAlcoholNote(_ on: Bool) {
        updateWithoutReindex { $0.nutrition.alcoholNote = on }
    }

    func setVegetarianExamples(_ on: Bool) {
        updateWithoutReindex { $0.nutrition.vegetarianExamples = on }
    }

    /// Delete all data: the approximate body mass is body data too.
    func clearNutritionMass() {
        updateWithoutReindex {
            $0.nutrition.approximateMassKg = nil
            $0.nutrition.approximateMassSetAt = nil
            $0.nutrition.massInBackups = false
        }
    }

    /// The Body screen's usual loss per hour from earlier weigh-ins; adults only, like the kilograms.
    var ownSweatLossRate: (litresPerHour: ClosedRange<Double>, weighIns: Int)? {
        guard settings.body.enabled, !isBodyMinor else { return nil }
        return RecoveryNutrition.ownLossPerHour(sessions: summaries, readings: bodyReadings, choice: settings.body.source,
                                                calendar: .current)
    }
}
