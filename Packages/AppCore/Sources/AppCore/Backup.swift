import Foundation

/// Everything a player would lose with the phone: sessions, settings, check-ins, morning HRV and
/// heart rate, fixtures, warm-ups, the week plan's done/skipped log, dismissed half-time suggestions and the card photo.
/// Sleep and resting heart rate live in Apple Health, which has its own backup.
public struct BackupContents: Sendable, Equatable {
    public var createdAt: Date
    public var appVersion: String
    public var sessions: [SessionRecord]
    public var settings: AppSettings?
    public var wellness: [WellnessEntry]
    public var morningHRV: [DailyValue]
    /// Mean heart rate of the strap's morning HRV recordings.
    public var morningHeartRate: [DailyValue]
    public var fixtures: [Fixture]
    public var warmUps: [Date]
    /// Done/skipped extra activities; training plan progress is counted from it.
    public var activityLog: [ActivityLogEntry]
    /// Session ids whose "Half-time at N′?" suggestion the player turned down.
    public var dismissedHalfTimeSplits: [String]
    /// The player card's photo.
    public var playerPhoto: PlayerPhoto?
    /// Scale readings, only when the player asked for them (`BodyComposition.backupReadings`).
    public var bodyReadings: [BodyReading] = []
    /// Health data the player agreed to keep; only in files the player makes (the automatic iCloud copy is
    /// `withoutPainLog()`).
    public var painLog = PainLog()
    /// Jump and sprint test results (numbers only; videos are never kept by the app).
    public var videoTests = VideoTestLog()
    /// The gym diary: sets, weights, ratings and the exercises not to suggest again.
    public var gymLog = GymLog()
    /// The guided runs the watch recorded: numbers, reps, a thin route and heart-rate line.
    public var guidedRuns = GuidedRunLog()

    public init(createdAt: Date, appVersion: String, sessions: [SessionRecord] = [], settings: AppSettings? = nil,
                wellness: [WellnessEntry] = [], morningHRV: [DailyValue] = [], fixtures: [Fixture] = [], warmUps: [Date] = [],
                activityLog: [ActivityLogEntry] = [], dismissedHalfTimeSplits: [String] = [], playerPhoto: PlayerPhoto? = nil,
                morningHeartRate: [DailyValue] = []) {
        self.createdAt = createdAt
        self.appVersion = appVersion
        self.sessions = sessions
        self.settings = settings
        self.wellness = wellness
        self.morningHRV = morningHRV
        self.morningHeartRate = morningHeartRate
        self.fixtures = fixtures
        self.warmUps = warmUps
        self.activityLog = activityLog
        self.dismissedHalfTimeSplits = dismissedHalfTimeSplits
        self.playerPhoto = playerPhoto
    }

    /// For the automatic iCloud copy: the pain log stays on the iPhone (its consent says so), and so does
    /// the date the player agreed to keep one.
    public func withoutPainLog() -> BackupContents {
        var copy = self
        copy.painLog = PainLog()
        copy.settings?.painLogConsent = nil
        return copy
    }
}

/// The sessions of a backup, encoded one at a time as they are read, so only one decoded record is in memory.
public struct BackupSessions: Sendable, Equatable {
    public struct Item: Sendable, Equatable {
        let start: Date
        let payload: Data

        public init(_ record: SessionRecord) throws {
            // Without the raw wrist windows: about 6 MB a match, and a restore refuses a file over 64 MiB.
            var kept = record
            kept.motionWindows = nil
            kept.strongKickWindows = nil
            start = record.startDate
            payload = try CompactSessionCodec.encode(kept)
        }
    }

    private(set) var items: [Item] = []
    /// Stored sessions that could not be read or encoded, so they are not in the backup.
    public private(set) var unreadable = 0

    public init() {}

    public var count: Int { items.count }

    /// `nil`: a session that could not be read.
    public mutating func append(_ item: Item?) {
        if let item {
            items.append(item)
        } else {
            unreadable += 1
        }
    }
}

/// What the restore screen shows before anything is changed; read from the header alone.
public struct BackupSummary: Codable, Sendable, Equatable {
    public var createdAt: Date
    public var appVersion: String
    public var sessionCount: Int
    public var firstSession: Date?
    public var lastSession: Date?
    public var checkInCount: Int
    public var fixtureCount: Int
}

