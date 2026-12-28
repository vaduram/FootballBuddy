import Foundation

/// A shared community backend in memory with the rules of CloudKit's public database: everyone reads,
/// only a record's creator changes or deletes it. Each `InMemoryCommunityService` on it is one
/// signed-in account. For demo mode and tests.
public actor InMemoryCommunityStore {
    struct StoredWeek: Sendable {
        var week: SharedWeekStats
        var groupKey: String?
    }

    /// CloudKit keeps these encrypted for the readers; here the store itself checks who asks.
    struct FriendBox: Sendable {
        var weeks: [SharedWeekStats]
        var readers: Set<UUID>
    }

    private var players: [UUID: OwnedRecord<PlayerShareProfile>] = [:]
    /// By the sharing player.
    private var boxes: [UUID: OwnedRecord<FriendBox>] = [:]
    private(set) var reports: [PlayerReport] = []
    private var weeks: [String: OwnedRecord<StoredWeek>] = [:]
    private var requests: [UUID: OwnedRecord<FollowRequest>] = [:]
    /// By request ID.
    private var answers: [UUID: OwnedRecord<FollowAnswer>] = [:]

    /// The account a seeded player's records belong to.
    public static func account(for player: UUID) -> String { "player-" + player.uuidString }

    /// Every profile is its own account. Requests come from the asking player's account; accepted and
    /// declined ones get an answer from the asked player's. Weeks are in the comparison and, for accepted followers, shared with friends.
    public init(profiles: [PlayerShareProfile] = [], weeks: [SharedWeekStats] = [], graph: FollowGraph = FollowGraph()) {
        var groupKeys: [UUID: String] = [:]
        for profile in profiles {
            players[profile.id] = OwnedRecord(profile, creator: Self.account(for: profile.id))
            groupKeys[profile.id] = profile.groupKey
        }
        for week in weeks {
            self.weeks[Self.key(week)] = OwnedRecord(StoredWeek(week: week, groupKey: groupKeys[week.playerID]),
                                                     creator: Self.account(for: week.playerID))
        }
        for request in graph.requests {
            var asked = request
            asked.status = .pending
            requests[request.id] = OwnedRecord(asked, creator: Self.account(for: request.from))
            if request.status != .pending {
                answers[request.id] = OwnedRecord(FollowAnswer(request: request.id, by: request.to, accepted: request.status == .accepted,
                                                               date: request.date),
                                                  creator: Self.account(for: request.to))
            }
        }
        for profile in profiles {
            let readers = Set(graph.followers(profile.id))
            guard !readers.isEmpty else { continue }
            boxes[profile.id] = OwnedRecord(FriendBox(weeks: weeks.filter { $0.playerID == profile.id }, readers: readers),
                                            creator: Self.account(for: profile.id))
        }
    }

    static func key(_ week: SharedWeekStats) -> String {
        CommunityRecords.recordName(week)
    }

    private static func put<Key: Hashable, Value: Sendable>(_ value: Value, at key: Key, by account: String,
                                                            in table: inout [Key: OwnedRecord<Value>]) throws {
        if let existing = table[key], existing.creator != account { throw CommunityError.notOwner }
        table[key] = OwnedRecord(value, creator: account)
    }

    private static func remove<Key: Hashable, Value: Sendable>(_ key: Key, by account: String,
                                                               in table: inout [Key: OwnedRecord<Value>]) throws {
        guard let existing = table[key] else { return }
        guard existing.creator == account else { throw CommunityError.notOwner }
        table[key] = nil
    }

    func savePlayer(_ profile: PlayerShareProfile, by account: String) throws {
        try Self.put(profile, at: profile.id, by: account, in: &players)
    }

    /// A week that another account created first stays theirs and is skipped, as CloudKit's `permissionFailure` for one
    /// record of a batch: the player's other weeks are still saved.
    func saveWeeks(_ list: [SharedWeekStats], groupKey: String?, by account: String) {
        for week in list {
            try? Self.put(StoredWeek(week: week, groupKey: groupKey), at: Self.key(week), by: account, in: &weeks)
        }
    }

    func removeWeeks(of player: UUID, by account: String) {
        weeks = weeks.filter { !($0.value.value.week.playerID == player && $0.value.creator == account) }
    }

    func saveBox(_ box: FriendBox?, of player: UUID, by account: String) throws {
        if let box {
            try Self.put(box, at: player, by: account, in: &boxes)
        } else {
            try Self.remove(player, by: account, in: &boxes)
        }
    }

    /// Only an account that is really behind the reader gets the weeks.
    func boxes(of owners: [UUID], for reader: UUID, account: String) -> [OwnedRecord<SharedWeekStats>] {
        guard players[reader]?.creator == account else { return [] }
        return owners.compactMap { boxes[$0] }.filter { $0.value.readers.contains(reader) }.flatMap { box in
            box.value.weeks.map { OwnedRecord($0, creator: box.creator) }
        }
    }

    func add(_ report: PlayerReport) { reports.append(report) }

    func saveRequest(_ request: FollowRequest, by account: String) throws {
        try Self.put(request, at: request.id, by: account, in: &requests)
    }

    func removeRequest(_ id: UUID, by account: String) throws {
        try Self.remove(id, by: account, in: &requests)
    }

    func saveAnswer(_ answer: FollowAnswer, by account: String) throws {
        try Self.put(answer, at: answer.request, by: account, in: &answers)
    }

    func removeAnswer(_ request: UUID, by account: String) throws {
        try Self.remove(request, by: account, in: &answers)
    }

    func players(where include: @Sendable (PlayerShareProfile) -> Bool) -> [OwnedRecord<PlayerShareProfile>] {
        players.values.filter { include($0.value) }
    }

    func players(_ ids: [UUID]) -> [OwnedRecord<PlayerShareProfile>] {
        ids.compactMap { players[$0] }
    }

    func weeks(where include: @Sendable (StoredWeek) -> Bool) -> [OwnedRecord<SharedWeekStats>] {
        weeks.values.filter { include($0.value) }.map { OwnedRecord($0.value.week, creator: $0.creator) }
    }

    /// What CloudKit answers to the two queries `from == player` and `to == player`.
    func requests(involving player: UUID) -> [OwnedRecord<FollowRequest>] {
        requests.values.filter { $0.value.from == player || $0.value.to == player }
    }

    func answers(to requestIDs: [UUID], by player: UUID) -> [OwnedRecord<FollowAnswer>] {
        let wanted = Set(requestIDs)
        return answers.values.filter { wanted.contains($0.value.request) || $0.value.by == player }
    }

    func deleteAll(for player: UUID, by account: String) {
        if players[player]?.creator == account { players[player] = nil }
        if boxes[player]?.creator == account { boxes[player] = nil }
        removeWeeks(of: player, by: account)
        requests = requests.filter { !($0.value.value.from == player && $0.value.creator == account) }
        answers = answers.filter { !($0.value.value.by == player && $0.value.creator == account) }
    }

    /// Records of every kind that `account` created.
    func count(createdBy account: String) -> Int {
        players.values.filter { $0.creator == account }.count + weeks.values.filter { $0.creator == account }.count
            + boxes.values.filter { $0.creator == account }.count
            + requests.values.filter { $0.creator == account }.count + answers.values.filter { $0.creator == account }.count
    }

    /// Records of every kind that name `player`.
    func count(naming player: UUID) -> Int {
        (players[player] == nil ? 0 : 1) + (boxes[player] == nil ? 0 : 1) + weeks.values.filter { $0.value.week.playerID == player }.count
            + requests.values.filter { $0.value.from == player || $0.value.to == player }.count
            + answers.values.filter { $0.value.by == player }.count
    }
}

