@testable import AppCore
import Foundation
import Testing

struct AuditFollowupTests {
    let now = Date(timeIntervalSince1970: 1_795_870_800)
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func day(_ offset: Int) -> Date { now.addingTimeInterval(TimeInterval(offset) * 86_400) }

    private var log: [ActivityLogEntry] {
        [ActivityLogEntry(day: day(-3), kind: .gymStrength, done: true), ActivityLogEntry(day: day(-1), kind: .swimming, done: false)]
    }

    // MARK: Backup sections

    @Test func activityLogAndDismissedSplitsSurviveABackup() throws {
        let original = BackupContents(createdAt: now, appVersion: "0.2.0", activityLog: log,
                                      dismissedHalfTimeSplits: ["A", "B"])
        let (restored, _) = try BackupArchive.decode(BackupArchive.encode(original))
        #expect(restored.activityLog == log)
        #expect(restored.dismissedHalfTimeSplits == ["A", "B"])
    }

    @Test func aBackupWithoutTheNewSectionsStillRestores() throws {
        // What an app from before these sections writes: no tag 8 or 9.
        let older = try BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0", warmUps: [day(-2)]))
        #expect(!containsTag(8, in: older) && !containsTag(9, in: older))
        let (restored, skipped) = try BackupArchive.decode(older)
        #expect(skipped == 0)
        #expect(restored.activityLog.isEmpty)
        #expect(restored.dismissedHalfTimeSplits.isEmpty)
        #expect(restored.warmUps == [day(-2)])
    }

