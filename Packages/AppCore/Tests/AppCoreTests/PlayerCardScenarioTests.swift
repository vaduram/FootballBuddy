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

/// The player card (FITNESS.md §2.11, PLAYER_CARD.md) across many values: 72 + 12 z with
/// empirical-Bayes shrinkage, the overall as the plain mean of the scored running attributes,
/// regularity never in it, and the notes that describe the scale.
struct PlayerCardScenarioTests {
    let start = Date(timeIntervalSince1970: 1_790_000_000)

    static let template: SessionSummary = {
        let record = SessionRecord(kind: .match, startDate: Date(timeIntervalSince1970: 1_790_000_000))
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
    }()

    /// A match with per-90 values; `fast` is metres at 19.8–25.2 km/h and `sprint` above 25.2 km/h.
    func match(_ index: Int, minutes: Double = 90, km90: Double, fast90: Double, sprint90: Double, topKmh: Double,
               accelerations90: Double? = 30) -> SessionSummary {
        var s = Self.template
        s.id = UUID()
        s.startDate = start.addingTimeInterval(Double(index) * 7 * 86_400)
        let k = minutes / 90
        s.activeSeconds = minutes * 60
        s.meters = km90 * 1000 * k
        s.highSpeedMeters = (fast90 + sprint90) * k
        s.standardHighSpeedMeters = (fast90 + sprint90) * k
        s.standardSprintMeters = sprint90 * k
        s.accelerations = accelerations90.map { Int(($0 * k).rounded()) }
        s.sustainedTopSpeed = topKmh / 3.6
        s.topSpeed = topKmh / 3.6
        return s
    }

    fileprivate func randomMatches(_ values: inout SeededValues, count: Int) -> [SessionSummary] {
        (0..<count).map { index in
            match(index, minutes: values.double(30...95), km90: values.double(7...12.5), fast90: values.double(100...900),
                  sprint90: values.double(0...450), topKmh: values.double(23...34),
                  accelerations90: values.int(0...4) == 0 ? nil : values.double(5...60))
        }
    }

    // MARK: Scale

    @Test func cardNumberIs72Plus12ZRoundedAndClamped() {
        var previous = 0
        for step in -600...600 {
            let z = Double(step) / 100
            let card = PlayerRatingCalculator.cardNumber(z)
            #expect(card == Int(min(99, max(1, (72 + 12 * z).rounded()))))
            #expect(card >= previous)
            previous = card
        }
        #expect(PlayerRatingCalculator.cardNumber(0) == 72)
        #expect(PlayerRatingCalculator.cardNumber(1) == 84)
        #expect(PlayerRatingCalculator.cardNumber(2) == 96)
    }

