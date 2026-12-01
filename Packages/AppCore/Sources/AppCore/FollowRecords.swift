import Foundation

/// The asked player's answer to one follow request: a record of its own, created by the asked player,
/// because the request belongs to the asking player and a shared backend lets only a record's creator
/// change it. Asking again after a decline is a new request, which has no answer yet.
public struct FollowAnswer: Codable, Sendable, Hashable {
    public var request: UUID
    /// The asked player, `FollowRequest.to`.
    public var by: UUID
    public var accepted: Bool
    public var date: Date

    public init(request: UUID, by: UUID, accepted: Bool, date: Date) {
        self.request = request
        self.by = by
        self.accepted = accepted
        self.date = date
    }
}

/// Builds a player's follow graph from the records of a shared backend (docs/COMMUNITY.md).
public enum FollowRecords {
    public struct Assembly: Sendable, Equatable {
        public var state: FollowState
        /// The player's own requests the player should delete: to players who deleted their data, to
        /// players they blocked, and older duplicates.
        public var staleRequests: [UUID]
        /// Request IDs of the player's own answers whose request is gone (withdrawn, or the asking
        /// player deleted their data); the player should delete these answers.
        public var staleAnswers: [UUID]
    }

    private struct Pair: Hashable {
        let from: UUID
        let to: UUID
    }

    /// `requests` from and to `player`, `answers` to those requests and by the player, `players` the
    /// profiles that still exist of everyone the records name, the player's own included.
    ///
    /// A request counts only when its creator is the account behind the asking player, an answer only
    /// when its creator is the account behind the asked player: anyone can create a record that names
    /// other players. A request without an answer is pending.
    public static func assemble(for player: UUID, requests: [OwnedRecord<FollowRequest>], answers: [OwnedRecord<FollowAnswer>],
                                players: [OwnedRecord<PlayerShareProfile>], blocking: Set<UUID>) -> Assembly {
        var owners: [UUID: String] = [:]
        var profiles: [UUID: PlayerShareProfile] = [:]
        for record in players {
            profiles[record.value.id] = record.value
            if let creator = record.creator { owners[record.value.id] = creator }
        }
        func madeBy(_ creator: String?, _ id: UUID) -> Bool {
            guard let creator, let owner = owners[id] else { return false }
            return creator == owner
        }

        var staleRequests: [UUID] = []
        var answerable = Set<UUID>()
        var newest: [Pair: FollowRequest] = [:]
        for record in requests {
            var request = record.value
            guard request.from != request.to, request.from == player || request.to == player,
                  madeBy(record.creator, request.from) else { continue }
            let other = request.from == player ? request.to : request.from
            guard profiles[other] != nil else {
                if request.from == player { staleRequests.append(request.id) }
                continue
            }
            if request.to == player { answerable.insert(request.id) }
            if blocking.contains(other) {
                if request.from == player { staleRequests.append(request.id) }
                continue
            }
            request.status = .pending
            let pair = Pair(from: request.from, to: request.to)
            guard let kept = newest[pair] else {
                newest[pair] = request
                continue
            }
            let keepNew = request.date > kept.date || (request.date == kept.date && request.id.uuidString > kept.id.uuidString)
            newest[pair] = keepNew ? request : kept
            let older = keepNew ? kept : request
            if older.from == player { staleRequests.append(older.id) }
        }

        let live = Dictionary(newest.values.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var answerFor: [UUID: FollowAnswer] = [:]
        var staleAnswers: [UUID] = []
        for record in answers {
            let answer = record.value
            guard madeBy(record.creator, answer.by) else { continue }
            if let request = live[answer.request], request.to == answer.by {
                if let kept = answerFor[answer.request], kept.date > answer.date { continue }
                answerFor[answer.request] = answer
            } else if answer.by == player, !answerable.contains(answer.request) {
                staleAnswers.append(answer.request)
            }
        }

        let answered: [FollowRequest] = newest.values.map { request -> FollowRequest in
            var request = request
            if let answer = answerFor[request.id] { request.status = answer.accepted ? .accepted : .declined }
            return request
        }
        let built = answered.sorted { (a: FollowRequest, b: FollowRequest) -> Bool in
            a.date != b.date ? a.date < b.date : a.id.uuidString < b.id.uuidString
        }
        let blocks = blocking.sorted { $0.uuidString < $1.uuidString }.map { FollowBlock(blocker: player, blocked: $0) }
        let others = Set(built.flatMap { [$0.from, $0.to] }).subtracting([player])
        let state = FollowState(graph: FollowGraph(requests: built, blocks: blocks),
                                players: others.compactMap { profiles[$0] }.sorted { $0.handle < $1.handle })
        return Assembly(state: state, staleRequests: staleRequests.sorted { $0.uuidString < $1.uuidString },
                        staleAnswers: staleAnswers.sorted { $0.uuidString < $1.uuidString })
    }
}
