import AppCore
import Foundation
import Testing
@testable import ValidationReportKit

enum Hand {
    static let lat0 = 50.0875
    static let lon0 = 14.4213
    static let start = Date(timeIntervalSince1970: 1_795_870_800)
    static let metersPerDegree = Geo.earthRadiusMeters * .pi / 180

    static func place(east: Double, north: Double) -> GeoCoordinate {
        GeoCoordinate(latitude: lat0 + north / metersPerDegree,
                      longitude: lon0 + east / (metersPerDegree * cos(lat0 * .pi / 180)))
    }

    static func fix(_ time: Double, east: Double = 0, north: Double = 0, accuracy: Double? = 5, speed: Double? = nil,
                    speedAccuracy: Double? = nil) -> LocationSample {
        LocationSample(time: time, coordinate: place(east: east, north: north), horizontalAccuracy: accuracy, speed: speed,
                       speedAccuracy: speedAccuracy)
    }

    static func record(locations: [LocationSample], heartRates: [HeartRateSample] = [], end: Double? = nil) -> SessionRecord {
        let last = end ?? locations.last?.time ?? 0
        var record = SessionRecord(
            id: UUID(uuidString: "AAAAAAAA-2222-3333-4444-555555555555")!, kind: .training, startDate: start,
            intervals: [ActiveInterval(period: 0, start: 0, end: last)], locations: locations, heartRates: heartRates
        )
        record.details = SessionDetails(name: "Hand made")
        record.watchModel = "Watch7,5"
        return record
    }
}

struct MeasurementTests {
    /// 60 s of standing that drifts 0.5 m east every second: 59 segments of 0.5 m, the receiver says 0.3 m/s.
    func driftingRecord() -> SessionRecord {
        Hand.record(locations: (0..<60).map { Hand.fix(Double($0), east: 0.5 * Double($0), speed: 0.3) })
    }

    @Test func driftWhileStandingIsTheSumOfTheSegments() {
        let s = Measure.standing(Track(driftingRecord()), 0...59)

        #expect(abs(s.appMeters - 29.5) < 0.01)
        #expect(abs(s.rawMeters - 29.5) < 0.01)
        #expect(s.segmentCount == 59)
        #expect(abs(s.appMetersPerMinute - 29.5 / (59.0 / 60)) < 0.01)
        #expect(abs((s.radiusMax ?? 0) - 14.75) < 0.01)
        #expect(abs((s.radiusMedian ?? 0) - 7.5) < 0.1)
    }

    @Test func theTwoZeroingRulesDropTheMicroSegments() {
        let s = Measure.standing(Track(driftingRecord()), 0...59)

        #expect(s.metersAfterSpeedRule == 0)
        #expect(s.segmentsWithoutReceiverSpeed == 0)
        #expect(s.metersAfterAccuracyRule == 0)
    }

    @Test func aSegmentWithoutReceiverSpeedStaysUnderTheSpeedRule() {
        let record = Hand.record(locations: (0..<10).map { Hand.fix(Double($0), east: 0.5 * Double($0)) })
        let s = Measure.standing(Track(record), 0...9)

        #expect(abs(s.metersAfterSpeedRule - 4.5) < 0.01 && s.segmentsWithoutReceiverSpeed == 9)
    }

    @Test func aSegmentLongerThanItsAccuracyStaysUnderTheAccuracyRule() {
        let record = Hand.record(locations: (0..<10).map { Hand.fix(Double($0), east: 3 * Double($0), accuracy: 2) })
        let s = Measure.standing(Track(record), 0...9)

        #expect(abs(s.metersAfterAccuracyRule - 27) < 0.01)
    }

    @Test func aLapIsComparedWithTheKnownLength() {
        let fixes = (0...100).map { Hand.fix(Double($0), east: 2 * Double($0)) }
        let l = Measure.lap(Track(Hand.record(locations: fixes)), 0...100, knownMeters: 190)

        #expect(abs(l.appMeters - 200) < 0.05)
        #expect(abs((l.appErrorPercent ?? 0) - (10.0 / 190 * 100)) < 0.05)
        #expect(Measure.lap(Track(Hand.record(locations: fixes)), 0...100, knownMeters: nil).appErrorPercent == nil)
    }

