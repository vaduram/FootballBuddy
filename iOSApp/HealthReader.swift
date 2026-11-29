import AppCore
import Foundation
import HealthKit

/// Reads the daily recovery data Apple Watch writes to Health. Only total sleep time is used:
/// sleep stage minutes from the watch are not accurate enough to judge (see the research report).
enum HealthReader {
    private static let store = HKHealthStore()

    static func sleepNights(days: Int, calendar: Calendar = .current) async -> [SleepNight] {
        guard HKHealthStore.isHealthDataAvailable(),
              let start = calendar.date(byAdding: .day, value: -days, to: Date()) else { return [] }
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis),
                                         predicate: HKQuery.predicateForSamples(withStart: start, end: nil))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        guard let samples = try? await descriptor.result(for: store) else { return [] }
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        let fromWatch = samples.filter { $0.sourceRevision.productType?.hasPrefix("Watch") == true }
        let chosen = (fromWatch.isEmpty ? samples : fromWatch).filter { asleep.contains($0.value) }

        // Merge overlapping intervals, then add each night to the day it ended.
        var merged: [(start: Date, end: Date)] = []
        for sample in chosen {
            if let last = merged.last, sample.startDate <= last.end {
                merged[merged.count - 1].end = max(last.end, sample.endDate)
            } else {
                merged.append((sample.startDate, sample.endDate))
            }
        }
        var byDay: [Date: Double] = [:]
        for interval in merged {
            byDay[calendar.startOfDay(for: interval.end), default: 0] += interval.end.timeIntervalSince(interval.start)
        }
        // Afternoon naps must not move the wake-up the bedtime is planned from.
        let mornings = merged.filter { calendar.component(.hour, from: $0.end) < 14 }
        let wakeUps = Dictionary(mornings.map { (calendar.startOfDay(for: $0.end), $0.end) }, uniquingKeysWith: max)
        return byDay.map { SleepNight(day: $0.key, asleepSeconds: $0.value, endedAt: wakeUps[$0.key]) }.sorted { $0.day < $1.day }
    }

    static func restingHeartRate(days: Int, calendar: Calendar = .current) async -> [DailyValue] {
        guard HKHealthStore.isHealthDataAvailable(),
              let start = calendar.date(byAdding: .day, value: -days, to: Date()) else { return [] }
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.restingHeartRate),
                                         predicate: HKQuery.predicateForSamples(withStart: start, end: nil))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        guard let samples = try? await descriptor.result(for: store) else { return [] }
        let unit = HKUnit.count().unitDivided(by: .minute())
        // The watch can refine a day's value later; the last sample of a day wins.
        var byDay: [Date: Double] = [:]
        for sample in samples {
            byDay[calendar.startOfDay(for: sample.startDate)] = sample.quantity.doubleValue(for: unit)
        }
        return byDay.map { DailyValue(day: $0.key, value: $0.value) }.sorted { $0.day < $1.day }
    }
}
