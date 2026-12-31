@testable import AppCore
import Foundation
import Testing

struct BodyCompositionTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// 2026-11-28 00:00 UTC.
    private let day0 = Date(timeIntervalSince1970: 1_795_824_000)
    private let scale = HealthSource(id: "com.example.scale", name: "Scale", isAppleWatch: false)
    private let other = HealthSource(id: "com.example.other", name: "Other scale", isAppleWatch: false)

    private func at(_ hours: Double, day: Int = 0) -> Date {
        day0.addingTimeInterval(Double(day) * 86_400 + hours * 3600)
    }

    private func reading(_ value: Double, _ metric: BodyMetric = .mass, day: Int, hour: Double = 7,
                         source: HealthSource? = nil) -> BodyReading {
        BodyReading(metric: metric, date: at(hour, day: day), value: value, source: source ?? scale)
    }

    private var enabled: BodySettings {
        var settings = BodySettings()
        settings.enabled = true
        return settings
    }

    private func app(_ body: BodySettings, birthYear: Int? = 1992) -> AppSettings {
        var settings = AppSettings()
        settings.body = body
        settings.birthYear = birthYear
        return settings
    }

    // MARK: Trend smoothing

    @Test func weekAverageNeedsThreeReadingsInTheLastSevenDays() {
        let two = [reading(80, day: -1), reading(81, day: 0)]
        let three = [reading(79, day: -6), reading(80, day: -1), reading(81, day: 0)]

        let none = BodyTrends.trend(two, metric: .mass, weeks: 4, today: at(12), calendar: calendar).weekAverage
        let average = BodyTrends.trend(three, metric: .mass, weeks: 4, today: at(12), calendar: calendar).weekAverage

        let expected = 80.0
        #expect(none == nil)
        #expect(average == expected)
    }

    /// The Trends link never calls a single reading the 7-day average: with fewer than three readings in the
    /// last 7 days it names the last reading and its day, as the trend card does.
    @Test func theTrendsLineCallsOnlyAnAverageAnAverage() {
        let s = L10n.body(.en)
        let day: (Date) -> String = { _ in "18 Nov" }
        let single = BodyTrends.trend([reading(80.4, day: -10)], metric: .mass, weeks: 4, today: at(12), calendar: calendar)
        #expect(s.summary(single, day: day, language: .en) == "Last reading 80.4 kg · 18 Nov")
        let three = [reading(79, day: -6), reading(80, day: -1), reading(81, day: 0)]
        let averaged = BodyTrends.trend(three, metric: .mass, weeks: 4, today: at(12), calendar: calendar)
        #expect(s.summary(averaged, day: day, language: .en) == "7-day average 80.0 kg")
        #expect(s.summary(nil, day: day, language: .en) == s.trendsNoReadings)
    }

    @Test func readingsOlderThanSevenDaysDoNotEnterTheAverage() {
        let readings = [reading(70, day: -7), reading(80, day: -2), reading(80, day: -1), reading(80, day: 0)]

        let average = BodyTrends.trend(readings, metric: .mass, weeks: 4, today: at(12), calendar: calendar).weekAverage

        let expected = 80.0
        #expect(average == expected)
    }

    @Test func eachPointCarriesItsTrailingSevenDayAverage() throws {
        let readings = (0..<10).map { reading(80 + Double($0) * 0.1, day: $0 - 9) }

        let trend = BodyTrends.trend(readings, metric: .mass, weeks: 4, today: at(12), calendar: calendar)

        let first = try #require(trend.points.first)
        let last = try #require(trend.points.last)
        let lastAverage = try #require(last.average)
        #expect(trend.points.count == 10)
        #expect(first.average == nil)
        #expect(abs(lastAverage - 80.6) < 1e-9)
    }

    @Test func oneOddMorningDoesNotTipTheChange() throws {
        // 80 kg falling to 79 kg over four weeks, plus one dehydrated morning.
        var readings = stride(from: -27, through: 0, by: 3).map { day in
            reading(80 - Double(day + 27) / 27, day: day)
        }
        readings.append(reading(76, day: -13))
        readings.sort { $0.date < $1.date }

        let trend = BodyTrends.trend(readings, metric: .mass, weeks: 4, today: at(12), calendar: calendar)

        let change = try #require(trend.change)
        let direction = trend.direction
        #expect(abs(change + 1.04) < 0.1)
        #expect(direction == .down)
    }

    @Test func aChangeNeedsFourReadingsSpreadOverHalfThePeriod() {
        let three = [reading(80, day: -20), reading(79.5, day: -10), reading(79, day: 0)]
        let bunched = (0..<6).map { reading(80 - Double($0) * 0.2, day: $0 - 5) }

        let fromThree = BodyTrends.trend(three, metric: .mass, weeks: 4, today: at(12), calendar: calendar).change
        let fromBunched = BodyTrends.trend(bunched, metric: .mass, weeks: 4, today: at(12), calendar: calendar).change

        #expect(fromThree == nil)
        #expect(fromBunched == nil)
    }

    @Test func smallChangesReadAsAboutTheSame() {
        let mass = stride(from: -27, through: 0, by: 3).map { reading(80 + Double($0 + 27) / 27 * 0.3, day: $0) }

        let trend = BodyTrends.trend(mass, metric: .mass, weeks: 4, today: at(12), calendar: calendar)

        let direction = trend.direction
        #expect(direction == .aboutTheSame)
        #expect(L10n.body(.en).change(trend, language: .en) == "About the same over 4 weeks (within 0.5 kg)")
    }

    /// The individual error of a bioimpedance scale (about 2 %BF for change) is larger than a
    /// season's change, so body fat and lean mass show the line without a change figure.
    @Test func bodyFatAndLeanMassGetNoChangeFigure() {
        let fat = stride(from: -27, through: 0, by: 3).map { reading(18 - Double($0 + 27) / 27 * 3, .fatPercentage, day: $0) }
        let lean = stride(from: -27, through: 0, by: 3).map { reading(64 + Double($0 + 27) / 27 * 2, .leanMass, day: $0) }

        let fatTrend = BodyTrends.trend(fat, metric: .fatPercentage, weeks: 4, today: at(12), calendar: calendar)
        let leanTrend = BodyTrends.trend(lean, metric: .leanMass, weeks: 4, today: at(12), calendar: calendar)

        let s = L10n.body(.en)
        #expect(fatTrend.change == nil)
        #expect(leanTrend.direction == nil)
        #expect(fatTrend.points.count == 10)
        #expect(s.change(fatTrend, language: .en) == s.estimateNote)
        #expect(s.change(leanTrend, language: .en) == s.estimateNote)
    }

    @Test func twelveWeeksLookFurtherBackThanFour() throws {
        let readings = stride(from: -83, through: 0, by: 2).map { reading(82 - Double($0 + 83) / 83 * 2, day: $0) }

        let four = BodyTrends.trend(readings, metric: .mass, weeks: 4, today: at(12), calendar: calendar)
        let twelve = BodyTrends.trend(readings, metric: .mass, weeks: 12, today: at(12), calendar: calendar)

        let fourChange = try #require(four.change)
        let twelveChange = try #require(twelve.change)
        #expect(four.points.count == 14)
        #expect(twelve.points.count == 42)
        #expect(abs(twelveChange + 2.02) < 0.05)
        #expect(abs(fourChange + 0.67) < 0.05)
    }

    // MARK: Source selection

    /// Decision Z11 (4 Dec 2026): trends use one scale, the one with the most days, or the chosen one.
    @Test func trendsTakeOnlyTheScaleWithTheMostDays() {
        let readings = [reading(70, day: -3, source: other), reading(80, day: -2), reading(80.1, day: -1),
                        reading(71, day: -1, source: other), reading(80.2, day: 0)]
        let trend = BodySourceSelector.trendReadings(readings, metric: .mass, choice: .automatic, calendar: calendar)
        #expect(trend.map(\.value) == [80, 80.1, 80.2])
        #expect(trend.allSatisfy { $0.source == scale })
    }

    @Test func aChosenScaleTrendsAloneAndAMissingOneFallsBack() {
        let readings = [reading(80, day: -2), reading(80.2, day: -1), reading(81, day: -1, source: other), reading(79.9, day: 0)]
        let chosen = BodySourceSelector.trendReadings(readings, metric: .mass, choice: .source(other.id), calendar: calendar)
        #expect(chosen.map(\.value) == [81])
        let gone = BodySourceSelector.trendReadings(readings, metric: .mass, choice: .source("com.example.gone"), calendar: calendar)
        #expect(gone.map(\.value) == [80, 80.2, 79.9])
    }

    @Test func theBodyScreenAndTheFuelEstimateUseOneScale() throws {
        let home = [-6, -4, -2, 0].map { reading(80, day: $0) }
        let gym = [-5, -3].map { reading(60, day: $0, hour: 18, source: other) }
        let settings = app(enabled)
        let overview = try #require(BodyComposition.overview(settings: settings, readings: home + gym, sessions: [], weeks: 4,
                                                             now: at(12), calendar: calendar))
        let mass = try #require(overview.trends.first { $0.metric == .mass })
        #expect(mass.points.map(\.value) == [80, 80, 80, 80])
        let average: Double? = 80
        #expect(mass.weekAverage == average)
        let fuel = try #require(RecoveryNutrition.bodyMass(settings: settings, readings: home + gym, now: at(12), calendar: calendar))
        let kg: Double = 80
        #expect(fuel.kg == kg)
    }

    @Test func eachDayTakesOneScalesFirstReading() {
        let readings = [
            reading(80.4, day: 0, hour: 18), reading(79.8, day: 0, hour: 7), reading(81.0, day: 0, hour: 7.5, source: other),
            reading(80.1, day: -1), reading(80.0, day: -2),
        ]

        let daily = BodySourceSelector.daily(readings, metric: .mass, choice: .automatic, calendar: calendar)

        #expect(daily.map(\.value) == [80.0, 80.1, 79.8])
        #expect(daily.allSatisfy { $0.source == scale })
    }

    @Test func chosenScaleWinsAndOtherDaysFallBack() {
        let readings = [reading(80, day: -2), reading(80.2, day: -1), reading(81, day: -1, source: other), reading(79.9, day: 0)]

        let daily = BodySourceSelector.daily(readings, metric: .mass, choice: .source(other.id), calendar: calendar)

        #expect(daily.map(\.value) == [80, 81, 79.9])
    }

    @Test func automaticTakesTheScaleWithMostDays() {
        let readings = [reading(70, day: -3, source: other), reading(80, day: -2), reading(80.1, day: -1),
                        reading(71, day: -1, source: other), reading(80.2, day: 0)]

        let daily = BodySourceSelector.daily(readings, metric: .mass, choice: .automatic, calendar: calendar)

        #expect(daily.map(\.value) == [70, 80, 80.1, 80.2])
    }

    @Test func usageCountsDaysPerScale() {
        let readings = [reading(80, day: -2), reading(18, .fatPercentage, day: -2), reading(80, day: -1),
                        reading(71, day: -1, source: other)]

        let usage = BodySourceSelector.usage(readings, since: at(0, day: -30), calendar: calendar)

        #expect(usage.map(\.source.name) == ["Scale", "Other scale"])
        #expect(usage.map(\.count) == [2, 1])
    }

    // MARK: Sweat loss

    private let match = BodySessionWindow(id: UUID(), start: Date(timeIntervalSince1970: 1_795_824_000 + 10 * 3600),
                                          end: Date(timeIntervalSince1970: 1_795_824_000 + 11.75 * 3600))

    @Test func sweatLossFromWeighInsAroundTheSession() throws {
        let readings = [reading(80, day: 0, hour: 9), reading(78.8, day: 0, hour: 12.25)]

        let loss = try #require(Hydration.sweatLoss(match, readings: readings, choice: .automatic, calendar: calendar))

        let litres = try #require(loss.fluidLitres)
        #expect(abs(loss.lossKg - 1.2) < 1e-9)
        #expect(abs(loss.percentOfBodyMass - 1.5) < 1e-9)
        #expect(abs(litres.lowerBound - 1.5) < 1e-9)
        #expect(abs(litres.upperBound - 1.8) < 1e-9)
        #expect(!loss.isAboveTwoPercent)
    }

    @Test func weighInsMoreThanTwoHoursAwayDoNotCount() {
        let early = [reading(80, day: 0, hour: 7.9), reading(78.8, day: 0, hour: 12)]
        let late = [reading(80, day: 0, hour: 9), reading(78.8, day: 0, hour: 13.8)]

        let fromEarly = Hydration.sweatLoss(match, readings: early, choice: .automatic, calendar: calendar)
        let fromLate = Hydration.sweatLoss(match, readings: late, choice: .automatic, calendar: calendar)

        #expect(fromEarly == nil)
        #expect(fromLate == nil)
    }

    @Test func twoScalesAreNeverPaired() {
        let readings = [reading(80, day: 0, hour: 9), reading(78.8, day: 0, hour: 12, source: other)]

        let loss = Hydration.sweatLoss(match, readings: readings, choice: .automatic, calendar: calendar)

        #expect(loss == nil)
    }

    @Test func theLatestWeighInBeforeAndTheFirstAfterAreUsed() throws {
        let readings = [reading(80.3, day: 0, hour: 8.5), reading(80, day: 0, hour: 9.5), reading(78.9, day: 0, hour: 12),
                        reading(79.6, day: 0, hour: 13)]

        let loss = try #require(Hydration.sweatLoss(match, readings: readings, choice: .automatic, calendar: calendar))

        #expect(loss.before.value == 80)
        #expect(loss.after.value == 78.9)
    }

    @Test func chosenScaleWinsWhenBothHaveAPair() throws {
        let readings = [reading(80, day: 0, hour: 9), reading(79, day: 0, hour: 12),
                        reading(81, day: 0, hour: 9, source: other), reading(80.5, day: 0, hour: 12, source: other)]

        let loss = try #require(Hydration.sweatLoss(match, readings: readings, choice: .source(other.id), calendar: calendar))

        #expect(loss.before.source == other)
    }

    @Test func noLossGivesNoDrinkAdviceAndBigLossesAreFlagged() throws {
        let none = [reading(80, day: 0, hour: 9), reading(79.85, day: 0, hour: 12)]
        let big = [reading(80, day: 0, hour: 9), reading(78.2, day: 0, hour: 12)]

        let flat = try #require(Hydration.sweatLoss(match, readings: none, choice: .automatic, calendar: calendar))
        let heavy = try #require(Hydration.sweatLoss(match, readings: big, choice: .automatic, calendar: calendar))

        #expect(!flat.isLoss)
        #expect(flat.fluidLitres == nil)
        #expect(L10n.body(.en).fluidLines(flat, language: .en) == ["Less than 0.2 kg between the two weigh-ins: no measurable loss."])
        #expect(heavy.isAboveTwoPercent)
        #expect(L10n.body(.en).fluidLines(heavy, language: .en) == [
            "1.8 kg lighter after the session (2.2 % of body mass)",
            "To recover fully before your next session, drink about 2.2–2.7 L over the next few hours, ideally with a meal or a salty snack.",
            "That is more than 2 % of body mass. UEFA's nutrition statement advises avoiding a loss of more than 2–3 %. Above this, endurance often drops in lab studies; on hot days, try drinking a bit more during sessions.",
        ])
        let percentOnly = L10n.body(.en).fluidLines(heavy, showsKilograms: false, language: .en).first
        let expectedShare = "2.2 % lighter after the session"
        #expect(percentOnly == expectedShare)
    }

    @Test func sessionsWithoutWeighInsAreSkippedNewestFirst() {
        let older = BodySessionWindow(id: UUID(), start: at(18, day: -2), end: at(19.2, day: -2))
        let unweighed = BodySessionWindow(id: UUID(), start: at(18, day: -1), end: at(19.2, day: -1))
        let readings = [reading(80, day: 0, hour: 9), reading(79, day: 0, hour: 12),
                        reading(80.5, day: -2, hour: 17), reading(79.9, day: -2, hour: 20)]

        let losses = Hydration.sweatLosses([older, unweighed, match], readings: readings, choice: .automatic, calendar: calendar)

        #expect(losses.map(\.sessionID) == [match.id, older.id])
    }

    // MARK: Morning note

    private func mornings(_ values: [Double], source: HealthSource? = nil) -> [BodyReading] {
        values.enumerated().map { index, value in reading(value, day: index - values.count, source: source) }
    }

    @Test func aMorningMoreThanOnePercentBelowTheUsualAddsANote() throws {
        let baseline = mornings([80, 80.2, 79.8, 80.1, 79.9])

        let small = Hydration.morningNote(readings: baseline + [reading(79.3, day: 0)], choice: .automatic, now: at(9),
                                          calendar: calendar)
        let note = try #require(Hydration.morningNote(readings: baseline + [reading(79.1, day: 0)], choice: .automatic,
                                                      now: at(9), calendar: calendar))

        let usual = 80.0
        #expect(small == nil)
        #expect(note.usual == usual)
        #expect(abs(note.dropPercent - 1.125) < 1e-9)
    }

    @Test func exactlyOnePercentIsNoNote() {
        let readings = mornings([80, 80, 80]) + [reading(79.2, day: 0)]

        let note = Hydration.morningNote(readings: readings, choice: .automatic, now: at(9), calendar: calendar)

        #expect(note == nil)
    }

    /// Scale values are decimals; their binary differences land a hair off the thresholds.
    @Test func thresholdsHoldForDecimalScaleValues() throws {
        let tenth = try #require(Hydration.sweatLoss(match, readings: [reading(72.6, day: 0, hour: 9), reading(72.4, day: 0, hour: 12)],
                                                     choice: .automatic, calendar: calendar))
        let twoPercent = try #require(Hydration.sweatLoss(match, readings: [reading(70, day: 0, hour: 9), reading(68.6, day: 0, hour: 12)],
                                                          choice: .automatic, calendar: calendar))
        let onePercent = Hydration.morningNote(readings: mornings([70, 70, 70]) + [reading(69.3, day: 0)], choice: .automatic,
                                               now: at(9), calendar: calendar)

        #expect(tenth.isLoss)
        #expect(!twoPercent.isAboveTwoPercent)
        #expect(onePercent == nil)
    }

    @Test func theNoteNeedsThreeEarlierMornings() {
        let readings = mornings([80, 80]) + [reading(78, day: 0)]

        let note = Hydration.morningNote(readings: readings, choice: .automatic, now: at(9), calendar: calendar)

        #expect(note == nil)
    }

    @Test func eveningAndOtherScaleReadingsAreNotMornings() {
        let evening = mornings([80, 80, 80]) + [reading(78, day: 0, hour: 19)]
        let otherScale = mornings([82, 82, 82], source: other) + [reading(80, day: 0)]

        let fromEvening = Hydration.morningNote(readings: evening, choice: .automatic, now: at(20), calendar: calendar)
        let fromOther = Hydration.morningNote(readings: otherScale, choice: .automatic, now: at(9), calendar: calendar)

        #expect(fromEvening == nil)
        #expect(fromOther == nil)
    }

    @Test func mornigsOlderThanAWeekAreNotTheBaseline() {
        let readings = [reading(85, day: -10), reading(85, day: -9), reading(85, day: -8), reading(80, day: 0)]

        let note = Hydration.morningNote(readings: readings, choice: .automatic, now: at(9), calendar: calendar)

        #expect(note == nil)
    }

    // MARK: Opt-in

    @Test func bodyMeasurementsAreOffByDefault() {
        let settings = AppSettings()

        #expect(!settings.body.enabled)
        #expect(!settings.body.includeInBackups)
        #expect(settings.body.source == .automatic)
    }

    @Test func nothingIsComputedWhileOff() {
        let readings = mornings([80, 80, 80]) + [reading(78, day: 0), reading(80, day: 0, hour: 9.5), reading(78.8, day: 0, hour: 12)]
        let off = BodySettings()

        let overview = BodyComposition.overview(settings: app(off), readings: readings, sessions: [match], weeks: 4, now: at(13),
                                                calendar: calendar)
        let loss = BodyComposition.sweatLoss(settings: off, session: match, readings: readings, calendar: calendar)
        let note = BodyComposition.morningNote(settings: off, readings: readings, now: at(13), calendar: calendar)
        let read = BodyComposition.readMetrics(app(off), now: at(13), calendar: calendar)
        let onOverview = BodyComposition.overview(settings: app(enabled), readings: readings, sessions: [match], weeks: 4,
                                                  now: at(13), calendar: calendar)

        #expect(overview == nil)
        #expect(loss == nil)
        #expect(note == nil)
        #expect(read.isEmpty)
        #expect(onOverview?.trends.map(\.metric) == [.mass])
        #expect(onOverview?.sweatLosses.count == 1)
        #expect(onOverview?.morningNote != nil)
    }

    @Test func bodyFatAndLeanMassNeedTheirOwnSwitch() throws {
        let readings = [reading(80, day: 0), reading(18, .fatPercentage, day: 0), reading(65.6, .leanMass, day: 0)]
        var composition = enabled
        composition.composition = true

        let massOnly = try #require(BodyComposition.overview(settings: app(enabled), readings: readings, sessions: [], weeks: 4,
                                                             now: at(9), calendar: calendar))
        let all = try #require(BodyComposition.overview(settings: app(composition), readings: readings, sessions: [], weeks: 4,
                                                        now: at(9), calendar: calendar))

        #expect(massOnly.trends.map(\.metric) == [.mass])
        #expect(BodyComposition.readMetrics(app(enabled), now: at(9), calendar: calendar) == [.mass])
        #expect(all.trends.map(\.metric) == BodyMetric.allCases)
    }

    /// IOC REDs consensus: body composition assessment under 18 only for medical reasons.
    @Test func underEighteenOnlyFluidAndTheMorningNoteAsPercentages() throws {
        var composition = enabled
        composition.composition = true
        let readings = mornings([80, 80, 80]) + [reading(78, day: 0), reading(18, .fatPercentage, day: 0),
                                                reading(80, day: 0, hour: 9.5), reading(78.8, day: 0, hour: 12)]
        let minor = app(composition, birthYear: 2009)

        let overview = try #require(BodyComposition.overview(settings: minor, readings: readings, sessions: [match], weeks: 4,
                                                             now: at(13), calendar: calendar))

        #expect(overview.isMinor)
        #expect(overview.trends.isEmpty)
        #expect(overview.hasReadings)
        #expect(overview.sweatLosses.count == 1)
        #expect(overview.morningNote != nil)
        #expect(BodyComposition.readMetrics(minor, now: at(13), calendar: calendar) == [.mass])
        #expect(BodyComposition.isMinor(birthYear: 2008, now: at(13), calendar: calendar))
        #expect(!BodyComposition.isMinor(birthYear: 2007, now: at(13), calendar: calendar))
        #expect(!BodyComposition.isMinor(birthYear: nil, now: at(13), calendar: calendar))
    }

    @Test func anUnknownBirthYearKeepsBodyFatAndLeanMassHidden() throws {
        var composition = enabled
        composition.composition = true
        let readings = [reading(80, day: 0), reading(18, .fatPercentage, day: 0), reading(65.6, .leanMass, day: 0)]
        var settings = app(composition)
        settings.birthYear = nil

        let overview = try #require(BodyComposition.overview(settings: settings, readings: readings, sessions: [], weeks: 4,
                                                             now: at(9), calendar: calendar))

        #expect(BodyComposition.readMetrics(settings, now: at(9), calendar: calendar) == [.mass])
        #expect(overview.trends.map(\.metric) == [.mass])
    }

    @Test func backupsCarryReadingsOnlyWhenThePlayerIncludesThem() {
        let readings = [reading(80, day: 0)]
        var included = enabled
        included.includeInBackups = true
        var offButIncluded = BodySettings()
        offButIncluded.includeInBackups = true

        #expect(BodyComposition.backupReadings(settings: enabled, readings: readings).isEmpty)
        #expect(BodyComposition.backupReadings(settings: offButIncluded, readings: readings).isEmpty)
        #expect(BodyComposition.backupReadings(settings: included, readings: readings) == readings)
    }

    @Test func backupFileRoundTripsBodyReadings() throws {
        var contents = BackupContents(createdAt: day0, appVersion: "1.0")
        contents.bodyReadings = [reading(80, day: 0), reading(17.5, .fatPercentage, day: 0)]
        let empty = BackupContents(createdAt: day0, appVersion: "1.0")

        let restored = try BackupArchive.decode(BackupArchive.encode(contents)).contents
        let restoredEmpty = try BackupArchive.decode(BackupArchive.encode(empty)).contents

        #expect(restored.bodyReadings == contents.bodyReadings)
        #expect(restoredEmpty.bodyReadings.isEmpty)
    }

    @Test func settingsSavedBeforeBodyMeasurementsStillLoad() throws {
        let old = Data(#"{"onboardingDone":true,"saveToHealth":false}"#.utf8)

        let settings = try JSONDecoder().decode(AppSettings.self, from: old)

        #expect(settings.onboardingDone)
        #expect(!settings.body.enabled)
    }

    @Test func restoredReadingsJoinWithoutDuplicates() {
        let phone = [reading(80, day: -1), reading(79.8, day: 0)]
        let backup = [reading(80, day: -1), reading(80.4, day: -2)]

        let merged = BodyComposition.mergeRestored(phone, backup)

        #expect(merged.map(\.value) == [80.4, 80, 79.8])
    }

    @Test(arguments: TestClocks.days)
    func demoDataShowsEverything(_ clock: ClockCase) throws {
        let now = clock.now
        let calendar = clock.calendar
        let readings = DemoData.bodyReadings(now: now, calendar: calendar)
        let sessions = DemoData.library(now: now, calendar: calendar).map(\.bodySessionWindow)

        var composition = enabled
        composition.composition = true

        let overview = try #require(BodyComposition.overview(settings: app(composition), readings: readings, sessions: sessions,
                                                             weeks: 12, now: now, calendar: calendar))

        #expect(overview.trends.map(\.metric) == BodyMetric.allCases)
        #expect(overview.trends.allSatisfy { $0.weekAverage != nil })
        #expect(overview.trends.first?.change != nil)
        #expect(overview.morningNote != nil)
        #expect(overview.sweatLosses.count == 3)
        #expect(overview.sweatLosses.contains { $0.isAboveTwoPercent })
    }
}
