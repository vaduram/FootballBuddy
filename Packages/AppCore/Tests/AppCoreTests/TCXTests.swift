import AppCore
import Foundation
import Testing

struct TCXTests {
    let sample = """
    <?xml version="1.0" encoding="UTF-8"?>
    <TrainingCenterDatabase xmlns="http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2">
      <Activities><Activity Sport="Other"><Id>2026-11-28T10:00:00Z</Id>
        <Lap StartTime="2026-11-28T10:00:00Z">
          <Track>
            <Trackpoint><Time>2026-11-28T10:00:00Z</Time>
              <Position><LatitudeDegrees>50.0</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position>
              <HeartRateBpm><Value>118</Value></HeartRateBpm></Trackpoint>
            <Trackpoint><Time>2026-11-28T10:00:01Z</Time>
              <HeartRateBpm><Value>119</Value></HeartRateBpm></Trackpoint>
            <Trackpoint><Time>2026-11-28T10:00:02Z</Time>
              <Position><LatitudeDegrees>50.00003</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position>
              <HeartRateBpm><Value>121</Value></HeartRateBpm></Trackpoint>
          </Track>
          <Track>
            <Trackpoint><Time>2026-11-28T10:05:00Z</Time>
              <Position><LatitudeDegrees>50.0001</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position>
              <HeartRateBpm><Value>130</Value></HeartRateBpm></Trackpoint>
          </Track>
        </Lap>
      </Activity></Activities>
    </TrainingCenterDatabase>
    """

    @Test func tracksBecomeIntervalsAndPointsWithoutPositionKeepHeartRate() throws {
        let record = try TCX.importSession(Data(sample.utf8), kind: .match)

        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 2), ActiveInterval(period: 0, start: 300, end: 300)])
        #expect(record.locations.count == 3)
        #expect(record.heartRates.map(\.bpm) == [118, 119, 121, 130])
    }

    /// The analysis counts 25...250 bpm; anything else (a dropout, 1e20) is not imported.
    @Test func heartRatesOutsideTheAnalysisRangeAreDropped() throws {
        let odd = sample.replacingOccurrences(of: "<Value>118</Value>", with: "<Value>1e20</Value>")
            .replacingOccurrences(of: "<Value>119</Value>", with: "<Value>251</Value>")
            .replacingOccurrences(of: "<Value>121</Value>", with: "<Value>24</Value>")
        let record = try TCX.importSession(Data(odd.utf8), kind: .match)
        #expect(record.heartRates.map(\.bpm) == [130])
    }

    /// TCX times are xsd:dateTime like GPX; one without a zone is read as UTC.
    @Test func timesWithoutAZoneAreUTC() throws {
        let record = try TCX.importSession(Data(sample.replacingOccurrences(of: "Z</Time>", with: "</Time>").utf8), kind: .match)

        #expect(record.startDate == Date(timeIntervalSince1970: 1_795_860_000))
        #expect(record.locations.count == 3)
    }

    @Test func activityFilePicksTheFormat() throws {
        let tcx = try ActivityFile.importSession(Data(sample.utf8), kind: .training)
        let match = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_870_800), effort: 7, seed: 18)
        let gpx = try ActivityFile.importSession(Data(GPX.export(match).utf8), kind: .match)

        #expect(tcx.locations.count == 3)
        #expect(gpx.locations.count == match.locations.count)
    }

    /// One `<Track>` with a 20-minute stop splits in two (decision Z15). A point with heart rate only still shows the
    /// device recording: 0 → 90 → 180 s stays one interval although the positions are 180 s apart.
    @Test func aLongGapInsideOneTrackSplitsIt() throws {
        let tcx = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TrainingCenterDatabase xmlns="http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2">
          <Activities><Activity Sport="Other"><Lap StartTime="2026-11-28T10:00:00Z"><Track>
            <Trackpoint><Time>2026-11-28T10:00:00Z</Time>
              <Position><LatitudeDegrees>50.0</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position></Trackpoint>
            <Trackpoint><Time>2026-11-28T10:01:30Z</Time>
              <HeartRateBpm><Value>140</Value></HeartRateBpm></Trackpoint>
            <Trackpoint><Time>2026-11-28T10:03:00Z</Time>
              <Position><LatitudeDegrees>50.0003</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position></Trackpoint>
            <Trackpoint><Time>2026-11-28T10:23:00Z</Time>
              <Position><LatitudeDegrees>50.0006</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position></Trackpoint>
            <Trackpoint><Time>2026-11-28T10:23:03Z</Time>
              <Position><LatitudeDegrees>50.0007</LatitudeDegrees><LongitudeDegrees>15.0</LongitudeDegrees></Position></Trackpoint>
          </Track></Lap></Activity></Activities>
        </TrainingCenterDatabase>
        """

        let record = try TCX.importSession(Data(tcx.utf8), kind: .match)

        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 180),
                                     ActiveInterval(period: 0, start: 1380, end: 1383)])
        #expect(record.locations.count == 4)
        #expect(record.heartRates.map(\.bpm) == [140])
        let format = record.importedFrom
        let tcxFormat: ActivityFileFormat? = .tcx
        #expect(format == tcxFormat)
    }
}
