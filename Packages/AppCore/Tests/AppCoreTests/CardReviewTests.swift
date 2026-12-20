@testable import AppCore
import Foundation
import Testing

/// Review of the player card and the texts around it (PLAYER_CARD.md, FITNESS.md §2.10, §2.11).
struct CardReviewTests {
    let cards = PlayerCardScenarioTests()

    func reference(_ attribute: CardAttribute, _ position: PlayingPosition?) -> CardReferences.Reference {
        CardReferences.reference(attribute, position: position)!
    }

    /// Matches exactly at the position's reference means: nothing about them differs.
    func steadyMatches(_ count: Int, _ position: PlayingPosition) -> [SessionSummary] {
        (0..<count).map {
            cards.match($0, km90: reference(.stamina, position).mean, fast90: reference(.fastRunning, position).mean,
                        sprint90: reference(.sprints, position).mean, topKmh: reference(.speed, position).mean)
        }
    }

    // MARK: Provisional note

    /// A forward's sprint band rests on the default spread (40 % of 274 m against an SD of 88 m), which is still
    /// wider than ±5 T after 3 matches. Identical matches do not "differ a lot": the note names the 6th match.
    @Test func aForwardWithThreeSteadyMatchesIsToldTheMatchThatSettlesTheCard() throws {
        let three = PlayerRatingCalculator.rating(matches: steadyMatches(3, .forward), sessionsPerWeek: nil, position: .forward)
        let sprintBand = try #require(three.score(.sprints)?.band)
        #expect(sprintBand > PlayerRatingCalculator.settledBand)
        #expect(three.isProvisional)
        let two = PlayerRatingCalculator.rating(matches: steadyMatches(2, .forward), sessionsPerWeek: nil, position: .forward)
        for language in AppLanguage.allCases {
            let s = PlayerCardStrings.strings(language)
            #expect(three.provisionalNote(s) == s.provisional(6), "\(language)")
            #expect(three.provisionalNote(s) != s.provisionalUneven)
            // "Until 3 matches" would be wrong too: the third match does not settle it.
            #expect(two.provisionalNote(s) == s.provisional(6), "\(language)")
        }
        // The default sprint spread is 40 % (package B7b): the card settles at 6 matches, where the player's own spread starts.
        let four = PlayerRatingCalculator.rating(matches: steadyMatches(4, .forward), sessionsPerWeek: nil, position: .forward)
        #expect(four.isProvisional)
        let six = PlayerRatingCalculator.rating(matches: steadyMatches(6, .forward), sessionsPerWeek: nil, position: .forward)
        #expect(!six.isProvisional)
        let midfielder = PlayerRatingCalculator.rating(matches: steadyMatches(3, .midfielder), sessionsPerWeek: nil, position: .midfielder)
        #expect(!midfielder.isProvisional)
    }

    /// Below 6 matches every band uses the default spread, so the note never says the matches differ, and the
    /// match count it names is reached by a card that is settled at that count.
    @Test func fewerThanSixMatchesNeverCallTheMatchesUneven() {
        for position in [PlayingPosition?.none, .defender, .midfielder, .forward, .goalkeeper] {
            for count in 1...5 {
                for sprint90 in [0.0, 60, 150, 300, 500] {
                    let matches = (0..<count).map { cards.match($0, km90: 9.5, fast90: 450, sprint90: sprint90, topKmh: 28) }
                    let rating = PlayerRatingCalculator.rating(matches: matches, sessionsPerWeek: nil, position: position)
                    guard rating.isProvisional else { continue }
                    let s = PlayerCardStrings.strings(.en)
                    let needed = rating.matchesToSettle
                    #expect(needed != nil && rating.provisionalNote(s) != s.provisionalUneven, "\(String(describing: position)) \(count)")
                    guard let needed else { continue }
                    #expect(needed > count)
                    let more = (0..<needed).map { cards.match($0, km90: 9.5, fast90: 450, sprint90: sprint90, topKmh: 28) }
                    let later = PlayerRatingCalculator.rating(matches: more, sessionsPerWeek: nil, position: position)
                    #expect(!later.isProvisional, "\(String(describing: position)) \(count) → \(needed)")
                }
            }
        }
    }

    /// From 6 matches the band is the player's own spread: uneven matches are called uneven.
    @Test func unevenOwnMatchesStillSayTheyDiffer() {
        let uneven = [0.0, 420, 10, 400, 0, 430].enumerated().map { cards.match($0.offset, km90: 10, fast90: 450, sprint90: $0.element, topKmh: 29) }
        let rating = PlayerRatingCalculator.rating(matches: uneven, sessionsPerWeek: nil, position: .forward)
        #expect(rating.isProvisional)
        let needed = rating.matchesToSettle
        #expect(needed == nil)
        #expect(rating.provisionalNote(.strings(.en)) == PlayerCardStrings.strings(.en).provisionalUneven)
    }

