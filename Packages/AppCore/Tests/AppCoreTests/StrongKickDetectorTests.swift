@testable import AppCore
import Foundation
import Testing

/// Synthetic wrist signals: 1 g at rest, a kick as a short half-sine bump with some vibration on it, which is what the jolt reads.
struct StrongKickDetectorTests {
    typealias Sample = (time: Double, x: Double, y: Double, z: Double)

    struct Bump {
        var at: Double
        var peak: Double
        /// The amplitude of the fast vibration, g.
        var buzz = 0.3
        /// Seconds from the peak to the end of the bump.
        var half = 0.04
    }

    static func signal(_ seconds: Double, rate: Double = 800, _ bumps: [Bump]) -> [Sample] {
        (0..<Int(seconds * rate)).map { i in
            let t = Double(i) / rate
            var x = 1.0, y = 0.0
            for bump in bumps where abs(t - bump.at) < bump.half {
                let shape = cos((t - bump.at) / bump.half * .pi / 2)
                x = max(x, bump.peak * shape)
                // 210 Hz, so no common rate samples it only at its zeros.
                y = bump.buzz * shape * sin(2 * .pi * 210 * t)
            }
            return (t, x, y, 0)
        }
    }

    static func found(_ samples: [Sample], rate: Double = 800) -> [Double] {
        StrongKickDetector.kicks(in: samples, sampleRate: rate)
    }

    @Test func oneStrikeIsFoundAtItsTime() {
        let kicks = Self.found(Self.signal(12, [Bump(at: 6, peak: 8)]))
        #expect(kicks.count == 1)
        #expect(abs((kicks.first ?? 0) - 6) < 0.05)
    }

    @Test func aStrikeAtTheVeryEndComesWithFinish() {
        var detector = StrongKickDetector()
        var early: [Double] = []
        for s in Self.signal(6, [Bump(at: 5.5, peak: 8)]) { early += detector.add(time: s.time, x: s.x, y: s.y, z: s.z) }
        #expect(early.isEmpty)
        let last = detector.finish(), again = detector.finish()
        #expect(last.count == 1)
        #expect(again.isEmpty)
    }

    @Test func aStrikeIsReturnedWithinFiveSeconds() {
        var detector = StrongKickDetector()
        var returnedAt: Double?
        for s in Self.signal(20, [Bump(at: 6, peak: 8)]) where !detector.add(time: s.time, x: s.x, y: s.y, z: s.z).isEmpty {
            returnedAt = s.time
        }
        #expect((returnedAt ?? 0) > 9)
        #expect((returnedAt ?? 99) < 11)
    }

    @Test func rhythmicRunningIsNoKick() {
        let strides = stride(from: 1.0, to: 29, by: 0.36).map { Bump(at: $0, peak: 6) }
        #expect(Self.found(Self.signal(30, strides)).isEmpty)
    }

    @Test func clapsAreNoKicks() {
        #expect(Self.found(Self.signal(12, [Bump(at: 6, peak: 15.8)])).isEmpty)
        #expect(Self.found(Self.signal(12, [Bump(at: 6, peak: 9, buzz: 2)])).isEmpty)
    }

    /// The jolt has a floor too: a smooth swing of the arm is not a strike.
    @Test func aSmoothSwingIsNoKick() {
        #expect(Self.found(Self.signal(12, [Bump(at: 6, peak: 8, buzz: 0, half: 0.2)])).isEmpty)
    }

    /// Small peaks around keep the usual level low, so each of the two would count on its own.
    @Test func twoStrikesInUnderASecondAreTheLargerOne() {
        let small = [4.0, 4.5, 8, 8.5].map { Bump(at: $0, peak: 2.2) }
        let kicks = Self.found(Self.signal(12, small + [Bump(at: 6, peak: 7), Bump(at: 6.4, peak: 9)]))
        #expect(kicks.count == 1)
        #expect(abs((kicks.first ?? 0) - 6.4) < 0.05)
    }

    /// A property of the rule: with nothing else around, two like strikes are each other's usual level.
    @Test func twoLikeStrikesAloneCancelEachOther() {
        #expect(Self.found(Self.signal(12, [Bump(at: 6, peak: 7), Bump(at: 6.4, peak: 9)])).isEmpty)
    }

    @Test func strikesSecondsApartAreAllFound() {
        let kicks = Self.found(Self.signal(30, [Bump(at: 4, peak: 7), Bump(at: 12, peak: 9), Bump(at: 20, peak: 8)]))
        #expect(kicks.map { $0.rounded() } == [4, 12, 20])
    }

    @Test func quietAndSmallBumpsGiveNothing() {
        #expect(Self.found(Self.signal(20, [])).isEmpty)
        #expect(Self.found(Self.signal(20, [Bump(at: 6, peak: 5)])).isEmpty)
        #expect(Self.found([]).isEmpty)
    }

