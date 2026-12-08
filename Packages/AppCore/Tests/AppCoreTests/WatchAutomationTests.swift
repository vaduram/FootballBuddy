import AppCore
import Foundation
import Testing

/// A synthetic 1 Hz track: play circles the centre of the pitch, a break stands at the bench.
struct SyntheticTrack {
    enum Phase {
        case play(minutes: Double)
        case still(minutes: Double)
        /// Fixes far from everything, e.g. GPS jumping for a few seconds.
        case stray(seconds: Int)
    }

    static let bench = (east: 0.0, north: 70.0)
    static let metersPerDegree = Geo.earthRadiusMeters * .pi / 180

    var locations: [LocationSample] = []
    var heartRates: [HeartRateSample] = []
    private var time = 0.0
    private var angle = 0.0
    private var seed: UInt64 = 7

    init(_ phases: [Phase], playBPM: Double = 165, stillBPM: Double = 105, accuracy: Double = 5) {
        for phase in phases {
            switch phase {
            case .play(let minutes):
                for _ in 0..<Int(minutes * 60) {
                    angle += 0.1
                    add(east: 30 * cos(angle), north: 30 * sin(angle), bpm: playBPM, accuracy: accuracy)
                }
            case .still(let minutes):
                for _ in 0..<Int(minutes * 60) {
                    add(east: Self.bench.east + jitter(), north: Self.bench.north + jitter(), bpm: stillBPM, accuracy: accuracy)
                }
            case .stray(let seconds):
                for _ in 0..<seconds {
                    add(east: 200, north: 200, bpm: stillBPM, accuracy: accuracy)
                }
            }
        }
    }

    var end: Double { time }

    private mutating func add(east: Double, north: Double, bpm: Double, accuracy: Double) {
        let coordinate = GeoCoordinate(
            latitude: Fixture.origin.latitude + north / Self.metersPerDegree,
            longitude: Fixture.origin.longitude + east / (Self.metersPerDegree * cos(Fixture.origin.latitude * .pi / 180))
        )
        locations.append(LocationSample(time: time, coordinate: coordinate, horizontalAccuracy: accuracy))
        if Int(time) % 5 == 0 {
            heartRates.append(HeartRateSample(time: time, bpm: bpm))
        }
        time += 1
    }

    /// ±3 m of GPS wander, the same on every run.
    private mutating func jitter() -> Double {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return Double(seed >> 33) / Double(1 << 31) * 6 - 3
    }

    func input(kind: SessionKind = .match, period: Int = 0, periodStart: Double = 0, plannedPeriods: Int = 2,
               halfMinutes: Int? = 45, maxHeartRate: Double = 190) -> BreakInput {
        BreakInput(kind: kind, locations: locations, heartRates: heartRates, now: end - 1,
                   periodSeconds: end - 1 - periodStart, period: period, plannedPeriods: plannedPeriods,
                   plannedPeriodMinutes: halfMinutes, maxHeartRate: maxHeartRate)
    }
}

struct BatteryGuardTests {
    @Test func warnsOnceThenSavesAtFivePercent() {
        var guardian = BatteryGuard()

        let fine = guardian.check(level: 0.5, charging: false)
        let warn = guardian.check(level: 0.10, charging: false)
        let quiet = guardian.check(level: 0.08, charging: false)
        let save = guardian.check(level: 0.05, charging: false)

        #expect(fine == .none)
        #expect(warn == .warn)
        #expect(quiet == .none)
        #expect(save == .saveAndEnd)
    }

    @Test func unknownLevelAndChargerDoNothing() {
        var guardian = BatteryGuard()

        let unknown = guardian.check(level: -1, charging: false)
        let charging = guardian.check(level: 0.02, charging: true)

        #expect(unknown == .none)
        #expect(charging == .none)
        #expect(!guardian.warned)
    }

    @Test func dropStraightBelowFivePercentSavesWithoutWarning() {
        var guardian = BatteryGuard()

        let action = guardian.check(level: 0.04, charging: false)

        #expect(action == .saveAndEnd)
    }
}

struct BreakDetectorTests {
    @Test func halfTimeIsSuggestedAfterSevenMinutesAtTheBench() throws {
        let track = SyntheticTrack([.play(minutes: 44), .still(minutes: 8)])

        let suggestion = try #require(BreakDetector.suggestion(track.input()))

        guard case .halfTime(let since) = suggestion else {
            Issue.record("expected half-time, got \(suggestion)")
            return
        }
        #expect(abs(since - 44 * 60) <= 5)
    }

    @Test func noPromptBeforeSevenMinutes() {
        let track = SyntheticTrack([.play(minutes: 44), .still(minutes: 5)])

        #expect(BreakDetector.suggestion(track.input()) == nil)
    }

    @Test func drinksBreakEarlyInTheHalfIsNotHalfTime() {
        let track = SyntheticTrack([.play(minutes: 20), .still(minutes: 8)])

        #expect(BreakDetector.suggestion(track.input()) == nil)
    }

