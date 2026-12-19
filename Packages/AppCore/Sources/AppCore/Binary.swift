import Foundation

/// Little helpers for the compact binary formats: LEB128 varints and zigzag for signed deltas.
struct ByteWriter {
    private(set) var data = Data()

    mutating func byte(_ value: UInt8) {
        data.append(value)
    }

    mutating func varint(_ value: UInt64) {
        var v = value
        while v >= 0x80 {
            data.append(UInt8(v & 0x7F) | 0x80)
            v >>= 7
        }
        data.append(UInt8(v))
    }

    mutating func signed(_ value: Int64) {
        varint(UInt64(bitPattern: (value << 1) ^ (value >> 63)))
    }

    mutating func bytes(_ value: Data) {
        varint(UInt64(value.count))
        data.append(value)
    }
}

struct ByteReader {
    private let data: [UInt8]
    private(set) var offset = 0

    init(_ data: Data) {
        self.data = [UInt8](data)
    }

    var isAtEnd: Bool { offset >= data.count }

    mutating func byte() throws -> UInt8 {
        guard offset < data.count else { throw BinaryFormatError.truncated }
        defer { offset += 1 }
        return data[offset]
    }

    mutating func varint() throws -> UInt64 {
        var result: UInt64 = 0
        var shift: UInt64 = 0
        while true {
            let b = try byte()
            result |= UInt64(b & 0x7F) << shift
            if b & 0x80 == 0 { return result }
            shift += 7
            guard shift < 64 else { throw BinaryFormatError.malformed }
        }
    }

    mutating func signed() throws -> Int64 {
        let raw = try varint()
        return Int64(bitPattern: raw >> 1) ^ -Int64(bitPattern: raw & 1)
    }

    /// A length or element count. Every element takes at least one byte, so a count larger than
    /// what is left can only come from damaged data; rejecting it keeps `Int(_:)` and
    /// `reserveCapacity` from trapping on garbage.
    mutating func count() throws -> Int {
        let raw = try varint()
        guard raw <= UInt64(data.count - offset) else { throw BinaryFormatError.truncated }
        return Int(raw)
    }

    mutating func bytes() throws -> Data {
        let count = try count()
        defer { offset += count }
        return Data(data[offset..<offset + count])
    }
}

public enum BinaryFormatError: Error, Equatable {
    case truncated
    case malformed
    case unsupportedVersion(Int)
}

/// Sample columns as fixed-point deltas. Precision: time 0.01 s, coordinates 1e-7°
/// (about 1 cm, far below GPS error), accuracy 0.1 m, heart rate 0.1 bpm.
///
/// Location columns come in two layouts. Version 1 ends each fix with the accuracy. Version 2 adds a flags byte
/// (bit 0 speed, 1 speed accuracy, 2 course, 3 course accuracy) and, for each flag set, one varint after it: speed and
/// speed accuracy in 0.01 m/s, course and course accuracy in 0.1°. A reader of version 2 reads version 1 too.
enum SampleColumns {
    /// `value * scale` rounded as an `Int64`. A value that is not finite or too big for a delta throws instead of
    /// stopping the program (Swift traps on an out-of-range `Int64(Double)`); 4e18 keeps a difference of two in range.
    static func fixed(_ value: Double, scale: Double) throws -> Int64 {
        let scaled = (value * scale).rounded()
        guard scaled.isFinite, abs(scaled) < 4e18 else { throw BinaryFormatError.malformed }
        return Int64(scaled)
    }

