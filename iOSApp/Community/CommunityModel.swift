import AppCore
import Foundation
import Observation

/// The player's community state: their share profile, the comparison group and the follow graph.
/// Nothing is shared until the player opts in on the consent screen.
@MainActor
@Observable
final class CommunityModel {
    private(set) var profile: PlayerShareProfile?
    private(set) var groupProfiles: [PlayerShareProfile] = []
    private(set) var groupWeeks: [SharedWeekStats] = []
    private(set) var graph = FollowGraph()
    private(set) var known: [UUID: PlayerShareProfile] = [:]
    private(set) var friendWeeks: [UUID: [SharedWeekStats]] = [:]
    /// Medians of the competitions in the app with enough players; the players behind them are not kept.
    private(set) var competitionMedians: [CompetitionMedians] = []
    var message: String?
    @ObservationIgnored let service: CommunityService
    @ObservationIgnored private let calendar = Trends.weekCalendar()
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let demo: Bool

    private static let profileKey = "community.profile.v1"

    init(demo: Bool, now: @escaping () -> Date = Date.init) {
        self.now = now
        self.demo = demo
        if demo {
            let date = now()
            service = InMemoryCommunityService(profiles: CommunityDemo.profiles + CommunityDemo.otherProfiles,
                                               weeks: CommunityDemo.weeks(now: date) + CommunityDemo.otherWeeks(now: date),
                                               graph: CommunityDemo.graph(now: date))
            profile = CommunityDemo.me
        } else {
            service = CloudKitCommunityService()
            profile = UserDefaults.standard.data(forKey: Self.profileKey)
                .flatMap { try? JSONDecoder().decode(PlayerShareProfile.self, from: $0) }
        }
    }

    var availability: CommunityAvailability { service.availability }
    var isSharing: Bool { profile?.sharing.sharesAnything == true && profile?.consentedAt != nil }
    /// Medians of competitions are for players who share in their own: nothing is seen without giving.
    var sharesInCompetition: Bool { isSharing && profile?.sharing.appearInCompetition == true }

