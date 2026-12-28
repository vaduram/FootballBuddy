import Foundation

/// Whether the community backend can be used from this app.
public enum CommunityAvailability: Sendable, Equatable {
    case ready
    /// This build has no backend switched on (CloudKit needs the paid Apple Developer Program).
    case notConfigured
    /// The backend needs an account the player is not signed in to (iCloud for CloudKit).
    case notSignedIn
}

public enum CommunityError: Error, Equatable, Sendable {
    case notConfigured
    case notSignedIn
    /// The backend asks the app to slow down; seconds to wait when it says.
    case rateLimited(retryAfter: Double?)
    /// The record belongs to another account, and only its creator may change or delete it.
    case notOwner
}

/// A record together with the account that created it, as the backend reports it. Creators are
/// opaque: compare them only with other creators from the same backend.
public struct OwnedRecord<Value: Sendable>: Sendable {
    public var value: Value
    public var creator: String?

    public init(_ value: Value, creator: String?) {
        self.value = value
        self.creator = creator
    }
}

/// The players who appear in one competition, with their weeks.
public struct CompetitionPlayers: Sendable, Equatable {
    public var profiles: [PlayerShareProfile]
    public var weeks: [SharedWeekStats]

    public init(profiles: [PlayerShareProfile], weeks: [SharedWeekStats]) {
        self.profiles = profiles
        self.weeks = weeks
    }
}

/// The follows around one player and the profiles of the other players in them.
public struct FollowState: Sendable, Equatable {
    public var graph: FollowGraph
    public var players: [PlayerShareProfile]

    public init(graph: FollowGraph, players: [PlayerShareProfile]) {
        self.graph = graph
        self.players = players
    }
}

/// Where shared profiles, weeks and follows live, whatever the backend (docs/COMMUNITY.md): CloudKit
/// in the app, `InMemoryCommunityService` in demo mode and tests, possibly a server of our own later.
///
/// Every write touches only records the signed-in account created: a shared backend lets nobody change
/// someone else's records (CloudKit's public database allows it only to the creator). An answer to a
/// follow request is therefore the asked player's own record, never an edit of the request. Readers
/// drop records whose creator is not the account behind the player they name.
public protocol CommunityService: AnyObject, Sendable {
    /// What is known without asking the system.
    var availability: CommunityAvailability { get }
    /// Asks the system whether the account is signed in.
    func checkAvailability() async -> CommunityAvailability
    func publish(_ profile: PlayerShareProfile) async throws
    /// Saves the player's weeks for the comparison, where every player can read them, replacing those with the same
    /// start; `profile` says which competition they count for. A player who is not in a comparison has none there:
    /// what an earlier choice left is deleted.
    func publish(_ weeks: [SharedWeekStats], for profile: PlayerShareProfile) async throws
    /// Leaves the weeks for the approved followers alone, in place of what they could read before. Whoever is no longer
    /// in `followers` cannot read the new weeks; without followers nothing stays.
    func shareWithFriends(_ weeks: [SharedWeekStats], from profile: PlayerShareProfile, followers: [UUID]) async throws
    /// Who appears in the competition `groupKey`, with their weeks since `since`.
    func competition(_ groupKey: String, since: Date) async throws -> CompetitionPlayers
    /// One summary per competition with enough ranked players (`LeagueLevels.minimumPlayers`), never
    /// the players behind it. A backend may serve them precomputed, one record per competition; until
    /// one does, the implementation computes them from the shared weeks.
    func competitionMedians(since: Date) async throws -> [CompetitionMedians]
    func search(_ query: String, excluding me: UUID) async throws -> [PlayerShareProfile]
    func profiles(_ ids: [UUID]) async throws -> [PlayerShareProfile]
    /// The weeks of those `players` who let `me` read them (`shareWithFriends`).
    func friendWeeks(of players: [UUID], for me: UUID, since: Date) async throws -> [SharedWeekStats]
    /// For the people who run the app; no player can read it.
    func report(_ report: PlayerReport) async throws
    /// Requests from and to the player with their answers, without the players in `blocking`. Also
    /// deletes the player's own requests and answers that point at players who deleted their data.
    func follows(of player: UUID, blocking: Set<UUID>) async throws -> FollowState
    /// The asking player's request.
    func send(_ request: FollowRequest) async throws
    /// The asking player takes the request back: withdraw or unfollow.
    func withdraw(_ request: FollowRequest) async throws
    /// The asked player's answer. A decline also ends an accepted follow; asking again takes a new request.
    func answer(_ request: FollowRequest, accept: Bool) async throws
    /// Deletes every record the signed-in account created for the player: profile, weeks, what friends could read,
    /// requests and answers. Reports stay until they are handled. Records other players created stay theirs (docs/COMMUNITY.md, deletion).
    func deleteAll(for player: UUID) async throws
}

extension CommunityService {
    public func checkAvailability() async -> CommunityAvailability { availability }
}
