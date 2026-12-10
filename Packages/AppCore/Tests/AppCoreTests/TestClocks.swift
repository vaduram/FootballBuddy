@testable import AppCore
import Foundation
import Testing

/// A fixed instant in a fixed time zone: demo-data tests run over these instead of reading the clock and the machine's zone.
struct ClockCase: Sendable, CustomTestStringConvertible {
    var zone: String
    var year: Int, month: Int, day: Int, hour: Int, minute: Int

    var calendar: Calendar { Trends.weekCalendar(timeZone: TimeZone(identifier: zone)!) }
    var now: Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
    var testDescription: String { "\(zone) \(year)-\(month)-\(day) \(hour):\(String(format: "%02d", minute))" }
}

enum TestClocks {
    /// Every day of one week (Monday 7 Dec 2026 to Sunday 13 Dec 2026) at 06:00, 12:00 and 23:30 in Prague, the two Prague
    /// clock changes of 2026 (29 Mar, 25 Oct), and noon in Los Angeles and on Kiritimati (UTC+14).
    static let days: [ClockCase] = {
        var out: [ClockCase] = []
        for day in 7...13 {
            for (hour, minute) in [(6, 0), (12, 0), (23, 30)] {
                out.append(ClockCase(zone: "Europe/Prague", year: 2026, month: 12, day: day, hour: hour, minute: minute))
            }
        }
        out.append(ClockCase(zone: "Europe/Prague", year: 2026, month: 3, day: 29, hour: 12, minute: 0))
        out.append(ClockCase(zone: "Europe/Prague", year: 2026, month: 10, day: 25, hour: 12, minute: 0))
        out.append(ClockCase(zone: "America/Los_Angeles", year: 2026, month: 12, day: 9, hour: 12, minute: 0))
        out.append(ClockCase(zone: "Pacific/Kiritimati", year: 2026, month: 12, day: 9, hour: 12, minute: 0))
        return out
    }()
}

/// SplitMix64: a shuffle that a failing seed can reproduce.
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

enum TestOrders {
    /// The input order, its reverse and five seeded shuffles, each with a label for the failure message.
    static func of<T>(_ items: [T], seeds: ClosedRange<UInt64> = 1...5) -> [(label: String, items: [T])] {
        var out: [(label: String, items: [T])] = [("as given", items), ("reversed", items.reversed())]
        for seed in seeds {
            var generator = SeededGenerator(seed: seed)
            out.append(("shuffle seed \(seed)", items.shuffled(using: &generator)))
        }
        return out
    }
}
