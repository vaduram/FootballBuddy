import Foundation

/// Activity files in Garmin's FIT format (Garmin, Coros, Wahoo, Suunto and others).
/// Our own reader written from the published protocol description, not the FIT SDK (whose
/// licence restricts redistribution). Reads record messages (time, position, heart rate) and
/// timer events; skips every other message. A file whose stored CRC does not match is rejected; a CRC of 0
/// counts as not written (the FIT protocol allows it in the header; for the end of the file it is a design choice).
public enum FIT {
    /// 1989-12-31T00:00:00Z, where FIT timestamps start.
    static let epoch = Date(timeIntervalSince1970: 631_065_600)

    /// FIT `date_time` values below this are the device's own clock (time since power-up), not seconds since the
    /// epoch above (Garmin FIT SDK, https://developer.garmin.com/fit/articles/cookbook/datetime.html).
    static let minUTCTime: UInt32 = 0x1000_0000

    /// A session longer than this is refused. A design choice, not from a source: a football session or training
    /// does not last a day, and a longer one is a damaged clock.
    static let maxSessionSeconds: TimeInterval = 24 * 3600

    /// CRC-16 as the FIT protocol defines it (the nibble-table form from the protocol description).
    static func crc16(_ bytes: ArraySlice<UInt8>) -> UInt16 {
        let table: [UInt16] = [0x0000, 0xCC01, 0xD801, 0x1400, 0xF001, 0x3C00, 0x2800, 0xE401,
                               0xA001, 0x6C00, 0x7800, 0xB401, 0x5000, 0x9C01, 0x8801, 0x4400]
        var crc: UInt16 = 0
        for byte in bytes {
            var tmp = table[Int(crc & 0xF)]
            crc = (crc >> 4) & 0x0FFF
            crc = crc ^ tmp ^ table[Int(byte & 0xF)]
            tmp = table[Int(crc & 0xF)]
            crc = (crc >> 4) & 0x0FFF
            crc = crc ^ tmp ^ table[Int((byte >> 4) & 0xF)]
        }
        return crc
    }

    public static func isFIT(_ data: Data) -> Bool {
        data.count >= 12 && data.dropFirst(8).prefix(4).elementsEqual(Array(".FIT".utf8))
    }

    /// Each stretch between a timer start and stop becomes an active interval; files without
    /// timer events become one interval.
    public static func importSession(_ data: Data, kind: SessionKind) throws -> SessionRecord {
        var reader = FITReader(bytes: [UInt8](data))
        try reader.read()
        let points = reader.points.sorted { $0.time < $1.time }
        guard let first = points.first?.time, let last = points.last?.time else { throw GPX.ImportError.noTrackPoints }
        guard TimeInterval(last - first) <= maxSessionSeconds else { throw GPX.ImportError.implausibleLength }

        let start = epoch.addingTimeInterval(TimeInterval(first))
        var record = SessionRecord(kind: kind, startDate: start)
        record.details.name = kind.title
        record.importedFrom = .fit
        for point in points {
            let t = TimeInterval(point.time - first)
            if let lat = point.latitude, let lon = point.longitude, GeoCoordinate(latitude: lat, longitude: lon).isValid {
                record.locations.append(LocationSample(time: t, coordinate: GeoCoordinate(latitude: lat, longitude: lon)))
            }
            if let bpm = point.heartRate {
                record.heartRates.append(HeartRateSample(time: t, bpm: bpm))
            }
        }
        guard !record.locations.isEmpty else { throw GPX.ImportError.noTrackPoints }

        record.intervals = intervals(reader.timer, points: points.map { TimeInterval($0.time - first) }, first: first, last: last)
        return record
    }

