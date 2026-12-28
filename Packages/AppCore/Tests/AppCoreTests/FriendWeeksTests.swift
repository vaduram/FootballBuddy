@testable import AppCore
import Foundation
import Testing

/// Weeks shared with friends only: who can read them, and that they never enter the comparison.
struct FriendWeeksTests {
    let monday = CommunityRecords.canonicalWeekStart(Date(timeIntervalSince1970: 1_795_608_000))

    private struct Client {
        let service: InMemoryCommunityService
        var profile: PlayerShareProfile
        var id: UUID { profile.id }
    }

    private func client(_ handle: String, on store: InMemoryCommunityStore, inCompetition: Bool = false) async throws -> Client {
        let profile = PlayerShareProfile(handle: handle, country: "CZ", competition: "I. A třída",
                                         sharing: SharingOptions(appearInCompetition: inCompetition, acceptFollowRequests: true), consentedAt: monday)
        let service = InMemoryCommunityService(store: store, account: "account" + handle)
        try await service.publish(profile)
        return Client(service: service, profile: profile)
    }

    private func week(_ player: UUID, distance: Double = 9_500) -> SharedWeekStats {
        SharedWeekStats(playerID: player, weekStart: monday, minutes: 90, distanceMeters: distance, highSpeedMeters: 400, sprints: 3,
                        topSpeed: 8.2, accelerations: 20, sessions: 1, matches: 1)
    }

    @Test func onlyTheApprovedFollowerReadsTheWeeks() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        let cyril = try await client("#Cyril", on: store)
        try await anna.service.shareWithFriends([week(anna.id)], from: anna.profile, followers: [bara.id])

        let friend = try await bara.service.friendWeeks(of: [anna.id], for: bara.id, since: monday)
        #expect(friend == [week(anna.id)])
        let stranger = try await cyril.service.friendWeeks(of: [anna.id], for: cyril.id, since: monday)
        #expect(stranger.isEmpty)
        // Asking in a friend's name does not help: the account behind it is another one.
        let pretending = try await cyril.service.friendWeeks(of: [anna.id], for: bara.id, since: monday)
        #expect(pretending.isEmpty)
    }

    @Test func aRemovedFollowerNoLongerReadsAndWithoutFollowersNothingStays() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        let cyril = try await client("#Cyril", on: store)
        try await anna.service.shareWithFriends([week(anna.id)], from: anna.profile, followers: [bara.id, cyril.id])
        try await anna.service.shareWithFriends([week(anna.id, distance: 10_000)], from: anna.profile, followers: [cyril.id])
        let removed = try await bara.service.friendWeeks(of: [anna.id], for: bara.id, since: monday)
        #expect(removed.isEmpty)
        let kept = try await cyril.service.friendWeeks(of: [anna.id], for: cyril.id, since: monday)
        #expect(kept.map(\.distanceMeters) == [10_000])

        try await anna.service.shareWithFriends([week(anna.id)], from: anna.profile, followers: [])
        let left = await store.count(createdBy: "account#Anna")
        #expect(left == 1)
    }

    @Test func friendsOnlyWeeksNeverEnterTheComparison() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        try await anna.service.publish([week(anna.id)], for: anna.profile)
        let publicWeeks = await store.weeks { _ in true }
        #expect(publicWeeks.isEmpty)
    }

    @Test func leavingTheComparisonDeletesItsWeeks() async throws {
        let store = InMemoryCommunityStore()
        var anna = try await client("#Anna", on: store, inCompetition: true)
        try await anna.service.publish([week(anna.id)], for: anna.profile)
        var publicWeeks = await store.weeks { _ in true }
        #expect(publicWeeks.count == 1)
        anna.profile.sharing.appearInCompetition = false
        try await anna.service.publish([week(anna.id)], for: anna.profile)
        publicWeeks = await store.weeks { _ in true }
        #expect(publicWeeks.isEmpty)
    }

    /// A friend could put weeks in another player's name into their own record.
    @Test func weeksInSomeoneElsesNameAreIgnored() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        try await anna.service.shareWithFriends([week(bara.id)], from: anna.profile, followers: [bara.id])
        let read = try await bara.service.friendWeeks(of: [anna.id, bara.id], for: bara.id, since: monday)
        #expect(read.isEmpty)
    }

    @Test func deletingTakesTheFriendsWeeksToo() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        try await anna.service.shareWithFriends([week(anna.id)], from: anna.profile, followers: [bara.id])
        try await anna.service.deleteAll(for: anna.id)
        let left = await store.count(naming: anna.id)
        #expect(left == 0)
    }

    @Test func theDemoFriendsWeeksAreReadable() async throws {
        let now = Date(timeIntervalSince1970: 1_795_608_000)
        let service = InMemoryCommunityService.demo(now: now)
        let petr = try await service.friendWeeks(of: [CommunityDemo.petrID], for: CommunityDemo.meID, since: .distantPast)
        #expect(petr.count == LeagueComparison.defaultWeeks)
        let ondra = try await service.friendWeeks(of: [CommunityDemo.ondraID], for: CommunityDemo.meID, since: .distantPast)
        #expect(ondra.isEmpty)
    }

    @Test func theSharedTextReadsBackAndANewerOneIsLeftOut() throws {
        let shared = FriendWeeks(weeks: [week(UUID())])
        #expect(FriendWeeks.decoded(try shared.encoded()) == shared)
        var newer = shared
        newer.schema = CommunityRecords.schemaVersion + 1
        #expect(FriendWeeks.decoded(try newer.encoded()) == nil)
        #expect(FriendWeeks.decoded(Data("{}".utf8)) == nil)
    }

    @Test func aReportIsKept() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let report = PlayerReport(by: anna.id, about: UUID(), reason: .name, date: monday)
        try await anna.service.report(report)
        let kept = await store.reports
        #expect(kept == [report])
    }

    @Test(arguments: ["#MartinV", "Scunthorpe United", "TJ Sokol Lipová", "#Sprinter99", "FK Pardubice", "SK Kunda United"])
    func ordinaryNamesPass(_ name: String) {
        #expect(CommunityFilter.isClean(name) == (name != "SK Kunda United"))
    }

    @Test(arguments: ["#Fuck.You", "#f_u_c_k", "#Kurv4", "ČURÁK", "#h1tler"])
    func coarseNamesAreRefused(_ name: String) {
        #expect(!CommunityFilter.isClean(name))
    }

    @Test func blockedAndCoarseNamesAreNotShown() {
        let me = PlayerShareProfile(handle: "#Me")
        let blocked = PlayerShareProfile(handle: "#Blocked")
        let coarse = PlayerShareProfile(handle: "#Kurva1")
        let club = PlayerShareProfile(handle: "#Club", club: "FC Kurva")
        let shown = CommunityFilter.visible([me, blocked, coarse, club], to: me.id, blocked: [blocked.id])
        #expect(shown.map(\.handle) == ["#Me", "#Club"])
        #expect(shown.last?.club == nil)
    }
}
