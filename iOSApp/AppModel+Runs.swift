import AppCore
import Foundation

/// Guided runs the watch recorded (docs/RUN_LOG.md): kept next to the sessions, listed under their own chip in Sessions.
extension AppModel {
    static let runDemoScreens: Set<String> = ["sessionsruns", "rundetail", "rundetailhealth", "records", "todaytraining",
                                              "todayloadrate", "todaydone"]

    func saveGuidedRuns(_ log: GuidedRunLog) {
        guidedRuns = log
        guard !demo else { return }
        state.saveGuidedRuns(log)
    }

    static let healthRunAccessAskedKey = "healthRunAccessAsked"

    func guidedRun(_ id: UUID) -> GuidedRunRecord? { guidedRuns.run(id) }

    /// The player's own heart-rate and football speed zones as they are now, for a run that is being measured.
    private var runZones: (heart: ZoneScale, speed: ZoneScale) {
        let context = library.context(now: Date(), settings: settings, summaries: summaries)
        let maxHeartRate = settings.maxHeartRate(currentYear: context.currentYear, measured: context.measuredMaxHeartRate)
        return (settings.heartRateZones(maxHeartRate: maxHeartRate, restingHeartRate: context.restingHeartRate),
                settings.speedZones(personalTopSpeedKmh: personalTopSpeedKmh, aerobicSpeedKmh: aerobicSpeedKmh))
    }

    /// The file from the watch: decoded, measured against the player's own zones as they are now, and kept once.
    func ingestGuidedRun(_ data: Data) {
        guard let recording = (try? TransferCompression.decompress(data)).flatMap(GuidedRunRecording.decode) else { return }
        let zones = runZones
        var log = guidedRuns
        log.add(GuidedRunBuilder.build(recording, heartZones: zones.heart, speedZones: zones.speed))
        saveGuidedRuns(log)
    }

    /// Runs other apps saved to Apple Health, last 90 days: new ones are read (route, heart rate) and kept; the ones kept or deleted
    /// before are skipped. Asks for the extra read access once, only for players who gave Health access before it was needed.
    func refreshHealthRuns() async {
        guard !demo, settings.onboardingDone, !readingHealthRuns else { return }
        readingHealthRuns = true
        defer { readingHealthRuns = false }
        if !UserDefaults.standard.bool(forKey: Self.healthRunAccessAskedKey), await HealthRunReader.askedBefore() {
            await requestHealthAccess()
        }
        let now = Date()
        let found = await HealthRunReader.workouts(since: HealthRunPlanner.since(now: now))
        let wanted = HealthRunPlanner.toRead(found.map(\.info), log: guidedRuns, now: now)
        for info in wanted {
            let meters = found.first { $0.info.id == info.id }?.meters
            var input = await HealthRunReader.input(for: info, meters: meters)
            if HealthRunPlanner.isOwn(info.sourceBundleID, ownBundleID: Bundle.main.bundleIdentifier ?? "") {
                input.workout = HealthRunPlanner.workout(on: info.start, log: activityLog)
            }
            let zones = runZones
            var log = guidedRuns
            log.add(GuidedRunBuilder.build(input, heartZones: zones.heart, speedZones: zones.speed))
            saveGuidedRuns(log)
        }
    }

    func deleteGuidedRun(_ id: UUID) {
        var log = guidedRuns
        log.remove(id)
        saveGuidedRuns(log)
        sessionsPath = sessionsPath.filter { $0 != .summary(id) }
    }

    /// The effort the watch sent with the run, else the one rated on the iPhone afterwards for that workout and day.
    func effort(of run: GuidedRunRecord) -> Int? {
        guard let workout = run.workout else { return nil }
        return run.effort ?? activityLog.first { $0.workout == workout && Calendar.current.isDate($0.day, inSameDayAs: run.start) }?.effort
    }

    /// The run's effort is the watch's estimate (the question was skipped), not a rating.
    func effortIsEstimate(of run: GuidedRunRecord) -> Bool {
        guard run.effort == nil, let workout = run.workout else { return false }
        return activityLog.first { $0.workout == workout && Calendar.current.isDate($0.day, inSameDayAs: run.start) }?.effortEstimated == true
    }
}
