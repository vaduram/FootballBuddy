import AppCore
import CloudKit
import CryptoKit
import Foundation

/// CloudKit public database, used only in builds made with `scripts/testflight.sh --community`
/// (docs/COMMUNITY.md). Touching `CKContainer` without the iCloud entitlement crashes, so every call checks
/// the switch first. Records: `Player`, `WeekStats` (the comparison), `FriendWeeks` (encrypted), `FollowRequest`
/// (the asking player's), `FollowAnswer` (the asked player's) and `Report`; each player writes only records their
/// account created. Schema: `cloudkit/schema.ckdb`.
final class CloudKitCommunityService: CommunityService {
    static let isEnabled = Bundle.main.object(forInfoDictionaryKey: "FootballBuddyCommunity") as? String == "YES"
    static let containerID = "iCloud.app.footballbuddy.player"
    /// Apple's general guideline per operation (`CKError.Code.limitExceeded`).
    static let batchLimit = 400

    enum RecordType {
        static let player = "Player"
        static let week = "WeekStats"
        static let friendWeeks = "FriendWeeks"
        static let report = "Report"
        static let request = "FollowRequest"
        static let answer = "FollowAnswer"
    }

    var availability: CommunityAvailability { Self.isEnabled ? .ready : .notConfigured }

    /// The account status, not `ubiquityIdentityToken`: that one says whether iCloud Drive is on.
    func checkAvailability() async -> CommunityAvailability {
        guard Self.isEnabled else { return .notConfigured }
        switch try? await CKContainer(identifier: Self.containerID).accountStatus() {
        case .noAccount, .restricted: return .notSignedIn
        default: return .ready
        }
    }

    private func cloud<T>(_ work: (CKDatabase) async throws -> T) async throws -> T {
        switch await checkAvailability() {
        case .notConfigured: throw CommunityError.notConfigured
        case .notSignedIn: throw CommunityError.notSignedIn
        case .ready: break
        }
        do {
            return try await work(CKContainer(identifier: Self.containerID).publicCloudDatabase)
        } catch let error as CKError {
            throw Self.mapped(error)
        }
    }

    static func mapped(_ error: CKError) -> Error {
        switch error.code {
        case .notAuthenticated: return CommunityError.notSignedIn
        case .permissionFailure: return CommunityError.notOwner
        case .requestRateLimited, .zoneBusy, .serviceUnavailable: return CommunityError.rateLimited(retryAfter: error.retryAfterSeconds)
        default: return error
        }
    }

    // MARK: Writes

    func publish(_ profile: PlayerShareProfile) async throws {
        try await cloud { db in
            let key = try FriendKeychain.key().publicKey.rawRepresentation
            try await self.save([Self.record(profile, friendKey: key)], in: db)
        }
    }

    func publish(_ weeks: [SharedWeekStats], for profile: PlayerShareProfile) async throws {
        try await cloud { db in
            guard profile.isInCompetitionComparison else {
                let left = try await self.records(RecordType.week, NSPredicate(format: "playerID == %@", profile.id.uuidString), in: db)
                return try await self.delete(try await self.mine(left).map(\.recordID), in: db)
            }
            try await self.save(weeks.map { Self.record($0, groupKey: profile.groupKey) }, in: db, skippingForeign: true)
        }
    }

    func shareWithFriends(_ weeks: [SharedWeekStats], from profile: PlayerShareProfile, followers: [UUID]) async throws {
        try await cloud { db in
            let friends = try await self.fetch(followers.map { CKRecord.ID(recordName: $0.uuidString) }, in: db)
            let sealed = try FriendSeal.seal(FriendWeeks(weeks: weeks).encoded(), from: profile.id,
                                             for: friends.compactMap { $0["friendKey"] as? Data })
            guard !sealed.keys.isEmpty else { return try await self.delete([Self.friendWeeksID(profile.id)], in: db) }
            let record = CKRecord(recordType: RecordType.friendWeeks, recordID: Self.friendWeeksID(profile.id))
            record["schema"] = CommunityRecords.schemaVersion as CKRecordValue
            record["playerID"] = profile.id.uuidString as CKRecordValue
            record["box"] = sealed.box as CKRecordValue
            record["keys"] = sealed.keys as CKRecordValue
            try await self.save([record], in: db, skippingForeign: true)
        }
    }

