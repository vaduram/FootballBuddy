@testable import AppCore
import Foundation
import Testing

/// What `FollowRecords.assemble` tells the phone to delete from the shared backend. A live request must never be on the lists,
/// and nothing the player did not create may be on them.
struct FollowRecordsTests {
    let me = UUID(uuidString: "00000000-0000-0000-0000-00000000000A")!
    let anna = UUID(uuidString: "00000000-0000-0000-0000-00000000000B")!
    let ben = UUID(uuidString: "00000000-0000-0000-0000-00000000000C")!
    let cyril = UUID(uuidString: "00000000-0000-0000-0000-00000000000D")!
    let t0 = Date(timeIntervalSince1970: 1_795_000_000)

    func id(_ n: Int) -> UUID { UUID(uuidString: String(format: "10000000-0000-0000-0000-%012d", n))! }

    func profile(_ player: UUID, _ handle: String) -> OwnedRecord<PlayerShareProfile> {
        OwnedRecord(PlayerShareProfile(id: player, handle: handle), creator: "account-\(handle)")
    }

    func request(_ n: Int, from: UUID, to: UUID, days: Double = 0, creator: String?) -> OwnedRecord<FollowRequest> {
        OwnedRecord(FollowRequest(id: id(n), from: from, to: to, date: t0.addingTimeInterval(days * 86_400)), creator: creator)
    }

    func answer(_ n: Int, by: UUID, accepted: Bool = true, creator: String?) -> OwnedRecord<FollowAnswer> {
        OwnedRecord(FollowAnswer(request: id(n), by: by, accepted: accepted, date: t0.addingTimeInterval(86_400)), creator: creator)
    }

    var players: [OwnedRecord<PlayerShareProfile>] { [profile(me, "me"), profile(anna, "anna"), profile(ben, "ben")] }

    @Test func anOlderDuplicateOfMyOwnRequestIsStaleAndTheNewestStays() {
        let result = FollowRecords.assemble(
            for: me, requests: [request(1, from: me, to: anna, days: 0, creator: "account-me"),
                                request(2, from: me, to: anna, days: 3, creator: "account-me")],
            answers: [], players: players, blocking: [])
        #expect(result.staleRequests == [id(1)])
        #expect(result.state.graph.requests.map(\.id) == [id(2)])
        #expect(result.staleAnswers.isEmpty)
    }

    @Test func anOlderDuplicateFromTheOtherPlayerIsNotMineToDelete() {
        let result = FollowRecords.assemble(
            for: me, requests: [request(1, from: anna, to: me, days: 0, creator: "account-anna"),
                                request(2, from: anna, to: me, days: 3, creator: "account-anna")],
            answers: [], players: players, blocking: [])
        #expect(result.staleRequests.isEmpty)
        #expect(result.state.graph.requests.map(\.id) == [id(2)])
    }

    @Test func aTieOnTheDateKeepsTheLargerID() {
        let result = FollowRecords.assemble(
            for: me, requests: [request(1, from: me, to: anna, creator: "account-me"), request(2, from: me, to: anna, creator: "account-me")],
            answers: [], players: players, blocking: [])
        #expect(result.staleRequests == [id(1)])
        #expect(result.state.graph.requests.map(\.id) == [id(2)])
    }

    @Test func myRequestToAPlayerWhoDeletedTheirDataIsStale() {
        let result = FollowRecords.assemble(
            for: me, requests: [request(1, from: me, to: cyril, creator: "account-me"), request(2, from: me, to: anna, creator: "account-me")],
            answers: [], players: players, blocking: [])
        #expect(result.staleRequests == [id(1)])
        #expect(result.state.graph.requests.map(\.id) == [id(2)])
    }

    @Test func aRequestFromAPlayerWhoDeletedTheirDataIsIgnoredButNotMineToDelete() {
        let result = FollowRecords.assemble(
            for: me, requests: [request(1, from: cyril, to: me, creator: "account-cyril")], answers: [], players: players, blocking: [])
        #expect(result.staleRequests.isEmpty)
        #expect(result.state.graph.requests.isEmpty)
    }

    @Test func myRequestToABlockedPlayerIsStaleAndTheirRequestToMeIsNot() {
        let result = FollowRecords.assemble(
            for: me, requests: [request(1, from: me, to: anna, creator: "account-me"), request(2, from: ben, to: me, creator: "account-ben")],
            answers: [], players: players, blocking: [anna, ben])
        #expect(result.staleRequests == [id(1)])
        #expect(result.state.graph.requests.isEmpty)
        #expect(Set(result.state.graph.blocks.map(\.blocked)) == [anna, ben])
    }

    @Test func aRecordSomeoneElseCreatedIsNeverStale() {
        let result = FollowRecords.assemble(
            for: me, requests: [request(1, from: me, to: cyril, creator: "account-intruder"), request(2, from: me, to: anna, creator: nil)],
            answers: [], players: players, blocking: [])
        #expect(result.staleRequests.isEmpty)
        #expect(result.state.graph.requests.isEmpty)
    }

    @Test func myAnswerToAWithdrawnRequestIsStale() {
        let result = FollowRecords.assemble(
            for: me, requests: [], answers: [answer(7, by: me, creator: "account-me")], players: players, blocking: [])
        #expect(result.staleAnswers == [id(7)])
        #expect(result.staleRequests.isEmpty)
    }

    @Test func myAnswerToALiveRequestIsKeptAndSetsTheStatus() {
        let result = FollowRecords.assemble(
            for: me, requests: [request(1, from: anna, to: me, creator: "account-anna")],
            answers: [answer(1, by: me, accepted: false, creator: "account-me")], players: players, blocking: [])
        #expect(result.staleAnswers.isEmpty)
        #expect(result.state.graph.requests.map(\.status) == [.declined])
    }

    /// The request is still there but the asker is blocked: it is answerable, so the answer is not stale.
    @Test func myAnswerToABlockedAskersRequestIsNotStale() {
        let result = FollowRecords.assemble(
            for: me, requests: [request(1, from: anna, to: me, creator: "account-anna")],
            answers: [answer(1, by: me, creator: "account-me")], players: players, blocking: [anna])
        #expect(result.staleAnswers.isEmpty)
    }

    @Test func anAnswerByAnotherAccountIsIgnoredAndNeverStale() {
        let result = FollowRecords.assemble(
            for: me, requests: [], answers: [answer(7, by: me, creator: "account-intruder")], players: players, blocking: [])
        #expect(result.staleAnswers.isEmpty)
    }

    /// The old request is superseded by a newer one and its answer would be stale only if it were mine and unanswerable.
    @Test func aLiveRequestOrAnswerIsNeverOnTheStaleLists() {
        let requests = [request(1, from: me, to: anna, days: 0, creator: "account-me"),
                        request(2, from: me, to: anna, days: 2, creator: "account-me"),
                        request(3, from: ben, to: me, days: 1, creator: "account-ben"),
                        request(4, from: me, to: cyril, days: 1, creator: "account-me")]
        let answers = [answer(3, by: me, creator: "account-me"), answer(9, by: me, creator: "account-me")]
        let result = FollowRecords.assemble(for: me, requests: requests, answers: answers, players: players, blocking: [])
        #expect(result.staleRequests == [id(1), id(4)])
        #expect(result.staleAnswers == [id(9)])
        let live = Set(result.state.graph.requests.map(\.id))
        #expect(live == [id(2), id(3)])
        #expect(live.isDisjoint(with: result.staleRequests))
        #expect(live.isDisjoint(with: result.staleAnswers))
    }
}
