import AppCore
import Foundation
import HealthKit

/// Reads the daily recovery data any device writes to Health (Apple Watch, a ring, another watch's
/// app) together with who wrote it; AppCore's HealthSourceSelector picks one source per night or day.
/// Sleep stages are read too, but only described against the player's own range (SleepStages).
enum HealthReader {
    private static let store = HKHealthStore()

    static func sleepSamples(days: Int, calendar: Calendar = .current) async -> [HealthSleepSample] {
        guard HKHealthStore.isHealthDataAvailable(),
              let start = calendar.date(byAdding: .day, value: -days, to: Date()) else { return [] }
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis),
                                         predicate: HKQuery.predicateForSamples(withStart: start, end: nil))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        guard let samples = try? await descriptor.result(for: store) else { return [] }
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        return samples.map {
            HealthSleepSample(source: source(of: $0), start: $0.startDate, end: $0.endDate, isAsleep: asleep.contains($0.value),
                              stage: stage(of: $0.value), osMajor: osMajor(of: $0))
        }
    }

    /// The operating system major version that wrote the sample; `nil` when HealthKit does not say (0).
    private static func osMajor(of sample: HKSample) -> Int? {
        let major = sample.sourceRevision.operatingSystemVersion.majorVersion
        return major > 0 ? major : nil
    }

    /// `nil` for "in bed" and for sleep without a stage.
    private static func stage(of value: Int) -> SleepStage? {
        switch HKCategoryValueSleepAnalysis(rawValue: value) {
        case .awake?: .awake
        case .asleepREM?: .rem
        case .asleepCore?: .core
        case .asleepDeep?: .deep
        default: nil
        }
    }

    static func restingHeartRateSamples(days: Int, calendar: Calendar = .current) async -> [HealthValueSample] {
        guard HKHealthStore.isHealthDataAvailable(),
              let start = calendar.date(byAdding: .day, value: -days, to: Date()) else { return [] }
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.restingHeartRate),
                                         predicate: HKQuery.predicateForSamples(withStart: start, end: nil))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        guard let samples = try? await descriptor.result(for: store) else { return [] }
        let unit = HKUnit.count().unitDivided(by: .minute())
        return samples.map {
            HealthValueSample(source: source(of: $0), date: $0.startDate, value: $0.quantity.doubleValue(for: unit))
        }
    }

    static let sleepMeasurementTypes: [(metric: SleepMetric, identifier: HKQuantityTypeIdentifier)] = [
        (.heartRateVariability, .heartRateVariabilitySDNN),
        (.respiratoryRate, .respiratoryRate),
        (.wristTemperature, .appleSleepingWristTemperature),
        (.oxygenSaturation, .oxygenSaturation),
    ]

    /// What the watch measures, mostly during sleep, for the charts on the Sleep sheet; blood oxygen also for its card on
    /// Recovery. Blood oxygen comes as a fraction and is returned in percent.
    static func sleepMeasurementSamples(days: Int, calendar: Calendar = .current) async -> [SleepMetric: [HealthValueSample]] {
        guard HKHealthStore.isHealthDataAvailable(),
              let start = calendar.date(byAdding: .day, value: -days, to: Date()) else { return [:] }
        var result: [SleepMetric: [HealthValueSample]] = [:]
        for entry in sleepMeasurementTypes {
            let descriptor = HKSampleQueryDescriptor(
                predicates: [.quantitySample(type: HKQuantityType(entry.identifier),
                                             predicate: HKQuery.predicateForSamples(withStart: start, end: nil))],
                sortDescriptors: [SortDescriptor(\.startDate)]
            )
            guard let samples = try? await descriptor.result(for: store) else { continue }
            let unit: HKUnit
            var scale = 1.0
            switch entry.metric {
            case .heartRateVariability: unit = .secondUnit(with: .milli)
            case .respiratoryRate: unit = .count().unitDivided(by: .minute())
            case .wristTemperature: unit = .degreeCelsius()
            case .oxygenSaturation: unit = .percent(); scale = 100
            case .heartRate: unit = .count().unitDivided(by: .minute())
            }
            result[entry.metric] = samples.map {
                HealthValueSample(source: source(of: $0), date: $0.startDate, value: $0.quantity.doubleValue(for: unit) * scale)
            }
        }
        return result
    }

    /// The heart rate inside each night's sleep only: a day with a match holds thousands of samples nobody needs here.
    static func nightHeartRateSamples(nights: [SleepNight]) async -> [HealthValueSample] {
        guard HKHealthStore.isHealthDataAvailable() else { return [] }
        let unit = HKUnit.count().unitDivided(by: .minute())
        var result: [HealthValueSample] = []
        for night in nights {
            guard let end = night.endedAt else { continue }
            let start = night.startedAt ?? end.addingTimeInterval(-night.asleepSeconds - 3600)
            let descriptor = HKSampleQueryDescriptor(
                predicates: [.quantitySample(type: HKQuantityType(.heartRate),
                                             predicate: HKQuery.predicateForSamples(withStart: start, end: end))],
                sortDescriptors: [SortDescriptor(\.startDate)]
            )
            guard let samples = try? await descriptor.result(for: store) else { continue }
            result += samples.map {
                HealthValueSample(source: source(of: $0), date: $0.startDate, value: $0.quantity.doubleValue(for: unit))
            }
        }
        return result
    }

    static let watchNumberTypes: [(number: WatchNumber, identifier: HKQuantityTypeIdentifier)] = [
        (.vo2max, .vo2Max),
        (.heartRateRecovery, .heartRateRecoveryOneMinute),
        (.activeEnergy, .activeEnergyBurned),
        (.strideLength, .runningStrideLength),
    ]

    static func watchNumbers(days: Int, calendar: Calendar = .current) async -> [WatchNumber: [DailyValue]] {
        guard HKHealthStore.isHealthDataAvailable(),
              let start = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: Date())) else { return [:] }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: nil)
        var result: [WatchNumber: [DailyValue]] = [:]
        for entry in watchNumberTypes {
            let type = HKQuantityType(entry.identifier)
            let unit: HKUnit
            switch entry.number {
            case .vo2max: unit = HKUnit(from: "ml/kg*min")
            case .heartRateRecovery: unit = .count().unitDivided(by: .minute())
            case .activeEnergy: unit = .kilocalorie()
            case .strideLength: unit = .meter()
            }
            // Statistics by day: Health adds the energy of the iPhone and the watch up without counting it twice, and a run's
            // many stride samples become one mean.
            let sums = entry.number == .activeEnergy
            let descriptor = HKStatisticsCollectionQueryDescriptor(
                predicate: .quantitySample(type: type, predicate: predicate),
                options: sums ? .cumulativeSum : .discreteAverage,
                anchorDate: start, intervalComponents: DateComponents(day: 1)
            )
            guard let collection = try? await descriptor.result(for: store) else { continue }
            result[entry.number] = collection.statistics().compactMap { day in
                (sums ? day.sumQuantity() : day.averageQuantity()).map { DailyValue(day: day.startDate, value: $0.doubleValue(for: unit)) }
            }
        }
        return result
    }

    /// The year from the date of birth in the Health app. `nil` both when it isn't filled in and
    /// when reading it isn't allowed: HealthKit doesn't tell the two apart.
    static func birthYear() -> Int? {
        guard HKHealthStore.isHealthDataAvailable() else { return nil }
        return (try? store.dateOfBirthComponents())?.year
    }

    static func source(of sample: HKSample) -> HealthSource {
        let revision = sample.sourceRevision
        return HealthSource(id: revision.source.bundleIdentifier, name: revision.source.name,
                            isAppleWatch: revision.productType?.hasPrefix("Watch") == true)
    }
}