    /// z shrinks towards the reference mean, never past it, and less with more matches.
    @Test func shrinkagePullsTowardsTheReferenceAndFadesWithMatches() throws {
        var values = SeededValues(seed: 51)
        for attribute in [CardAttribute.speed, .stamina, .fastRunning, .sprints] {
            for position in [PlayingPosition?.none, .defender, .midfielder, .forward] {
                let reference = try #require(CardReferences.reference(attribute, position: position))
                for _ in 0..<60 {
                    let value = reference.mean + values.double(-3...3) * reference.sd
                    var previousB = 1.0
                    for n in 1...5 {
                        let perMatch = Array(repeating: value, count: n)
                        let score = try #require(PlayerRatingCalculator.score(attribute, value: value, perMatch: perMatch, position: position))
                        let raw = (value - reference.mean) / reference.sd
                        let z = try #require(score.z), b = try #require(score.shrinkage)
                        #expect(b >= 0 && b < 1)
                        #expect(b < previousB)
                        previousB = b
                        #expect(isClose(z, (1 - b) * raw, tolerance: 1e-9))
                        #expect(abs(z) <= abs(raw) + 1e-12)
                        #expect(z * raw >= 0)
                        if attribute == .fastRunning || attribute == .sprints {
                            #expect(score.tScore == nil && score.card == nil && score.rangeBand != nil)
                        } else {
                            let t = try #require(score.tScore), card = try #require(score.card)
                            #expect(isClose(t, 50 + 10 * z))
                            #expect(card == PlayerRatingCalculator.cardNumber(z))
                        }
                        let band = try #require(score.band)
                        #expect(isClose(band, 10 * CardReferences.withinShare(attribute) * reference.mean / Double(n).squareRoot() / reference.sd,
                                        tolerance: 1e-9))
                    }
                }
            }
        }
    }

    /// From 6 matches the player's own spread replaces the default; a larger value still never scores lower.
    @Test func aHigherValueNeverScoresLower() throws {
        var values = SeededValues(seed: 52)
        for attribute in [CardAttribute.speed, .stamina, .fastRunning, .sprints] {
            let reference = try #require(CardReferences.reference(attribute, position: .midfielder))
            for _ in 0..<80 {
                let n = values.int(1...12)
                let spread = values.double(0...0.6) * reference.sd
                let perMatch = (0..<n).map { _ in reference.mean + values.double(-1...1) * spread }
                let base = perMatch.reduce(0, +) / Double(n)
                var previous = -Double.infinity
                for step in 0...20 {
                    let add = Double(step) * reference.sd / 10
                    let shifted = perMatch.map { $0 + add }
                    let score = try #require(PlayerRatingCalculator.score(attribute, value: base + add, perMatch: shifted, position: .midfielder))
                    let z = try #require(score.z)
                    #expect(z >= previous - 1e-12)
                    previous = z
                }
            }
        }
    }

    @Test func accelerationsAndRegularityAreShownNotScored() throws {
        let bursts = try #require(PlayerRatingCalculator.score(.bursts, value: 31.6, perMatch: [30, 33], position: nil))
        #expect(bursts.z == nil)
        #expect(bursts.card == nil)
        let rating = PlayerRatingCalculator.rating(matches: (0..<4).map { match($0, km90: 10, fast90: 450, sprint90: 120, topKmh: 29) },
                                                   sessionsPerWeek: 2.5, position: .midfielder)
        for language in AppLanguage.allCases {
            let strings = PlayerCardStrings.strings(language)
            let burstText = try #require(strings.cardText(rating, .bursts, language: language))
            #expect(burstText == "30" + strings.per90Unit, "\(language): \(burstText)")
            let regularityText = try #require(strings.cardText(rating, .regularity, language: language))
            #expect(regularityText == Format.number(2.5, digits: 1, language: language) + strings.perWeekUnit)
            let speedText = try #require(strings.cardText(rating, .speed, language: language))
            #expect(speedText == "\(rating.value(.speed) ?? -1)")
        }
    }

    // MARK: Overall

    @Test func overallIsTheMeanOfThreeDimensionsOnly() throws {
        var values = SeededValues(seed: 53)
        for _ in 0..<300 {
            let count = values.int(0...10)
            let matches = randomMatches(&values, count: count)
            let position: PlayingPosition? = [nil, .defender, .midfielder, .forward, .goalkeeper][values.int(0...4)]
            let qualifying = SeasonCalculator.qualifyingMatches(matches)
            let rating = PlayerRatingCalculator.rating(matches: qualifying, sessionsPerWeek: values.double(0...6), position: position)
            let other = PlayerRatingCalculator.rating(matches: qualifying, sessionsPerWeek: nil, position: position)
            #expect(rating.overall == other.overall)
            // Summed in dictionary order, so equal up to rounding.
            #expect(abs((rating.overallT ?? 0) - (other.overallT ?? 0)) < 1e-9)
            #expect(rating.matches == qualifying.count)
            let speed = rating.scores[.speed]?.z, stamina = rating.scores[.stamina]?.z
            let fast = rating.scores[.fastRunning]?.rangeBand, sprint = rating.scores[.sprints]?.rangeBand
            guard let overall = rating.overall else {
                #expect(position == .goalkeeper || speed == nil || stamina == nil || fast == nil || sprint == nil)
                continue
            }
            #expect(position != .goalkeeper)
            let fastBand = try #require(fast), sprintBand = try #require(sprint)
            let staminaZ = try #require(stamina), speedZ = try #require(speed)
            let meanZ = (staminaZ + speedZ + (fastBand.standardScore + sprintBand.standardScore) / 2) / 3
            #expect(overall == PlayerRatingCalculator.cardNumber(meanZ))
            let overallT = try #require(rating.overallT)
            #expect(isClose(overallT, 50 + 10 * meanZ, tolerance: 1e-9))
            #expect(rating.scores[.bursts]?.z == nil)
        }
    }

    /// Provisional under 3 matches, or while any scored T-score is still uncertain by more than ±5.
    @Test func provisionalFollowsMatchesAndTheBand() {
        var values = SeededValues(seed: 54)
        for _ in 0..<200 {
            let matches = SeasonCalculator.qualifyingMatches(randomMatches(&values, count: values.int(0...12)))
            let rating = PlayerRatingCalculator.rating(matches: matches, sessionsPerWeek: nil, position: .midfielder)
            let uncertain = rating.scores.values.contains { $0.z != nil && ($0.band ?? 0) > PlayerRatingCalculator.settledBand }
            let expected = !matches.isEmpty && (matches.count < PlayerRatingCalculator.settledMatches || uncertain)
            #expect(rating.isProvisional == expected)
        }
    }

    /// The editor's "Provisional until 3 matches" is not the only reason: from 6 matches the player's
    /// own spread sets the band, and very uneven sprint distances keep the card provisional after 3 matches.
    @Test func unevenMatchesKeepTheCardProvisionalBeyondThreeMatches() throws {
        let sprints = [0.0, 420, 10, 400, 0, 430]
        let matches = sprints.enumerated().map { index, sprint in match(index, km90: 10, fast90: 450, sprint90: sprint, topKmh: 29) }
        let rating = PlayerRatingCalculator.rating(matches: matches, sessionsPerWeek: nil, position: .midfielder)
        let band = try #require(rating.score(.sprints)?.band)
        #expect(band > PlayerRatingCalculator.settledBand)
        #expect(rating.matches >= PlayerRatingCalculator.settledMatches)
        #expect(rating.isProvisional)
    }

    // MARK: Notes

    @Test func scaleAndReferenceNotesQuoteTheNumbersTheCardUses() {
        let centre = Int(PlayerRatingCalculator.cardCentre), step = Int(PlayerRatingCalculator.cardPointsPerSD)
        let peak = CardReferences.matchPeakSpeedKmh
        for language in AppLanguage.allCases {
            let s = PlayerCardStrings.strings(language)
            for number in [centre, step, centre + step, 50, 10] {
                #expect(s.scaleNote.contains("\(number)"), "\(language): \(number) missing in \(s.scaleNote)")
            }
            let mean = Format.number(peak.mean, digits: 1, language: language), sd = Format.number(peak.sd, digits: 1, language: language)
            #expect(s.referenceNoPosition.contains(mean) && s.referenceNoPosition.contains(sd), "\(language)")
            #expect(s.referenceNote("X").contains(mean) && s.referenceNote("X").contains(sd), "\(language)")
            #expect(s.provisional(PlayerRatingCalculator.settledMatches).contains("\(PlayerRatingCalculator.settledMatches)"))
            #expect(s.tScore(57).contains("57"))
        }
    }

    @Test func positionReferencesArePositiveAndPoolTheirRows() throws {
        for attribute in [CardAttribute.stamina, .fastRunning, .sprints] {
            let outfield = try #require(CardReferences.reference(attribute, position: nil))
            let keeper = try #require(CardReferences.reference(attribute, position: .goalkeeper))
            #expect(outfield == keeper)
            for position in [PlayingPosition.defender, .midfielder, .forward] {
                let r = try #require(CardReferences.reference(attribute, position: position))
                #expect(r.mean > 0 && r.sd > 0)
                let rows = CardReferences.rows(position)
                let total = rows.reduce(0) { $0 + $1.cases }
                #expect(total > 0)
            }
        }
        let speed = try #require(CardReferences.reference(.speed, position: .forward))
        #expect(speed.mean == CardReferences.matchPeakSpeedKmh.mean && speed.sd == CardReferences.matchPeakSpeedKmh.sd)
        // Stamina per 90 is m/min × 90 / 1000, so the outfield mean is 104.6 m/min → 9.414 km.
        let stamina = try #require(CardReferences.reference(.stamina, position: nil))
        #expect(isClose(stamina.mean, 9.414, tolerance: 1e-9))
    }
}
