import AppCore
import Foundation

/// Opt-in body measurements (AppCore BodyComposition): read from Health only while turned on,
/// never shared with the community, in backups only when the player includes them.
extension AppModel {
    /// What is read from Health now: nothing while off, body mass, and body fat and lean mass with
    /// their own switch (never under 18).
    var bodyMetrics: [BodyMetric] {
        BodyComposition.readMetrics(settings, now: Date(), calendar: .current)
    }

    var isBodyKnownAdult: Bool {
        BodyComposition.isKnownAdult(birthYear: settings.birthYear, now: Date(), calendar: .current)
    }

    var isBodyMinor: Bool {
        BodyComposition.isMinor(birthYear: settings.birthYear, now: Date(), calendar: .current)
    }

    func refreshBody() async {
        guard !demo else { return }
        let metrics = bodyMetrics
        guard !metrics.isEmpty else {
            bodyReadings = []
            return
        }
        let days = BodyHealthReader.historyDays(includeInBackups: settings.body.includeInBackups)
        let fromHealth = await BodyHealthReader.readings(metrics, days: days)
        bodyReadings = BodyComposition.mergeRestored(fromHealth, BodyArchiveStore.load().filter { metrics.contains($0.metric) })
    }

    /// Turning a level on asks Health for its types first (only those not asked before show up).
    func setBodyTracking(_ on: Bool) async {
        updateWithoutReindex { $0.body.enabled = on }
        if on && !demo { await requestHealthAccess() }
        await refreshBody()
    }

    func setBodyComposition(_ on: Bool) async {
        updateWithoutReindex { $0.body.composition = on }
        if on && !demo { await requestHealthAccess() }
        await refreshBody()
    }

    /// A year of birth typed later can open body fat and lean mass that were already switched on.
    func birthYearEntered() async {
        guard !demo, settings.body.enabled, settings.body.composition else { return }
        await requestHealthAccess()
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
        BodyComposition.overview(settings: settings, readings: bodyReadings, sessions: summaries.map(\.bodySessionWindow),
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
        let metrics = bodyMetrics
        bodyReadings = BodyComposition.mergeRestored(bodyReadings, readings.filter { metrics.contains($0.metric) })
    }

    /// Delete all data: restored readings go and the feature turns off; Health keeps its own data.
    func clearBodyData() {
        if !demo { BodyArchiveStore.save([]) }
        bodyReadings = []
        updateWithoutReindex { $0.body = BodySettings() }
    }
}