    // MARK: T-scores

    /// FITNESS.md §2.11 B: T = clamp(50 + 10 z, 1, 99). A walking-pace player must not read a negative T-score.
    @Test func tScoresStayOnTheOneToNinetyNineScale() throws {
        let slow = (0..<6).map { cards.match($0, km90: 4, fast90: 0, sprint90: 0, topKmh: 17) }
        let rating = PlayerRatingCalculator.rating(matches: slow, sessionsPerWeek: nil, position: .forward)
        let stamina = try #require(rating.score(.stamina))
        let z = try #require(stamina.z), t = try #require(stamina.tScore), card = try #require(stamina.card)
        #expect(z < -4.9)
        #expect(t == 1)
        #expect(card == 1)
        let overallT = try #require(rating.overallT)
        #expect(overallT >= 1 && overallT <= 99)
        #expect(PlayerRatingCalculator.tScore(10) == 99)
        #expect(PlayerRatingCalculator.tScore(.nan) == 1)
        #expect(isClose(PlayerRatingCalculator.tScore(0.7), 57))
    }

    // MARK: Reference line

    /// A goalkeeper has chosen a position: the editor must not ask them to choose one.
    @Test func goalkeepersAreNotAskedToChooseAPosition() {
        let peak = CardReferences.matchPeakSpeedKmh
        for language in AppLanguage.allCases {
            let s = PlayerCardStrings.strings(language)
            let keeper = s.reference(for: .goalkeeper, language: language)
            #expect(keeper == s.referenceGoalkeeper, "\(language)")
            #expect(keeper != s.referenceNoPosition)
            // Goalkeepers are not compared, so their line names no reference value (package B7b, decision C16).
            #expect(!keeper.contains(Format.number(peak.mean, digits: 1, language: language)))
            #expect(s.reference(for: nil, language: language) == s.referenceNoPosition)
            for position in [PlayingPosition.defender, .midfielder, .forward] {
                #expect(s.reference(for: position, language: language) == s.referenceNote(position.title(language)))
            }
        }
        // Goalkeepers are scored against the all-outfield column, as the line says.
        #expect(CardReferences.reference(.stamina, position: .goalkeeper) == CardReferences.reference(.stamina, position: nil))
    }

    // MARK: Which matches count

    /// Three 25-minute appearances and a 20-minute one make 95 match minutes, and a full match without GPS adds
    /// 90 more, yet nothing counts: every appearance is under 30 minutes or has no track. The texts name both rules.
    @Test func theNotesNameTheMatchesThatCount() {
        let short = [25.0, 25, 25, 20].enumerated().map { cards.match($0.offset, minutes: $0.element, km90: 10, fast90: 450, sprint90: 120, topKmh: 28) }
        var noGPS = cards.match(5, km90: 0, fast90: 0, sprint90: 0, topKmh: 0)
        noGPS.sustainedTopSpeed = nil
        let all = short + [noGPS]
        let qualifying = SeasonCalculator.qualifyingMatches(all)
        #expect(qualifying.isEmpty)
        #expect(PlayerRatingCalculator.rating(matches: qualifying, sessionsPerWeek: 1, position: .midfielder).attributes.isEmpty)
        let per90 = SeasonCalculator.per90(qualifying)
        #expect(per90 == nil)

        let minimum = "\(Int(SeasonCalculator.minimumAppearanceMinutes))", total = "\(Int(SeasonCalculator.minimumMatchMinutes))"
        let compared = "\(Int(PlayerRatingCalculator.minimumComparisonMinutes))"
        for language in AppLanguage.allCases {
            let card = PlayerCardStrings.strings(language), season = SeasonStrings.strings(language)
            #expect(card.notEnoughData.contains(compared) && card.notEnoughData.contains(total), "\(language)")
            #expect(card.provisional(PlayerRatingCalculator.settledMatches).contains(compared), "\(language)")
            #expect(season.noMatchYet.contains(minimum) && season.noMatchYet.contains(total), "\(language)")
            for text in [card.notEnoughData, card.provisional(3), season.noMatchYet] {
                #expect(text.contains("GPS"), "\(language): \(text)")
            }
        }
    }

    /// FITNESS.md §2.11 pitfalls and §5: the card says it is a transparent summary, not a validated rating.
    @Test func theScaleNoteSaysTheCardIsNotAValidatedRating() {
        let en = PlayerCardStrings.strings(.en).scaleNote
        #expect(en.contains("No validated rating"))
        #expect(en.contains("not a scouting grade"))
        for language in AppLanguage.allCases {
            let note = PlayerCardStrings.strings(language).scaleNote
            #expect(note.count > PlayerCardStrings.strings(.en).scaleNote.count / 2, "\(language)")
        }
    }
}
