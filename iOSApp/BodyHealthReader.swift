import AppCore
import Foundation
import HealthKit

/// Body mass, body fat and lean body mass that scales (or the player) write to Health, read only
/// while body measurements are on. HealthKit has no type for muscle or bone mass, so neither is read.
enum BodyHealthReader {
    private static let store = HKHealthStore()

    private static let types: [(metric: BodyMetric, identifier: HKQuantityTypeIdentifier)] = [
        (.mass, .bodyMass), (.fatPercentage, .bodyFatPercentage), (.leanMass, .leanBodyMass),
    ]

    static func readTypes(_ metrics: [BodyMetric]) -> Set<HKObjectType> {
        Set(types.filter { metrics.contains($0.metric) }.map { HKQuantityType($0.identifier) as HKObjectType })
    }

    /// Twelve weeks of trends and their 7-day averages; a year when the readings go into backups.
    static func historyDays(includeInBackups: Bool) -> Int {
        includeInBackups ? 400 : 100
    }

    static func readings(_ metrics: [BodyMetric], days: Int, calendar: Calendar = .current) async -> [BodyReading] {
        guard HKHealthStore.isHealthDataAvailable(),
              let start = calendar.date(byAdding: .day, value: -days, to: Date()) else { return [] }
        var out: [BodyReading] = []
        for type in types where metrics.contains(type.metric) {
            let descriptor = HKSampleQueryDescriptor(
                predicates: [.quantitySample(type: HKQuantityType(type.identifier),
                                             predicate: HKQuery.predicateForSamples(withStart: start, end: nil))],
                sortDescriptors: [SortDescriptor(\.startDate)]
            )
            guard let samples = try? await descriptor.result(for: store) else { continue }
            // HealthKit's percent unit is a fraction (0.185); the app shows percentage points.
            let unit: HKUnit = type.metric == .fatPercentage ? .percent() : .gramUnit(with: .kilo)
            let factor = type.metric == .fatPercentage ? 100.0 : 1.0
            out += samples.map {
                BodyReading(metric: type.metric, date: $0.startDate, value: $0.quantity.doubleValue(for: unit) * factor,
                            source: HealthReader.source(of: $0))
            }
        }
        return out
    }
}

/// Readings restored from a backup, kept on this iPhone so a new Apple ID still shows them;
/// Delete all data removes the file.
enum BodyArchiveStore {
    static var url: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Body", isDirectory: true)
            .appendingPathComponent("restored.json")
    }

    static func load() -> [BodyReading] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([BodyReading].self, from: data)) ?? []
    }

    static func save(_ readings: [BodyReading]) {
        guard !readings.isEmpty, let data = try? JSONEncoder().encode(readings) else {
            try? FileManager.default.removeItem(at: url)
            return
        }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: [.atomic, .completeFileProtection])
    }
}
