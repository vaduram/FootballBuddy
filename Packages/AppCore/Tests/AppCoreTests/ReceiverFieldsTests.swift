@testable import AppCore
import Foundation
import Testing

struct ReceiverFieldsTests {
    /// Written by the writer of origin/main (29a5197), before the receiver fields existed: `FBS1`, the session below.
    static let formatOneSession = "46425331c0027b226361706162696c6974696573223a7b22677073223a747275652c22686561727452617465223a747275652c2268696768526174654d6f74696f6e223a66616c73657d2c2264657461696c73223a7b226e616d65223a2246697874757265222c226e6f746573223a22227d2c2268656172745261746573223a5b5d2c226964223a2231313131313131312d323232322d333333332d343434342d353535353535353535353535222c22696e74657276616c73223a5b7b22656e64223a332e352c22706572696f64223a302c227374617274223a307d5d2c226b696e64223a22747261696e696e67222c226c6f636174696f6e73223a5b5d2c226d61726b73223a5b5d2c22706c616e6e6564506572696f6473223a312c22736368656d6156657273696f6e223a312c22737461727444617465223a313739353837303830307d0400f0fbd5dd039090c489012ec801f601900733ca018c039a0500aa028305a6037c0264e012ac02e601"
    /// The same fixes as a journal `locations` chunk, as that writer made it.
    static let formatOneJournalChunk = "03220400f0fbd5dd039090c489012ec801f601900733ca018c039a0500aa028305a6037c"

    static let fixturePlaces = [
        LocationSample(time: 0, coordinate: GeoCoordinate(latitude: 50.0875, longitude: 14.4213), horizontalAccuracy: 4.5),
        LocationSample(time: 1, coordinate: GeoCoordinate(latitude: 50.0875123, longitude: 14.4213456), horizontalAccuracy: 5),
        LocationSample(time: 2.01, coordinate: GeoCoordinate(latitude: 50.0875321, longitude: 14.4213789)),
        LocationSample(time: 3.5, coordinate: GeoCoordinate(latitude: 50.0874999, longitude: 14.4214), horizontalAccuracy: 12.3),
    ]

