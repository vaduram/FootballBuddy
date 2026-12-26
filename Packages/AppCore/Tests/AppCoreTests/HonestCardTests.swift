@testable import AppCore
import Foundation
import Testing

/// Package B7b: the card without false precision (goalkeepers, which matches are compared, the sprint spread,
/// bands for fast running and sprints, the range of two amateur references, the overall from three dimensions).
struct HonestCardTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 15) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    func match(_ start: Date, minutes: Double = 90, km: Double = 10, fast: Double = 450, sprint: Double = 120,
               topSpeedKmh: Double = 29.1, diary: MatchDiary? = nil) -> SessionSummary {
        let record = SessionRecord(kind: .match, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = minutes * 60
        s.meters = km * 1000
        s.highSpeedMeters = fast + sprint
        s.standardHighSpeedMeters = fast + sprint
        s.standardSprintMeters = sprint
        s.sustainedTopSpeed = topSpeedKmh / 3.6
        s.topSpeed = topSpeedKmh / 3.6
        s.diary = diary
        return s
    }

    /// Two 90-minute matches with the given per-90 values, the top speed at the reference mean.
    func matches(km: Double, fast: Double, sprint: Double, count: Int = 2) -> [SessionSummary] {
        (0..<count).map { match(date(2026, 9, 1 + 7 * $0), km: km, fast: fast, sprint: sprint) }
    }

    func rating(_ list: [SessionSummary], _ position: PlayingPosition?, compare: Bool = true) -> PlayerRating {
        PlayerRatingCalculator.rating(matches: list, sessionsPerWeek: 1, position: position, compare: compare)
    }

    func reference(_ attribute: CardAttribute, _ position: PlayingPosition?) -> Double {
        CardReferences.reference(attribute, position: position)!.mean
    }

    // MARK: Part 1: goalkeepers

    @Test func aGoalkeeperGetsNumbersWithoutScoresOrOverall() throws {
        let list = matches(km: 5, fast: 80, sprint: 10)
        let card = rating(list, .goalkeeper)
        #expect(card.overall == nil && card.overallT == nil)
        for attribute in [CardAttribute.speed, .stamina, .fastRunning, .sprints] {
            let score = try #require(card.score(attribute), "\(attribute)")
            #expect(score.z == nil && score.tScore == nil && score.card == nil && score.rangeBand == nil, "\(attribute)")
        }
        #expect(!card.isProvisional)
        let strings = PlayerCardStrings.strings(.en)
        #expect(strings.cardText(card, .stamina, language: .en) == "5.0 km")
        #expect(strings.cardText(card, .sprints, language: .en) == "10 m")
        #expect(strings.cardText(card, .speed, language: .en) == "29.1 km/h")
        #expect(CardReferences.range(.sprints, position: .goalkeeper) == nil)
        // An outfield player in the same matches still gets scores.
        #expect(rating(list, .defender).score(.stamina)?.z != nil)
    }

    // MARK: Part 2: which matches are compared

    @Test func theComparisonLeavesOutShortSmallSidedAndVeteransMatches() {
        let ok = match(date(2026, 9, 1), minutes: 60)
        let short = match(date(2026, 9, 8), minutes: 45)
        let seven = match(date(2026, 9, 15), diary: MatchDiary(format: .sevenASide))
        let veterans = match(date(2026, 9, 22), diary: MatchDiary(type: .veterans))
        let friendly = match(date(2026, 9, 29), diary: MatchDiary(format: .elevenASide, type: .friendly))
        let all = [ok, short, seven, veterans, friendly]
        // The 45-minute match still counts for the player's own sums (30 minutes), the others only differ in format.
        #expect(SeasonCalculator.qualifyingMatches(all).count == 5)
        let compared = PlayerRatingCalculator.comparisonMatches(all)
        #expect(compared.map(\.startDate) == [ok.startDate, friendly.startDate])
        #expect(PlayerRatingCalculator.minimumComparisonMinutes == 60)
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        // A season with both kinds: scores from the comparison matches only.
        let mixed = PlayerRatingCalculator.rating(summaries: all, season: season, position: .midfielder,
                                                  now: date(2026, 10, 1), calendar: calendar)
        #expect(mixed.matches == 2 && mixed.comparison == .compared)
    }

    /// A season without any match has nothing to explain: no "none of your matches is comparable" note for a new player.
    @Test func anEmptySeasonDoesNotClaimThatMatchesAreNotComparable() {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let card = PlayerRatingCalculator.rating(summaries: [], season: season, position: .midfielder,
                                                 now: date(2026, 10, 1), calendar: calendar)
        #expect(card.comparison == .compared && card.matches == 0 && card.overall == nil)
        let keeper = PlayerRatingCalculator.rating(summaries: [], season: season, position: .goalkeeper,
                                                   now: date(2026, 10, 1), calendar: calendar)
        #expect(keeper.comparison == .goalkeeper)
        let fun = PlayerRatingCalculator.rating(summaries: [], season: season, position: .midfielder,
                                                now: date(2026, 10, 1), compare: false, calendar: calendar)
        #expect(fun.comparison == .playForFun)
    }

    /// A veterans, small-sided or substitute player keeps the card: values, no scores, no bands, no overall.
    @Test func aSeasonWithoutComparisonMatchesStillHasTheOwnNumbers() throws {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let seasons: [String: [SessionSummary]] = [
            "7 a side": (0..<3).map { match(date(2026, 9, 1 + 7 * $0), diary: MatchDiary(format: .sevenASide)) },
            "veterans": (0..<3).map { match(date(2026, 9, 1 + 7 * $0), diary: MatchDiary(type: .veterans)) },
            "45 minutes": (0..<4).map { match(date(2026, 9, 1 + 7 * $0), minutes: 45, km: 5, fast: 200, sprint: 40) },
        ]
        for (name, list) in seasons {
            let card = PlayerRatingCalculator.rating(summaries: list, season: season, position: .midfielder,
                                                     now: date(2026, 10, 1), calendar: calendar)
            #expect(card.comparison == .noComparableMatches, "\(name)")
            #expect(card.overall == nil && !card.isProvisional, "\(name)")
            for attribute in [CardAttribute.speed, .stamina, .fastRunning, .sprints] {
                let score = try #require(card.score(attribute), "\(name) \(attribute)")
                #expect(score.z == nil && score.card == nil && score.rangeBand == nil, "\(name) \(attribute)")
            }
            #expect(card.matches == list.count, "\(name)")
            #expect(PlayerCardStrings.strings(.en).cardText(card, .stamina, language: .en) != nil)
            // The running season keeps its own card while it has qualifying matches.
            #expect(PlayerRatingCalculator.cardSeason(for: season, summaries: list, now: date(2026, 10, 1), calendar: calendar) == season)
        }
        let fun = PlayerRatingCalculator.rating(summaries: seasons["veterans"]!, season: season, position: .midfielder,
                                                now: date(2026, 10, 1), compare: false, calendar: calendar)
        #expect(fun.comparison == .playForFun)
        let keeper = PlayerRatingCalculator.rating(summaries: seasons["veterans"]!, season: season, position: .goalkeeper,
                                                   now: date(2026, 10, 1), calendar: calendar)
        #expect(keeper.comparison == .goalkeeper)
        for language in AppLanguage.allCases {
            let s = CardHonestStrings.strings(language)
            #expect(s.noComparableNote.contains("60") && s.noComparableNote.contains("11"), "\(language)")
            #expect(PlayerCardStrings.strings(language).notEnoughData.contains("30"), "\(language)")
        }
    }

    // MARK: Part 3: the sprint spread

    @Test func theDefaultSprintSpreadIsFortyPercent() throws {
        #expect(CardReferences.withinShare(.sprints) == 0.40)
        #expect(CardReferences.withinShare(.fastRunning) == 0.20)
        let list = matches(km: 9.8, fast: 500, sprint: 123, count: 1)
        let score = try #require(rating(list, .midfielder).score(.sprints))
        let reference = CardReferences.reference(.sprints, position: .midfielder)!
        #expect(isClose(score.band ?? 0, 10 * 0.40 * reference.mean / reference.sd))
    }

    // MARK: Parts 4 and 5: bands and the range of two references

    @Test func theRangeRunsBetweenTheTwoStudiesAndNamesBoth() throws {
        let sprint = try #require(CardReferences.range(.sprints, position: .midfielder))
        // Tojo 2023: 41.8 m per 45-minute half, doubled.
        #expect(isClose(sprint.low, 83.6))
        #expect(isClose(sprint.high, reference(.sprints, .midfielder)))
        #expect(sprint.sources == [.miguel2022, .tojo2023])
        let fast = try #require(CardReferences.range(.fastRunning, position: .forward))
        #expect(isClose(fast.low, 340))
        #expect(isClose(fast.high, reference(.fastRunning, .forward)))
        let stamina = try #require(CardReferences.range(.stamina, position: nil))
        #expect(isClose(stamina.low, 8.962) || isClose(stamina.high, 8.962))
        // The edges are the lower and the higher of the two, whichever study is higher.
        for position in [PlayingPosition?.none, .defender, .midfielder, .forward] {
            for attribute in [CardAttribute.stamina, .fastRunning, .sprints] {
                let range = try #require(CardReferences.range(attribute, position: position))
                #expect(range.low <= range.high)
            }
        }
        #expect(CardReferences.range(.speed, position: .forward) == nil)
        #expect(CardReferences.range(.bursts, position: .forward) == nil)
    }

    @Test func fastRunningAndSprintsAreBandsNotTScores() throws {
        let range = try #require(CardReferences.range(.sprints, position: .midfielder))
        let fastRange = try #require(CardReferences.range(.fastRunning, position: .midfielder))
        func sprintBand(_ metres: Double) throws -> CardReferences.Band {
            let list = matches(km: 9.8, fast: (fastRange.low + fastRange.high) / 2, sprint: metres)
            return try #require(rating(list, .midfielder).score(.sprints)?.rangeBand)
        }
        #expect(try sprintBand(0) == .below)
        #expect(try sprintBand((range.low + range.high) / 2) == .within)
        #expect(try sprintBand(range.low + 0.01) == .within)
        #expect(try sprintBand(range.high - 0.01) == .within)
        #expect(try sprintBand(range.low - 0.01) == .below)
        #expect(try sprintBand(range.high + 1) == .above)
        let none = rating(matches(km: 9.8, fast: 450, sprint: 0), .midfielder)
        let zero = try #require(none.score(.sprints))
        #expect(zero.value == 0 && zero.tScore == nil && zero.card == nil)
        #expect(none.value(.sprints) == nil && none.value(.fastRunning) == nil)
        #expect(none.score(.stamina)?.card != nil && none.score(.speed)?.card != nil)
        #expect(none.score(.fastRunning)?.rangeBand == .within)
        let high = rating(matches(km: 9.8, fast: fastRange.high + 50, sprint: range.high + 50), .midfielder)
        #expect(high.score(.fastRunning)?.rangeBand == .above && high.score(.sprints)?.rangeBand == .above)
        #expect(high.score(.sprints)?.tScore == nil)
    }

    @Test func theBandWordsExistInEverySupportedLanguage() throws {
        let en = CardHonestStrings.strings(.en)
        #expect(en.bandShort(.below) == "Below averages" && en.bandPhrase(.above) == "Above the averages of both amateur studies")
        for language in AppLanguage.allCases {
            let s = CardHonestStrings.strings(language)
            let words = CardReferences.Band.allCases.map { s.bandShort($0) } + CardReferences.Band.allCases.map { s.bandPhrase($0) }
            #expect(words.allSatisfy { !$0.isEmpty }, "\(language)")
            #expect(Set(words).count == 6, "\(language)")
            for name in ["Miguel", "Tojo"] { #expect(s.whyBands.contains(name), "\(language) names \(name)") }
            let range = try #require(CardReferences.range(.sprints, position: .forward))
            let text = s.rangeText(.sprints, range, language: language)
            #expect(text.contains(Format.number(range.low, digits: 0, language: language)), "\(language)")
            #expect(!s.whyBands.lowercased().contains("better than"), "\(language)")
            #expect(s.whyBands.contains("148") && s.whyBands.contains("84"), "\(language)")
        }
        let range = CardReferences.range(.sprints, position: .midfielder)!
        #expect(en.rangeText(.sprints, range, language: .en) == "Averages of two amateur studies: 84 m and \(Int(range.high.rounded())) m per 90 minutes")
        for word in ["usual", "range"] { #expect(!en.bandBelow.lowercased().contains(word) && !en.bandWithinShort.lowercased().contains(word)) }
    }

    // MARK: Part 6: the overall

    @Test func theOverallIsTheMeanOfThreeDimensions() throws {
        let position = PlayingPosition.midfielder
        let km = reference(.stamina, position)
        let range = try #require(CardReferences.range(.sprints, position: position))
        let fastRange = try #require(CardReferences.range(.fastRunning, position: position))
        let inside = rating(matches(km: km, fast: (fastRange.low + fastRange.high) / 2, sprint: (range.low + range.high) / 2), position)
        // Stamina and top speed at the reference mean (z = 0), both bands in range: 72.
        #expect(inside.overall == 72)
        let above = rating(matches(km: km, fast: fastRange.high + 100, sprint: range.high + 100), position)
        // One dimension at +1 SD, the other two at 0: 72 + 12 / 3.
        #expect(above.overall == 76)
        let below = rating(matches(km: km, fast: 0, sprint: 0), position)
        #expect(below.overall == 68)
        // One band above and one below average out to the middle of the dimension.
        let split = rating(matches(km: km, fast: fastRange.high + 100, sprint: 0), position)
        #expect(split.overall == 72)
        // Stamina and speed move the overall by a third of their z each.
        let fit = rating(matches(km: km + 2, fast: (fastRange.low + fastRange.high) / 2, sprint: (range.low + range.high) / 2), position)
        let z = try #require(fit.score(.stamina)?.z)
        #expect(fit.overall == PlayerRatingCalculator.cardNumber(z / 3))
        // No overall without all three dimensions: one match of 90 minutes has them, 70 minutes has no per-90 numbers.
        let little = rating([match(date(2026, 9, 1), minutes: 70)], position)
        #expect(little.overall == nil)
        #expect(rating(matches(km: km, fast: 450, sprint: 120), .goalkeeper).overall == nil)
    }

    @Test func aCardWithoutComparisonShowsValuesOnly() throws {
        let card = rating(matches(km: 10, fast: 450, sprint: 120), .midfielder, compare: false)
        #expect(card.overall == nil && !card.isProvisional)
        for attribute in [CardAttribute.speed, .stamina, .fastRunning, .sprints] {
            let score = try #require(card.score(attribute))
            #expect(score.z == nil && score.rangeBand == nil && score.range == nil, "\(attribute)")
        }
        #expect(PlayerCardStrings.strings(.en).cardText(card, .stamina, language: .en) == "10.0 km")
    }

    // MARK: The card still reads old data

    @Test func theSprintSpreadOnlyChangesWhenTheCardIsShown() throws {
        // The card is computed from stored summaries when it is shown: no stored value is defined by the 40 %, so no new
        // analysis version.
        let old = match(date(2026, 9, 1))
        let data = try JSONEncoder().encode(old)
        let decoded = try JSONDecoder().decode(SessionSummary.self, from: data)
        #expect(rating([decoded, decoded], .midfielder).score(.sprints)?.rangeBand != nil)
        #expect(SessionSummary.currentAnalysisVersion == 19)
    }
}