    /// Without timer events the points are split where they stop for longer than `ActivityFile.pauseGap`, as GPX and
    /// TCX are.
    static func intervals(_ timer: [FITReader.TimerEvent], points: [TimeInterval], first: UInt32,
                          last: UInt32) -> [ActiveInterval] {
        var result: [ActiveInterval] = []
        var runningSince: UInt32?
        for event in timer.sorted(by: { $0.time < $1.time }) {
            if event.running {
                if runningSince == nil { runningSince = event.time }
            } else if let since = runningSince {
                append(&result, from: since, to: event.time, first: first, last: last)
                runningSince = nil
            }
        }
        if let since = runningSince {
            append(&result, from: since, to: last, first: first, last: last)
        }
        if result.isEmpty {
            result = ActivityFile.intervals(points)
        }
        return result
    }

    private static func append(_ result: inout [ActiveInterval], from: UInt32, to: UInt32, first: UInt32, last: UInt32) {
        let start = max(from, first), end = min(to, last)
        guard end > start else { return }
        result.append(ActiveInterval(period: 0, start: TimeInterval(start - first), end: TimeInterval(end - first)))
    }
}

struct FITReader {
    struct Point {
        var time: UInt32
        var latitude: Double?
        var longitude: Double?
        var heartRate: Double?
    }

    struct TimerEvent {
        var time: UInt32
        var running: Bool
    }

    private struct Field {
        var number: UInt8
        var size: Int
    }

    private struct Definition {
        var global: UInt16
        var bigEndian: Bool
        var fields: [Field]
        var developerBytes: Int
    }

    private enum Message {
        static let record: UInt16 = 20
        static let event: UInt16 = 21
    }

    private enum FieldNumber {
        static let timestamp: UInt8 = 253
        static let latitude: UInt8 = 0
        static let longitude: UInt8 = 1
        static let heartRate: UInt8 = 3
        static let event: UInt8 = 0
        static let eventType: UInt8 = 1
    }

    let bytes: [UInt8]
    private(set) var points: [Point] = []
    private(set) var timer: [TimerEvent] = []

    init(bytes: [UInt8]) {
        self.bytes = bytes
    }

    /// Reads every FIT file in the data; some devices chain several into one.
    mutating func read() throws {
        var offset = 0
        var files = 0
        while offset + 12 <= bytes.count {
            let headerSize = Int(bytes[offset])
            guard headerSize >= 12, offset + headerSize <= bytes.count,
                  bytes[(offset + 8)..<(offset + 12)].elementsEqual(Array(".FIT".utf8)) else { break }
            let dataSize = Int(unsigned(at: offset + 4, size: 4, bigEndian: false))
            let start = offset + headerSize
            let end = min(start + dataSize, bytes.count)
            try checkCRCs(fileStart: offset, headerSize: headerSize, dataEnd: end, complete: start + dataSize + 2 <= bytes.count)
            try readRecords(from: start, to: end)
            files += 1
            offset = end + 2
        }
        guard files > 0 else { throw GPX.ImportError.unreadable }
    }

    /// The header CRC (bytes 12-13 of a 14-byte header) and the file CRC (the two bytes after the data); 0 = not written.
    /// A file cut short has no CRC to check.
    private func checkCRCs(fileStart: Int, headerSize: Int, dataEnd: Int, complete: Bool) throws {
        if headerSize >= 14 {
            let stored = UInt16(unsigned(at: fileStart + 12, size: 2, bigEndian: false))
            if stored != 0, stored != FIT.crc16(bytes[fileStart..<(fileStart + 12)]) { throw GPX.ImportError.unreadable }
        }
        guard complete else { return }
        let stored = UInt16(unsigned(at: dataEnd, size: 2, bigEndian: false))
        if stored != 0, stored != FIT.crc16(bytes[fileStart..<dataEnd]) { throw GPX.ImportError.unreadable }
    }

