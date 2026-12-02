import Foundation
import Testing
@testable import AppCore

/// The follow-ups of review wave 8 (PERFORMANCE.md V7): the post-match band no longer depends on the order of a set.
struct PerfCacheTests {
    static let calendar = PerfData.calendar

    // MARK: V7: the post-match band in a fixed order

    /// The same match days in a set of another size iterate in another order; the totals and the band they give stay
    /// the same to the last bit.
    @Test func postMatchBandDoesNotDependOnTheOrderOfMatchDays() throws {
        let calendar = Self.calendar
        let input = ReadinessInput(now: PerfData.now, wellness: PerfData.wellness,
                                   matches: PlayedMatch.from(sessions: PerfData.lightSummaries, fixtures: [], now: PerfData.now,
                                                             calendar: calendar))
        let context = input.context(calendar: calendar)
        var reordered = Set<Date>(minimumCapacity: 4_096)
        for day in context.matchDays.sorted(by: >) { reordered.insert(day) }
        let other = ReadinessContext(matchDays: reordered, eveningMatchDays: context.eveningMatchDays, illDays: context.illDays)
        try #require(other.matchDays == context.matchDays)
        try #require(Array(other.matchDays) != Array(context.matchDays))
        var checked = 0
        for back in 0..<60 {
            guard let day = calendar.date(byAdding: .day, value: -back, to: calendar.startOfDay(for: PerfData.now)),
                  let offset = context.daysAfterMatch(day, calendar: calendar) else { continue }
            let totals = ReadinessCalculator.postMatchTotals(offset: offset, before: day, entries: input.wellness, context: context,
                                                             calendar: calendar)
            #expect(ReadinessCalculator.postMatchTotals(offset: offset, before: day, entries: input.wellness, context: other,
                                                        calendar: calendar) == totals)
            #expect(RecoveryTrends.checkInBand(day: day, input: input, context: other, calendar: calendar)
                    == RecoveryTrends.checkInBand(day: day, input: input, context: context, calendar: calendar))
            if totals.count >= ReadinessCalculator.postMatchMinMatches { checked += 1 }
        }
        #expect(checked > 3)
    }
}