/// One signed-in account on an `InMemoryCommunityStore`.
public final class InMemoryCommunityService: CommunityService {
    public let store: InMemoryCommunityStore
    /// The signed-in account, CloudKit's iCloud user.
    public let account: String
    public let availability: CommunityAvailability

    public init(store: InMemoryCommunityStore = InMemoryCommunityStore(), account: String,
                availability: CommunityAvailability = .ready) {
        self.store = store
        self.account = account
        self.availability = availability
    }

    /// The made-up competitions of `CommunityDemo`, signed in as its `me`.
    public static func demo(now: Date) -> InMemoryCommunityService {
        let store = InMemoryCommunityStore(profiles: CommunityDemo.profiles + CommunityDemo.otherProfiles,
                                           weeks: CommunityDemo.weeks(now: now) + CommunityDemo.otherWeeks(now: now),
                                           graph: CommunityDemo.graph(now: now))
        return InMemoryCommunityService(store: store, account: InMemoryCommunityStore.account(for: CommunityDemo.meID))
    }

    private func ready() throws {
        switch availability {
        case .ready: return
        case .notConfigured: throw CommunityError.notConfigured
        case .notSignedIn: throw CommunityError.notSignedIn
        }
    }

    public func publish(_ profile: PlayerShareProfile) async throws {
        try ready()
        try await store.savePlayer(profile, by: account)
    }

