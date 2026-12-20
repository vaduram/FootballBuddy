import AppCore
import Testing

struct HeartRateAnalyzerTests {
    let zones = ZoneScale.heartRate(maxHeartRate: 200)

    @Test func averageIsTimeWeighted() throws {
        let samples = [
            HeartRateSample(time: 0, bpm: 100),
            HeartRateSample(time: 10, bpm: 160),
            HeartRateSample(time: 20, bpm: 160),
        ]

        let summary = try #require(HeartRateAnalyzer.summarize(samples, zones: zones))

        #expect(isClose(summary.average, 130))
        #expect(summary.maximum == 160)
    }

    @Test func holdIsCappedAfterDropout() throws {
        let samples = [
            HeartRateSample(time: 0, bpm: 100),
            HeartRateSample(time: 100, bpm: 200),
            HeartRateSample(time: 101, bpm: 200),
        ]

        let summary = try #require(HeartRateAnalyzer.summarize(samples, zones: zones, maxHold: 30))

        #expect(isClose(summary.average, (100 * 30 + 200 * 1) / 31))
    }

    @Test func timeInZones() throws {
        // max 200 -> zone lower bounds 0, 120, 140, 160, 180
        let samples = [
            HeartRateSample(time: 0, bpm: 110),
            HeartRateSample(time: 10, bpm: 150),
            HeartRateSample(time: 20, bpm: 190),
            HeartRateSample(time: 30, bpm: 190),
        ]

        let summary = try #require(HeartRateAnalyzer.summarize(samples, zones: zones))

        #expect(summary.zones.map(\.seconds) == [10, 0, 10, 0, 10])
    }

    @Test func singleSampleIsItsOwnAverage() throws {
        let summary = try #require(HeartRateAnalyzer.summarize([HeartRateSample(time: 5, bpm: 140)], zones: zones))

        #expect(summary.average == 140)
    }

    @Test func singleSpikeDoesNotSetTheSustainedMaximum() throws {
        let bpm: [Double] = [150, 152, 151, 214, 153, 155, 154, 156, 152]
        let samples = bpm.enumerated().map { HeartRateSample(time: Double($0.offset * 5), bpm: $0.element) }

        let summary = try #require(HeartRateAnalyzer.summarize(samples, zones: zones))

        #expect(summary.maximum == 214)
        // Readings 5 s apart are the wrist sensor: every window that touches the 214 holds a jump over 25 bpm and is no
        // candidate, so only the last window counts (median 154).
        #expect(summary.sustainedMaximum == 154)
    }

    @Test func tooFewSamplesHaveNoSustainedMaximum() throws {
        let samples = (0..<4).map { HeartRateSample(time: Double($0), bpm: 150) }

        let summary = try #require(HeartRateAnalyzer.summarize(samples, zones: zones))

        #expect(summary.sustainedMaximum == nil)
    }

    @Test func noSamplesNoSummary() {
        #expect(HeartRateAnalyzer.summarize([], zones: zones) == nil)
    }

    /// The session chart's axis follows the readings: a walk at 72–100 bpm is no longer cut by a 90 bpm floor,
    /// a match keeps its peaks above 200 bpm, a steady line gets at least 40 bpm, and the 30–230 bpm limits hold.
    @Test(arguments: [
        ([72.0, 85, 100], 60.0...110.0),
        ([112.0, 150, 196], 100.0...210.0),
        ([142.0, 145], 120.0...160.0),
        ([35.0, 50], 30.0...70.0),
        ([180.0, 240], 170.0...230.0),
        ([Double.nan, 150], 130.0...170.0),
    ])
    func chartAxisFollowsTheReadings(bpm: [Double], expected: ClosedRange<Double>) {
        #expect(HeartRateAnalyzer.chartDomain(bpm) == expected)
    }

    @Test func chartAxisWithoutReadingsSpansThePlausibleRange() {
        #expect(HeartRateAnalyzer.chartDomain([]) == HeartRateAnalyzer.chartLimits)
    }
}
