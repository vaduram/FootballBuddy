import AppCore
import Foundation
import Testing
@testable import ValidationReportKit

struct FilesTests {
    static func tempFile(_ name: String, _ data: Data) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("validation-report-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(name)
        try data.write(to: url)
        return url
    }

    func twoSessions() -> [SessionRecord] {
        var first = Hand.record(locations: [Hand.fix(0, speed: 1.5), Hand.fix(1, east: 1.5, speed: 1.5)])
        first.id = UUID(uuidString: "11111111-0000-0000-0000-000000000000")!
        first.startDate = Hand.start.addingTimeInterval(-86_400)
        var second = Hand.record(locations: [Hand.fix(0, speed: 2), Hand.fix(1, east: 2, speed: 2)])
        second.id = UUID(uuidString: "22222222-0000-0000-0000-000000000000")!
        return [second, first]
    }

    @Test func aBackupIsReadWithTheReceiverFieldsAndSortedOldestFirst() throws {
        let contents = BackupContents(createdAt: Hand.start, appVersion: "0.1.0", sessions: twoSessions())
        let url = try Self.tempFile("test.footballbuddy", try BackupArchive.encode(contents))
        let loaded = try SessionSource.load(url)

        #expect(loaded.sessions.map { $0.id.uuidString.prefix(2) } == ["11", "22"])
        #expect(loaded.sessions[1].locations.map(\.speed) == [2, 2] && loaded.sessions[1].watchModel == "Watch7,5")
        #expect(loaded.skipped == 0)
    }

    @Test func aSessionFileIsReadToo() throws {
        let record = twoSessions()[0]
        let json = try SessionSource.load(Self.tempFile("a.json", try SessionCodec.encode(record)))
        let compact = try SessionSource.load(Self.tempFile("a.bin", try SessionCodec.encodeForTransfer(record)))

        #expect(json.sessions == [record])
        #expect(compact.sessions.count == 1 && compact.sessions[0].locations.map(\.speed) == record.locations.map(\.speed))
    }

    @Test func aFileThatIsNotASessionIsRefused() throws {
        let url = try Self.tempFile("x.txt", Data("not a session".utf8))

        #expect(throws: InputError.self) { try SessionSource.load(url) }
        #expect(throws: InputError.self) { try SessionSource.load(url.appendingPathExtension("missing")) }
    }

    @Test func aSessionIsChosenByIndexByIdOrAsTheNewest() throws {
        let sessions = twoSessions().sorted { $0.startDate < $1.startDate }

        #expect(try SessionSource.choose(sessions, selector: nil).index == 2)
        #expect(try SessionSource.choose(sessions, selector: "1").record.id == sessions[0].id)
        #expect(try SessionSource.choose(sessions, selector: "22222").index == 2)
        #expect(throws: InputError.self) { try SessionSource.choose(sessions, selector: "3") }
        #expect(throws: InputError.self) { try SessionSource.choose(sessions, selector: "ffff") }
        #expect(throws: InputError.self) { try SessionSource.choose([], selector: nil) }
    }

    @Test func theLocationCsvHasEveryColumnAndEmptyFieldsForMissingValues() {
        let record = Hand.record(locations: [
            Hand.fix(0, accuracy: 4.5),
            LocationSample(time: 1, coordinate: Hand.place(east: 3, north: 0), horizontalAccuracy: 5, speed: 2.5, speedAccuracy: 0.4,
                           course: 90, courseAccuracy: 8),
            Hand.fix(30, east: 3, accuracy: nil),
        ])
        let lines = CsvExport.locations(record).split(separator: "\n").map(String.init)

        #expect(lines.count == 4 && lines[0] == CsvExport.locationHeader)
        let first = lines[1].split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        #expect(first.count == 10 && first[0] == "0.000" && first[4] == "4.5" && first[5] == "" && first[6] == "")
        let second = lines[2].split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        #expect(second[0] == "1.000" && second[1].hasSuffix("T13:00:01.000Z"))
        #expect(abs(Double(second[5])! - 3) < 0.01 && second[6] == "2.500" && second[7] == "0.400" && second[8] == "90.0" && second[9] == "8.0")
        let third = lines[3].split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        #expect(third[4] == "" && third[5] == "")
    }

    @Test func theHeartRateCsvHasOneRowPerSample() {
        let record = Hand.record(locations: [Hand.fix(0)], heartRates: [HeartRateSample(time: 2, bpm: 131.5), HeartRateSample(time: 0.5, bpm: 120)])
        let lines = CsvExport.heartRates(record).split(separator: "\n").map(String.init)

        #expect(lines.count == 3 && lines[0] == CsvExport.heartRateHeader && lines[1].hasPrefix("0.500,") && lines[2].hasSuffix(",131.5"))
    }

    @Test func theBlocksFileAcceptsSecondsMinutesAndClockTimes() throws {
        let utc = TimeZone(identifier: "UTC")!
        let start = Date(timeIntervalSince1970: 1_795_870_800)   // 13:00:00 UTC
        let text = """
        kind,label,start,end,known_m,hand_s
        # a comment
        stand,Stani,0,180
        lap,Kolo 1,3:05,5:00,310
        fly,Letmy 1,@13:10:10,@13:10:20,40,5.2
        free,Hra,1:00:00,1:20:00
        """
        let blocks = try BlockFile.parse(text, sessionStart: start, timeZone: utc)

        #expect(blocks.count == 4)
        #expect(blocks[0] == Block(kind: .stand, label: "Stani", start: 0, end: 180))
        #expect(blocks[1].start == 185 && blocks[1].end == 300 && blocks[1].knownMeters == 310 && blocks[1].handSeconds == nil)
        #expect(blocks[2].start == 610 && blocks[2].end == 620 && blocks[2].handSeconds == 5.2)
        #expect(blocks[3].start == 3600 && blocks[3].end == 4800)
    }

    @Test func aBadBlocksLineNamesItsNumber() {
        let utc = TimeZone(identifier: "UTC")!
        for text in ["jump,x,0,10", "stand,x,10,5", "stand,x,0", "fly,x,0,10,-1", "stand,x,abc,10"] {
            #expect(throws: BlockError.self) { try BlockFile.parse(text, sessionStart: Hand.start, timeZone: utc) }
        }
    }

    @Test func theReportListsTheNumbersAndStatesNoVerdict() throws {
        let record = Hand.record(locations: (0...100).map { Hand.fix(Double($0), east: 2 * Double($0), speed: 2.1) },
                                 heartRates: (0...20).map { HeartRateSample(time: Double($0 * 5), bpm: 150) })
        let blocks = [Block(kind: .stand, label: "Stani", start: 0, end: 20), Block(kind: .fly, label: "Letmy", start: 40, end: 60, knownMeters: 40, handSeconds: 20)]
        let report = ReportBuilder.make(index: 1, record: record, blocks: blocks, options: ReportOptions(maxHeartRate: 200, timeZone: TimeZone(identifier: "UTC")!))

        #expect(report.contains("== Stani (stand)") && report.contains("== Letmy (fly)"))
        #expect(report.contains("Hand made") && report.contains("Watch7,5"))
        #expect(report.contains("0,80 × nejvyšší rychlost"))
        #expect(report.contains("typický odstup vzorků 5.0 s"))
        #expect(report.contains("ručně měřeno: 40 m za 20.00 s = průměr 7.20 km/h"))
        #expect(report.contains("Žádné číslo výše není vyhodnocení"))
    }
}
