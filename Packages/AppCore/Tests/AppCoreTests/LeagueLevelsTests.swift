@testable import AppCore
import Foundation
import Testing

struct LeagueLevelsTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    private var since: Date {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        return calendar.date(byAdding: .weekOfYear, value: -(LeagueComparison.defaultWeeks - 1), to: thisWeek)!
    }

    private func player(_ n: Int, competition: String = "Krajský přebor", country: String = "CZ",
                        position: PlayingPosition = .midfielder, inCompetition: Bool = true) -> PlayerShareProfile {
        PlayerShareProfile(id: UUID(uuidString: String(format: "00000000-0000-4000-8000-%012X", n))!, handle: "#P\(n)",
                           country: country, competition: competition, position: position,
                           sharing: SharingOptions(appearInCompetition: inCompetition))
    }

    /// One week of `minutes` of matches with the given per-90 values; training adds more on top.
    private func week(_ p: PlayerShareProfile, minutes: Double = 270, distance90: Double, highSpeed90: Double = 450,
                      sprints90: Double = 3, topSpeed: Double = 8) -> SharedWeekStats {
        let k = minutes / 90
        let match = SharedMatchTotals(minutes: minutes, distanceMeters: distance90 * k, highSpeedMeters: highSpeed90 * k,
                                      sprints: Int((sprints90 * k).rounded()), accelerations: 20, topSpeed: topSpeed)
        return SharedWeekStats(playerID: p.id, weekStart: since, minutes: minutes + 300, distanceMeters: match.distanceMeters + 40_000,
                               highSpeedMeters: match.highSpeedMeters + 3_000, sprints: match.sprints + 30, topSpeed: topSpeed + 2,
                               accelerations: 80, sessions: 6, matches: 3, matchTotals: match)
    }

    private func group(_ name: String, country: String = "CZ", from first: Int, distances: [Double],
                       highSpeed: [Double]? = nil) -> (profiles: [PlayerShareProfile], weeks: [SharedWeekStats]) {
        let profiles = distances.indices.map { player(first + $0, competition: name, country: country) }
        let weeks = zip(profiles, distances.indices).map { p, i in
            week(p, distance90: distances[i], highSpeed90: highSpeed?[i] ?? 450)
        }
        return (profiles, weeks)
    }

    // MARK: Medians and the privacy threshold

    @Test func competitionNeedsFiveRankedPlayers() {
        let four = group("Okresní přebor", from: 1, distances: [9000, 9100, 9200, 9300])
        let five = group("Krajský přebor", from: 10, distances: [9000, 9100, 9200, 9300, 9400])
        let result = LeagueLevels.competitions(profiles: four.profiles + five.profiles, weeks: four.weeks + five.weeks, since: since)
        let players = result.map(\.players)
        #expect(result.map(\.name) == ["Krajský přebor"])
        #expect(players == [5])
    }

    @Test func goalkeepersShortSpellsAndNonSharersDoNotCountTowardsFive() {
        var g = group("Divize D", from: 1, distances: [9000, 9100, 9200, 9300])
        let keeper = player(20, competition: "Divize D", position: .goalkeeper)
        let sub = player(21, competition: "Divize D")
        let private_ = player(22, competition: "Divize D", inCompetition: false)
        g.profiles += [keeper, sub, private_]
        g.weeks += [week(keeper, distance90: 5000), week(sub, minutes: 120, distance90: 9500), week(private_, distance90: 9600)]
        let result = LeagueLevels.competitions(profiles: g.profiles, weeks: g.weeks, since: since)
        let ranked = LeagueLevels.rankedPlayers(profiles: g.profiles, weeks: g.weeks, since: since)
        #expect(result.isEmpty)
        #expect(ranked == 4)
    }

    @Test func mediansComeFromMatchesOnly() throws {
        let g = group("Krajský přebor", from: 1, distances: [9000, 9500, 10_000, 10_500, 11_000],
                      highSpeed: [300, 400, 500, 600, 900])
        let c = try #require(LeagueLevels.competitions(profiles: g.profiles, weeks: g.weeks, since: since).first)
        let distance = try #require(c.median(.distance))
        let highSpeed = try #require(c.median(.highSpeed))
        let topSpeed = try #require(c.median(.topSpeed))
        #expect(abs(distance - 10_000) < 1)
        #expect(abs(highSpeed - 500) < 1)
        #expect(topSpeed == 8)
        // MAD of the high-speed values is 100 → spread 148.26, uncertainty 1.2533 · 148.26 / √5.
        let uncertainty = try #require(c.uncertainty(.highSpeed))
        #expect(abs(uncertainty - 1.2533 * 148.26 / 5.0.squareRoot()) < 0.5)
    }

    @Test func competitionsAreGroupedByCountryAndNameIgnoringCaseAndAccents() {
        let a = group("Krajský přebor", from: 1, distances: [9000, 9100, 9200])
        let b = group("krajsky prebor", from: 10, distances: [9300, 9400])
        let other = group("Krajský přebor", country: "SK", from: 20, distances: [9000, 9100, 9200, 9300, 9400])
        let result = LeagueLevels.competitions(profiles: a.profiles + b.profiles + other.profiles,
                                               weeks: a.weeks + b.weeks + other.weeks, since: since)
        #expect(result.count == 2)
        #expect(result.allSatisfy { $0.players == 5 })
        #expect(result.contains { $0.country == "CZ" && $0.name == "Krajský přebor" })
    }

    // MARK: Ranking by demand

    private func medians(_ name: String, _ country: String, distance: Double, highSpeed: Double, sprints: Double = 3,
                         topSpeed: Double = 8.2, players: Int = 6) -> CompetitionMedians {
        CompetitionMedians(key: CommunityHandle.fold(country + "|" + name), name: name, country: country, players: players,
                           medians: [.distance: distance, .highSpeed: highSpeed, .sprints: sprints, .topSpeed: topSpeed],
                           spreads: [.distance: 600, .highSpeed: 120, .sprints: 1, .topSpeed: 0.4])
    }

    private var ladder: [CompetitionMedians] {
        [medians("Okresní přebor", "CZ", distance: 8500, highSpeed: 340, sprints: 2.0, topSpeed: 7.8),
         medians("I. A třída", "CZ", distance: 9100, highSpeed: 430, sprints: 3.0, topSpeed: 8.1),
         medians("Krajský přebor", "CZ", distance: 9900, highSpeed: 490, sprints: 3.8, topSpeed: 8.3),
         medians("Divize D", "CZ", distance: 10_300, highSpeed: 540, sprints: 4.4, topSpeed: 8.5),
         medians("Kreisliga A", "DE", distance: 10_800, highSpeed: 900, sprints: 6, topSpeed: 9)]
    }

    @Test func competitionsAreOrderedHomeCountryFirstThenByDemand() {
        let ordered = LeagueLevels.ordered(ladder, by: .highSpeed, country: "cz").map(\.name)
        #expect(ordered == ["Divize D", "Krajský přebor", "I. A třída", "Okresní přebor", "Kreisliga A"])
    }

    @Test func demandPlaceCountsTheCountrysCompetitions() throws {
        let own = ladder[1]
        let demand = try #require(LeagueLevels.demand(of: own.key, in: ladder))
        #expect(demand.place == 3)
        #expect(demand.of == 4)
        #expect(demand.country == "CZ")
        let top = try #require(LeagueLevels.demand(of: ladder[3].key, in: ladder))
        #expect(top.place == 1)
        #expect(top.index > demand.index)
    }

    @Test func aLoneCompetitionHasNoDemandPlace() {
        let lone = [medians("I. A třída", "CZ", distance: 9100, highSpeed: 430)]
        let none = LeagueLevels.demand(of: lone[0].key, in: lone) == nil
        #expect(none)
    }

    // MARK: Next level

    @Test func nextLevelIsTheNearestHomeCompetitionAboveYouAndYourCompetition() throws {
        let own = ladder[1]
        let gap = try #require(LeagueLevels.gap(.highSpeed, you: 400, own: own, competitions: ladder, country: "CZ"))
        guard case let .competition(name, target, difference, percent, uncertainty) = gap else {
            Issue.record("expected a competition, got \(gap)")
            return
        }
        #expect(name == "Krajský přebor")
        #expect(target == 490)
        #expect(difference == 90)
        #expect(abs(percent - 22.5) < 0.01)
        let expected = 1.2533 * 120 / 6.0.squareRoot()
        #expect(abs((uncertainty ?? 0) - expected) < 0.01)
    }

    @Test func aboveYourCompetitionTheNextLevelStartsFromYou() throws {
        let tight = ladder.map { c -> CompetitionMedians in
            var c = c
            c.spreads[.highSpeed] = 20
            return c
        }
        let gap = try #require(LeagueLevels.gap(.highSpeed, you: 500, own: tight[1], competitions: tight, country: "CZ"))
        guard case let .competition(name, _, difference, _, _) = gap else {
            Issue.record("expected a competition, got \(gap)")
            return
        }
        #expect(name == "Divize D")
        #expect(difference == 40)
    }

    @Test func aGapSmallerThanTheMedianUncertaintyIsTheSameLevel() {
        let gap = LeagueLevels.gap(.highSpeed, you: 470, own: ladder[1], competitions: ladder, country: "CZ")
        let expected: LevelGap? = .sameLevel(name: "Krajský přebor")
        #expect(gap == expected)
    }

    @Test func withoutAHomeCompetitionAboveOtherCountriesCount() throws {
        let gap = try #require(LeagueLevels.gap(.highSpeed, you: 600, own: ladder[1], competitions: ladder, country: "CZ"))
        guard case let .competition(name, _, _, _, _) = gap else {
            Issue.record("expected a competition, got \(gap)")
            return
        }
        #expect(name == "Kreisliga A")
    }

    @Test func aboveEveryCompetitionTheStepComesFromStudies() {
        let gap = LeagueLevels.gap(.highSpeed, you: 1000, own: ladder[1], competitions: ladder, country: "CZ")
        let step: LevelGap? = .studyStep(difference: 300, percent: 30)
        #expect(gap == step)
        let speed = LeagueLevels.gap(.topSpeed, you: 9.5, own: ladder[1], competitions: ladder, country: "CZ")
        let none: LevelGap? = .noStudyDifference
        #expect(speed == none)
    }

    @Test func reportLeavesOutTheGapBelowTheMinimumMinutes() {
        let me = player(99, competition: "I. A třída")
        let report = LeagueLevels.report(you: [week(me, minutes: 120, distance90: 9000)], since: since, ownKey: ladder[1].key,
                                         ownPlayers: 6, country: "CZ", competitions: ladder)
        #expect(!report.hasYourValues)
        #expect(report.minutes == 120)
        let empty = report.metrics.allSatisfy { $0.you == nil && $0.gap == nil }
        let place = report.levels(.highSpeed)?.ownPlace
        let third: Int? = 3
        #expect(empty)
        #expect(place == third)
    }

    @Test func reportComparesYourMatchValues() throws {
        let me = player(99, competition: "I. A třída")
        let report = LeagueLevels.report(you: [week(me, distance90: 9000, highSpeed90: 400)], since: since, ownKey: ladder[1].key,
                                         ownPlayers: 6, country: "CZ", competitions: ladder)
        let highSpeed = try #require(report.levels(.highSpeed))
        #expect(abs((highSpeed.you ?? 0) - 400) < 0.5)
        let own = try #require(report.own)
        let demand = try #require(report.demand)
        let complete = LeagueLevels.metrics.allSatisfy { report.levels($0) != nil }
        #expect(own.name == "I. A třída")
        #expect(demand.place == 3)
        #expect(complete)
    }

    // MARK: Studies

    @Test func everyStudyLevelHasDistanceAndFastRunning() {
        for level in StudyLevel.allCases {
            let distance = StudyLevels.value(level, .distance)?.mean ?? 0
            let fast = StudyLevels.value(level, .highSpeed)?.mean ?? 0
            #expect((9_000...12_000).contains(distance), "\(level) distance \(distance)")
            #expect((400...1_300).contains(fast), "\(level) fast running \(fast)")
            let noSprints = StudyLevels.value(level, .sprints) == nil
            #expect(noSprints, "no study counts sprints like the watch")
        }
        let elite = StudyLevels.value(.eliteProfessional, .highSpeed)?.mean ?? 0
        let lower = StudyLevels.value(.lowerProfessional, .highSpeed)?.mean ?? 0
        #expect(elite > lower)
        let eliteSpeed = StudyLevels.value(.eliteProfessional, .topSpeed)
        let amateurSpeed = StudyLevels.value(.regionalAmateur, .topSpeed)
        let range = eliteSpeed?.low != nil && eliteSpeed?.high != nil
        #expect(range)
        #expect(abs((amateurSpeed?.mean ?? 0) * 3.6 - 29.1) < 0.01)
    }

    @Test func studyStepsAreLargerForFastRunningThanForDistance() {
        #expect(StudyLevels.step(.highSpeed).upperBound > StudyLevels.step(.distance).upperBound)
        #expect(StudyLevels.step(.sprints).upperBound > StudyLevels.step(.distance).upperBound)
        #expect(StudyLevels.step(.topSpeed).upperBound == 0)
        #expect(StudyLevels.step(.distance).lowerBound == 0)
    }

    // MARK: Wording

    @Test func gapWordingNamesTheTargetRoundsAndAdmitsUncertainty() {
        let gap = LevelGap.competition(name: "Krajský přebor", target: 490, difference: 93, percent: 23.2, uncertainty: 61)
        let english = gap.text(.highSpeed, language: .en)
        #expect(english == "To reach the median of Krajský přebor you'd need about +90 m / 90 min (+23 %). A median of few players is uncertain, this one by about ±60 m / 90 min: a rough guide, not a target.")
        let czech = gap.text(.distance, language: .cs)
        #expect(czech.contains("+0,1 km / 90 min"))
        let speed = LevelGap.studyStep(difference: 0.25, percent: 3).text(.topSpeed, language: .en)
        #expect(speed.contains("+0.9 km/h"))
        #expect(speed.contains("Approximate"))
        let level = ComparisonMetric.sprints.formattedAmount(0.02, language: .en)
        let below = ComparisonMetric.highSpeed.formattedAmount(-34, language: .en)
        #expect(level == "±0.0 / 90 min")
        #expect(below == "−30 m / 90 min")
    }

    @Test func studyValuesAreFormattedPerFullMatch() {
        let distance = ComparisonMetric.distance.formattedStudy(StudyLevels.value(.eliteProfessional, .distance)!, language: .cs)
        let speed = ComparisonMetric.topSpeed.formattedStudy(StudyLevels.value(.eliteProfessional, .topSpeed)!, language: .en)
        let fast = ComparisonMetric.highSpeed.formattedStudy(StudyLevels.value(.lowerProfessional, .highSpeed)!, language: .en)
        #expect(distance == "11,15 km")
        #expect(speed == "29.1–31.6 km/h")
        #expect(fast == "814 m")
    }

    @Test func levelTextMakesNoHealthClaims() {
        let forbidden = ["injur", "zraněn", "verletz", "blessure", "lesión", "kontuzj", "health", "zdrav", "gesundheit", "santé", "salud", "zdrowi"]
        for language in AppLanguage.allCases {
            let s = LevelStrings.strings(language)
            let text = ([s.demandIndex(96), s.studiesFooter, s.inAppFooter(5, 180), s.studyNoDifference, s.notSharing,
                         s.gapCompetition("X", "+90 m", 23), s.gapUncertainty("60 m"), s.studyStep("+120 m", 30)]
                        + StudyLevel.allCases.map(s.levelSample)).joined(separator: " ").lowercased()
            for phrase in forbidden {
                #expect(!text.contains(phrase), "\(language) says \(phrase)")
            }
        }
    }

    // MARK: Demo

    @Test func demoShowsSeveralCzechTiersAndHidesTheSmallOne() throws {
        let profiles = CommunityDemo.profiles + CommunityDemo.otherProfiles
        let weeks = CommunityDemo.weeks(now: now, calendar: calendar) + CommunityDemo.otherWeeks(now: now, calendar: calendar)
        let all = LeagueLevels.competitions(profiles: profiles, weeks: weeks, since: since)
        let names = Set(all.map(\.name))
        #expect(names.contains(CommunityDemo.competition))
        #expect(names.contains("Krajský přebor"))
        #expect(names.contains("Kreisliga A"))
        #expect(!names.contains("ČFL"))
        #expect(all.filter { $0.country == "CZ" }.count >= 4)

        let ownKey = try #require(CommunityDemo.me.groupKey)
        let report = LeagueLevels.report(you: weeks.filter { $0.playerID == CommunityDemo.meID }, since: since, ownKey: ownKey,
                                         ownPlayers: 5, country: "CZ", competitions: all)
        let own = try #require(report.own)
        #expect(own.players == 5)
        #expect(report.hasYourValues)
        let highSpeed = try #require(report.levels(.highSpeed)?.gap)
        guard case let .competition(name, _, _, _, _) = highSpeed else {
            Issue.record("expected the next Czech tier, got \(highSpeed)")
            return
        }
        #expect(name == "Krajský přebor")
        let demand = try #require(report.demand)
        #expect(demand.country == "CZ")
        #expect(demand.place > 1 && demand.place < demand.of)
    }
}