    /// `receiverFields` selects layout 2; the fields of a sample are dropped when it is false.
    static func write(_ samples: [LocationSample], to w: inout ByteWriter, receiverFields: Bool = false) throws {
        w.varint(UInt64(samples.count))
        var time: Int64 = 0, lat: Int64 = 0, lon: Int64 = 0
        for s in samples {
            let t = try fixed(s.time, scale: 100)
            let la = try fixed(s.coordinate.latitude, scale: 1e7)
            let lo = try fixed(s.coordinate.longitude, scale: 1e7)
            w.signed(t - time)
            w.signed(la - lat)
            w.signed(lo - lon)
            // 0 means unknown accuracy
            w.varint(try s.horizontalAccuracy.map { UInt64(max(0, try fixed($0, scale: 10))) + 1 } ?? 0)
            (time, lat, lon) = (t, la, lo)
            if receiverFields {
                try writeReceiverFields(s, to: &w)
            }
        }
    }

    /// A negative value is invalid for all four fields (`LocationSample.receiverValue`) and is left out like a `nil`.
    private static func writeReceiverFields(_ s: LocationSample, to w: inout ByteWriter) throws {
        let values: [(Double?, Double)] = [
            (s.speed, 100), (s.speedAccuracy, 100), (s.course, 10), (s.courseAccuracy, 10),
        ]
        var flags: UInt8 = 0
        var scaled: [UInt64] = []
        for (index, (value, scale)) in values.enumerated() {
            guard let value, value >= 0 else { continue }
            flags |= 1 << UInt8(index)
            scaled.append(UInt64(try fixed(value, scale: scale)))
        }
        w.byte(flags)
        scaled.forEach { w.varint($0) }
    }

    private static func readReceiverFields(_ r: inout ByteReader) throws -> (Double?, Double?, Double?, Double?) {
        let flags = try r.byte()
        guard flags < 16 else { throw BinaryFormatError.malformed }
        func next(_ bit: UInt8, _ scale: Double) throws -> Double? {
            flags & bit == 0 ? nil : Double(try r.varint()) / scale
        }
        return (try next(1, 100), try next(2, 100), try next(4, 10), try next(8, 10))
    }

    static func readLocations(_ r: inout ByteReader, receiverFields: Bool = false) throws -> [LocationSample] {
        let count = try r.count()
        var result: [LocationSample] = []
        result.reserveCapacity(count)
        var time: Int64 = 0, lat: Int64 = 0, lon: Int64 = 0
        for _ in 0..<count {
            time &+= try r.signed()
            lat &+= try r.signed()
            lon &+= try r.signed()
            let accuracy = try r.varint()
            let receiver = receiverFields ? try readReceiverFields(&r) : (nil, nil, nil, nil)
            result.append(LocationSample(
                time: Double(time) / 100,
                coordinate: GeoCoordinate(latitude: Double(lat) / 1e7, longitude: Double(lon) / 1e7),
                horizontalAccuracy: accuracy == 0 ? nil : Double(accuracy - 1) / 10,
                speed: receiver.0, speedAccuracy: receiver.1, course: receiver.2, courseAccuracy: receiver.3
            ))
        }
        return result
    }

    /// A sample outside `HeartRateProfile.validBpm` (an old import kept 1e20) is left out, and so does the analysis
    /// (`HeartRateProfile.valid`, analysis version 13): a session gives the same summary before and after a restore.
    static func write(_ samples: [HeartRateSample], to w: inout ByteWriter) throws {
        let valid = HeartRateProfile.valid(samples)
        w.varint(UInt64(valid.count))
        var time: Int64 = 0, bpm: Int64 = 0
        for s in valid {
            let t = try fixed(s.time, scale: 100)
            let b = try fixed(s.bpm, scale: 10)
            w.signed(t - time)
            w.signed(b - bpm)
            (time, bpm) = (t, b)
        }
    }

    static func readHeartRates(_ r: inout ByteReader) throws -> [HeartRateSample] {
        let count = try r.count()
        var result: [HeartRateSample] = []
        result.reserveCapacity(count)
        var time: Int64 = 0, bpm: Int64 = 0
        for _ in 0..<count {
            time &+= try r.signed()
            bpm &+= try r.signed()
            result.append(HeartRateSample(time: Double(time) / 100, bpm: Double(bpm) / 10))
        }
        return result
    }
}
