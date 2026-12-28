@testable import AppCore
import Foundation
import Testing

/// The community rules every backend follows, on the in-memory one: only a record's creator changes
/// it, readers drop records made by the wrong account, deletion leaves nothing that names the player.
struct CommunityServiceTests {
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    private struct Client {
        let service: InMemoryCommunityService
        let profile: PlayerShareProfile
        var id: UUID { profile.id }
    }

    /// A player signed in to their own account on `store`, profile published.
    private func client(_ handle: String, on store: InMemoryCommunityStore, competition: String = "I. A třída") async throws -> Client {
        let profile = PlayerShareProfile(handle: handle, country: "CZ", competition: competition,
                                         sharing: SharingOptions(appearInCompetition: true, acceptFollowRequests: true), consentedAt: now)
        let service = InMemoryCommunityService(store: store, account: "account" + handle)
        try await service.publish(profile)
        return Client(service: service, profile: profile)
    }

    private func week(_ player: UUID, start: Date, distance: Double = 9_500, topSpeed: Double = 8.2) -> SharedWeekStats {
        SharedWeekStats(playerID: player, weekStart: start, minutes: 90, distanceMeters: distance, highSpeedMeters: 400, sprints: 3,
                        topSpeed: topSpeed, accelerations: 20, sessions: 1, matches: 1,
                        matchTotals: SharedMatchTotals(minutes: 90, distanceMeters: distance, highSpeedMeters: 400, sprints: 3,
                                                       accelerations: 20, topSpeed: topSpeed))
    }

    /// The player's weeks as the comparison shows them.
    private func sharedWeeks(_ client: Client, since: Date) async throws -> [SharedWeekStats] {
        let key = try #require(client.profile.groupKey)
        return try await client.service.competition(key, since: since).weeks.filter { $0.playerID == client.id }.sorted { $0.weekStart < $1.weekStart }
    }

    @Test func theAnswerIsTheAskedPlayersOwnRecord() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        var graph = FollowGraph()
        let request = try graph.request(from: anna.id, to: bara.id, targetAccepts: true, now: now)
        try await anna.service.send(request)

        let incoming = try await bara.service.follows(of: bara.id, blocking: []).graph.incoming(bara.id)
        #expect(incoming.map(\.id) == [request.id])
        await #expect(throws: CommunityError.notOwner) { try await bara.service.withdraw(request) }
        try await bara.service.answer(request, accept: true)

