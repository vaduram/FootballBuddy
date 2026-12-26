@testable import AppCore
import Foundation
import Testing

/// The pitch in metres: the heat-map grid, what is drawn, the edge tolerance of the zones (package D5a).
struct PitchMetresTests {
    private let projection = LocalProjection(origin: GeoCoordinate(latitude: 49.2, longitude: 16.6))

    private func at(_ x: Double, _ y: Double) -> GeoCoordinate { projection.coordinate(x: x, y: y) }

    /// A pitch from the origin, its length running east, corners anticlockwise.
    private func pitch(_ length: Double, _ width: Double, source: PitchSource = .manual) -> PitchCalibration {
        PitchCalibration(name: "P", corners: [at(0, 0), at(length, 0), at(length, width), at(0, width)], source: source)
    }

    private func projector(_ length: Double, _ width: Double) throws -> PitchProjector {
        try #require(PitchProjector(calibration: pitch(length, width)))
    }

    /// One fix a second at (x, y), from second `from` up to `to`.
    private func stand(_ x: Double, _ y: Double, from: Int, to: Int) -> [LocationSample] {
        (from..<to).map { LocationSample(time: Double($0), coordinate: at(x, y)) }
    }

    /// A player walking a wandering line over a `length` x `width` box.
    private func wander(_ length: Double, _ width: Double, count: Int = 900) -> [LocationSample] {
        (0..<count).map { i in
            let t = Double(i)
            return LocationSample(time: t, coordinate: at(length * (0.5 + 0.45 * sin(t * 0.013)), width * (0.5 + 0.45 * sin(t * 0.071))))
        }
    }

    // MARK: The grid

    @Test func theCellIsAboutFiveMetresWhateverThePitchSize() throws {
        let sizes: [(length: Double, width: Double, columns: Int, rows: Int)] = [
            (105, 68, 21, 14), (100, 64, 20, 13), (60, 40, 12, 8), (40, 25, 8, 5), (37, 27, 7, 5),
        ]
        for size in sizes {
            let grid = HeatmapGrid(length: size.length, width: size.width)
            #expect(grid.columns == size.columns && grid.rows == size.rows)
            let fromProjector = HeatmapGrid(projector: try projector(size.length, size.width))
            #expect(fromProjector == grid)
            #expect(abs(size.length / Double(grid.columns) - HeatmapGrid.cellMeters) < 0.5 * HeatmapGrid.cellMeters / 3)
        }
    }

    @Test func aTinyAndAHugeOutlineHitTheLimits() throws {
        let tiny = HeatmapGrid(length: 10, width: 6)
        #expect(tiny.columns == HeatmapGrid.minimumColumns && tiny.rows == HeatmapGrid.minimumRows)
        #expect(tiny.columns == 3 && tiny.rows == 2)
        let huge = HeatmapGrid(length: 400, width: 300)
        #expect(huge.columns == HeatmapGrid.maximumColumns && huge.rows == HeatmapGrid.maximumRows)
        #expect(huge.columns == 24 && huge.rows == 18)
        #expect(HeatmapGrid(length: .nan, width: .infinity) == HeatmapGrid(length: 0, width: 0))

        let map = Heatmap.build(samples: stand(3, 2, from: 0, to: 10), projector: try projector(10, 6))
        #expect(map.columns == 3 && map.rows == 2)
    }

    @Test func aFullSizePitchKeepsItsGridAndItsValues() throws {
        let full = try projector(105, 68)
        let track = wander(105, 68)
        let built = Heatmap.build(samples: track, projector: full)
        #expect(built.columns == 21 && built.rows == 14)
        #expect(built == Heatmap.build(samples: track, projector: full, columns: 21, rows: 14))
    }

    @Test func aSmallPitchGetsCoarserCells() throws {
        let small = try projector(37, 27)
        let map = Heatmap.build(samples: stand(3, 2, from: 0, to: 20) + stand(30, 20, from: 20, to: 30), projector: small)
        #expect(map.columns == 7 && map.rows == 5)
        #expect(map.values.count == 35)
        #expect(map.values.filter { $0 > 0 }.count == 2)
        #expect(map.values.max() == 1)
        let sixty = Heatmap.build(samples: wander(60, 40), projector: try projector(60, 40))
        #expect(sixty.columns == 12 && sixty.rows == 8)
    }

    @Test func theSecondHalfStillMirrorsOnASmallPitch() throws {
        let small = try projector(37, 27)
        let samples = stand(3, 2, from: 0, to: 20)
        let plain = Heatmap.build(samples: samples, projector: small)
        let mirrored = Heatmap.build(samples: samples, projector: small) { _ in true }
        let plainCell = try #require(plain.values.firstIndex(of: 1))
        let mirroredCell = try #require(mirrored.values.firstIndex(of: 1))
        #expect(plainCell + mirroredCell == plain.values.count - 1)
        let halves = Heatmap.build(samples: samples + stand(3, 2, from: 20, to: 40), projector: small) { $0 >= 20 }
        #expect(halves.values.filter { $0 == 1 }.count == 2)
    }

