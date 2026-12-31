import AppCore
import Foundation

/// Guided runs the watch recorded (docs/RUN_LOG.md): kept next to the sessions, listed under their own chip in Sessions.
extension AppModel {
    static let runDemoScreens: Set<String> = ["sessionsruns", "rundetail", "rundetailhealth", "records", "recordstraining", "recordsrun", "recordsgym", "recordssleep", "todaytraining",
                                              "todayloadrate", "todaydone"]

    func saveGuidedRuns(_ log: GuidedRunLog) {
        guidedRuns = log
        if savesEntries { state.saveGuidedRuns(log) }
        syncHealthRunLoad()
    }

    /// One activity-log entry per run from Apple Health, so it counts in load and fatigue (`HealthRunLoad`).
    func syncHealthRunLoad() {
        let updated = withHealthRuns(activityLog, removesOrphans: true)
        if updated != activityLog { replaceActivityLog(updated) }
    }

    func withHealthRuns(_ log: [ActivityLogEntry], removesOrphans: Bool) -> [ActivityLogEntry] {
        let football = summaries.map { RunSpan(start: $0.startDate, seconds: $0.recordedSeconds) }
        return HealthRunLoad.reconciled(log, runs: guidedRuns, football: football, now: Date(), removesOrphans: removesOrphans) { run in
            HealthRunLoad.effort(run, maxHeartRate: currentMaxHeartRate, scale: EffortScale(loadCalibration))
        }
    }

    /// The entry a Health run counts with in the load.
    func healthRunEntry(_ id: UUID) -> ActivityLogEntry? { activityLog.first { $0.healthRun == id } }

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
        // Taken before but not here now: the player deleted it, and the watch has not seen the confirmation yet.
        if receiver.hasAcknowledged(recording.id), guidedRun(recording.id) == nil {
            receiver.acknowledge(recording.id)
            return
        }
        let zones = runZones
        var log = guidedRuns
        log.add(GuidedRunBuilder.build(recording, heartZones: zones.heart, speedZones: zones.speed))
        saveGuidedRuns(log)
        // The watch then deletes its copy, so only once the run is on this iPhone's disk.
        if keepsSessions, !state.lastSaveFailed { receiver.acknowledge(recording.id) }
    }

    /// Runs other apps saved to Apple Health, last 90 days: new ones are read (route, heart rate) and kept; the ones kept or deleted
    /// before are skipped.
    func refreshHealthRuns() async {
        guard !demo, settings.onboardingDone, !readingHealthRuns else { return }
        readingHealthRuns = true
        defer { readingHealthRuns = false }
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
        // A football session may have arrived since for a run counted before.
        syncHealthRunLoad()
    }

    func deleteGuidedRun(_ id: UUID) {
        var log = guidedRuns
        log.remove(id)
        saveGuidedRuns(log)
        closeScreens(of: id)
    }

    /// The effort the watch sent with the run, else the one rated on the iPhone afterwards for that workout and day.
    func effort(of run: GuidedRunRecord) -> Int? {
        if let entry = healthRunEntry(run.id) { return entry.effort }
        guard let workout = run.workout else { return nil }
        return run.effort ?? logEntry(of: run, workout: workout)?.effort
    }

    /// The run's effort is the watch's estimate (the question was skipped), not a rating.
    func effortIsEstimate(of run: GuidedRunRecord) -> Bool {
        if let entry = healthRunEntry(run.id) { return entry.effortEstimated == true }
        guard run.effort == nil, let workout = run.workout else { return false }
        return logEntry(of: run, workout: workout)?.effortEstimated == true
    }

    /// Own runs may be several a day under one workout id: theirs is the entry closest to the run's end.
    private func logEntry(of run: GuidedRunRecord, workout: WorkoutID) -> ActivityLogEntry? {
        let sameDay = activityLog.filter { $0.workout == workout && Calendar.current.isDate($0.day, inSameDayAs: run.start) }
        guard workout == .ownRun else { return sameDay.first }
        let end = run.start.addingTimeInterval(run.seconds)
        return sameDay.min { abs($0.day.timeIntervalSince(end)) < abs($1.day.timeIntervalSince(end)) }
    }
}
