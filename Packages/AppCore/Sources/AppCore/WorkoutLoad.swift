import Foundation

// Extras the player logged from the library count like any rated session: effort × minutes
// (session RPE), in the weekly load, the residual fatigue and the hard-day memory (LOAD.md 3.6).
// Extras without an effort, like the old "Done" on a suggestion, stay out, as unrated sessions do.

public enum WorkoutLoad {
    public static func sessionLoads(_ log: [ActivityLogEntry]) -> [SessionLoad] {
        log.compactMap { entry in
            guard entry.done, let minutes = entry.minutes, minutes > 0, let effort = entry.effort else { return nil }
            let active = Double(minutes)
            return SessionLoad(id: id(entry), kind: .training, start: entry.day.addingTimeInterval(-active * 60), end: entry.day,
                               activeMinutes: active, load: Double(effort) * active, source: .rated, effort: effort,
                               heartRate: nil, mechanical: nil, highSpeedShare: nil,
                               intensity: LoadCalibration.intensity(effort: effort, heartRate: nil, kind: .training, minutes: active))
        }
    }

    /// The 7-day trend with the extras added on both sides, over the same windows as `loadTrend`.
    public static func trend(_ base: LoadTrend, log: [ActivityLogEntry], now: Date,
                             calendar: Calendar = Trends.weekCalendar()) -> LoadTrend {
        let today = calendar.startOfDay(for: now)
        guard let recentStart = calendar.date(byAdding: .day, value: -(ReadinessCalculator.loadRecentDays - 1), to: today),
              let recentEnd = calendar.date(byAdding: .day, value: 1, to: today),
              let usualStart = calendar.date(byAdding: .day, value: -7 * ReadinessCalculator.loadUsualWeeks, to: recentStart) else {
            return base
        }
        let loads = sessionLoads(log)
        func total(_ from: Date, _ to: Date) -> Double {
            loads.filter { $0.end >= from && $0.end < to }.reduce(0) { $0 + $1.load }
        }
        var adjusted = base
        adjusted.lastSevenDays += total(recentStart, recentEnd)
        if let usual = base.usual {
            adjusted.usual = usual + total(usualStart, recentStart) / Double(ReadinessCalculator.loadUsualWeeks)
        }
        return adjusted
    }

    /// A stable id per entry, so the load cache and the hard-day ledger see the same session each time.
    static func id(_ entry: ActivityLogEntry) -> UUID {
        let key = "\(entry.day.timeIntervalSince1970)|\(entry.kind.rawValue)|\(entry.workout?.rawValue ?? "")"
        var a: UInt64 = 0xcbf2_9ce4_8422_2325, b: UInt64 = 0x8422_2325_cbf2_9ce4
        for byte in key.utf8 {
            a = (a ^ UInt64(byte)) &* 0x0000_0100_0000_01b3
            b = (b &* 0x0000_0100_0000_01b3) ^ UInt64(byte)
        }
        let bytes = withUnsafeBytes(of: a.bigEndian) { Array($0) } + withUnsafeBytes(of: b.bigEndian) { Array($0) }
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }
}