    @Test func theBrightestCellShareStillAddsUpOnASmallPitch() throws {
        let map = Heatmap.build(samples: stand(3, 2, from: 0, to: 30) + stand(30, 20, from: 30, to: 40), projector: try projector(37, 27))
        let share = try #require(map.peakShare)
        #expect(abs(share - 0.75) < 1e-9)
        #expect(abs(map.values.reduce(0, +) * share - 1) < 1e-9)
    }

    // MARK: What is drawn

    @Test func thePitchIsDrawnInItsRealProportionsWithinTheLimits() {
        #expect(abs(PitchDrawing(lengthMeters: 37, widthMeters: 27, estimated: false).aspect - 37.0 / 27) < 1e-12)
        #expect(abs(PitchDrawing(lengthMeters: 105, widthMeters: 68, estimated: false).aspect - 105.0 / 68) < 1e-12)
        #expect(PitchDrawing(lengthMeters: 100, widthMeters: 20, estimated: false).aspect == PitchDrawing.maximumAspect)
        #expect(PitchDrawing(lengthMeters: 30, widthMeters: 40, estimated: false).aspect == PitchDrawing.minimumAspect)
        #expect(PitchDrawing.minimumAspect == 1 && PitchDrawing.maximumAspect == 2.4)
    }

    @Test func fullMarkingsOnlyOnAFullSizeSavedPitch() {
        func drawing(_ length: Double, _ width: Double, estimated: Bool = false) -> PitchDrawing {
            PitchDrawing(lengthMeters: length, widthMeters: width, estimated: estimated)
        }
        #expect(drawing(105, 68).showsOutline && drawing(105, 68).showsMarkings)
        #expect(drawing(90, 45).showsMarkings)
        #expect(drawing(120, 90).showsMarkings)
        // Shorter than Law 1 allows for the full game: the outline and the halfway line only.
        #expect(drawing(89.9, 60).showsOutline && !drawing(89.9, 60).showsMarkings)
        #expect(drawing(60, 40).showsOutline && !drawing(60, 40).showsMarkings)
        #expect(drawing(37, 27).showsOutline && !drawing(37, 27).showsMarkings)
        // Too narrow to hold the 40.32 m wide penalty area.
        #expect(!drawing(100, 44).showsMarkings && drawing(100, 44).showsOutline)
        // A guess from the track draws no lines at all, whatever its size.
        #expect(!drawing(105, 68, estimated: true).showsOutline && !drawing(105, 68, estimated: true).showsMarkings)
        #expect(!drawing(37, 27, estimated: true).showsOutline)
    }

    @Test func aSizeThatMakesNoSenseFallsBackToTheStandardPitch() {
        for bad in [PitchDrawing(lengthMeters: 0, widthMeters: 0, estimated: false),
                    PitchDrawing(lengthMeters: .nan, widthMeters: 68, estimated: false),
                    PitchDrawing(lengthMeters: -5, widthMeters: 68, estimated: false)] {
            #expect(bad == PitchDrawing.fullSize)
        }
        #expect(PitchDrawing.fullSize.lengthMeters == 105 && PitchDrawing.fullSize.widthMeters == 68)
        #expect(PitchDrawing.fullSize.showsMarkings)
    }

    @Test func theProjectorReadsTheSizeFromTheCornersWhateverTheirOrder() throws {
        let anticlockwise = try projector(37, 27)
        #expect(abs(anticlockwise.lengthMeters - 37) < 0.05 && abs(anticlockwise.widthMeters - 27) < 0.05)
        // Starting on a short side: the length still runs along u.
        let shifted = PitchCalibration(name: "P", corners: [at(37, 0), at(37, 27), at(0, 27), at(0, 0)], source: .manual)
        let other = try #require(PitchProjector(calibration: shifted))
        #expect(abs(other.lengthMeters - 37) < 0.05 && abs(other.widthMeters - 27) < 0.05)
        let drawing = PitchDrawing(projector: other, estimated: false)
        #expect(abs(drawing.aspect - 37.0 / 27) < 0.01)
        // An estimate from the track is read the same way.
        let estimated = try #require(PitchProjector(fitting: wander(60, 40)))
        #expect(estimated.lengthMeters > estimated.widthMeters)
    }

