import AppCore
import Foundation
import SwiftData
import Testing

struct PainLogStoreTests {
    private let now = Date(timeIntervalSince1970: 1_795_870_800)

    @Test func roundTripAndDeleteLeaveNothingBehind() {
        let store = PainLogStore(inMemory: true)
        var log = PainLog()
        log.add(PainEntry(region: .knee, level: 3, onset: .gradual, since: now, recordedAt: now, note: "after the tackle",
                          flags: [.numbness], asked: true), now: now, calendar: .current)
        log.recordMorningCheck(region: .knee, settled: true, now: now.addingTimeInterval(86_400), calendar: .current)

        store.save(log)
        #expect(store.load() == log)
        #expect(store.rowCount == 1)

        store.save(PainLog())
        #expect(store.load().isEmpty)
        #expect(store.rowCount == 0)
    }

    /// Health data stays on this iPhone: the pain log is not a model of the store that may sync.
    @Test func thePainLogIsNotInTheMainSchema() {
        let names = PersistenceSchema.models.map { String(describing: $0) }
        #expect(!names.contains(String(describing: PainLogEntity.self)))
    }
}