public enum BackupError: Error, Equatable {
    case notABackup
    /// Written by a newer Football Buddy; the player should update the app first.
    case newerVersion(Int)
    case missingHeader
}

/// The `.footballbuddy` file: "FBBK", a format version, then tagged sections
/// (tag, length, payload). Readers skip tags they do not know, so later versions can add
/// sections without breaking older apps; a higher format version means the old sections changed.
/// Sessions use the compact codec of the watch transfer, one section each.
public enum BackupArchive {
    public static let fileExtension = "footballbuddy"
    public static let formatVersion = 1
    static let magic = Data("FBBK".utf8)

    enum Tag: UInt64 {
        case header = 1
        case session = 2
        case settings = 3
        case wellness = 4
        case morningHRV = 5
        case fixtures = 6
        case warmUps = 7
        /// Added later in format version 1: older apps skip these two, older backups lack them.
        case activityLog = 8
        case dismissedHalfTimeSplits = 9
        /// Also added in format version 1; raw bytes, not JSON.
        case playerPhoto = 10
        /// Added later in format version 1.
        case morningHeartRate = 11
        /// Scale readings, written only when the player included them.
        case bodyReadings = 20
        /// Added in format version 1 too; only written when the log has entries.
        case painLog = 12
        /// Camera jump and sprint tests; only written when there are some.
        case videoTests = 30
        /// The gym diary; only written when it has something.
        case gymLog = 31
        /// The guided runs; only written when there are some.
        case guidedRuns = 32
    }

    public static func isBackup(_ data: Data) -> Bool {
        data.prefix(magic.count) == magic
    }

    public static func encode(_ contents: BackupContents) throws -> Data {
        var sessions = BackupSessions()
        for record in contents.sessions { sessions.append(try BackupSessions.Item(record)) }
        return try encode(contents, sessions: sessions)
    }

    /// The same file from sessions encoded beforehand; `contents.sessions` is not read.
    public static func encode(_ contents: BackupContents, sessions: BackupSessions) throws -> Data {
        var w = ByteWriter()
        magic.forEach { w.byte($0) }
        w.varint(UInt64(formatVersion))
        section(.header, try json(summary(of: contents, starts: sessions.items.map(\.start))), to: &w)
        if let settings = contents.settings {
            section(.settings, try json(settings), to: &w)
        }
        section(.wellness, try json(contents.wellness), to: &w)
        section(.morningHRV, try json(contents.morningHRV), to: &w)
        if !contents.morningHeartRate.isEmpty {
            section(.morningHeartRate, try json(contents.morningHeartRate), to: &w)
        }
        section(.fixtures, try json(contents.fixtures), to: &w)
        section(.warmUps, try json(contents.warmUps), to: &w)
        if !contents.activityLog.isEmpty {
            section(.activityLog, try json(contents.activityLog), to: &w)
        }
        if !contents.dismissedHalfTimeSplits.isEmpty {
            section(.dismissedHalfTimeSplits, try json(contents.dismissedHalfTimeSplits), to: &w)
        }
        if let photo = contents.playerPhoto {
            section(.playerPhoto, photo.encoded(), to: &w)
        }
        if !contents.bodyReadings.isEmpty {
            section(.bodyReadings, try json(contents.bodyReadings), to: &w)
        }
        if !contents.painLog.isEmpty {
            section(.painLog, try json(contents.painLog), to: &w)
        }
        if !contents.videoTests.isEmpty {
            section(.videoTests, try json(contents.videoTests), to: &w)
        }
        if !contents.gymLog.isEmpty {
            section(.gymLog, try json(contents.gymLog), to: &w)
        }
        if !contents.guidedRuns.isEmpty {
            section(.guidedRuns, try json(contents.guidedRuns), to: &w)
        }
        for item in sessions.items.sorted(by: { $0.start < $1.start }) {
            section(.session, item.payload, to: &w)
        }
        return w.data
    }

    /// The header only, for the "N sessions from DATE" preview.
    public static func summary(_ data: Data) throws -> BackupSummary {
        var r = try reader(data)
        while !r.isAtEnd {
            let tag = try r.varint()
            let payload = try r.bytes()
            if tag == Tag.header.rawValue {
                return try decodeJSON(BackupSummary.self, payload)
            }
        }
        throw BackupError.missingHeader
    }

