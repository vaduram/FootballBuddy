import AppCore
import Foundation
import Testing

struct GPXTests {
    @Test func exportThenImportKeepsTrackHalvesAndHeartRate() throws {
        let match = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_870_800), effort: 7, seed: 18)

        let gpx = GPX.export(match)
        let imported = try GPX.importSession(Data(gpx.utf8), kind: .match)

        #expect(imported.intervals.count == 2)
        #expect(imported.locations.count == match.locations.count)
        #expect(imported.startDate == match.startDate)
        // GPX times have whole seconds; the demo samples are on whole seconds too
        #expect(imported.locations.last?.time == match.locations.last?.time)
        #expect(imported.heartRates.count > match.heartRates.count)
        #expect(imported.details.name == "Friendly match")
        let distanceBefore = MovementAnalyzer.summarize(MovementAnalyzer.segments(match.locations)).meters
        let distanceAfter = MovementAnalyzer.summarize(MovementAnalyzer.segments(imported.locations)).meters
        #expect(abs(distanceBefore - distanceAfter) < 5)
    }

    @Test func importsGarminStyleFile() throws {
        let gpx = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx creator="Garmin Connect" version="1.1" xmlns="http://www.topografix.com/GPX/1/1"
             xmlns:ns3="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">
          <trk><name>Football</name><type>soccer</type><trkseg>
            <trkpt lat="50.0000000" lon="15.0000000"><time>2026-11-28T10:00:00.000Z</time>
              <extensions><ns3:TrackPointExtension><ns3:hr>120</ns3:hr></ns3:TrackPointExtension></extensions></trkpt>
            <trkpt lat="50.0000300" lon="15.0000000"><time>2026-11-28T10:00:01.000Z</time>
              <extensions><ns3:TrackPointExtension><ns3:hr>122</ns3:hr></ns3:TrackPointExtension></extensions></trkpt>
          </trkseg></trk>
        </gpx>
        """

        let record = try GPX.importSession(Data(gpx.utf8), kind: .training)

        #expect(record.details.name == "Football")
        #expect(record.locations.count == 2)
        #expect(record.heartRates.map(\.bpm) == [120, 122])
        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 1)])
    }

    /// GPX 1.1 types `time` as xsd:dateTime, where the zone is optional, and says it is UTC.
    @Test func timesWithoutAZoneAreUTC() throws {
        let gpx = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1"><trk><trkseg>
          <trkpt lat="50.0" lon="15.0"><time>2026-11-28T10:00:00</time></trkpt>
          <trkpt lat="50.00003" lon="15.0"><time>2026-11-28T10:00:01.500</time></trkpt>
          <trkpt lat="50.00006" lon="15.0"><time>2026-11-28T12:00:03+02:00</time></trkpt>
          <trkpt lat="50.00009" lon="15.0"><time>2026-11-28T10:00:04.250Z</time></trkpt>
        </trkseg></trk></gpx>
        """

        let record = try GPX.importSession(Data(gpx.utf8), kind: .training)

        #expect(record.startDate == Date(timeIntervalSince1970: 1_795_860_000))
        #expect(record.locations.map(\.time) == [0, 1.5, 3, 4.25])
    }

    @Test func fileWithoutPointsIsRejected() {
        let gpx = #"<gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1"><trk><trkseg></trkseg></trk></gpx>"#

        #expect(throws: GPX.ImportError.noTrackPoints) {
            try GPX.importSession(Data(gpx.utf8), kind: .training)
        }
    }

    /// One segment with points at the given seconds after 10:00 UTC on 28 Nov 2026, walking north.
    private func oneSegment(_ seconds: [Int]) -> String {
        let start = Date(timeIntervalSince1970: 1_795_860_000)
        let formatter = ISO8601DateFormatter()
        let points = seconds.enumerated().map { index, second in
            "<trkpt lat=\"\(String(format: "%.7f", 50 + Double(index) * 0.00001))\" lon=\"15.0\"><time>"
                + formatter.string(from: start.addingTimeInterval(Double(second))) + "</time></trkpt>"
        }
        return #"<?xml version="1.0" encoding="UTF-8"?><gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1"><trk><trkseg>"#
            + points.joined(separator: "\n") + "</trkseg></trk></gpx>"
    }

    /// Garmin Connect and Strava may export a match as one segment with half-time only a gap in the times
    /// (DEVICE_INTEGRATIONS.md I1): a gap over 2 minutes splits it, so half-time is not played time (decision Z15).
    @Test func aHalfTimeGapInsideOneSegmentIsNotPlayedTime() throws {
        let seconds = Array(stride(from: 0, through: 2700, by: 5)) + Array(stride(from: 3600, through: 6300, by: 5))

        let record = try GPX.importSession(Data(oneSegment(seconds).utf8), kind: .match)

        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 2700),
                                     ActiveInterval(period: 0, start: 3600, end: 6300)])
        #expect(record.activeSeconds == 5400)
        #expect(record.locations.count == 1082)
        let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        #expect(analysis.report.duration == 5400)
        let format = record.importedFrom
        let gpx: ActivityFileFormat? = .gpx
        #expect(format == gpx)
    }

    /// Exactly 2 minutes keeps the segment whole; 121 s splits it.
    @Test func aGapOfTwoMinutesKeepsTheSegmentWhole() throws {
        let record = try GPX.importSession(Data(oneSegment([0, 60, 120, 240, 361, 365]).utf8), kind: .training)

        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 240),
                                     ActiveInterval(period: 0, start: 361, end: 365)])
    }
}
