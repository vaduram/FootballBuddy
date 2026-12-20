@testable import AppCore
import Foundation
import Testing

struct PlayerRatingTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 15) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    /// A match with chosen totals; `fast` is metres at 19.8–25.2 km/h and `sprint` above 25.2 km/h.
    func summary(_ start: Date, kind: SessionKind = .match, minutes: Double = 90, km: Double = 10, fast: Double = 450,
                 sprint: Double = 120, accelerations: Int? = 28, topSpeedKmh: Double = 29.1) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = minutes * 60
        s.meters = km * 1000
        s.highSpeedMeters = fast + sprint
        s.standardHighSpeedMeters = fast + sprint
        s.standardSprintMeters = sprint
        s.accelerations = accelerations
        s.sustainedTopSpeed = topSpeedKmh / 3.6
        s.topSpeed = topSpeedKmh / 3.6
        s.sustainedTopSpeed = topSpeedKmh / 3.6
        return s
    }

    func reference(_ attribute: CardAttribute, _ position: PlayingPosition?) -> CardReferences.Reference {
        CardReferences.reference(attribute, position: position)!
    }

    /// Matches exactly at the reference means of the position.
    func referenceMatches(_ count: Int, position: PlayingPosition?, start: Date) -> [SessionSummary] {
        (0..<count).map { i in
            summary(start.addingTimeInterval(Double(i) * 7 * 86_400), km: reference(.stamina, position).mean,
                    fast: reference(.fastRunning, position).mean, sprint: reference(.sprints, position).mean,
                    topSpeedKmh: reference(.speed, position).mean)
        }
    }

    @Test func cardNumberIsSeventyTwoPlusTwelvePerSD() {
        #expect(PlayerRatingCalculator.cardNumber(0) == 72)
        #expect(PlayerRatingCalculator.cardNumber(1) == 84)
        #expect(PlayerRatingCalculator.cardNumber(2) == 96)
        #expect(PlayerRatingCalculator.cardNumber(-1) == 60)
        #expect(PlayerRatingCalculator.cardNumber(10) == 99)
        #expect(PlayerRatingCalculator.cardNumber(-10) == 1)
        #expect(PlayerRatingCalculator.cardNumber(.nan) == 1)
    }

    /// Miguel 2022 table 1: defender = 35 central defenders (96.5 m/min) + 38 full backs (103.8 m/min).
    @Test func referencesPoolTheStudysPositionsByCases() {
        let defender = reference(.stamina, .defender)
        #expect(isClose(defender.mean, (35 * 96.5 + 38 * 103.8) / 73 * 0.09, tolerance: 1e-9))
        #expect(defender.sd > 5.2 * 0.09)
        // All outfield players: 503 m at 19.8–25.2 km/h in a 10265 m / 104.6 m/min match → per 90.
        #expect(isClose(reference(.fastRunning, nil).mean, 503 * 90 * 104.6 / 10265, tolerance: 1e-9))
        #expect(reference(.speed, .forward).mean == 29.1)
        #expect(CardReferences.reference(.bursts, position: .midfielder) == nil)
        #expect(CardReferences.reference(.regularity, position: nil) == nil)
    }

    @Test func theReferenceAverageScoresSeventyTwo() throws {
        let rating = PlayerRatingCalculator.rating(matches: referenceMatches(6, position: .midfielder, start: date(2026, 9, 1)),
                                                   sessionsPerWeek: 2, position: .midfielder)
        for attribute in [CardAttribute.speed, .stamina, .fastRunning, .sprints] {
            let score = try #require(rating.score(attribute))
            if attribute == .fastRunning || attribute == .sprints {
                // Bands, not T-scores: the reference average of the position sits at the top edge of its range.
                #expect(score.rangeBand == .within && score.tScore == nil && rating.value(attribute) == nil, "\(attribute)")
                #expect(isClose(score.z ?? 1, 0, tolerance: 1e-6), "\(attribute)")
                continue
            }
            #expect(isClose(score.tScore ?? 0, 50, tolerance: 1e-6), "\(attribute)")
            #expect(rating.value(attribute) == 72)
        }
        #expect(rating.overall == 72)
        #expect(isClose(rating.overallT ?? 0, 50, tolerance: 1e-6))
        #expect(!rating.isProvisional)
    }

    @Test func fewMatchesShrinkTowardsTheReference() throws {
        let ref = reference(.fastRunning, .forward)
        func z(_ matches: Int) throws -> Double {
            let list = (0..<matches).map { summary(date(2026, 9, 1 + 7 * $0), fast: ref.mean + 2 * ref.sd) }
            return try #require(PlayerRatingCalculator.rating(matches: list, sessionsPerWeek: nil, position: .forward)
                .score(.fastRunning)?.z)
        }
        let one = try z(1), three = try z(3)
        #expect(one < three)
        #expect(three < 2)
        #expect(one > 1)
    }

    /// Decision Q3: stamina, top speed and the two bands of fast running and sprints, a third each.
    @Test func overallIsThePlainMeanOfThreeDimensions() throws {
        // A defender: 600 m of fast running is above the range (+1), 40 m of sprints below it (-1): the dimension is 0.
        let list = (0..<4).map { summary(date(2026, 9, 1 + 7 * $0), km: 11, fast: 600, sprint: 40, topSpeedKmh: 27) }
        let rating = PlayerRatingCalculator.rating(matches: list, sessionsPerWeek: 3, position: .defender)
        #expect(rating.score(.fastRunning)?.rangeBand == .above && rating.score(.sprints)?.rangeBand == .below)
        let stamina = try #require(rating.score(.stamina)?.z), speed = try #require(rating.score(.speed)?.z)
        #expect(rating.overall == PlayerRatingCalculator.cardNumber((stamina + speed + 0) / 3))
    }

    @Test func regularityNeverMovesTheOverall() {
        let list = referenceMatches(4, position: .forward, start: date(2026, 9, 1))
        let lazy = PlayerRatingCalculator.rating(matches: list, sessionsPerWeek: 0.2, position: .forward)
        let keen = PlayerRatingCalculator.rating(matches: list, sessionsPerWeek: 5, position: .forward)
        #expect(lazy.overall == keen.overall)
        #expect(keen.score(.regularity)?.value == 5)
        #expect(keen.value(.regularity) == nil)
    }

    @Test func accelerationsAreShownButNotScored() throws {
        let rating = PlayerRatingCalculator.rating(matches: referenceMatches(3, position: nil, start: date(2026, 9, 1)),
                                                   sessionsPerWeek: nil, position: nil)
        let bursts = try #require(rating.score(.bursts))
        #expect(isClose(bursts.value, 28))
        #expect(bursts.z == nil)
        #expect(rating.value(.bursts) == nil)
    }

    @Test func goalkeepersHaveAttributesButNoOverall() {
        let rating = PlayerRatingCalculator.rating(matches: referenceMatches(4, position: nil, start: date(2026, 9, 1)),
                                                   sessionsPerWeek: 2, position: .goalkeeper)
        #expect(rating.overall == nil)
        // Package B7b: the numbers stay, the scores go (the running norms of outfield players say nothing about a goalkeeper).
        #expect(rating.attributes.isEmpty)
        #expect(rating.score(.stamina) != nil && rating.score(.stamina)?.z == nil)
    }

    @Test func smallSamplesAreMarkedOrLeftOut() {
        let two = PlayerRatingCalculator.rating(matches: referenceMatches(2, position: .defender, start: date(2026, 9, 1)),
                                                sessionsPerWeek: 1, position: .defender)
        #expect(two.isProvisional)
        #expect(two.overall != nil)

        let short = [summary(date(2026, 9, 1), minutes: 60)]
        let tooLittle = PlayerRatingCalculator.rating(matches: short, sessionsPerWeek: 1, position: .defender)
        #expect(tooLittle.overall == nil)
        #expect(tooLittle.attributes.keys.sorted { $0.rawValue < $1.rawValue } == [.speed])

        let nothing = PlayerRatingCalculator.rating(summaries: [], season: Season.containing(date(2026, 10, 1), calendar: calendar),
                                                    position: .forward, now: date(2026, 10, 1), calendar: calendar)
        #expect(nothing.overall == nil)
        #expect(nothing.attributes.isEmpty)
        #expect(!nothing.isProvisional)
    }

    @Test func seasonRatingUsesQualifyingMatchesOnly() throws {
        let now = date(2026, 11, 29)
        let season = Season.containing(now, calendar: calendar)
        var all = referenceMatches(6, position: .midfielder, start: date(2026, 10, 1))
        for week in 0..<6 {
            all.append(summary(date(2026, 11, 25 - week * 7), kind: .training, minutes: 75, km: 7, fast: 50, sprint: 0))
        }
        all.append(summary(date(2026, 11, 28), minutes: 20, km: 3, fast: 200, sprint: 100, topSpeedKmh: 34))
        let rating = PlayerRatingCalculator.rating(summaries: all, season: season, position: .midfielder, now: now, calendar: calendar)
        #expect(rating.matches == 6)
        #expect(rating.value(.stamina) == 72)
        #expect(rating.value(.speed) == 72)
        // Ten sessions in the last six weeks: six trainings, three matches and the short one.
        #expect(isClose(rating.score(.regularity)?.value ?? 0, 10.0 / 6))
    }

    @Test func sessionsPerWeekCountsTheLastSixWeeks() throws {
        let now = date(2026, 11, 29)
        let old = summary(date(2026, 9, 1))
        let recent = [summary(date(2026, 11, 20)), summary(date(2026, 11, 27)), summary(date(2026, 11, 1))]
        let perWeek = try #require(PlayerRatingCalculator.sessionsPerWeek([old] + recent, now: now, calendar: calendar))
        #expect(abs(perWeek - 0.5) < 0.0001)
        #expect(PlayerRatingCalculator.sessionsPerWeek([old], now: now, calendar: calendar) == 0)
        #expect(PlayerRatingCalculator.sessionsPerWeek([], now: now, calendar: calendar) == nil)
    }

    @Test func photoRoundTripsAndRejectsJunk() {
        let photo = PlayerPhoto(image: Data([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]), isCutout: true)
        #expect(PlayerPhoto.decode(photo.encoded()) == photo)
        let plain = PlayerPhoto(image: Data([0xFF, 0xD8, 0xFF]), isCutout: false)
        #expect(PlayerPhoto.decode(plain.encoded()) == plain)
        #expect(PlayerPhoto.decode(Data()) == nil)
        #expect(PlayerPhoto.decode(Data([1])) == nil)
        #expect(PlayerPhoto.decode(Data([7, 1, 2])) == nil)
    }

    @Test func backupCarriesThePhotoAndOlderBackupsStillRestore() throws {
        let photo = PlayerPhoto(image: Data(repeating: 0xAB, count: 4096), isCutout: true)
        let contents = BackupContents(createdAt: date(2026, 11, 29), appVersion: "1.0", playerPhoto: photo)
        let decoded = try BackupArchive.decode(BackupArchive.encode(contents)).contents
        #expect(decoded.playerPhoto == photo)

        let older = BackupContents(createdAt: date(2026, 11, 29), appVersion: "1.0")
        let olderDecoded = try BackupArchive.decode(BackupArchive.encode(older)).contents
        #expect(olderDecoded.playerPhoto == nil)
        #expect(olderDecoded == older)
    }

    @Test func restoreKeepsThePhonesPhoto() {
        let phone = PlayerPhoto(image: Data([1, 2, 3]), isCutout: true)
        let backed = PlayerPhoto(image: Data([4, 5, 6]), isCutout: false)
        let backup = BackupContents(createdAt: date(2026, 11, 29), appVersion: "1.0", playerPhoto: backed)
        func merged(_ onPhone: PlayerPhoto?) -> PlayerPhoto? {
            BackupMerge.merge(backup, existingSessionIDs: [], settings: AppSettings(), wellness: [], morningHRV: [],
                              fixtures: [], warmUps: [], playerPhoto: onPhone, settingsChoice: .keepCurrent).playerPhoto
        }
        #expect(merged(phone) == phone)
        #expect(merged(nil) == backed)
    }

    @Test func everyLanguageNamesEveryAttribute() {
        for language in AppLanguage.allCases {
            let strings = PlayerCardStrings.strings(language)
            for attribute in CardAttribute.allCases {
                #expect(!strings.name(attribute).isEmpty)
                #expect(strings.name(attribute) != attribute.rawValue)
                #expect(!strings.explanation(attribute).isEmpty)
            }
            #expect(strings.provisional(270).contains("270"))
        }
    }

    /// Decision O7: a past season's card counts regularity over its own last six weeks (20 May – 30 June); the running
    /// season's card still counts the six weeks before today.
    @Test func aPastSeasonCountsRegularityInItsLastSixWeeks() throws {
        let now = date(2026, 12, 4)
        let past = Season.containing(date(2026, 3, 1), calendar: calendar)
        let running = Season.containing(now, calendar: calendar)
        let nextSeasonStart = try #require(calendar.date(from: DateComponents(year: 2026, month: 7, day: 1)))
        let all = [
            summary(date(2026, 5, 19), kind: .training),   // before the window, which starts 19 May 23:59:59
            summary(date(2026, 5, 20), kind: .training),
            summary(date(2026, 6, 8), kind: .training),
            summary(date(2026, 6, 15), kind: .training),
            summary(date(2026, 6, 30)),
            summary(nextSeasonStart, kind: .training),     // 1 July 00:00 belongs to the next season
            summary(date(2026, 11, 20), kind: .training),
            summary(date(2026, 11, 27)),
        ]

        let pastCard = PlayerRatingCalculator.rating(summaries: all, season: past, position: .midfielder, now: now,
                                                     calendar: calendar)
        let runningCard = PlayerRatingCalculator.rating(summaries: all, season: running, position: .midfielder, now: now,
                                                        calendar: calendar)

        #expect(isClose(pastCard.score(.regularity)?.value ?? 0, 4.0 / 6))
        #expect(isClose(runningCard.score(.regularity)?.value ?? 0, 2.0 / 6))
    }

    /// Decision O10: until the running season has per-90 numbers (90 minutes of qualifying matches) the card shows the
    /// season before it, if that one has a qualifying match; an imported match does not end the wait.
    @Test func aNewSeasonShowsLastSeasonsCardUntilItHasPerNinetyNumbers() {
        let now = date(2027, 7, 20)
        let running = Season.containing(now, calendar: calendar)
        let last = Season.containing(date(2027, 3, 1), calendar: calendar)
        let lastSeason = referenceMatches(4, position: .midfielder, start: date(2027, 3, 1))
        let preSeason = [summary(date(2027, 7, 10), minutes: 60, km: 6)]
        let more = preSeason + [summary(date(2027, 7, 17), minutes: 60, km: 6)]
        var imported = summary(date(2027, 7, 17), minutes: 120, km: 12)
        imported.importedFrom = .gpx
        let trainingsOnly = [summary(date(2027, 3, 1), kind: .training)]

        let early = PlayerRatingCalculator.cardSeason(for: running, summaries: lastSeason + preSeason, now: now,
                                                      calendar: calendar)
        let settled = PlayerRatingCalculator.cardSeason(for: running, summaries: lastSeason + more, now: now,
                                                        calendar: calendar)
        let importOnly = PlayerRatingCalculator.cardSeason(for: running, summaries: lastSeason + preSeason + [imported],
                                                           now: now, calendar: calendar)
        let nothingBefore = PlayerRatingCalculator.cardSeason(for: running, summaries: trainingsOnly + preSeason, now: now,
                                                              calendar: calendar)
        let pastItself = PlayerRatingCalculator.cardSeason(for: last, summaries: lastSeason + preSeason, now: now,
                                                           calendar: calendar)

        #expect(early == last)
        #expect(early.label == "2026/27")
        #expect(settled == running)
        #expect(importOnly == last)
        #expect(nothingBefore == running)
        #expect(pastItself == last)
        #expect(SeasonStrings.strings(.en).cardShowsSeason(early.label)
                == "Until this season has per-90 numbers, the card shows season 2026/27.")
    }
}