    /// The pain log section alone (S7: the restore screen asks for the agreement before the log comes back): empty when
    /// the backup has none or this version cannot read it. No other section is decoded.
    public static func painLog(_ data: Data) throws -> PainLog {
        var r = try reader(data)
        while !r.isAtEnd {
            let tag = try r.varint()
            let payload = try r.bytes()
            if tag == Tag.painLog.rawValue { return (try? decodeJSON(PainLog.self, payload)) ?? PainLog() }
        }
        return PainLog()
    }

    /// What reading a backup found.
    public struct Reading: Sendable, Equatable {
        public var contents: BackupContents
        /// Sessions that no longer decode.
        public var skippedSessions: Int
        /// List entries, sessions with a newer schema or a value this version does not know, and sections that are not lists (settings, pain log, gym diary, camera tests, photo), this
        /// version cannot read: usually written by a newer app. Restoring again after an update adds them, because
        /// a restore only adds what the phone lacks.
        public var skippedEntries: Int
    }

    public static func decode(_ data: Data) throws -> (contents: BackupContents, skippedSessions: Int) {
        let reading = try read(data)
        return (reading.contents, reading.skippedSessions)
    }

    /// A session written by a newer version: a schema above this one, or a value of an enum this version lacks (a decode
    /// error although the metadata is valid JSON). Broken bytes or broken JSON are damage.
    static func isFromNewerVersion(_ error: Error, payload: Data) -> Bool {
        if case SessionCodecError.unsupportedSchema = error { return true }
        guard error is DecodingError else { return false }
        var r = ByteReader(payload.dropFirst(CompactSessionCodec.magic.count))
        guard let meta = try? r.bytes() else { return false }
        return (try? JSONSerialization.jsonObject(with: meta)) != nil
    }

    /// A session that no longer decodes is skipped and counted, so one damaged recording does not cost the player
    /// the rest of the backup; the same for an entry or a section a newer version wrote in a shape this one does
    /// not know. Only a damaged file or a missing header fails the whole backup.
    public static func read(_ data: Data) throws -> Reading {
        var r = try reader(data)
        var header: BackupSummary?
        var contents = BackupContents(createdAt: Date(timeIntervalSince1970: 0), appVersion: "")
        var skipped = 0
        var skippedEntries = 0
        func list<T: Decodable>(_ type: T.Type, _ payload: Data) -> [T] {
            guard let items = try? decodeJSON([Lenient<T>].self, payload) else {
                skippedEntries += 1
                return []
            }
            let values = items.compactMap(\.value)
            skippedEntries += items.count - values.count
            return values
        }
        func section<T: Decodable>(_ type: T.Type, _ payload: Data) -> T? {
            let counter = DroppedCounter()
            guard let value = try? decodeJSON(type, payload, counter: counter) else {
                skippedEntries += 1
                return nil
            }
            skippedEntries += counter.count
            return value
        }
        while !r.isAtEnd {
            let tag = try r.varint()
            let payload = try r.bytes()
            switch Tag(rawValue: tag) {
            case .header: header = try decodeJSON(BackupSummary.self, payload)
            case .session:
                do {
                    contents.sessions.append(try CompactSessionCodec.decode(payload))
                } catch where isFromNewerVersion(error, payload: payload) {
                    skippedEntries += 1
                } catch {
                    skipped += 1
                }
            case .settings: contents.settings = section(AppSettings.self, payload)
            case .wellness: contents.wellness = list(WellnessEntry.self, payload)
            case .morningHRV: contents.morningHRV = list(DailyValue.self, payload)
            case .morningHeartRate: contents.morningHeartRate = list(DailyValue.self, payload)
            case .fixtures: contents.fixtures = list(Fixture.self, payload)
            case .warmUps: contents.warmUps = list(Date.self, payload)
            case .activityLog: contents.activityLog = list(ActivityLogEntry.self, payload)
            case .dismissedHalfTimeSplits: contents.dismissedHalfTimeSplits = list(String.self, payload)
            case .playerPhoto:
                contents.playerPhoto = PlayerPhoto.decode(payload)
                if contents.playerPhoto == nil { skippedEntries += 1 }
            case .bodyReadings: contents.bodyReadings = list(BodyReading.self, payload)
            case .painLog: contents.painLog = section(PainLog.self, payload) ?? PainLog()
            case .videoTests: contents.videoTests = section(VideoTestLog.self, payload) ?? VideoTestLog()
            case .gymLog: contents.gymLog = section(GymLog.self, payload) ?? GymLog()
            case .guidedRuns: contents.guidedRuns = section(GuidedRunLog.self, payload) ?? GuidedRunLog()
            case nil: continue
            }
        }
        guard let header else { throw BackupError.missingHeader }
        contents.createdAt = header.createdAt
        contents.appVersion = header.appVersion
        return Reading(contents: contents, skippedSessions: skipped, skippedEntries: skippedEntries)
    }

