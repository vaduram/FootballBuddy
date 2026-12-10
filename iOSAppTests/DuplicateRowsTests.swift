import AppCore
import Foundation
import SwiftData
import Testing

/// A sync can deliver two rows for one check-in, daily value or fixture; the stores keep the newest, and saving removes the
/// others (`PersistenceTests.duplicateRowsFromSyncCollapseToTheNewest` has the sessions).
@Suite(.serialized)
struct DuplicateRowsTests {
    private let day = Date(timeIntervalSince1970: 1_795_824_000)
    private let stamp = Date(timeIntervalSince1970: 1_795_870_800)

    private func context() throws -> ModelContext {
        let context = ModelContext(try Persistence.makeContainer(inMemory: true))
        context.autosaveEnabled = false
        return context
    }

    private func entry(fatigue: Int) -> WellnessEntry {
        WellnessEntry(day: day, fatigue: fatigue, sleepQuality: 3, soreness: 3, stress: 3, mood: 3)
    }

    private func wellnessRow(_ entry: WellnessEntry, updated: Date) throws -> WellnessEntity {
        let row = WellnessEntity(day: entry.day)
        row.payload = try PayloadCoding.encode(entry)
        row.updatedAt = updated
        return row
    }

    @Test func twoCheckInRowsOfOneDayCollapseToTheNewest() throws {
        let context = try context()
        let store = SwiftDataStateStore(context: context)
        context.insert(try wellnessRow(entry(fatigue: 2), updated: stamp))
        context.insert(try wellnessRow(entry(fatigue: 5), updated: stamp.addingTimeInterval(60)))
        try context.save()

        #expect(store.loadWellness().map(\.fatigue) == [5])

        store.saveWellness(store.loadWellness())
        #expect(try context.fetch(FetchDescriptor<WellnessEntity>()).count == 1)
    }

    /// Equal `updatedAt`: either row may win, but the day is read once and saving leaves one row.
    @Test func twoCheckInRowsWithTheSameTimestampStillGiveOneEntry() throws {
        let context = try context()
        let store = SwiftDataStateStore(context: context)
        context.insert(try wellnessRow(entry(fatigue: 2), updated: stamp))
        context.insert(try wellnessRow(entry(fatigue: 5), updated: stamp))
        try context.save()

        let loaded = store.loadWellness()
        #expect(loaded.count == 1)
        #expect([2, 5].contains(loaded.first?.fatigue))

        store.saveWellness(loaded)
        #expect(try context.fetch(FetchDescriptor<WellnessEntity>()).count == 1)
    }

    @Test func twoDailyValuesOfOneDayCollapseToTheNewestAndStayInTheirSeries() throws {
        let context = try context()
        let store = SwiftDataStateStore(context: context)
        for (series, value, updated) in [(SwiftDataStateStore.morningHRVSeries, 40.0, stamp),
                                         (SwiftDataStateStore.morningHRVSeries, 55.0, stamp.addingTimeInterval(60)),
                                         (SwiftDataStateStore.morningHeartRateSeries, 51.0, stamp)] {
            let row = DailyValueEntity(series: series, day: day)
            row.value = value
            row.updatedAt = updated
            context.insert(row)
        }
        try context.save()

        #expect(store.loadMorningHRV().map(\.value) == [55])
        #expect(store.loadMorningHeartRate().map(\.value) == [51])

        store.saveMorningHRV(store.loadMorningHRV())
        #expect(try context.fetch(FetchDescriptor<DailyValueEntity>()).count == 2)
    }

    @Test func twoFixtureRowsWithOneIDCollapseToTheNewest() throws {
        let context = try context()
        let store = SwiftDataStateStore(context: context)
        for (opponent, updated) in [("FK Dubina", stamp), ("SK Olšany", stamp.addingTimeInterval(60))] {
            let fixture = AppCore.Fixture(id: "match-1", kickoff: day, opponent: opponent, isHome: true)
            let row = FixtureEntity(fixtureID: fixture.id)
            row.payload = try PayloadCoding.encode(fixture)
            row.kickoff = fixture.kickoff
            row.updatedAt = updated
            context.insert(row)
        }
        try context.save()

        #expect(store.loadFixtures().map(\.opponent) == ["SK Olšany"])

        store.saveFixtures(store.loadFixtures())
        #expect(try context.fetch(FetchDescriptor<FixtureEntity>()).count == 1)
    }
}
