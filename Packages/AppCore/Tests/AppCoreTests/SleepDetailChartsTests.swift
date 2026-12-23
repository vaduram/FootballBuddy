import AppCore
import Foundation
import Testing

struct SleepDetailChartsTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Prague")!
        return c
    }()
    private let watch = HealthSource(id: "watch", name: "Apple Watch", isAppleWatch: true)
    private let ring = HealthSource(id: "ring", name: "Ring", isAppleWatch: false)
    /// 2026-12-20 00:00 in Prague (UTC+1).
    private var today: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 20))! }

    /// A night that ends at 07:00 on the given day and began at 23:00 the evening before.
    private func night(daysAgo: Int, source: HealthSource? = nil) -> SleepNight {
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: today)!
        let end = day.addingTimeInterval(7 * 3600)
        var n = SleepNight(day: day, asleepSeconds: 8 * 3600, source: source, endedAt: end)
        n.startedAt = end.addingTimeInterval(-8 * 3600)
        return n
    }

    private func sample(_ night: SleepNight, hoursAfterStart: Double, _ value: Double, _ source: HealthSource? = nil) -> HealthValueSample {
        HealthValueSample(source: source ?? watch, date: night.startedAt!.addingTimeInterval(hoursAfterStart * 3600), value: value)
    }

    private func build(_ nights: [SleepNight], _ samples: [SleepMetric: [HealthValueSample]] = [:],
                       resting: [DailyValue] = []) -> SleepDetailCharts {
        SleepDetailChartBuilder.build(today: today, nights: nights, restingHeartRate: resting, samples: samples,
                                      usualHours: 7...8.5, calendar: calendar)
    }

    @Test func nightValueIsTheMeanOfTheSamplesInsideTheSleepWindow() throws {
        let n = night(daysAgo: 0)
        let samples = [
            HealthValueSample(source: watch, date: n.startedAt!.addingTimeInterval(-60), value: 999),
            sample(n, hoursAfterStart: 1, 40), sample(n, hoursAfterStart: 3, 60),
            HealthValueSample(source: watch, date: n.endedAt!, value: 999),
        ]

        let charts = build([n], [.heartRateVariability: samples])

        let series = try #require(charts.series.first { $0.kind == .heartRateVariability })
        #expect(series.latest?.value == 50)
        #expect(series.values.count == 14)
        #expect(series.values.dropLast().allSatisfy { $0.value == nil })
    }

    @Test func theNightHeartRateIsTheMedianSoAShortRiseDoesNotMoveIt() throws {
        let n = night(daysAgo: 0)
        let calm = (0..<11).map { sample(n, hoursAfterStart: 0.5 * Double($0 + 1), 48) }
        let turning = (0..<4).map { sample(n, hoursAfterStart: 6 + 0.1 * Double($0), 95) }

        let series = try #require(build([n], [.heartRate: calm + turning]).series.first { $0.kind == .nightHeartRate })

        #expect(series.latest?.value == 48)
    }

    @Test func aNightWithAFewHeartRateSamplesHasNoValue() {
        let n = night(daysAgo: 0)
        let few = (0..<9).map { sample(n, hoursAfterStart: 0.5 * Double($0 + 1), 48) }

        #expect(build([n], [.heartRate: few]).series.isEmpty)
    }

    @Test func theNightsOwnWriterBeatsTheAppleWatch() throws {
        let n = night(daysAgo: 0, source: ring)
        let samples = [sample(n, hoursAfterStart: 2, 30, ring), sample(n, hoursAfterStart: 2, 80, watch)]

        let charts = build([n], [.respiratoryRate: samples])

        #expect(charts.series.first { $0.kind == .respiratoryRate }?.latest?.value == 30)
    }

    @Test func withoutAnOwnWriterTheAppleWatchWinsOverMoreSamples() throws {
        let n = night(daysAgo: 0)
        let samples = [sample(n, hoursAfterStart: 1, 20, ring), sample(n, hoursAfterStart: 2, 20, ring),
                       sample(n, hoursAfterStart: 3, 20, ring), sample(n, hoursAfterStart: 2, 14, watch)]

        let charts = build([n], [.respiratoryRate: samples])

        #expect(charts.series.first { $0.kind == .respiratoryRate }?.latest?.value == 14)
    }

    @Test func aSeriesWithoutAnyValueIsHidden() {
        let charts = build([night(daysAgo: 0)], [.oxygenSaturation: [], .wristTemperature: []])

        #expect(charts.series.isEmpty)
        #expect(charts.stacks.count == 1)
    }

    @Test func usualBandNeedsSevenNightsAndIsMedianPlusMinusRobustSpread() throws {
        let nights = (0..<10).map { night(daysAgo: $0) }
        let values: [Double] = [50, 52, 54, 56, 58, 60, 62, 64, 66, 68]
        let samples = zip(nights, values).map { sample($0, hoursAfterStart: 2, $1) }

        let full = build(nights, [.heartRateVariability: samples])
        let few = build(Array(nights.prefix(6)), [.heartRateVariability: Array(samples.prefix(6))])

        let band = try #require(full.series.first { $0.kind == .heartRateVariability }?.usual)
        #expect(abs(band.lowerBound - (59 - 1.4826 * 5)) < 1e-9)
        #expect(abs(band.upperBound - (59 + 1.4826 * 5)) < 1e-9)
        #expect(few.series.first { $0.kind == .heartRateVariability }?.usual == nil)
    }

    @Test func aVerySteadySeriesGetsTheMinimumSpread() throws {
        let nights = (0..<8).map { night(daysAgo: $0) }
        let samples = nights.map { sample($0, hoursAfterStart: 2, 97) }

        let band = try #require(build(nights, [.oxygenSaturation: samples]).series.first?.usual)

        #expect(band == 96.5...97.5)
    }

    @Test func wristTemperatureIsTheDifferenceFromTheOwnMedian() throws {
        let nights = (0..<9).map { night(daysAgo: $0) }
        var values = [Double](repeating: 35.5, count: 9)
        values[0] = 35.9
        let samples = zip(nights, values).map { sample($0, hoursAfterStart: 2, $1) }

        let series = try #require(build(nights, [.wristTemperature: samples]).series.first)

        #expect(abs((series.latest?.value ?? 0) - 0.4) < 1e-9)
        let band = try #require(series.usual)
        #expect(band.contains(0))
    }

    @Test func wristTemperatureNeedsSevenNightsToHaveAUsualToCompareWith() {
        let nights = (0..<4).map { night(daysAgo: $0) }
        let samples = nights.map { sample($0, hoursAfterStart: 2, 35.5) }

        #expect(build(nights, [.wristTemperature: samples]).series.isEmpty)
    }

    @Test func theWindowIsFourteenDaysNewestOnTheRightAndOlderNightsOnlyFeedTheBand() throws {
        let nights = (0..<30).map { night(daysAgo: $0) }
        let samples = nights.map { sample($0, hoursAfterStart: 2, 15) }

        let charts = build(nights, [.respiratoryRate: samples])

        let series = try #require(charts.series.first)
        #expect(series.values.count == 14)
        #expect(series.values.last?.day == today)
        #expect(series.values.first?.day == calendar.date(byAdding: .day, value: -13, to: today))
        #expect(charts.stacks.count == 14)
        #expect(charts.stacks.last?.day == today)
        #expect(charts.usualHours == 7...8.5)
    }

    @Test func restingHeartRateIsReadPerDay() throws {
        let days = (0..<8).map { calendar.date(byAdding: .day, value: -$0, to: today)! }
        let resting = days.enumerated().map { DailyValue(day: $1, value: 52 + Double($0 % 3)) }

        let series = try #require(build([], resting: resting).series.first { $0.kind == .restingHeartRate })

        #expect(series.latest?.value == 52)
        #expect(series.usual != nil)
    }

    @Test func demoDataFillsEveryChart() {
        let now = today.addingTimeInterval(12 * 3600)
        let charts = SleepDetailChartBuilder.build(
            today: now, nights: DemoData.sleepNights(now: now, calendar: calendar),
            restingHeartRate: DemoData.restingHeartRate(now: now, calendar: calendar),
            samples: DemoData.sleepMeasurements(now: now, calendar: calendar), usualHours: nil, calendar: calendar)

        #expect(Set(charts.series.map { $0.kind }) == Set(SleepSeriesKind.allCases))
        #expect(charts.series.allSatisfy { $0.latest != nil && $0.usual != nil })
        #expect(charts.stacks.count >= 12)
    }
}
