@testable import AppCore
import Foundation
import Testing

struct PitchZonesTests {
    static let projection = LocalProjection(origin: Fixture.origin)

    /// x meters east, y meters north of the fixture origin.
    static func at(_ x: Double, _ y: Double) -> GeoCoordinate {
        projection.coordinate(x: x, y: y)
    }

    /// 100 m × 60 m, the length running north. Corners clockwise seen from above (A south-west).
    static let clockwise = PitchCalibration(name: "Clockwise", corners: [at(0, 0), at(0, 100), at(60, 100), at(60, 0)], source: .manual)
    /// The same size listed the other way round, west of the origin.
    static let anticlockwise = PitchCalibration(name: "Anticlockwise", corners: [at(0, 0), at(0, 100), at(-60, 100), at(-60, 0)], source: .manual)

    /// Standing at one spot from `from` to `to` seconds, one fix a second.
    func stand(_ x: Double, _ y: Double, from: Int, to: Int) -> [LocationSample] {
        (from..<to).map { LocationSample(time: Double($0), coordinate: Self.at(x, y)) }
    }

    func zones(_ record: SessionRecord, _ pitch: PitchCalibration = clockwise, flipped: Bool = false) throws -> PitchZones {
        let projector = try #require(PitchProjector(calibration: pitch))
        return PitchZones.build(record: record, projector: projector, estimatedPitch: false, flipped: flipped)
    }

    @Test func cornerOrderTellsWhichWayTheWidthRuns() throws {
        let cw = try #require(PitchProjector(calibration: Self.clockwise))
        let acw = try #require(PitchProjector(calibration: Self.anticlockwise))
        #expect(!cw.widthRunsLeft)
        #expect(acw.widthRunsLeft)
    }

    @Test func leftIsTheAttackersLeftWhateverTheCornerOrder() throws {
        // Attacking north, the west touchline is on the left.
        let west = SessionRecord(kind: .training, startDate: Date(), locations: stand(8, 85, from: 0, to: 60))
        let total = try zones(west).total
        #expect(isClose(total.share(.attacking, .left, .time), 1))

        let westOfOther = SessionRecord(kind: .training, startDate: Date(), locations: stand(-52, 85, from: 0, to: 60))
        let other = try zones(westOfOther, Self.anticlockwise).total
        #expect(isClose(other.share(.attacking, .left, .time), 1))
        let eastOfOther = SessionRecord(kind: .training, startDate: Date(), locations: stand(-8, 15, from: 0, to: 60))
        let otherEast = try zones(eastOfOther, Self.anticlockwise).total
        #expect(isClose(otherEast.share(.defensive, .right, .time), 1))
    }

    @Test func heatmapRowsRunFromTheLeftTouchlineWhateverTheCornerOrder() throws {
        let cw = try #require(PitchProjector(calibration: Self.clockwise))
        let acw = try #require(PitchProjector(calibration: Self.anticlockwise))
        let hotRow = { (map: Heatmap) in map.values.indices.max { map.values[$0] < map.values[$1] }! / map.columns }
        let west = Heatmap.build(samples: stand(8, 50, from: 0, to: 30), projector: cw)
        let westOfOther = Heatmap.build(samples: stand(-52, 50, from: 0, to: 30), projector: acw)
        #expect(hotRow(west) < west.rows / 2)
        #expect(hotRow(westOfOther) == hotRow(west))
    }

