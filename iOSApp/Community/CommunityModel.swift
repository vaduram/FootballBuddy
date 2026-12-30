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
    private(set) var availability: CommunityAvailability
    var message: String?
    /// The build has the community, or this is a demo of a build that is not for the store. Without it nothing of the
    /// community is shown, agreed to or sent, whatever an earlier build with it stored.
    let isOffered: Bool

    private struct Published: Equatable {
        var groupKey: String?
        var inComparison: Bool
        var weeks: [SharedWeekStats]
        var followers: Set<UUID>
    }

    @ObservationIgnored let service: any CommunityService
    @ObservationIgnored private let calendar = Trends.weekCalendar()
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let demo: Bool
    /// The community ID and the blocks live in its settings, which backups carry.
    @ObservationIgnored private weak var app: AppModel?
    /// What was last sent, so opening a screen does not send the same weeks again.
    @ObservationIgnored private var lastPublished: Published?
    /// `graph` came from the backend since launch. Weeks for friends are encrypted for the followers in it, so sending them
    /// before it is there would shut the followers out.
    @ObservationIgnored private var followsLoaded = false
    /// Whether the profile reached the backend since launch. Readers drop weeks and follows that no profile vouches
    /// for (`CommunityRecords`, `FollowRecords`), so a profile whose save failed goes again on the next refresh.
    @ObservationIgnored private var profileSent = false
    /// The profile send after a Settings change, waiting for the typing to stop.
    @ObservationIgnored private var pendingProfile: Task<Void, Never>?
    /// `deleteMyData` is running: nothing is sent, or it would outlive the delete under an ID that is then retired.
    @ObservationIgnored private var deleting = false

    private static let profileKey = "community.profile.v1"

    init(demo: Bool, now: @escaping () -> Date = Date.init) {
        self.now = now
        self.demo = demo
        isOffered = CloudKitCommunityService.isEnabled || (demo && !AppBuild.isStore)
        if demo {
            service = InMemoryCommunityService.demo(now: now())
            profile = CommunityDemo.me
        } else {
            service = CloudKitCommunityService()
            profile = UserDefaults.standard.data(forKey: Self.profileKey)
                .flatMap { try? JSONDecoder().decode(PlayerShareProfile.self, from: $0) }
        }
        availability = service.availability
    }

    /// Called once the settings are loaded and after a restore: the settings' community ID wins, and
    /// versions that kept it only in the stored profile hand it over.
    func attach(to app: AppModel) {
        self.app = app
        guard !demo else { return }
        let resolved = CommunityIdentity.resolve(settingsID: app.settings.communityPlayerID, stored: profile)
        if resolved.profile != profile { store(resolved.profile) }
        if resolved.id != app.settings.communityPlayerID {
            app.updateWithoutReindex { $0.communityPlayerID = resolved.id }
        }
    }

    var isSharing: Bool { isOffered && profile?.sharing.sharesAnything == true && profile?.consentedAt != nil }
    /// Medians of competitions are for players who share in their own: nothing is seen without giving.
    var sharesInCompetition: Bool { isSharing && profile?.sharing.appearInCompetition == true }
    /// An ID from a backup with nothing shared from this phone yet: records shared under it may still
    /// exist, and the player can delete them.
    var hasEarlierSharing: Bool { !demo && !isSharing && app?.settings.communityPlayerID != nil }
    private var blocked: Set<UUID> { app?.settings.communityBlocked ?? [] }

    /// Monday of the first week in the comparison window, as the shared weeks carry their Mondays.
    var since: Date {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now())?.start ?? now()
        let first = calendar.date(byAdding: .weekOfYear, value: -(LeagueComparison.defaultWeeks - 1), to: thisWeek) ?? thisWeek
        return CommunityRecords.canonicalWeekStart(of: first, in: calendar)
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
        guard isOffered, let normalized = CommunityHandle.normalize(handle) else { return }
        let base = profile ?? PlayerShareProfile(id: settings.communityPlayerID ?? UUID(), handle: normalized)
        var updated = base.updated(from: settings)
        updated.handle = normalized
        updated.sharing = sharing
        updated.consentedAt = updated.consentedAt ?? consented
        store(updated)
        profileSent = false
        await run { try await self.sendProfile(updated) }
    }

    /// Country, competition, club or position changed in Settings. The consent covers sharing them, so while the player
    /// shares, the profile follows and the following weeks count for the new competition. Typing a club name changes
    /// the settings on every key, so the profile goes once the typing stops.
    func settingsChanged(_ settings: AppSettings) {
        guard !demo, let current = profile, isSharing else { return }
        let updated = current.updated(from: settings)
        guard updated != current else { return }
        store(updated)
        profileSent = false
        lastPublished = nil
        if updated.groupKey != current.groupKey {
            groupProfiles = []
            groupWeeks = []
        }
        pendingProfile?.cancel()
        pendingProfile = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled, let self, let profile = self.profile, self.isSharing else { return }
            do {
                if !self.profileSent { try await self.sendProfile(profile) }
                if let summaries = self.app?.summaries { try await self.sendWeeks(summaries) }
            } catch {
                // Quiet, as after a session sync: the Community tab sends both again (`profileSent`, `lastPublished`).
            }
        }
    }

    private func sendProfile(_ profile: PlayerShareProfile) async throws {
        guard !deleting else { return }
        let published = try await CommunityIdentity.publish(profile, to: service)
        if published.id != profile.id {
            store(published)
            lastPublished = nil
        }
        profileSent = true
    }

    /// Publishes the last weeks of the player's own sessions (totals only, no heart rate).
    func publishWeeks(from summaries: [SessionSummary]) async {
        await run { try await self.sendWeeks(summaries) }
    }

    /// After a session synced. A failure stays quiet: the Community tab sends the weeks again.
    func publishWeeksQuietly(from summaries: [SessionSummary]) async {
        try? await sendWeeks(summaries)
    }

    private func sendWeeks(_ summaries: [SessionSummary]) async throws {
        guard !demo, !deleting, isSharing else { return }
        if !followsLoaded { try await loadFollows() }
        guard !deleting, let profile, isSharing else { return }
        let weeks = SharedWeekStats.recentWeeks(summaries, playerID: profile.id, now: now(), count: LeagueComparison.defaultWeeks,
                                                calendar: calendar)
        let followers = graph.followers(profile.id)
        let sending = Published(groupKey: profile.groupKey, inComparison: profile.isInCompetitionComparison, weeks: weeks,
                                followers: Set(followers))
        if lastPublished == sending { return }
        try await service.publish(weeks, for: profile)
        try await service.shareWithFriends(weeks, from: profile, followers: followers)
        lastPublished = sending
    }

    /// After the followers changed: the weeks are encrypted again, for the followers there are now.
    private func resendWeeks() async throws {
        if let summaries = app?.summaries { try await sendWeeks(summaries) }
    }

    private func loadFollows() async throws {
        guard let me = profile?.id else { return }
        let follows = try await service.follows(of: me, blocking: blocked)
        guard profile?.id == me else { return }
        graph = follows.graph
        for p in CommunityFilter.visible(follows.players, to: me, blocked: blocked) { known[p.id] = p }
        followsLoaded = true
    }

    /// Every screen of the tab refreshes when it appears; why sharing is off is already in the tab's footer.
    func refresh() async {
        availability = await service.checkAvailability()
        guard let stored = profile, isSharing else { return }
        followsLoaded = false
        await run(passive: true) {
            if !self.demo, !self.profileSent { try await self.sendProfile(stored) }
            // A backup from another Apple ID continues under a new ID (`CommunityIdentity.publish`).
            guard let profile = self.profile else { return }
            // Sending is apart from reading: a week that cannot be written must not stop the tables and follows loading.
            if let summaries = self.app?.summaries { try? await self.sendWeeks(summaries) }
            if let key = profile.groupKey, profile.sharing.appearInCompetition {
                let group = try await self.service.competition(key, since: self.since)
                self.groupProfiles = CommunityFilter.visible(group.profiles, to: profile.id, blocked: self.blocked)
                self.groupWeeks = group.weeks
                self.competitionMedians = try await self.service.competitionMedians(since: self.since)
            }
            if !self.followsLoaded { try await self.loadFollows() }
            let following = self.graph.following(profile.id)
            var weeks = Dictionary(following.map { ($0, [SharedWeekStats]()) }, uniquingKeysWith: { first, _ in first })
            if !following.isEmpty {
                for week in try await self.service.friendWeeks(of: following, for: profile.id, since: self.since) {
                    weeks[week.playerID, default: []].append(week)
                }
            }
            self.friendWeeks = weeks
            let unnamed = self.blocked.filter { self.known[$0] == nil }
            if !unnamed.isEmpty {
                for p in try await self.service.profiles(Array(unnamed)) { self.known[p.id] = p }
            }
        }
    }

    /// Stops sharing and removes everything the player shared. A later opt-in starts under a new ID, even after an
    /// older backup is restored, so what other players' records still say about the old one is tied to nobody.
    func deleteMyData() async {
        guard let id = profile?.id ?? app?.settings.communityPlayerID else { return }
        deleting = true
        defer { deleting = false }
        pendingProfile?.cancel()
        do {
            try await service.deleteAll(for: id)
            // A send that was already under way when the delete started may have saved after its query.
            try? await service.deleteAll(for: id)
        } catch CommunityError.notConfigured {
            // A build without a backend never shared anything.
        } catch {
            message = CommunityError.message(for: error)
            return
        }
        graph = FollowGraph()
        groupProfiles = []
        groupWeeks = []
        competitionMedians = []
        friendWeeks = [:]
        known = [:]
        lastPublished = nil
        followsLoaded = false
        store(nil)
        app?.updateWithoutReindex { CommunityIdentity.retire(id, in: &$0) }
    }

    // MARK: Friends

    func search(_ query: String) async -> [PlayerShareProfile] {
        guard let me = profile?.id else { return [] }
        var found: [PlayerShareProfile] = []
        await run { found = try await self.service.search(query, excluding: me) }
        found = CommunityFilter.visible(found, to: me, blocked: blocked)
        for p in found { known[p.id] = p }
        return found
    }

    func requestFollow(_ target: PlayerShareProfile) async {
        guard let me = profile?.id else { return }
        let previous = graph.requests.first { $0.from == me && $0.to == target.id }
        do {
            let request = try graph.request(from: me, to: target.id, targetAccepts: target.sharing.acceptFollowRequests, now: now())
            known[target.id] = target
            await run {
                if let previous, previous.id != request.id { try await self.service.withdraw(previous) }
                try await self.service.send(request)
            }
        } catch let error as FollowError {
            message = error.message
        } catch {}
    }

    func respond(_ request: FollowRequest, accept: Bool) async {
        guard let me = profile?.id else { return }
        do {
            try graph.respond(request.id, by: me, accept: accept)
            await run {
                try await self.service.answer(request, accept: accept)
                if accept { try await self.resendWeeks() }
            }
        } catch let error as FollowError {
            message = error.message
        } catch {}
    }

    func unfollow(_ target: UUID) async {
        guard let me = profile?.id else { return }
        let request = graph.requests.first { $0.from == me && $0.to == target }
        graph.unfollow(follower: me, target: target)
        friendWeeks[target] = nil
        guard let request else { return }
        await run { try await self.service.withdraw(request) }
    }

    /// The follower's request is theirs: removing them is a decline the player writes.
    func removeFollower(_ follower: UUID) async {
        guard let me = profile?.id else { return }
        let request = graph.requests.first { $0.from == follower && $0.to == me }
        graph.removeFollower(follower, of: me)
        guard let request else { return }
        await run {
            try await self.service.answer(request, accept: false)
            try await self.resendWeeks()
        }
    }

    /// `true` when the report was sent.
    func report(_ player: UUID, reason: PlayerReport.Reason) async -> Bool {
        guard let me = profile?.id else { return false }
        var sent = false
        await run {
            try await self.service.report(PlayerReport(by: me, about: player, reason: reason, date: self.now()))
            sent = true
        }
        return sent
    }

    var blockedPlayers: [UUID] { blocked.sorted { handle($0) < handle($1) } }

    /// They can ask to follow again and are back in the comparison; follows from before stay ended.
    func unblock(_ player: UUID) async {
        guard let me = profile?.id else { return }
        graph.unblock(player, by: me)
        app?.updateWithoutReindex { _ = $0.communityBlocked.remove(player) }
        await refresh()
    }

    /// Only this phone (and its backups) knows the block; the blocked player's requests go unanswered.
    func block(_ player: UUID) async {
        guard let me = profile?.id else { return }
        let mine = graph.requests.first { $0.from == me && $0.to == player }
        let theirs = graph.requests.first { $0.from == player && $0.to == me && $0.status == .accepted }
        graph.block(player, by: me)
        friendWeeks[player] = nil
        groupProfiles.removeAll { $0.id == player }
        app?.updateWithoutReindex { _ = $0.communityBlocked.insert(player) }
        await run {
            if let mine { try await self.service.withdraw(mine) }
            if let theirs {
                try await self.service.answer(theirs, accept: false)
                try await self.resendWeeks()
            }
        }
    }

    func weeks(of friend: UUID) -> [SharedWeekStats] {
        guard let me = profile?.id, graph.canSee(viewer: me, target: friend) else { return [] }
        return friendWeeks[friend] ?? []
    }

    // MARK: Private

    private func store(_ updated: PlayerShareProfile?) {
        if updated?.id != profile?.id {
            profileSent = false
            followsLoaded = false
        }
        profile = updated
        guard !demo else { return }
        if let updated, let data = try? JSONEncoder().encode(updated) {
            UserDefaults.standard.set(data, forKey: Self.profileKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.profileKey)
        }
        if let id = updated?.id, let app, app.settings.communityPlayerID != id {
            app.updateWithoutReindex { $0.communityPlayerID = id }
        }
    }

    /// `passive`: a refresh the player did not ask for, which never clears a message an action left.
    private func run(passive: Bool = false, _ work: () async throws -> Void) async {
        do {
            try await work()
        } catch {
            if let text = passive ? CommunityError.refreshMessage(for: error) : CommunityError.message(for: error) {
                message = text
            }
        }
    }
}