    @Test func highHeartRateMeansStillPlaying() {
        let track = SyntheticTrack([.play(minutes: 44), .still(minutes: 8)], stillBPM: 160)

        #expect(BreakDetector.suggestion(track.input()) == nil)
    }

    @Test func endIsSuggestedAfterTheLastHalf() throws {
        let track = SyntheticTrack([.play(minutes: 46), .still(minutes: 8)])

        let suggestion = try #require(BreakDetector.suggestion(track.input(period: 1)))

        #expect(suggestion == .end(since: suggestion.since))
        #expect(abs(suggestion.since - 46 * 60) <= 5)
    }

    @Test func secondHalfCountsFromItsOwnStart() {
        let track = SyntheticTrack([.play(minutes: 45), .still(minutes: 8)])

        let early = BreakDetector.suggestion(track.input(period: 1, periodStart: 30 * 60))

        #expect(early == nil)
    }

    @Test func trainingIsNeverPrompted() {
        let track = SyntheticTrack([.play(minutes: 50), .still(minutes: 15)])

        #expect(BreakDetector.suggestion(track.input(kind: .training, plannedPeriods: 1, halfMinutes: nil)) == nil)
    }

    @Test func aFewStrayFixesDoNotEndTheStillness() throws {
        let track = SyntheticTrack([.play(minutes: 44), .still(minutes: 4), .stray(seconds: 3), .still(minutes: 4)])

        let suggestion = try #require(BreakDetector.suggestion(track.input()))

        #expect(abs(suggestion.since - 44 * 60) <= 5)
    }

    @Test func withoutUsableGPSThereIsNoSuggestion() {
        let inaccurate = SyntheticTrack([.play(minutes: 44), .still(minutes: 8)], accuracy: 60)
        let empty = BreakInput(kind: .match, locations: [], heartRates: [], now: 3000, periodSeconds: 3000,
                               period: 0, plannedPeriods: 2, plannedPeriodMinutes: 45, maxHeartRate: 190)

        #expect(BreakDetector.suggestion(inaccurate.input()) == nil)
        #expect(BreakDetector.suggestion(empty) == nil)
    }
}

struct HalfTimeFinderTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func match(_ track: SyntheticTrack, plannedPeriods: Int = 2) -> SessionRecord {
        SessionRecord(kind: .match, startDate: start, plannedPeriods: plannedPeriods, plannedPeriodMinutes: 45,
                      intervals: [ActiveInterval(period: 0, start: 0, end: track.end - 1)],
                      locations: track.locations, heartRates: track.heartRates)
    }

    @Test func findsTheUnmarkedBreakAndSplitsTheMatch() throws {
        let record = match(SyntheticTrack([.play(minutes: 45), .still(minutes: 14), .play(minutes: 45)]))

        let split = try #require(HalfTimeFinder.suggest(record))
        let halves = HalfTimeFinder.apply(split, to: record)

        #expect(abs(split.breakStart - 45 * 60) <= 5)
        #expect(abs(split.breakEnd - 59 * 60) <= 45)
        #expect(split.minute == record.minute(at: split.breakStart))
        #expect(halves.periodCount == 2)
        #expect(halves.intervals(inPeriod: 0).map(\.end) == [split.breakStart])
        #expect(halves.intervals(inPeriod: 1).map(\.start) == [split.breakEnd])
        #expect(abs(halves.activeSeconds - (record.activeSeconds - (split.breakEnd - split.breakStart))) < 0.001)
        #expect(halves.locations == record.locations)
        #expect(HalfTimeFinder.suggest(halves) == nil)
    }

    @Test func waitingBeforeKickoffIsNotHalfTime() {
        let record = match(SyntheticTrack([.play(minutes: 10), .still(minutes: 12), .play(minutes: 90)]))

        #expect(HalfTimeFinder.suggest(record) == nil)
    }

    @Test func onlyForMatchesPlannedInHalves() {
        let track = SyntheticTrack([.play(minutes: 45), .still(minutes: 14), .play(minutes: 45)])
        var training = match(track)
        training.kind = .training

        #expect(HalfTimeFinder.suggest(match(track, plannedPeriods: 1)) == nil)
        #expect(HalfTimeFinder.suggest(training) == nil)
    }

    @Test func splitAcrossPausesKeepsEveryActiveStretch() {
        let record = SessionRecord(kind: .match, startDate: start, plannedPeriods: 2, plannedPeriodMinutes: 45, intervals: [
            ActiveInterval(period: 0, start: 0, end: 1000),
            ActiveInterval(period: 0, start: 1100, end: 3000),
            ActiveInterval(period: 0, start: 3600, end: 6000),
        ])

        let halves = HalfTimeFinder.apply(HalfTimeSplit(breakStart: 2800, breakEnd: 3700, minute: 46), to: record)

        #expect(halves.intervals == [
            ActiveInterval(period: 0, start: 0, end: 1000),
            ActiveInterval(period: 0, start: 1100, end: 2800),
            ActiveInterval(period: 1, start: 3700, end: 6000),
        ])
    }
}

