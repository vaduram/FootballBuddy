@testable import AppCore
import Foundation
import Testing

struct KickDataChoiceTests {
    private func decode(_ json: String) throws -> AppSettings {
        try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))
    }

    @Test func nothingIsCollectedBeforeTheCardIsAnswered() {
        var settings = AppSettings()
        #expect(!settings.collectKickData)
        #expect(settings.kickNoticeDue(watchHasSensor: true))
        #expect(!settings.kickNoticeDue(watchHasSensor: false))
        settings.answerKickNotice(turnOff: false)
        #expect(settings.collectKickData)
        #expect(settings.kickDataChoice == nil)
        #expect(!settings.kickNoticeDue(watchHasSensor: true))
    }

    @Test func turnOffIsAChoiceThatStays() throws {
        var settings = AppSettings()
        settings.answerKickNotice(turnOff: true)
        #expect(!settings.collectKickData)
        let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(back.kickDataChoice == false)
        #expect(!back.collectKickData)
        #expect(!back.kickNoticeDue(watchHasSensor: true))
    }

    @Test func theSwitchWritesTheChoice() {
        var settings = AppSettings()
        settings.collectKickData = false
        #expect(settings.kickDataChoice == false)
        #expect(!settings.kickNoticeDue(watchHasSensor: true))
        settings.collectKickData = true
        #expect(settings.collectKickData)
    }

    /// Settings from before the choice: "off" may only be the old default, "on" was the player's doing.
    @Test func oldSettingsKeepOnAndAskAboutOff() throws {
        let on = try decode(#"{"collectKickData": true}"#)
        #expect(on.kickDataChoice == true)
        #expect(on.collectKickData)
        #expect(!on.kickNoticeDue(watchHasSensor: true))
        for json in [#"{"collectKickData": false}"#, "{}"] {
            let settings = try decode(json)
            #expect(settings.kickDataChoice == nil)
            #expect(!settings.collectKickData)
            #expect(settings.kickNoticeDue(watchHasSensor: true))
        }
    }

    @Test func theWatchCollectsOnlyOnceTheCardIsAnswered() {
        var settings = AppSettings()
        #expect(WatchSettings(settings: settings, maxHeartRate: 190).collectMotion == false)
        settings.answerKickNotice(turnOff: false)
        #expect(WatchSettings(settings: settings, maxHeartRate: 190).collectMotion == true)
    }

    @Test(arguments: [BackupMerge.SettingsChoice.replace, .keepCurrent])
    func anExplicitOffSurvivesARestoreEitherWay(choice: BackupMerge.SettingsChoice) {
        var off = AppSettings()
        off.answerKickNotice(turnOff: true)
        var on = AppSettings()
        on.collectKickData = true
        let calendar = Calendar(identifier: .gregorian)
        func merged(phone: AppSettings, backup: AppSettings) -> AppSettings {
            BackupMerge.merge(BackupContents(createdAt: Date(timeIntervalSince1970: 0), appVersion: "1", settings: backup),
                              existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [], fixtures: [], warmUps: [],
                              activityLog: [], dismissedHalfTimeSplits: [], settingsChoice: choice, calendar: calendar).settings
        }
        #expect(merged(phone: off, backup: on).kickDataChoice == false)
        #expect(merged(phone: AppSettings(), backup: off).kickDataChoice == false)
    }

    @Test func thePlayerNumberIsMadeOnce() {
        var settings = AppSettings()
        var generator = SystemRandomNumberGenerator()
        let first = settings.makeKickPlayerNumber(using: &generator)
        #expect((100_000...999_999).contains(first))
        let second = settings.makeKickPlayerNumber(using: &generator)
        #expect(second == first)
    }
}

struct KickWindowTests {
    private static func window(at start: Double, seconds: Double = 2) -> MotionWindow {
        MotionWindow(start: start, sampleRate: 800, accelerations: Array(repeating: (x: 3.5, y: 0, z: 1), count: Int(seconds * 800)))
    }

    private static func recorder() -> SessionRecorder {
        var recorder = SessionRecorder(kind: .match, startDate: Date(timeIntervalSince1970: 1_796_000_000), wrist: "left")
        recorder.start(at: 0)
        return recorder
    }

    /// Running triggers a window every couple of seconds: the first minutes must not use up the match.
    @Test func generalWindowsAreSpreadOverTheMatch() {
        var recorder = Self.recorder()
        var kept: [Double] = []
        for time in stride(from: 0.0, to: 90 * 60, by: 2) where recorder.add(motionWindow: Self.window(at: time, seconds: 0.01)) {
            kept.append(time)
        }
        #expect(kept.count == 18 * SessionRecorder.maxWindowsPerBlock)
        #expect(kept.filter { $0 < 300 }.count == 25)
        #expect(kept.filter { $0 >= 85 * 60 }.count == 25)
    }

