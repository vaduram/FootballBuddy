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

    func summary(_ start: Date, kind: SessionKind = .match, minutes: Double = 90, km: Double = 10.3, sprints: Int = 9,
                 highSpeed: Double = 650, accelerations: Int? = 28, topSpeedKmh: Double = 28.5) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = minutes * 60
        s.meters = km * 1000
        s.sprints = sprints
        s.highSpeedMeters = highSpeed
        s.accelerations = accelerations
        s.topSpeed = topSpeedKmh / 3.6
        s.sustainedTopSpeed = topSpeedKmh / 3.6
        return s
    }

    @Test func scoresHitTheAnchorsAndInterpolate() {
        #expect(PlayerRatingCalculator.score(.speed, 28.5) == 72)
        #expect(PlayerRatingCalculator.score(.stamina, 10.3) == 72)
        #expect(PlayerRatingCalculator.score(.fastRunning, 650) == 72)
        // Halfway between 24 km/h (50) and 28.5 km/h (72).
        #expect(PlayerRatingCalculator.score(.speed, 26.25) == 61)
    }

    @Test func scoresClampToOneAndNinetyNine() {
        for attribute in CardAttribute.allCases {
            #expect(PlayerRatingCalculator.score(attribute, -50) >= 1)
            #expect(PlayerRatingCalculator.score(attribute, 1_000_000) <= 99)
            #expect(PlayerRatingCalculator.score(attribute, .nan) == 1)
            #expect(PlayerRatingCalculator.score(attribute, .infinity) == 1)
        }
        #expect(PlayerRatingCalculator.score(.regularity, 0) == 1)
        #expect(PlayerRatingCalculator.score(.speed, 45) == 99)
    }

    @Test func scoresNeverFallWhenTheValueRises() {
        for attribute in CardAttribute.allCases {
            let points = PlayerRatingCalculator.anchors[attribute]!
            let low = points.first!.value - 5, high = points.last!.value + 5
            var previous = 0
            for step in 0...400 {
                let value = low + (high - low) * Double(step) / 400
                let score = PlayerRatingCalculator.score(attribute, value)
                #expect(score >= previous, "\(attribute) fell at \(value)")
                previous = score
            }
        }
    }

    @Test func anchorsAscendAndWeightsAddUpToOne() {
        for attribute in CardAttribute.allCases {
            let points = PlayerRatingCalculator.anchors[attribute]!
            #expect(points.count >= 2)
            #expect(zip(points, points.dropFirst()).allSatisfy { $0.value < $1.value && $0.score <= $1.score })
        }
        for position in [PlayingPosition.goalkeeper, .defender, .midfielder, .forward, nil] {
            let weights = PlayerRatingCalculator.weights(for: position)
            #expect(Set(weights.keys) == Set(CardAttribute.allCases))
            #expect(abs(weights.values.reduce(0, +) - 1) < 0.0001)
        }
    }

    @Test func typicalAmateurMidfielderLandsAroundSeventy() throws {
        let per90 = Per90(kilometres: 10.3, highSpeedMeters: 650, sprints: 9, accelerations: 28)
        let rating = PlayerRatingCalculator.rating(PlayerRatingInput(
            topSpeedKmh: 28.5, per90: per90, per90Minutes: 540, sessionsPerWeek: 2, position: .midfielder))
        let overall = try #require(rating.overall)
        #expect((69...73).contains(overall))
        #expect(rating.attributes.count == 6)
        #expect(!rating.isProvisional)
    }

    @Test func positionChangesTheOverall() throws {
        // Fast but little running: a forward profile.
        let per90 = Per90(kilometres: 8, highSpeedMeters: 900, sprints: 14, accelerations: 30)
        func overall(_ position: PlayingPosition) throws -> Int {
            try #require(PlayerRatingCalculator.rating(PlayerRatingInput(
                topSpeedKmh: 31, per90: per90, per90Minutes: 600, sessionsPerWeek: 2, position: position)).overall)
        }
        #expect(try overall(.forward) > overall(.midfielder))
    }

    @Test func goalkeepersHaveAttributesButNoOverall() {
        let per90 = Per90(kilometres: 5, highSpeedMeters: 80, sprints: 1, accelerations: 10)
        let rating = PlayerRatingCalculator.rating(PlayerRatingInput(
            topSpeedKmh: 24, per90: per90, per90Minutes: 900, sessionsPerWeek: 2, position: .goalkeeper))
        #expect(rating.overall == nil)
        #expect(rating.attributes.count == 6)
    }

    @Test func smallSamplesAreMarkedOrLeftOut() {
        let per90 = Per90(kilometres: 10, highSpeedMeters: 600, sprints: 8, accelerations: nil)
        let short = PlayerRatingCalculator.rating(PlayerRatingInput(
            topSpeedKmh: 28, per90: per90, per90Minutes: 120, sessionsPerWeek: 1, position: .defender))
        #expect(short.isProvisional)
        #expect(short.value(.bursts) == nil)
        #expect(short.overall != nil, "five attributes are enough")

        let tooLittle = PlayerRatingCalculator.rating(PlayerRatingInput(
            topSpeedKmh: 28, per90: nil, per90Minutes: 40, sessionsPerWeek: 1, position: .defender))
        #expect(tooLittle.overall == nil)
        #expect(!tooLittle.isProvisional)
        #expect(tooLittle.attributes.keys.sorted { $0.rawValue < $1.rawValue } == [.regularity, .speed])

        let nothing = PlayerRatingCalculator.rating(summaries: [], season: Season.containing(date(2026, 10, 1), calendar: calendar),
                                                    position: .forward, now: date(2026, 10, 1), calendar: calendar)
        #expect(nothing.overall == nil)
        #expect(nothing.attributes.isEmpty)
    }

    @Test func seasonRatingUsesMatchesAndRecentWeeks() throws {
        let now = date(2026, 11, 29)
        let season = Season.containing(now, calendar: calendar)
        var all: [SessionSummary] = []
        for week in 0..<6 {
            all.append(summary(date(2026, 11, 28 - week * 7), topSpeedKmh: week == 2 ? 30 : 28))
            all.append(summary(date(2026, 11, 25 - week * 7), kind: .training, minutes: 75, km: 7, sprints: 3))
        }
        let rating = PlayerRatingCalculator.rating(summaries: all, season: season, position: .midfielder, now: now, calendar: calendar)
        #expect(rating.value(.speed) == PlayerRatingCalculator.score(.speed, 30))
        // Per 90 from matches only: training's lower distance does not pull it down.
        #expect(rating.value(.stamina) == 72)
        #expect(rating.value(.regularity) == PlayerRatingCalculator.score(.regularity, 2))
        #expect(!rating.isProvisional)
        #expect(rating.overall != nil)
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
}
