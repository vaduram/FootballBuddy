import Foundation

public enum FollowStatus: String, Codable, Sendable {
    case pending, accepted, declined
}

/// "A asks to follow B". Following is one-way: B sees nothing of A until B asks A in turn.
public struct FollowRequest: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var from: UUID
    public var to: UUID
    public var date: Date
    public var status: FollowStatus

    public init(id: UUID = UUID(), from: UUID, to: UUID, date: Date, status: FollowStatus = .pending) {
        self.id = id
        self.from = from
        self.to = to
        self.date = date
        self.status = status
    }
}

public enum FollowError: Error, Equatable, Sendable {
    case yourself
    case alreadyFollowing
    case alreadyRequested
    case blocked
    case notAccepting
    case notFound

    public var message: String {
        let s = L10n.community
        switch self {
        case .yourself: return s.followErrorYourself
        case .alreadyFollowing: return s.followErrorAlreadyFollowing
        case .alreadyRequested: return s.followErrorAlreadyRequested
        case .blocked, .notAccepting: return s.followErrorNotAccepting
        case .notFound: return s.followErrorNotFound
        }
    }
}

public struct FollowBlock: Codable, Sendable, Hashable {
    public var blocker: UUID
    public var blocked: UUID
}

/// Requests, follows and blocks between players. Pure value type: the sync layer stores it.
public struct FollowGraph: Codable, Sendable, Equatable {
    public private(set) var requests: [FollowRequest] = []
    public private(set) var blocks: [FollowBlock] = []

    public init(requests: [FollowRequest] = [], blocks: [FollowBlock] = []) {
        self.requests = requests
        self.blocks = blocks
    }

    func isBlocked(_ a: UUID, _ b: UUID) -> Bool {
        blocks.contains { ($0.blocker == a && $0.blocked == b) || ($0.blocker == b && $0.blocked == a) }
    }

    /// `targetAccepts` is the target's own setting; without it nobody can ask.
    @discardableResult
    public mutating func request(from: UUID, to: UUID, targetAccepts: Bool, now: Date) throws -> FollowRequest {
        guard from != to else { throw FollowError.yourself }
        guard !isBlocked(from, to) else { throw FollowError.blocked }
        guard targetAccepts else { throw FollowError.notAccepting }
        if let existing = requests.firstIndex(where: { $0.from == from && $0.to == to }) {
            switch requests[existing].status {
            case .accepted: throw FollowError.alreadyFollowing
            case .pending: throw FollowError.alreadyRequested
            case .declined:
                // A new request: the decline is the asked player's record about the old one (FollowAnswer).
                requests.remove(at: existing)
            }
        }
        let request = FollowRequest(from: from, to: to, date: now)
        requests.append(request)
        return request
    }

    /// Only the player who was asked can answer.
    public mutating func respond(_ requestID: UUID, by player: UUID, accept: Bool) throws {
        guard let index = requests.firstIndex(where: { $0.id == requestID && $0.to == player && $0.status == .pending }) else {
            throw FollowError.notFound
        }
        requests[index].status = accept ? .accepted : .declined
    }

    /// The follower stops following (or withdraws a pending request).
    public mutating func unfollow(follower: UUID, target: UUID) {
        requests.removeAll { $0.from == follower && $0.to == target }
    }

    /// The target removes a follower; the follower can ask again later.
    public mutating func removeFollower(_ follower: UUID, of target: UUID) {
        requests.removeAll { $0.from == follower && $0.to == target }
    }

    /// Ends every follow and request between the two and stops new ones.
    public mutating func block(_ player: UUID, by blocker: UUID) {
        requests.removeAll { ($0.from == player && $0.to == blocker) || ($0.from == blocker && $0.to == player) }
        if !blocks.contains(FollowBlock(blocker: blocker, blocked: player)) {
            blocks.append(FollowBlock(blocker: blocker, blocked: player))
        }
    }

    public mutating func unblock(_ player: UUID, by blocker: UUID) {
        blocks.removeAll { $0.blocker == blocker && $0.blocked == player }
    }

    /// Everything that involves the player, e.g. after "delete my shared data".
    public mutating func forget(_ player: UUID) {
        requests.removeAll { $0.from == player || $0.to == player }
        blocks.removeAll { $0.blocker == player || $0.blocked == player }
    }

    public func following(_ player: UUID) -> [UUID] {
        requests.filter { $0.from == player && $0.status == .accepted }.map(\.to)
    }

    public func followers(_ player: UUID) -> [UUID] {
        requests.filter { $0.to == player && $0.status == .accepted }.map(\.from)
    }

    public func incoming(_ player: UUID) -> [FollowRequest] {
        requests.filter { $0.to == player && $0.status == .pending }.sorted { $0.date > $1.date }
    }

    public func outgoing(_ player: UUID) -> [FollowRequest] {
        requests.filter { $0.from == player && $0.status == .pending }.sorted { $0.date > $1.date }
    }

    public func isMutual(_ a: UUID, _ b: UUID) -> Bool {
        following(a).contains(b) && following(b).contains(a)
    }

    /// A player sees a friend's weeks only after the friend accepted the request.
    public func canSee(viewer: UUID, target: UUID) -> Bool {
        viewer == target || following(viewer).contains(target)
    }
}