    @Test func strongKickWindowsHaveRoomOfTheirOwn() {
        var recorder = Self.recorder()
        for i in 0..<SessionRecorder.maxMotionWindows { recorder.add(motionWindow: Self.window(at: Double(i * 12), seconds: 0.01)) }
        #expect(recorder.motionWindowsFull)
        var kept = 0
        for i in 0...SessionRecorder.maxStrongKickWindows {
            let time = 6001 + Double(i * 3)
            if recorder.add(strongKickWindow: Self.window(at: time - 1, seconds: 0.01), kickAt: time) { kept += 1 }
        }
        #expect(kept == 300)
    }

    @Test func aKickAGeneralWindowHoldsIsNotStoredTwice() {
        var recorder = Self.recorder()
        recorder.add(motionWindow: Self.window(at: 9))
        let inside = recorder.add(strongKickWindow: Self.window(at: 9.1), kickAt: 10.1)
        #expect(!inside)
        // Half of its seconds are past the general window.
        let outside = recorder.add(strongKickWindow: Self.window(at: 9.8), kickAt: 10.8)
        #expect(outside)
    }

    @Test func kicksOfABreakDatedBackTakeTheirWindowsAlong() {
        var recorder = Self.recorder()
        recorder.add(strongKickWindow: Self.window(at: 9), kickAt: 10)
        recorder.add(strongKickWindow: Self.window(at: 99), kickAt: 100)
        recorder.endPeriod(at: 60)
        #expect(recorder.record.strongKickWindows?.map(\.start) == [9])
        let during = recorder.add(strongKickWindow: Self.window(at: 69), kickAt: 70)
        #expect(!during)
    }

    @Test func windowsAndWristSurviveTheJournalAndTheTransfer() throws {
        var recorder = Self.recorder()
        var journal = try SessionJournal.encode(.header(recorder.record))
        journal += try SessionJournal.encode(.transition(.start, 0))
        let window = Self.window(at: 9)
        recorder.add(strongKickWindow: window, kickAt: 10)
        journal += try SessionJournal.encode(.strongKickWindow(window, kickTime: 10))
        let replayed = try #require(SessionJournal.replay(SessionJournal.decode(journal)))
        let transferred = try SessionCodec.decode(SessionCodec.encodeForTransfer(recorder.record))
        for record in [replayed.record, transferred] {
            #expect(record.strongKickWindows == [window])
            #expect(record.wrist == "left")
        }
        #expect(recorder.record.forSharing.strongKickWindows == nil)
        #expect(recorder.record.forSharing.wrist == nil)
    }

    @Test func theTrackerCutsTheTwoSecondsAroundAKickOutOfTheStream() throws {
        var tracker = StrongKickTracker()
        var kicks: [StrongKickTracker.Kick] = []
        for s in StrongKickDetectorTests.signal(30, [.init(at: 6, peak: 8), .init(at: 27, peak: 9)]) {
            kicks += tracker.add(time: s.time, x: s.x, y: s.y, z: s.z)
        }
        kicks += tracker.finish()
        #expect(kicks.map { $0.time.rounded() } == [6, 27])
        for kick in kicks {
            let window = try #require(kick.window)
            #expect(abs(window.start - (kick.time - 1)) < 0.01)
            #expect(abs(Double(window.count) / window.sampleRate - 2) < 0.01)
            let samples = try window.accelerations()
            #expect((samples.map(\.x).max() ?? 0) > 7.9)
        }
    }

    @Test func aKickAtTheStartHasTheWindowThereIs() throws {
        var tracker = StrongKickTracker()
        for s in StrongKickDetectorTests.signal(2, [.init(at: 0.5, peak: 8)]) { _ = tracker.add(time: s.time, x: s.x, y: s.y, z: s.z) }
        let kicks = tracker.finish()
        let kick = try #require(kicks.first)
        #expect(kick.window?.start == 0)
    }
}