    @Test func secondHalfOfAMatchIsMirroredLikeTheHeatmap() throws {
        // Same spot in both halves (north-west corner area); ends change at half-time.
        var record = SessionRecord(kind: .match, startDate: Date(), plannedPeriods: 2,
                                   locations: stand(8, 85, from: 0, to: 600) + stand(8, 85, from: 700, to: 1300))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 600), ActiveInterval(period: 1, start: 700, end: 1300)]
        let result = try zones(record)

        #expect(result.periods.count == 2)
        #expect(isClose(result.periods[0].share(.attacking, .left, .time), 1))
        #expect(isClose(result.periods[1].share(.defensive, .right, .time), 1))
        #expect(isClose(result.total.share(third: .attacking, .time), 0.5, tolerance: 0.01))
        #expect(isClose(result.total.share(third: .defensive, .time), 0.5, tolerance: 0.01))

        // A training session does not swap ends.
        var training = record
        training.kind = .training
        let trainingTotal = try zones(training).total
        #expect(isClose(trainingTotal.share(.attacking, .left, .time), 1))
    }

    @Test func swappedDirectionTurnsThePitchRound() throws {
        let record = SessionRecord(kind: .training, startDate: Date(), locations: stand(8, 85, from: 0, to: 60))
        let result = try zones(record, flipped: true)
        #expect(isClose(result.total.share(.defensive, .right, .time), 1))
    }

    @Test func distanceSplitsAlongTheRunAndIgnoresGPSJumps() throws {
        // Down the middle from y = 5 to y = 95 at 3 m/s, then one fix 300 m away.
        var samples = (0...30).map { LocationSample(time: Double($0), coordinate: Self.at(30, 5 + 3 * Double($0))) }
        samples.append(LocationSample(time: 31, coordinate: Self.at(30, 400)))
        let record = SessionRecord(kind: .training, startDate: Date(), locations: samples)
        let result = try zones(record)

        #expect(isClose(result.total.total(.distance), 90, tolerance: 0.5))
        for third in PitchZoneTotals.Third.allCases {
            #expect(isClose(result.total.share(third: third, .distance), 1.0 / 3, tolerance: 0.04), "\(third)")
        }
        #expect(isClose(result.total.share(channel: .centre, .distance), 1))
        #expect(result.total.outsideSeconds > 0)
    }

    @Test func timeOffThePitchIsCountedApart() throws {
        // 3 m behind the goal line is GPS noise; 20 m out is the bench.
        let record = SessionRecord(kind: .training, startDate: Date(),
                                   locations: stand(30, -3, from: 0, to: 30) + stand(30, -20, from: 30, to: 90))
        let result = try zones(record)
        #expect(isClose(result.total.total(.time), 30))
        #expect(isClose(result.total.outsideSeconds, 60))
        #expect(isClose(result.total.share(.defensive, .centre, .time), 1))
    }

    @Test func pausesAreLeftOut() throws {
        var record = SessionRecord(kind: .training, startDate: Date(),
                                   locations: stand(30, 50, from: 0, to: 100) + stand(30, 90, from: 100, to: 200))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 99)]
        let result = try zones(record)
        #expect(isClose(result.total.share(.middle, .centre, .time), 1))
    }

    @Test func analysisFlagsAnEstimatedOutline() throws {
        let run = (0..<120).map { i -> LocationSample in
            let t = Double(i)
            return LocationSample(time: t, coordinate: Self.at(30 + 20 * sin(t / 9), 50 + 40 * sin(t / 17)))
        }
        let record = SessionRecord(kind: .training, startDate: Date(), locations: run)
        let guessed = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        #expect(guessed.pitchIsEstimated)
        #expect(guessed.pitchZones == nil)
        #expect(guessed.heatmap != nil)
        #expect(SessionSummary(record: record, analysis: guessed).pitchZonesVisited == nil)

        var settings = AppSettings()
        settings.pitches = [Self.clockwise]
        var onPitch = record
        onPitch.details.pitchID = Self.clockwise.id
        let known = try #require(SessionAnalysis(record: onPitch, settings: settings,
                                                 context: AnalysisContext(currentYear: 2026)).pitchZones)
        #expect(!known.estimatedPitch)
        #expect(!SessionAnalysis(record: onPitch, settings: settings, context: AnalysisContext(currentYear: 2026)).pitchIsEstimated)
        #expect(isClose(known.total.total(.time) + known.total.outsideSeconds, 120))
    }

    @Test func swappedDirectionAlsoTurnsTheHeatmap() throws {
        var settings = AppSettings()
        settings.pitches = [Self.clockwise]
        var record = SessionRecord(kind: .training, startDate: Date(), locations: stand(30, 90, from: 0, to: 60))
        record.details.pitchID = Self.clockwise.id
        let context = AnalysisContext(currentYear: 2026)
        let normal = try #require(SessionAnalysis(record: record, settings: settings, context: context).heatmap)
        record.details.attackingDirectionFlipped = true
        let flipped = try #require(SessionAnalysis(record: record, settings: settings, context: context).heatmap)

        let hottest = { (map: Heatmap) in map.values.indices.max { map.values[$0] < map.values[$1] }! % map.columns }
        #expect(hottest(normal) > normal.columns / 2)
        #expect(hottest(flipped) < flipped.columns / 2)
    }

    @Test func detailsWithoutTheSwapStillDecode() throws {
        let details = try JSONDecoder().decode(SessionDetails.self, from: Data(#"{"name":"Match","notes":""}"#.utf8))
        let flipped = details.attackingDirectionFlipped
        #expect(flipped == nil)
    }

    // MARK: Sentence

    static func totals(_ grid: [[Double]]) -> PitchZoneTotals {
        var totals = PitchZoneTotals()
        for third in 0..<3 {
            for channel in 0..<3 {
                totals.seconds[third * 3 + channel] = grid[third][channel]
                totals.meters[third * 3 + channel] = grid[third][channel] * 2
            }
        }
        return totals
    }

    @Test func sentenceNamesTheBusiestThirdAndTheSide() throws {
        // Rows: defensive, middle, attacking; columns: left, centre, right.
        let leaningRight = Self.totals([[10, 10, 10], [10, 16, 20], [8, 8, 8]])
        let en = try #require(PitchZones.sentence(leaningRight, .time, strings: L10n.motivation(.en)))
        #expect(en == "You spent 46 % of your time in the middle third, more on the right.")
        let cs = try #require(PitchZones.sentence(leaningRight, .distance, strings: L10n.motivation(.cs)))
        #expect(cs == "46 % vzdálenosti připadá na střední třetinu, víc vpravo.")

        let balanced = Self.totals([[5, 5, 5], [10, 10, 12], [20, 13, 20]])
        let de = try #require(PitchZones.sentence(balanced, .time, strings: L10n.motivation(.de)))
        #expect(de == "53 % deiner Zeit warst du im Angriffsdrittel, gleichmäßig über die Breite.")

        let nothing = PitchZones.sentence(PitchZoneTotals(), .time, strings: L10n.motivation(.en))
        #expect(nothing == nil)
    }

    @Test func everyLanguageWritesTheZoneTexts() {
        for language in AppLanguage.allCases {
            let s = L10n.motivation(language)
            for third in PitchZoneTotals.Third.allCases {
                #expect(!s.third(third).isEmpty)
                for side in [ZoneSide.left, .right, .even] {
                    let text = s.zoneSentence(40, third, side, false)
                    #expect(text.contains("40"), "\(language)")
                    #expect(text != s.zoneSentence(40, third, side, true), "\(language) time and distance read the same")
                }
            }
            for channel in PitchZoneTotals.Channel.allCases {
                #expect(!s.channel(channel).isEmpty)
            }
            #expect(!s.zonesEstimated.isEmpty)
            #expect(s.zonesOutside(12).contains("12"))
        }
    }
}
