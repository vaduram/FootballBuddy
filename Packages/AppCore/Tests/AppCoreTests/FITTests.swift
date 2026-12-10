@testable import AppCore
import Foundation
import Testing

/// Builds FIT files byte by byte from the protocol description, so the tests need no sample files.
private struct FITWriter {
    var records: [UInt8] = []

    struct FieldSpec {
        var number: UInt8
        var size: UInt8
        var baseType: UInt8
    }

    static let timestamp = FieldSpec(number: 253, size: 4, baseType: 0x86)
    static let lat = FieldSpec(number: 0, size: 4, baseType: 0x85)
    static let lon = FieldSpec(number: 1, size: 4, baseType: 0x85)
    static let heartRate = FieldSpec(number: 3, size: 1, baseType: 0x02)
    static let event = FieldSpec(number: 0, size: 1, baseType: 0x00)
    static let eventType = FieldSpec(number: 1, size: 1, baseType: 0x00)

    mutating func define(local: UInt8, global: UInt16, fields: [FieldSpec], bigEndian: Bool = false, developerSizes: [UInt8] = []) {
        records.append(0x40 | (developerSizes.isEmpty ? 0 : 0x20) | local)
        records += [0, bigEndian ? 1 : 0]
        records += bigEndian ? [UInt8(global >> 8), UInt8(global & 0xFF)] : [UInt8(global & 0xFF), UInt8(global >> 8)]
        records.append(UInt8(fields.count))
        for f in fields { records += [f.number, f.size, f.baseType] }
        if !developerSizes.isEmpty {
            records.append(UInt8(developerSizes.count))
            for (k, size) in developerSizes.enumerated() { records += [UInt8(k), size, 0] }
        }
    }

    mutating func data(local: UInt8, values: [(UInt64, Int)], bigEndian: Bool = false, extra: [UInt8] = []) {
        records.append(local)
        append(values, bigEndian: bigEndian)
        records += extra
    }

    mutating func compressed(local: UInt8, offset: UInt8, values: [(UInt64, Int)]) {
        records.append(0x80 | (local << 5) | (offset & 0x1F))
        append(values, bigEndian: false)
    }

    private mutating func append(_ values: [(UInt64, Int)], bigEndian: Bool) {
        for (value, size) in values {
            let bytes = (0..<size).map { UInt8(truncatingIfNeeded: value >> (8 * UInt64($0))) }
            records += bigEndian ? bytes.reversed() : bytes
        }
    }

    /// With the header and file CRCs the protocol asks for; `crc: false` leaves both 0 (not written).
    func file(crc: Bool = true) -> Data {
        let size = UInt32(records.count)
        var header: [UInt8] = [14, 0x20, 0x08, 0x08]
        header += (0..<4).map { UInt8(truncatingIfNeeded: size >> (8 * UInt32($0))) }
        header += Array(".FIT".utf8)
        let headerCRC = crc ? FIT.crc16(header[...]) : 0
        header += [UInt8(headerCRC & 0xFF), UInt8(headerCRC >> 8)]
        let body = header + records
        let fileCRC = crc ? FIT.crc16(body[...]) : 0
        return Data(body + [UInt8(fileCRC & 0xFF), UInt8(fileCRC >> 8)])
    }

    var file: Data { file() }

    static func semicircles(_ degrees: Double) -> UInt64 {
        UInt64(UInt32(bitPattern: Int32((degrees * 2_147_483_648 / 180).rounded())))
    }
}

struct FITTests {
    /// 2026-11-28T10:00:00Z in FIT time.
    let t0: UInt64 = 1_795_860_000 - 631_065_600

    private func recordWriter() -> FITWriter {
        var w = FITWriter()
        w.define(local: 0, global: 20, fields: [FITWriter.timestamp, FITWriter.lat, FITWriter.lon, FITWriter.heartRate])
        return w
    }

    private func point(_ w: inout FITWriter, second: UInt64, lat: Double, hr: UInt64) {
        w.data(local: 0, values: [(t0 + second, 4), (FITWriter.semicircles(lat), 4), (FITWriter.semicircles(15), 4), (hr, 1)])
    }

    @Test func readsTimePositionAndHeartRate() throws {
        var w = recordWriter()
        point(&w, second: 0, lat: 50, hr: 120)
        point(&w, second: 1, lat: 50.00003, hr: 122)
        point(&w, second: 2, lat: 50.00006, hr: 125)

        let record = try FIT.importSession(w.file, kind: .training)

        #expect(record.startDate == Date(timeIntervalSince1970: 1_795_860_000))
        #expect(record.locations.count == 3)
        let lastTime = record.locations.last?.time
        #expect(lastTime == 2)
        let lat = try #require(record.locations.last?.coordinate.latitude)
        #expect(abs(lat - 50.00006) < 1e-6)
        let lon = try #require(record.locations.first?.coordinate.longitude)
        #expect(abs(lon - 15) < 1e-6)
        #expect(record.heartRates.map(\.bpm) == [120, 122, 125])
        #expect(record.intervals.count == 1)
        #expect(record.details.name == SessionKind.training.title)
    }