    private static func summary(of contents: BackupContents, starts: [Date]) -> BackupSummary {
        BackupSummary(
            createdAt: contents.createdAt, appVersion: contents.appVersion, sessionCount: starts.count,
            firstSession: starts.min(), lastSession: starts.max(),
            checkInCount: contents.wellness.count, fixtureCount: contents.fixtures.count
        )
    }

    private static func reader(_ data: Data) throws -> ByteReader {
        guard isBackup(data) else { throw BackupError.notABackup }
        var r = ByteReader(data.dropFirst(magic.count))
        let version = try r.varint()
        guard version <= UInt64(formatVersion) else { throw BackupError.newerVersion(Int(clamping: version)) }
        return r
    }

    private static func section(_ tag: Tag, _ payload: Data, to w: inout ByteWriter) {
        w.varint(tag.rawValue)
        w.bytes(payload)
    }

    private static func json<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(value)
    }

    private static func decodeJSON<T: Decodable>(_ type: T.Type, _ data: Data) throws -> T {
        try decodeJSON(type, data, counter: nil)
    }

    private static func decodeJSON<T: Decodable>(_ type: T.Type, _ data: Data, counter: DroppedCounter?) throws -> T {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        if let counter { decoder.userInfo[.droppedCounter] = counter }
        return try decoder.decode(type, from: data)
    }
}

/// Restoring adds what the phone does not have yet; anything already on the phone wins,
/// because it may carry details entered after the backup was made.
public enum BackupMerge {
    public enum SettingsChoice: Sendable, Equatable {
        case keepCurrent
        case replace
    }

    public struct Result: Sendable, Equatable {
        public var newSessions: [SessionRecord]
        public var sessionsAlreadyOnPhone: Int
        public var settings: AppSettings
        public var wellness: [WellnessEntry]
        public var morningHRV: [DailyValue]
        public var morningHeartRate: [DailyValue]
        public var fixtures: [Fixture]
        public var warmUps: [Date]
        public var activityLog: [ActivityLogEntry]
        public var dismissedHalfTimeSplits: [String]
        /// The phone's photo wins; the backup's comes in only when the phone has none.
        public var playerPhoto: PlayerPhoto?
    }

    /// A phone that has not been set up yet takes the backup's settings by default.
    public static func suggestedSettingsChoice(current: AppSettings) -> SettingsChoice {
        current.onboardingDone ? .keepCurrent : .replace
    }

