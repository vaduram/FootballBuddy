import AppCore
import Foundation
import Testing

struct HeartRateMeasurementTests {
    @Test func eightBitHeartRateWithoutRR() throws {
        let m = try #require(HeartRateMeasurement(Data([0x00, 72])))

        #expect(m.bpm == 72)
        #expect(m.rrIntervals.isEmpty)
        #expect(m.sensorContact == nil)
    }

    @Test func sixteenBitHeartRateWithContactAndRR() throws {
        // flags: 16-bit HR, contact supported and detected, RR present
        let flags: UInt8 = 0x01 | 0x02 | 0x04 | 0x10
        // HR 300 (0x012C), RR 1024 (1.0 s) and 512 (0.5 s)
        let m = try #require(HeartRateMeasurement(Data([flags, 0x2C, 0x01, 0x00, 0x04, 0x00, 0x02])))

        #expect(m.bpm == 300)
        #expect(m.sensorContact == true)
        #expect(m.rrIntervals == [1.0, 0.5])
    }

    @Test func energyFieldIsSkipped() throws {
        // flags: energy expended present, RR present; HR 60, energy 0x1234, RR 1024
        let m = try #require(HeartRateMeasurement(Data([0x18, 60, 0x34, 0x12, 0x00, 0x04])))

        #expect(m.bpm == 60)
        #expect(m.rrIntervals == [1.0])
    }

    @Test func emptyOrShortDataIsRejected() {
        #expect(HeartRateMeasurement(Data()) == nil)
        #expect(HeartRateMeasurement(Data([0x01, 0x2C])) == nil)
    }
}

struct HeartRateVariabilityTests {
    @Test func rmssdOfAlternatingIntervals() throws {
        // 800, 850, 800, 850 ... ms: every successive difference is 50 ms
        let rr = (0..<60).map { $0 % 2 == 0 ? 0.8 : 0.85 }

        let rmssd = try #require(HeartRateVariability.rmssd(rr))

        #expect(abs(rmssd - 50) < 1e-6)
    }

    @Test func artefactsAreRemoved() {
        let rr = [0.8, 0.82, 1.7, 0.81, 0.25, 0.79, 0.8]

        #expect(HeartRateVariability.clean(rr) == [0.8, 0.82, 0.81, 0.79, 0.8])
    }

    @Test func tooFewBeatsGiveNoValue() {
        #expect(HeartRateVariability.rmssd(Array(repeating: 0.8, count: 10)) == nil)
    }
}