    private mutating func readRecords(from start: Int, to end: Int) throws {
        var definitions: [UInt8: Definition] = [:]
        var lastTimestamp: UInt32 = 0
        var i = start
        while i < end {
            let header = bytes[i]
            i += 1
            if header & 0x80 != 0 {
                // Compressed timestamp header: a 5-bit offset from the last full timestamp.
                let offset = UInt32(header & 0x1F)
                var time = (lastTimestamp & ~UInt32(0x1F)) | offset
                if offset < lastTimestamp & 0x1F {
                    let (carried, overflow) = time.addingReportingOverflow(0x20)
                    guard !overflow else { throw GPX.ImportError.unreadable }
                    time = carried
                }
                lastTimestamp = time
                guard let definition = definitions[(header >> 5) & 0x03] else { throw GPX.ImportError.unreadable }
                i = try readData(definition, at: i, end: end, time: time, lastTimestamp: &lastTimestamp)
            } else if header & 0x40 != 0 {
                guard i + 5 <= end else { throw GPX.ImportError.unreadable }
                let bigEndian = bytes[i + 1] == 1
                let global = UInt16(unsigned(at: i + 2, size: 2, bigEndian: bigEndian))
                let count = Int(bytes[i + 4])
                i += 5
                guard i + count * 3 <= end else { throw GPX.ImportError.unreadable }
                let fields = (0..<count).map { k in Field(number: bytes[i + k * 3], size: Int(bytes[i + k * 3 + 1])) }
                i += count * 3
                var developerBytes = 0
                if header & 0x20 != 0 {
                    guard i < end else { throw GPX.ImportError.unreadable }
                    let developerCount = Int(bytes[i])
                    i += 1
                    guard i + developerCount * 3 <= end else { throw GPX.ImportError.unreadable }
                    developerBytes = (0..<developerCount).reduce(0) { $0 + Int(bytes[i + $1 * 3 + 1]) }
                    i += developerCount * 3
                }
                definitions[header & 0x0F] = Definition(global: global, bigEndian: bigEndian, fields: fields, developerBytes: developerBytes)
            } else {
                guard let definition = definitions[header & 0x0F] else { throw GPX.ImportError.unreadable }
                i = try readData(definition, at: i, end: end, time: nil, lastTimestamp: &lastTimestamp)
            }
        }
    }

    private mutating func readData(_ definition: Definition, at start: Int, end: Int, time compressedTime: UInt32?,
                                   lastTimestamp: inout UInt32) throws -> Int {
        var values: [UInt8: UInt64] = [:]
        var i = start
        for field in definition.fields {
            guard i + field.size <= end else { throw GPX.ImportError.unreadable }
            if [1, 2, 4].contains(field.size) {
                values[field.number] = unsigned(at: i, size: field.size, bigEndian: definition.bigEndian)
            }
            i += field.size
        }
        i += definition.developerBytes
        guard i <= end else { throw GPX.ImportError.unreadable }

        var time = compressedTime
        if let raw = values[FieldNumber.timestamp], raw != 0xFFFF_FFFF {
            lastTimestamp = UInt32(raw)
            time = UInt32(raw)
        }
        guard let time, time >= FIT.minUTCTime else { return i }

        switch definition.global {
        case Message.record:
            points.append(Point(
                time: time,
                latitude: degrees(values[FieldNumber.latitude]),
                longitude: degrees(values[FieldNumber.longitude]),
                heartRate: values[FieldNumber.heartRate].flatMap { $0 == 0 || $0 == 0xFF ? nil : Double($0) }
            ))
        case Message.event where values[FieldNumber.event] == 0:
            // Timer event types: 0 start; 1 stop, 4 stop all, 8 stop disable, 9 stop disable all.
            switch values[FieldNumber.eventType] ?? 0xFF {
            case 0: timer.append(TimerEvent(time: time, running: true))
            case 1, 4, 8, 9: timer.append(TimerEvent(time: time, running: false))
            default: break
            }
        default:
            break
        }
        return i
    }

    /// Positions are semicircles: 2^31 of them make 180°.
    private func degrees(_ raw: UInt64?) -> Double? {
        guard let raw else { return nil }
        let value = Int32(bitPattern: UInt32(truncatingIfNeeded: raw))
        guard value != Int32.max else { return nil }
        return Double(value) * 180 / 2_147_483_648
    }

    private func unsigned(at offset: Int, size: Int, bigEndian: Bool) -> UInt64 {
        var value: UInt64 = 0
        for k in 0..<size {
            let byte = UInt64(bytes[offset + (bigEndian ? k : size - 1 - k)])
            value = value << 8 | byte
        }
        return value
    }
}
