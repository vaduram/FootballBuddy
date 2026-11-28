import AppCore
import Foundation
import Testing

struct FitnessAnalyzerTests {
    /// Running north at a speed that changes slowly; heart rate follows speed linearly.
    func session(minutes: Int, bpm: (Double) -> Double, speedKmh: (Int) -> Double) -> SessionRecord {
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 0))
        var meters = 0.0
        for second in 0..<(minutes * 60) {
            record.locations.append(LocationSample(time: Double(second), coordinate: Fixture.north(meters), horizontalAccuracy: 5))
            let kmh = speedKmh(second)
            meters += kmh / 3.6
            if second % 5 == 0 {
                record.heartRates.append(HeartRateSample(time: Double(second), bpm: bpm(kmh)))
            }
        }
        record.intervals = [ActiveInterval(period: 0, start: 0, end: Double(minutes * 60))]
        return record
    }

    @Test func recoversALinearRelationship() throws {
        // Speed waves between 6 and 16 km/h every 4 minutes; heart rate = 100 + 5 × speed
        let record = session(minutes: 30, bpm: { 100 + 5 * $0 }) { 11 + 5 * sin(Double($0) / 240 * 2 * .pi) }

        let estimate = try #require(FitnessAnalyzer.heartRateAtReferenceSpeed(record))

        // The 30 s speed window lags the instantaneous speed, so allow a little bias.
        #expect(abs(estimate.bpm - 140) < 3)
        #expect(estimate.slope > 3 && estimate.slope < 6)
    }

    @Test func constantSpeedGivesNoEstimate() {
        let record = session(minutes: 20, bpm: { _ in 150 }) { _ in 8 }

        #expect(FitnessAnalyzer.heartRateAtReferenceSpeed(record) == nil)
    }

    @Test func tooShortGivesNoEstimate() {
        let record = session(minutes: 1, bpm: { 100 + 5 * $0 }) { 8 + Double($0 % 20) / 3 }

        #expect(FitnessAnalyzer.heartRateAtReferenceSpeed(record) == nil)
    }
}