    public static func merge(_ backup: BackupContents, existingSessionIDs: Set<UUID>, settings: AppSettings,
                             wellness: [WellnessEntry], morningHRV: [DailyValue], fixtures: [Fixture], warmUps: [Date],
                             activityLog: [ActivityLogEntry] = [], dismissedHalfTimeSplits: [String] = [],
                             playerPhoto: PlayerPhoto? = nil, morningHeartRate: [DailyValue] = [],
                             settingsChoice: SettingsChoice, calendar: Calendar = Calendar(identifier: .gregorian),
                             now: Date = Date()) -> Result {
        var seen = existingSessionIDs
        var newSessions: [SessionRecord] = []
        for record in backup.sessions where seen.insert(record.id).inserted {
            newSessions.append(record)
        }
        let duplicates = backup.sessions.count - newSessions.count

        func byDay<T>(_ phone: [T], _ restored: [T], day: (T) -> Date) -> [T] {
            var days = Set(phone.map { calendar.storedDay(day($0)) })
            var merged = phone
            for item in restored where days.insert(calendar.storedDay(day(item))).inserted {
                merged.append(item)
            }
            return merged.sorted { day($0) < day($1) }
        }

        var fixtureIDs = Set(fixtures.map(\.id))
        let mergedFixtures = (fixtures + backup.fixtures.filter { fixtureIDs.insert($0.id).inserted })
            .sorted { $0.kickoff < $1.kickoff }

        var warmUpSeconds = Set(warmUps.map { Int($0.timeIntervalSince1970) })
        let mergedWarmUps = (warmUps + backup.warmUps.filter { warmUpSeconds.insert(Int($0.timeIntervalSince1970)).inserted })
            .sorted()
            .suffix(200)

        var mergedSettings = settings
        if settingsChoice == .replace, let restored = backup.settings {
            mergedSettings = restored
            mergedSettings.onboardingDone = true
            // The pain log's agreement is this iPhone's (S7): the backup's settings neither drop it nor bring an old one back;
            // a restore asks for it again (`BackupMerge.painRestoreNeedsConsent`).
            mergedSettings.painLogConsent = settings.painLogConsent
            // A backup from before home strength, or without a picked area, keeps the phone's picks.
            if !restored.homeStrength.isOn { mergedSettings.homeStrength = settings.homeStrength }
            // A backup leaves the approximate body mass out unless the player included it, so a backup without one
            // says nothing about the phone's.
            if restored.nutrition.approximateMassKg == nil {
                mergedSettings.nutrition.approximateMassKg = settings.nutrition.approximateMassKg
                mergedSettings.nutrition.approximateMassSetAt = settings.nutrition.approximateMassSetAt
                mergedSettings.nutrition.massInBackups = settings.nutrition.massInBackups
            }
            // The answer to "Weather and pitch lookup" given on this phone wins with its two switches: a restore neither
            // grants nor withdraws it. A phone without an answer takes the backup's (none in a backup from before S1).
            if settings.lookupConsentAnswered != nil {
                mergedSettings.lookupConsentAnswered = settings.lookupConsentAnswered
                mergedSettings.automaticWeather = settings.automaticWeather
                mergedSettings.automaticPitchLookup = settings.automaticPitchLookup
            }
        }
        // Kick data: what this phone's player said wins, whichever settings are kept; a phone without an answer takes the
        // backup's, so an explicit "off" is not lost with a new phone.
        mergedSettings.kickDataChoice = settings.kickDataChoice ?? backup.settings?.kickDataChoice
        mergedSettings.kickNoticeAnswered = settings.kickNoticeAnswered ?? backup.settings?.kickNoticeAnswered
        mergedSettings.kickPlayerNumber = settings.kickPlayerNumber ?? backup.settings?.kickPlayerNumber
        // My runs: the phone's, with the backup's added, whichever settings are kept.
        mergedSettings.myRuns = MyRunLibrary.restored(phone: settings.myRuns, backup: backup.settings?.myRuns ?? MyRunLibrary(), now: now)
        // FIFA 11+ history kept in the settings, like the warm-ups it annotates: both sides, whichever settings are kept.
        mergedSettings.teamWarmUpDays = mergeDates(settings.teamWarmUpDays, backup.settings?.teamWarmUpDays)
        mergedSettings.postTrainingWarmUps = mergeDates(settings.postTrainingWarmUps, backup.settings?.postTrainingWarmUps)
        mergedSettings.splitWarmUpParts = mergeDates(settings.splitWarmUpParts, backup.settings?.splitWarmUpParts)
        mergedSettings.achievementDates = mergeAchievementDates(settings.achievementDates, backup.settings?.achievementDates)
        mergedSettings.achievementLedger = AchievementLedger.merge(settings.achievementLedger, backup.settings?.achievementLedger)
        // The player's own season goals: both sides, the kept settings' line wins for a half-season both have.
        mergedSettings.seasonGoals = SeasonGoals.merge(mergedSettings.seasonGoals, settingsChoice == .replace ? settings.seasonGoals
            : backup.settings?.seasonGoals ?? [])
        // The phone's community ID wins, because its profile publishes under it; a phone without one
        // takes the backup's, so the player's shared records stay theirs after a reinstall. Never one the player deleted:
        // a backup made before the deletion still holds it.
        let retired = settings.communityRetiredIDs.union(backup.settings?.communityRetiredIDs ?? [])
        mergedSettings.communityRetiredIDs = retired
        mergedSettings.communityPlayerID = settings.communityPlayerID
            ?? backup.settings?.communityPlayerID.flatMap { retired.contains($0) ? nil : $0 }
        mergedSettings.communityBlocked = settings.communityBlocked.union(backup.settings?.communityBlocked ?? [])
        // Sessions of both sides point to their pitches: the kept settings' pitches win, the other side adds the rest.
        let otherPitches = settingsChoice == .replace && backup.settings != nil ? settings.pitches : backup.settings?.pitches ?? []
        let keptPitches = mergedSettings.pitches
        mergedSettings.pitches += otherPitches.filter { pitch in !keptPitches.contains { $0.answers(to: pitch.id) } }

        return Result(
            newSessions: newSessions,
            sessionsAlreadyOnPhone: duplicates,
            settings: mergedSettings,
            wellness: byDay(wellness, backup.wellness, day: \.day),
            morningHRV: byDay(morningHRV, backup.morningHRV, day: \.day),
            morningHeartRate: byDay(morningHeartRate, backup.morningHeartRate, day: \.day),
            fixtures: mergedFixtures,
            warmUps: Array(mergedWarmUps),
            activityLog: mergeActivityLog(phone: activityLog, other: backup.activityLog, calendar: calendar),
            dismissedHalfTimeSplits: Array(Set(dismissedHalfTimeSplits).union(backup.dismissedHalfTimeSplits)).sorted(),
            playerPhoto: playerPhoto ?? backup.playerPhoto
        )
    }

