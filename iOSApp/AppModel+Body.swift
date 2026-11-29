import AppCore
import Foundation

/// Opt-in body measurements (AppCore BodyComposition): read from Health only while turned on,
/// never shared with the community, in backups only when the player includes them.
extension AppModel {
    func refreshBody() async {
        guard !demo else { return }
        guard settings.body.enabled else {
            bodyReadings = []
            return
        }
        let days = BodyHealthReader.historyDays(includeInBackups: settings.body.includeInBackups)
        let fromHealth = await BodyHealthReader.readings(days: days)
        bodyReadings = BodyComposition.mergeRestored(fromHealth, BodyArchiveStore.load())
    }

    /// Turning it on asks Health for the body types first (only those not asked before show up).
    func setBodyTracking(_ on: Bool) async {
        updateWithoutReindex { $0.body.enabled = on }
        if on && !demo { await requestHealthAccess() }
        await refreshBody()
    }

    func setBodySource(_ choice: HealthSourceChoice) {
        updateWithoutReindex { $0.body.source = choice }
    }

    func setBodyInBackups(_ on: Bool) async {
        updateWithoutReindex { $0.body.includeInBackups = on }
        await refreshBody()
    }

    func bodyOverview(weeks: Int) -> BodyOverview? {
        BodyComposition.overview(settings: settings.body, readings: bodyReadings, sessions: summaries.map(\.bodySessionWindow),
                                 weeks: weeks, now: Date(), calendar: .current)
    }

    var bodyMorningNote: MorningWeightNote? {
        BodyComposition.morningNote(settings: settings.body, readings: bodyReadings, now: Date(), calendar: .current)
    }

    func sweatLoss(for record: SessionRecord) -> SweatLoss? {
        BodyComposition.sweatLoss(settings: settings.body, session: record.bodySessionWindow, readings: bodyReadings,
                                  calendar: .current)
    }

    /// Scales with readings in the last 30 days, most days first.
    var bodySourceUsage: [HealthSourceUsage] {
        let since = Calendar.current.date(byAdding: .day, value: -Self.healthSourceWindowDays, to: Date()) ?? Date()
        return BodySourceSelector.usage(bodyReadings, since: since, calendar: .current)
    }

    /// Readings from a backup stay on this iPhone, so a new Apple ID still has the history.
    func restoreBody(_ readings: [BodyReading]) {
        guard !readings.isEmpty else { return }
        if !demo { BodyArchiveStore.save(BodyComposition.mergeRestored(BodyArchiveStore.load(), readings)) }
        if settings.body.enabled { bodyReadings = BodyComposition.mergeRestored(bodyReadings, readings) }
    }

    /// Delete all data: restored readings go and the feature turns off; Health keeps its own data.
    func clearBodyData() {
        if !demo { BodyArchiveStore.save([]) }
        bodyReadings = []
        updateWithoutReindex { $0.body = BodySettings() }
    }
}
