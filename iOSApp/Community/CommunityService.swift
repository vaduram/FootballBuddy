import AppCore
import CloudKit
import Foundation

enum CommunityAvailability: Equatable {
    case ready
    /// The CloudKit container needs the paid Apple Developer Program and the iCloud entitlement.
    case needsICloud
}

enum CommunityError: Error, Equatable {
    case needsICloud
    case follow(FollowError)
}

/// Where shared profiles, weekly stats and follow requests live. Demo and tests use the in-memory
/// store; the CloudKit one stays switched off until the app has the iCloud entitlement.
@MainActor
protocol CommunityService: AnyObject {
    var availability: CommunityAvailability { get }
    func publish(_ profile: PlayerShareProfile) async throws
    func publish(_ weeks: [SharedWeekStats]) async throws
    /// Everyone who appears in the competition `groupKey`, with their weeks since `since`.
    func group(_ groupKey: String, since: Date) async throws -> (profiles: [PlayerShareProfile], weeks: [SharedWeekStats])
    /// Everyone who appears in any competition, with their weeks since `since`: only for medians,
    /// which the caller computes and keeps instead of the players (`LeagueLevels.competitions`).
    func competitions(since: Date) async throws -> (profiles: [PlayerShareProfile], weeks: [SharedWeekStats])
    func search(_ query: String, excluding me: UUID) async throws -> [PlayerShareProfile]
    func profiles(_ ids: [UUID]) async throws -> [PlayerShareProfile]
    func weeks(of player: UUID, since: Date) async throws -> [SharedWeekStats]
    func graph(for player: UUID) async throws -> FollowGraph
    func save(_ graph: FollowGraph) async throws
    /// Removes the player's profile, weeks, requests and follows.
    func deleteAll(for player: UUID) async throws
}

@MainActor
final class InMemoryCommunityService: CommunityService {
    private var profilesByID: [UUID: PlayerShareProfile] = [:]
    private var weeksByPlayer: [UUID: [SharedWeekStats]] = [:]
    private var sharedGraph = FollowGraph()

    var availability: CommunityAvailability { .ready }

    init(profiles: [PlayerShareProfile] = [], weeks: [SharedWeekStats] = [], graph: FollowGraph = FollowGraph()) {
        for p in profiles { profilesByID[p.id] = p }
        for w in weeks { weeksByPlayer[w.playerID, default: []].append(w) }
        sharedGraph = graph
    }

    func publish(_ profile: PlayerShareProfile) async throws { profilesByID[profile.id] = profile }

    func publish(_ weeks: [SharedWeekStats]) async throws {
        for week in weeks {
            var list = weeksByPlayer[week.playerID, default: []]
            list.removeAll { $0.weekStart == week.weekStart }
            list.append(week)
            weeksByPlayer[week.playerID] = list
        }
    }

    func group(_ groupKey: String, since: Date) async throws -> (profiles: [PlayerShareProfile], weeks: [SharedWeekStats]) {
        let members = profilesByID.values.filter { $0.groupKey == groupKey && $0.sharing.appearInCompetition }
        let weeks = members.flatMap { weeksByPlayer[$0.id, default: []] }.filter { $0.weekStart >= since }
        return (members.sorted { $0.handle < $1.handle }, weeks)
    }

    func competitions(since: Date) async throws -> (profiles: [PlayerShareProfile], weeks: [SharedWeekStats]) {
        let members = profilesByID.values.filter { $0.groupKey != nil && $0.sharing.appearInCompetition }
        return (Array(members), members.flatMap { weeksByPlayer[$0.id, default: []] }.filter { $0.weekStart >= since })
    }

    func search(_ query: String, excluding me: UUID) async throws -> [PlayerShareProfile] {
        CommunityDirectory.search(query, in: Array(profilesByID.values), excluding: me)
    }

    func profiles(_ ids: [UUID]) async throws -> [PlayerShareProfile] { ids.compactMap { profilesByID[$0] } }

    func weeks(of player: UUID, since: Date) async throws -> [SharedWeekStats] {
        weeksByPlayer[player, default: []].filter { $0.weekStart >= since }.sorted { $0.weekStart < $1.weekStart }
    }

    func graph(for player: UUID) async throws -> FollowGraph { sharedGraph }