    /// One entry per activity, library workout, gym session and day; the phone's entry wins over the other list's.
    /// Also merges the old UserDefaults log into the SwiftData store.
    public static func mergeActivityLog(phone: [ActivityLogEntry], other: [ActivityLogEntry],
                                        calendar: Calendar = Calendar(identifier: .gregorian)) -> [ActivityLogEntry] {
        struct Key: Hashable {
            let day: Date
            let kind: ActivityKind
            let workout: WorkoutID?
            let mobility: MobilitySetID?
            let gym: UUID?
            let healthRun: UUID?
            let home: [BodyRegion]?
        }
        func key(_ entry: ActivityLogEntry) -> Key {
            Key(day: calendar.startOfDay(for: entry.day(in: calendar)), kind: entry.kind, workout: entry.workout, mobility: entry.mobility?.set,
                gym: entry.gym?.session, healthRun: entry.healthRun, home: entry.home?.areas)
        }
        let onPhone = Set(phone.map(key))
        // A workout done twice in a day on purpose (`GuidedResult.adding(again:)`) comes back as two, a copy of an entry once.
        struct Moment: Hashable {
            let key: Key
            let second: Int
        }
        var seen = Set<Moment>()
        var merged = phone
        for entry in other where !onPhone.contains(key(entry)) {
            let second = entry.workout == nil ? 0 : Int(entry.day.timeIntervalSince1970)
            if seen.insert(Moment(key: key(entry), second: second)).inserted { merged.append(entry) }
        }
        return merged.sorted { $0.day < $1.day }
    }

    /// Both sides' dates, each second once, the latest 100 (the cap the app keeps).
    static func mergeDates(_ phone: [Date], _ backup: [Date]?) -> [Date] {
        guard let backup else { return phone }
        var seconds = Set(phone.map { Int($0.timeIntervalSince1970) })
        let merged = phone + backup.filter { seconds.insert(Int($0.timeIntervalSince1970)).inserted }
        return Array(merged.sorted().suffix(100))
    }

    /// Unlocks survive whichever settings are kept: the earliest date of a badge, the latest record.
    static func mergeAchievementDates(_ phone: [String: Date]?, _ backup: [String: Date]?) -> [String: Date]? {
        guard let backup else { return phone }
        var merged = phone ?? [:]
        for (key, date) in backup {
            guard let existing = merged[key] else {
                merged[key] = date
                continue
            }
            let isRecord = AchievementKind(rawValue: key)?.category == .personalBest
            merged[key] = isRecord ? max(existing, date) : min(existing, date)
        }
        return merged
    }
}
