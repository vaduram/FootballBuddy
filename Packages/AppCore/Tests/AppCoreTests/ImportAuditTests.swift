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

    private func summary(start: Date, activeMinutes: Double, id: UUID = UUID()) -> SessionSummary {
        let record = SessionRecord(id: id, kind: .match, startDate: start)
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

    private func watchSession(start: Date, minutes: Double, kind: SessionKind = .match) -> SessionRecord {
        SessionRecord(kind: kind, startDate: start, intervals: [ActiveInterval(period: 0, start: 0, end: minutes * 60)],
                      capabilities: DeviceCapabilities(heartRate: true, gps: true, highRateMotion: false))
    }

    @Test func onlyFilesCountAsImported() throws {
        var fitnessTest = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_795_860_000))
        fitnessTest.fitnessTest = FitnessTestRecord(kind: .submax, start: 0, completedStages: 3)

        #expect(ActivityFile.isImported(try ActivityFile.importSession(Data(gpx.utf8), kind: .match)))
        #expect(ActivityFile.isImported(try ActivityFile.importSession(Data(tcx.utf8), kind: .training)))
        #expect(!ActivityFile.isImported(watchSession(start: Date(timeIntervalSince1970: 1_795_860_000), minutes: 90)))
        #expect(!ActivityFile.isImported(fitnessTest))
    }

    /// The match was imported from a second watch first; the Apple Watch's transfer came later and would count
    /// the match twice. It takes the import's place; a session from the watch itself is never replaced.
    @Test func aWatchSessionRepeatingAnImportReplacesIt() {
        let kickoff = Date(timeIntervalSince1970: 1_795_860_000)
        let imported = summary(start: kickoff, activeMinutes: 95)
        let warmUp = summary(start: kickoff.addingTimeInterval(-45 * 60), activeMinutes: 25)
        let watch = watchSession(start: kickoff.addingTimeInterval(-180), minutes: 113)
        let importedIDs: Set<UUID> = [imported.id, warmUp.id]

        let replaced = ActivityFile.importRepeated(by: watch, among: [warmUp, imported], isImported: { importedIDs.contains($0) })
        let fromWatch = ActivityFile.importRepeated(by: watch, among: [warmUp, imported], isImported: { _ in false })
        let resent = ActivityFile.importRepeated(by: watch, among: [summary(start: kickoff, activeMinutes: 95, id: watch.id)],
                                                 isImported: { _ in true })

        #expect(replaced?.id == imported.id)
        #expect(fromWatch == nil)
        #expect(resent == nil)
    }

    /// The watch recorded only the warm-up, inside a long match imported from another watch: the match stays.
    @Test func aShortWatchSessionNeverReplacesALongerImport() {
        let start = Date(timeIntervalSince1970: 1_795_860_000)
        let importedMatch = summary(start: start, activeMinutes: 120)
        let warmUp = watchSession(start: start.addingTimeInterval(5 * 60), minutes: 20, kind: .training)

        #expect(ActivityFile.existing(warmUp, among: [importedMatch]) != nil)
        #expect(ActivityFile.importRepeated(by: warmUp, among: [importedMatch], isImported: { _ in true }) == nil)
    }

    @Test func thePlayersEntriesOnTheImportMoveToTheWatchSession() {
        var imported = SessionDetails(name: "Afternoon Run", opponent: "FK Dubina", goalsFor: 2, goalsAgainst: 1, effort: 7,
                                      notes: "Windy", diary: MatchDiary(minutesPlayed: 80, goals: 1))
        imported.drankLitres = 0.75
        imported.pitchID = UUID()
        imported.pitchChoice = .player
        var watch = SessionDetails(name: "Match", effort: 8)
        watch.pitchID = UUID()
        watch.pitchChoice = .automatic

        let match = ActivityFile.carryingEntries(of: imported, onto: watch, kind: .match)
        let training = ActivityFile.carryingEntries(of: imported, onto: watch, kind: .training)

        let watchName = "Match", notes = "Windy", opponent = "FK Dubina"
        #expect(match.effort == 8)
        #expect(match.name == watchName)
        #expect(match.notes == notes)
        #expect(match.drankLitres == 0.75)
        #expect(match.pitchID == imported.pitchID)
        #expect(match.pitchChoice == .player)
        #expect(match.opponent == opponent)
        #expect(match.goalsFor == 2 && match.goalsAgainst == 1)
        #expect(match.diary?.goals == 1)
        #expect(training.opponent == nil)
        #expect(training.diary == nil)
        #expect(training.notes == notes)
    }

    @Test func emptyOrForeignFilesAreRejected() {
        #expect(throws: (any Error).self) { try ActivityFile.importSession(Data(), kind: .training) }
        #expect(throws: (any Error).self) { try ActivityFile.importSession(Data("hello".utf8), kind: .training) }
        #expect(throws: (any Error).self) { try ActivityFile.importSession(Data([0x0E, 0x10, 0, 0, 0xFF, 0xFF, 0xFF, 0x7F] + Array(".FIT".utf8) + [0, 0]), kind: .training) }
    }

    /// Decision Z19: a 20-minute warm-up from the watch inside a 120-minute match file no longer blocks the file, which
    /// is measured against half of itself. A file mostly covered by a session in the app is still that session.
    @Test func aShortWatchSessionInsideALongFileNoLongerBlocksIt() {
        let kickoff = Date(timeIntervalSince1970: 1_795_860_000)
        let warmUp = summary(start: kickoff.addingTimeInterval(5 * 60), activeMinutes: 20)
        let inApp = summary(start: kickoff, activeMinutes: 95)

        let longMatch = ActivityFile.existing(file(start: kickoff, minutes: 120), among: [warmUp])?.id
        let shortFile = ActivityFile.existing(file(start: kickoff, minutes: 30), among: [warmUp])?.id
        let forgottenStop = ActivityFile.existing(file(start: kickoff.addingTimeInterval(-30 * 60), minutes: 200),
                                                  among: [inApp])?.id

        #expect(longMatch == nil)
        #expect(shortFile == warmUp.id)
        // Accepted with the decision: a file more than twice as long as the session in the app imports too.
        #expect(forgottenStop == nil)
    }
}