    @Test func invalidValuesAreSkipped() throws {
        var w = recordWriter()
        point(&w, second: 0, lat: 50, hr: 120)
        w.data(local: 0, values: [(t0 + 1, 4), (0x7FFF_FFFF, 4), (0x7FFF_FFFF, 4), (0xFF, 1)])
        point(&w, second: 2, lat: 50.00006, hr: 125)

        let record = try FIT.importSession(w.file, kind: .training)

        #expect(record.locations.count == 2)
        #expect(record.heartRates.count == 2)
    }

    /// Semicircles reach ±180°, so a broken latitude fits the field; like GPX and TCX, the point loses its
    /// position but keeps its heart rate.
    @Test func positionOutOfRangeIsSkipped() throws {
        var w = recordWriter()
        point(&w, second: 0, lat: 50, hr: 120)
        point(&w, second: 1, lat: 100, hr: 121)
        point(&w, second: 2, lat: 50.00006, hr: 122)

        let record = try FIT.importSession(w.file, kind: .training)

        #expect(record.locations.map(\.time) == [0, 2])
        #expect(record.heartRates.count == 3)
    }

    @Test func compressedTimestampHeaders() throws {
        var w = recordWriter()
        point(&w, second: 20, lat: 50, hr: 120)
        w.define(local: 1, global: 20, fields: [FITWriter.lat, FITWriter.lon, FITWriter.heartRate])
        let base = UInt8((t0 + 20) & 0x1F)
        // The second offset wraps past 31, so the reader has to carry into the next 32 s block.
        w.compressed(local: 1, offset: (base + 3) & 0x1F, values: [(FITWriter.semicircles(50.0001), 4), (FITWriter.semicircles(15), 4), (130, 1)])
        w.compressed(local: 1, offset: (base + 30) & 0x1F, values: [(FITWriter.semicircles(50.0002), 4), (FITWriter.semicircles(15), 4), (131, 1)])

        let record = try FIT.importSession(w.file, kind: .training)

        #expect(base + 30 > 31)
        #expect(record.locations.map(\.time) == [0, 3, 30])
    }

    @Test func bigEndianMessagesAndDeveloperFields() throws {
        var w = FITWriter()
        w.define(local: 0, global: 20, fields: [FITWriter.timestamp, FITWriter.lat, FITWriter.lon, FITWriter.heartRate],
                 bigEndian: true, developerSizes: [2, 1])
        for s in 0..<3 as Range<UInt64> {
            w.data(local: 0, values: [(t0 + s, 4), (FITWriter.semicircles(50 + Double(s) * 0.0001), 4), (FITWriter.semicircles(15), 4), (140 + s, 1)],
                   bigEndian: true, extra: [9, 9, 9])
        }

        let record = try FIT.importSession(w.file, kind: .match)

        #expect(record.locations.count == 3)
        #expect(record.heartRates.map(\.bpm) == [140, 141, 142])
        let lat = try #require(record.locations.last?.coordinate.latitude)
        #expect(abs(lat - 50.0002) < 1e-6)
    }

    @Test func timerStopAndStartSplitIntervals() throws {
        var w = recordWriter()
        w.define(local: 2, global: 21, fields: [FITWriter.timestamp, FITWriter.event, FITWriter.eventType])
        w.data(local: 2, values: [(t0, 4), (0, 1), (0, 1)])
        for s in 0..<10 as Range<UInt64> { point(&w, second: s, lat: 50 + Double(s) * 0.00003, hr: 120) }
        w.data(local: 2, values: [(t0 + 9, 4), (0, 1), (4, 1)])
        w.data(local: 2, values: [(t0 + 60, 4), (0, 1), (0, 1)])
        for s in 60..<70 as Range<UInt64> { point(&w, second: s, lat: 50 + Double(s) * 0.00003, hr: 120) }
        w.data(local: 2, values: [(t0 + 69, 4), (0, 1), (1, 1)])

        let record = try FIT.importSession(w.file, kind: .match)

        #expect(record.intervals.map(\.start) == [0, 60])
        #expect(record.intervals.map(\.end) == [9, 69])
    }

    @Test func compressedTimestampPastTheEndOfFITTimeIsRejected() {
        var w = FITWriter()
        w.define(local: 0, global: 20, fields: [FITWriter.timestamp, FITWriter.lat, FITWriter.lon])
        w.define(local: 1, global: 20, fields: [FITWriter.lat, FITWriter.lon])
        w.data(local: 0, values: [(0xFFFF_FFFE, 4), (FITWriter.semicircles(50), 4), (FITWriter.semicircles(15), 4)])
        w.compressed(local: 1, offset: 0, values: [(FITWriter.semicircles(50), 4), (FITWriter.semicircles(15), 4)])

        #expect(throws: GPX.ImportError.unreadable) { try FIT.importSession(w.file, kind: .training) }
    }

