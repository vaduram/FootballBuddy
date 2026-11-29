@testable import AppCore
import Foundation
import Testing

/// The watch's start (clap sync) and the rule for feeding the MSS.
struct VideoSprintWatchTests {
    let sessionStart = Date(timeIntervalSince1970: 1_795_600_000)

    /// 800 Hz, 1 s before and after a burst like `KickCandidateDetector` keeps. `moveAt` is when the
    /// wrist starts to move (session seconds); the acceleration ramps from 1 g to 4 g over 0.15 s.
    func window(moveAt: Double, clap: Bool = false, seed: UInt64 = 2) -> MotionWindow {
        var random = DemoRandom(seed: seed)
        let rate = 800.0
        let burst = clap ? moveAt : moveAt + 0.15 * 2 / 3
        let start = burst - 1
        let samples = (0..<Int(2 * rate)).map { i -> (x: Double, y: Double, z: Double) in
            let t = start + Double(i) / rate
            var g = 1.0 + (random.next() - 0.5) * 0.02
            if clap {
                if abs(t - moveAt) < 0.004 { g = 6 }
            } else if t >= moveAt {
                g += min(3, 20 * (t - moveAt))
            }
            return (x: 0, y: 0, z: g)
        }
        return MotionWindow(start: start, sampleRate: rate, accelerations: samples)
    }

    @Test func wristOnsetBeforeTheBurst() throws {
        let onset = try #require(SprintWatchStart.onset(in: window(moveAt: 104.2)))
        #expect(abs(onset - 104.2) < 0.01)
        let spike = try #require(SprintWatchStart.spike(in: window(moveAt: 100.5, clap: true)))
        #expect(abs(spike.time - 100.5) < 0.005)
        #expect(spike.peakG > 5)
    }

    func session(windows: [MotionWindow]) -> SessionRecord {
        var record = SessionRecord(kind: .training, startDate: sessionStart, intervals: [ActiveInterval(period: 0, start: 0, end: 600)])
        record.motionWindows = windows
        return record
    }

    /// Video second 0 is at session second 97.5 on the phone's clock, which runs 0.8 s ahead of the watch's.
    func sprint(clapVideo: Double? = 3.0, videoStart: Double? = 6.72) -> SprintTest {
        SprintTest(date: sessionStart.addingTimeInterval(97.5 + 0.8), setup: .wholeRun, spacing: 5, fps: 240,
                   gates: [SprintGateTime(distance: 5, time: 8.0), SprintGateTime(distance: 10, time: 8.8)],
                   videoStart: videoStart, clapTime: clapVideo)
    }

    @Test func clapPutsTheWatchStartOnTheVideoClock() {
        let record = session(windows: [window(moveAt: 100.5, clap: true), window(moveAt: 104.2)])
        // Clap at video 3.0 s = watch 100.5 s; the start 3.7 s later on the watch is video 6.7 s.
        guard case .start(let start) = SprintWatchStart.start(for: sprint(), session: record) else {
            Issue.record("no start")
            return
        }
        #expect(abs(start - 6.7) < 0.01)
        let refined = SprintWatchStart.refined(sprint(), session: record)
        #expect(refined.startSource == .watch)
        #expect(refined.watchChecked)
        #expect(SprintWatchStart.covers(record, test: sprint()))
    }

    @Test func whyTheWatchStartWasNotUsed() {
        let full = session(windows: [window(moveAt: 100.5, clap: true), window(moveAt: 104.2)])
        #expect(SprintWatchStart.start(for: sprint(), session: session(windows: [])) == .failed(.noMotionData))
        #expect(SprintWatchStart.start(for: sprint(clapVideo: nil), session: full) == .failed(.noClap))
        // Clocks 10 s apart: the clap is not matched.
        var late = sprint()
        late.date = late.date.addingTimeInterval(10)
        #expect(SprintWatchStart.start(for: late, session: full) == .failed(.clapNotFound))
        // The video saw the start 0.9 s off: one of the two is wrong, the video's stays.
        #expect(SprintWatchStart.start(for: sprint(videoStart: 7.6), session: full) == .failed(.startMismatch))
        let noRun = session(windows: [window(moveAt: 100.5, clap: true)])
        #expect(SprintWatchStart.start(for: sprint(), session: noRun) == .failed(.startNotFound))
        let refined = SprintWatchStart.refined(sprint(clapVideo: nil), session: full)
        #expect(refined.startSource == .video)
        #expect(refined.watchChecked)
    }

    // MARK: MSS

    @Test func cameraTopSpeedCountsOnlyWhenItAgreesWithGPS() {
        let gps = [26.0, 27.0, 27.5]
        // Robust GPS top speed = min(second best 27.0, 95th percentile 27.45) = 27.0.
        #expect(VideoSprintMSSRule.decide(videoKmh: 28, gpsTopSpeedsKmh: gps) == .counts)
        #expect(VideoSprintMSSRule.decide(videoKmh: 24.3, gpsTopSpeedsKmh: gps) == .counts)
        #expect(VideoSprintMSSRule.decide(videoKmh: 23, gpsTopSpeedsKmh: gps) == .slowerThanGPS(percent: 85))
        #expect(VideoSprintMSSRule.decide(videoKmh: 31, gpsTopSpeedsKmh: gps) == .fasterThanGPS(percent: 115))
        #expect(VideoSprintMSSRule.decide(videoKmh: 28, gpsTopSpeedsKmh: [26, 27]) == .needsGPS(sessions: 2))
    }