    @Test func newSectionsAreTagsAnOlderAppSkips() throws {
        let data = try BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.2.0", activityLog: log,
                                                           dismissedHalfTimeSplits: ["A"]))
        #expect(containsTag(8, in: data) && containsTag(9, in: data))
        #expect(data[BackupArchive.magic.count] == UInt8(BackupArchive.formatVersion))
    }

    @Test func restoreMergesTheLogAndKeepsThePhonesEntry() {
        let phone = [ActivityLogEntry(day: day(-1), kind: .swimming, done: true)]
        let backup = BackupContents(createdAt: now, appVersion: "0.2.0", activityLog: log, dismissedHalfTimeSplits: ["B", "C"])
        let result = BackupMerge.merge(backup, existingSessionIDs: [], settings: AppSettings(), wellness: [], morningHRV: [],
                                       fixtures: [], warmUps: [], activityLog: phone, dismissedHalfTimeSplits: ["A", "B"],
                                       settingsChoice: .keepCurrent, calendar: calendar)
        #expect(result.activityLog.count == 2)
        let swimming = result.activityLog.first { $0.kind == .swimming }
        #expect(swimming?.done == true)
        #expect(result.dismissedHalfTimeSplits == ["A", "B", "C"])
    }

    @Test func migrationAddsTheOldLogWithoutDuplicates() {
        let store = [ActivityLogEntry(day: day(-3).addingTimeInterval(3600), kind: .gymStrength, done: false)]
        let merged = BackupMerge.mergeActivityLog(phone: store, other: log, calendar: calendar)
        #expect(merged.count == 2)
        #expect(merged.first { $0.kind == .gymStrength }?.done == false)
        #expect(merged.map(\.day) == merged.map(\.day).sorted())
    }

    private func containsTag(_ tag: UInt64, in data: Data) -> Bool {
        var r = ByteReader(data.dropFirst(BackupArchive.magic.count))
        _ = try? r.varint()
        while !r.isAtEnd {
            guard let t = try? r.varint(), (try? r.bytes()) != nil else { return false }
            if t == tag { return true }
        }
        return false
    }

    // MARK: Details sheet

    private var corners: [GeoCoordinate] {
        [GeoCoordinate(latitude: 49, longitude: 17), GeoCoordinate(latitude: 49, longitude: 17.001),
         GeoCoordinate(latitude: 49.001, longitude: 17.001), GeoCoordinate(latitude: 49.001, longitude: 17)]
    }

    @Test func savingDetailsKeepsAPitchFoundMeanwhile() {
        let original = SessionDetails(name: "Training")
        var edited = original
        edited.name = "Tuesday training"
        edited.effort = 7
        var current = original
        let found = PitchCalibration(name: "Home ground", corners: corners, source: .openStreetMap)
        current.pitchOverride = found
        current.opponent = "FK Dubina"

        let saved = SessionDetailsEdit.apply(original: original, edited: edited, to: current)

        #expect(saved.name == "Tuesday training")
        #expect(saved.effort == 7)
        #expect(saved.pitchOverride == found)
        #expect(saved.opponent == "FK Dubina")
    }

    @Test func pickingAPitchInTheSheetReplacesTheOutline() {
        let original = SessionDetails(name: "Match", pitchOverride: PitchCalibration(name: "Map", corners: corners))
        var edited = original
        let saved = UUID()
        edited.pitchID = saved
        edited.pitchOverride = nil
        var current = original
        current.notes = "from the diary"

        let result = SessionDetailsEdit.apply(original: original, edited: edited, to: current)

        #expect(result.pitchID == saved)
        #expect(result.pitchOverride == nil)
        #expect(result.notes == "from the diary")
    }

    // MARK: Pending efforts

    @Test func theNewestRatingPerSessionWaits() {
        let id = UUID()
        let first = PendingEffort(sessionID: id, effort: 5, start: now, end: now, isFitnessTest: false, addedAt: now)
        var second = first
        second.effort = 8
        let list = PendingEfforts.adding(second, to: PendingEfforts.adding(first, to: []))
        #expect(list.count == 1)
        #expect(list.first?.effort == 8)
    }

    @Test func savedAndRefusedLeaveRetriesCount() {
        let a = PendingEffort(sessionID: UUID(), effort: 5, start: now, end: now, isFitnessTest: true, addedAt: now)
        let b = PendingEffort(sessionID: UUID(), effort: 6, start: now, end: now, isFitnessTest: false, addedAt: now)
        var list = [a, b]
        list = PendingEfforts.after(.retry, for: a.sessionID, in: list, now: now)
        #expect(list.first { $0.sessionID == a.sessionID }?.attempts == 1)
        list = PendingEfforts.after(.refused, for: b.sessionID, in: list, now: now)
        #expect(list.map(\.sessionID) == [a.sessionID])
        list = PendingEfforts.after(.saved, for: a.sessionID, in: list, now: now)
        #expect(list.isEmpty)
    }

    @Test func aRatingQueuedDuringTheWriteIsNotRemovedWithTheOldOne() {
        let id = UUID()
        let old = PendingEffort(sessionID: id, effort: 6, start: now, end: now, isFitnessTest: false, addedAt: now)
        var newer = old
        newer.effort = 8
        newer.addedAt = now.addingTimeInterval(30)
        let list = PendingEfforts.adding(newer, to: [old])

        let after = PendingEfforts.after(.saved, tried: old, in: list, now: now)

        #expect(after == [newer])
        #expect(PendingEfforts.queued(since: [old], in: after) == [newer])
        #expect(PendingEfforts.after(.saved, tried: newer, in: after, now: now).isEmpty)
        #expect(PendingEfforts.queued(since: [newer], in: after).isEmpty)
    }

    @Test func aRatingStopsWaitingAfterFiveTriesOrTwoWeeks() {
        var item = PendingEffort(sessionID: UUID(), effort: 5, start: now, end: now, isFitnessTest: false,
                                 attempts: PendingEfforts.maxAttempts - 1, addedAt: now)
        #expect(PendingEfforts.after(.retry, for: item.sessionID, in: [item], now: now).isEmpty)
        item.attempts = 0
        #expect(PendingEfforts.pruned([item], now: now.addingTimeInterval(13 * 86_400)).count == 1)
        #expect(PendingEfforts.pruned([item], now: now.addingTimeInterval(15 * 86_400)).isEmpty)
    }
}
