@testable import AppCore
import Foundation
import Testing

/// A guided run kept for looking at afterwards: distance, speed, fastest kilometre, reps, the Sessions list and the records.
struct GuidedRunTests {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        return calendar
    }
    let now = Date(timeIntervalSince1970: 1_797_000_000)
    let zones = ZoneScale.heartRate(maxHeartRate: 190)

    /// A straight track north: `legs` of (seconds, m/s), one fix a second.
    func track(_ legs: [(Int, Double)]) -> [LocationSample] {
        var samples: [LocationSample] = []
        var time = 0.0, meters = 0.0
        samples.append(LocationSample(time: 0, coordinate: GeoCoordinate(latitude: 49, longitude: 16), horizontalAccuracy: 5))
        for (seconds, speed) in legs {
            for _ in 0..<seconds {
                time += 1
                meters += speed
                samples.append(LocationSample(time: time, coordinate: GeoCoordinate(latitude: 49 + meters / 111_195, longitude: 16),
                                              horizontalAccuracy: 5))
            }
        }
        return samples
    }

    func recording(_ legs: [(Int, Double)], blocks: [GuidedBlockMark] = [], hr: [HeartRateSample] = []) -> GuidedRunRecording {
        GuidedRunRecording(planID: UUID(), workout: .fourByFour, start: now, seconds: Double(legs.reduce(0) { $0 + $1.0 }), effort: 7,
                           locations: track(legs), heartRates: hr, blocks: blocks)
    }

    @Test func distanceAndSpeedComeFromTheTrack() {
        let run = GuidedRunBuilder.build(recording([(600, 3)]), heartZones: zones)
        #expect(abs((run.meters ?? 0) - 1800) < 30)
        #expect(abs((run.averageSpeedKmh ?? 0) - 10.8) < 0.3)
        #expect(abs((run.topSpeedKmh ?? 0) - 10.8) < 0.3)
        #expect(run.fastestKilometerSeconds.map { abs($0 - 333) < 6 } == true)
        #expect(run.averageHeartRate == nil && run.reps.isEmpty)
        #expect(run.effort == 7 && run.load == 7 * 10)
    }

    @Test func theFastestKilometerIsTheFastestStretchAndNeedsAKilometre() {
        let run = GuidedRunBuilder.build(recording([(300, 2.5), (300, 4)]), heartZones: zones)
        #expect(run.fastestKilometerSeconds.map { abs($0 - 250) < 5 } == true)
        let short = GuidedRunBuilder.build(recording([(200, 4)]), heartZones: zones)
        #expect(short.fastestKilometerSeconds == nil)
        // A kilometre at 30 km/h is a GPS error, not a run.
        let absurd = GuidedRunBuilder.build(recording([(240, 8.3)]), heartZones: zones)
        #expect(absurd.fastestKilometerSeconds == nil)
    }

    @Test func aTrackWithAGapAddsTimeNotDistance() {
        let segments = MovementAnalyzer.segments(track([(300, 4)]) + track([(300, 4)]).map {
            var sample = $0
            sample.time += 400
            sample.coordinate.latitude += 0.02
            return sample
        })
        let seconds = GuidedRunBuilder.fastestKilometer(segments)
        #expect(seconds.map { abs($0 - 250) < 5 } == true)
    }

    @Test func heartRateGivesTheZonesAndTheLine() {
        let hr = (0..<120).map { HeartRateSample(time: Double($0) * 5, bpm: $0 < 60 ? 120 : 175) }
        let run = GuidedRunBuilder.build(recording([(600, 3)], hr: hr), heartZones: zones)
        #expect(abs((run.averageHeartRate ?? 0) - 147.5) < 2)
        #expect(run.maxHeartRate == 175)
        #expect(run.zoneBounds.count == 5 && run.zoneSeconds.count == 5)
        #expect(abs(run.zoneSeconds.reduce(0, +) - 595) < 6)
        #expect(run.zoneSeconds[1] > 250 && run.zoneSeconds[4] > 250)
        #expect(run.heartLine.count == 60 && run.heartLine.first?.time == 5)
    }

    func block(_ work: Bool, _ start: Double, _ end: Double, part: GuidedPart = .main, pace: ClosedRange<Double>? = nil,
               hr: ClosedRange<Int>? = nil, meters: ClosedRange<Int>? = nil) -> GuidedBlockMark {
        GuidedBlockMark(work: work, part: part, start: start, end: end, plannedSeconds: Int(end - start), targetMeters: meters,
                        targetPaceKmh: pace, targetHeartRate: hr)
    }

    @Test func repsAreTheMainWorkBlocksAndSayWhetherTheTargetWasMet() {
        // Warm-up 120 s at 2.5 m/s, two 240 s reps at 4.2 and 3.4 m/s with 120 s between, cool-down.
        let legs: [(Int, Double)] = [(120, 2.5), (240, 4.2), (120, 2), (240, 3.4), (120, 2)]
        let hr = (0..<168).map { index -> HeartRateSample in
            let time = Double(index) * 5
            return HeartRateSample(time: time, bpm: time >= 120 && time <= 360 ? 176 : time >= 480 && time <= 720 ? 160 : 130)
        }
        let blocks = [block(true, 0, 120, part: .warmUp), block(true, 120, 360, hr: 171...181), block(false, 360, 480),
                      block(true, 480, 720, hr: 171...181), block(false, 720, 840), block(true, 840, 960, part: .coolDown)]
        let run = GuidedRunBuilder.build(recording(legs, blocks: blocks, hr: hr), heartZones: zones)
        #expect(run.reps.count == 2)
        #expect(run.reps[0].seconds == 240)
        #expect(run.reps[0].meters.map { abs($0 - 1008) < 20 } == true)
        #expect(run.reps[0].averageSpeedKmh.map { abs($0 - 15.1) < 0.5 } == true)
        #expect(run.reps[0].averageHeartRate == 176)
        #expect(run.reps[0].targetMet == true)
        #expect(run.reps[1].targetMet == false)
    }

    @Test func aSingleSteadyRunHasNoRepTable() {
        let run = GuidedRunBuilder.build(recording([(600, 3)], blocks: [block(true, 0, 600, hr: 0...133)]), heartZones: zones)
        #expect(run.reps.isEmpty)
    }

    @Test func paceAndDistanceTargetsAreJudgedWithTheWatchsOwnAllowance() {
        let pace = block(true, 0, 15, pace: 17...19)
        #expect(GuidedRunBuilder.targetMet(pace, seconds: 15, meters: 75, speedKmh: 18, heartRates: []) == true)
        #expect(GuidedRunBuilder.targetMet(pace, seconds: 15, meters: 60, speedKmh: 14.4, heartRates: []) == false)
        #expect(GuidedRunBuilder.targetMet(pace, seconds: 15, meters: nil, speedKmh: nil, heartRates: []) == nil)
        let distance = block(true, 0, 60, meters: 200...220)
        #expect(GuidedRunBuilder.targetMet(distance, seconds: 60, meters: 195, speedKmh: nil, heartRates: []) == true)
        #expect(GuidedRunBuilder.targetMet(distance, seconds: 60, meters: 150, speedKmh: nil, heartRates: []) == false)
        // A heart-rate target on a bout too short for the heart rate to settle is not judged.
        let short = block(true, 0, 60, hr: 171...181)
        #expect(GuidedRunBuilder.targetMet(short, seconds: 60, meters: 200, speedKmh: nil,
                                           heartRates: [HeartRateSample(time: 50, bpm: 120)]) == nil)
        #expect(GuidedRunBuilder.targetMet(block(true, 0, 60), seconds: 60, meters: 200, speedKmh: 12, heartRates: []) == nil)
    }

    @Test func theRouteIsThinned() {
        let run = GuidedRunBuilder.build(recording([(3600, 3)]), heartZones: zones)
        #expect(run.route.count <= GuidedRunBuilder.maxRoutePoints && run.route.count > 100)
        let slow = GuidedRunBuilder.build(recording([(100, 3)]), heartZones: zones)
        #expect(slow.route.count > 20 && slow.route.count < 60)
    }

    @Test func theRecordingTravelsAsAFileAndTheLogKeepsOneCopy() throws {
        let source = recording([(60, 3)], blocks: [block(true, 0, 60, pace: 10...12)])
        let decoded = try #require(GuidedRunRecording.decode(source.encoded()))
        #expect(decoded == source)
        #expect(decoded.blocks.first?.targetPaceKmh == 10...12)
        var log = GuidedRunLog()
        let run = GuidedRunBuilder.build(source, heartZones: zones)
        log.add(run)
        log.add(run)
        #expect(log.runs.count == 1)
        let other = GuidedRunLog(runs: [GuidedRunBuilder.build(recording([(60, 3)]), heartZones: zones)])
        #expect(GuidedRunLog.merged(phone: log, other: other).runs.count == 2)
        #expect(GuidedRunLog.merged(phone: log, other: log).runs.count == 1)
    }

    @Test func theRunsTravelInBackups() throws {
        var contents = BackupContents(createdAt: now, appVersion: "1.0")
        contents.guidedRuns = DemoData.guidedRuns(now: now, calendar: calendar)
        let (restored, _) = try BackupArchive.decode(BackupArchive.encode(contents))
        #expect(restored.guidedRuns == contents.guidedRuns)
        let empty = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: now, appVersion: "1.0"))).contents
        #expect(empty.guidedRuns.isEmpty)
    }

    @Test func theDemoRunsLookLikeRuns() {
        let runs = DemoData.guidedRuns(now: now, calendar: calendar).runs
        #expect(runs.count == 4 && runs.filter(\.isFromHealth).count == 1)
        let vo2 = runs.first { $0.workout == .fourByFour }
        #expect(vo2?.reps.count == 4)
        #expect(vo2?.reps.map(\.targetMet) == [true, true, true, false])
        #expect((vo2?.meters ?? 0) > 6000)
        #expect(runs.first { $0.workout == .fifteenFifteen }?.reps.count == 10)
        #expect(runs.first { $0.workout == .fifteenFifteen }?.reps.allSatisfy { $0.targetMet == true } == true)
        #expect(runs.first { $0.workout == .easyRun }?.reps.isEmpty == true)
        #expect(runs.allSatisfy { $0.fastestKilometerSeconds != nil && !$0.route.isEmpty })
    }

    @Test func theListGetsAChipPerTypeThatHasARecordWithItsCount() {
        let runs = DemoData.guidedRuns(now: now, calendar: calendar).runs
        let gym = DemoData.gymLog(now: now, calendar: calendar).sessions
        let none = SessionListing.filters(summaries: [], runs: [], gym: [])
        #expect(none == [SessionFilterCount(filter: .all, count: 0)])
        let onlyRuns = SessionListing.filters(summaries: [], runs: runs, gym: []).map(\.filter)
        #expect(onlyRuns == [.all, .run])
        let both = SessionListing.filters(summaries: [], runs: runs, gym: gym)
        #expect(both.map(\.filter) == [.all, .run, .gym])
        #expect(both.map(\.count) == [runs.count + gym.count, runs.count, gym.count])
    }

    @Test func theListMixesTheTypesNewestFirst() {
        let runs = DemoData.guidedRuns(now: now, calendar: calendar).runs
        let gym = DemoData.gymLog(now: now, calendar: calendar).sessions
        let all = SessionListing.items(summaries: [], runs: runs, gym: gym, filter: .all)
        #expect(all.count == runs.count + gym.count)
        #expect(zip(all, all.dropFirst()).allSatisfy { $0.date >= $1.date })
        #expect(SessionListing.items(summaries: [], runs: runs, gym: gym, filter: .run).count == 4)
        #expect(SessionListing.items(summaries: [], runs: runs, gym: gym, filter: .gym).count == gym.count)
        #expect(SessionListing.items(summaries: [], runs: runs, gym: gym, filter: .match).isEmpty)
    }

    @Test func runsAddRecordsWithoutTouchingTheFootballOnes() {
        let runs = DemoData.guidedRuns(now: now, calendar: calendar).runs
        let records = Trends.records([], runs: runs, calendar: calendar)
        let longest = records.first { $0.id == "longestRun" }
        #expect(longest?.sessionID == runs.first { $0.workout == .easyRun }?.id)
        #expect(abs((longest?.value ?? 0) - 8) < 0.4)
        let fastest = records.first { $0.id == "fastestKilometer" }
        #expect(fastest?.unit == "km/h" && (fastest?.value ?? 0) > 15)
        #expect(fastest?.detail.hasSuffix(" /km") == true)
        let top = records.first { $0.id == "topSpeed" }
        #expect(top?.sessionID == runs.first(where: \.isFromHealth)?.id)
        #expect(!records.contains { $0.id == "distance" })
        #expect(Trends.records([], calendar: calendar).isEmpty)
    }

    @Test func theRunTitlesAreInEverySupportedLanguage() {
        let titles = AppLanguage.allCases.map { RunStrings.strings($0) }
        #expect(Set(titles.map(\.recordLongestRun)).count == titles.count)
        #expect(Set(titles.map(\.recordFastestKilometer)).count == titles.count)
    }
}
