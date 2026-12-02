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
}
