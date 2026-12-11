import Testing
import Foundation
@testable import AppCore

struct HeartRateGapsTests {
    private func samples(_ times: [Double]) -> [HeartRateSample] { times.map { HeartRateSample(time: $0, bpm: 140) } } 

    @Test func steadySamplesHaveNoGap() {
        let result = HeartRateGaps.find(samples: samples(stride(from: 0.0, through: 100, by: 5).map { $0 }), intervals: [])
        #expect(result?.gaps.isEmpty == true)
    }

    @Test func dropoutLongerThanLimitIsAGap() {
        let result = HeartRateGaps.find(samples: samples([0, 5, 10, 40, 45]), intervals: [])
        #expect(result?.gaps == [HeartRateGap(start: 10, end: 40)])
        #expect(result?.totalSeconds == 30)
        #expect(result?.longestSeconds == 30)
    }

    @Test func exactlyTheLimitIsNotAGap() {
        let result = HeartRateGaps.find(samples: samples([0, 15]), intervals: [])
        #expect(result?.gaps.isEmpty == true)
    }

    @Test func breakBetweenIntervalsIsNotAGap() {
        let intervals = [ActiveInterval(period: 0, start: 0, end: 20), ActiveInterval(period: 1, start: 600, end: 620)]
        let result = HeartRateGaps.find(samples: samples([0, 5, 10, 15, 20, 600, 605, 610, 615, 620]), intervals: intervals)
        #expect(result?.gaps.isEmpty == true)
    }

    @Test func missingStartAndEndOfAnIntervalCount() {
        let intervals = [ActiveInterval(period: 0, start: 0, end: 100)]
        let result = HeartRateGaps.find(samples: samples([30, 35, 40]), intervals: intervals)
        #expect(result?.gaps == [HeartRateGap(start: 0, end: 30), HeartRateGap(start: 40, end: 100)])
    }

    @Test func intervalWithoutSamplesIsOneGap() {
        let intervals = [ActiveInterval(period: 0, start: 0, end: 20), ActiveInterval(period: 1, start: 600, end: 700)]
        let result = HeartRateGaps.find(samples: samples([0, 5, 10, 15, 20]), intervals: intervals)
        #expect(result?.gaps == [HeartRateGap(start: 600, end: 700)])
    }

    @Test func noHeartRateIsNotAGap() {
        #expect(HeartRateGaps.find(samples: [], intervals: [ActiveInterval(period: 0, start: 0, end: 100)]) == nil)
    }

    @Test func analysisExposesTheGaps() {
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_795_000_000))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 100)]
        record.heartRates = samples([0, 5, 10, 60, 65, 70, 75, 80, 85, 90, 95, 100])
        let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        #expect(analysis.heartRateGaps?.gaps == [HeartRateGap(start: 10, end: 60)])
        record.heartRates = []
        let none = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        #expect(none.heartRateGaps == nil)
    }
}