    /// A flying run: 8 m/s east for 10 s, the receiver says 8.5 m/s (accuracy 0.4), hand-timed 40 m in 5.0 s.
    func flyingRecord() -> SessionRecord {
        Hand.record(locations: (0...10).map {
            Hand.fix(Double($0), east: 8 * Double($0), speed: 8.5, speedAccuracy: 0.4)
        })
    }

    @Test func theTopSpeedOfAFlyingRunIsComparedWithTheHandTime() {
        let x = Measure.flying(Track(flyingRecord()), 0...10, knownMeters: 40, handSeconds: 5)

        #expect(abs(x.positionalSustained - 8) < 0.01 && abs(x.positionalSingle - 8) < 0.01)
        #expect(x.receiverSingle == 8.5 && x.receiverSustained == 8.5 && x.receiverSpeedAccuracyAtMax == 0.4)
        #expect(x.handAverage == 8)
        #expect(abs((x.positionalMinusHand ?? 1)) < 0.01)
        #expect(abs((x.receiverMinusHand ?? 0) - 0.5) < 1e-9)
    }

    @Test func withoutAHandTimeThereIsNoComparison() {
        let x = Measure.flying(Track(flyingRecord()), 0...10, knownMeters: 40, handSeconds: nil)

        #expect(x.handAverage == nil && x.positionalMinusHand == nil && x.receiverMinusHand == nil)
    }

    @Test func theTwoSpeedsAreComparedInTheBandOfTheirMean() {
        let rows = Measure.speedBands(Track(flyingRecord()), 0...10)

        #expect(rows.count == 1)
        #expect(rows[0].id == ZoneBand.sprintID && rows[0].pairs == 10)
        #expect(abs(rows[0].meanPositional - 8) < 0.01 && rows[0].meanReceiver == 8.5)
        #expect(abs(rows[0].meanDifference - 0.5) < 0.01 && abs(rows[0].meanAbsoluteDifference - 0.5) < 0.01)
    }

    @Test func aSlowPairLandsInAnotherBand() {
        let slow = Hand.record(locations: (0...10).map { Hand.fix(Double($0), east: 1 * Double($0), speed: 1.4) })
        let rows = Measure.speedBands(Track(slow), 0...10)

        #expect(rows.map(\.id) == ["walk"] && abs(rows[0].meanDifference - 0.4) < 0.01)
    }

    /// 600 s: the first 300 s at 2 m/s, the next 300 s at 3 m/s.
    func twoHalves() -> SessionRecord {
        var east = 0.0
        var fixes = [Hand.fix(0, speed: 2)]
        for second in 1...600 {
            east += second <= 300 ? 2 : 3
            fixes.append(Hand.fix(Double(second), east: east, speed: second <= 300 ? 2 : 3))
        }
        return Hand.record(locations: fixes)
    }

    @Test func theMostIntenseFiveMinutesAreTheBestWindow() throws {
        let track = Track(twoHalves())
        let positional = try #require(Measure.bestWindow(pieces: Measure.positionalPieces(track, 0...600), 0...600))
        let receiver = try #require(Measure.bestWindow(pieces: Measure.receiverPieces(track, 0...600), 0...600))

        #expect(abs(positional.metersPerMinute - 180) < 0.1 && abs(positional.start - 300) < 1e-9 && abs(positional.trackedShare - 1) < 1e-9)
        #expect(abs(receiver.metersPerMinute - 180) < 1e-9 && receiver.start == 300)
    }

    @Test func aBlockShorterThanFiveMinutesHasNoBestWindow() {
        let track = Track(twoHalves())

        #expect(Measure.bestWindow(pieces: Measure.positionalPieces(track, 0...200), 0...200) == nil)
    }

