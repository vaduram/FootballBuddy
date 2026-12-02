@testable import AppCore
import Foundation
import Testing

/// Files from other apps are untrusted: a broken point must not poison the whole session.
struct ImportAuditTests {
    let gpx = """
    <?xml version="1.0" encoding="UTF-8"?>
    <gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1"><trk><trkseg>
      <trkpt lat="50.0" lon="15.0"><time>2026-11-28T10:00:00Z</time></trkpt>
      <trkpt lat="NaN" lon="15.0"><time>2026-11-28T10:00:01Z</time></trkpt>
      <trkpt lat="50.00003" lon="15.0"><time>2026-11-28T10:00:02Z</time></trkpt>
      <trkpt lat="95" lon="15.0"><time>2026-11-28T10:00:03Z</time></trkpt>
      <trkpt lat="50.00006" lon="inf"><time>2026-11-28T10:00:04Z</time></trkpt>
      <trkpt lat="50.00006" lon="15.0"><time>2026-11-28T10:00:05Z</time></trkpt>
    </trkseg></trk></gpx>
    """

    let tcx = """
    <?xml version="1.0" encoding="UTF-8"?>
    <TrainingCenterDatabase xmlns="http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2">
      <Activities><Activity Sport="Other"><Lap StartTime="2026-11-28T10:00:00Z"><Track>
        <Trackpoint><Time>2026-11-28T10:00:00Z</Time>
          <Position><LatitudeDegrees>50.0</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position></Trackpoint>
        <Trackpoint><Time>2026-11-28T10:00:01Z</Time>
          <Position><LatitudeDegrees>nan</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position>
          <HeartRateBpm><Value>120</Value></HeartRateBpm></Trackpoint>
        <Trackpoint><Time>2026-11-28T10:00:02Z</Time>
          <Position><LatitudeDegrees>50.00003</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position></Trackpoint>
      </Track></Lap></Activity></Activities>
    </TrainingCenterDatabase>
    """

    func analyse(_ record: SessionRecord) -> SessionAnalysis {
        SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
    }

    @Test func gpxPointsWithoutAValidPositionAreSkipped() throws {
        let record = try GPX.importSession(Data(gpx.utf8), kind: .training)

        #expect(record.locations.map(\.time) == [0, 2, 5])
        let meters = analyse(record).report.movement.meters
        #expect(meters.isFinite && meters > 6 && meters < 7.5)
        _ = try SessionCodec.encode(record)
    }

    @Test func tcxPointsWithoutAValidPositionKeepTheirHeartRate() throws {
        let record = try TCX.importSession(Data(tcx.utf8), kind: .training)

        #expect(record.locations.map(\.time) == [0, 2])
        #expect(record.heartRates.map(\.bpm) == [120])
        #expect(analyse(record).report.movement.meters.isFinite)
    }

    /// GPX declares lat and lon as xsd:decimal, which has no exponent; Swift prints 0.00001 as "1e-05".
    @Test func exportWritesPlainDecimalsNearTheEquatorAndGreenwich() throws {
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_795_860_000))
        record.locations = [
            LocationSample(time: 0, coordinate: GeoCoordinate(latitude: 51.4779, longitude: -0.00001)),
            LocationSample(time: 1, coordinate: GeoCoordinate(latitude: 0.000004, longitude: 0.00002)),
        ]

        let text = GPX.export(record)
        let back = try GPX.importSession(Data(text.utf8), kind: .training)

        #expect(!text.contains("e-"))
        #expect(back.locations.count == 2)
        #expect(abs((back.locations.first?.coordinate.longitude ?? 0) + 0.00001) < 1e-7)
    }

    private func summary(start: Date, activeMinutes: Double) -> SessionSummary {
        let record = SessionRecord(kind: .match, startDate: start)
        var s = SessionSummary(record: record, analysis: analyse(record))
        s.activeSeconds = activeMinutes * 60
        return s
    }

    private func file(start: Date, minutes: Double) -> SessionRecord {
        SessionRecord(kind: .match, startDate: start, intervals: [ActiveInterval(period: 0, start: 0, end: minutes * 60)])
    }

    /// The same match from a second watch started three minutes earlier and ran through half-time:
    /// importing it would count the match twice.
    @Test func fileOverlappingASessionInTheAppIsRefused() {
        let kickoff = Date(timeIntervalSince1970: 1_795_860_000)
        let inApp = summary(start: kickoff, activeMinutes: 95)
        let warmUp = summary(start: kickoff.addingTimeInterval(-45 * 60), activeMinutes: 25)

        let sameFileAgain = ActivityFile.existing(file(start: kickoff, minutes: 95), among: [warmUp, inApp])?.id
        let secondWatch = ActivityFile.existing(file(start: kickoff.addingTimeInterval(-180), minutes: 113), among: [warmUp, inApp])?.id
        let cooldownAfter = ActivityFile.existing(file(start: kickoff.addingTimeInterval(94 * 60), minutes: 20), among: [warmUp, inApp])?.id

        #expect(sameFileAgain == inApp.id)
        #expect(secondWatch == inApp.id)
        #expect(cooldownAfter == nil)
    }

    @Test func emptyOrForeignFilesAreRejected() {
        #expect(throws: (any Error).self) { try ActivityFile.importSession(Data(), kind: .training) }
        #expect(throws: (any Error).self) { try ActivityFile.importSession(Data("hello".utf8), kind: .training) }
        #expect(throws: (any Error).self) { try ActivityFile.importSession(Data([0x0E, 0x10, 0, 0, 0xFF, 0xFF, 0xFF, 0x7F] + Array(".FIT".utf8) + [0, 0]), kind: .training) }
    }
}
