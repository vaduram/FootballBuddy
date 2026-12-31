@testable import AppCore
import Foundation
import Testing

struct JournalSnapshotTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// Plays two halves with a rest in each, up to `seconds`; the snapshot of every state must replay to the same recording.
    func recorder(until seconds: Int, finish: Bool = false) -> SessionRecorder {
        var recorder = SessionRecorder(kind: .match, startDate: start, plannedPeriods: 2, plannedPeriodMinutes: 45)
        recorder.start(at: 0)
        recorder.add(strongKicks: [])
        for second in 0..<seconds {
            let time = Double(second)
            switch second {
            case 100: recorder.pause(at: time)
            case 130: recorder.resume(at: time)
            case 200: recorder.endPeriod(at: time - 20)
            case 300: recorder.startNextPeriod(at: time)
            default: break
            }
            recorder.add(location: LocationSample(time: time + 0.25, coordinate: Fixture.north(Double(second) * 3), horizontalAccuracy: 5))
            recorder.add(heartRate: HeartRateSample(time: time + 0.5, bpm: 120 + Double(second % 40)))
            if second % 90 == 5 { recorder.mark(.goal, at: time) }
            if second % 60 == 7 {
                recorder.add(motionWindow: MotionWindow(start: time, sampleRate: 100, count: 2, samples: Data([1, 2, 3])))
                recorder.add(strongKicks: [time + 0.1])
                recorder.add(strongKickWindow: MotionWindow(start: time - 0.9, sampleRate: 100, count: 2, samples: Data([4, 5])), kickAt: time + 0.1)
            }
        }
        if finish { recorder.finish(at: Double(seconds)) }
        return recorder
    }

    @Test(arguments: [(1, false), (60, false), (115, false), (170, false), (250, false), (400, false), (400, true), (250, true), (115, true)])
    func replaysToTheSameRecording(_ seconds: Int, _ finish: Bool) throws {
        let original = recorder(until: seconds, finish: finish)
        let replayed = try #require(SessionJournal.replay(SessionJournal.decode(SessionJournal.snapshot(original))))

        #expect(replayed.state == original.state)
        #expect(replayed.openIntervalStart == original.openIntervalStart)
        #expect(replayed.record.intervals == original.record.intervals)
        #expect(replayed.record.id == original.record.id)
        #expect(replayed.record.locations.map(\.time) == original.record.locations.map(\.time))
        #expect(replayed.record.heartRates.map(\.time) == original.record.heartRates.map(\.time))
        #expect(replayed.record.marks == original.record.marks)
        #expect(replayed.record.motionWindows == original.record.motionWindows)
        #expect(replayed.record.strongKicks == original.record.strongKicks)
        #expect(replayed.record.strongKickWindows?.count == original.record.strongKickWindows?.count)
        let now = Double(seconds)
        #expect(abs(replayed.metrics(at: now).meters - original.metrics(at: now).meters) < 1)
    }

    /// The recording goes on in the rewritten file.
    @Test func acceptsWhatFollows() throws {
        var original = recorder(until: 400)
        var data = try SessionJournal.snapshot(original)
        data += try SessionJournal.encode(.transition(.finish, 420))
        original.finish(at: 420)

        #expect(SessionJournal.finishedRecord(data)?.intervals == original.record.intervals)
    }
}

struct RecordingNoticeTests {
    @Test func theWorstComesFirst() {
        #expect(RecordingNotice.worst(storageFull: true, interrupted: true, gps: .off, healthOff: true) == .storageFull)
        #expect(RecordingNotice.worst(storageFull: false, interrupted: true, gps: .off, healthOff: true) == .interrupted)
        #expect(RecordingNotice.worst(storageFull: false, interrupted: false, gps: .off, healthOff: true) == .gpsOff)
        #expect(RecordingNotice.worst(storageFull: false, interrupted: false, gps: .coarse, healthOff: true) == .gpsCoarse)
        #expect(RecordingNotice.worst(storageFull: false, interrupted: false, gps: .fine, healthOff: true) == .healthOff)
        #expect(RecordingNotice.worst(storageFull: false, interrupted: false, gps: .fine, healthOff: false) == nil)
    }

    @Test(arguments: AppLanguage.allCases)
    func everyLanguageHasShortTexts(_ language: AppLanguage) {
        let strings = RecordingNoticeStrings.strings(language)
        #expect(strings.all.allSatisfy { !$0.isEmpty })
        for notice in RecordingNotice.allCases { #expect(notice.text(strings).count <= 18, "\(language) \(notice)") }
    }
}
