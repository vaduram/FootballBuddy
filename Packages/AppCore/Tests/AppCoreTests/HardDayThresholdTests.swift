@testable import AppCore
import Foundation
import Testing

/// The four hard-day thresholds (PLANNING.md B2: a match of 45 min or more, effort 7 or more for 20 min or more,
/// a day's load of 0.65 of the typical match or more, 15 min or more above 80 % of heart-rate reserve), each probed
/// one step below, on and one step above its edge with the literal numbers of the document.
struct HardDayThresholdTests {
    let start = Date(timeIntervalSince1970: 1_795_824_000)

    func session(kind: SessionKind = .training, minutes: Double = 10, load: Double = 0, source: LoadSource = .rated,
                 effort: Int? = nil, hardMinutes: Double? = nil) -> SessionLoad {
        let heartRate = hardMinutes.map {
            HeartRateLoad(trimp: 0, minutes: 60, easyMinutes: 0, moderateMinutes: 0, hardMinutes: $0, hardShare: 0, sensor: .strap)
        }
        return SessionLoad(id: UUID(), kind: kind, start: start, end: start.addingTimeInterval(minutes * 60), activeMinutes: minutes,
                           load: load, source: source, effort: effort, heartRate: heartRate, mechanical: nil, highSpeedShare: nil,
                           intensity: .easy)
    }

    @Test func matchOf45MinutesIsHard() {
        for (minutes, expected) in [(44.9, nil), (45.0, HardDayReason.match), (45.1, .match)] {
            #expect(HardDays.hardReason([session(kind: .match, minutes: minutes)], matchLoad: 1000) == expected, "match of \(minutes) min")
        }
        #expect(HardDays.hardReason([session(kind: .training, minutes: 90)], matchLoad: 1000) == nil)
    }

    @Test func effortSevenForTwentyMinutesIsHard() {
        for (effort, minutes, expected) in [(6, 60.0, nil), (7, 19.9, nil), (7, 20.0, HardDayReason.effort), (8, 20.1, .effort)] {
            #expect(HardDays.hardReason([session(minutes: minutes, effort: effort)], matchLoad: 1000) == expected,
                    "effort \(effort) for \(minutes) min")
        }
        #expect(HardDays.hardReason([session(minutes: 60, source: .heartRate, effort: 9)], matchLoad: 1000) == nil, "an unrated effort does not count")
    }

    @Test func loadOfSixtyFivePercentOfTheTypicalMatchIsHard() {
        for (load, expected) in [(649.9, nil), (650.0, HardDayReason.load), (650.1, .load)] {
            #expect(HardDays.hardReason([session(load: load)], matchLoad: 1000) == expected, "load \(load) of a 1000 match")
        }
        #expect(HardDays.hardReason([session(load: 300), session(load: 350)], matchLoad: 1000) == .load, "the day's sessions add up")
    }

    @Test func fifteenMinutesInTheHardHeartRateZoneIsHard() {
        for (hardMinutes, expected) in [(14.9, nil), (15.0, HardDayReason.heartRate), (15.1, .heartRate)] {
            #expect(HardDays.hardReason([session(hardMinutes: hardMinutes)], matchLoad: 1000) == expected, "\(hardMinutes) hard minutes")
        }
    }
}
