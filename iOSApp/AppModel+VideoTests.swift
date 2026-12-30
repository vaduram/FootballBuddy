import AppCore
import Foundation

/// The camera jump and sprint tests (docs/VIDEO_TESTS.md). Results are numbers in the app's store
/// and backups; the videos are temporary files the test screens delete.
extension AppModel {
    static let videoDemoScreens: Set<String> = ["jumptest", "sprinttest", "sprintmarkers", "fitnesstest"]

    func saveVideoTests(_ log: VideoTestLog) {
        videoTests = log
        library.guidedSprintSpeeds = log.guidedSprintSpeeds
        refreshAchievements()
        // A camera sprint can move the top speed the watch's sprint count uses.
        syncWatchSettings()
        guard savesEntries else { return }
        state.saveVideoTests(log)
    }

    func saveJumpTest(_ test: JumpTest) {
        var log = videoTests
        log.add(test)
        saveVideoTests(log)
    }

    /// A watch session that already reached the phone refines the start right away and gives the
    /// air temperature.
    func saveSprintTest(_ test: SprintTest) {
        var log = videoTests
        log.add(withSessionTemperature(refinedWithStoredSessions(test)))
        saveVideoTests(log)
    }

    /// A session's temperature changed (its weather arrived or the player set it): sprint tests it
    /// covers use it for the air resistance.
    func updateSprintTemperatures(from sessionID: UUID) {
        guard !videoTests.sprints.isEmpty, let record = try? library.store.record(sessionID) else { return }
        var log = videoTests
        var changed = false
        for test in log.sprints {
            let updated = test.withAirTemperature(from: record)
            if updated != test {
                log.add(updated)
                changed = true
            }
        }
        if changed { saveVideoTests(log) }
    }

    private func withSessionTemperature(_ test: SprintTest) -> SprintTest {
        let earliest = test.date.addingTimeInterval(-6 * 3600)
        for summary in summaries where summary.startDate >= earliest && summary.startDate <= test.date {
            guard let record = try? library.store.record(summary.id), SprintWatchStart.covers(record, test: test),
                  record.details.effectiveTemperatureC != nil else { continue }
            return test.withAirTemperature(from: record)
        }
        return test
    }

    /// The service behind a test's looked-up temperature; tests saved without it take it from the covering session.
    func sprintWeatherSource(_ test: SprintTest) -> WeatherSource? {
        if let source = test.temperatureSource { return source }
        let again = withSessionTemperature(test)
        return again.temperatureC == test.temperatureC ? again.temperatureSource : nil
    }

    func deleteVideoTest(_ id: UUID) {
        var log = videoTests
        log.remove(id)
        saveVideoTests(log)
    }

    /// After a watch session arrives: sprint tests recorded while it ran take the watch's start.
    func refineSprintStarts(with sessionID: UUID) {
        guard videoTests.sprints.contains(where: { !$0.watchChecked && $0.clapTime != nil }),
              let record = try? library.store.record(sessionID) else { return }
        var log = videoTests
        var changed = false
        for test in log.sprints where !test.watchChecked && test.clapTime != nil && SprintWatchStart.covers(record, test: test) {
            log.add(SprintWatchStart.refined(test, session: record))
            changed = true
        }
        if changed { saveVideoTests(log) }
    }

    private func refinedWithStoredSessions(_ test: SprintTest) -> SprintTest {
        guard test.clapTime != nil, !test.watchChecked else { return test }
        let earliest = test.date.addingTimeInterval(-6 * 3600)
        for summary in summaries where summary.startDate >= earliest && summary.startDate <= test.date {
            guard let record = try? library.store.record(summary.id), SprintWatchStart.covers(record, test: test) else { continue }
            return SprintWatchStart.refined(test, session: record)
        }
        return test
    }

    /// Whether a test's top speed joins the MSS, judged against the GPS sessions of the last 12 months.
    func mssDecision(for test: SprintTest) -> VideoSprintMSSRule.Decision? {
        guard let speed = test.result?.topSpeed else { return nil }
        let since = test.date.addingTimeInterval(-Double(PersonalSpeeds.mssWindowDays) * 86_400)
        let gps = summaries.filter { $0.startDate > since && $0.startDate <= test.date }
            .compactMap(\.sustainedTopSpeed).filter { $0 > 0 }.map { $0 * 3.6 }
        return VideoSprintMSSRule.decide(videoKmh: speed * 3.6, gpsTopSpeedsKmh: gps)
    }

    /// The latest scale reading, to prefill the sprint test's body mass.
    var latestBodyMassKg: Double? {
        bodyReadings.filter { $0.metric == .mass }.max { $0.date < $1.date }?.value
    }

    /// A watch session is recording or may still be on the way for this test.
    func watchStartPending(_ test: SprintTest) -> Bool {
        test.clapTime != nil && !test.watchChecked
    }
}