    public func publish(_ weeks: [SharedWeekStats], for profile: PlayerShareProfile) async throws {
        try ready()
        guard profile.isInCompetitionComparison else { return await store.removeWeeks(of: profile.id, by: account) }
        await store.saveWeeks(weeks, groupKey: profile.groupKey, by: account)
    }

    public func shareWithFriends(_ weeks: [SharedWeekStats], from profile: PlayerShareProfile, followers: [UUID]) async throws {
        try ready()
        let box = followers.isEmpty ? nil : InMemoryCommunityStore.FriendBox(weeks: weeks, readers: Set(followers))
        try await store.saveBox(box, of: profile.id, by: account)
    }

    public func competition(_ groupKey: String, since: Date) async throws -> CompetitionPlayers {
        try ready()
        let players = await store.players { $0.groupKey == groupKey && $0.sharing.appearInCompetition }
        let weeks = await store.weeks { $0.groupKey == groupKey && $0.week.weekStart >= CommunityRecords.queryStart(for: since) }
        return CompetitionPlayers(profiles: players.map(\.value).sorted { $0.handle < $1.handle },
                                  weeks: CommunityRecords.verifiedWeeks(weeks, players: players))
    }

    public func competitionMedians(since: Date) async throws -> [CompetitionMedians] {
        try ready()
        let players = await store.players { $0.groupKey != nil && $0.sharing.appearInCompetition }
        let weeks = await store.weeks { $0.groupKey != nil && $0.week.weekStart >= CommunityRecords.queryStart(for: since) }
        return LeagueLevels.competitions(profiles: players.map(\.value), weeks: CommunityRecords.verifiedWeeks(weeks, players: players),
                                         since: since)
    }

    public func search(_ query: String, excluding me: UUID) async throws -> [PlayerShareProfile] {
        try ready()
        let everyone = await store.players { _ in true }
        return CommunityDirectory.search(query, in: everyone.map(\.value), excluding: me)
    }

    public func profiles(_ ids: [UUID]) async throws -> [PlayerShareProfile] {
        try ready()
        return await store.players(ids).map(\.value)
    }

    public func friendWeeks(of players: [UUID], for me: UUID, since: Date) async throws -> [SharedWeekStats] {
        try ready()
        let owners = await store.players(players)
        let weeks = await store.boxes(of: players, for: me, account: account)
        return CommunityRecords.verifiedWeeks(weeks, players: owners).filter { $0.weekStart >= since }.sorted { $0.weekStart < $1.weekStart }
    }

    public func report(_ report: PlayerReport) async throws {
        try ready()
        await store.add(report)
    }

    public func follows(of player: UUID, blocking: Set<UUID>) async throws -> FollowState {
        try ready()
        let requests = await store.requests(involving: player)
        let named = Set(requests.flatMap { [$0.value.from, $0.value.to] }).union([player])
        let players = await store.players(Array(named))
        let answers = await store.answers(to: requests.map(\.value.id), by: player)
        let assembly = FollowRecords.assemble(for: player, requests: requests, answers: answers, players: players, blocking: blocking)
        for id in assembly.staleRequests { try? await store.removeRequest(id, by: account) }
        for id in assembly.staleAnswers { try? await store.removeAnswer(id, by: account) }
        return assembly.state
    }

    public func send(_ request: FollowRequest) async throws {
        try ready()
        var asked = request
        asked.status = .pending
        try await store.saveRequest(asked, by: account)
    }

    public func withdraw(_ request: FollowRequest) async throws {
        try ready()
        try await store.removeRequest(request.id, by: account)
    }

    public func answer(_ request: FollowRequest, accept: Bool) async throws {
        try ready()
        try await store.saveAnswer(FollowAnswer(request: request.id, by: request.to, accepted: accept, date: Date()), by: account)
    }

    public func deleteAll(for player: UUID) async throws {
        try ready()
        await store.deleteAll(for: player, by: account)
    }
}