    func report(_ report: PlayerReport) async throws {
        let record = CKRecord(recordType: RecordType.report, recordID: CKRecord.ID(recordName: report.id.uuidString))
        record["schema"] = CommunityRecords.schemaVersion as CKRecordValue
        record["by"] = report.by.uuidString as CKRecordValue
        record["about"] = report.about.uuidString as CKRecordValue
        record["reason"] = report.reason.rawValue as CKRecordValue
        record["date"] = report.date as CKRecordValue
        try await cloud { db in try await self.save([record], in: db) }
    }

    func send(_ request: FollowRequest) async throws {
        try await cloud { db in try await self.save([Self.record(request)], in: db) }
    }

    func withdraw(_ request: FollowRequest) async throws {
        try await cloud { db in try await self.delete([CKRecord.ID(recordName: request.id.uuidString)], in: db) }
    }

    func answer(_ request: FollowRequest, accept: Bool) async throws {
        let answer = FollowAnswer(request: request.id, by: request.to, accepted: accept, date: Date())
        try await cloud { db in try await self.save([Self.record(answer)], in: db) }
    }

    func deleteAll(for player: UUID) async throws {
        try await cloud { db in
            let me = player.uuidString
            var found = try await self.fetch([CKRecord.ID(recordName: me), Self.friendWeeksID(player)], in: db)
            found += try await self.records(RecordType.week, NSPredicate(format: "playerID == %@", me), in: db)
            found += try await self.records(RecordType.request, NSPredicate(format: "from == %@", me), in: db)
            found += try await self.records(RecordType.answer, NSPredicate(format: "by == %@", me), in: db)
            // Records others made with this player's ID are theirs to delete.
            try await self.delete(try await self.mine(found).map(\.recordID), in: db)
            FriendKeychain.delete()
        }
    }

    private func mine(_ records: [CKRecord]) async throws -> [CKRecord] {
        guard !records.isEmpty else { return [] }
        let account = try await CKContainer(identifier: Self.containerID).userRecordID().recordName
        return records.filter { record in
            record.creatorUserRecordID.map { [account, CKCurrentUserDefaultName].contains($0.recordName) } ?? false
        }
    }

    // MARK: Reads

    func competition(_ groupKey: String, since: Date) async throws -> CompetitionPlayers {
        try await cloud { db in
            let playerRecords = try await self.records(RecordType.player,
                                                       NSPredicate(format: "groupKey == %@ AND inCompetition == 1", groupKey), in: db)
            let weekRecords = try await self.records(RecordType.week,
                                                     NSPredicate(format: "groupKey == %@ AND weekStart >= %@", groupKey, CommunityRecords.queryStart(for: since) as NSDate), in: db)
            let players = Self.owned(playerRecords, Self.readProfile)
            return CompetitionPlayers(profiles: players.map(\.value).sorted { $0.handle < $1.handle },
                                      weeks: CommunityRecords.verifiedWeeks(Self.owned(weekRecords, Self.readWeek), players: players))
        }
    }

    /// Every sharing player's weeks in two paged queries. With many players a job should write one
    /// summary record per competition instead (docs/COMMUNITY.md); this method then reads those.
    func competitionMedians(since: Date) async throws -> [CompetitionMedians] {
        try await cloud { db in
            let playerRecords = try await self.records(RecordType.player, NSPredicate(format: "inCompetition == 1"), in: db)
            let weekRecords = try await self.records(RecordType.week,
                                                     NSPredicate(format: "weekStart >= %@ AND groupKey != %@", CommunityRecords.queryStart(for: since) as NSDate, ""), in: db)
            let players = Self.owned(playerRecords, Self.readProfile)
            return LeagueLevels.competitions(profiles: players.map(\.value),
                                             weeks: CommunityRecords.verifiedWeeks(Self.owned(weekRecords, Self.readWeek), players: players),
                                             since: since)
        }
    }