    /// Monday of the first week in the comparison window.
    var since: Date {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now())?.start ?? now()
        return calendar.date(byAdding: .weekOfYear, value: -(LeagueComparison.defaultWeeks - 1), to: thisWeek) ?? thisWeek
    }

    var table: LeagueTable? {
        guard !groupProfiles.isEmpty else { return nil }
        return LeagueComparison.table(profiles: groupProfiles, weeks: groupWeeks, since: since)
    }

    var myStanding: PlayerStanding? { profile.flatMap { table?.standing($0.id) } }

    var improvement: ImprovementHint? {
        guard let profile, let table else { return nil }
        return LeagueComparison.improvement(for: profile.id, in: table, profiles: groupProfiles, weeks: groupWeeks, since: since)
    }

    /// The levels comparison for the player's competition from settings. The player's own values come
    /// from their shared weeks, or from their sessions on the same rules when they don't share.
    func levels(summaries: [SessionSummary], settings: AppSettings) -> LevelsReport {
        let ownKey = PlayerShareProfile(handle: "", country: settings.country, competition: settings.competition).groupKey
        let shared = profile.map { p in groupWeeks.filter { $0.playerID == p.id } } ?? []
        let mine = shared.isEmpty
            ? SharedWeekStats.recentWeeks(summaries, playerID: UUID(), now: now(), count: LeagueComparison.defaultWeeks, calendar: calendar)
            : shared
        var medians = sharesInCompetition ? competitionMedians : []
        let ownGroup = ownKey != nil && ownKey == profile?.groupKey
        if sharesInCompetition, ownGroup, let ownKey, !medians.contains(where: { $0.key == ownKey }) {
            medians += LeagueLevels.competitions(profiles: groupProfiles, weeks: groupWeeks, since: since).filter { $0.key == ownKey }
        }
        let ownPlayers = ownGroup ? LeagueLevels.rankedPlayers(profiles: groupProfiles, weeks: groupWeeks, since: since) : 0
        return LeagueLevels.report(you: mine, since: since, ownKey: ownKey, ownPlayers: ownPlayers, country: settings.country,
                                   competitions: medians)
    }

    func handle(_ id: UUID) -> String { known[id]?.handle ?? groupProfiles.first { $0.id == id }?.handle ?? "#?" }
    func player(_ id: UUID) -> PlayerShareProfile? { known[id] ?? groupProfiles.first { $0.id == id } }

    // MARK: Opt-in

    /// Saves the player's choices; `consented` is the moment they agreed on the consent screen.
    func enable(handle: String, sharing: SharingOptions, settings: AppSettings, consented: Date) async {
        guard let normalized = CommunityHandle.normalize(handle) else { return }
        var updated = profile ?? PlayerShareProfile(handle: normalized)
        updated.handle = normalized
        updated.country = settings.country
        updated.competition = settings.competition
        updated.club = settings.club
        updated.position = settings.position
        updated.sharing = sharing
        updated.consentedAt = updated.consentedAt ?? consented
        store(updated)
        await run { try await self.service.publish(updated) }
    }

    /// Publishes the last weeks of the player's own sessions (totals only, no heart rate).
    func publishWeeks(from summaries: [SessionSummary]) async {
        guard let profile, isSharing else { return }
        let weeks = SharedWeekStats.recentWeeks(summaries, playerID: profile.id, now: now(), count: LeagueComparison.defaultWeeks,
                                                calendar: calendar)
        await run { try await self.service.publish(weeks) }
    }

    func refresh() async {
        guard let profile else { return }
        await run {
            if let key = profile.groupKey, profile.sharing.appearInCompetition {
                let group = try await self.service.group(key, since: self.since)
                self.groupProfiles = group.profiles
                self.groupWeeks = group.weeks
                let all = try await self.service.competitions(since: self.since)
                self.competitionMedians = LeagueLevels.competitions(profiles: all.profiles, weeks: all.weeks, since: self.since)
            }
            self.graph = try await self.service.graph(for: profile.id)
            let ids = Set(self.graph.requests.flatMap { [$0.from, $0.to] }).subtracting([profile.id])
            for p in try await self.service.profiles(Array(ids)) { self.known[p.id] = p }
            for friend in self.graph.following(profile.id) {
                self.friendWeeks[friend] = try await self.service.weeks(of: friend, since: self.since)
            }
        }
    }

    /// Stops sharing and removes everything the player shared.
    func deleteMyData() async {
        guard let profile else { return }
        await run { try await self.service.deleteAll(for: profile.id) }
        graph.forget(profile.id)
        groupProfiles = []
        groupWeeks = []
        competitionMedians = []
        friendWeeks = [:]
        var cleared = profile
        cleared.sharing = SharingOptions()
        cleared.consentedAt = nil
        store(cleared)
    }

    // MARK: Friends

    func search(_ query: String) async -> [PlayerShareProfile] {
        guard let me = profile?.id else { return [] }
        var found: [PlayerShareProfile] = []
        await run { found = try await self.service.search(query, excluding: me) }
        for p in found { known[p.id] = p }
        return found
    }

    func requestFollow(_ target: PlayerShareProfile) async {
        guard let me = profile?.id else { return }
        do {
            try graph.request(from: me, to: target.id, targetAccepts: target.sharing.acceptFollowRequests, now: now())
            known[target.id] = target
            await run { try await self.service.save(self.graph) }
        } catch let error as FollowError {
            message = error.message
        } catch {}
    }

    func respond(_ request: FollowRequest, accept: Bool) async {
        guard let me = profile?.id else { return }
        do {
            try graph.respond(request.id, by: me, accept: accept)
            await run { try await self.service.save(self.graph) }
        } catch let error as FollowError {
            message = error.message
        } catch {}
    }

    func unfollow(_ target: UUID) async {
        guard let me = profile?.id else { return }
        graph.unfollow(follower: me, target: target)
        friendWeeks[target] = nil
        await run { try await self.service.save(self.graph) }
    }

    func removeFollower(_ follower: UUID) async {
        guard let me = profile?.id else { return }
        graph.removeFollower(follower, of: me)
        await run { try await self.service.save(self.graph) }
    }

    func block(_ player: UUID) async {
        guard let me = profile?.id else { return }
        graph.block(player, by: me)
        friendWeeks[player] = nil
        await run { try await self.service.save(self.graph) }
    }

    func weeks(of friend: UUID) -> [SharedWeekStats] {
        guard let me = profile?.id, graph.canSee(viewer: me, target: friend) else { return [] }
        return friendWeeks[friend] ?? groupWeeks.filter { $0.playerID == friend }
    }

    // MARK: Private

    private func store(_ updated: PlayerShareProfile) {
        profile = updated
        if !demo, let data = try? JSONEncoder().encode(updated) {
            UserDefaults.standard.set(data, forKey: Self.profileKey)
        }
    }

    private func run(_ work: () async throws -> Void) async {
        do {
            try await work()
        } catch CommunityError.needsICloud {
            message = String(localized: "Sharing starts once the app has iCloud. Your choices are saved on this iPhone.")
        } catch {
            message = String(localized: "The community could not be reached. Try again later.")
        }
    }
}
