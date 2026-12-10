@testable import AppCore
import Foundation
import Testing

struct AnalysisBughuntTests {
    static let projection = LocalProjection(origin: Fixture.origin)

    static func at(_ x: Double, _ y: Double) -> GeoCoordinate { projection.coordinate(x: x, y: y) }

    static let pitch = PitchCalibration(name: "P", corners: [at(0, 0), at(0, 100), at(60, 100), at(60, 0)], source: .manual)

    func analyse(_ record: SessionRecord, settings: AppSettings = AppSettings()) -> SessionAnalysis {
        SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))
    }

    // MARK: Heatmap and pitch estimate (#406)

    @Test func heatmapIgnoresFixesInsideTheSplitOffBreak() throws {
        var locations: [LocationSample] = []
        for t in 0..<600 { locations.append(LocationSample(time: Double(t), coordinate: Self.at(10, 20 + Double(t % 10)))) }
        for t in 600..<1500 { locations.append(LocationSample(time: Double(t), coordinate: Self.at(30, 50))) }
        for t in 1500..<2100 { locations.append(LocationSample(time: Double(t), coordinate: Self.at(50, 80 - Double(t % 10)))) }
        var record = SessionRecord(kind: .match, startDate: Date(), plannedPeriods: 2, locations: locations)
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 2100)]
        record.details.pitchOverride = Self.pitch
        let split = HalfTimeFinder.apply(HalfTimeSplit(breakStart: 600, breakEnd: 1500, minute: 11), to: record)

        let map = try #require(analyse(split).heatmap)
        let projector = try #require(PitchProjector(calibration: Self.pitch))
        let (u, v) = projector.project(Self.at(30, 50))
        let cell = Int(v * Double(map.rows)) * map.columns + Int(u * Double(map.columns))
        #expect(map.values[cell] < 0.01)
    }

    // MARK: Sprint metres obey the sprint gates (#407)

    @Test func aJumpedFixAddsNoSprintMetres() {
        // 3 m/s, one fix jumps 8 m ahead and stays: one fast segment, no sprint, and no metres in a fast zone either.
        let summary = MovementAnalyzer.summarize(MovementAnalyzer.segments(Fixture.run(speeds: [3, 3, 3, 11, 3, 3, 3])))
        let fast = summary.zones.filter { $0.band.id == "hsr" || $0.band.id == "sprint" }.reduce(0) { $0 + $1.meters }

        #expect(summary.sprints.isEmpty)
        #expect(fast == 0)
        #expect(isClose(summary.meters, 3 * 6 + 11))
    }

    @Test func inaccurateFixesAddNoSprintMetres() {
        let summary = MovementAnalyzer.summarize(MovementAnalyzer.segments(Fixture.run(speeds: [3, 8, 8, 8, 3], accuracy: 15)))
        let sprint = summary.zones.first { $0.band.id == "sprint" }?.meters ?? 0

        #expect(summary.sprints.isEmpty)
        #expect(sprint == 0)
    }

    @Test func aRealSprintStillCountsItsMetres() {
        let summary = MovementAnalyzer.summarize(MovementAnalyzer.segments(Fixture.run(speeds: [3, 5, 7.5, 8, 8, 7.5, 5, 3])))
        let sprint = summary.zones.first { $0.band.id == "sprint" }?.meters ?? 0

        #expect(summary.sprints.count == 1)
        #expect(isClose(sprint, 7.5 + 8 + 8 + 7.5))
    }
}