    static func data(hex: String) -> Data {
        var bytes: [UInt8] = []
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            bytes.append(UInt8(hex[index..<next], radix: 16)!)
            index = next
        }
        return Data(bytes)
    }

    static func session(locations: [LocationSample], watchModel: String? = nil) -> SessionRecord {
        var record = SessionRecord(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555555")!, kind: .training,
            startDate: Date(timeIntervalSince1970: 1_795_870_800),
            intervals: [ActiveInterval(period: 0, start: 0, end: 3.5)], locations: locations,
            heartRates: [HeartRateSample(time: 0.5, bpm: 120), HeartRateSample(time: 2, bpm: 131.5)],
            capabilities: DeviceCapabilities(heartRate: true, gps: true, highRateMotion: false)
        )
        record.details = SessionDetails(name: "Fixture")
        record.watchModel = watchModel
        return record
    }

    func fix(_ time: Double, speed: Double? = nil, speedAccuracy: Double? = nil, course: Double? = nil,
             courseAccuracy: Double? = nil) -> LocationSample {
        LocationSample(time: time, coordinate: GeoCoordinate(latitude: 50.0875 + time * 1e-5, longitude: 14.4213),
                       horizontalAccuracy: 4.5, speed: speed, speedAccuracy: speedAccuracy, course: course,
                       courseAccuracy: courseAccuracy)
    }

    // MARK: Raw values

    @Test func aNegativeRawValueIsInvalidAndZeroIsAReading() {
        let sample = LocationSample(
            time: 1, coordinate: GeoCoordinate(latitude: 50, longitude: 14), horizontalAccuracy: 5,
            receiverSpeed: 0, receiverSpeedAccuracy: -1, receiverCourse: 359.9, receiverCourseAccuracy: -1
        )

        #expect(sample.speed == 0 && sample.speedAccuracy == nil)
        #expect(sample.course == 359.9 && sample.courseAccuracy == nil)
        #expect(LocationSample.receiverValue(-0.01) == nil)
        #expect(LocationSample.receiverValue(.nan) == nil)
        #expect(LocationSample.receiverValue(.infinity) == nil)
        #expect(LocationSample.receiverValue(0) == 0)
        #expect(LocationSample.receiverValue(7.25) == 7.25)
    }

    // MARK: Round trips of the new layout

    @Test func allFourFieldsSurviveTheCompactFormat() throws {
        let record = Self.session(locations: [fix(0, speed: 3.46, speedAccuracy: 0.35, course: 123.4, courseAccuracy: 12.5)])
        let data = try CompactSessionCodec.encode(record)
        let decoded = try CompactSessionCodec.decode(data)

        #expect(data.prefix(4) == CompactSessionCodec.magicV2)
        #expect(decoded.locations == record.locations)
    }

    @Test func eachFieldAloneSurvivesAndTheOthersStayNil() throws {
        let all = (speed: 4.2, speedAccuracy: 0.5, course: 270.5, courseAccuracy: 8.0)
        let fixes = [
            fix(0, speed: all.speed), fix(1, speedAccuracy: all.speedAccuracy),
            fix(2, course: all.course), fix(3, courseAccuracy: all.courseAccuracy), fix(4),
        ]
        let decoded = try CompactSessionCodec.decode(CompactSessionCodec.encode(Self.session(locations: fixes)))

        #expect(decoded.locations == fixes)
    }

    @Test func edgeValuesSurvive() throws {
        let fixes = [
            fix(0, speed: 0, speedAccuracy: 0, course: 0, courseAccuracy: 0),
            fix(1, speed: 0.01, speedAccuracy: 0.01, course: 359.9, courseAccuracy: 0.1),
            fix(2, speed: 342.78, speedAccuracy: 99.99, course: 359.9, courseAccuracy: 180),
        ]
        let decoded = try CompactSessionCodec.decode(CompactSessionCodec.encode(Self.session(locations: fixes)))

        #expect(decoded.locations == fixes)
    }

    @Test func valuesAreKeptToTheStatedResolution() throws {
        let fixes = [fix(0, speed: 3.4567, speedAccuracy: 0.3549, course: 12.3449, courseAccuracy: 7.5551)]
        let decoded = try CompactSessionCodec.decode(CompactSessionCodec.encode(Self.session(locations: fixes))).locations[0]

        #expect(abs(decoded.speed! - 3.4567) <= 0.005 && abs(decoded.speedAccuracy! - 0.3549) <= 0.005)
        #expect(abs(decoded.course! - 12.3449) <= 0.05 && abs(decoded.courseAccuracy! - 7.5551) <= 0.05)
    }

    @Test func aNegativeValueSetDirectlyIsLeftOutAndAnInfiniteOneIsRejected() throws {
        let negative = fix(0, speed: -1, speedAccuracy: 0.4, course: -1, courseAccuracy: 9)
        let decoded = try CompactSessionCodec.decode(CompactSessionCodec.encode(Self.session(locations: [negative])))

        #expect(decoded.locations[0].speed == nil && decoded.locations[0].course == nil)
        #expect(decoded.locations[0].speedAccuracy == 0.4 && decoded.locations[0].courseAccuracy == 9)
        #expect(throws: BinaryFormatError.malformed) {
            try CompactSessionCodec.encode(Self.session(locations: [fix(0, speed: .infinity)]))
        }
    }

    @Test func unknownFlagBitsAreRejected() throws {
        var w = ByteWriter()
        [1, 0, 0, 0, 0].forEach { w.varint($0) }
        w.byte(0x30)
        var r = ByteReader(w.data)

        #expect(throws: BinaryFormatError.malformed) { try SampleColumns.readLocations(&r, receiverFields: true) }
    }

    // MARK: Old files

    @Test func aFileFromTheCurrentWriterStillDecodes() throws {
        let decoded = try SessionCodec.decode(Self.data(hex: Self.formatOneSession))

        #expect(decoded.locations == Self.fixturePlaces)
        #expect(decoded.locations.allSatisfy { !$0.hasReceiverFields })
        #expect(decoded.watchModel == nil)
        #expect(decoded.heartRates == [HeartRateSample(time: 0.5, bpm: 120), HeartRateSample(time: 2, bpm: 131.5)])
        #expect(decoded.details.name == "Fixture" && decoded.capabilities?.gps == true)
    }

    @Test func aSessionWithoutReceiverFieldsIsStillWrittenInTheOldFormat() throws {
        let data = try CompactSessionCodec.encode(Self.session(locations: Self.fixturePlaces))

        #expect(data == Self.data(hex: Self.formatOneSession))
    }

    @Test func aJournalChunkFromTheCurrentWriterStillDecodes() throws {
        let events = SessionJournal.decode(Self.data(hex: Self.formatOneJournalChunk))

        #expect(events == [.locations(Self.fixturePlaces)])
        #expect(try SessionJournal.encode(.locations(Self.fixturePlaces)) == Self.data(hex: Self.formatOneJournalChunk))
    }

    @Test func aJournalChunkWithReceiverFieldsRoundTrips() throws {
        let fixes = [fix(0, speed: 2.5, speedAccuracy: 0.3, course: 90, courseAccuracy: 10), fix(1)]
        let chunk = try SessionJournal.encode(.locations(fixes))

        #expect(SessionJournal.decode(chunk) == [.locations(fixes)])
        #expect(SessionJournal.validLength(chunk) == chunk.count)
    }

    @Test func aJournalReplaysTheReceiverFieldsAndTheModel() throws {
        var recorder = SessionRecorder(kind: .training, startDate: Date(timeIntervalSince1970: 1_795_870_800),
                                       watchModel: "Watch7,5")
        recorder.start(at: 0)
        let header = try SessionJournal.encode(.header(recorder.record))
        let fixes = [fix(0, speed: 1, speedAccuracy: 0.2, course: 10, courseAccuracy: 5), fix(1)]
        let log = header + (try SessionJournal.encode(.transition(.start, 0))) + (try SessionJournal.encode(.locations(fixes)))
        let replayed = try #require(SessionJournal.replay(SessionJournal.decode(log)))

        #expect(replayed.record.watchModel == "Watch7,5")
        #expect(replayed.record.locations == fixes)
    }

    // MARK: Watch model

    @Test func theWatchModelSurvivesTheCompactFormatAndJSON() throws {
        let record = Self.session(locations: Self.fixturePlaces, watchModel: "Watch7,5")

        #expect(try CompactSessionCodec.decode(CompactSessionCodec.encode(record)).watchModel == "Watch7,5")
        #expect(try SessionCodec.decode(SessionCodec.encode(record)).watchModel == "Watch7,5")
        #expect(try SessionCodec.decode(SessionCodec.encode(Self.session(locations: []))).watchModel == nil)
    }

    @Test func jsonWithoutTheNewKeysDecodesAndNilKeysAreNotWritten() throws {
        let plain = try SessionCodec.encode(Self.session(locations: Self.fixturePlaces))
        let text = String(decoding: plain, as: UTF8.self)

        #expect(!text.contains("speed") && !text.contains("course") && !text.contains("watchModel"))
        #expect(try SessionCodec.decode(plain).locations == Self.fixturePlaces)
    }

    @Test func aBackupKeepsTheNewFields() throws {
        let record = Self.session(locations: [fix(0, speed: 3, speedAccuracy: 0.4, course: 45, courseAccuracy: 6)], watchModel: "Watch7,5")
        let contents = BackupContents(createdAt: Date(timeIntervalSince1970: 1_795_870_800), appVersion: "0.1.0", sessions: [record])
        let back = try BackupArchive.decode(BackupArchive.encode(contents)).contents.sessions

        #expect(back.count == 1 && back[0].locations == record.locations && back[0].watchModel == "Watch7,5")
    }

    // MARK: Nothing leaves the device

    @Test func theSharedRecordIsTheOneWithoutTheNewData() throws {
        let withData = Self.session(
            locations: [fix(0, speed: 3, speedAccuracy: 0.4, course: 45, courseAccuracy: 6), fix(1)], watchModel: "Watch7,5"
        )
        let without = Self.session(locations: [fix(0), fix(1)])

        #expect(try SessionCodec.encode(withData.withoutReceiverData) == SessionCodec.encode(without))
        #expect(!String(decoding: try SessionCodec.encode(withData.withoutReceiverData), as: UTF8.self).contains("watchModel"))
    }

    // MARK: No metric changes

    @Test func theAnalysisIgnoresTheNewFields() throws {
        let plain = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_870_800), effort: 7, seed: 18)
        var rich = plain
        rich.watchModel = "Watch7,5"
        for index in rich.locations.indices {
            rich.locations[index].speed = Double(index % 8)
            rich.locations[index].speedAccuracy = 0.3
            rich.locations[index].course = Double(index % 360)
            rich.locations[index].courseAccuracy = 10
        }
        var settings = AppSettings()
        settings.pitches = [DemoData.pitch]
        let context = AnalysisContext(currentYear: 2026)
        func summary(_ record: SessionRecord) -> SessionSummary {
            SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: settings, context: context))
        }

        #expect(summary(rich) == summary(plain))
    }

    // MARK: Size

    @Test func sizeOfAnHourAndAHalfAtOneHertz() throws {
        var random = SplitMix(seed: 7)
        var places: [LocationSample] = []
        var speed = 2.0, course = 90.0
        for second in 0..<5400 {
            speed = min(8, max(0, speed + (random.next() - 0.5) * 1.2))
            course = (course + (random.next() - 0.5) * 40 + 360).truncatingRemainder(dividingBy: 360)
            places.append(LocationSample(
                time: Double(second),
                coordinate: GeoCoordinate(latitude: 50.0875 + Double(second) * 2e-6 * (random.next() - 0.3),
                                          longitude: 14.4213 + Double(second) * 2e-6 * (random.next() - 0.3)),
                horizontalAccuracy: 3 + random.next() * 4,
                speed: speed, speedAccuracy: 0.2 + random.next() * 0.6, course: course, courseAccuracy: 5 + random.next() * 30
            ))
        }
        var before = ByteWriter(), after = ByteWriter()
        try SampleColumns.write(places, to: &before)
        try SampleColumns.write(places, to: &after, receiverFields: true)
        let perFixBefore = Double(before.data.count) / 5400, perFixAfter = Double(after.data.count) / 5400
        print("BYTES_PER_FIX before=\(perFixBefore) after=\(perFixAfter)")

        #expect(perFixAfter - perFixBefore < 9)
    }
}