    func save(_ graph: FollowGraph) async throws { sharedGraph = graph }

    func deleteAll(for player: UUID) async throws {
        profilesByID[player] = nil
        weeksByPlayer[player] = nil
        sharedGraph.forget(player)
    }
}

/// CloudKit public database, off until `isEnabled` is set together with the iCloud entitlement
/// (docs/COMMUNITY.md). Touching `CKContainer` without the entitlement crashes, so every call
/// checks the switch first.
@MainActor
final class CloudKitCommunityService: CommunityService {
    static let isEnabled = false
    static let containerID = "iCloud.com.martin.footballbuddy"

    enum RecordType {
        static let player = "Player"
        static let week = "WeekStats"
        static let request = "FollowRequest"
    }

    var availability: CommunityAvailability {
        Self.isEnabled && FileManager.default.ubiquityIdentityToken != nil ? .ready : .needsICloud
    }

    private var database: CKDatabase {
        get throws {
            guard availability == .ready else { throw CommunityError.needsICloud }
            return CKContainer(identifier: Self.containerID).publicCloudDatabase
        }
    }

    func publish(_ profile: PlayerShareProfile) async throws {
        let record = CKRecord(recordType: RecordType.player, recordID: CKRecord.ID(recordName: profile.id.uuidString))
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
        _ = try await database.modifyRecords(saving: [record], deleting: [], savePolicy: .allKeys)
    }

    func publish(_ weeks: [SharedWeekStats]) async throws {
        let records = weeks.map { week -> CKRecord in
            let name = "\(week.playerID.uuidString)-\(Int(week.weekStart.timeIntervalSince1970))"
            let record = CKRecord(recordType: RecordType.week, recordID: CKRecord.ID(recordName: name))
            record["playerID"] = week.playerID.uuidString as CKRecordValue
            record["weekStart"] = week.weekStart as CKRecordValue
            record["minutes"] = week.minutes as CKRecordValue
            record["distance"] = week.distanceMeters as CKRecordValue
            record["highSpeed"] = week.highSpeedMeters as CKRecordValue
            record["sprints"] = week.sprints as CKRecordValue
            record["topSpeed"] = week.topSpeed as CKRecordValue
            record["accelerations"] = week.accelerations as CKRecordValue
            record["sessions"] = week.sessions as CKRecordValue
            record["matches"] = week.matches as CKRecordValue
            if let match = week.matchTotals {
                record["matchMinutes"] = match.minutes as CKRecordValue
                record["matchDistance"] = match.distanceMeters as CKRecordValue
                record["matchHighSpeed"] = match.highSpeedMeters as CKRecordValue
                record["matchSprints"] = match.sprints as CKRecordValue
                record["matchAccelerations"] = match.accelerations as CKRecordValue
                record["matchTopSpeed"] = match.topSpeed as CKRecordValue
            }
            return record
        }
        _ = try await database.modifyRecords(saving: records, deleting: [], savePolicy: .allKeys)
    }

    func group(_ groupKey: String, since: Date) async throws -> (profiles: [PlayerShareProfile], weeks: [SharedWeekStats]) {
        let query = CKQuery(recordType: RecordType.player,
                            predicate: NSPredicate(format: "groupKey == %@ AND inCompetition == 1", groupKey))
        let profiles = try await records(query).compactMap(Self.profile)
        var weeks: [SharedWeekStats] = []
        for profile in profiles { weeks += try await self.weeks(of: profile.id, since: since) }
        return (profiles, weeks)
    }

    /// One query per player: fine while few share; with many players this wants per-competition
    /// aggregate records instead (docs/COMMUNITY.md).
    func competitions(since: Date) async throws -> (profiles: [PlayerShareProfile], weeks: [SharedWeekStats]) {
        let query = CKQuery(recordType: RecordType.player, predicate: NSPredicate(format: "inCompetition == 1"))
        let profiles = try await records(query).compactMap(Self.profile).filter { $0.groupKey != nil }
        var weeks: [SharedWeekStats] = []
        for profile in profiles { weeks += try await self.weeks(of: profile.id, since: since) }
        return (profiles, weeks)
    }

