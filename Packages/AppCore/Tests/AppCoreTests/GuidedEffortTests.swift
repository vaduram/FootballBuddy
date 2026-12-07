@testable import AppCore
import Foundation
import Testing

/// H10: a guided workout the watch logged without an effort is rated afterwards on the iPhone (`ActivityLogEntry.awaitsEffort`,
/// `rated`), and its reminder shares the one-at-a-time rule of the sessions' (`PhoneReminder`).
struct GuidedEffortTests {
    let end = Date(timeIntervalSince1970: 1_796_010_000)

    func result(_ workout: WorkoutID, effort: Int?, mobility: MobilitySetKey? = nil) -> GuidedResult {
        GuidedResult(planID: UUID(), workout: workout, end: end, minutes: 38, effort: effort, completedWork: 4, totalWork: 4,
                     mobility: mobility)
    }

    @Test func onlyAWatchResultWithoutAnEffortAwaitsOne() {
        let kind = WorkoutID.fourByFour.workout.logKind
        #expect(result(.fourByFour, effort: nil).logEntry.awaitsEffort)
        let lowBattery = GuidedCheckpoint(planID: UUID(), workout: .heavyLegs, activeSeconds: 900, completedWork: 2, totalWork: 6,
                                          savedAt: end).result
        #expect(lowBattery.logEntry.awaitsEffort)
        #expect(!result(.fourByFour, effort: 7).logEntry.awaitsEffort)
        #expect(!result(.mobility, effort: nil, mobility: MobilitySetKey(.hips, .short)).logEntry.awaitsEffort)
        // Done on the phone (always an effort), a ticked suggestion (no minutes), a dismissed one.
        #expect(!ActivityLogEntry(day: end, kind: kind, done: true, workout: .fourByFour, minutes: 38, effort: 6).awaitsEffort)
        #expect(!ActivityLogEntry(day: end, kind: kind, done: true, workout: .fourByFour).awaitsEffort)
        #expect(!ActivityLogEntry(day: end, kind: kind, done: false, workout: .fourByFour, minutes: 38).awaitsEffort)
    }

    @Test func ratingItCountsItInTheLoad() {
        let other = ActivityLogEntry(day: end.addingTimeInterval(-86_400), kind: .mobility, done: true, minutes: 20, effort: 2)
        let unrated = result(.fourByFour, effort: nil).logEntry
        let log = unrated.rated(effort: 7, minutes: 35, in: [other, unrated])
        #expect(log.count == 2)
        #expect(log[0] == other)
        let effort: Int? = 7, minutes: Int? = 35
        #expect(log[1].effort == effort)
        #expect(log[1].minutes == minutes)
        #expect(!log[1].awaitsEffort)
        let loads = WorkoutLoad.sessionLoads([log[1]])
        #expect(loads.count == 1)
        let load = loads.first?.load, expectedLoad: Double? = 245
        #expect(load == expectedLoad)
    }

    @Test func aChangedOrMissingEntryIsNotRatedTwice() {
        let unrated = result(.fourByFour, effort: nil).logEntry
        // Done on the workout's page filled the effort meanwhile (`addingDone`).
        let done = ActivityLogEntry(day: end, kind: unrated.kind, done: true, workout: .fourByFour, minutes: 40, effort: 6)
        let rated = done.addingDone(to: [unrated])
        #expect(unrated.rated(effort: 9, minutes: 38, in: rated) == rated)
        #expect(unrated.rated(effort: 9, minutes: 38, in: []).isEmpty)
        // Out of range values are kept in range.
        let high = unrated.rated(effort: 14, minutes: 0, in: [unrated])
        let ten: Int? = 10, one: Int? = 1
        #expect(high[0].effort == ten)
        #expect(high[0].minutes == one)
    }
}