    func summary(daysAgo: Double, topKmh: Double, now: Date) -> SessionSummary {
        let record = SessionRecord(kind: .training, startDate: now.addingTimeInterval(-daysAgo * 86_400))
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.sustainedTopSpeed = topKmh / 3.6
        return s
    }

    @Test func agreeingTestJoinsTheMSSAndCalibratesIt() {
        let now = sessionStart
        let sessions = [summary(daysAgo: 30, topKmh: 26, now: now), summary(daysAgo: 20, topKmh: 27, now: now),
                        summary(daysAgo: 10, topKmh: 27.5, now: now)]
        let gpsOnly = PersonalSpeeds(summaries: sessions, now: now)
        #expect(gpsOnly.calibratedMSSKmh == nil)
        let counted = PersonalSpeeds(summaries: sessions, now: now, guidedSprints: [GuidedSprintSpeed(date: now.addingTimeInterval(-86_400), kmh: 28)])
        #expect(counted.guidedSprints == 1)
        #expect(counted.mssSessions == 3)
        // [26, 27, 27.5, 28]: second best 27.5, below the 95th percentile.
        #expect(isClose(counted.calibratedMSSKmh ?? 0, 27.5))
        let tooFast = PersonalSpeeds(summaries: sessions, now: now, guidedSprints: [GuidedSprintSpeed(date: now, kmh: 33)])
        #expect(tooFast.guidedSprints == 0)
        #expect(tooFast.calibratedMSSKmh == nil)
        let old = PersonalSpeeds(summaries: sessions, now: now, guidedSprints: [GuidedSprintSpeed(date: now.addingTimeInterval(-400 * 86_400), kmh: 28)])
        #expect(old.guidedSprints == 0)
    }

    @Test func libraryUsesTheCountedTestForNewSessions() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        let now = sessionStart
        for (offset, top) in [(30.0, 26.0), (20, 27), (10, 27.5)] {
            var record = SessionRecord(kind: .training, startDate: now.addingTimeInterval(-offset * 86_400))
            record.intervals = [ActiveInterval(period: 0, start: 0, end: 10)]
            var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                                   context: AnalysisContext(currentYear: 2026)))
            summary.sustainedTopSpeed = top / 3.6
            try library.store.save(record, summary: summary)
        }
        let before = try library.context(now: now).personalTopSpeedKmh
        #expect(before == nil)
        library.guidedSprintSpeeds = [GuidedSprintSpeed(date: now, kmh: 28)]
        let after = try library.context(now: now).personalTopSpeedKmh ?? 0
        #expect(isClose(after, 27.5))
    }

    // MARK: Log and backup

    @Test func logMergesAndBacksUp() throws {
        let demo = DemoData.videoTests(now: sessionStart)
        #expect(demo.jumps.count == 3)
        #expect(demo.sprints.count == 3)
        var phone = VideoTestLog(jumps: [demo.jumps[0]])
        phone.add(demo.sprints[1])
        let merged = VideoTestLog.merged(phone: phone, other: demo)
        #expect(merged.jumps.count == 3)
        #expect(merged.sprints.count == 3)
        var contents = BackupContents(createdAt: sessionStart, appVersion: "1")
        contents.videoTests = demo
        let decoded = try BackupArchive.decode(BackupArchive.encode(contents)).contents
        #expect(decoded.videoTests == demo)
        let empty = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: sessionStart, appVersion: "1"))).contents
        #expect(empty.videoTests.isEmpty)
    }

    @Test func demoResultsScore() throws {
        let demo = DemoData.videoTests(now: sessionStart)
        let latest = try #require(demo.sprints.last?.result)
        let time30 = try #require(latest.time30)
        #expect(time30 > 4.2 && time30 < 4.9)
        let profile = try #require(latest.profile)
        #expect(abs(profile.vmax - 8.55) < 0.01)
        let jump = try #require(JumpTrend.compare(demo.jumps))
        #expect(jump.verdict == .better || jump.verdict == .probablyBetter)
        #expect(demo.guidedSprintSpeeds.count == 3)
    }

    /// The `sprinttest` screen shows the finish-zone run's hint under the latest whole run.
    @Test func demoShowsATechniqueHint() throws {
        let demo = DemoData.videoTests(now: sessionStart)
        let latest = try #require(demo.sprints.last)
        #expect(latest.setup == .wholeRun)
        #expect(latest.technique?.notice == .runnerTooSmall)
        let shown = try #require(demo.techniqueTest)
        #expect(shown.setup == .finishZone)
        let technique = try #require(shown.technique)
        #expect(technique.hints.count == 1)
        let hint = try #require(technique.hints.first)
        #expect(hint.value > TechniqueAnalyzer.shinThreshold)
        let figure = try #require(hint.figure)
        let knee = try #require(figure.point(.rightKnee)), ankle = try #require(figure.point(.rightAnkle))
        #expect(ankle.x > knee.x)
        let gate24 = try #require(shown.result?.splits.first { $0.distance == 25 }?.time)
        let start = try #require(shown.start)
        #expect(hint.frameTime - start < gate24)
        #expect(shown.result?.profile == nil)
    }
}