        let seen = try await anna.service.follows(of: anna.id, blocking: [])
        #expect(seen.graph.following(anna.id) == [bara.id])
        #expect(seen.players.map(\.handle) == ["#Bara"])
    }

    @Test func anAnswerFromTheAskingAccountDoesNotCount() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        let request = FollowRequest(from: anna.id, to: bara.id, date: now)
        try await anna.service.send(request)
        try await anna.service.answer(request, accept: true)

        let graph = try await anna.service.follows(of: anna.id, blocking: []).graph
        #expect(graph.following(anna.id).isEmpty)
        #expect(graph.outgoing(anna.id).map(\.id) == [request.id])
    }

    @Test func nobodyChangesAnotherAccountsRecords() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        try await anna.service.publish([week(anna.id, start: now)], for: anna.profile)

        var taken = bara.profile
        taken.id = anna.id
        await #expect(throws: CommunityError.notOwner) { try await bara.service.publish(taken) }
        try await bara.service.publish([week(anna.id, start: now, distance: 12_000)], for: anna.profile)
        let kept = try await sharedWeeks(anna, since: .distantPast)
        #expect(kept.map(\.distanceMeters) == [9_500])
        try await bara.service.deleteAll(for: anna.id)
        let left = await store.count(createdBy: "account#Anna")
        #expect(left == 2)
    }

    @Test func recordsNamingAnotherPlayerAreIgnored() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        let cyril = try await client("#Cyril", on: store)
        let earlier = now.addingTimeInterval(-7 * 86_400)
        try await anna.service.publish([week(anna.id, start: now)], for: anna.profile)
        try await cyril.service.publish([week(anna.id, start: earlier, distance: 11_000)], for: anna.profile)
        try await cyril.service.send(FollowRequest(from: anna.id, to: bara.id, date: now))

        let key = try #require(anna.profile.groupKey)
        let weeks = try await bara.service.competition(key, since: earlier).weeks
        #expect(weeks.map(\.weekStart) == [CommunityRecords.canonicalWeekStart(now)])
        let incoming = try await bara.service.follows(of: bara.id, blocking: []).graph.incoming(bara.id)
        #expect(incoming.isEmpty)
    }

    @Test func impossibleNumbersAreIgnored() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        try await anna.service.publish([week(anna.id, start: now, distance: 20_000)], for: anna.profile)
        try await bara.service.publish([week(bara.id, start: now, topSpeed: 50 / 3.6)], for: bara.profile)

        let key = try #require(anna.profile.groupKey)
        let weeks = try await anna.service.competition(key, since: now).weeks
        #expect(weeks.isEmpty)
        #expect(CommunityRecords.isPlausible(week(anna.id, start: now)))
        #expect(!CommunityRecords.isPlausible(week(anna.id, start: now, distance: -1)))
        #expect(!CommunityRecords.isPlausible(week(anna.id, start: now, distance: .nan)))
    }

    @Test func askingAgainAfterADeclineIsANewRequest() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        var graph = FollowGraph()
        let first = try graph.request(from: anna.id, to: bara.id, targetAccepts: true, now: now)
        try await anna.service.send(first)
        try await bara.service.answer(first, accept: false)
        let declined = try await anna.service.follows(of: anna.id, blocking: []).graph
        #expect(declined.requests.map(\.status) == [.declined])

        graph = declined
        let second = try graph.request(from: anna.id, to: bara.id, targetAccepts: true, now: now.addingTimeInterval(60))
        #expect(second.id != first.id)
        #expect(graph.requests.count == 1)
        try await anna.service.withdraw(first)
        try await anna.service.send(second)

        let incoming = try await bara.service.follows(of: bara.id, blocking: []).graph.incoming(bara.id)
        #expect(incoming.map(\.id) == [second.id])
        let baraRecords = await store.count(createdBy: "account#Bara")
        #expect(baraRecords == 1)
    }

    @Test func removingAFollowerAndBlockingWriteOnlyOwnRecords() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        let cyril = try await client("#Cyril", on: store)
        let follow = FollowRequest(from: anna.id, to: bara.id, date: now)
        try await anna.service.send(follow)
        try await bara.service.answer(follow, accept: true)
        try await bara.service.answer(follow, accept: false)
        let following = try await anna.service.follows(of: anna.id, blocking: []).graph.following(anna.id)
        #expect(following.isEmpty)

        let pest = FollowRequest(from: cyril.id, to: bara.id, date: now)
        try await cyril.service.send(pest)
        try await bara.service.answer(pest, accept: false)
        let graph = try await bara.service.follows(of: bara.id, blocking: [cyril.id]).graph
        #expect(!graph.requests.contains { $0.from == cyril.id })
        #expect(graph.blocks.map(\.blocked) == [cyril.id])
        let cyrilsRequest = await store.count(naming: cyril.id)
        #expect(cyrilsRequest == 2)
    }

    @Test func deletingLeavesNothingThatNamesThePlayer() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        let toBara = FollowRequest(from: anna.id, to: bara.id, date: now)
        let toAnna = FollowRequest(from: bara.id, to: anna.id, date: now)
        try await anna.service.send(toBara)
        try await bara.service.send(toAnna)
        try await bara.service.answer(toBara, accept: true)
        try await anna.service.answer(toAnna, accept: true)
        try await anna.service.publish([week(anna.id, start: now)], for: anna.profile)

        try await anna.service.deleteAll(for: anna.id)
        let annasRecords = await store.count(createdBy: "account#Anna")
        #expect(annasRecords == 0)
        // Bara's request to Anna and Bara's answer to Anna's request: only Bara may delete them.
        let naming = await store.count(naming: anna.id)
        #expect(naming == 1)
        let barasBefore = await store.count(createdBy: "account#Bara")
        #expect(barasBefore == 3)

        let seen = try await bara.service.follows(of: bara.id, blocking: [])
        #expect(seen.graph.requests.isEmpty)
        #expect(seen.players.isEmpty)
        let namingAfter = await store.count(naming: anna.id)
        #expect(namingAfter == 0)
        let barasAfter = await store.count(createdBy: "account#Bara")
        #expect(barasAfter == 1)
    }

    @Test func aBackupFromAnotherAccountContinuesUnderANewID() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let otherAppleID = InMemoryCommunityService(store: store, account: "another iCloud account")
        let fresh = UUID()
        let published = try await CommunityIdentity.publish(anna.profile, to: otherAppleID, newID: { fresh })
        #expect(published.id == fresh)
        #expect(published.handle == anna.profile.handle)
        let same = try await CommunityIdentity.publish(anna.profile, to: anna.service, newID: { UUID() })
        #expect(same.id == anna.id)
    }

    /// After "delete everything" and the restore of a backup made before it, the next opt-in publishes under a new ID:
    /// Bara's request to the old one, which only Bara may delete, stays tied to nobody.
    @Test func optingInAgainAfterDeletingStartsANewIDEvenAfterAnOlderRestore() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        try await bara.service.send(FollowRequest(from: bara.id, to: anna.id, date: now))
        var settings = AppSettings()
        settings.communityPlayerID = anna.id
        let backup = BackupContents(createdAt: now, appVersion: "0.1.0", settings: settings)

        try await anna.service.deleteAll(for: anna.id)
        CommunityIdentity.retire(anna.id, in: &settings)
        settings = BackupMerge.merge(backup, existingSessionIDs: [], settings: settings, wellness: [], morningHRV: [], fixtures: [],
                                     warmUps: [], settingsChoice: .keepCurrent).settings
        // The opt-in takes the settings' ID when there is one (`CommunityModel.enable`).
        var again = anna.profile
        again.id = settings.communityPlayerID ?? UUID()
        let published = try await CommunityIdentity.publish(again, to: anna.service)
        #expect(published.id != anna.id)
        let seen = try await bara.service.follows(of: bara.id, blocking: [])
        #expect(seen.graph.requests.isEmpty)
    }

    /// The consent covers club, competition and position: after a change in Settings the shared profile carries the new
    /// ones and the recent weeks move to the new competition with it. Nothing else from Settings enters the profile.
    @Test func settingsChangesReachTheSharedProfileAndItsWeeks() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let weeks = [week(anna.id, start: now)]
        try await anna.service.publish(weeks, for: anna.profile)
        var settings = AppSettings()
        settings.country = "CZ"
        settings.competition = "Krajský přebor"
        settings.club = "SK Nové Město"
        settings.position = .defender
        settings.birthYear = 1990
        settings.cardName = "Anna Nováková"

        let moved = anna.profile.updated(from: settings)
        var expected = anna.profile
        expected.competition = "Krajský přebor"
        expected.club = "SK Nové Město"
        expected.position = .defender
        #expect(moved == expected)
        #expect(anna.profile.updated(from: settings).updated(from: settings) == moved)

        try await anna.service.publish(moved)
        try await anna.service.publish(weeks, for: moved)
        let newKey = try #require(moved.groupKey), oldKey = try #require(anna.profile.groupKey)
        let since = now.addingTimeInterval(-86_400)
        let current = try await anna.service.competition(newKey, since: since)
        #expect(current.profiles.map(\.id) == [anna.id] && current.weeks.count == 1)
        let before = try await anna.service.competition(oldKey, since: since)
        #expect(before.profiles.isEmpty && before.weeks.isEmpty)
    }

    @Test func theIDComesFromSettingsAndOlderVersionsHandItOver() {
        let stored = PlayerShareProfile(handle: "#Anna")
        let older = CommunityIdentity.resolve(settingsID: nil, stored: stored)
        #expect(older.id == stored.id)
        let fromSettings = UUID()
        let restored = CommunityIdentity.resolve(settingsID: fromSettings, stored: nil)
        #expect(restored.id == fromSettings)
        #expect(restored.profile == nil)
        let both = CommunityIdentity.resolve(settingsID: fromSettings, stored: stored)
        #expect(both.profile?.id == fromSettings)
        let none = CommunityIdentity.resolve(settingsID: nil, stored: nil)
        #expect(none.id == nil)
    }

    @Test func mediansComeFromTheServiceOnTheLevelsRules() async throws {
        let service = InMemoryCommunityService.demo(now: now)
        let since = now.addingTimeInterval(-Double(LeagueComparison.defaultWeeks) * 7 * 86_400)
        let medians = try await service.competitionMedians(since: since)
        let expected = LeagueLevels.competitions(profiles: CommunityDemo.profiles + CommunityDemo.otherProfiles,
                                                 weeks: CommunityDemo.weeks(now: now) + CommunityDemo.otherWeeks(now: now), since: since)
        #expect(!medians.isEmpty)
        #expect(medians.map(\.key) == expected.map(\.key))
        #expect(medians.map(\.players) == expected.map(\.players))
        // The same weeks in another order: sums may differ in the last digit.
        for (served, computed) in zip(medians, expected) {
            for metric in LeagueLevels.metrics {
                let a = served.median(metric) ?? -1, b = computed.median(metric) ?? -2
                #expect(abs(a - b) <= 1e-9 * max(1, abs(b)), "\(served.key) \(metric)")
            }
        }
    }

    @Test func mediansTravelAsSummaryRecords() throws {
        let medians = CompetitionMedians(key: "cz|divize d", name: "Divize D", country: "CZ", players: 8,
                                         medians: [.distance: 10_300, .topSpeed: 8.4], spreads: [.distance: 420])
        let data = try JSONEncoder().encode([medians])
        let decoded = try JSONDecoder().decode([CompetitionMedians].self, from: data)
        #expect(decoded == [medians])
        let newer = Data(#"{"schemaVersion": 99, "key": "x", "name": "X", "players": 5}"#.utf8)
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(CompetitionMedians.self, from: newer) }
    }

    @Test func theDemoBackendShowsTheDemoFollows() async throws {
        let me = CommunityDemo.meID
        let graph = try await InMemoryCommunityService.demo(now: now).follows(of: me, blocking: []).graph
        #expect(graph.following(me) == [CommunityDemo.petrID])
        #expect(Set(graph.followers(me)) == [CommunityDemo.petrID, CommunityDemo.tomasID])
        #expect(graph.incoming(me).map(\.from) == [CommunityDemo.jakubID])
        #expect(graph.outgoing(me).map(\.to) == [CommunityDemo.ondraID])
    }

    @Test func aBackendThatIsOffSaysSo() async {
        let off = InMemoryCommunityService(account: "a", availability: .notConfigured)
        await #expect(throws: CommunityError.notConfigured) { try await off.publish(PlayerShareProfile(handle: "#Anna")) }
        let signedOut = InMemoryCommunityService(account: "a", availability: .notSignedIn)
        await #expect(throws: CommunityError.notSignedIn) { try await signedOut.follows(of: UUID(), blocking: []) }
    }

    /// The Community tab shows one alert for all its screens and refreshes on every visit; why sharing is off is
    /// already in the tab's footer, so a refresh does not repeat it, while what the player tapped still says it.
    @Test func aRefreshDoesNotRepeatWhatTheTabAlreadySays() {
        for language in AppLanguage.allCases {
            let s = L10n.communityStrings(language)
            let notConfigured = CommunityError.refreshMessage(for: CommunityError.notConfigured, language: language)
            let notSignedIn = CommunityError.refreshMessage(for: CommunityError.notSignedIn, language: language)
            #expect(notConfigured == nil, "\(language)")
            #expect(notSignedIn == nil, "\(language)")
            let busy = CommunityError.refreshMessage(for: CommunityError.rateLimited(retryAfter: 30), language: language)
            #expect(busy == s.communityBusy, "\(language)")
            let offline = CommunityError.refreshMessage(for: CocoaError(.featureUnsupported), language: language)
            #expect(offline == s.communityUnreachable, "\(language)")
            #expect(CommunityError.message(for: CommunityError.notConfigured, language: language) == s.sharingNeedsICloud)
        }
    }

    // MARK: One record per week, in every time zone

    private func zone(_ id: String) -> Calendar { Trends.weekCalendar(timeZone: TimeZone(identifier: id)!) }

    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func utcDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
        utc.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func match(at start: Date) -> SessionSummary {
        let record = DemoData.session(kind: .match, startDate: start, effort: 7, seed: 3)
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                        context: AnalysisContext(currentYear: 2026)))
    }

    /// Monday 30 Nov 2026 is the Monday of the week of the match on Wed 2 Dec.
    @Test func aWeekIsTheSameMondayInEveryTimeZone() {
        let monday = utcDate(2026, 11, 30)
        let summaries = [match(at: utcDate(2026, 12, 2, 12))]
        let now = utcDate(2026, 12, 3, 12)
        for id in ["Europe/Prague", "Europe/Athens", "Europe/Lisbon", "America/Los_Angeles", "Pacific/Auckland", "Pacific/Kiritimati",
                   "Pacific/Pago_Pago"] {
            let weeks = SharedWeekStats.recentWeeks(summaries, playerID: CommunityDemo.meID, now: now, count: 3, calendar: zone(id))
            #expect(weeks.map(\.weekStart) == [monday.addingTimeInterval(-14 * 86_400), monday.addingTimeInterval(-7 * 86_400), monday], "\(id)")
            #expect(weeks.last?.matches == 1, "\(id)")
        }
    }

    @Test func oldRecordsMapToTheirMondayWhateverTheZone() {
        let monday = utcDate(2026, 11, 30)
        for id in ["Europe/Prague", "Europe/Athens", "Europe/Lisbon", "America/Los_Angeles", "Pacific/Auckland", "Pacific/Kiritimati",
                   "Pacific/Pago_Pago", "Pacific/Honolulu"] {
            let oldStart = zone(id).date(from: DateComponents(year: 2026, month: 11, day: 30))!
            #expect(CommunityRecords.canonicalWeekStart(oldStart) == monday, "\(id)")
            #expect(CommunityRecords.canonicalWeekStart(of: oldStart, in: zone(id)) == monday, "\(id)")
        }
        #expect(CommunityRecords.canonicalWeekStart(monday) == monday)
    }

    /// The same sessions sent from Prague and from Athens write the same records, so a trip does not add weeks.
    @Test func aTripDoesNotDoubleTheWeeks() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let summaries = [match(at: utcDate(2026, 12, 2, 12)), match(at: utcDate(2026, 11, 25, 12))]
        let today = utcDate(2026, 12, 3, 12)
        for id in ["Europe/Prague", "Europe/Athens", "Europe/Lisbon"] {
            let weeks = SharedWeekStats.recentWeeks(summaries, playerID: anna.id, now: today, count: 6, calendar: zone(id))
            try await anna.service.publish(weeks, for: anna.profile)
        }
        let records = await store.count(createdBy: "account#Anna")
        #expect(records == 1 + 6)
        let read = try await sharedWeeks(anna, since: utcDate(2026, 10, 26))
        #expect(read.count == 6)
        #expect(read.reduce(0) { $0 + $1.matches } == 2)
    }

    /// Records written before the name was zone-free: Monday 00:00 in the writer's zone, under a name of its own.
    @Test func oldRecordsOfOneWeekCountOnce() throws {
        let anna = PlayerShareProfile(handle: "#Anna", country: "CZ", competition: "A", consentedAt: now)
        let owner = [OwnedRecord(anna, creator: "annaAccount")]
        let monday = utcDate(2026, 11, 30)
        let prague = zone("Europe/Prague").date(from: DateComponents(year: 2026, month: 11, day: 30))!
        let athens = zone("Europe/Athens").date(from: DateComponents(year: 2026, month: 11, day: 30))!
        func record(_ start: Date, minutes: Double) -> OwnedRecord<SharedWeekStats> {
            var w = week(anna.id, start: start)
            w.minutes = minutes
            return OwnedRecord(w, creator: "annaAccount")
        }
        let read = CommunityRecords.verifiedWeeks([record(prague, minutes: 60), record(monday, minutes: 90), record(athens, minutes: 75)],
                                                  players: owner)
        #expect(read.count == 1)
        #expect(read.first?.weekStart == monday)
        #expect(read.first?.minutes == 90)

        let onlyOld = CommunityRecords.verifiedWeeks([record(prague, minutes: 60), record(athens, minutes: 75)], players: owner)
        #expect(onlyOld.map(\.minutes) == [75])
        #expect(onlyOld.map(\.weekStart) == [monday])
    }

    @Test func aReaderInAnotherZoneKeepsTheWeekAtTheEdgeOfTheWindow() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let monday = utcDate(2026, 11, 30)
        try await anna.service.publish([week(anna.id, start: monday)], for: anna.profile)
        for id in ["Europe/Prague", "America/Los_Angeles", "Pacific/Kiritimati"] {
            let calendar = zone(id)
            let since = CommunityRecords.canonicalWeekStart(of: calendar.date(from: DateComponents(year: 2026, month: 11, day: 30))!, in: calendar)
            let weeks = try await sharedWeeks(anna, since: since)
            #expect(weeks.count == 1, "\(id)")
        }
    }

    // MARK: A foreign record does not stop the rest

    @Test func aWeekSomeoneElseCreatedFirstIsSkippedAndTheOthersAreSaved() async throws {
        let store = InMemoryCommunityStore()
        let anna = try await client("#Anna", on: store)
        let bara = try await client("#Bara", on: store)
        let weeks = (0..<4).map { week(anna.id, start: utcDate(2026, 11, 9).addingTimeInterval(Double($0) * 7 * 86_400)) }
        try await bara.service.publish([weeks[1]], for: anna.profile)

        try await anna.service.publish(weeks, for: anna.profile)
        let read = try await sharedWeeks(anna, since: .distantPast)
        #expect(read.map(\.weekStart) == [weeks[0], weeks[2], weeks[3]].map(\.weekStart))
        let key = try #require(anna.profile.groupKey)
        let group = try await anna.service.competition(key, since: .distantPast)
        #expect(group.profiles.map(\.handle) == ["#Anna", "#Bara"])
        #expect(group.weeks.count == 3)
    }
}