    @Test func activityFileRecognisesFIT() throws {
        var w = recordWriter()
        point(&w, second: 0, lat: 50, hr: 120)
        point(&w, second: 1, lat: 50.00003, hr: 121)

        let record = try ActivityFile.importSession(w.file, kind: .training)

        #expect(record.locations.count == 2)
        let format = record.importedFrom
        let fit: ActivityFileFormat? = .fit
        #expect(format == fit)
    }

    @Test func fileWithoutPositionsOrHeaderIsRejected() {
        var w = recordWriter()
        w.data(local: 0, values: [(t0, 4), (0x7FFF_FFFF, 4), (0x7FFF_FFFF, 4), (120, 1)])
        #expect(throws: GPX.ImportError.noTrackPoints) { try FIT.importSession(w.file, kind: .training) }

        var bad = w.file
        bad[8] = UInt8(ascii: "X")
        #expect(throws: GPX.ImportError.unreadable) { try FIT.importSession(bad, kind: .training) }

        let truncated = w.file.prefix(20)
        #expect(throws: GPX.ImportError.unreadable) { try FIT.importSession(truncated, kind: .training) }
    }

    @Test func crcMatchesTheKnownCheckValue() {
        #expect(FIT.crc16(Array("123456789".utf8)[...]) == 0xBB3D)
    }

    @Test func aFileWithAWrongCRCIsRejectedAndOneWithoutCRCIsRead() throws {
        var w = recordWriter()
        point(&w, second: 0, lat: 50, hr: 120)
        point(&w, second: 1, lat: 50.00003, hr: 122)

        #expect(try FIT.importSession(w.file(crc: false), kind: .training).locations.count == 2)

        var data = w.file
        data[data.count - 5] ^= 0x01
        #expect(throws: GPX.ImportError.unreadable) { try FIT.importSession(data, kind: .training) }

        var header = w.file
        header[4] ^= 0x01
        #expect(throws: GPX.ImportError.unreadable) { try FIT.importSession(header, kind: .training) }
    }

    /// A point on the device's own clock (a time below 0x10000000) once moved the start to 1989 and made one
    /// interval of 37 years.
    @Test func pointsOnTheDevicesOwnClockAreIgnored() throws {
        var w = recordWriter()
        w.data(local: 0, values: [(5, 4), (FITWriter.semicircles(50), 4), (FITWriter.semicircles(15), 4), (100, 1)])
        point(&w, second: 0, lat: 50, hr: 120)
        point(&w, second: 1, lat: 50.00003, hr: 122)

        let record = try FIT.importSession(w.file, kind: .training)

        #expect(record.startDate == Date(timeIntervalSince1970: 1_795_860_000))
        #expect(record.locations.count == 2)
        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 1)])
    }

    @Test func compressedTimestampBeforeTheFirstFullOneIsIgnored() throws {
        var w = FITWriter()
        w.define(local: 0, global: 20, fields: [FITWriter.timestamp, FITWriter.lat, FITWriter.lon])
        w.define(local: 1, global: 20, fields: [FITWriter.lat, FITWriter.lon])
        w.compressed(local: 1, offset: 3, values: [(FITWriter.semicircles(50), 4), (FITWriter.semicircles(15), 4)])
        w.data(local: 0, values: [(t0, 4), (FITWriter.semicircles(50), 4), (FITWriter.semicircles(15), 4)])
        w.data(local: 0, values: [(t0 + 1, 4), (FITWriter.semicircles(50.00003), 4), (FITWriter.semicircles(15), 4)])

        let record = try FIT.importSession(w.file, kind: .training)

        #expect(record.locations.count == 2)
        #expect(record.startDate == Date(timeIntervalSince1970: 1_795_860_000))
    }

    @Test func pointsWithoutTimerEventsSplitAtLongGaps() throws {
        var w = recordWriter()
        for second: UInt64 in [0, 1, 2, 600, 601] { point(&w, second: second, lat: 50, hr: 120) }

        let record = try FIT.importSession(w.file, kind: .training)

        #expect(record.intervals == [ActiveInterval(period: 0, start: 0, end: 2), ActiveInterval(period: 0, start: 600, end: 601)])
    }

    @Test func aSessionLongerThanADayIsRefused() throws {
        var w = recordWriter()
        point(&w, second: 0, lat: 50, hr: 120)
        point(&w, second: 25 * 3600, lat: 50.00003, hr: 122)
        #expect(throws: GPX.ImportError.implausibleLength) { try FIT.importSession(w.file, kind: .training) }

        var ok = recordWriter()
        point(&ok, second: 0, lat: 50, hr: 120)
        point(&ok, second: 23 * 3600, lat: 50.00003, hr: 122)
        #expect(try FIT.importSession(ok.file, kind: .training).locations.count == 2)
    }
}
