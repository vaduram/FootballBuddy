@testable import AppCore
import Foundation
import Testing

/// SplitMix64 with a fixed seed: every sweep below sees the same values on every run.
private struct SeededValues {
    var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func double(_ range: ClosedRange<Double>) -> Double {
        range.lowerBound + Double(next() >> 11) / Double(UInt64(1) << 53) * (range.upperBound - range.lowerBound)
    }

    mutating func int(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() % UInt64(range.count))
    }
}

/// Competition medians, demand and the "next level" sentence (docs/research/LEAGUE_LEVELS.md)
/// across many groups and values.
struct LeagueLevelsScenarioTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    var since: Date {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        return calendar.date(byAdding: .weekOfYear, value: -(LeagueComparison.defaultWeeks - 1), to: thisWeek)!
    }

    func player(_ n: Int, competition: String, country: String = "CZ", position: PlayingPosition = .midfielder,
                inCompetition: Bool = true) -> PlayerShareProfile {
        PlayerShareProfile(id: UUID(uuidString: String(format: "00000000-0000-4000-8000-%012X", n))!, handle: "#P\(n)",
                           country: country, competition: competition, position: position,
                           sharing: SharingOptions(appearInCompetition: inCompetition))
    }

    func week(_ p: PlayerShareProfile, minutes: Double, distance90: Double, highSpeed90: Double, sprints90: Double,
              topSpeed: Double) -> SharedWeekStats {
        let k = minutes / 90
        let match = SharedMatchTotals(minutes: minutes, distanceMeters: distance90 * k, highSpeedMeters: highSpeed90 * k,
                                      sprints: Int((sprints90 * k).rounded()), accelerations: 20, topSpeed: topSpeed)
        return SharedWeekStats(playerID: p.id, weekStart: since, minutes: minutes + 200, distanceMeters: match.distanceMeters + 30_000,
                               highSpeedMeters: match.highSpeedMeters + 2_000, sprints: match.sprints + 20, topSpeed: topSpeed + 1,
                               accelerations: 60, sessions: 5, matches: 3, matchTotals: match)
    }

    func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 0 ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid]
    }

    // MARK: Medians

    @Test func aCompetitionGetsMediansOnlyFromFiveRankedPlayers() throws {
        var values = SeededValues(seed: 61)
        var id = 1
        for _ in 0..<60 {
            var profiles: [PlayerShareProfile] = []
            var weeks: [SharedWeekStats] = []
            var expected: [String: [Double]] = [:]
            for g in 0..<values.int(1...4) {
                let name = "League \(g)"
                for _ in 0..<values.int(0...9) {
                    let keeper = values.int(0...7) == 0
                    let sharing = values.int(0...7) != 0
                    let minutes = values.int(0...4) == 0 ? values.double(30...179) : values.double(180...540)
                    let p = player(id, competition: name, position: keeper ? .goalkeeper : .defender, inCompetition: sharing)
                    id += 1
                    let distance = values.double(8_000...12_000)
                    profiles.append(p)
                    weeks.append(week(p, minutes: minutes, distance90: distance, highSpeed90: values.double(200...900),
                                      sprints90: values.double(0...8), topSpeed: values.double(7...9)))
                    if !keeper && sharing && Int(minutes.rounded()) >= LeagueComparison.defaultMinimumMinutes {
                        expected[name, default: []].append(distance)
                    }
                }
            }
            let result = LeagueLevels.competitions(profiles: profiles, weeks: weeks, since: since)
            let named = Dictionary(uniqueKeysWithValues: result.map { ($0.name, $0) })
            for (name, distances) in expected where distances.count >= LeagueLevels.minimumPlayers {
                let c = try #require(named[name])
                #expect(c.players == distances.count)
                let distance = try #require(c.median(.distance))
                #expect(isClose(distance, median(distances), tolerance: 1e-6))
                let spread = try #require(c.spreads[.distance])
                let uncertainty = try #require(c.uncertainty(.distance))
                #expect(isClose(uncertainty, 1.2533 * spread / Double(distances.count).squareRoot(), tolerance: 1e-9))
            }
            for c in result {
                #expect(c.players >= LeagueLevels.minimumPlayers)
                #expect((expected[c.name]?.count ?? 0) >= LeagueLevels.minimumPlayers)
            }
        }
    }

    // MARK: Next level

    func competition(_ key: String, country: String?, median: Double, spread: Double, players: Int = 6) -> CompetitionMedians {
        CompetitionMedians(key: key, name: "Comp \(key)", country: country, players: players,
                           medians: Dictionary(uniqueKeysWithValues: LeagueLevels.metrics.map { ($0, median) }),
                           spreads: Dictionary(uniqueKeysWithValues: LeagueLevels.metrics.map { ($0, spread) }))
    }

    @Test func theNextLevelIsTheNearestCompetitionAboveAndItsSentenceQuotesTheGap() throws {
        var values = SeededValues(seed: 62)
        let scales: [ComparisonMetric: ClosedRange<Double>] = [.distance: 8_000...12_000, .highSpeed: 200...1_000,
                                                               .sprints: 1...12, .topSpeed: 7...9.5]
        // Between-player spreads as a share of the median, about as in Miguel 2022 and Gordon.
        let spreads: [ComparisonMetric: ClosedRange<Double>] = [.distance: 0.05...0.15, .highSpeed: 0.2...0.5,
                                                                .sprints: 0.3...0.8, .topSpeed: 0.04...0.1]
        var seen: Set<String> = []
        for _ in 0..<600 {
            let metric = LeagueLevels.metrics[values.int(0...3)]
            let range = scales[metric]!
            let countries: [String?] = ["CZ", "SK", nil]
            let list = (0..<values.int(0...7)).map { index in
                let m = values.double(range)
                return competition("\(index)", country: countries[values.int(0...2)], median: m,
                                   spread: m * values.double(spreads[metric]!), players: values.int(5...30))
            }
            let own = list.isEmpty || values.int(0...2) == 0 ? nil : list[values.int(0...(list.count - 1))]
            let you = values.double(range)
            let country: String? = values.int(0...1) == 0 ? "CZ" : nil
            let gap = try #require(LeagueLevels.gap(metric, you: you, own: own, competitions: list, country: country))
            let floor = max(you, own?.median(metric) ?? 0)
            let above = list.filter { $0.key != own?.key && ($0.median(metric) ?? 0) > floor }
            let home = above.filter { LeagueLevels.sameCountry($0.country, country) }
            let nearest = (home.isEmpty ? above : home).min { ($0.median(metric) ?? 0) < ($1.median(metric) ?? 0) }
            seen.insert(String(describing: gap).prefix { $0 != "(" }.description)
            switch gap {
            case let .competition(name, target, difference, percent, uncertainty):
                let expected = try #require(nearest)
                #expect(name == expected.name)
                #expect(target == expected.median(metric))
                #expect(isClose(difference, target - you, tolerance: 1e-9))
                #expect(difference > (uncertainty ?? 0))
                #expect(isClose(percent, difference / you * 100, tolerance: 1e-9))
                for language in AppLanguage.allCases {
                    let text = gap.text(metric, language: language)
                    let amount = metric.formattedAmount(difference, language: language)
                    #expect(text.contains(name) && text.contains(amount), "\(language): \(text)")
                    #expect(text.contains("+\(Int(percent.rounded())) %"), "\(language): \(text)")
                    #expect(amount.hasPrefix("+"), "\(language): \(amount)")
                    if let uncertainty {
                        #expect(text.contains(metric.formattedAmount(uncertainty, signed: false, language: language)), "\(language): \(text)")
                    }
                }
            case let .sameLevel(name):
                let expected = try #require(nearest)
                #expect(name == expected.name)
                let median = try #require(expected.median(metric))
                let uncertainty = try #require(expected.uncertainty(metric))
                #expect(median - you <= uncertainty)
            case let .studyStep(difference, percent):
                #expect(nearest == nil)
                let step = StudyLevels.step(metric)
                #expect(isClose(difference, you * step.upperBound))
                #expect(isClose(percent, step.upperBound * 100))
                for language in AppLanguage.allCases {
                    let text = gap.text(metric, language: language)
                    #expect(text.contains("\(Int(percent.rounded())) %"), "\(language): \(text)")
                    #expect(text.contains(metric.formattedAmount(difference, language: language)), "\(language): \(text)")
                }
            case .noStudyDifference:
                #expect(nearest == nil)
                #expect(StudyLevels.step(metric).upperBound == 0)
            }
        }
        #expect(seen == ["competition", "sameLevel", "studyStep", "noStudyDifference"])
    }

    @Test func noGapWithoutAValueAndStudyStepsMatchTheFooter() {
        let none = LeagueLevels.gap(.distance, you: 0, own: nil, competitions: [], country: nil)
        #expect(none == nil)
        #expect(StudyLevels.step(.distance).upperBound == 0.03)
        #expect(StudyLevels.step(.highSpeed).upperBound == 0.30)
        #expect(StudyLevels.step(.sprints).upperBound == 0.25)
        #expect(StudyLevels.step(.topSpeed).upperBound == 0)
        for language in AppLanguage.allCases {
            let footer = LevelStrings.strings(language).studiesFooter
            #expect(footer.contains("0–3 %") && footer.contains("30 %"), "\(language): \(footer)")
        }
    }

    // MARK: Demand

    @Test func demandPlacesAndIndexFollowTheMedians() throws {
        var values = SeededValues(seed: 63)
        for _ in 0..<300 {
            let count = values.int(1...8)
            let list = (0..<count).map { index -> CompetitionMedians in
                var c = competition("\(index)", country: values.int(0...1) == 0 ? "CZ" : "SK", median: 1, spread: 0)
                c.medians = [.distance: values.double(9_000...11_500), .highSpeed: values.double(250...900),
                             .sprints: values.double(1...10), .topSpeed: values.double(7.2...9)]
                return c
            }
            let own = list[values.int(0...(count - 1))]
            guard let demand = LeagueLevels.demand(of: own.key, in: list) else {
                #expect(list.count < 2)
                continue
            }
            #expect(demand.place >= 1 && demand.place <= demand.of)
            let home = list.filter { $0.country == own.country }
            #expect(demand.of == (home.count >= 2 ? home.count : list.count))
            // Raising every own median by 20 % never moves the competition down.
            var raised = own
            raised.medians = own.medians.mapValues { $0 * 1.2 }
            let better = try #require(LeagueLevels.demand(of: own.key, in: list.map { $0.key == own.key ? raised : $0 }))
            #expect(better.place <= demand.place)
            #expect(better.index >= demand.index)
        }
        let equal = (0..<5).map { competition("\($0)", country: "CZ", median: 100, spread: 1) }
        let middle = try #require(LeagueLevels.demand(of: "2", in: equal))
        #expect(middle.index == 100)
        #expect(middle.place == 1)
        for language in AppLanguage.allCases {
            #expect(LevelStrings.strings(language).demandIndex(100).contains("100"))
        }
    }

    // MARK: Report

    @Test func yourValuesAppearOnlyFromTheMinimumMinutes() throws {
        var values = SeededValues(seed: 64)
        let others = (0..<4).map { competition("\($0)", country: "CZ", median: values.double(9_000...11_000), spread: 400) }
        for _ in 0..<100 {
            let me = player(999, competition: "Mine")
            let minutes = values.double(0...400)
            let weeks = [week(me, minutes: minutes, distance90: values.double(8_000...12_000), highSpeed90: 500, sprints90: 4, topSpeed: 8)]
            let report = LeagueLevels.report(you: weeks, since: since, ownKey: "1", ownPlayers: 6, country: "CZ", competitions: others)
            #expect(report.minutes == Int(minutes.rounded()))
            #expect(report.hasYourValues == (report.minutes >= LeagueComparison.defaultMinimumMinutes))
            for row in report.metrics {
                #expect((row.you != nil) == report.hasYourValues)
                #expect((row.gap != nil) == (report.hasYourValues && (row.you ?? 0) > 0))
                let place = try #require(row.ownPlace)
                #expect(row.competitions[place - 1].key == "1")
            }
            for language in AppLanguage.allCases where !report.hasYourValues {
                let text = LevelStrings.strings(language).notEnoughMinutes(report.minutes, report.minimumMinutes)
                #expect(text.contains("\(report.minutes)") && text.contains("\(report.minimumMinutes)"), "\(language): \(text)")
            }
        }
    }
}
