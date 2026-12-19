@testable import AppCore
import Foundation
import Testing

/// Sleep stages per night from one source, the player's usual range per stage and patterns from their own data.
struct SleepStagesTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// 2026-11-28 00:00 UTC.
    private let day0 = Date(timeIntervalSince1970: 1_795_824_000)
    private let watch = HealthSource(id: "com.apple.health.A1", name: "Martin's Apple Watch", isAppleWatch: true)
    private let oura = HealthSource(id: "com.ouraring.oura", name: "Oura", isAppleWatch: false)

    private func at(_ hours: Double, day: Int = 0) -> Date {
        day0.addingTimeInterval(Double(day) * 86_400 + hours * 3600)
    }

    private func sample(_ stage: SleepStage?, _ from: Double, _ to: Double, day: Int = 0,
                        source: HealthSource? = nil, asleep: Bool? = nil) -> HealthSleepSample {
        HealthSleepSample(source: source ?? watch, start: at(from, day: day), end: at(to, day: day),
                          isAsleep: asleep ?? (stage != nil && stage != .awake), stage: stage)
    }

    /// 23:00–06:00: core, deep, core, REM, awake, core, REM.
    private var stagedNight: [HealthSleepSample] {
        [sample(.core, -1, 0.5), sample(.deep, 0.5, 1.5), sample(.core, 1.5, 3), sample(.rem, 3, 3.5),
         sample(.awake, 3.5, 3.75), sample(.core, 3.75, 5), sample(.rem, 5, 6)]
    }

    private func lastNight(_ samples: [HealthSleepSample]) throws -> SleepNight {
        try #require(HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).last)
    }

    // MARK: One night

    @Test func stagesOfTheNightAreSummedPerStage() throws {
        let night = try lastNight(stagedNight)
        let stages = try #require(night.stages)

        let minutes = SleepStage.allCases.map { stages.minutes($0) }
        #expect(minutes == [15, 90, 255, 60])
        #expect(isClose(night.hours, 6.75))
        #expect(isClose(stages.asleepSeconds, night.asleepSeconds))
    }

    @Test func sharesAreOfTheSleepAndTheHalvesSplitTheNight() throws {
        let stages = try #require(try lastNight(stagedNight).stages)

        let deepShare = try #require(stages.share(.deep))
        let deepEarly = try #require(stages.firstHalfShare(.deep))
        let remEarly = try #require(stages.firstHalfShare(.rem))
        #expect(isClose(deepShare, 60 / 405))
        #expect(isClose(deepEarly, 1))
        #expect(isClose(remEarly, 0))
        #expect(stages.share(.awake) == nil)
    }

    @Test func aRingWithoutStagesKeepsItsTotalButHasNoStages() throws {
        let night = try lastNight([sample(nil, -1, 6, source: oura, asleep: true)])

        #expect(night.stages == nil)
        #expect(isClose(night.hours, 7))
    }

    @Test func aStagedSampleWinsOverAnUnspecifiedOneAtTheSameTime() throws {
        let night = try lastNight(stagedNight + [sample(nil, -1, 2, asleep: true)])
        let stages = try #require(night.stages)

        #expect(stages.minutes(.core) == 255)
        #expect(isClose(stages.unspecifiedSeconds, 0))
        #expect(isClose(stages.asleepSeconds, night.asleepSeconds))
    }

    @Test func aMostlyUnstagedNightHasNoStages() throws {
        let night = try lastNight([sample(.deep, -1, 0), sample(nil, 0, 6, asleep: true)])

        #expect(night.stages == nil)
    }

    @Test func aNapCountsInTheTotalButNotInTheStages() throws {
        let night = try lastNight([sample(.core, -1, 6, day: -1), sample(.core, 14, 15, day: -1)] + stagedNight)
        let stages = try #require(night.stages)

        #expect(isClose(night.hours, 7.75))
        #expect(stages.minutes(.core) == 255)
    }

    @Test func awakeTimeBeforeFallingAsleepIsNotPartOfTheNight() throws {
        let night = try lastNight([sample(.awake, -2, -1)] + stagedNight)
        let stages = try #require(night.stages)

        #expect(stages.minutes(.awake) == 15)
    }

    @Test func inBedSamplesAreIgnored() throws {
        let night = try lastNight(stagedNight + [sample(nil, -1.5, 6.5, asleep: false)])
        let stages = try #require(night.stages)

        #expect(stages.minutes(.awake) == 15)
        #expect(isClose(night.hours, 6.75))
    }

    // MARK: Usual range and deviations

    /// Nights ending on day0 − n; `minutes` gives (awake, REM, core, deep) for night n (0 = last night).
    private func nights(_ count: Int, source: HealthSource? = nil,
                        _ minutes: (Int) -> (Double, Double, Double, Double)?) -> [SleepNight] {
        (0..<count).compactMap { n in
            let day = at(0, day: -n)
            guard let m = minutes(n) else {
                return SleepNight(day: day, asleepSeconds: 7 * 3600, source: source ?? oura)
            }
            let stages = SleepStageBreakdown(awakeSeconds: m.0 * 60, remSeconds: m.1 * 60, coreSeconds: m.2 * 60,
                                             deepSeconds: m.3 * 60)
            return SleepNight(day: day, asleepSeconds: stages.asleepSeconds, source: source ?? watch, endedAt: at(6.5, day: -n),
                              stages: stages)
        }
    }

    /// Deep sleep 60…80 min (median 70), REM 90, core 240, awake 20, with a little spread.
    private func usual(_ n: Int) -> (Double, Double, Double, Double) {
        let wobble = Double(n % 5) - 2
        return (20 + wobble, 90 + 2 * wobble, 240 + 3 * wobble, 70 + 5 * wobble)
    }

    private func report(_ sleep: [SleepNight], wellness: [WellnessEntry] = [], fixtures: [AppCore.Fixture] = [],
                        language: AppLanguage = .en) -> SleepStageReport {
        SleepStages.report(PersonalInsightInput(today: at(9), wellness: wellness, sleep: sleep, fixtures: fixtures),
                           calendar: calendar, language: language)
    }

    @Test func theUsualRangeWaitsForFourteenNights() {
        let result = report(nights(14) { usual($0) })

        #expect(result.status == .learning)
        #expect(result.rows.allSatisfy { $0.usual == nil })
        #expect(result.note == "Your usual range for each stage shows after 1 more night with stages.")
    }

    @Test func theUsualRangeIsTheMedianPlusMinusARobustSpread() throws {
        let result = report(nights(29) { usual($0) })
        let deep = try #require(result.rows.first { $0.stage == .deep })

        #expect(result.status == .ready)
        // Deep: 60, 65, 70, 75, 80 in turn; median 70, MAD 5, spread 1.4826 × 5 ≈ 7.4.
        #expect(deep.usualMinutes == 63...77)
        #expect(deep.usual == "usually 63–77 min")
    }

    @Test func aWeekClearlyOffTheUsualIsFlagged() throws {
        // The last 7 nights: deep 30 min (usually about 70), REM 100 (usually about 92, inside the 15-minute margin).
        let result = report(nights(29) { $0 < 7 ? (20, 100, 245, 30) : usual($0) })
        let deep = try #require(result.rows.first { $0.stage == .deep })
        let rem = try #require(result.rows.first { $0.stage == .rem })

        #expect(deep.deviation == .below)
        #expect(deep.deviationText == "Last 7 nights less than usual (median 30 min)")
        #expect(rem.deviation == nil)
    }

    @Test func oneUnusualNightIsNeverFlagged() throws {
        let result = report(nights(29) { $0 == 0 ? (60, 30, 300, 10) : usual($0) })

        #expect(result.rows.allSatisfy { $0.deviation == nil })
    }

    @Test func aSmallDifferenceIsNeverFlaggedEvenWhenTheUsualIsNarrow() throws {
        // Every earlier night exactly 70 min deep sleep: the spread is 0, 82 is still within the 15-minute margin.
        let result = report(nights(29) { $0 < 7 ? (20, 90, 240, 82) : (20, 90, 240, 70) })
        let deep = try #require(result.rows.first { $0.stage == .deep })

        #expect(deep.deviation == nil)
    }

    @Test func nightsOfAnotherDeviceStayOutOfTheUsualRange() throws {
        // A ring wrote nights 14…28 with much more deep sleep; last night and nights 1…13 are from the watch.
        let watchNights = nights(14) { usual($0) }
        let ringNights = nights(29, source: oura) { usual($0) }.filter { $0.day < at(0, day: -13) }.map { night -> SleepNight in
            var ring = night
            ring.stages?.deepSeconds = 150 * 60
            return ring
        }

        let result = report(watchNights + ringNights)

        #expect(result.status == .learning)
        #expect(result.usualNights == 13)
    }

    /// Decision Z10: a night whose length came from the ring but whose stages came from the watch counts for the watch.
    @Test func ringNightsWithTheWatchsStagesCountForTheWatch() throws {
        let mixed = nights(29) { usual($0) }.enumerated().map { n, night -> SleepNight in
            guard n % 2 == 1 else { return night }
            var copy = night
            copy.source = oura
            copy.stageSource = watch
            return copy
        }
        let result = report(mixed)
        #expect(result.status == .ready)
        #expect(result.usualNights == 28)
    }

    /// SLEEP_STAGES.md 6.1: nights under 3 h of sleep stay out of the stage statistics.
    @Test func nightsUnderThreeHoursStayOutOfTheUsualRange() throws {
        // Nights 1…6 are 2.5-hour nights with stages: without them 22 nights remain, the week has only last night.
        let result = report(nights(29) { (1...6).contains($0) ? (10, 30, 100, 20) : usual($0) })
        let deep = try #require(result.rows.first { $0.stage == .deep })

        #expect(result.usualNights == 22)
        #expect(deep.usualMinutes == 63...77)
        #expect(deep.deviation == nil)
    }

    @Test func rowsComeInTheOrderOfTheBarWithMinutesAndShares() throws {
        let result = report(nights(29) { $0 == 0 ? (20, 90, 240, 70) : usual($0) })

        #expect(result.rows.map(\.stage) == [.awake, .rem, .core, .deep])
        let core = try #require(result.rows.first { $0.stage == .core })
        #expect(core.value == "4 h 0 min")
        #expect(core.share == "60 % of sleep")
        #expect(result.rows.first?.share == nil)
    }

    @Test func aSourceWithoutStagesExplainsWhy() {
        let result = report(nights(20) { _ in nil })

        #expect(result.status == .noStages)
        #expect(result.rows.isEmpty)
        #expect(result.note?.contains("Oura") == true)
    }

    @Test func lastNightWithoutStagesSaysSo() {
        let result = report(nights(20) { $0 == 0 ? nil : usual($0) })

        #expect(result.status == .noStagesLastNight)
        #expect(result.rows.isEmpty)
    }

    @Test func noNightNoSection() {
        let result = report(nights(20) { usual($0) }.filter { $0.day < day0 })

        #expect(result.status == .noNight)
    }

    // MARK: Patterns and context

    private func entry(_ n: Int, alcohol: AlcoholAmount? = nil, caffeine: Bool? = nil) -> WellnessEntry {
        WellnessEntry(day: at(7, day: -n), fatigue: 4, sleepQuality: 4, soreness: 4, stress: 4, mood: 4,
                      alcohol: alcohol, lateCaffeine: caffeine)
    }

    @Test func afterThreeOrMoreDrinksREMIsComparedWithEveningsWithoutAlcohol() throws {
        let heavy: Set<Int> = [2, 5, 8, 11, 14, 17, 20, 23]
        let sleep = nights(29) { n in heavy.contains(n) ? (25, 60, 250, 70) : usual(n) }
        let wellness = (0..<29).map { entry($0, alcohol: heavy.contains($0) ? .threeOrMore : .zero) }

        let result = report(sleep, wellness: wellness)

        let pattern = try #require(result.patterns.first)
        #expect(pattern.sampleSize == 8)
        #expect(pattern.text.hasPrefix("After 3 or more drinks your REM sleep was 30 min shorter than after evenings without alcohol (8 vs 21 nights)."))
    }

    /// Patterns survive a last night without stages, so the accuracy note must stay under them.
    @Test func theAccuracyNoteStaysWhenOnlyPatternsAreShown() throws {
        let heavy: Set<Int> = [2, 5, 8, 11, 14, 17, 20, 23]
        let sleep = nights(29) { n in n == 0 ? nil : heavy.contains(n) ? (25, 60, 250, 70) : usual(n) }
        let wellness = (0..<29).map { entry($0, alcohol: heavy.contains($0) ? .threeOrMore : .zero) }

        let withPatterns = report(sleep, wellness: wellness)
        #expect(withPatterns.status == .noStagesLastNight)
        #expect(!withPatterns.patterns.isEmpty)
        #expect(withPatterns.showsAccuracyNote)

        let without = report(nights(20) { $0 == 0 ? nil : usual($0) })
        #expect(without.status == .noStagesLastNight)
        #expect(without.patterns.isEmpty)
        #expect(!without.showsAccuracyNote)
        #expect(report(nights(20) { usual($0) }).showsAccuracyNote)
    }

    @Test func sevenEveningsAreNotYetAPattern() {
        let heavy: Set<Int> = [2, 5, 8, 11, 14, 17, 20]
        let sleep = nights(29) { n in heavy.contains(n) ? (25, 60, 250, 70) : usual(n) }
        let wellness = (0..<29).map { entry($0, alcohol: heavy.contains($0) ? .threeOrMore : .zero) }

        #expect(report(sleep, wellness: wellness).patterns.isEmpty)
    }

    @Test func aDifferenceSmallerThanTheSmallestWorthwhileChangeIsNotShown() {
        let late: Set<Int> = [1, 3, 6, 9, 12, 15, 18, 21]
        let sleep = nights(29) { n in late.contains(n) ? (20, 90, 240, 66) : (20, 90, 240, 70) }
        let wellness = (0..<29).map { entry($0, caffeine: late.contains($0)) }

        #expect(report(sleep, wellness: wellness).patterns.isEmpty)
    }

    @Test func lateCaffeineIsComparedOnDeepSleep() throws {
        let late: Set<Int> = [1, 3, 6, 9, 12, 15, 18, 21]
        let sleep = nights(29) { n in late.contains(n) ? (20, 90, 240, 52) : usual(n) }
        let wellness = (0..<29).map { entry($0, caffeine: late.contains($0)) }

        let pattern = try #require(report(sleep, wellness: wellness).patterns.first)
        #expect(pattern.text.hasPrefix("After late caffeine your deep sleep was 18 min shorter than without it (8 vs 21 nights)."))
    }

    private func eveningMatch(daysAgo: Int) -> AppCore.Fixture {
        AppCore.Fixture(kickoff: at(19.5, day: -daysAgo), opponent: "FK \(daysAgo)", isHome: true)
    }

    @Test func nightsAfterEveningMatchesAreComparedWithOtherNights() throws {
        let matchDays = [3, 7, 11, 15, 19, 23, 27, 31]
        let after = Set(matchDays.map { $0 - 1 })
        let sleep = nights(40) { n in after.contains(n) ? (30, 70, 240, 90) : usual(n) }

        let result = report(sleep, fixtures: matchDays.map { eveningMatch(daysAgo: $0) })

        let texts = result.patterns.map(\.text)
        #expect(texts.contains { $0.hasPrefix("After evening matches your deep sleep was 20 min longer than on other nights (8 vs 32 nights).") })
        #expect(texts.contains { $0.hasPrefix("After evening matches your REM sleep was 20 min shorter than on other nights (8 vs 32 nights).") })
    }

    @Test func aWeekWithLessREMAfterShorterNightsSaysSo() {
        let result = report(nights(29) { $0 < 7 ? (20, 50, 200, 65) : usual($0) })

        #expect(result.rows.first { $0.stage == .rem }?.deviation == .below)
        #expect(result.context?.hasPrefix("These nights were also shorter (median 5 h 15 min, usually") == true)
    }

    @Test func withoutADeviationThereIsNoContextLine() {
        let result = report(nights(29) { usual($0) })

        #expect(result.context == nil)
    }

    // MARK: Explanations and demo

    @Test func everyStageHasAnExplanationInEveryLanguage() {
        for language in AppLanguage.allCases {
            for stage in SleepStage.allCases {
                let guide = SleepStages.guide(stage, language: language)
                #expect(!guide.what.isEmpty && !guide.helps.isEmpty && !guide.disrupts.isEmpty && !guide.evidence.isEmpty,
                        "\(stage) in \(language)")
            }
        }
    }

    @Test func demoNightsHaveStagesThatAddUp() throws {
        let now = at(9)
        let sleep = DemoData.sleepNights(now: now, calendar: calendar)
        #expect(sleep.allSatisfy { $0.stages != nil })
        for night in sleep {
            let stages = try #require(night.stages)
            #expect(abs(stages.asleepSeconds - night.asleepSeconds) < 1)
        }

        let input = PersonalInsightInput(today: now, wellness: DemoData.wellness(now: now, calendar: calendar), sleep: sleep,
                                         fixtures: DemoData.fixtures(now: now, calendar: calendar))
        let result = SleepStages.report(input, calendar: calendar, language: .en)

        #expect(result.status == .ready)
        // The demo's 35 nights hold five matches: too few for the eight a pattern needs.
        #expect(result.patterns.isEmpty)
    }
}
