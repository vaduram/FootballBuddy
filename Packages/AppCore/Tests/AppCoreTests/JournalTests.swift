import AppCore
import Foundation
import Testing

struct CompactCodecTests {
    let match = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_870_800), effort: 7, seed: 18)

    @Test func compactRoundTripKeepsDataWithinPrecision() throws {
        let decoded = try SessionCodec.decode(SessionCodec.encodeForTransfer(match))

        #expect(decoded.id == match.id && decoded.intervals == match.intervals && decoded.details == match.details)
        #expect(decoded.locations.count == match.locations.count)
        #expect(decoded.heartRates.count == match.heartRates.count)
        for (a, b) in zip(decoded.locations, match.locations) {
            #expect(abs(a.time - b.time) <= 0.005)
            #expect(Geo.distanceMeters(a.coordinate, b.coordinate) < 0.02)
            #expect(abs((a.horizontalAccuracy ?? -1) - (b.horizontalAccuracy ?? -1)) <= 0.05)
        }
        for (a, b) in zip(decoded.heartRates, match.heartRates) {
            #expect(abs(a.bpm - b.bpm) <= 0.05 && abs(a.time - b.time) <= 0.005)
        }
    }

    @Test func compactIsMuchSmallerThanJSON() throws {
        let json = try SessionCodec.encode(match).count
        let compact = try SessionCodec.encodeForTransfer(match).count
        let fixes = Double(match.locations.count)

        #expect(Double(compact) < Double(json) / 8)
        #expect(Double(compact) / fixes < 10)
    }

    @Test func analysisIsTheSameAfterTransfer() throws {
        var settings = AppSettings()
        settings.pitches = [DemoData.pitch]
        let context = AnalysisContext(currentYear: 2026)
        let before = SessionAnalysis(record: match, settings: settings, context: context)
        let after = SessionAnalysis(record: try SessionCodec.decode(SessionCodec.encodeForTransfer(match)),
                                    settings: settings, context: context)

        #expect(abs(before.report.movement.meters - after.report.movement.meters) < 1)
        // 1 cm / 0.01 s quantisation can move a segment sitting right at 25.2 km/h across the threshold.
        #expect(abs(before.report.movement.sprints.count - after.report.movement.sprints.count) <= 1)
        #expect(abs((before.report.heartRate?.average ?? 0) - (after.report.heartRate?.average ?? 0)) < 0.1)
    }

    @Test func missingAccuracySurvives() throws {
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 0))
        record.locations = [LocationSample(time: 1, coordinate: Fixture.north(0), horizontalAccuracy: nil)]

        let decoded = try SessionCodec.decode(SessionCodec.encodeForTransfer(record))

        #expect(decoded.locations[0].horizontalAccuracy == nil)
    }

    /// Counts are varints, not 16-bit: a long session at 1 Hz GPS and strap heart rate passes 65,536 samples.
    @Test func moreThan65536SamplesSurvive() throws {
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 0))
        let count = 70_000
        record.locations = (0..<count).map { LocationSample(time: Double($0), coordinate: Fixture.north(Double($0 % 100)), horizontalAccuracy: 5) }
        record.heartRates = (0..<count).map { HeartRateSample(time: Double($0), bpm: 100 + Double($0 % 80)) }

        let decoded = try SessionCodec.decode(SessionCodec.encodeForTransfer(record))

        #expect(decoded.locations.count == count && decoded.heartRates.count == count)
        #expect(decoded.locations.last?.time == Double(count - 1) && decoded.heartRates.last?.bpm == record.heartRates.last?.bpm)
    }
}

