import Foundation

/// The standard Bluetooth Heart Rate Measurement characteristic (0x2A37) that chest straps
/// and armbands send: flags, heart rate (8 or 16 bit), optional energy expended, optional
/// RR intervals in 1/1024 s.
public struct HeartRateMeasurement: Sendable, Equatable {
    public var bpm: Int
    /// Seconds between beats, oldest first.
    public var rrIntervals: [Double]
    public var sensorContact: Bool?

    public static let serviceUUID = "180D"
    public static let characteristicUUID = "2A37"

    public init(bpm: Int, rrIntervals: [Double], sensorContact: Bool?) {
        self.bpm = bpm
        self.rrIntervals = rrIntervals
        self.sensorContact = sensorContact
    }

    public init?(_ data: Data) {
        let bytes = [UInt8](data)
        guard let flags = bytes.first else { return nil }
        var index = 1
        let wideHeartRate = flags & 0x01 != 0
        let contactSupported = flags & 0x04 != 0
        let energyPresent = flags & 0x08 != 0
        let rrPresent = flags & 0x10 != 0

        if wideHeartRate {
            guard bytes.count >= index + 2 else { return nil }
            bpm = Int(bytes[index]) | Int(bytes[index + 1]) << 8
            index += 2
        } else {
            guard bytes.count >= index + 1 else { return nil }
            bpm = Int(bytes[index])
            index += 1
        }
        sensorContact = contactSupported ? flags & 0x02 != 0 : nil
        if energyPresent {
            index += 2
        }
        var rr: [Double] = []
        if rrPresent {
            while index + 1 < bytes.count {
                let raw = Int(bytes[index]) | Int(bytes[index + 1]) << 8
                rr.append(Double(raw) / 1024)
                index += 2
            }
        }
        rrIntervals = rr
    }
}

/// HRV from beat-to-beat intervals, the measurement the research report recommends
/// (lnRMSSD, morning, a few minutes at rest).
public enum HeartRateVariability {
    /// Plausible beat intervals: 30–200 bpm.
    public static let plausibleRR = 0.3...2.0
    /// A beat that differs from the previous accepted one by more than this share is an artefact.
    public static let maxRelativeChange = 0.2

    /// Drops implausible intervals and sudden jumps (missed or extra beats).
    public static func clean(_ rr: [Double]) -> [Double] {
        let plausible = rr.filter { plausibleRR.contains($0) }
        // Starting from the first beat would let one odd beat right after the strap connects
        // reject every normal beat that follows; the median of the first few is a safe start.
        var reference = Stats.median(Array(plausible.prefix(5)))
        var result: [Double] = []
        for interval in plausible {
            if let last = reference, abs(interval - last) / last > maxRelativeChange {
                continue
            }
            result.append(interval)
            reference = interval
        }
        return result
    }

    /// Root mean square of successive differences, in milliseconds; `nil` with fewer than 30 clean beats.
    public static func rmssd(_ rr: [Double], minimumBeats: Int = 30) -> Double? {
        let clean = clean(rr)
        guard clean.count >= minimumBeats else { return nil }
        let squares = zip(clean, clean.dropFirst()).map { pow(($1 - $0) * 1000, 2) }
        return (squares.reduce(0, +) / Double(squares.count)).squareRoot()
    }

    public static func lnRMSSD(_ rr: [Double]) -> Double? {
        rmssd(rr).map { log($0) }
    }
}
