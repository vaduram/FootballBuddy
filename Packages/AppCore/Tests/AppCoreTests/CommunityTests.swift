@testable import AppCore
import Foundation
import Testing

struct CommunityTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    private var since: Date {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        return calendar.date(byAdding: .weekOfYear, value: -3, to: thisWeek)!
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
        let encoded = String(decoding: try JSONEncoder().encode(week), as: UTF8.self).lowercased()
        #expect(!encoded.contains("heart"))
        #expect(!encoded.contains("bpm"))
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

    @Test func midfieldersAreComparedWithMidfielders() throws {
        let me = try #require(table().standing(CommunityDemo.meID))
        #expect(me.scope == .position(.midfielder, 2))
        let defender = try #require(table().standing(CommunityDemo.jakubID))
        #expect(defender.scope == .everyone(4))
    }

    @Test func scoreIsTheWeightedMeanOfPercentiles() throws {
        let me = try #require(table().standing(CommunityDemo.meID))
        let percentiles = me.metrics.compactMap(\.percentile)
        let mean = Int((percentiles.reduce(0, +) / Double(percentiles.count)).rounded())
        let score = try #require(me.score)
        #expect(percentiles.count == ComparisonMetric.allCases.count)
        #expect(score == mean)
        #expect((0...100).contains(score))

        let onlyDistance = LeagueComparison.table(
            profiles: CommunityDemo.profiles, weeks: CommunityDemo.weeks(now: now, calendar: calendar), since: since,
            weights: [.highSpeed: 0, .sprints: 0, .topSpeed: 0, .accelerations: 0])
        let distanceOnly = try #require(onlyDistance.standing(CommunityDemo.meID))
        let distancePercentile = try #require(distanceOnly.metrics.first { $0.metric == .distance }?.percentile)
        let distanceScore = try #require(distanceOnly.score)
        #expect(distanceScore == Int(distancePercentile.rounded()))
    }

    @Test func percentileCountsTiesAsHalf() throws {
        let p = try #require(LeagueComparison.percentile(5, among: [1, 5, 9, 3]))
        #expect(p == 62.5)
        let none = LeagueComparison.percentile(5, among: [])
        #expect(none == nil)
    }

    @Test func ranksAreConsecutiveAndSortedByScore() {
        let ranked = table().standings.filter { $0.rank != nil }
        #expect(ranked.map { $0.rank ?? 0 } == Array(1...ranked.count))
        let scores = ranked.map { $0.score ?? 0 }
        #expect(scores == scores.sorted(by: >))
    }

    @Test func improvementHintOvertakesThePlayerAbove() throws {
        let t = table()
        let me = try #require(t.standing(CommunityDemo.meID))
        let rank = try #require(me.rank)
        guard rank > 1 else { return }
        let hint = try #require(LeagueComparison.improvement(for: CommunityDemo.meID, in: t, profiles: CommunityDemo.profiles,
                                                             weeks: CommunityDemo.weeks(now: now, calendar: calendar), since: since))
        let above = try #require(t.standings.first { $0.rank == rank - 1 })
        let aboveScore = try #require(above.score)
        #expect(!hint.steps.isEmpty)
        #expect(hint.steps.allSatisfy { $0.target > $0.current })
        #expect(hint.newScore > aboveScore)
        #expect(hint.overtakes.id == above.id)
        let czech = hint.text(.cs)
        #expect(czech.contains(above.profile.handle))
        #expect(czech.hasPrefix("Zvedni"))
    }

    @Test func leaderGetsNoImprovementHint() throws {
        let t = table()
        let leader = try #require(t.standings.first { $0.rank == 1 })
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
}