struct KickDataExportTests {
    /// Nothing that says who, where or how the heart did: every field of the file is listed here.
    @Test func theExportHoldsNoExcludedField() throws {
        var recorder = SessionRecorder(kind: .match, startDate: Date(timeIntervalSince1970: 1_796_000_000), watchModel: "Watch7,5",
                                       wrist: "left")
        recorder.start(at: 0)
        recorder.add(location: LocationSample(time: 1, coordinate: GeoCoordinate(latitude: 49.123456, longitude: 16.654321),
                                              horizontalAccuracy: 5, speed: 2))
        recorder.add(heartRate: HeartRateSample(time: 1, bpm: 171))
        recorder.mark(.goal, at: 2)
        recorder.add(motionWindow: MotionWindow(start: 3, sampleRate: 800, accelerations: [(x: 3, y: 0, z: 1)]))
        recorder.add(strongKicks: [4])
        let finished = recorder.finish(at: 60)
        var record = try #require(finished)
        record.details.name = "Secret title"
        record.details.opponent = "Secret opponent"
        record.details.notes = "Secret note"
        let session = try #require(KickDataExport.Session(record))
        let recording = KickRecording(drill: .shot, start: record.startDate, duration: 180, kicks: 3, wrist: "left", watchModel: "Watch7,5",
                                      acceleration: [(time: 0, x: 0, y: 0, z: 1), (time: 0.00125, x: 0, y: 0, z: 1)], motion: [])
        let export = KickDataExport(player: 123_456, recordings: [recording], sessions: [session])
        let data = try export.encoded()
        let text = String(decoding: data, as: UTF8.self)
        for secret in ["Secret", "49.12", "16.65", record.id.uuidString] {
            #expect(!text.contains(secret), "\(secret) is in the export")
        }
        var keys: Set<String> = []
        func collect(_ value: Any) {
            if let object = value as? [String: Any] {
                keys.formUnion(object.keys)
                object.values.forEach(collect)
            } else if let list = value as? [Any] {
                list.forEach(collect)
            }
        }
        collect(try JSONSerialization.jsonObject(with: data))
        #expect(keys.isSubset(of: ["version", "player", "recordings", "sessions", "id", "drill", "start", "duration", "kicks", "wrist",
                                   "watchModel", "acceleration", "motionStart", "motionCount", "motion", "strongKicks", "kind", "windows",
                                   "strongKickWindows", "sampleRate", "samples", "count"]), "\(keys)")
        #expect(export.fileName == "FootballBuddy-kickdata-123456.json")
        #expect(TemporaryExports.isExport(export.fileName))
    }

    @Test func theFileWrittenPieceByPieceReadsLikeTheWholeExport() throws {
        let start = Date(timeIntervalSince1970: 1_796_000_000)
        var record = SessionRecord(kind: .match, startDate: start)
        record.strongKicks = [4]
        let session = try #require(KickDataExport.Session(record))
        var later = session
        later.start = start.addingTimeInterval(86_400)
        let recording = KickRecording(drill: .shot, start: start, duration: 180, kicks: 3, wrist: "left", watchModel: "Watch7,5",
                                      acceleration: [(time: 0, x: 0, y: 0, z: 1)], motion: [])
        let cases: [(recordings: [KickRecording], sessions: [KickDataExport.Session])] = [
            ([], []), ([recording], []), ([], [session, later]), ([recording, recording], [session])
        ]
        for (recordings, sessions) in cases {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("kick-\(UUID().uuidString).json")
            defer { try? FileManager.default.removeItem(at: url) }
            let writer = try KickDataExportWriter(url: url, player: 123_456)
            for item in recordings { try writer.add(item) }
            for item in sessions { try writer.add(item) }
            try writer.finish()

            let read = try JSONDecoder().decode(KickDataExport.self, from: Data(contentsOf: url))
            #expect(read == KickDataExport(player: 123_456, recordings: recordings, sessions: sessions))
        }
    }

    @Test func aSessionWithoutKickDataStaysOut() {
        let record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 0))
        #expect(KickDataExport.Session(record) == nil)
        var listened = record
        listened.strongKicks = []
        #expect(KickDataExport.Session(listened) == nil)
    }
}

@Suite struct KickBackupTests {
    @Test func aBackupLeavesTheWristWindowsOut() throws {
        let window = MotionWindow(start: 1, sampleRate: 800, accelerations: [(x: 1, y: 2, z: 3)])
        var record = SessionRecord(kind: .match, startDate: Date(timeIntervalSince1970: 1_800_000_000))
        record.motionWindows = [window]
        record.strongKickWindows = [window]
        record.strongKicks = [2]
        record.wrist = "left"
        let data = try BackupArchive.encode(BackupContents(createdAt: record.startDate, appVersion: "1", sessions: [record]))
        let restored = try BackupArchive.decode(data).contents.sessions
        let session = try #require(restored.first)
        #expect(session.motionWindows == nil)
        #expect(session.strongKickWindows == nil)
        #expect(session.strongKicks == [2])
        #expect(session.wrist == "left")
    }
}