    func search(_ query: String, excluding me: UUID) async throws -> [PlayerShareProfile] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        let predicate = trimmed.uppercased().hasPrefix("FB-")
            ? NSPredicate(format: "shortID == %@ AND acceptsFollowers == 1", trimmed.uppercased())
            : NSPredicate(format: "handleKey BEGINSWITH %@ AND acceptsFollowers == 1",
                          (trimmed.hasPrefix("#") ? trimmed : "#" + trimmed).lowercased())
        return try await cloud { db in
            try await self.records(RecordType.player, predicate, in: db).compactMap(Self.readProfile).filter { $0.id != me }
        }
    }

    func profiles(_ ids: [UUID]) async throws -> [PlayerShareProfile] {
        try await cloud { db in
            try await self.fetch(ids.map { CKRecord.ID(recordName: $0.uuidString) }, in: db).compactMap(Self.readProfile)
        }
    }

    func friendWeeks(of players: [UUID], for me: UUID, since: Date) async throws -> [SharedWeekStats] {
        try await cloud { db in
            let key = try FriendKeychain.key()
            let owners = Self.owned(try await self.fetch(players.map { CKRecord.ID(recordName: $0.uuidString) }, in: db), Self.readProfile)
            let weeks = try await self.fetch(players.map(Self.friendWeeksID), in: db).flatMap { record in
                Self.readFriendWeeks(record, with: key).map { OwnedRecord($0, creator: record.creatorUserRecordID?.recordName) }
            }
            return CommunityRecords.verifiedWeeks(weeks, players: owners).filter { $0.weekStart >= since }.sorted { $0.weekStart < $1.weekStart }
        }
    }

    func follows(of player: UUID, blocking: Set<UUID>) async throws -> FollowState {
        try await cloud { db in
            let me = player.uuidString
            // CloudKit predicates have no OR (CKQuery): one query per direction.
            var requestRecords = try await self.records(RecordType.request, NSPredicate(format: "from == %@", me), in: db)
            requestRecords += try await self.records(RecordType.request, NSPredicate(format: "to == %@", me), in: db)
            let requests = Self.owned(requestRecords, Self.readRequest)
            let named = Set(requests.flatMap { [$0.value.from, $0.value.to] }).union([player])
            let players = Self.owned(try await self.fetch(named.map { CKRecord.ID(recordName: $0.uuidString) }, in: db), Self.readProfile)
            // By name as well as by query: an index may not list an answer saved a moment ago, and a follower who was just
            // approved would miss their weeks.
            var answerRecords = try await self.fetch(requests.map { Self.answerID($0.value.id) }, in: db)
            answerRecords += try await self.records(RecordType.answer, NSPredicate(format: "by == %@", me), in: db)
            let assembly = FollowRecords.assemble(for: player, requests: requests, answers: Self.owned(answerRecords, Self.readAnswer),
                                                  players: players, blocking: blocking)
            let stale = assembly.staleRequests.map { CKRecord.ID(recordName: $0.uuidString) } + assembly.staleAnswers.map(Self.answerID)
            if !stale.isEmpty { try? await self.delete(stale, in: db) }
            return assembly.state
        }
    }

    // MARK: CloudKit calls

    /// Follows the cursor: a query returns its matches in batches.
    private func records(_ type: String, _ predicate: NSPredicate, in db: CKDatabase) async throws -> [CKRecord] {
        var page = try await db.records(matching: CKQuery(recordType: type, predicate: predicate))
        var found = page.matchResults.compactMap { try? $0.1.get() }
        while let cursor = page.queryCursor {
            page = try await db.records(continuingMatchFrom: cursor)
            found += page.matchResults.compactMap { try? $0.1.get() }
        }
        return found
    }

    /// The records that exist: `unknownItem` means deleted, any other failure fails the call.
    private func fetch(_ ids: [CKRecord.ID], in db: CKDatabase) async throws -> [CKRecord] {
        var found: [CKRecord] = []
        for chunk in ids.chunked(Self.batchLimit) {
            for result in try await db.records(for: chunk).values {
                switch result {
                case .success(let record): found.append(record)
                case .failure(let error as CKError) where error.code == .unknownItem: continue
                case .failure(let error): throw error
                }
            }
        }
        return found
    }

    /// The public database reports each record's result on its own, so every one is checked. `skippingForeign`: a record
    /// that someone else created first (`permissionFailure`) is left, and the others are still saved; any other failure
    /// is thrown after all chunks were tried.
    private func save(_ records: [CKRecord], in db: CKDatabase, skippingForeign: Bool = false) async throws {
        var failure: Error?
        for chunk in records.chunked(Self.batchLimit) {
            let results = try await db.modifyRecords(saving: chunk, deleting: [], savePolicy: .allKeys, atomically: false)
            for case .failure(let error) in results.saveResults.values {
                if skippingForeign, (error as? CKError)?.code == .permissionFailure { continue }
                failure = failure ?? error
            }
        }
        if let failure { throw failure }
    }

    private func delete(_ ids: [CKRecord.ID], in db: CKDatabase) async throws {
        for chunk in ids.chunked(Self.batchLimit) {
            let results = try await db.modifyRecords(saving: [], deleting: chunk, savePolicy: .allKeys, atomically: false)
            for case .failure(let error) in results.deleteResults.values where (error as? CKError)?.code != .unknownItem {
                throw error
            }
        }
    }

    // MARK: Records

    private static func owned<T: Sendable>(_ records: [CKRecord], _ read: (CKRecord) -> T?) -> [OwnedRecord<T>] {
        records.compactMap { record in read(record).map { OwnedRecord($0, creator: record.creatorUserRecordID?.recordName) } }
    }

    /// Records of a newer schema are skipped: their fields may mean something else.
    private static func readable(_ record: CKRecord, _ type: String) -> Bool {
        record.recordType == type && (record["schema"] as? Int ?? 1) <= CommunityRecords.schemaVersion
    }

    static func answerID(_ request: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: "answer-" + request.uuidString)
    }

    static func friendWeeksID(_ player: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: "friends-" + player.uuidString)
    }

    private static func readFriendWeeks(_ record: CKRecord, with key: Curve25519.KeyAgreement.PrivateKey) -> [SharedWeekStats] {
        guard readable(record, RecordType.friendWeeks), let owner = (record["playerID"] as? String).flatMap(UUID.init(uuidString:)),
              let box = record["box"] as? Data, let keys = record["keys"] as? [Data],
              let content = FriendSeal.open(FriendSeal.Sealed(box: box, keys: keys), from: owner, with: key) else { return [] }
        return FriendWeeks.decoded(content)?.weeks ?? []
    }

    static func record(_ profile: PlayerShareProfile, friendKey: Data) -> CKRecord {
        let record = CKRecord(recordType: RecordType.player, recordID: CKRecord.ID(recordName: profile.id.uuidString))
        record["schema"] = CommunityRecords.schemaVersion as CKRecordValue
        record["handle"] = profile.handle as CKRecordValue
        record["handleKey"] = profile.handle.lowercased() as CKRecordValue
        record["shortID"] = profile.shortID as CKRecordValue
        record["groupKey"] = (profile.groupKey ?? "") as CKRecordValue
        record["country"] = (profile.country ?? "") as CKRecordValue
        record["competition"] = (profile.competition ?? "") as CKRecordValue
        record["club"] = (profile.club ?? "") as CKRecordValue
        record["position"] = (profile.position?.rawValue ?? "") as CKRecordValue
        record["inCompetition"] = (profile.sharing.appearInCompetition ? 1 : 0) as CKRecordValue
        record["acceptsFollowers"] = (profile.sharing.acceptFollowRequests ? 1 : 0) as CKRecordValue
        record["friendKey"] = friendKey as CKRecordValue
        return record
    }

    static func record(_ week: SharedWeekStats, groupKey: String?) -> CKRecord {
        let record = CKRecord(recordType: RecordType.week, recordID: CKRecord.ID(recordName: CommunityRecords.recordName(week)))
        // `.allKeys` saves only the keys a record sets, so a field without a value is set to nil to clear it
        // (`SharedWeekStats.recordFields`).
        for field in week.recordFields(groupKey: groupKey) {
            record[field.key] = field.value?.cloudValue
        }
        return record
    }

    static func record(_ request: FollowRequest) -> CKRecord {
        let record = CKRecord(recordType: RecordType.request, recordID: CKRecord.ID(recordName: request.id.uuidString))
        record["schema"] = CommunityRecords.schemaVersion as CKRecordValue
        record["from"] = request.from.uuidString as CKRecordValue
        record["to"] = request.to.uuidString as CKRecordValue
        record["date"] = request.date as CKRecordValue
        return record
    }

    static func record(_ answer: FollowAnswer) -> CKRecord {
        let record = CKRecord(recordType: RecordType.answer, recordID: answerID(answer.request))
        record["schema"] = CommunityRecords.schemaVersion as CKRecordValue
        record["request"] = answer.request.uuidString as CKRecordValue
        record["by"] = answer.by.uuidString as CKRecordValue
        record["accepted"] = (answer.accepted ? 1 : 0) as CKRecordValue
        record["date"] = answer.date as CKRecordValue
        return record
    }

    static func readProfile(_ record: CKRecord) -> PlayerShareProfile? {
        guard readable(record, RecordType.player), let id = UUID(uuidString: record.recordID.recordName),
              let handle = record["handle"] as? String else { return nil }
        let text = { (key: String) -> String? in (record[key] as? String).flatMap { $0.isEmpty ? nil : $0 } }
        return PlayerShareProfile(
            id: id, handle: handle, country: text("country"), competition: text("competition"), club: text("club"),
            position: text("position").flatMap(PlayingPosition.init(rawValue:)),
            sharing: SharingOptions(appearInCompetition: (record["inCompetition"] as? Int) == 1,
                                    acceptFollowRequests: (record["acceptsFollowers"] as? Int) == 1))
    }

    static func readWeek(_ record: CKRecord) -> SharedWeekStats? {
        guard readable(record, RecordType.week), let player = (record["playerID"] as? String).flatMap(UUID.init(uuidString:)),
              let start = record["weekStart"] as? Date else { return nil }
        return SharedWeekStats(
            playerID: player, weekStart: start, minutes: record["minutes"] as? Double ?? 0,
            distanceMeters: record["distance"] as? Double ?? 0, highSpeedMeters: record["highSpeed"] as? Double ?? 0,
            sprints: record["sprints"] as? Int ?? 0, topSpeed: record["topSpeed"] as? Double ?? 0,
            accelerations: record["accelerations"] as? Int ?? 0, sessions: record["sessions"] as? Int ?? 0,
            matches: record["matches"] as? Int ?? 0,
            matchTotals: (record["matchMinutes"] as? Double).map { minutes in
                SharedMatchTotals(minutes: minutes, distanceMeters: record["matchDistance"] as? Double ?? 0,
                                  highSpeedMeters: record["matchHighSpeed"] as? Double ?? 0,
                                  sprints: record["matchSprints"] as? Int ?? 0,
                                  accelerations: record["matchAccelerations"] as? Int ?? 0,
                                  topSpeed: record["matchTopSpeed"] as? Double ?? 0)
            })
    }

    static func readRequest(_ record: CKRecord) -> FollowRequest? {
        guard readable(record, RecordType.request), let id = UUID(uuidString: record.recordID.recordName),
              let from = (record["from"] as? String).flatMap(UUID.init(uuidString:)),
              let to = (record["to"] as? String).flatMap(UUID.init(uuidString:)) else { return nil }
        return FollowRequest(id: id, from: from, to: to, date: record["date"] as? Date ?? Date())
    }

    static func readAnswer(_ record: CKRecord) -> FollowAnswer? {
        guard readable(record, RecordType.answer), let request = (record["request"] as? String).flatMap(UUID.init(uuidString:)),
              let by = (record["by"] as? String).flatMap(UUID.init(uuidString:)) else { return nil }
        return FollowAnswer(request: request, by: by, accepted: (record["accepted"] as? Int) == 1, date: record["date"] as? Date ?? Date())
    }
}

private extension Array {
    func chunked(_ size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0 + size, count)]) }
    }
}

private extension CommunityRecordField.Value {
    var cloudValue: CKRecordValue {
        switch self {
        case .int(let value): return value as CKRecordValue
        case .double(let value): return value as CKRecordValue
        case .string(let value): return value as CKRecordValue
        case .date(let value): return value as CKRecordValue
        }
    }
}