    @Test func analysisHandsTheViewsTheDrawingAndTheGridOfTheOutlineItUsed() throws {
        var settings = AppSettings()
        let small = pitch(40, 25)
        settings.pitches = [small]
        var record = SessionRecord(kind: .training, startDate: Date(), locations: wander(40, 25))
        record.details.pitchID = small.id
        let context = AnalysisContext(currentYear: 2026)

        let analysis = SessionAnalysis(record: record, settings: settings, context: context)
        let heatmap = try #require(analysis.heatmap)
        #expect(heatmap.columns == 8 && heatmap.rows == 5)
        #expect(abs(analysis.pitchDrawing.lengthMeters - 40) < 0.05 && abs(analysis.pitchDrawing.widthMeters - 25) < 0.05)
        #expect(analysis.pitchDrawing.showsOutline && !analysis.pitchDrawing.showsMarkings)

        var big = pitch(105, 68)
        big.id = small.id
        settings.pitches = [big]
        let full = SessionAnalysis(record: record, settings: settings, context: context)
        #expect(full.pitchDrawing.showsMarkings)
        #expect(full.heatmap?.columns == 21 && full.heatmap?.rows == 14)

        let guessed = SessionAnalysis(record: SessionRecord(kind: .training, startDate: Date(), locations: wander(40, 25)),
                                      settings: AppSettings(), context: context)
        #expect(guessed.pitchIsEstimated && !guessed.pitchDrawing.showsOutline && !guessed.pitchDrawing.showsMarkings)
    }

    // MARK: Edge tolerance in metres

    private func zoneSeconds(_ pitch: PitchCalibration, x: Double, y: Double) throws -> (inside: Double, outside: Double) {
        let record = SessionRecord(kind: .training, startDate: Date(), locations: stand(x, y, from: 0, to: 30))
        let result = PitchZones.build(record: record, projector: try #require(PitchProjector(calibration: pitch)), estimatedPitch: false)
        return (result.total.total(.time), result.total.outsideSeconds)
    }

    @Test func aFixAFewMetresOutsideTheLinesStillCountsOnASmallPitch() throws {
        let small = pitch(37, 27)
        // 3 m beyond the touchline is 11 % of the width: 5 % of it (1.35 m) put this fix off the pitch.
        let near = try zoneSeconds(small, x: 18, y: 30)
        #expect(near.inside == 30 && near.outside == 0)
        let beyond = try zoneSeconds(small, x: 18, y: 32)
        #expect(beyond.inside == 0 && beyond.outside == 30)
        let behindGoal = try zoneSeconds(small, x: -3.5, y: 13)
        #expect(behindGoal.inside == 30)
        #expect(try zoneSeconds(small, x: -4.5, y: 13).outside == 30)
    }

    @Test func theToleranceIsTheSameFourMetresOnAFullSizePitch() throws {
        let full = pitch(105, 68)
        #expect(PitchFinder.edgeToleranceMeters == 4)
        #expect(try zoneSeconds(full, x: 50, y: 71.5).inside == 30)
        #expect(try zoneSeconds(full, x: 50, y: 72.5).outside == 30)
        // Along the length it was 5.25 m; now 4 m.
        #expect(try zoneSeconds(full, x: 109.5, y: 30).outside == 30)
        #expect(try zoneSeconds(full, x: 108.5, y: 30).inside == 30)
    }

    // MARK: Analysis version 17

    @Test func theAnalysisVersionMovedForTheStoredZones() {
        #expect(SessionSummary.currentAnalysisVersion == 19)
    }

    @Test func aSummaryOfTheEarlierVersionIsRecomputedAndWhatThisVersionWritesDecodesAsItIs() throws {
        let record = SessionRecord(kind: .training, startDate: Date(), locations: wander(40, 25))
        var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                               context: AnalysisContext(currentYear: 2026)))
        #expect(summary.analysisVersion == SessionSummary.currentAnalysisVersion)
        #expect(!summary.isOutdated)
        summary.analysisVersion = 16
        #expect(summary.isOutdated)
        // An older app skips keys it does not know and keeps the summary: its version is not below that app's own.
        summary.analysisVersion = SessionSummary.currentAnalysisVersion
        let decoded = try JSONDecoder().decode(SessionSummary.self, from: try JSONEncoder().encode(summary))
        #expect(decoded == summary)
        #expect(!((decoded.analysisVersion ?? 0) < 16))
    }

    @Test func everyDemoSessionStillAnalysesOnTheFullAndOnTheSmallPitch() throws {
        let records = DemoData.library(now: Date(timeIntervalSince1970: 1_795_900_000))
        #expect(!records.isEmpty)
        let context = AnalysisContext(currentYear: 2026)
        var full = AppSettings()
        full.pitches = DemoData.pitches
        var small = AppSettings()
        small.pitches = DemoData.smallPitches
        for record in records {
            let big = SessionAnalysis(record: record, settings: full, context: context)
            let bigMap = try #require(big.heatmap)
            #expect(bigMap.columns == 21 && bigMap.rows == 14)
            #expect(big.pitchDrawing.showsMarkings)

            let squeezed = DemoData.onSmallPitch(record)
            let analysis = SessionAnalysis(record: squeezed, settings: small, context: context)
            let map = try #require(analysis.heatmap)
            #expect(map.columns == 8 && map.rows == 5)
            #expect(map.peakShare != nil)
            #expect(analysis.pitchDrawing.showsOutline && !analysis.pitchDrawing.showsMarkings)
            #expect(!analysis.pitchIsEstimated)
        }
    }
}
