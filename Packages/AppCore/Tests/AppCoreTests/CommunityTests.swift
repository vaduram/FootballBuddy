@testable import AppCore
import Foundation
import Testing

struct CommunityTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    private var since: Date {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        return calendar.date(byAdding: .weekOfYear, value: -(LeagueComparison.defaultWeeks - 1), to: thisWeek)!
    }

    /// A week of `minutes` of matches (and the same again in the base totals, as a shared week has).
    private func week(_ id: UUID, minutes: Double = 270, distance: Double, highSpeed: Double = 1200, sprints: Int = 9,
                      topSpeed: Double = 8, accelerations: Int = 60) -> SharedWeekStats {
        SharedWeekStats(playerID: id, weekStart: since, minutes: minutes, distanceMeters: distance, highSpeedMeters: highSpeed,
                        sprints: sprints, topSpeed: topSpeed, accelerations: accelerations, sessions: 3, matches: 3,
                        matchTotals: SharedMatchTotals(minutes: minutes, distanceMeters: distance, highSpeedMeters: highSpeed,
                                                       sprints: sprints, accelerations: accelerations, topSpeed: topSpeed))
    }

    private func table() -> LeagueTable {
        LeagueComparison.table(profiles: CommunityDemo.profiles, weeks: CommunityDemo.weeks(now: now, calendar: calendar), since: since)
    }

    @Test func handlesAreNormalisedAndValidated() {
        let martin = CommunityHandle.normalize("Martin V")
        let czech = CommunityHandle.normalize("#Tomáš_Dvořák")
        let short = CommunityHandle.normalize("ab")
        let symbols = CommunityHandle.normalize("x!@ $y*z")
        #expect(martin == "#MartinV")
        #expect(czech == "#Tomas_Dvorak")
        #expect(short == nil)
        #expect(symbols == "#xyz")
    }

    @Test func shortIDIsStableAndReadable() {
        let id = UUID(uuidString: "6F1C2A10-0000-4000-8000-0000000000A1")!
        let first = CommunityHandle.shortID(id)
        let again = CommunityHandle.shortID(id)
        #expect(first == again)
        #expect(first.hasPrefix("FB-"))
        #expect(first.count == 9)
        #expect(!first.dropFirst(3).contains { "ILOU".contains($0) })
    }

    @Test func weekStatsComeFromSummariesWithoutHeartRate() throws {
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        let match = DemoData.session(kind: .match, startDate: weekStart.addingTimeInterval(86_400 * 2), effort: 7, seed: 3)
        let summary = SessionSummary(record: match, analysis: SessionAnalysis(record: match, settings: AppSettings(), context: AnalysisContext(currentYear: 2026)))
        let week = SharedWeekStats.from([summary], playerID: CommunityDemo.meID, weekStart: weekStart, calendar: calendar)
        #expect(week.sessions == 1)
        #expect(week.matches == 1)
        #expect(week.distanceMeters == summary.meters)
        #expect(week.highSpeedMeters == summary.standardHighSpeedMeters)
        #expect(week.topSpeed == summary.sustainedTopSpeed)
        let encoded = String(decoding: try JSONEncoder().encode(week), as: UTF8.self).lowercased()
        #expect(!encoded.contains("heart"))
        #expect(!encoded.contains("bpm"))
    }

    @Test func theComparisonNeedsACompetitionAsWellAsTheSwitch() {
        var profile = PlayerShareProfile(handle: "#Anna", sharing: SharingOptions(appearInCompetition: true, acceptFollowRequests: true))
        #expect(profile.groupKey == nil)
        #expect(!profile.isInCompetitionComparison)
        profile.competition = "I. A třída"
        #expect(profile.isInCompetitionComparison)
        profile.sharing.appearInCompetition = false
        #expect(!profile.isInCompetitionComparison)
    }

    @Test func goalkeepersAndLowMinutesAreListedButNotRanked() {
        let t = table()
        let lukas = t.standing(CommunityDemo.lukasID)
        let filip = t.standing(CommunityDemo.filipID)
        #expect(lukas?.status == .goalkeeper)
        #expect(lukas?.score == nil)
        if case .notEnoughMinutes(let have, let need)? = filip?.status {
            #expect(have < need)
            #expect(need == LeagueComparison.defaultMinimumMinutes)
        } else {
            Issue.record("Filip should not have enough minutes")
        }
        let rankedCount = t.standings.filter { $0.rank != nil }.count
        #expect(rankedCount == 5)
    }

    @Test func aSmallPositionIsComparedWithEveryoneAdjustedForPosition() throws {
        let me = try #require(table().standing(CommunityDemo.meID))
        #expect(me.scope == .everyone(4))
        let defender = try #require(table().standing(CommunityDemo.jakubID))
        #expect(defender.scope == .everyone(4))
    }

    @Test func fivePlayersInAPositionAreComparedWithinIt() throws {
        let profiles = (0..<5).map { PlayerShareProfile(handle: "#M\($0)", position: .midfielder) }
            + [PlayerShareProfile(handle: "#F", position: .forward)]
        let weeks = profiles.enumerated().map { i, p in week(p.id, distance: 27_000 + Double(i) * 900) }
        let t = LeagueComparison.table(profiles: profiles, weeks: weeks, since: since)
        let midfielder = try #require(t.standing(profiles[0].id))
        let forward = try #require(t.standing(profiles[5].id))
        #expect(midfielder.scope == .position(.midfielder, 4))
        #expect(forward.scope == .everyone(5))
    }

    @Test func theDemoBreakdownShowsWherePointsAreWonAndLost() throws {
        let me = try #require(table().standing(CommunityDemo.meID))
        let distance = try #require(me.metrics.first { $0.metric == .distance }?.z)
        let fast = try #require(me.metrics.first { $0.metric == .highSpeed }?.z)
        #expect(distance > 0.5)
        #expect(fast < 0)
        #expect(me.weakest.first?.metric != .distance)
    }

    @Test func scoreIsFiftyPlusTenTimesTheMeanZ() throws {
        let me = try #require(table().standing(CommunityDemo.meID))
        let zs = me.metrics.compactMap(\.z)
        let exact = try #require(me.exactScore)
        #expect(zs.count == ComparisonMetric.allCases.count)
        #expect(isClose(exact, 50 + 10 * zs.reduce(0, +) / Double(zs.count)))
        #expect((1...99).contains(me.score ?? 0))

        let onlyDistance = LeagueComparison.table(
            profiles: CommunityDemo.profiles, weeks: CommunityDemo.weeks(now: now, calendar: calendar), since: since,
            weights: [.highSpeed: 0, .sprints: 0, .topSpeed: 0, .accelerations: 0])
        let distanceOnly = try #require(onlyDistance.standing(CommunityDemo.meID))
        let distanceZ = try #require(distanceOnly.metrics.first { $0.metric == .distance }?.z)
        #expect(isClose(distanceOnly.exactScore ?? 0, 50 + 10 * distanceZ))
    }

    @Test func metricVerdictsUseHopkinsSteps() {
        func verdict(_ z: Double) -> String? {
            MetricStanding(metric: .distance, value: 0, z: z, weight: 1).verdict(.en)
        }
        #expect(verdict(0.9) == "Clearly above the group (+0.9 SD)")
        #expect(verdict(0.3) == "Above the group (+0.3 SD)")
        #expect(verdict(-0.04) == "About average (±0.0 SD)")
        #expect(verdict(-0.45) == "Below the group (−0.5 SD)")
        #expect(verdict(-1.2) == "Clearly below the group (−1.2 SD)")
        #expect(MetricStanding(metric: .distance, value: 0, z: nil, weight: 1).verdict(.en) == nil)
    }

    @Test func robustCentreUsesMedianAndMADFromFivePlayers() {
        let five = LeagueComparison.Scorer.centre([1, 2, 3, 4, 100])
        #expect(five.middle == 3)
        #expect(isClose(five.spread, 1.4826))
        let four = LeagueComparison.Scorer.centre([1, 2, 3, 6])
        #expect(four.middle == 3)
        #expect(isClose(four.spread, (14.0 / 3).squareRoot()))
    }

    @Test func fewMinutesPullTheZTowardsTheMiddle() throws {
        let profiles = (0..<5).map { PlayerShareProfile(handle: "#P\($0)", position: .midfielder) }
        func weeks(minutesOfBest: Double) -> [SharedWeekStats] {
            profiles.enumerated().map { i, p in
                let minutes = i == 4 ? minutesOfBest : 360
                return week(p.id, minutes: minutes, distance: (9_000 + Double(i) * 400) * minutes / 90,
                            highSpeed: 400 * minutes / 90, sprints: 3, accelerations: 20)
            }
        }
        let few = try #require(LeagueComparison.table(profiles: profiles, weeks: weeks(minutesOfBest: 180), since: since)
            .standing(profiles[4].id)?.metrics.first { $0.metric == .distance }?.z)
        let many = try #require(LeagueComparison.table(profiles: profiles, weeks: weeks(minutesOfBest: 540), since: since)
            .standing(profiles[4].id)?.metrics.first { $0.metric == .distance }?.z)
        #expect(few < many)
    }

    @Test func scoresLessThanThreePointsApartShareARank() {
        let profiles = (0..<5).map { PlayerShareProfile(handle: "#P\($0)", position: .defender) }
        let distances = [10_000.0, 9_950, 9_900, 8_000, 7_000]
        let weeks = zip(profiles, distances).map { p, d in week(p.id, distance: d * 3) }
        let t = LeagueComparison.table(profiles: profiles, weeks: weeks, since: since,
                                       weights: [.highSpeed: 0, .sprints: 0, .topSpeed: 0, .accelerations: 0])
        let ranks = profiles.map { t.standing($0.id)?.rank ?? 0 }
        #expect(ranks[0] == 1)
        #expect(ranks[1] == 1)
        #expect(t.standing(profiles[0].id)?.isLevel == true)
        #expect(ranks[3] > ranks[1])
        let ranked = t.standings.filter { $0.rank != nil }
        #expect(ranked.map { $0.rank ?? 0 } == ranked.map { $0.rank ?? 0 }.sorted())
    }

    @Test func fewerThanFourRankedPlayersGetNoTable() {
        let profiles = (0..<3).map { PlayerShareProfile(handle: "#P\($0)", position: .forward) }
        let weeks = profiles.map { week($0.id, distance: 27_000) }
        let t = LeagueComparison.table(profiles: profiles, weeks: weeks, since: since)
        #expect(t.tooFewRanked)
        #expect(t.standings.allSatisfy { $0.rank == nil && $0.score == nil })
    }

    @Test func weekStatsUseMatchesOfThirtyMinutesOnly() {
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        func summary(_ kind: SessionKind, minutes: Double, meters: Double) -> SessionSummary {
            let record = SessionRecord(kind: kind, startDate: weekStart.addingTimeInterval(86_400))
            var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                             context: AnalysisContext(currentYear: 2026)))
            s.activeSeconds = minutes * 60
            s.meters = meters
            return s
        }
        let week = SharedWeekStats.from([summary(.match, minutes: 90, meters: 9_500), summary(.match, minutes: 20, meters: 2_500),
                                         summary(.training, minutes: 80, meters: 6_000)],
                                        playerID: CommunityDemo.meID, weekStart: weekStart, calendar: calendar)
        #expect(week.matchTotals?.minutes == 90)
        #expect(week.matchTotals?.distanceMeters == 9_500)
        #expect(week.matches == 2)
        #expect(week.sessions == 3)
    }

    @Test func improvementHintOvertakesThePlayerAbove() throws {
        let t = table()
        let me = try #require(t.standing(CommunityDemo.meID))
        let rank = try #require(me.rank)
        try #require(rank > 1, "the demo player is first: the overtaking hint has nothing to show")
        let hint = try #require(LeagueComparison.improvement(for: CommunityDemo.meID, in: t, profiles: CommunityDemo.profiles,
                                                             weeks: CommunityDemo.weeks(now: now, calendar: calendar), since: since))
        let mine = try #require(me.exactScore)
        let above = try #require(t.standings.filter { ($0.exactScore ?? 0) - mine >= LeagueComparison.tieMargin }
            .min { ($0.exactScore ?? 0) < ($1.exactScore ?? 0) })
        let aboveScore = try #require(above.score)
        #expect(hint.steps.count == 1)
        #expect(hint.steps.allSatisfy { $0.target > $0.current })
        #expect(hint.newScore >= aboveScore)
        #expect(hint.overtakes.id == above.id)
        let czech = hint.text(.cs)
        #expect(czech.contains(above.profile.handle))
        #expect(czech.hasPrefix("Zvedni"))
    }

    @Test func leaderGetsNoImprovementHint() throws {
        let t = table()
        let leader = try #require(t.standings.first { $0.rank != nil })
        let hint = LeagueComparison.improvement(for: leader.id, in: t, profiles: CommunityDemo.profiles,
                                                weeks: CommunityDemo.weeks(now: now, calendar: calendar), since: since)
        #expect(hint == nil)
    }

    @Test func followIsOneWayUntilBothAsk() throws {
        var g = FollowGraph()
        let a = UUID(), b = UUID()
        let request = try g.request(from: a, to: b, targetAccepts: true, now: now)
        #expect(g.canSee(viewer: a, target: b) == false)
        try g.respond(request.id, by: b, accept: true)
        #expect(g.canSee(viewer: a, target: b))
        #expect(g.canSee(viewer: b, target: a) == false)
        #expect(g.isMutual(a, b) == false)
        let back = try g.request(from: b, to: a, targetAccepts: true, now: now)
        try g.respond(back.id, by: a, accept: true)
        #expect(g.isMutual(a, b))
    }

    @Test func onlyTheAskedPlayerCanAnswer() throws {
        var g = FollowGraph()
        let a = UUID(), b = UUID()
        let request = try g.request(from: a, to: b, targetAccepts: true, now: now)
        #expect(throws: FollowError.notFound) { try g.respond(request.id, by: a, accept: true) }
        #expect(throws: FollowError.alreadyRequested) { try g.request(from: a, to: b, targetAccepts: true, now: now) }
        try g.respond(request.id, by: b, accept: false)
        let again = try g.request(from: a, to: b, targetAccepts: true, now: now)
        #expect(again.status == .pending)
    }

    @Test func blocksAndSettingsStopRequests() throws {
        var g = FollowGraph()
        let a = UUID(), b = UUID()
        #expect(throws: FollowError.yourself) { try g.request(from: a, to: a, targetAccepts: true, now: now) }
        #expect(throws: FollowError.notAccepting) { try g.request(from: a, to: b, targetAccepts: false, now: now) }
        let request = try g.request(from: a, to: b, targetAccepts: true, now: now)
        try g.respond(request.id, by: b, accept: true)
        g.block(a, by: b)
        #expect(g.following(a).isEmpty)
        #expect(throws: FollowError.blocked) { try g.request(from: a, to: b, targetAccepts: true, now: now) }
        g.forget(b)
        #expect(g.blocks.isEmpty)
    }

    @Test func searchFindsByHandlePrefixOrShortID() {
        let profiles = CommunityDemo.profiles
        let byHandle = CommunityDirectory.search("#pet", in: profiles, excluding: CommunityDemo.meID)
        #expect(byHandle.map(\.handle) == ["#PetrK"])
        let tomas = profiles.first { $0.handle == "#TomasD" }!
        let byID = CommunityDirectory.search(tomas.shortID.lowercased(), in: profiles)
        #expect(byID.map(\.handle) == ["#TomasD"])
        let me = CommunityDirectory.search("#Martin", in: profiles, excluding: CommunityDemo.meID)
        #expect(me.isEmpty)
        var hidden = profiles
        hidden[1].sharing.acceptFollowRequests = false
        let notFound = CommunityDirectory.search("#PetrK", in: hidden)
        #expect(notFound.isEmpty)
    }

    @Test func everyLanguageHasCommunityText() {
        for language in AppLanguage.allCases {
            let s = L10n.communityStrings(language)
            let texts = [s.metricDistance, s.metricHighSpeed, s.metricSprints, s.metricTopSpeed, s.metricAccelerations,
                         s.per90("1 km"), s.scopePosition(3), s.scopeEveryone(4), s.scopeNobody, s.notEnoughMinutes(90, 180),
                         s.goalkeeperNotRanked, s.youLead, s.improve([s.improveStep("Sprints", "12")], "#X"), s.followErrorYourself,
                         s.followErrorAlreadyFollowing, s.followErrorAlreadyRequested, s.followErrorNotAccepting, s.followErrorNotFound]
            #expect(texts.allSatisfy { !$0.isEmpty }, "empty text in \(language)")
            let scope = s.scopePosition(3)
            #expect(scope.contains("3"))
        }
    }

    /// A comparison of running output, never a health verdict.
    @Test func communityTextMakesNoHealthClaims() {
        let forbidden = ["injur", "zraněn", "verletz", "blessure", "lesión", "kontuzj", "health", "zdrav", "gesundheit", "santé", "salud", "zdrowi"]
        for language in AppLanguage.allCases {
            let s = L10n.communityStrings(language)
            let text = [s.scopePosition(3), s.scopeEveryone(4), s.notEnoughMinutes(90, 180), s.goalkeeperNotRanked, s.youLead,
                        s.improve([s.improveStep("Sprints", "12"), s.improveStep("Distance", "9 km")], "#X")].joined(separator: " ").lowercased()
            for phrase in forbidden {
                #expect(!text.contains(phrase), "\(language) says \(phrase)")
            }
        }
    }

    /// Signed out of iCloud is not the build without iCloud: the player is told to sign in, and each other
    /// failure says what happened.
    @Test func eachCommunityErrorHasItsOwnText() {
        struct Offline: Error {}
        let errors: [any Error] = [CommunityError.notConfigured, CommunityError.notSignedIn, CommunityError.rateLimited(retryAfter: 30),
                                   CommunityError.rateLimited(retryAfter: nil), CommunityError.notOwner, Offline()]
        for language in AppLanguage.allCases {
            let s = L10n.communityStrings(language)
            let texts = errors.map { CommunityError.message(for: $0, language: language) }
            #expect(texts == [s.sharingNeedsICloud, s.signInToICloud, s.communityBusy, s.communityBusy, s.notYourRecord,
                              s.communityUnreachable], "\(language)")
            #expect(Set(texts).count == 5, "\(language): \(texts)")
            #expect(s.signInToICloud.contains("iCloud"), "\(language): \(s.signInToICloud)")
        }
        #expect(CommunityError.message(for: CommunityError.notSignedIn, language: .en).contains("sign in to iCloud"))
    }

    /// A week saved again after its match was deleted or shortened under 30 minutes has no match totals. The backend
    /// writes only the fields a record names (CloudKit `.allKeys`), so the record names every match field, empty, and
    /// the league stops counting the old match.
    @Test func aWeekThatLostItsMatchClearsTheMatchFields() {
        let id = UUID()
        let withMatch = week(id, distance: 9_500)
        var without = withMatch
        without.matchTotals = nil
        let full = withMatch.recordFields(groupKey: "cz|i. a trida")
        let cleared = without.recordFields(groupKey: "cz|i. a trida")
        #expect(full.map(\.key) == cleared.map(\.key))
        #expect(full.allSatisfy { $0.value != nil })
        let matchKeys = ["matchMinutes", "matchDistance", "matchHighSpeed", "matchSprints", "matchAccelerations", "matchTopSpeed"]
        #expect(cleared.filter { $0.value == nil }.map(\.key) == matchKeys)
        #expect(full.first { $0.key == "matchSprints" }?.value == .int(9))
    }
}
