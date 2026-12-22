import AppCore
import Foundation

/// Guided runs the watch recorded (docs/RUN_LOG.md): kept next to the sessions, listed under their own chip in Sessions.
extension AppModel {
    static let runDemoScreens: Set<String> = ["sessionsruns", "rundetail", "records", "todaytraining", "todayloadrate", "todaydone"]

    func saveGuidedRuns(_ log: GuidedRunLog) {
        guidedRuns = log
        guard !demo else { return }
        state.saveGuidedRuns(log)
    }

    func guidedRun(_ id: UUID) -> GuidedRunRecord? { guidedRuns.run(id) }

    /// The file from the watch: decoded, measured against the player's own heart-rate zones as they are now, and kept once.
    func ingestGuidedRun(_ data: Data) {
        guard let recording = (try? TransferCompression.decompress(data)).flatMap(GuidedRunRecording.decode) else { return }
        let context = library.context(now: Date(), settings: settings, summaries: summaries)
        let maxHeartRate = settings.maxHeartRate(currentYear: context.currentYear, measured: context.measuredMaxHeartRate)
        let zones = settings.heartRateZones(maxHeartRate: maxHeartRate, restingHeartRate: context.restingHeartRate)
        var log = guidedRuns
        log.add(GuidedRunBuilder.build(recording, heartZones: zones))
        saveGuidedRuns(log)
    }

    func deleteGuidedRun(_ id: UUID) {
        var log = guidedRuns
        log.remove(id)
        saveGuidedRuns(log)
        sessionsPath = sessionsPath.filter { $0 != .summary(id) }
    }

    /// The effort the watch sent with the run, else the one rated on the iPhone afterwards for that workout and day.
    func effort(of run: GuidedRunRecord) -> Int? {
        run.effort ?? activityLog.first { $0.workout == run.workout && Calendar.current.isDate($0.day, inSameDayAs: run.start) }?.effort
    }
}