    @Test func theBatchSizeDoesNotMatter() {
        let samples = Self.signal(30, [Bump(at: 4, peak: 7), Bump(at: 12, peak: 9), Bump(at: 20, peak: 8)])
        let whole = Self.found(samples)
        for size in [1, 37, 800, 4000] {
            var detector = StrongKickDetector()
            var found: [Double] = []
            for start in stride(from: 0, to: samples.count, by: size) {
                for s in samples[start..<min(start + size, samples.count)] { found += detector.add(time: s.time, x: s.x, y: s.y, z: s.z) }
            }
            found += detector.finish()
            #expect(found == whole)
        }
    }

    @Test(arguments: [800.8, 1600, 3200])
    func ratesFrom800HzUpFindTheSameStrike(rate: Double) {
        let kicks = Self.found(Self.signal(12, rate: rate, [Bump(at: 6, peak: 8)]), rate: rate)
        #expect(kicks.count == 1)
        #expect(abs((kicks.first ?? 0) - 6) < 0.05)
    }

    /// The watch times samples from the session's start, and the stream may stop for a while.
    @Test func aHoleInTheStreamKeepsBothSides() {
        let first = Self.signal(6, [Bump(at: 5, peak: 8)]).map { (time: $0.time + 1000, x: $0.x, y: $0.y, z: $0.z) }
        let second = Self.signal(10, [Bump(at: 4, peak: 8)]).map { (time: $0.time + 5000, x: $0.x, y: $0.y, z: $0.z) }
        #expect(Self.found(first + second).map { $0.rounded() } == [1005, 5004])
    }
}

struct StrongKickRecordTests {
    private func recorder() -> SessionRecorder {
        var recorder = SessionRecorder(kind: .match, startDate: Date(timeIntervalSince1970: 1_796_000_000), plannedPeriods: 2)
        recorder.start(at: 0)
        return recorder
    }

    @Test func kicksOutsideThePlayedTimeAreDropped() {
        var recorder = SessionRecorder(kind: .training, startDate: Date(timeIntervalSince1970: 1_796_000_000))
        let beforeStart = recorder.add(strongKicks: [1])
        #expect(!beforeStart)
        recorder.start(at: 0)
        recorder.add(strongKicks: [10, 100])
        // A break dated back to 60 takes the kick at 100 along.
        recorder.endPeriod(at: 60)
        recorder.add(strongKicks: [59, 70])
        recorder.startNextPeriod(at: 200)
        recorder.add(strongKicks: [65, 210])
        let record = recorder.finish(at: 300)
        #expect(record?.strongKicks == [10, 59, 210])
        #expect(record?.playedStrongKicks == [10, 59, 210])
    }

    @Test func withoutTheDetectorNothingIsStored() throws {
        var recorder = recorder()
        let finished = recorder.finish(at: 60)
        let record = try #require(finished)
        #expect(record.strongKicks == nil)
        #expect(record.playedStrongKicks == nil)
        let json = String(decoding: try SessionCodec.encode(record), as: UTF8.self)
        #expect(!json.contains("strongKicks"))
    }

    @Test func kicksSurviveTheJournalAndTheTransfer() throws {
        var recorder = recorder()
        let header = try SessionJournal.encode(.header(recorder.record))
        var data = header + (try SessionJournal.encode(.transition(.start, 0)))
        for event in [JournalEvent.strongKicks([]), .strongKicks([12.34, 56.78])] { data += try SessionJournal.encode(event) }
        data += try SessionJournal.encode(.transition(.finish, 100))
        recorder.add(strongKicks: [12.34, 56.78])
        let finished = recorder.finish(at: 100)
        let record = try #require(finished)
        let replayed = try #require(SessionJournal.replay(SessionJournal.decode(data)))
        #expect(replayed.record.strongKicks == record.strongKicks)
        #expect(try CompactSessionCodec.decode(CompactSessionCodec.encode(record)).strongKicks == [12.34, 56.78])
    }

    @Test func aListeningDetectorWithNoKickStaysZero() throws {
        var recorder = recorder()
        recorder.add(strongKicks: [])
        let record = recorder.finish(at: 60)
        #expect(record?.playedStrongKicks == [])
    }

    @Test func theSharedRecordingForAnalysisLeavesThemOut() {
        var recorder = recorder()
        recorder.add(strongKicks: [5])
        let record = recorder.finish(at: 60)
        #expect(record?.strongKicks == [5])
        #expect(record?.forSharing.strongKicks == nil)
    }

    @Test func kickRecordingsKeepTheTimesAndOldFilesDecode() throws {
        let start = Date(timeIntervalSince1970: 1_796_000_000)
        let recording = KickRecording(drill: .shot, start: start, duration: 180, kicks: 30, wrist: "left", watchModel: nil,
                                      acceleration: [], motion: [], strongKicks: [4.5, 16])
        let data = try recording.encoded()
        #expect(KickRecording.decode(data)?.strongKicks == [4.5, 16])
        var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["strongKicks"] = nil
        let old = KickRecording.decode(try JSONSerialization.data(withJSONObject: object))
        #expect(old != nil)
        #expect(old?.strongKicks == nil)
    }
}