    @Test func heartRateCoverageHoldsASampleForAtMostThirtySeconds() {
        let samples = (0..<20).map { HeartRateSample(time: Double($0 * 5), bpm: $0 < 10 ? 150 : 185) }
            + [HeartRateSample(time: 160, bpm: 120)]
        let track = Track(Hand.record(locations: [Hand.fix(0)], heartRates: samples, end: 200))
        let h = Measure.heartRate(track, 0...200, maxHeartRate: 200)

        #expect(h.samples == 21)
        #expect(h.medianInterval == 5)
        // 19 holds of 5 s; the sample at 95 holds 30 s (next at 160); the one at 160 holds 30 s (the block ends at 200).
        // Gaps: 95 to 160 (65 s) and 160 to the end (40 s).
        #expect(abs(h.coveredSeconds - (19 * 5 + 30 + 30)) < 1e-9)
        #expect(abs(h.coverage - 155.0 / 200) < 1e-9)
        #expect(h.gapsOver30s == 2 && abs(h.longestGap - 65) < 1e-9)
        #expect(h.secondsAtOrAbove90 == 75)
        #expect(h.secondsAtOrAbove85 == 75)
        #expect(Measure.heartRate(track, 0...200, maxHeartRate: nil).secondsAtOrAbove90 == nil)
    }

    @Test func heartRateAgreementPairsTheNearestSamples() throws {
        let mine = Hand.record(locations: [Hand.fix(0)], heartRates: (0..<10).map { HeartRateSample(time: Double($0 * 5), bpm: 150) })
        var other = Hand.record(locations: [Hand.fix(0)], heartRates: (0..<10).map { HeartRateSample(time: Double($0 * 5), bpm: $0 < 5 ? 153 : 160) })
        other.startDate = Hand.start.addingTimeInterval(1)
        other.heartRates = other.heartRates.map { HeartRateSample(time: $0.time - 1 + 1, bpm: $0.bpm) }
        let a = try #require(Measure.agreement(Track(mine), 0...45, with: other))

        #expect(a.pairs == 10)
        #expect(abs(a.meanDifference - 6.5) < 1e-9 && abs(a.meanAbsoluteDifference - 6.5) < 1e-9)
        #expect(abs(a.shareWithin5 - 0.5) < 1e-9)
    }

    @Test func fixQualityCountsGapsAndAccuracy() {
        var fixes = (0..<5).map { Hand.fix(Double($0), accuracy: 4) }
        fixes += [Hand.fix(20, accuracy: 30), Hand.fix(21, accuracy: nil)]
        let q = Measure.quality(Track(Hand.record(locations: fixes)), 0...21)

        #expect(q.fixes == 7 && q.withReceiverSpeed == 0 && q.gapsOver10s == 1 && q.longestGap == 16)
        #expect(q.medianAccuracy == 4 && abs((q.shareAccuracyWithin10m ?? 0) - 5.0 / 6) < 1e-9)
    }
}

struct CornerTests {
    @Test func aCornerReportsTheMeanPosition() {
        let fixes = (0..<30).map { Hand.fix(Double($0), east: $0 % 2 == 0 ? -1 : 1, north: 2) }
        let block = Block(kind: .corner, label: "Roh A", start: 0, end: 29)
        let report = ReportBuilder.make(index: 1, record: Hand.record(locations: fixes), blocks: [block], options: ReportOptions(timeZone: TimeZone(identifier: "UTC")!))
        let centre = Measure.standing(Track(Hand.record(locations: fixes)), 0...29).centre

        #expect(abs((centre?.latitude ?? 0) - Hand.place(east: 0, north: 2).latitude) < 1e-9)
        #expect(abs((centre?.longitude ?? 0) - Hand.lon0) < 1e-9)
        #expect(report.contains("== Roh A (corner)") && report.contains("průměrná poloha 50.0875180, 14.4213000"))
    }
}
