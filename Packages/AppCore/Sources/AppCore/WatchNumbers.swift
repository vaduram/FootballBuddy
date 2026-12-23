import Foundation

/// Numbers the watch estimates and writes to Health, shown because the player wants to see them. Each is imprecise for one
/// person (the errors are in `WatchNumberStrings`), so none of them feeds readiness, the load or a zone.
public enum WatchNumber: String, CaseIterable, Sendable, Hashable, Identifiable {
    /// Apple's cardio fitness, ml/kg/min; estimated from outdoor walks, runs and hikes, never from football.
    case vo2max
    /// How many beats the heart rate fell in the minute after a workout.
    case heartRateRecovery
    /// Active energy of whole days, kcal.
    case activeEnergy
    /// Running stride length of outdoor runs, metres.
    case strideLength

    public var id: String { rawValue }

    public var digits: Int {
        switch self {
        case .vo2max: 1
        case .heartRateRecovery, .activeEnergy: 0
        case .strideLength: 2
        }
    }

    var minimumSpread: Double {
        switch self {
        case .vo2max: 0.5
        case .heartRateRecovery: 2
        case .activeEnergy: 50
        case .strideLength: 0.02
        }
    }
}

public struct WatchNumberSeries: Sendable, Equatable, Identifiable {
    public var number: WatchNumber
    /// One value a day, oldest first, only days with one.
    public var values: [DailyValue]
    /// The median plus and minus one robust spread; `nil` below `WatchNumberBuilder.minimumDays` days.
    public var usual: ClosedRange<Double>?

    public var id: String { number.rawValue }
}

public enum WatchNumberBuilder {
    public static let historyDays = 180
    /// The energy is there every day, the others only after a workout: a chart shows the last ones, whatever their dates.
    public static let shownValues = 14
    public static let minimumDays = 7

    /// `samples` hold one entry per measurement, the active energy one per day with the day's total.
    public static func build(_ samples: [WatchNumber: [DailyValue]], today: Date, calendar: Calendar) -> [WatchNumberSeries] {
        let start = calendar.startOfDay(for: today)
        let oldest = calendar.date(byAdding: .day, value: -(historyDays - 1), to: start) ?? start
        return WatchNumber.allCases.compactMap { number in
            let usable = (samples[number] ?? []).filter { $0.isUsable && $0.value > 0 && $0.day >= oldest }
            let byDay = Dictionary(grouping: usable) { calendar.startOfDay(for: $0.day) }
            let days = byDay
                // Today's energy is not whole yet.
                .filter { number != .activeEnergy || $0.key < start }
                .compactMap { day, entries in Stats.median(entries.map(\.value)).map { DailyValue(day: day, value: $0) } }
                .sorted { $0.day < $1.day }
            guard !days.isEmpty else { return nil }
            var usual: ClosedRange<Double>?
            let all = days.map(\.value)
            if all.count >= minimumDays, let median = Stats.median(all) {
                let spread = max(Stats.robustSpread(all), number.minimumSpread)
                usual = max(0, median - spread)...(median + spread)
            }
            return WatchNumberSeries(number: number, values: Array(days.suffix(shownValues)), usual: usual)
        }
    }
}

extension DemoData {
    public static func watchNumbers(now: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> [WatchNumber: [DailyValue]] {
        var random = DemoRandom(seed: 97)
        var result: [WatchNumber: [DailyValue]] = [:]
        for ago in (0..<60).reversed() {
            guard let day = calendar.date(byAdding: .day, value: -ago, to: calendar.startOfDay(for: now)) else { continue }
            let trains = ago % 3 == 1
            result[.activeEnergy, default: []].append(DailyValue(day: day, value: (trains ? 1050 : 560) + random.next() * 160))
            guard ago % 6 == 1 else { continue }
            result[.vo2max, default: []].append(DailyValue(day: day, value: 50.4 + Double(60 - ago) * 0.03 + random.next()))
            result[.heartRateRecovery, default: []].append(DailyValue(day: day, value: 38 + random.next() * 14))
            result[.strideLength, default: []].append(DailyValue(day: day, value: 1.08 + random.next() * 0.12))
        }
        return result
    }
}