struct JournalTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// Drives a recorder and a journal side by side, the way the watch does.
    func recordWithJournal() throws -> (SessionRecorder, Data) {
        var recorder = SessionRecorder(kind: .match, startDate: start, plannedPeriods: 2, plannedPeriodMinutes: 45)
        var buffer = JournalBuffer()
        var journal = try SessionJournal.encode(.header(recorder.record))

        func write(_ events: [JournalEvent]) throws {
            for event in events {
                journal.append(try SessionJournal.encode(event))
            }
        }

        recorder.start(at: 0)
        try write(buffer.drain(then: .start, at: 0))
        var meters = 0.0
        for second in 0..<120 {
            let fix = LocationSample(time: Double(second), coordinate: Fixture.north(meters), horizontalAccuracy: 5)
            meters += second % 30 < 4 ? 7.5 : 3
            recorder.add(location: fix)
            buffer.add(location: fix)
            if second % 5 == 0 {
                let hr = HeartRateSample(time: Double(second), bpm: 140 + Double(second % 20))
                recorder.add(heartRate: hr)
                buffer.add(heartRate: hr)
            }
            if second == 50 {
                recorder.mark(.shot, at: 50)
                try write(buffer.drain(then: SessionMark(time: 50, kind: .shot)))
            }
            if second % 10 == 9 {
                try write(buffer.drain())
            }
        }
        recorder.endPeriod(at: 120)
        try write(buffer.drain(then: .endPeriod, at: 120))
        return (recorder, journal)
    }

    @Test func replayRebuildsTheRecorder() throws {
        let (live, journal) = try recordWithJournal()

        let replayed = try #require(SessionJournal.replay(SessionJournal.decode(journal)))

        #expect(replayed.state == live.state)
        #expect(replayed.record.intervals == live.record.intervals)
        #expect(replayed.record.marks == live.record.marks)
        #expect(replayed.record.locations.count == live.record.locations.count)
        #expect(replayed.record.heartRates.count == live.record.heartRates.count)
        #expect(replayed.metrics(at: 120).sprints == live.metrics(at: 120).sprints)
        #expect(abs(replayed.metrics(at: 120).meters - live.metrics(at: 120).meters) < 0.1)
    }

    @Test func truncatedTailIsIgnored() throws {
        let (_, journal) = try recordWithJournal()
        let complete = SessionJournal.decode(journal)

        let cut = SessionJournal.decode(journal.dropLast(3))

        #expect(cut.count == complete.count - 1)
        #expect(SessionJournal.replay(cut) != nil)
    }

    @Test func motionWindowsSurviveJournalAndTransfer() throws {
        var recorder = SessionRecorder(kind: .training, startDate: start)
        recorder.start(at: 0)
        let window = MotionWindow(start: 12.3456, sampleRate: 800,
                                  accelerations: (0..<1600).map { (x: sin(Double($0) / 50) * 4, y: 1, z: 0) })
        var journal = try SessionJournal.encode(.header(recorder.record))
        journal.append(try SessionJournal.encode(.transition(.start, 0)))
        journal.append(try SessionJournal.encode(.motionWindow(window)))

        let replayed = try #require(SessionJournal.replay(SessionJournal.decode(journal)))
        recorder.add(motionWindow: window)
        let transferred = try SessionCodec.decode(SessionCodec.encodeForTransfer(recorder.record))

        #expect(replayed.record.motionWindows == [window])
        #expect(transferred.motionWindows == [window])
    }

    /// A power cut can leave half a chunk at the end of the file. Chunks appended behind it are never
    /// read again, so the watch cuts the file back to its whole chunks before recording on.
    @Test func recoveryCutsATornTailBeforeAppending() throws {
        let (_, journal) = try recordWithJournal()
        let torn = journal + (try SessionJournal.encode(.heartRates([HeartRateSample(time: 121, bpm: 150)]))).dropLast(2)
        let secondHalf = try SessionJournal.encode(.transition(.startNextPeriod, 900))

        let behindTornChunk = SessionJournal.replay(SessionJournal.decode(torn + secondHalf))
        let afterCut = SessionJournal.replay(SessionJournal.decode(torn.prefix(SessionJournal.validLength(torn)) + secondHalf))

        #expect(SessionJournal.validLength(journal) == journal.count)
        #expect(SessionJournal.validLength(torn) == journal.count)
        #expect(behindTornChunk?.state == .betweenPeriods(next: 1))
        #expect(afterCut?.state == .running(period: 1))
    }

    /// A session the outbox could not take is sent later from its set-aside journal alone.
    @Test func setAsideJournalKeepsItsFinish() throws {
        var journal = try SessionJournal.encode(.header(SessionRecorder(kind: .training, startDate: start).record))
        journal.append(try SessionJournal.encode(.transition(.start, 0)))
        journal.append(try SessionJournal.encode(.locations(track(seconds: 60))))
        journal.append(try SessionJournal.encode(.transition(.finish, 75)))

        let record = try #require(SessionJournal.finishedRecord(journal))

        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 75)])
        #expect(record.locations.count == 60)
    }

    /// The finish did not reach the file (storage full): the session ends where its record stops.
    @Test func setAsideJournalWithoutFinishEndsWhereTheRecordStops() throws {
        var journal = try SessionJournal.encode(.header(SessionRecorder(kind: .training, startDate: start).record))
        journal.append(try SessionJournal.encode(.transition(.start, 0)))
        journal.append(try SessionJournal.encode(.locations(track(seconds: 60))))

        let record = try #require(SessionJournal.finishedRecord(journal))

        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 59)])
        #expect(record.locations.count == 60)
    }

    @Test func journalThatNeverStartedHoldsNoSession() throws {
        let header = try SessionJournal.encode(.header(SessionRecorder(kind: .training, startDate: start).record))

        #expect(SessionJournal.finishedRecord(header) == nil)
        #expect(SessionJournal.finishedRecord(Data()) == nil)
    }

    private func track(seconds: Int) -> [LocationSample] {
        (0..<seconds).map { LocationSample(time: Double($0), coordinate: Fixture.north(Double($0) * 3), horizontalAccuracy: 5) }
    }

    @Test func journalWithoutHeaderCannotBeReplayed() throws {
        let data = try SessionJournal.encode(.transition(.start, 0))

        #expect(SessionJournal.replay(SessionJournal.decode(data)) == nil)
    }

    /// A damaged file must be rejected, not crash the app: Int(UInt64) traps above Int.max,
    /// and a huge sample count must not be reserved up front.
    @Test func corruptLengthsAreRejectedWithoutCrashing() throws {
        let huge: [UInt8] = [0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x01]
        let journal = Data([1] + huge)
        let compactHeader = Data([0x46, 0x42, 0x53, 0x31] + huge)

        var w = Data([0x46, 0x42, 0x53, 0x31])
        let meta = try SessionCodec.encode(SessionRecord(kind: .training, startDate: start))
        w.append(contentsOf: varint(UInt64(meta.count)))
        w.append(meta)
        w.append(contentsOf: varint(1 << 40))
        let compactSamples = w

        let events = SessionJournal.decode(journal)
        #expect(events.isEmpty)
        #expect(throws: (any Error).self) { try SessionCodec.decode(compactHeader) }
        #expect(throws: (any Error).self) { try SessionCodec.decode(compactSamples) }
    }

    private func varint(_ value: UInt64) -> [UInt8] {
        var v = value
        var bytes: [UInt8] = []
        while v >= 0x80 {
            bytes.append(UInt8(v & 0x7F) | 0x80)
            v >>= 7
        }
        bytes.append(UInt8(v))
        return bytes
    }

    @Test func journalIsSmall() throws {
        let (live, journal) = try recordWithJournal()

        // header JSON plus about 6 bytes per fix
        #expect(Double(journal.count) < 1500 + Double(live.record.locations.count) * 8)
    }

    /// H14: at most 500 kick windows per recording, live and after a journal replay.
    @Test func aRecordingKeepsAtMostFiveHundredKickWindows() throws {
        var recorder = SessionRecorder(kind: .training, startDate: start)
        let window = { (i: Int) in MotionWindow(start: Double(i * 12), sampleRate: 800, accelerations: (0..<8).map { _ in (x: 3.5, y: 0, z: 1) }) }
        let beforeStart = recorder.add(motionWindow: window(0))
        #expect(!beforeStart)
        recorder.start(at: 0)
        var journal = try SessionJournal.encode(.header(recorder.record))
        journal.append(try SessionJournal.encode(.transition(.start, 0)))
        var kept = 0
        for i in 0...SessionRecorder.maxMotionWindows {
            if recorder.add(motionWindow: window(i)) { kept += 1 }
            journal.append(try SessionJournal.encode(.motionWindow(window(i))))
        }
        #expect(kept == 500)
        #expect(recorder.motionWindowsFull)
        let replayed = try #require(SessionJournal.replay(SessionJournal.decode(journal)))
        let transferred = try SessionCodec.decode(SessionCodec.encodeForTransfer(recorder.record))
        let replayedCount = replayed.record.motionWindows?.count, transferredCount = transferred.motionWindows?.count
        let fiveHundred: Int? = 500
        #expect(replayedCount == fiveHundred)
        #expect(transferredCount == fiveHundred)
    }
}
