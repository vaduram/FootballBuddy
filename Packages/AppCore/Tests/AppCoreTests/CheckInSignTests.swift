import AppCore
import Foundation
import Testing

/// The check-in sign needs a real drop: at least 2 points and at least one standard deviation,
/// or one item that fell on its own.
struct CheckInSignTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// Wednesday 2026-11-25 12:00 UTC.
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    }

    func entry(_ offset: Int, _ items: (Int, Int, Int, Int, Int)) -> WellnessEntry {
        WellnessEntry(day: day(offset), fatigue: items.0, sleepQuality: items.1, soreness: items.2, stress: items.3, mood: items.4)
    }

    func sign(baseline: (Int) -> (Int, Int, Int, Int, Int), today: (Int, Int, Int, Int, Int)) -> ReadinessComponent {
        // The usual needs check-ins spanning two weeks (READINESS.md 3.4).
        let entries = (1...16).map { entry(-$0, baseline($0)) } + [entry(0, today)]
        return ReadinessCalculator.wellness(today: now, entries: entries, calendar: calendar)
    }

    @Test func identicalAnswersStillFlagABigDrop() {
        let c = sign(baseline: { _ in (4, 4, 4, 4, 4) }, today: (3, 3, 3, 3, 2))
        #expect(c.status == .deviation)
    }

    @Test func identicalAnswersAndOnePointLessIsNormal() {
        let c = sign(baseline: { _ in (4, 4, 4, 4, 4) }, today: (4, 4, 3, 4, 4))
        #expect(c.status == .normal)
    }

    @Test func aOnePointWobbleIsNotADeviation() {
        // Totals of 20 and 21 (SD 0.5): 19 is two SDs below but only 1.5 points.
        let c = sign(baseline: { $0 % 2 == 0 ? (4, 4, 4, 4, 4) : (5, 4, 4, 4, 4) }, today: (4, 4, 4, 4, 3))
        #expect(c.status == .normal)
    }

    @Test func aTwoPointDropBeyondTheSpreadIsADeviation() {
        let c = sign(baseline: { $0 % 2 == 0 ? (4, 4, 4, 4, 4) : (5, 4, 4, 4, 4) }, today: (4, 4, 3, 4, 3))
        #expect(c.status == .deviation)
    }

    @Test func oneItemThatFellOnItsOwnIsADeviationAndIsNamed() {
        // Totals 20–24 vary a lot; today's 21 is close to the usual 22, but soreness fell from 4 to 1.
        let baseline: (Int) -> (Int, Int, Int, Int, Int) = { i in
            [(5, 5, 4, 5, 5), (4, 4, 4, 4, 4), (5, 4, 4, 4, 5)][i % 3]
        }
        let c = sign(baseline: baseline, today: (5, 5, 1, 5, 5))
        #expect(c.status == .deviation)
        #expect(c.detail.lowercased().contains(L10n.strings(.en).itemSoreness))
    }

    @Test func anItemOnlyOneBelowItsUsualIsNotFocal() {
        let baseline: (Int) -> (Int, Int, Int, Int, Int) = { i in
            [(5, 5, 3, 5, 5), (4, 4, 3, 4, 4), (5, 4, 3, 4, 5)][i % 3]
        }
        let c = sign(baseline: baseline, today: (5, 5, 2, 5, 4))
        #expect(c.status == .normal)
    }
}
