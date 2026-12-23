import Foundation
import Testing
@testable import AppCore

@Suite struct KickFolderTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000) // 2027-01-15 08:00 UTC
    private let id = UUID(uuidString: "1A2B3C4D-0000-0000-0000-000000000000")!
    private let window = MotionWindow(start: 1, sampleRate: 800, accelerations: [(x: 1, y: 2, z: 3)])

    private func record() -> SessionRecord {
        var record = SessionRecord(id: id, kind: .match, startDate: start)
        record.motionWindows = [window]
        return record
    }

    @Test func theNameIsStable() {
        #expect(KickFolder.fileName(player: 123456, start: start, id: id) == "kick-123456-20270115-0800-1a2b3c4d.json")
    }

    @Test func aSessionWithWristMotionBecomesAFileOfItsOwn() throws {
        let made = try KickFolder.file(for: record(), player: 123456)
        let file = try #require(made)
        let export = try JSONDecoder().decode(KickDataExport.self, from: file.data)
        #expect(export.player == 123456)
        #expect(export.sessions.count == 1)
        #expect(export.sessions.first?.windows == [window])
        #expect(export.recordings.isEmpty)
    }

    @Test func kickTimesWithoutWindowsAreNotSent() throws {
        var restored = record()
        restored.motionWindows = nil
        restored.strongKicks = [2]
        let file = try KickFolder.file(for: restored, player: 123456)
        #expect(file == nil)
    }

    @Test func theLedgerWritesEachItemOnce() {
        let items = [KickFolderItem(.session(id)), KickFolderItem(.recording("a.json")), KickFolderItem(.session(UUID()))]
        var state = KickFolderState(bookmark: Data([1]), folderName: "Kicks")
        #expect(state.waiting(items) == items)
        state.failed = true
        state.markWritten(items[0], at: start)
        state.markEmpty(items[1])
        #expect(state.waiting(items) == [items[2]])
        #expect(state.sent == 1)
        #expect(state.lastWritten == start)
        #expect(!state.failed)
        state.forget(items[0])
        state.forget(items[1])
        #expect(state.waiting(items) == items)
        #expect(state.sent == 0)
    }

    @Test func theStateSurvivesSaving() throws {
        var state = KickFolderState(bookmark: Data([1, 2]), folderName: "Kicks")
        state.markWritten(KickFolderItem(.session(id)), at: start)
        state.markEmpty(KickFolderItem(.recording("a.json")))
        let back = try JSONDecoder().decode(KickFolderState.self, from: JSONEncoder().encode(state))
        #expect(back == state)
    }

    @Test func theFolderIsNotInABackup() throws {
        let data = try BackupArchive.encode(BackupContents(createdAt: start, appVersion: "1", settings: AppSettings()))
        #expect(!String(decoding: data, as: UTF8.self).contains("bookmark"))
    }
}