    func search(_ query: String, excluding me: UUID) async throws -> [PlayerShareProfile] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        let predicate = trimmed.uppercased().hasPrefix("FB-")
            ? NSPredicate(format: "shortID == %@ AND acceptsFollowers == 1", trimmed.uppercased())
            : NSPredicate(format: "handleKey BEGINSWITH %@ AND acceptsFollowers == 1",
                          (trimmed.hasPrefix("#") ? trimmed : "#" + trimmed).lowercased())
        return try await records(CKQuery(recordType: RecordType.player, predicate: predicate))
            .compactMap(Self.profile).filter { $0.id != me }
    }

    func profiles(_ ids: [UUID]) async throws -> [PlayerShareProfile] {
        let results = try await database.records(for: ids.map { CKRecord.ID(recordName: $0.uuidString) })
        return results.values.compactMap { try? $0.get() }.compactMap(Self.profile)
    }

    func weeks(of player: UUID, since: Date) async throws -> [SharedWeekStats] {
        let query = CKQuery(recordType: RecordType.week,
                            predicate: NSPredicate(format: "playerID == %@ AND weekStart >= %@", player.uuidString, since as NSDate))
        return try await records(query).compactMap(Self.week)
    }

    /// Requests are records created by the requester; an answer is a status the target writes on
    /// a copy it owns (public records are writable only by their creator), see docs/COMMUNITY.md.
    func graph(for player: UUID) async throws -> FollowGraph {
        let mine = NSPredicate(format: "from == %@ OR to == %@", player.uuidString, player.uuidString)
        let requests = try await records(CKQuery(recordType: RecordType.request, predicate: mine)).compactMap(Self.request)
        return FollowGraph(requests: requests)
    }

    func save(_ graph: FollowGraph) async throws {
        let records = graph.requests.map { request -> CKRecord in
            let record = CKRecord(recordType: RecordType.request, recordID: CKRecord.ID(recordName: request.id.uuidString))
            record["from"] = request.from.uuidString as CKRecordValue
            record["to"] = request.to.uuidString as CKRecordValue
            record["date"] = request.date as CKRecordValue
            record["status"] = request.status.rawValue as CKRecordValue
            return record
        }
        _ = try await database.modifyRecords(saving: records, deleting: [], savePolicy: .changedKeys)
    }

    func deleteAll(for player: UUID) async throws {
        var ids = [CKRecord.ID(recordName: player.uuidString)]
        let weekQuery = CKQuery(recordType: RecordType.week, predicate: NSPredicate(format: "playerID == %@", player.uuidString))
        ids += try await records(weekQuery).map(\.recordID)
        let requestQuery = CKQuery(recordType: RecordType.request, predicate: NSPredicate(format: "from == %@", player.uuidString))
        ids += try await records(requestQuery).map(\.recordID)
        _ = try await database.modifyRecords(saving: [], deleting: ids)
    }

    private func records(_ query: CKQuery) async throws -> [CKRecord] {
        let (results, _) = try await database.records(matching: query)
        return results.compactMap { try? $0.1.get() }
    }

    private static func profile(_ record: CKRecord) -> PlayerShareProfile? {
        guard let id = UUID(uuidString: record.recordID.recordName), let handle = record["handle"] as? String else { return nil }
        let text = { (key: String) -> String? in (record[key] as? String).flatMap { $0.isEmpty ? nil : $0 } }
        return PlayerShareProfile(
            id: id, handle: handle, country: text("country"), competition: text("competition"), club: text("club"),
            position: text("position").flatMap(PlayingPosition.init(rawValue:)),
            sharing: SharingOptions(appearInCompetition: (record["inCompetition"] as? Int) == 1,
                                    acceptFollowRequests: (record["acceptsFollowers"] as? Int) == 1))
    }

    private static func week(_ record: CKRecord) -> SharedWeekStats? {
        guard let player = (record["playerID"] as? String).flatMap(UUID.init(uuidString:)),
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

    private static func request(_ record: CKRecord) -> FollowRequest? {
        guard let id = UUID(uuidString: record.recordID.recordName),
              let from = (record["from"] as? String).flatMap(UUID.init(uuidString:)),
              let to = (record["to"] as? String).flatMap(UUID.init(uuidString:)),
              let status = (record["status"] as? String).flatMap(FollowStatus.init(rawValue:)) else { return nil }
        return FollowRequest(id: id, from: from, to: to, date: record["date"] as? Date ?? Date(), status: status)
    }
}
