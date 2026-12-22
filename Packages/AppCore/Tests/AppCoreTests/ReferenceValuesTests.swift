@testable import AppCore
import Foundation
import Testing

/// "Values from: men's football / women's football" (package D12b, decision P5): the one choice behind the standard speed
/// entries, the heart-rate weighting and the comparisons with references from men's football. Absent = men = main.
struct ReferenceValuesTests {
    private static let now = Date(timeIntervalSince1970: 1_795_870_800)
    private static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()

    private func women() -> AppSettings {
        var s = AppSettings()
        s.setReferenceValues(.women)
        return s
    }

    private func text(_ data: Data) -> String { String(decoding: data, as: UTF8.self) }

    private func library() -> [SessionRecord] { DemoData.library(now: Self.now, calendar: Self.calendar) }

    private func summaries(_ settings: AppSettings) -> [SessionSummary] {
        library().map { record in
            SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: settings,
                                                                     context: AnalysisContext(currentYear: 2026)))
        }
    }

    // MARK: The key

    @Test func olderSettingsLoadWithTheChoiceAbsentAndMeanMen() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"position":"defender"}"#.utf8))
        #expect(old.valuesFrom == nil && old.referenceValues == .men && old.loadWeighting == .men)
        #expect(!text(try JSONEncoder().encode(AppSettings())).contains("valuesFrom"))
    }

    @Test func theChoiceRoundTripsAndAnUnknownValueIsAbsent() throws {
        let data = try JSONEncoder().encode(women())
        #expect(text(data).contains("\"valuesFrom\":\"women\""))
        #expect(try JSONDecoder().decode(AppSettings.self, from: data).referenceValues == .women)
        let unknown = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"valuesFrom":"robots","position":"forward"}"#.utf8))
        #expect(unknown.valuesFrom == nil && unknown.position == .forward)
    }

    @Test func choosingMenStoresNothingAndAnAnalysisThenReindexes() {
        var s = women()
        s.setReferenceValues(.men)
        #expect(s == AppSettings())
        #expect(AppSettings.changesAnalysis(from: AppSettings(), to: women()))
        #expect(AppSettings.changesAnalysis(from: women(), to: AppSettings()))
        var cleared = women()
        cleared.clearReferenceValues()
        #expect(cleared == AppSettings())
    }

    // MARK: Standard speed thresholds

    /// No anchors, top speed only, aerobic speed only, both; km/h.
    private static let anchors: [(top: Double?, aerobic: Double?)] = [
        (nil, nil), (30, nil), (22, nil), (27, nil), (nil, 16), (nil, 24), (30, 16), (22, 14), (31, 25),
    ]

    @Test func absentAndMenGiveTheStandardEntriesOfMain() {
        var explicitMen = AppSettings()
        explicitMen.valuesFrom = .men
        var personal = AppSettings()
        personal.speedZoneMode = .personal
        #expect(AppSettings().speedThresholds(personalTopSpeedKmh: nil) == .standard)
        #expect(explicitMen.speedThresholds(personalTopSpeedKmh: nil) == SpeedThresholds(highSpeedKmh: 19.8, sprintKmh: 25.2,
                                                                                         highSpeedSource: .standard, sprintSource: .standard))
        // Worked by hand with the rules of main: 80 % of 30 = 24.0; the reserve rule lifts a slow top speed (22) to 19.8 + 0.66.
        let top30 = personal.speedThresholds(personalTopSpeedKmh: 30)
        #expect(top30.highSpeedKmh == 19.8 && abs(top30.sprintKmh - 24.0) < 1e-9 && top30.sprintSource == .sprintSpeed)
        let top22 = personal.speedThresholds(personalTopSpeedKmh: 22)
        #expect(top22.highSpeedKmh == 19.8 && abs(top22.sprintKmh - 20.46) < 1e-9)
        let aerobic = personal.speedThresholds(personalTopSpeedKmh: nil, aerobicSpeedKmh: 16)
        #expect(aerobic.highSpeedKmh == 16 && aerobic.highSpeedSource == .aerobicSpeed && aerobic.sprintKmh == 25.2)
        let both = personal.speedThresholds(personalTopSpeedKmh: 30, aerobicSpeedKmh: 16)
        #expect(both.highSpeedKmh == 16 && abs(both.sprintKmh - 24.0) < 1e-9)
        for (top, aerobic) in Self.anchors {
            #expect(explicitMen.speedThresholds(personalTopSpeedKmh: top, aerobicSpeedKmh: aerobic)
                    == AppSettings().speedThresholds(personalTopSpeedKmh: top, aerobicSpeedKmh: aerobic))
        }
    }

    @Test func womenGetTheFifaPairWithoutAnchorsAndTheSamePersonalEntriesWithThem() {
        var personalMen = AppSettings()
        personalMen.speedZoneMode = .personal
        var personalWomen = women()
        personalWomen.speedZoneMode = .personal

        #expect(women().speedThresholds(personalTopSpeedKmh: nil) == SpeedThresholds(highSpeedKmh: 19.0, sprintKmh: 23.0,
                                                                                    highSpeedSource: .standard, sprintSource: .standard))
        #expect(personalWomen.speedThresholds(personalTopSpeedKmh: nil, aerobicSpeedKmh: nil).highSpeedKmh == 19.0)
        #expect(personalWomen.speedThresholds(personalTopSpeedKmh: nil, aerobicSpeedKmh: nil).sprintKmh == 23.0)
        for (top, aerobic) in Self.anchors {
            let men = personalMen.speedThresholds(personalTopSpeedKmh: top, aerobicSpeedKmh: aerobic)
            let woman = personalWomen.speedThresholds(personalTopSpeedKmh: top, aerobicSpeedKmh: aerobic)
            // A personal entry wins exactly as today, also next to a standard entry of the other kind.
            if top != nil { #expect(woman.sprintKmh == men.sprintKmh && woman.sprintSource == .sprintSpeed, "\(top ?? 0)/\(aerobic ?? 0)") }
            if aerobic != nil { #expect(woman.highSpeedKmh == men.highSpeedKmh && woman.highSpeedSource == .aerobicSpeed) }
            if top == nil { #expect(woman.sprintKmh == (aerobic.map { max(23.0, $0 + 1) } ?? 23.0)) }
            if aerobic == nil { #expect(woman.highSpeedKmh == 19.0) }
            #expect(woman.sprintKmh > woman.highSpeedKmh && men.sprintKmh > men.highSpeedKmh, "\(top ?? 0)/\(aerobic ?? 0)")
        }
    }

    @Test func theSprintEntryNeverFallsToTheFastRunningEntryWhateverTheAnchors() {
        for values in ReferenceValues.allCases {
            for mode in SpeedZoneMode.allCases {
                var settings = AppSettings()
                settings.setReferenceValues(values)
                settings.speedZoneMode = mode
                for top in [nil, 5, 15, 19, 20, 24, 28, 35] as [Double?] {
                    for aerobic in [nil, 12, 17, 22, 26, 30] as [Double?] {
                        let t = settings.speedThresholds(personalTopSpeedKmh: top, aerobicSpeedKmh: aerobic)
                        #expect(t.sprintKmh > t.highSpeedKmh, "\(values) \(mode) \(top ?? 0)/\(aerobic ?? 0)")
                        let zones = settings.speedZones(personalTopSpeedKmh: top, aerobicSpeedKmh: aerobic)
                        #expect(zones.bands.map(\.lowerBound) == zones.bands.map(\.lowerBound).sorted())
                    }
                }
            }
        }
    }

    @Test func theZoneScaleAndTheSprintRuleFollowTheChoice() {
        #expect(AppSettings().speedZones(personalTopSpeedKmh: nil) == .footballSpeedKmh)
        let zones = women().speedZones(personalTopSpeedKmh: nil)
        #expect(zones.bands.first { $0.id == ZoneBand.highSpeedID }?.lowerBound == 19.0)
        #expect(zones.bands.first { $0.id == ZoneBand.sprintID }?.lowerBound == 23.0)
        #expect(zones.bands.first { $0.id == "run" }?.lowerBound == 14.4 && zones.bands.first { $0.id == "jog" }?.lowerBound == 7.2)
        #expect(AppSettings().sprintRule(personalTopSpeedKmh: nil).thresholdKmh == 25.2)
        #expect(women().sprintRule(personalTopSpeedKmh: nil).thresholdKmh == 23.0)
    }

    @Test func theWatchCountsSprintsWithTheChosenEntryAndGetsNoChoice() throws {
        let menWatch = WatchSettings(settings: AppSettings(), maxHeartRate: 190)
        #expect(menWatch.standardSprintKmh == nil && menWatch.sprintRule.thresholdKmh == 25.2)
        #expect(!text(try JSONEncoder().encode(menWatch)).contains("standard"))

        let sent = WatchSettings(settings: women(), maxHeartRate: 190)
        let decoded = try JSONDecoder().decode(WatchSettings.self, from: try JSONEncoder().encode(sent))
        #expect(decoded == sent)
        #expect(decoded.sprintRule.thresholdKmh == 23.0)
        let record = library()[0]
        let onWatch = decoded.analysis(of: record, currentYear: 2026)
        let onPhone = SessionAnalysis(record: record, settings: women(), context: AnalysisContext(currentYear: 2026))
        #expect(onWatch.thresholds == onPhone.thresholds && onWatch.thresholds.sprintKmh == 23.0)
        #expect(onWatch.report.movement.sprints.count == onPhone.report.movement.sprints.count)

        // Only the two numbers travel; a pair that matches no set means men, and an older phone's settings still decode.
        var odd = WatchSettings(maxHeartRate: 190, halfMinutes: 45)
        odd.standardHighSpeedKmh = 18.5
        odd.standardSprintKmh = 22
        #expect(odd.sprintRule.thresholdKmh == 25.2)
        let older = try JSONDecoder().decode(WatchSettings.self, from: Data(#"{"maxHeartRate":190,"halfMinutes":45}"#.utf8))
        #expect(older.sprintRule.thresholdKmh == 25.2)
    }

    @Test func theAnalysisUsesTheEntriesInUseAndTheFixedBandsStayMens() {
        let menSummaries = summaries(AppSettings())
        let womenSummaries = summaries(women())
        for (men, woman) in zip(menSummaries, womenSummaries) {
            #expect(men.speedThresholds == .standard && woman.speedThresholds == .standard(for: .women))
            // Lower entries count at least as many metres; the bands the season, the card, the load and the community
            // read (19.8 and 25.2 km/h) do not move.
            #expect(woman.highSpeedMeters >= men.highSpeedMeters)
            #expect(woman.standardHighSpeedMeters == men.standardHighSpeedMeters)
            #expect(woman.standardSprintMeters == men.standardSprintMeters)
            #expect(woman.standardSprints == men.standardSprints)
        }
        #expect(zip(menSummaries, womenSummaries).contains { $0.highSpeedMeters < $1.highSpeedMeters })
    }

    // MARK: The player's own standard bands (D12c)

    @Test func menSummariesCarryNoWomensNumbersAndTheirJsonHasNoNewKey() throws {
        for summary in summaries(AppSettings()) {
            #expect(summary.womenStandardHighSpeedMeters == nil && summary.womenStandardSprintMeters == nil && summary.womenStandardSprints == nil)
            #expect(!text(try JSONEncoder().encode(summary)).contains("womenStandard"))
        }
        #expect(SessionSummary.currentAnalysisVersion == 17)
    }

    @Test func womenSummariesCountTheOwnBandsAtNineteenAndTwentyThree() throws {
        let men = summaries(AppSettings())
        let women = summaries(women())
        for (m, w) in zip(men, women) {
            // The demo player has no personal entries, so the entries in use are the women's standard ones.
            #expect(w.womenStandardHighSpeedMeters == w.highSpeedMeters)
            #expect(w.womenStandardSprints == w.sprints)
            #expect((w.womenStandardHighSpeedMeters ?? -1) >= (m.standardHighSpeedMeters ?? 0))
            #expect((w.womenStandardSprintMeters ?? -1) >= (m.standardSprintMeters ?? 0))
        }
        #expect(zip(men, women).contains { ($1.womenStandardHighSpeedMeters ?? 0) > ($0.standardHighSpeedMeters ?? 0) })
    }

    @Test func aPersonalEntryDoesNotChangeTheWomensOwnBands() throws {
        let record = try #require(library().first { $0.kind == .match })
        let plain = SessionAnalysis(record: record, settings: women(), context: AnalysisContext(currentYear: 2026))
        for (top, aerobic) in Self.anchors {
            let context = AnalysisContext(currentYear: 2026, personalTopSpeedKmh: top, aerobicSpeedKmh: aerobic)
            let analysis = SessionAnalysis(record: record, settings: women(), context: context)
            #expect(analysis.womenStandardHighSpeedMeters == plain.womenStandardHighSpeedMeters, "\(String(describing: top)) \(String(describing: aerobic))")
            #expect(analysis.womenStandardSprintMeters == plain.womenStandardSprintMeters)
            #expect(analysis.womenStandardSprints == plain.womenStandardSprints)
        }
    }

    @Test func theSeasonCardAndTrendsReadTheOwnBandsAndWhatIsSharedStaysMens() throws {
        let men = SeasonCalculator.qualifyingMatches(summaries(AppSettings()))
        let women = SeasonCalculator.qualifyingMatches(summaries(women()))
        let menPer90 = try #require(SeasonCalculator.per90(men))
        let womenPer90 = try #require(SeasonCalculator.per90(women))
        #expect(womenPer90.highSpeedMeters >= menPer90.highSpeedMeters && womenPer90.sprintMeters >= menPer90.sprintMeters)
        #expect(womenPer90.highSpeedMeters > menPer90.highSpeedMeters)
        #expect(womenPer90.kilometres == menPer90.kilometres)
        // The shared numbers and the load model read the men's bands whatever the choice.
        #expect(SharedMatchTotals(men) == SharedMatchTotals(women))
        #expect(zip(men, women).allSatisfy { SeasonCalculator.highSpeed($0) == SeasonCalculator.highSpeed($1) })
        // A men's summary reads its own numbers as before.
        #expect(men.allSatisfy { SeasonCalculator.ownHighSpeed($0) == SeasonCalculator.highSpeed($0) })
    }

    @Test func aSummaryWhoseOwnBandsDoNotMatchTheChoiceIsRecomputed() {
        let men = summaries(AppSettings())
        let women = summaries(women())
        #expect(men.allSatisfy { $0.ownBandsDiffer(from: .women) && !$0.ownBandsDiffer(from: .men) })
        #expect(women.allSatisfy { $0.ownBandsDiffer(from: .men) && !$0.ownBandsDiffer(from: .women) })
    }

    @Test func theTextsNameTheEntriesInUseInEverySixLanguages() {
        for language in AppLanguage.allCases {
            let zones = MetricStrings.metrics(language)
            let footer = zones.standardComparisonText(for: .women, language: language)
            #expect(footer != zones.standardComparison, "\(language)")
            #expect(footer.contains("19") && footer.contains("23") && footer.contains(Format.number(19.8, digits: 1, language: language)), "\(language)")
            #expect(zones.standardComparisonText(for: .men, language: language) == zones.standardComparison)
            let season = SeasonStrings.strings(language)
            let note = season.per90Note(for: .women, language: language)
            #expect(note != season.per90Note && note.contains("19") && note.contains("23"), "\(language)")
            #expect(!note.contains(Format.number(19.8, digits: 1, language: language)), "\(language)")
            #expect(season.per90Note(for: .men, language: language) == season.per90Note)
            let card = PlayerCardStrings.strings(language)
            let fast = card.explanation(.fastRunning, values: .women, language: language)
            #expect(fast.contains("19") && fast.contains("23") && !fast.contains(Format.number(19.8, digits: 1, language: language)), "\(language)")
            #expect(!card.explanation(.sprints, values: .women, language: language).contains(Format.number(25.2, digits: 1, language: language)))
            #expect(card.explanation(.fastRunning, values: .men, language: language) == card.explanation(.fastRunning))
        }
    }

    @Test func theDemoLibraryAnalysedWithTheKeyAbsentIsTheSameAsWithMen() {
        var explicit = AppSettings()
        explicit.valuesFrom = .men
        #expect(summaries(AppSettings()) == summaries(explicit))
    }

    // MARK: TRIMP

    private static let moreOrLess = [(rest: 60.0, max: 190.0), (rest: 50.0, max: 185.0), (rest: 65.0, max: 200.0)]

    @Test func theSameHeartRateGivesTheMensTrimpWithoutTheChoiceAndTheWomensWithIt() throws {
        let summaries = summaries(AppSettings())
        let match = try #require(summaries.first { $0.heartRateProfile != nil && $0.kind == .match })
        for (rest, max) in Self.moreOrLess {
            let profile = try #require(match.heartRateProfile)
            let calibrate = { (settings: AppSettings) in
                LoadCalibration.learn(sessions: [], restingHeartRates: [], maxHeartRate: max, weighting: settings.loadWeighting,
                                      now: Self.now, calendar: Self.calendar)
            }
            var men = calibrate(AppSettings())
            var woman = calibrate(women())
            men.restingHeartRate = rest
            woman.restingHeartRate = rest
            let menTrimp = try #require(men.heartRate(match)?.trimp)
            let womenTrimp = try #require(woman.heartRate(match)?.trimp)
            #expect(menTrimp == BanisterTRIMP.load(profile, restingHeartRate: rest, maxHeartRate: max, weighting: .men)?.trimp)
            #expect(womenTrimp == BanisterTRIMP.load(profile, restingHeartRate: rest, maxHeartRate: max, weighting: .women)?.trimp)
            #expect(womenTrimp != menTrimp)
            #expect(men.weighting == .men && woman.weighting == .women)
            // The load of a session without an effort rating reads it (`LoadCalibration.load`).
            var unrated = match
            unrated.load = nil
            #expect(woman.load(unrated).load != men.load(unrated).load)
        }
    }

    @Test func learningCarriesTheWeightingIntoEverySessionsLoad() throws {
        let all = summaries(AppSettings())
        for values in ReferenceValues.allCases {
            var settings = AppSettings()
            settings.setReferenceValues(values)
            let learned = LoadCalibration.learn(sessions: all, restingHeartRates: [], maxHeartRate: 190, weighting: settings.loadWeighting,
                                                position: .midfielder, now: Self.now, calendar: Self.calendar)
            #expect(learned.weighting == values.weighting)
            for summary in all {
                let direct = summary.heartRateProfile.flatMap {
                    BanisterTRIMP.load($0, restingHeartRate: learned.restingHeartRate, maxHeartRate: 190, weighting: values.weighting)
                }
                #expect(learned.heartRate(summary)?.trimp == direct?.trimp)
            }
        }
    }

    // MARK: Comparisons with men's references

    private func seasonOfTheLibrary(_ all: [SessionSummary]) -> Season { Season.containing(all.last?.startDate ?? Self.now) }

    @Test func theCardKeepsTheOwnNumbersAndShowsNoScoresWithWomensValues() {
        let all = summaries(AppSettings())
        let season = PlayerRatingCalculator.cardSeason(for: seasonOfTheLibrary(all), summaries: all, now: Self.now, calendar: Self.calendar)
        let men = PlayerRatingCalculator.rating(summaries: all, season: season, position: .midfielder, now: Self.now,
                                                calendar: Self.calendar)
        let explicit = PlayerRatingCalculator.rating(summaries: all, season: season, position: .midfielder, now: Self.now,
                                                     values: .men, calendar: Self.calendar)
        #expect(men == explicit)
        let woman = PlayerRatingCalculator.rating(summaries: all, season: season, position: .midfielder, now: Self.now,
                                                  values: .women, calendar: Self.calendar)
        #expect(woman.comparison == .noWomensReference)
        #expect(woman.overall == nil && woman.overallT == nil && !woman.isProvisional)
        #expect(woman.scores.values.allSatisfy { $0.z == nil && $0.rangeBand == nil && $0.range == nil && $0.card == nil })
        // The player's own numbers are still there.
        #expect(woman.scores[.stamina]?.value != nil && woman.scores[.speed]?.value != nil)
        #expect(woman.scores.keys.contains(.regularity))
        // And what is compared in men's values is what the card showed before.
        if men.comparison == .compared { #expect(men.scores.values.contains { $0.z != nil }) }
    }

    @Test func theCardForFunStillSaysSoWhateverTheValues() {
        let all = summaries(AppSettings())
        let season = PlayerRatingCalculator.cardSeason(for: seasonOfTheLibrary(all), summaries: all, now: Self.now, calendar: Self.calendar)
        let fun = PlayerRatingCalculator.rating(summaries: all, season: season, position: .midfielder, now: Self.now, compare: false,
                                                values: .women, calendar: Self.calendar)
        #expect(fun.comparison == .playForFun)
    }

    @Test func theMatchAndSeasonLinesGiveWayToOneSentence() throws {
        let all = summaries(AppSettings())
        let match = try #require(all.first { $0.kind == .match && SeasonCalculator.exclusion($0) == nil })
        let sentence = ValuesStrings.strings(.en).noReference
        for language in AppLanguage.allCases {
            let expected = ValuesStrings.strings(language).noReference
            #expect(LiteratureBenchmarks.matchNote(position: .midfielder, summary: match, values: .women, language: language)
                    == .noReference(expected))
            #expect(LiteratureBenchmarks.seasonNotes(position: .midfielder, matches: all, values: .women, language: language)
                    == [.noReference(expected)])
        }
        #expect(sentence == "There is no reference from women's amateur football yet, so the app shows your own numbers.")
        // Men's values: exactly what the three functions of main return.
        let line = LiteratureBenchmarks.matchContext(position: .midfielder, summary: match, language: .en)
        let note = LiteratureBenchmarks.referenceNote(summary: match, language: .en)
        let expected: LiteratureBenchmarks.Note? = line.map { .context($0) } ?? note.map { .formatNote($0) }
        #expect(LiteratureBenchmarks.matchNote(position: .midfielder, summary: match, values: .men, language: .en) == expected)
        var season: [LiteratureBenchmarks.Note] = []
        if let context = LiteratureBenchmarks.seasonContext(position: .midfielder, matches: all, language: .en) { season.append(.context(context)) }
        if let format = LiteratureBenchmarks.seasonReferenceNote(matches: all, language: .en) { season.append(.formatNote(format)) }
        #expect(LiteratureBenchmarks.seasonNotes(position: .midfielder, matches: all, values: .men, language: .en) == season)
        // A training or a season without a match has nothing hidden and says nothing.
        let training = try #require(all.first { $0.kind == .training })
        #expect(LiteratureBenchmarks.matchNote(position: .midfielder, summary: training, values: .women) == nil)
        #expect(LiteratureBenchmarks.seasonNotes(position: .midfielder, matches: [training], values: .women).isEmpty)
    }

    @Test func theLevelsKeepTheCompetitionGapsAndLoseTheOnesFromMensStudies() {
        func row(_ metric: ComparisonMetric, _ gap: LevelGap?) -> MetricLevels {
            MetricLevels(metric: metric, you: 100, competitions: [], ownPlace: nil, gap: gap)
        }
        let report = LevelsReport(minimumMinutes: 90, minutes: 300, own: nil, ownPlayers: 6, demand: nil, metrics: [
            row(.distance, .studyStep(difference: 3, percent: 3)),
            row(.topSpeed, .noStudyDifference),
            row(.highSpeed, .competition(name: "A", target: 150, difference: 50, percent: 50, uncertainty: nil)),
            row(.sprints, .sameLevel(name: "B")),
        ])
        let cut = report.withoutMenReferences()
        #expect(cut.metrics.map(\.gap) == [nil, nil, report.metrics[2].gap, report.metrics[3].gap])
        #expect(cut.minutes == report.minutes && cut.metrics.map(\.metric) == report.metrics.map(\.metric))
    }

    // MARK: The morning note

    @Test func theMorningNoteGainsOneSentenceOnlyWithBodyMeasurementsAndTheCycleMarkBothOn() {
        let info = L10n.body(.en).morningInfoOnly
        var s = AppSettings()
        #expect(BodyComposition.morningExplanation(settings: s, language: .en) == info)
        s.cycleMark = true
        #expect(BodyComposition.morningExplanation(settings: s, language: .en) == info)
        s.body.enabled = true
        #expect(BodyComposition.morningExplanation(settings: s, language: .en) == info + " " + ValuesStrings.strings(.en).cycleMass)
        s.cycleMark = false
        #expect(BodyComposition.morningExplanation(settings: s, language: .en) == info)
        // The profile choice is not the trigger.
        var onlyWomen = women()
        onlyWomen.body.enabled = true
        #expect(BodyComposition.morningExplanation(settings: onlyWomen, language: .en) == info)
        for language in AppLanguage.allCases {
            var both = AppSettings()
            both.body.enabled = true
            both.cycleMark = true
            #expect(BodyComposition.morningExplanation(settings: both, language: language).hasSuffix(ValuesStrings.strings(language).cycleMass))
        }
    }

    // MARK: Nothing leaves the phone

    private static let marker = "valuesFrom"

    @Test func theChoiceIsInThePlayersOwnBackupAndNowhereElse() throws {
        var settings = women()
        settings.onboardingDone = true
        settings.club = "TJ Sokol"
        let backup = try BackupArchive.encode(BackupContents(createdAt: Self.now, appVersion: "0.1.0", settings: settings))
        #expect(text(backup).contains(Self.marker))
        let (restored, _) = try BackupArchive.decode(backup)
        #expect(restored.settings?.referenceValues == .women)
        let merged = BackupMerge.merge(restored, existingSessionIDs: [], settings: AppSettings(), wellness: [], morningHRV: [],
                                       fixtures: [], warmUps: [], settingsChoice: .replace)
        #expect(merged.settings.referenceValues == .women)

        // The watch gets two speed numbers and not the choice; the context carries no key of it.
        let sent = WatchSettings(settings: settings, maxHeartRate: 190)
        let watch = text(try JSONEncoder().encode(sent))
        let context = try sent.context().map { "\($0.key)=\($0.value)" }.joined()
        for place in [watch, context] {
            #expect(!place.contains(Self.marker) && !place.localizedCaseInsensitiveContains("women") && !place.contains("referenceValues"))
        }
        #expect(sent.standardHighSpeedKmh == 19.0 && sent.standardSprintKmh == 23.0)

        // The community profile, the shared recording, the session summary, the GPX file and the community's week.
        let profile = PlayerShareProfile(handle: "#Martin", country: "CZ", competition: "A", club: "B", position: .midfielder)
        #expect(!text(try JSONEncoder().encode(profile.updated(from: settings))).contains(Self.marker))
        let record = library()[0]
        let summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: settings,
                                                                               context: AnalysisContext(currentYear: 2026)))
        #expect(!text(try JSONEncoder().encode(summary)).contains(Self.marker))
        #expect(!text(try SessionCodec.encode(record.forSharing)).contains(Self.marker))
        #expect(!GPX.export(record).contains(Self.marker))
        let week = SharedWeekStats.from([summary], playerID: UUID(), weekStart: Self.now, calendar: Self.calendar)
        #expect(!text(try JSONEncoder().encode(week)).contains(Self.marker))
        // The community's numbers are the fixed bands: the same for both choices.
        let menWeek = SharedWeekStats.from(summaries(AppSettings()).prefix(1).map { $0 }, playerID: week.playerID, weekStart: Self.now,
                                           calendar: Self.calendar)
        #expect(week == menWeek)
    }

    // MARK: Texts

    @Test func everyLanguageWritesEveryTextWithoutJudgingTheChoice() {
        let banned = ["sex", "gender", "geschlecht", "sexe", "genre", "sexo", "płeć", "pohlav", "validated", "special category",
                      "art. 9", "article 9", "diagnos"]
        for language in AppLanguage.allCases {
            let s = ValuesStrings.strings(language)
            let all = [s.title, s.men, s.women, s.footer, s.noReference, s.standardZonesWomen("19", "23"), s.cycleMass]
            for text in all {
                #expect(!text.isEmpty, "\(language)")
                for word in banned { #expect(!text.lowercased().contains(word), "\(language): \(word) in \(text)") }
            }
            #expect(s.footer.contains("19,8") || s.footer.contains("19.8"), "\(language)")
            #expect(s.standardZonesWomen("19", "23").contains("19") && s.standardZonesWomen("19", "23").contains("23"), "\(language)")
            if language == .fr { #expect(all.allSatisfy { !$0.contains("vous") }) }
            if language != .en { #expect(s.noReference != ValuesStrings.strings(.en).noReference && s.women != ValuesStrings.strings(.en).women) }
        }
        #expect(Set(AppLanguage.allCases.map { ValuesStrings.strings($0).noReference }).count == AppLanguage.allCases.count)
    }

    @Test func theSpeedZoneTextsPrintTheEntriesInUse() {
        let menStandard = SpeedThresholds.standard
        let womenStandard = SpeedThresholds.standard(for: .women)
        var personal = AppSettings()
        personal.speedZoneMode = .personal
        let learning = PersonalSpeeds(mssKmh: nil, mssSessions: 2)
        for language in AppLanguage.allCases {
            let m = L10n.metrics(language)
            // Men's values: the table's own texts, character for character.
            #expect(m.thresholdsLine(menStandard, language: language) == m.thresholdsStandard)
            #expect(m.standardExplanationText(for: menStandard, language: language) == m.standardExplanation)
            let menLines = m.personalZoneLines(speeds: learning, thresholds: menStandard, testDate: nil, language: language)
            #expect(menLines == [m.highSpeedNoTest, m.sprintLearning(2, PersonalSpeeds.mssMinimumSessions)])
            // Women's values: the entries in use and no 19.8 or 25.2 where the standard entries are named.
            let line = m.thresholdsLine(womenStandard, language: language)
            let lines = m.personalZoneLines(speeds: learning, thresholds: womenStandard, testDate: nil, language: language)
            let explanation = m.standardExplanationText(for: womenStandard, language: language)
            for text in [line] + lines + [explanation] {
                #expect(!text.contains("19,8") && !text.contains("19.8") && !text.contains("25,2") && !text.contains("25.2"),
                        "\(language): \(text)")
            }
            #expect(line.contains("19") && explanation.contains("19"), "\(language)")
            #expect(line.contains("23") && lines[1].contains("23") && explanation.contains("23"), "\(language)")
            #expect(lines[0].contains("19") && !lines[0].contains("23"), "\(language)")
        }
    }
}