struct StrapAutoConnectTests {
    let mine = UUID()
    let spare = UUID()
    let teammate = UUID()

    @Test func connectsTheOnlyKnownStrapInRange() {
        let picked = StrapAutoConnect.pick(advertising: [teammate, mine, mine], known: [mine, spare])

        #expect(picked == mine)
    }

    @Test func leavesTheChoiceWhenUnsure() {
        let two = StrapAutoConnect.pick(advertising: [mine, spare], known: [mine, spare])
        let strangers = StrapAutoConnect.pick(advertising: [teammate], known: [mine])

        #expect(two == nil)
        #expect(strangers == nil)
    }
}

/// The watch switched off mid-session: what the journal on flash gives back on the next launch.
struct InterruptedSessionTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func journalOfARunningMatch(finishAt finish: Double? = nil) throws -> (SessionRecorder, Data) {
        var recorder = SessionRecorder(kind: .match, startDate: start, plannedPeriods: 2, plannedPeriodMinutes: 45)
        var buffer = JournalBuffer()
        var journal = try SessionJournal.encode(.header(recorder.record))
        func write(_ events: [JournalEvent]) throws {
            for event in events { journal.append(try SessionJournal.encode(event)) }
        }
        recorder.start(at: 0)
        try write(buffer.drain(then: .start, at: 0))
        let track = SyntheticTrack([.play(minutes: 10)])
        for sample in track.locations {
            recorder.add(location: sample)
            buffer.add(location: sample)
            if Int(sample.time) % 10 == 9 { try write(buffer.drain()) }
        }
        // Fixes still waiting for the next flush when the power goes out never reach the journal.
        let unflushed = LocationSample(time: 600.5, coordinate: Fixture.north(0), horizontalAccuracy: 5)
        recorder.add(location: unflushed)
        buffer.add(location: unflushed)
        if let finish {
            recorder.finish(at: finish)
            try write(buffer.drain(then: .finish, at: finish))
        }
        return (recorder, journal)
    }

    @Test func deadWatchEndsTheSessionAtItsLastSample() throws {
        let (_, journal) = try journalOfARunningMatch()
        var recovered = try #require(SessionJournal.replay(SessionJournal.decode(journal)))
        let stateAfterReplay = recovered.state
        let threeHoursLater = 600 + 3 * 3600.0

        let end = try #require(InterruptedSession.endTime(of: recovered, now: threeHoursLater, workoutAlive: false))
        let finished = recovered.finish(at: end)
        let record = try #require(finished)
        let transferred = try SessionCodec.decode(SessionCodec.encodeForTransfer(record))

        #expect(stateAfterReplay == .running(period: 0))
        #expect(end == 599)
        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 599)])
        #expect(transferred.locations.count == 600)
        #expect(transferred.activeSeconds == 599)
    }

    /// H13: the app came back within 5 min but HealthKit's workout did not: a new workout; after hours: the end; a kept
    /// workout or a finished session: nothing to do.
    @Test func aLostWorkoutStartsAgainWhenTheAppComesBackSoon() throws {
        let (_, journal) = try journalOfARunningMatch()
        let recovered = try #require(SessionJournal.replay(SessionJournal.decode(journal)))
        #expect(InterruptedSession.recovery(of: recovered, now: 660, workoutAlive: false) == .newWorkout)
        #expect(InterruptedSession.recovery(of: recovered, now: 600 + 3 * 3600, workoutAlive: false) == .end(at: 599))
        #expect(InterruptedSession.recovery(of: recovered, now: 660, workoutAlive: true) == .carryOn)
        let (_, finishedJournal) = try journalOfARunningMatch(finishAt: 600)
        let finished = try #require(SessionJournal.replay(SessionJournal.decode(finishedJournal)))
        #expect(InterruptedSession.recovery(of: finished, now: 9000, workoutAlive: false) == .carryOn)
    }

    @Test func appRestartCarriesOn() throws {
        let (_, journal) = try journalOfARunningMatch()
        let recovered = try #require(SessionJournal.replay(SessionJournal.decode(journal)))

        let workoutKept = InterruptedSession.endTime(of: recovered, now: 4 * 3600, workoutAlive: true)
        let quickRelaunch = InterruptedSession.endTime(of: recovered, now: 660, workoutAlive: false)

        #expect(workoutKept == nil)
        #expect(quickRelaunch == nil)
    }

    /// The low-battery save writes `finish` before anything else, so even if the watch dies
    /// before the transfer is queued, the next launch sends the same session.
    @Test func sessionSavedOnLowBatteryReplaysFinished() throws {
        let (live, journal) = try journalOfARunningMatch(finishAt: 600)
        let recovered = try #require(SessionJournal.replay(SessionJournal.decode(journal)))

        #expect(recovered.state == .finished)
        #expect(recovered.record.intervals == live.record.intervals)
        #expect(recovered.record.locations.count == live.record.locations.count)
        #expect(InterruptedSession.endTime(of: recovered, now: 9000, workoutAlive: false) == nil)
    }
}
