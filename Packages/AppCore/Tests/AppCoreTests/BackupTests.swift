@testable import AppCore
import Foundation
import Testing

struct BackupTests {
    /// Whole seconds, so dates survive the JSON round trip exactly.
    let now = Date(timeIntervalSince1970: 1_795_870_800)

    private func contents() -> BackupContents {
        var settings = AppSettings()
        settings.onboardingDone = true
        settings.birthYear = 1992
        settings.club = "TJ Sokol Lipová"
        settings.trainingDays = [3, 5]
        return BackupContents(
            createdAt: now, appVersion: "0.1.0",
            sessions: DemoData.library(now: now),
            settings: settings,
            wellness: DemoData.wellness(now: now),
            morningHRV: DemoData.morningHRV(now: now),
            fixtures: DemoData.fixtures(now: now),
            warmUps: [now.addingTimeInterval(-86_400), now.addingTimeInterval(-3 * 86_400)],
            morningHeartRate: DemoData.morningHeartRate(now: now)
        )
    }

    @Test func aSessionGivesTheSameSummaryBeforeABackupAndAfterTheRestore() throws {
        var record = try #require(DemoData.library(now: now).first { $0.heartRates.count > 20 })
        // The codec keeps 0.1 bpm and 0.01 s; whole numbers make the round trip exact for the readings that stay.
        record.heartRates = record.heartRates.map { HeartRateSample(time: $0.time.rounded(), bpm: $0.bpm.rounded()) }
        // GPS fixes are quantized by the codec too (1e-7 degrees); only the heart-rate figures are under test.
        record.locations = []
        let end = record.heartRates.map(\.time).max() ?? 0
        record.heartRates.append(HeartRateSample(time: end + 1, bpm: 252))
        record.heartRates.append(HeartRateSample(time: end + 2, bpm: 10))
        record.heartRates.append(HeartRateSample(time: end + 3, bpm: 140))
        func summary(_ record: SessionRecord) -> SessionSummary {
            SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                     context: AnalysisContext(currentYear: 2026)))
        }
        let before = summary(record)
        #expect((before.maxHeartRate ?? 0) <= HeartRateProfile.validBpm.upperBound)
        let (restored, _) = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0",
                                                                                          sessions: [record])))
        #expect(summary(try #require(restored.sessions.first)) == before)
    }

    @Test func roundTripKeepsEverything() throws {
        let original = contents()

        let data = try BackupArchive.encode(original)
        let (restored, skipped) = try BackupArchive.decode(data)

        #expect(skipped == 0)
        #expect(restored.createdAt == original.createdAt)
        #expect(restored.appVersion == "0.1.0")
        #expect(restored.settings == original.settings)
        #expect(restored.wellness == original.wellness)
        #expect(restored.morningHRV == original.morningHRV)
        #expect(restored.morningHeartRate == original.morningHeartRate)
        #expect(restored.fixtures == original.fixtures)
        #expect(restored.warmUps == original.warmUps)
        let restoredIDs = restored.sessions.map(\.id)
        let originalIDs = original.sessions.sorted { $0.startDate < $1.startDate }.map(\.id)
        #expect(restoredIDs == originalIDs)
        for (a, b) in zip(restored.sessions, original.sessions.sorted { $0.startDate < $1.startDate }) {
            #expect(a.details == b.details)
            #expect(a.kind == b.kind)
            #expect(a.locations.count == b.locations.count)
            #expect(a.heartRates.count == b.heartRates.count)
        }
    }

    @Test func sessionsEncodedOneByOneGiveTheSameFile() throws {
        let original = contents()
        var sessions = BackupSessions()
        for record in original.sessions.reversed() { sessions.append(try BackupSessions.Item(record)) }
        var rest = original
        rest.sessions = []

        #expect(try BackupArchive.encode(rest, sessions: sessions) == BackupArchive.encode(original))
    }

    @Test func aSessionThatCannotBeReadIsCountedAndLeftOut() throws {
        let record = try #require(contents().sessions.first)
        var sessions = BackupSessions()
        sessions.append(try BackupSessions.Item(record))
        sessions.append(nil)
        let count = sessions.count
        let unreadable = sessions.unreadable
        let data = try BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0"), sessions: sessions)

        #expect(count == 1)
        #expect(unreadable == 1)
        let header = try BackupArchive.summary(data)
        #expect(header.sessionCount == 1)
    }

    @Test func summaryComesFromTheHeader() throws {
        let original = contents()

        let summary = try BackupArchive.summary(BackupArchive.encode(original))

        let starts = original.sessions.map(\.startDate)
        let first = try #require(summary.firstSession)
        let last = try #require(summary.lastSession)
        #expect(summary.sessionCount == original.sessions.count)
        #expect(first == starts.min())
        #expect(last == starts.max())
        #expect(summary.checkInCount == original.wellness.count)
        #expect(summary.fixtureCount == original.fixtures.count)
    }

    @Test func unknownSectionsFromALaterAppAreSkipped() throws {
        var data = try BackupArchive.encode(contents())
        var extra = ByteWriter()
        extra.varint(99)
        extra.bytes(Data("something new".utf8))
        data.append(extra.data)

        let (restored, skipped) = try BackupArchive.decode(data)

        #expect(skipped == 0)
        #expect(restored.sessions.count == contents().sessions.count)
    }

    /// The automatic iCloud copy leaves the pain log out, and with it the date the player agreed to keep one.
    @Test func theCloudCopyCarriesNoTraceOfThePainLog() throws {
        var full = contents()
        full.settings?.painLogConsent = now
        full.painLog = PainLog(entries: [PainEntry(region: .knee, level: 2, onset: .gradual, since: now, recordedAt: now)])

        let cloud = full.withoutPainLog()
        let (restored, _) = try BackupArchive.decode(BackupArchive.encode(cloud))

        #expect(restored.painLog.isEmpty)
        #expect(restored.settings?.painLogConsent == nil)
        #expect(restored.settings?.club == full.settings?.club)
        #expect(restored.sessions.count == full.sessions.count)
    }

    /// A newer version may add a body area: its morning checks are skipped, the rest of the pain log restores.
    @Test func aPainLogWithABodyAreaFromANewerVersionStillRestores() throws {
        let json = #"""
        {"entries":[{"id":"8C1E2D3A-4B5C-4D6E-8F70-819203A4B5C6","region":"knee","level":2,"onset":"gradual","since":1795800000,
        "recordedAt":1795800000,"flags":[],"asked":true}],
        "morningChecks":[{"region":"shoulder","answeredAt":1795870000,"settled":true},
        {"region":"knee","answeredAt":1795870000,"settled":false}]}
        """#
        var data = try BackupArchive.encode(contents())
        var section = ByteWriter()
        section.varint(12)
        section.bytes(Data(json.utf8))
        data.append(section.data)

        let (restored, _) = try BackupArchive.decode(data)

        #expect(restored.painLog.entries.map(\.region) == [.knee])
        #expect(restored.painLog.morningChecks.map(\.region) == [.knee])
    }

    private func appending(_ sections: [(UInt64, String)], to data: Data) -> Data {
        var data = data
        for (tag, json) in sections {
            var w = ByteWriter()
            w.varint(tag)
            w.bytes(Data(json.utf8))
            data.append(w.data)
        }
        return data
    }

    /// A backup from a newer app on an older one: what this version can read comes back, the rest is counted
    /// (the phone then asks for an update and a second restore) instead of failing the whole backup or
    /// dropping a section without a word. Settings and the gym diary read tolerantly: a value or session this
    /// version does not know costs only that value, and is still counted.
    @Test func aNewerAppsEntriesAreSkippedAndCounted() throws {
        let newer = appending([
            (BackupArchive.Tag.activityLog.rawValue,
             #"[{"day":1795800000,"kind":"gymStrength","done":true},{"day":1795810000,"kind":"padel","done":true}]"#),
            (BackupArchive.Tag.settings.rawValue, #"{"onboardingDone":true,"position":"libero"}"#),
            (BackupArchive.Tag.gymLog.rawValue, #"{"sessions":[{"exercise":"somethingNew"}]}"#),
            (BackupArchive.Tag.painLog.rawValue, #"{"entries":[{"region":"knee"}]}"#),
        ], to: try BackupArchive.encode(contents()))

        let reading = try BackupArchive.read(newer)

        #expect(reading.contents.activityLog.map(\.kind) == [.gymStrength])
        #expect(reading.contents.settings?.onboardingDone == true)
        #expect(reading.contents.settings?.position == nil)
        #expect(reading.contents.gymLog.isEmpty)
        #expect(reading.contents.painLog.isEmpty)
        #expect(reading.contents.wellness == contents().wellness)
        #expect(reading.contents.sessions.count == contents().sessions.count)
        #expect(reading.skippedEntries == 4)
        #expect(reading.skippedSessions == 0)
        #expect(try BackupArchive.read(BackupArchive.encode(contents())).skippedEntries == 0)
    }

    @Test func newerFormatAndForeignFilesAreRejected() throws {
        var newer = try BackupArchive.encode(contents())
        newer[newer.startIndex + 4] = 2

        #expect(throws: BackupError.newerVersion(2)) { try BackupArchive.decode(newer) }
        #expect(throws: BackupError.notABackup) { try BackupArchive.decode(Data("hello".utf8)) }
        #expect(throws: BackupError.notABackup) { try BackupArchive.summary(Data()) }
    }

    @Test func truncatedFileFailsAndADamagedSessionIsSkipped() throws {
        let data = try BackupArchive.encode(contents())
        #expect(throws: BinaryFormatError.truncated) { try BackupArchive.decode(data.prefix(data.count - 10)) }

        var damaged = data
        var w = ByteWriter()
        w.varint(2)
        w.bytes(Data([0x46, 0x42, 0x53, 0x31, 0xFF, 0xFF, 0xFF]))
        damaged.append(w.data)
        let (restored, skipped) = try BackupArchive.decode(damaged)
        #expect(skipped == 1)
        #expect(restored.sessions.count == contents().sessions.count)
    }

    private func backup(withPayload payload: Data) throws -> Data {
        var data = try BackupArchive.encode(contents())
        var w = ByteWriter()
        w.varint(2)
        w.bytes(payload)
        data.append(w.data)
        return data
    }

    private func replacing(_ old: String, with new: String, in data: Data) throws -> Data {
        let range = try #require(data.range(of: Data(old.utf8)))
        var result = data
        result.replaceSubrange(range, with: Data(new.utf8))
        return result
    }

    /// A session from a newer app (a schema above this one, an enum value this version lacks) is left out as "update
    /// the app", not reported as damaged; broken JSON stays damage.
    @Test func sessionsOfANewerVersionAreNotCountedAsDamaged() throws {
        var record = try #require(contents().sessions.first)
        record.marks = [SessionMark(time: 1, kind: .goal)]
        let compact = try CompactSessionCodec.encode(record)
        let schema = "\"schemaVersion\":\(SessionRecord.currentSchemaVersion)"
        let newerSchema = try replacing(schema, with: "\"schemaVersion\":\(SessionRecord.currentSchemaVersion + 1)", in: compact)
        let newerMark = try replacing("\"kind\":\"goal\"", with: "\"kind\":\"gxal\"", in: compact)
        let brokenJSON = try replacing(schema, with: "\"schemaVersion\";1", in: compact)

        let reading = try BackupArchive.read(backup(withPayload: newerSchema))
        #expect(reading.skippedEntries == 1)
        #expect(reading.skippedSessions == 0)
        let markReading = try BackupArchive.read(backup(withPayload: newerMark))
        #expect(markReading.skippedEntries == 1)
        #expect(markReading.skippedSessions == 0)
        let damaged = try BackupArchive.read(backup(withPayload: brokenJSON))
        #expect(damaged.skippedEntries == 0)
        #expect(damaged.skippedSessions == 1)
    }

    /// An imported heart rate no analysis counts must not reach the compact codec, where it once stopped the program.
    @Test func backupOfASessionWithAnImportedAbsurdHeartRateEncodes() throws {
        let gpx = """
        <gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1" xmlns:ns3="http://www.garmin.com/xmlschemas/TrackPointExtension/v1"><trk><trkseg>
        <trkpt lat="50" lon="15"><time>2026-11-28T10:00:00Z</time><extensions><ns3:TrackPointExtension><ns3:hr>1e20</ns3:hr></ns3:TrackPointExtension></extensions></trkpt>
        <trkpt lat="50.00003" lon="15"><time>2026-11-28T10:00:01Z</time><extensions><ns3:TrackPointExtension><ns3:hr>130</ns3:hr></ns3:TrackPointExtension></extensions></trkpt>
        </trkseg></trk></gpx>
        """
        let record = try GPX.importSession(Data(gpx.utf8), kind: .training)
        #expect(record.heartRates.map(\.bpm) == [130])
        var backup = contents()
        backup.sessions = [record]
        #expect(try BackupArchive.read(BackupArchive.encode(backup)).contents.sessions.count == 1)
    }

    /// A record that did get an absurd value (an older import, stored as JSON) must not stop the backup: the sample
    /// is left out and the rest of the session is kept.
    @Test func compactEncodingLeavesOutHeartRatesOutsideTheValidRange() throws {
        var record = try #require(contents().sessions.first)
        record.heartRates = [HeartRateSample(time: 0, bpm: 120), HeartRateSample(time: 1, bpm: 1e20),
                             HeartRateSample(time: 2, bpm: .nan), HeartRateSample(time: 3, bpm: 130)]
        let decoded = try CompactSessionCodec.decode(CompactSessionCodec.encode(record))
        #expect(decoded.heartRates == [HeartRateSample(time: 0, bpm: 120), HeartRateSample(time: 3, bpm: 130)])
        #expect(decoded.locations.count == record.locations.count)

        var backup = contents()
        backup.sessions = [record]
        let restored = try BackupArchive.read(BackupArchive.encode(backup)).contents.sessions
        #expect(restored.first?.heartRates.map(\.bpm) == [120, 130])
    }

    @Test func validHeartRatesEncodeAsBefore() throws {
        var record = try #require(contents().sessions.first)
        record.heartRates = [HeartRateSample(time: 0, bpm: 25), HeartRateSample(time: 1, bpm: 249.6)]
        #expect(try CompactSessionCodec.decode(CompactSessionCodec.encode(record)).heartRates == record.heartRates)
    }

    @Test func restoreAddsOnlyWhatThePhoneLacks() throws {
        let backup = contents()
        let onPhone = try #require(backup.sessions.first)
        let calendar = Calendar(identifier: .gregorian)
        let phoneEntry = WellnessEntry(day: calendar.startOfDay(for: try #require(backup.wellness.last).day),
                                       fatigue: 1, sleepQuality: 1, soreness: 1, stress: 1, mood: 1)
        let firstFixture = try #require(backup.fixtures.first)
        let phoneFixture = AppCore.Fixture(id: firstFixture.id, kickoff: now, opponent: "Edited on phone", isHome: true)
        var phoneSettings = AppSettings()
        phoneSettings.onboardingDone = true
        phoneSettings.club = "New club"

        let kept = BackupMerge.merge(backup, existingSessionIDs: [onPhone.id], settings: phoneSettings,
                                     wellness: [phoneEntry], morningHRV: [], fixtures: [phoneFixture],
                                     warmUps: [backup.warmUps[0]], settingsChoice: .keepCurrent, calendar: calendar)

        #expect(kept.newSessions.count == backup.sessions.count - 1)
        #expect(!kept.newSessions.contains { $0.id == onPhone.id })
        #expect(kept.sessionsAlreadyOnPhone == 1)
        #expect(kept.wellness.count == backup.wellness.count)
        let sameDay = kept.wellness.first { calendar.isDate($0.day, inSameDayAs: phoneEntry.day) }
        let keptFatigue = sameDay?.fatigue ?? 0
        #expect(keptFatigue == 1)
        let keptOpponent = kept.fixtures.first { $0.id == phoneFixture.id }?.opponent ?? ""
        #expect(keptOpponent == "Edited on phone")
        #expect(kept.fixtures.count == backup.fixtures.count)
        let backupHRV = backup.morningHRV.sorted { $0.day < $1.day }
        #expect(kept.morningHRV == backupHRV)
        let backupHeartRate = backup.morningHeartRate.sorted { $0.day < $1.day }
        #expect(kept.morningHeartRate == backupHeartRate)
        #expect(kept.warmUps.count == 2)
        #expect(kept.settings.club == "New club")

        let replaced = BackupMerge.merge(backup, existingSessionIDs: [], settings: AppSettings(),
                                         wellness: [], morningHRV: [], fixtures: [], warmUps: [],
                                         settingsChoice: .replace, calendar: calendar)
        #expect(replaced.settings.club == "TJ Sokol Lipová")
        #expect(replaced.settings.onboardingDone)
        #expect(BackupMerge.suggestedSettingsChoice(current: AppSettings()) == .replace)
        #expect(BackupMerge.suggestedSettingsChoice(current: phoneSettings) == .keepCurrent)
    }

    /// Restored sessions keep the pitch they point to, whichever settings are kept; a pitch merged away
    /// on the phone does not come back.
    @Test func restoreKeepsThePitchesOfBothSides() throws {
        let corners = [GeoCoordinate(latitude: 49, longitude: 16), GeoCoordinate(latitude: 49, longitude: 16.001),
                       GeoCoordinate(latitude: 49.001, longitude: 16.001), GeoCoordinate(latitude: 49.001, longitude: 16)]
        let home = PitchCalibration(name: "Home", corners: corners)
        let away = PitchCalibration(name: "Away", corners: corners)
        let duplicate = PitchCalibration(name: "Home again", corners: corners)
        var merged = PitchCalibration(name: "Training", corners: corners)
        merged.mergedIDs = [duplicate.id]
        var backup = contents()
        backup.settings?.pitches = [home, duplicate]
        var phone = AppSettings()
        phone.onboardingDone = true
        phone.pitches = [away, merged]
        let calendar = Calendar(identifier: .gregorian)

        let kept = BackupMerge.merge(backup, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [], fixtures: [],
                                     warmUps: [], settingsChoice: .keepCurrent, calendar: calendar)
        let replaced = BackupMerge.merge(backup, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [], fixtures: [],
                                         warmUps: [], settingsChoice: .replace, calendar: calendar)

        #expect(Set(kept.settings.pitches.map(\.id)) == [away.id, merged.id, home.id])
        #expect(Set(replaced.settings.pitches.map(\.id)) == [home.id, duplicate.id, away.id, merged.id])
    }

    /// Backups leave the approximate body mass out by default: "Use the backup's settings" must not delete the phone's.
    @Test func replacingTheSettingsKeepsThePhonesBodyMassWhenTheBackupHasNone() throws {
        var phone = AppSettings()
        phone.onboardingDone = true
        phone.nutrition.approximateMassKg = 75
        phone.nutrition.approximateMassSetAt = now
        var withoutMass = contents()
        withoutMass.settings = phone.withoutNutritionMassUnlessIncluded()
        withoutMass.settings?.club = "From the backup"
        let (decoded, _) = try BackupArchive.decode(BackupArchive.encode(withoutMass))

        let replaced = BackupMerge.merge(decoded, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [],
                                         fixtures: [], warmUps: [], settingsChoice: .replace)

        #expect(replaced.settings.club == "From the backup")
        #expect(replaced.settings.nutrition.approximateMassKg == 75)
        #expect(replaced.settings.nutrition.approximateMassSetAt == now)

        var included = phone
        included.nutrition.approximateMassKg = 80
        included.nutrition.massInBackups = true
        var withMass = contents()
        withMass.settings = included.withoutNutritionMassUnlessIncluded()
        let fromBackup = BackupMerge.merge(withMass, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [],
                                           fixtures: [], warmUps: [], settingsChoice: .replace)
        #expect(fromBackup.settings.nutrition.approximateMassKg == 80)
    }

    /// Team-led and after-training FIFA 11+ days are history like the warm-ups: both sides, whichever settings win.
    @Test func warmUpHistoryInTheSettingsComesFromBothSides() {
        let day = { (offset: Int) in self.now.addingTimeInterval(Double(offset) * 86_400) }
        var phone = AppSettings()
        phone.onboardingDone = true
        phone.teamWarmUpDays = [day(-1)]
        phone.postTrainingWarmUps = [day(-1), day(-2)]
        var backupSettings = AppSettings()
        backupSettings.teamWarmUpDays = [day(-8), day(-1)]
        backupSettings.postTrainingWarmUps = [day(-9)]
        let backup = BackupContents(createdAt: now, appVersion: "0.1.0", settings: backupSettings)

        for choice in [BackupMerge.SettingsChoice.keepCurrent, .replace] {
            let merged = BackupMerge.merge(backup, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [],
                                           fixtures: [], warmUps: [], settingsChoice: choice).settings
            #expect(merged.teamWarmUpDays == [day(-8), day(-1)], "\(choice)")
            #expect(merged.postTrainingWarmUps == [day(-9), day(-2), day(-1)], "\(choice)")
        }
        let many = (0..<150).map { day(-$0) }
        #expect(BackupMerge.mergeDates(many, [day(-200)]).count == 100)
    }

    @Test func aSeasonOfSessionsStaysSmall() throws {
        var sessions: [SessionRecord] = []
        for i in 0..<120 {
            let kind: SessionKind = i % 4 == 0 ? .match : .training
            let start = now.addingTimeInterval(Double(-i) * 216_000)
            sessions.append(DemoData.session(kind: kind, startDate: start, effort: 6, seed: UInt64(i + 1)))
        }
        let samples = sessions.reduce(0) { $0 + $1.locations.count + $1.heartRates.count }

        let data = try BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0", sessions: sessions))

        // About 6 bytes per GPS fix and less per heart rate sample in the compact codec.
        let bytesPerSample = Double(data.count) / Double(samples)
        #expect(bytesPerSample < 8)
        #expect(data.count < 120 * 120_000)
    }

    @Test func theCommunityIDAndBlocksTravelWithBackupsAndThePhoneWins() throws {
        var backupSettings = AppSettings()
        let backupID = UUID(), blocked = UUID()
        backupSettings.communityPlayerID = backupID
        backupSettings.communityBlocked = [blocked]
        let backup = BackupContents(createdAt: now, appVersion: "0.1.0", settings: backupSettings)
        let (decoded, _) = try BackupArchive.decode(BackupArchive.encode(backup))
        #expect(decoded.settings?.communityPlayerID == backupID)
        #expect(decoded.settings?.communityBlocked == [blocked])

        func merged(phone: AppSettings, _ choice: BackupMerge.SettingsChoice) -> AppSettings {
            BackupMerge.merge(decoded, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [], fixtures: [], warmUps: [],
                              settingsChoice: choice).settings
        }
        for choice in [BackupMerge.SettingsChoice.keepCurrent, .replace] {
            let fresh = merged(phone: AppSettings(), choice)
            #expect(fresh.communityPlayerID == backupID)
            var phone = AppSettings()
            let phoneID = UUID(), phoneBlocked = UUID()
            phone.communityPlayerID = phoneID
            phone.communityBlocked = [phoneBlocked]
            let kept = merged(phone: phone, choice)
            #expect(kept.communityPlayerID == phoneID)
            #expect(kept.communityBlocked == [phoneBlocked, blocked])
        }
        let older = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(older.communityPlayerID == nil)
        #expect(older.communityBlocked.isEmpty)
        #expect(older.communityRetiredIDs.isEmpty)
    }

    /// "Delete everything" retires the ID. A backup made before the deletion has the old ID and the phone has none, so
    /// without the retired list the backup's ID would win and the next opt-in would continue under it.
    @Test func aDeletedCommunityIDDoesNotComeBackFromAnOlderBackup() throws {
        let oldID = UUID()
        var before = AppSettings()
        before.communityPlayerID = oldID
        let (old, _) = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0", settings: before)))

        func merged(_ backup: BackupContents, phone: AppSettings, _ choice: BackupMerge.SettingsChoice) -> AppSettings {
            BackupMerge.merge(backup, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [], fixtures: [], warmUps: [],
                              settingsChoice: choice).settings
        }
        var phone = before
        CommunityIdentity.retire(oldID, in: &phone)
        #expect(phone.communityPlayerID == nil)
        #expect(phone.communityRetiredIDs == [oldID])
        for choice in [BackupMerge.SettingsChoice.keepCurrent, .replace] {
            let restored = merged(old, phone: phone, choice)
            #expect(restored.communityPlayerID == nil, "\(choice)")
            #expect(restored.communityRetiredIDs == [oldID], "\(choice)")

            // A newer backup carries the list, so a reinstalled phone that restores it and then the old one stays clear too.
            let (newer, _) = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0",
                                                                                          settings: restored)))
            let reinstalled = merged(old, phone: merged(newer, phone: AppSettings(), choice), choice)
            #expect(reinstalled.communityPlayerID == nil, "\(choice)")
            #expect(reinstalled.communityRetiredIDs == [oldID], "\(choice)")

            // An ID that was never deleted still comes back.
            var other = AppSettings()
            let otherID = UUID()
            other.communityPlayerID = otherID
            let (live, _) = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0", settings: other)))
            let adopted = merged(live, phone: phone, choice)
            #expect(adopted.communityPlayerID == otherID, "\(choice)")
        }
    }

    /// S1: "Use the backup's settings" neither grants nor withdraws the phone's answer; a phone without one takes the
    /// backup's, and a backup from before the question leaves it to be asked.
    @Test func aRestoreKeepsThePhonesLookupAnswer() {
        var answeredBackup = contents()
        answeredBackup.settings?.answerLookups(allow: true, at: now)
        var phone = AppSettings()
        phone.onboardingDone = true
        phone.answerLookups(allow: false, at: now.addingTimeInterval(60))

        let kept = BackupMerge.merge(answeredBackup, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [],
                                     fixtures: [], warmUps: [], settingsChoice: .replace)
        let keptDate = kept.settings.lookupConsentAnswered ?? .distantPast
        #expect(keptDate == now.addingTimeInterval(60))
        #expect(!kept.settings.automaticWeather && !kept.settings.automaticPitchLookup)

        let fresh = BackupMerge.merge(answeredBackup, existingSessionIDs: [], settings: AppSettings(), wellness: [], morningHRV: [],
                                      fixtures: [], warmUps: [], settingsChoice: .replace)
        let freshDate = fresh.settings.lookupConsentAnswered ?? .distantPast
        #expect(freshDate == now)
        #expect(fresh.settings.weatherGate == .send)

        let old = BackupMerge.merge(contents(), existingSessionIDs: [], settings: AppSettings(), wellness: [], morningHRV: [],
                                    fixtures: [], warmUps: [], settingsChoice: .replace)
        #expect(old.settings.needsLookupAnswer)
    }
}
