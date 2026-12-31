@testable import AppCore
import Foundation
import Testing

/// The typed tables make a missing field a compile error, but not an empty text, a dropped
/// value or a plural that ignores the language. These tests call every field of every table
/// with recognisable arguments. Reflection only lists the fields: casting a closure out of `Any`
/// crashes the Windows runtime, so each table names its fields below.
struct LocalizationAuditTests {
    struct Table: Sendable {
        var name: String
        var fields: @Sendable (AppLanguage) -> [String: [String]]
        var instance: @Sendable (AppLanguage) -> Any
    }

    static let tables: [Table] = [
        Table(name: "TodayFloorStrings", fields: { fields(of: TodayFloorStrings.strings($0)) },
              instance: { TodayFloorStrings.strings($0) }),
        Table(name: "Strings", fields: { fields(of: L10n.strings($0)) }, instance: { L10n.strings($0) }),
        Table(name: "InsightStrings", fields: { fields(of: L10n.insights($0)) }, instance: { L10n.insights($0) }),
        Table(name: "ScheduleStrings", fields: { fields(of: L10n.schedule($0)) }, instance: { L10n.schedule($0) }),
        Table(name: "CommunityStrings", fields: { fields(of: L10n.communityStrings($0)) }, instance: { L10n.communityStrings($0) }),
        Table(name: "PlayerWidgetStrings", fields: { fields(of: PlayerWidgetStrings.strings($0)) }, instance: { PlayerWidgetStrings.strings($0) }),
        Table(name: "WidgetStrings", fields: { fields(of: WidgetStrings.strings($0)) }, instance: { WidgetStrings.strings($0) }),
        Table(name: "PitchStrings", fields: { fields(of: PitchStrings.strings($0)) }, instance: { PitchStrings.strings($0) }),
        Table(name: "SessionViewStrings", fields: { fields(of: SessionViewStrings.strings($0)) },
              instance: { SessionViewStrings.strings($0) }),
        Table(name: "SeasonStrings", fields: { fields(of: SeasonStrings.strings($0)) }, instance: { SeasonStrings.strings($0) }),
        Table(name: "WatchPlayStrings", fields: { fields(of: WatchPlayStrings.strings($0)) },
              instance: { WatchPlayStrings.strings($0) }),
        Table(name: "HalfTimeTipStrings", fields: { fields(of: HalfTimeTipStrings.strings($0)) },
              instance: { HalfTimeTipStrings.strings($0) }),
        Table(name: "MatchRecordStrings", fields: { fields(of: MatchRecordStrings.strings($0)) },
              instance: { MatchRecordStrings.strings($0) }),
        Table(name: "RecordingEditStrings", fields: { fields(of: RecordingEditStrings.strings($0)) },
              instance: { RecordingEditStrings.strings($0) }),
        Table(name: "GPSQualityStrings", fields: { fields(of: GPSQualityStrings.strings($0)) },
              instance: { GPSQualityStrings.strings($0) }),
        Table(name: "HeartRateTrustStrings", fields: { fields(of: HeartRateTrustStrings.strings($0)) },
              instance: { HeartRateTrustStrings.strings($0) }),
        Table(name: "ReminderPlanStrings", fields: { fields(of: ReminderPlanStrings.strings($0)) },
              instance: { ReminderPlanStrings.strings($0) }),
        Table(name: "MatchReplayStrings", fields: { fields(of: MatchReplayStrings.strings($0)) },
              instance: { MatchReplayStrings.strings($0) }),
        Table(name: "MatchDayStrings", fields: { fields(of: MatchDayStrings.strings($0)) },
              instance: { MatchDayStrings.strings($0) }),
        Table(name: "MatchDayTimelineStrings", fields: { fields(of: MatchDayTimelineStrings.strings($0)) },
              instance: { MatchDayTimelineStrings.strings($0) }),
        Table(name: "DiaryReflectionStrings", fields: { fields(of: DiaryReflectionStrings.strings($0)) },
              instance: { DiaryReflectionStrings.strings($0) }),
        Table(name: "ReturnStrings", fields: { fields(of: ReturnStrings.strings($0)) }, instance: { ReturnStrings.strings($0) }),
        Table(name: "DayPlanStrings", fields: { fields(of: L10n.plan($0)) }, instance: { L10n.plan($0) }),
        Table(name: "FitnessStrings", fields: { fields(of: L10n.fitness($0)) }, instance: { L10n.fitness($0) }),
        Table(name: "MotivationStrings", fields: { fields(of: L10n.motivation($0)) }, instance: { L10n.motivation($0) }),
        Table(name: "PlanStrings", fields: { fields(of: L10n.plans($0)) }, instance: { L10n.plans($0) }),
        Table(name: "TeamLevelStrings", fields: { fields(of: TeamLevelStrings.strings($0)) }, instance: { TeamLevelStrings.strings($0) }),
        Table(name: "BreakStrings", fields: { fields(of: BreakStrings.strings($0)) }, instance: { BreakStrings.strings($0) }),
        Table(name: "PlayerCardStrings", fields: { fields(of: PlayerCardStrings.strings($0)) },
              instance: { PlayerCardStrings.strings($0) }),
        Table(name: "CardHonestStrings", fields: { fields(of: CardHonestStrings.strings($0)) },
              instance: { CardHonestStrings.strings($0) }),
        Table(name: "ValuesStrings", fields: { fields(of: ValuesStrings.strings($0)) }, instance: { ValuesStrings.strings($0) }),
        Table(name: "FormStrings", fields: { fields(of: FormStrings.strings($0)) }, instance: { FormStrings.strings($0) }),
        Table(name: "MetricStrings", fields: { fields(of: L10n.metrics($0)) }, instance: { L10n.metrics($0) }),
        Table(name: "ReadinessBreakdownStrings", fields: { fields(of: ReadinessBreakdownStrings.strings($0)) },
              instance: { ReadinessBreakdownStrings.strings($0) }),
        Table(name: "ReminderDayStrings", fields: { fields(of: ReminderDayStrings.strings($0)) },
              instance: { ReminderDayStrings.strings($0) }),
        Table(name: "ReadinessStrings", fields: { fields(of: L10n.readiness($0)) }, instance: { L10n.readiness($0) }),
        Table(name: "LoadStrings", fields: { fields(of: L10n.load($0)) }, instance: { L10n.load($0) }),
        Table(name: "SleepStageStrings", fields: { fields(of: L10n.sleepStages($0)) }, instance: { L10n.sleepStages($0) }),
        Table(name: "SleepProfileStrings", fields: { fields(of: L10n.sleepProfile($0)) }, instance: { L10n.sleepProfile($0) }),
        Table(name: "BodyStrings", fields: { fields(of: L10n.body($0)) }, instance: { L10n.body($0) }),
        Table(name: "NutritionStrings", fields: { fields(of: L10n.nutrition($0)) }, instance: { L10n.nutrition($0) }),
        Table(name: "WorkoutStrings", fields: { fields(of: L10n.workouts($0)) }, instance: { L10n.workouts($0) }),
        Table(name: "HomeStrengthStrings", fields: { fields(of: HomeStrengthStrings.strings($0)) },
              instance: { HomeStrengthStrings.strings($0) }),
        Table(name: "PainStrings", fields: { fields(of: L10n.pain($0)) }, instance: { L10n.pain($0) }),
        Table(name: "WeatherStrings", fields: { fields(of: L10n.weather($0)) }, instance: { L10n.weather($0) }),
        Table(name: "PlanningStrings", fields: { fields(of: L10n.planning($0)) }, instance: { L10n.planning($0) }),
        Table(name: "LevelStrings", fields: { fields(of: LevelStrings.strings($0)) }, instance: { LevelStrings.strings($0) }),
        Table(name: "GuidedStrings", fields: { fields(of: L10n.guided($0)) }, instance: { L10n.guided($0) }),
        Table(name: "MyRunStrings", fields: { fields(of: MyRunStrings.strings($0)) }, instance: { MyRunStrings.strings($0) }),
        Table(name: "VideoTestStrings", fields: { fields(of: L10n.video($0)) }, instance: { L10n.video($0) }),
        Table(name: "TechniqueStrings", fields: { fields(of: L10n.technique($0)) }, instance: { L10n.technique($0) }),
        Table(name: "ExerciseAnimationStrings", fields: { fields(of: L10n.exerciseAnimation($0)) },
              instance: { L10n.exerciseAnimation($0) }),
        Table(name: "WeekReviewStrings", fields: { fields(of: L10n.weekReview($0)) }, instance: { L10n.weekReview($0) }),
        Table(name: "IntentStrings", fields: { fields(of: IntentStrings.strings($0)) }, instance: { IntentStrings.strings($0) }),
        Table(name: "GymStrings", fields: { fields(of: L10n.gym($0)) }, instance: { L10n.gym($0) }),
        Table(name: "MobilityStrings", fields: { fields(of: L10n.mobility($0)) }, instance: { L10n.mobility($0) }),
        Table(name: "RepStrings", fields: { fields(of: L10n.reps($0)) }, instance: { L10n.reps($0) }),
        Table(name: "ScoreStrings", fields: { fields(of: L10n.score($0)) }, instance: { L10n.score($0) }),
        Table(name: "SRPEStrings", fields: { fields(of: L10n.srpe($0)) }, instance: { L10n.srpe($0) }),
        Table(name: "SafetyStrings", fields: { fields(of: L10n.safety($0)) }, instance: { L10n.safety($0) }),
        Table(name: "RefuelStrings", fields: { fields(of: RefuelStrings.strings($0)) }, instance: { RefuelStrings.strings($0) }),
        Table(name: "BloodOxygenStrings", fields: { fields(of: BloodOxygenStrings.strings($0)) },
              instance: { BloodOxygenStrings.strings($0) }),
        Table(name: "IFTMaxStrings", fields: { fields(of: IFTMaxStrings.strings($0)) }, instance: { IFTMaxStrings.strings($0) }),
        Table(name: "LiveScreenStrings", fields: { fields(of: LiveScreenStrings.strings($0)) },
              instance: { LiveScreenStrings.strings($0) }),
        Table(name: "WatchStartStrings", fields: { fields(of: WatchStartStrings.strings($0)) },
              instance: { WatchStartStrings.strings($0) }),
        Table(name: "SavedSummaryStrings", fields: { fields(of: SavedSummaryStrings.strings($0)) },
              instance: { SavedSummaryStrings.strings($0) }),
        Table(name: "SupplementStrings", fields: { fields(of: SupplementStrings.strings($0)) },
              instance: { SupplementStrings.strings($0) }),
        Table(name: "KickStrings", fields: { fields(of: KickStrings.strings($0)) }, instance: { KickStrings.strings($0) }),
        Table(name: "OnboardingStrings", fields: { fields(of: OnboardingStrings.strings($0)) },
              instance: { OnboardingStrings.strings($0) }),
        Table(name: "UndoStrings", fields: { fields(of: UndoStrings.strings($0)) },
              instance: { UndoStrings.strings($0) }),
        Table(name: "FigureMuscleStrings", fields: { fields(of: FigureMuscleStrings.strings($0)) },
              instance: { FigureMuscleStrings.strings($0) }),
        Table(name: "MeStrings", fields: { fields(of: MeStrings.strings($0)) }, instance: { MeStrings.strings($0) }),
        Table(name: "PlusStrings", fields: { fields(of: PlusStrings.strings($0)) }, instance: { PlusStrings.strings($0) }),
    ]

    /// Field and case ("heartRateZone#0") → text.
    static func texts(_ table: Table, _ language: AppLanguage) -> [String: String] {
        var result: [String: String] = [:]
        for (field, cases) in table.fields(language) {
            for (i, text) in cases.enumerated() { result["\(field)#\(i)"] = text }
        }
        return result
    }

    @Test func everyFieldOfEveryTableIsProbed() {
        for table in Self.tables {
            let declared = Set(Mirror(reflecting: table.instance(.en)).children.compactMap(\.label))
            let probed = Set(table.fields(.en).keys)
            #expect(declared == probed, "\(table.name): add the new fields to fields(of:): \(declared.subtracting(probed).sorted())")
        }
    }

    @Test func everyFieldIsFilledInEveryLanguage() {
        for table in Self.tables {
            let english = Self.texts(table, .en)
            for language in AppLanguage.allCases {
                let texts = Self.texts(table, language)
                #expect(Set(texts.keys) == Set(english.keys), "\(table.name) \(language): different fields")
                for (key, text) in texts.sorted(by: { $0.key < $1.key })
                where text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Issue.record("\(table.name).\(key) is empty in \(language)")
                }
            }
        }
    }

    /// A value the English text shows (a number, a name) must appear in every translation too.
    @Test func translationsKeepEveryValueTheEnglishTextShows() {
        let sentinels = Probe.ints.map(String.init) + Probe.texts
        var checked = 0
        for table in Self.tables {
            let english = Self.texts(table, .en)
            for language in AppLanguage.allCases where language != .en {
                let texts = Self.texts(table, language)
                for (key, englishText) in english.sorted(by: { $0.key < $1.key }) {
                    guard let text = texts[key] else { continue }
                    for sentinel in sentinels where englishText.lowercased().contains(sentinel) {
                        checked += 1
                        #expect(text.lowercased().contains(sentinel), "\(table.name).\(key) in \(language) drops \(sentinel): \(text)")
                    }
                }
            }
        }
        #expect(checked > 500, "the probe arguments no longer reach the texts")
    }
}

extension LocalizationAuditTests {
    /// Counts the app shows from the player's data, where 1 and 2 really occur.
    static let counted: [(table: String, field: String)] = [
        ("Strings", "sessionsCount"),
        ("SessionViewStrings", "monthMatches"), ("SessionViewStrings", "monthTrainings"), ("SessionViewStrings", "monthRuns"),
        ("SessionViewStrings", "monthOther"),
        ("InsightStrings", "ciLearning"), ("InsightStrings", "slLearning"), ("InsightStrings", "hvLearning"),
        ("InsightStrings", "ldTipLearning"), ("InsightStrings", "hvTipRegular"),
        ("CommunityStrings", "scopePosition"), ("SeasonStrings", "fewMatches"), ("SeasonStrings", "shortAppearances"),
        ("SeasonStrings", "partialGPSMatches"), ("SeasonStrings", "importedMatches"),
        ("MatchRecordStrings", "otherFormatsLeftOut"), ("MatchRecordStrings", "matchesCount"),
        ("DayPlanStrings", "basisSameDay"), ("DayPlanStrings", "basisUsual"), ("DayPlanStrings", "needAllNights"),
        ("MotivationStrings", "streakNow"), ("MotivationStrings", "amount"), ("MotivationStrings", "daysLeft"),
        ("MotivationStrings", "pausedNote"),
        ("ReadinessStrings", "offForDays"),
        ("FitnessStrings", "trendBasisStrap"), ("FitnessStrings", "trendBasisWatch"),
        ("FitnessStrings", "viftFaster"), ("FitnessStrings", "viftSlower"), ("FitnessStrings", "steadyTrend"),
        ("LoadStrings", "hardDaysWeek"),
        // Minutes of a short appearance: a substitute can come on for 1–4 minutes.
        ("LoadStrings", "reasonTopUp"),
        ("SleepStageStrings", "learning"), ("SleepStageStrings", "patternHeavyDrinks"), ("SleepStageStrings", "patternDrinks"),
        ("SleepStageStrings", "patternEveningMatch"), ("SleepStageStrings", "patternMatch"), ("SleepStageStrings", "patternCaffeine"),
        ("PlanningStrings", "gateRedDays"),
        ("WorkoutStrings", "matchIn"), ("WorkoutStrings", "inDays"), ("WorkoutStrings", "blockBeforeMatch"),
        ("WorkoutStrings", "blockAfterMatch"), ("WorkoutStrings", "blockTeamCarries"), ("WorkoutStrings", "blockHardStreak"),
        ("WorkoutStrings", "blockWeeklyLimit"), ("WorkoutStrings", "blockWeeklyLimitElevenPlus"),
        ("LevelStrings", "players"),
        ("TechniqueStrings", "zoneSteps"),
        ("WeekReviewStrings", "hardDays"), ("WeekReviewStrings", "extrasDone"), ("WeekReviewStrings", "sleepAverage"),
        ("WeekReviewStrings", "gateRedDays"), ("WeekReviewStrings", "highlightActiveWeeks"), ("WeekReviewStrings", "highlightWarmUps"),
        ("WeekReviewStrings", "highlightSleep"),
        ("RefuelStrings", "afterHours"),
        ("NutritionStrings", "nextInHours"), ("NutritionStrings", "nextInDays"),
        ("GymStrings", "contacts"), ("GymStrings", "sessionsCount"), ("GymStrings", "nextTimeReps"),
        ("MobilityStrings", "breaths"),
        ("BreakStrings", "daysValue"), ("BreakStrings", "weeksCount"), ("BreakStrings", "reasonTeamPreseason"),
        ("TeamLevelStrings", "fromSchedule"), ("TeamLevelStrings", "levelEstimate"), ("TeamLevelStrings", "emptyWeek"),
        ("IntentStrings", "lastSessionWithoutGPS"),
        ("BodyStrings", "aboutTheSame"),
        ("BodyStrings", "down"),
        ("BodyStrings", "needsMore"),
        ("BodyStrings", "up"),
        ("DayPlanStrings", "needGoodNights"),
        ("InsightStrings", "ciPatternDip"),
        ("InsightStrings", "ciPatternReturn"),
        ("InsightStrings", "slPatternSame"),
        ("InsightStrings", "ciStreak"),
        ("InsightStrings", "hvStreak"),
        ("InsightStrings", "slStreak"),
        ("InsightStrings", "ldCongested"),
        ("IntentStrings", "lastSession"),
        ("LoadStrings", "reasonMatchAfterStreak"),
        ("LoadStrings", "reasonMatchInDaysPlain"),
        ("LoadStrings", "reasonStreakLight"),
        ("LoadStrings", "reasonStreakRecovery"),
        ("NutritionStrings", "typicalSweat"),
        ("PainStrings", "settingsEntries"),
        ("PlanStrings", "reasonBreakUntil"),
        ("PlanStrings", "reasonPreseason"),
        ("PlanningStrings", "driftStart"),
        ("PlanningStrings", "hardSessions"),
        ("PlanningStrings", "reasonTaper"),
        ("ScheduleStrings", "reasonStrengthSlot"),
        ("Strings", "reasonCongested"),
        ("Strings", "reasonMatchInDays"),
        ("Strings", "recoveryCheckInLearning"),
        ("Strings", "recoveryHRVLearning"),
        ("Strings", "recoverySleepLearning"),
        ("WorkoutStrings", "blockJumpsAfterStrength"),
        ("BreakStrings", "sportPerWeek"),
        ("CommunityStrings", "scopeEveryone"),
    ]

    /// Fields the plural sweep flags only because a number coincides with another figure in the text ("#/10" with the count 1 or 2),
    /// or whose figure is a rating, a score or a unit that does not inflect ("snímků/s", "ud./min"). They are not counts of anything.
    static let notCounts: Set<String> = [
        "GuidedStrings.effortValue", "InsightStrings.ciOK", "PainStrings.level", "ReadinessStrings.checkInLowestItem",
        "ScoreStrings.outOf100", "LevelStrings.demandIndex", "PlanningStrings.postTrainingThisWeek",
        "TechniqueStrings.lowFrameRate", "VideoTestStrings.lowFrameRate", "WorkoutStrings.maxHREstimated",
        // The text names "11 a side", which the sweep reads as the count 1; the count itself is 3 to 6 matches.
        "PlayerCardStrings.provisional",
    ]

    /// Plural-sensitive fields still not decided. Each one carries figures that are configuration constants or ranges; the
    /// code that fills them was not read for the smallest value it can pass, so it is not known whether 1 or 2 can occur.
    /// Move one to `counted` (with `invariant` entries for what cannot reach 1) or to `notCounts` when that is known.
    static let untriaged: Set<String> = [
        "InsightStrings.wuMeaning",
        "NutritionStrings.breakfast",
        "NutritionStrings.firstMeal",
        "PlanningStrings.reasonOffMornings",
        "ReadinessStrings.planAfterEveningMatch",
        "DayPlanStrings.targetRestHint",
        "CommunityStrings.scoreNote",
    ]

    /// Words that do not change with the count in that language ("2×", "2 fois", Czech "měření").
    static let invariant: Set<String> = [
        "monthOther en", "hvTipRegular en", "hvTipRegular de", "hvTipRegular fr", "hvTipRegular cs", "hvLearning cs",
        "scopePosition cs", "scopePosition pl", "streakNow pl", "offForDays pl", "gateRedDays de", "amount pl", "pausedNote pl",
        // "dni" for 2 and 5 days, "treningach" for 2 and 5 sessions; "2-mal", "2 fois".
        "matchIn pl", "inDays pl", "blockBeforeMatch pl", "blockAfterMatch pl", "blockTeamCarries pl",
        "blockWeeklyLimit de", "blockWeeklyLimit fr",
        "blockWeeklyLimitElevenPlus cs", "blockWeeklyLimitElevenPlus de", "blockWeeklyLimitElevenPlus fr", "blockWeeklyLimitElevenPlus pl",
        // "Spieler" for 1 and 7, "zawodników" for 2 and 5.
        "players de", "players pl",
        // "za 2 dni", "za 5 dni".
        "nextInDays pl",
        // "2 dni w tygodniu", "5 dni w tygodniu".
        "daysValue pl",
        // Czech "opakování" is the same for 1, 2 and 5 reps.
        "nextTimeReps cs",
        // Polish "2 min", "5 min".
        "reasonTopUp pl",
        // The count can never be 1 (a streak of 2 or 3 or more, a threshold of 10 or 14, a lead time of 3 days or weeks), so the
        // languages without a singular form for it have no reason to give one: ciStreak, slStreak (2+), hvStreak (3+),
        // reasonStrengthSlot (3 or 4 days), reasonPreseason (over 21 days out), reasonBreakUntil (over 49 days out),
        // recoveryCheckInLearning (10), recoveryHRVLearning and recoverySleepLearning (14), reasonMatchInDays and reasonMatchInDaysPlain
        // (the 1 and 2 day cases have their own texts), reasonCongested (two matches with today between them: 2 days or more).
        "ciStreak en", "ciStreak de", "ciStreak fr", "ciStreak es", "slStreak en", "slStreak de", "slStreak fr", "slStreak es",
        "hvStreak en", "hvStreak cs", "hvStreak de", "hvStreak fr", "hvStreak es",
        "reasonStrengthSlot en", "reasonStrengthSlot de", "reasonStrengthSlot fr", "reasonStrengthSlot es", "reasonStrengthSlot pl",
        "reasonPreseason en", "reasonPreseason de", "reasonPreseason fr", "reasonPreseason es",
        "reasonBreakUntil en", "reasonBreakUntil de", "reasonBreakUntil fr", "reasonBreakUntil es",
        "recoveryCheckInLearning en", "recoveryCheckInLearning de", "recoveryCheckInLearning fr", "recoveryCheckInLearning es",
        "recoveryCheckInLearning pl", "recoveryHRVLearning en", "recoveryHRVLearning cs", "recoveryHRVLearning de",
        "recoveryHRVLearning fr", "recoveryHRVLearning es", "recoveryHRVLearning pl", "recoverySleepLearning en",
        "recoverySleepLearning fr", "recoverySleepLearning es", "recoverySleepLearning pl",
        "reasonMatchInDays en", "reasonMatchInDays pl", "reasonMatchInDaysPlain en", "reasonMatchInDaysPlain pl",
        "reasonCongested en", "reasonCongested cs", "reasonCongested pl",
        // "#× a week" and its Czech, German, French and Polish forms read the same for 1, 2 and 5.
        "sportPerWeek en", "sportPerWeek cs", "sportPerWeek de", "sportPerWeek fr", "sportPerWeek pl",
        // Minutes of activity: whether the code can pass 1 was not checked, so "1 minutes" would not be caught in English.
        "typicalSweat en",
        // After the preposition ("w ciągu", "během", "do", "při", "z") Czech and Polish take the same plural case for 2 and for 5:
        // "w ciągu 2 dni" and "w ciągu 5 dni", "během 2 dnů" and "během 5 dnů".
        "aboutTheSame pl", "down pl", "needsMore pl", "up pl", "needGoodNights cs", "needGoodNights pl",
        "ldCongested cs", "ldCongested pl", "typicalSweat pl", "driftStart pl", "hardSessions cs",
        "reasonTaper pl", "blockJumpsAfterStrength cs", "blockJumpsAfterStrength pl", "scopeEveryone cs", "scopeEveryone pl",
    ]

    /// The text for `n` with every number blanked (the count, but also "90 minutes" or "75 %"), so only the words are compared.
    static func words(_ table: String, _ field: String, _ language: AppLanguage, _ n: Int) -> String {
        let fields = tables.first { $0.name == table }!.fields(language)
        let texts = fields[field]!
        let index = texts.count - Probe.counts.count + Probe.counts.firstIndex(of: n)!
        return texts[index].replacingOccurrences(of: "[0-9]+", with: "#", options: .regularExpression)
    }

    @Test func oneHasItsOwnFormWhereTheLanguageHasOne() {
        for (table, field) in Self.counted {
            for language in AppLanguage.allCases where !Self.invariant.contains("\(field) \(language)") {
                #expect(Self.words(table, field, language, 1) != Self.words(table, field, language, 2),
                        "\(table).\(field) in \(language) uses the plural for 1: \(Self.words(table, field, language, 1))")
            }
        }
    }

    /// Czech and Polish: 2–4 take another form than 5 and more.
    @Test func czechAndPolishTellTwoFromFive() {
        for (table, field) in Self.counted {
            for language in [AppLanguage.cs, .pl] where !Self.invariant.contains("\(field) \(language)") {
                #expect(Self.words(table, field, language, 2) != Self.words(table, field, language, 5),
                        "\(table).\(field) in \(language): \(Self.words(table, field, language, 2))")
            }
        }
    }

    /// Fields shaped like a count: the probe array is the sample first and then one text per count, and each text shows its count.
    static func countShaped(_ table: Table) -> [String] {
        let fields = table.fields(.en)
        return fields.filter { _, texts in
            texts.count == 1 + Probe.counts.count && zip(Probe.counts, texts.dropFirst()).allSatisfy { texts[0] != $1 && $1.contains("\($0)") }
        }.keys.sorted()
    }

    /// Count-shaped fields whose words change with the count in some language: they are plural-sensitive.
    static func pluralSensitive(_ table: Table) -> [String] {
        func blanked(_ texts: [String], _ n: Int) -> String {
            texts[1 + Probe.counts.firstIndex(of: n)!].replacingOccurrences(of: "\(n)", with: "#")
        }
        return countShaped(table).filter { field in
            AppLanguage.allCases.contains { language in
                guard let texts = table.fields(language)[field] else { return false }
                return blanked(texts, 1) != blanked(texts, 2) || blanked(texts, 2) != blanked(texts, 5)
            }
        }
    }

    @Test func everyPluralSensitiveFieldIsListed() {
        var checked = 0
        for table in Self.tables {
            let known = Set(Self.counted.filter { $0.table == table.name }.map(\.field))
            for field in Self.pluralSensitive(table) {
                checked += 1
                #expect(known.contains(field) || Self.notCounts.contains("\(table.name).\(field)") || Self.untriaged.contains("\(table.name).\(field)"),
                        "\(table.name).\(field) changes its words with the count: add it to `counted`")
            }
        }
        #expect(checked > 100)
    }

    /// The CLDR plural classes of the counts the probe takes (0, 1, 2, 5, 12, 22): counts in one class use the same words.
    /// French treats 0 like 1 (CLDR `one` is 0 and 1; `frenchTreatsZeroLikeOne` has it); Czech has no form for 22 other than the one for 5; Polish takes 22 like 2 and 12 like 5.
    static let pluralClasses: [AppLanguage: [[Int]]] = [
        .en: [[1], [0, 2, 5, 12, 22]], .de: [[1], [0, 2, 5, 12, 22]], .es: [[1], [0, 2, 5, 12, 22]],
        .fr: [[2, 5, 12, 22]],
        .cs: [[1], [2], [0, 5, 12, 22]],
        .pl: [[1], [2, 22], [0, 5, 12]],
    ]

    @Test func everyCountOfAClassUsesTheSameWords() {
        var checked = 0
        for (table, field) in Self.counted {
            for language in AppLanguage.allCases where !Self.invariant.contains("\(field) \(language)") {
                for group in Self.pluralClasses[language] ?? [] {
                    let reference = Self.words(table, field, language, group[0])
                    for n in group.dropFirst() {
                        checked += 1
                        #expect(Self.words(table, field, language, n) == reference,
                                "\(table).\(field) in \(language): \(group[0]) reads \"\(reference)\", \(n) reads \"\(Self.words(table, field, language, n))\"")
                    }
                }
            }
        }
        #expect(checked > 500)
    }

    /// Czech "z" or "ze" before the second number follows how the number is spoken ("ze 2", "z 5"), not the plural class.
    static let connectiveFollowsTheNumber: Set<String> = ["monthResult cs"]

    /// Fields with two numbers: either argument may be the count, so each is swept in turn and every count of a plural class
    /// has to read the same words in every language (French 0 is left out here as in `pluralClasses`; #496).
    @Test func twoNumberFieldsFollowThePluralClassesInBothPositions() {
        var checked = 0
        for table in Self.tables {
            for (field, texts) in table.fields(.en).sorted(by: { $0.key < $1.key }) where texts.count == 1 + 2 * Probe.counts.count {
                for language in AppLanguage.allCases where !Self.connectiveFollowsTheNumber.contains("\(field) \(language)") {
                    guard let own = table.fields(language)[field] else { continue }
                    func raw(_ position: Int, _ n: Int) -> String {
                        own[1 + position * Probe.counts.count + Probe.counts.firstIndex(of: n)!]
                    }
                    func words(_ position: Int, _ n: Int) -> String {
                        raw(position, n).replacingOccurrences(of: "[0-9]+", with: "#", options: .regularExpression)
                    }
                    for group in Self.pluralClasses[language] ?? [] {
                        for position in 0...1 where Probe.counts.allSatisfy({ raw(position, $0).contains("\($0)") }) {
                            for n in group.dropFirst() {
                                checked += 1
                                #expect(words(position, n) == words(position, group[0]),
                                        "\(table.name).\(field) in \(language), argument \(position + 1): \(group[0]) reads \"\(words(position, group[0]))\", \(n) reads \"\(words(position, n))\"")
                            }
                        }
                    }
                }
            }
        }
        #expect(checked > 1000, "the two-number probe no longer reaches the fields")
    }

    /// CLDR: French `one` covers 0 and 1, so "0 jour dur", not "0 jours durs" (#496 is one of them).
    @Test func frenchTreatsZeroLikeOne() {
        withKnownIssue("#496: French fields written with the plural for 0") {
            for (table, field) in Self.counted where !Self.invariant.contains("\(field) fr") {
                #expect(Self.words(table, field, .fr, 0) == Self.words(table, field, .fr, 1), "\(table).\(field): 0 reads \"\(Self.words(table, field, .fr, 0))\"")
            }
        }
    }

    /// The first count of each class has its own words where the language has the class (so a text that ignores the count fails).
    @Test func neighbouringClassesUseDifferentWords() {
        var checked = 0
        for (table, field) in Self.counted {
            for language in AppLanguage.allCases where !Self.invariant.contains("\(field) \(language)") {
                let classes = Self.pluralClasses[language] ?? []
                for (a, b) in zip(classes, classes.dropFirst()) {
                    checked += 1
                    #expect(Self.words(table, field, language, a[0]) != Self.words(table, field, language, b[0]),
                            "\(table).\(field) in \(language): \(a[0]) and \(b[0]) read the same: \(Self.words(table, field, language, b[0]))")
                }
            }
        }
        #expect(checked > 300)
    }

    /// Czech takes the few form only for 2-4 (22 is "many"); Polish takes it for 22 as well. Digits are blanked, so
    /// the figures a text carries besides the count (5 matches, 75 %) don't count as words.
    @Test func czechAndPolishFollowTheirOwnRule() {
        func shape(_ table: String, _ field: String, _ language: AppLanguage, _ n: Int) -> String {
            let text = Self.tables.first { $0.name == table }!.fields(language)[field]![1 + Probe.counts.firstIndex(of: n)!]
            return text.replacingOccurrences(of: "[0-9]+", with: "#", options: .regularExpression)
        }
        // Its probe has two leading entries, so the index above reads the wrong count.
        for (table, field) in Self.counted where field != "steadyTrend" {
            #expect(shape(table, field, .cs, 22) == shape(table, field, .cs, 5), "\(table).\(field) in cs: \(shape(table, field, .cs, 22))")
            #expect(shape(table, field, .pl, 22) == shape(table, field, .pl, 2), "\(table).\(field) in pl: \(shape(table, field, .pl, 22))")
        }
    }

    @Test func pluralRules() {
        let czech = [1, 2, 4, 5, 12, 22, 104].map { czechPlural($0, one: "one", few: "few", many: "many") }
        let polish = [1, 2, 4, 5, 12, 22, 112, 104].map { slavicPlural($0, one: "one", few: "few", many: "many") }
        let other = [0, 1, 2].map { simplePlural($0, "one", "other") }
        #expect(czech == ["one", "few", "few", "many", "many", "many", "many"])
        #expect(polish == ["one", "few", "few", "many", "many", "few", "many", "few"])
        #expect(other == ["other", "one", "other"])
    }
}

extension LocalizationAuditTests {
    /// Decision J5 (4 Dec 2026): Polish addresses the player in lowercase ("twój", "cię"); a capital only starts a text
    /// or a sentence.
    static let polishAddress: Set<String> = ["Ty", "Ci", "Cię", "Ciebie", "Tobie", "Tobą", "Twój", "Twoja", "Twoje",
                                             "Twojego", "Twojej", "Twojemu", "Twoim", "Twoją", "Twoich", "Twoimi"]

    /// Every run of letters in a text, with the text before it.
    static func letterRuns(_ text: String) -> [(word: String, before: Substring)] {
        var runs: [(word: String, before: Substring)] = []
        var start: String.Index?
        for index in text.indices {
            if text[index].isLetter {
                if start == nil { start = index }
            } else if let first = start {
                runs.append((word: String(text[first..<index]), before: text[..<first]))
                start = nil
            }
        }
        if let first = start { runs.append((word: String(text[first...]), before: text[..<first])) }
        return runs
    }

    @Test func polishAddressesThePlayerInLowercase() {
        for table in Self.tables {
            for (key, text) in Self.texts(table, .pl).sorted(by: { $0.key < $1.key }) {
                for run in Self.letterRuns(text) where Self.polishAddress.contains(run.word) {
                    let lead = run.before.trimmingCharacters(in: .whitespaces)
                    let startsSentence = lead.isEmpty || [".", "!", "?", "…", "\n"].contains { lead.hasSuffix($0) }
                    #expect(startsSentence, "\(table.name).\(key) in pl: \"\(run.word)\" inside a sentence: \(text)")
                }
            }
        }
    }

    /// Decision J6 (4 Dec 2026): German writes minutes as "Min."; "min" stays only inside a compound unit ("ml/kg/min").
    @Test func germanWritesMinutesAsMin() {
        for table in Self.tables {
            for (key, text) in Self.texts(table, .de).sorted(by: { $0.key < $1.key }) {
                for run in Self.letterRuns(text) where run.word == "min" {
                    #expect(run.before.hasSuffix("/"), "\(table.name).\(key) in de writes \"min\": \(text)")
                }
            }
        }
    }
}

/// Arguments the closures get; numbers and names nobody writes by accident.
enum Probe {
    static let ints = [7391, 8462, 9573, 6284]
    static let texts = ["qxa", "qxb", "qxc", "qxd"]
    /// Counts that pick every plural form in the six languages.
    static let counts = [0, 1, 2, 5, 22, 12]
}

private let (i1, i2, i3, i4) = (Probe.ints[0], Probe.ints[1], Probe.ints[2], Probe.ints[3])
private let (s1, s2, s3) = (Probe.texts[0], Probe.texts[1], Probe.texts[2])

private func probe(_ v: String) -> [String] { [v] }
private func probe(_ f: (Int) -> String) -> [String] { [f(i1)] + Probe.counts.map(f) }
private func probe(_ f: (String) -> String) -> [String] { [f(s1)] }
private func probe(_ f: (String?) -> String) -> [String] { [f(s1), f(nil)] }
/// The sample, then every count in the first argument (second = 4), then every count in the second (first = 4).
private func probe(_ f: (Int, Int) -> String) -> [String] {
    [f(i1, i2)] + Probe.counts.map { f($0, 4) } + Probe.counts.map { f(4, $0) }
}
private func probe(_ f: (Int, Int, Int) -> String) -> [String] { [f(i1, i2, i3)] }
private func probe(_ f: (Int, Int, Int, Int) -> String) -> [String] { [f(i1, i2, i3, i4)] }
private func probe(_ f: (Int, Int, String?) -> String) -> [String] { [f(i1, i2, s1), f(i1, i2, nil)] }
private func probe(_ f: (String, String) -> String) -> [String] { [f(s1, s2)] }
private func probe(_ f: (String, String?) -> String) -> [String] { [f(s1, s2), f(s1, nil)] }
private func probe(_ f: (String, Int) -> String) -> [String] { [f(s1, i1)] + Probe.counts.map { f(s1, $0) } }
private func probe(_ f: (Int, String) -> String) -> [String] { [f(i1, s1)] + Probe.counts.map { f($0, s1) } }
private func probe(_ f: (String, Int, Int) -> String) -> [String] { [f(s1, i1, i2)] }
private func probe(_ f: (String, String, Int) -> String) -> [String] { [f(s1, s2, i1)] }
private func probe(_ f: (String, String?, String?, Int?) -> String) -> [String] {
    [f(s1, s2, s3, i1), f(s1, nil, nil, nil)] + Probe.counts.map { f(s1, s2, s3, $0) }
}
private func probe(_ f: ([String], String) -> String) -> [String] { [f([s1, s2, s3], "qxd"), f([s1], s2)] }
private func probe(_ f: ([String]) -> String) -> [String] { [f([s1, s2, s3]), f([s1])] }
private func probe(_ f: (Int, Int, Int?) -> String) -> [String] { [f(i1, i2, i3), f(i1, i2, nil)] }
private func probe(_ f: (String, Int, Int, Int) -> String) -> [String] {
    [f(s1, i1, i2, i3), f(s1, -i1, i2, i3)] + Probe.counts.map { f(s1, i1, i2, $0) }
}
private func probe(_ v: [ActivityKind: String]) -> [String] { ActivityKind.allCases.map { v[$0] ?? "" } }
private func probe(_ v: [ReadinessSign: String]) -> [String] { ReadinessSign.allCases.map { v[$0] ?? "" } }
private func probe(_ v: [String: String]) -> [String] { v.keys.sorted().map { v[$0] ?? "" } }
private func probe(_ v: [[String]]) -> [String] { v.flatMap { $0 } }
private func probe(_ f: (String, String, String) -> String) -> [String] { [f(s1, s2, s3)] }
private func probe(_ f: (String, String, String, Int) -> String) -> [String] { [f(s1, s2, s3, i1)] }
private func probe(_ f: (Int, Int, String, Int, Int) -> String) -> [String] { [f(i1, i2, s1, i3, i4)] }
private func probe(_ f: (Int, String, Int, Int) -> String) -> [String] { [f(i1, s1, i2, i3)] }
private func probe(_ f: (String, Int, Int, String) -> String) -> [String] { [f(s1, i1, i2, s2)] }
private func probe(_ f: (String, Int, String, String) -> String) -> [String] { [f(s1, i1, s2, s3)] + Probe.counts.map { f(s1, $0, s2, s3) } }
private func probe(_ f: (String, String, String, String) -> String) -> [String] { [f(s1, s2, s3, "qxe")] }
private func probe(_ f: (Int, String, String) -> String) -> [String] { [f(i1, s1, s2)] + Probe.counts.map { f($0, s1, s2) } }
private func probe(_ f: (String, String, Int, Int) -> String) -> [String] { [f(s1, s2, i1, i2)] + Probe.counts.map { f(s1, s2, i1, $0) } }
private func probe(_ f: (PlayingPosition) -> String) -> [String] { PlayingPosition.allCases.map(f) }
private func probe(_ f: (TrainingType) -> String) -> [String] { TrainingType.allCases.map(f) }
private func probe(_ f: (AchievementKind) -> String) -> [String] { AchievementKind.allCases.map(f) }
private func probe(_ f: (AchievementCategory) -> String) -> [String] { AchievementCategory.allCases.map(f) }
private let units = AchievementUnit.allCases
private func probe(_ f: (LadderKind) -> String) -> [String] { LadderKind.allCases.map(f) }
private func probe(_ f: (LadderGroup) -> String) -> [String] { LadderGroup.allCases.map(f) }
private func probe(_ f: (ChallengeKind) -> String) -> [String] { ChallengeKind.allCases.map(f) }
private func probe(_ f: (ChallengeKind, Int) -> String) -> [String] {
    ChallengeKind.allCases.flatMap { kind in [f(kind, i1)] + Probe.counts.map { f(kind, $0) } }
}
private func probe(_ f: (Int, AchievementUnit) -> String) -> [String] { units.flatMap { u in [f(i1, u)] + Probe.counts.map { f($0, u) } } }
private func probe(_ f: (Int, Int, AchievementUnit) -> String) -> [String] { units.flatMap { u in [f(i1, i2, u), f(1, 4, u), f(2, 5, u)] } }
private func probe(_ f: (PitchZoneTotals.Third) -> String) -> [String] { PitchZoneTotals.Third.allCases.map(f) }
private func probe(_ f: (PitchZoneTotals.Channel) -> String) -> [String] { PitchZoneTotals.Channel.allCases.map(f) }
private func probe(_ f: (Int, PitchZoneTotals.Third, ZoneSide, Bool) -> String) -> [String] {
    PitchZoneTotals.Third.allCases.flatMap { third in [ZoneSide.left, .right, .even].flatMap { side in [f(i1, third, side, true), f(i1, third, side, false)] } }
}
private func probe(_ v: [String]) -> [String] { v }
private func probe(_ v: [ActivitySlot: String]) -> [String] { ActivitySlot.allCases.map { v[$0] ?? "" } }
private func probe(_ v: [PlanFocus: String]) -> [String] { PlanFocus.allCases.map { v[$0] ?? "" } }
private func probe(_ v: [TrainingPlanKind: String]) -> [String] { TrainingPlanKind.allCases.map { v[$0] ?? "" } }
private func probe(_ v: [CardAttribute: String]) -> [String] { CardAttribute.allCases.map { v[$0] ?? "" } }
private func probe(_ f: (WorkoutActivity) -> String) -> [String] { WorkoutActivity.allCases.map(f) }
private func probe(_ f: (WorkoutGoal) -> String) -> [String] { WorkoutGoal.allCases.map(f) }
private func probe(_ f: (WorkoutID) -> WorkoutText) -> [String] { WorkoutID.allCases.flatMap { f($0).all } }
private func probe(_ f: (Exercise) -> String) -> [String] { Exercise.allCases.map(f) }
private func probe(_ f: (WorkoutClass) -> String) -> [String] { WorkoutClass.allCases.map(f) }
private func probe(_ f: (WorkoutEquipment) -> String) -> [String] { WorkoutEquipment.allCases.map(f) }
private func probe(_ f: (EvidenceLevel) -> String) -> [String] { EvidenceLevel.allCases.map(f) }
private func probe(_ f: (StudyPopulation) -> String) -> [String] { StudyPopulation.allCases.map(f) }
private func probe(_ f: (StudyLevel) -> String) -> [String] { StudyLevel.allCases.map(f) }
private func probe(_ f: (HomeEquipment) -> String) -> [String] { HomeEquipment.allCases.map(f) }
private func probe(_ f: (StepLoad) -> String) -> [String] { StepLoad.allCases.map(f) }
/// Every exercise a home strength routine or swap can hold.
private let homeExercises: [Exercise] = {
    let everything = Set(HomeEquipment.allCases)
    let doses = HomeStrength.areas.flatMap { area in
        (1...HomeStrength.levelCount).flatMap { level in
            [everything, []].flatMap { equipment in
                (HomeStrength.routine([area], equipment: equipment, levels: [area: level])?.items ?? [])
                    .flatMap { [$0.dose] + $0.alternatives.map(\.dose) }
            }
        }
    }
    return Set(doses.map(\.exercise)).sorted { $0.rawValue < $1.rawValue }
}()
private func probe(_ f: (Exercise) -> HomeExerciseText?) -> [String] {
    homeExercises.flatMap { exercise in [f(exercise)?.instruction ?? "", f(exercise)?.form ?? ""] }
}
private func probe(_ f: (RestKind) -> String) -> [String] { [RestKind.passive, .walk, .walkBack, .easyJog, .easySpin].map(f) }
private func probe(_ f: (GymPart) -> String) -> [String] { GymPart.allCases.map(f) }
private func probe(_ f: (GymVariant) -> String) -> [String] { GymVariant.allCases.map(f) }
private func probe(_ f: (GymMechanicsChoice) -> String) -> [String] { GymMechanicsChoice.allCases.map(f) }
private func probe(_ f: (GymPlace) -> String) -> [String] { GymPlace.allCases.map(f) }
private func probe(_ f: (GymSetClass.Kind) -> String) -> [String] { GymSetClass.Kind.allCases.map(f) }
private func probe(_ f: (GymTempo) -> String) -> [String] { GymTempo.allCases.map(f) }
private func probe(_ f: (GymTool) -> String) -> [String] { GymTool.allCases.map(f) }
private func probe(_ f: (SetRating) -> String) -> [String] { SetRating.allCases.map(f) }
/// LocalizationTests.everyLanguageExplainsTheSameMetrics covers the metric guide.
private func probe(_ f: () -> [MetricExplanation]) -> [String] { ["metrics"] }
private func probe(_ f: (StreakLimits) -> [MetricExplanation]) -> [String] { ["metrics"] }

extension LocalizationAuditTests {
    static func fields(of s: Strings) -> [String: [String]] {
        [
            "kindMatch": probe(s.kindMatch),
            "kindTraining": probe(s.kindTraining),
            "markShot": probe(s.markShot),
            "markGoal": probe(s.markGoal),
            "markLongPass": probe(s.markLongPass),
            "positionGoalkeeper": probe(s.positionGoalkeeper),
            "positionDefender": probe(s.positionDefender),
            "positionMidfielder": probe(s.positionMidfielder),
            "positionForward": probe(s.positionForward),
            "footLeft": probe(s.footLeft),
            "footRight": probe(s.footRight),
            "footBoth": probe(s.footBoth),
            "capabilityDistance": probe(s.capabilityDistance),
            "capabilitySpeedZones": probe(s.capabilitySpeedZones),
            "capabilitySprints": probe(s.capabilitySprints),
            "capabilityHeatmap": probe(s.capabilityHeatmap),
            "capabilityHeartRate": probe(s.capabilityHeartRate),
            "capabilityHeartRateZones": probe(s.capabilityHeartRateZones),
            "capabilityKicks": probe(s.capabilityKicks),
            "zoneWalk": probe(s.zoneWalk),
            "zoneJog": probe(s.zoneJog),
            "zoneRun": probe(s.zoneRun),
            "zoneHighSpeedRun": probe(s.zoneHighSpeedRun),
            "zoneSprint": probe(s.zoneSprint),
            "heartRateZone": probe(s.heartRateZone),
            "typeMatchDay": probe(s.typeMatchDay),
            "typeRecovery": probe(s.typeRecovery),
            "typeActivation": probe(s.typeActivation),
            "typeLight": probe(s.typeLight),
            "typeModerate": probe(s.typeModerate),
            "typeMain": probe(s.typeMain),
            "detailMatchDay": probe(s.detailMatchDay),
            "detailRecovery": probe(s.detailRecovery),
            "detailActivation": probe(s.detailActivation),
            "detailLight": probe(s.detailLight),
            "detailModerate": probe(s.detailModerate),
            "detailMain": probe(s.detailMain),
            "reasonPlayedToday": probe(s.reasonPlayedToday),
            "reasonMatchToday": probe(s.reasonMatchToday),
            "reasonDayAfterMatch": probe(s.reasonDayAfterMatch),
            "reasonMatchTomorrow": probe(s.reasonMatchTomorrow),
            "reasonTwoDaysAfterMatch": probe(s.reasonTwoDaysAfterMatch),
            "reasonMatchInTwoDays": probe(s.reasonMatchInTwoDays),
            "reasonMatchInDays": probe(s.reasonMatchInDays),
            "reasonNoMatchSoon": probe(s.reasonNoMatchSoon),
            "reasonCongested": probe(s.reasonCongested),
            "reasonOneSignOff": probe(s.reasonOneSignOff),
            "reasonSeveralSignsOff": probe(s.reasonSeveralSignsOff),
            "reasonNotEnoughData": probe(s.reasonNotEnoughData),
            "reasonShortNight": probe(s.reasonShortNight),
            "reasonLoadWellAbove": probe(s.reasonLoadWellAbove),
            "warmUpTip": probe(s.warmUpTip),
            "signCheckIn": probe(s.signCheckIn),
            "signSleep": probe(s.signSleep),
            "signRestingHeartRate": probe(s.signRestingHeartRate),
            "signHRV": probe(s.signHRV),
            "checkInMissing": probe(s.checkInMissing),
            "checkInLearning": probe(s.checkInLearning),
            "checkInDetail": probe(s.checkInDetail),
            "itemFatigue": probe(s.itemFatigue),
            "itemSleepQuality": probe(s.itemSleepQuality),
            "itemSoreness": probe(s.itemSoreness),
            "itemStress": probe(s.itemStress),
            "itemMood": probe(s.itemMood),
            "sleepMissing": probe(s.sleepMissing),
            "sleepDetail": probe(s.sleepDetail),
            "restingLearning": probe(s.restingLearning),
            "restingDetail": probe(s.restingDetail),
            "hrvLearning": probe(s.hrvLearning),
            "hrvDetail": probe(s.hrvDetail),
            "hours": probe(s.hours),
            "healthSource": probe(s.healthSource),
            "recoveryCheckInValue": probe(s.recoveryCheckInValue),
            "recoveryCheckInEmpty": probe(s.recoveryCheckInEmpty),
            "recoveryCheckInLearning": probe(s.recoveryCheckInLearning),
            "recoveryCheckInNormal": probe(s.recoveryCheckInNormal),
            "recoveryCheckInOff": probe(s.recoveryCheckInOff),
            "recoverySleepValue": probe(s.recoverySleepValue),
            "recoverySleepEmpty": probe(s.recoverySleepEmpty),
            "recoverySleepLearning": probe(s.recoverySleepLearning),
            "recoverySleepNormal": probe(s.recoverySleepNormal),
            "recoverySleepOff": probe(s.recoverySleepOff),
            "recoveryRestingValue": probe(s.recoveryRestingValue),
            "recoveryRestingEmpty": probe(s.recoveryRestingEmpty),
            "recoveryRestingLearning": probe(s.recoveryRestingLearning),
            "recoveryRestingNormal": probe(s.recoveryRestingNormal),
            "recoveryRestingOff": probe(s.recoveryRestingOff),
            "recoveryHRVValue": probe(s.recoveryHRVValue),
            "recoveryHRVEmpty": probe(s.recoveryHRVEmpty),
            "recoveryHRVLearning": probe(s.recoveryHRVLearning),
            "recoveryHRVNormal": probe(s.recoveryHRVNormal),
            "recoveryHRVOff": probe(s.recoveryHRVOff),
            "recoveryOffDays": probe(s.recoveryOffDays),
            "recordTopSpeed": probe(s.recordTopSpeed),
            "recordLongestDistance": probe(s.recordLongestDistance),
            "recordMostSprints": probe(s.recordMostSprints),
            "recordMostHighSpeed": probe(s.recordMostHighSpeed),
            "recordLongestSprint": probe(s.recordLongestSprint),
            "recordHighestWeeklyLoad": probe(s.recordHighestWeeklyLoad),
            "sessionsCount": probe(s.sessionsCount),
            "compareDistance": probe(s.compareDistance),
            "compareHighSpeed": probe(s.compareHighSpeed),
            "compareSprints": probe(s.compareSprints),
            "compareTopSpeed": probe(s.compareTopSpeed),
            "compareAverageHeartRate": probe(s.compareAverageHeartRate),
            "compareEffort": probe(s.compareEffort),
            "warmUpPartRunning": probe(s.warmUpPartRunning),
            "warmUpPartStrength": probe(s.warmUpPartStrength),
            "warmUpExercises": probe(s.warmUpExercises),
            "sourceCalendarLink": probe(s.sourceCalendarLink),
            "sourceDeviceCalendar": probe(s.sourceDeviceCalendar),
            "sourceManual": probe(s.sourceManual),
            "fixtureHome": probe(s.fixtureHome),
            "fixtureAway": probe(s.fixtureAway),
            "hintGeneric": probe(s.hintGeneric),
            "hintsByCountry": probe(s.hintsByCountry),
            "metrics": probe(s.metrics),
        ]
    }

    static func fields(of s: InsightStrings) -> [String: [String]] {
        [
            "usually": probe(s.usually),
            "ago": probe(s.ago),
            "inDays": probe(s.inDays),
            "lastMatchLine": probe(s.lastMatchLine),
            "ofValue": probe(s.ofValue),
            "bpm": probe(s.bpm),
            "patternNote": probe(s.patternNote),
            "labelToday": probe(s.labelToday),
            "labelTotal": probe(s.labelTotal),
            "labelLastNight": probe(s.labelLastNight),
            "labelAverage7": probe(s.labelAverage7),
            "labelShortNights": probe(s.labelShortNights),
            "labelChange7": probe(s.labelChange7),
            "labelUsualRange": probe(s.labelUsualRange),
            "labelMeasurementsWeek": probe(s.labelMeasurementsWeek),
            "labelThisWeek": probe(s.labelThisWeek),
            "labelSessionsWeek": probe(s.labelSessionsWeek),
            "labelLast7Days": probe(s.labelLast7Days),
            "labelSessions7Days": probe(s.labelSessions7Days),
            "labelNoEffort": probe(s.labelNoEffort),
            "labelSinceMatch": probe(s.labelSinceMatch),
            "labelNextMatch": probe(s.labelNextMatch),
            "labelLoad": probe(s.labelLoad),
            "labelLast4Weeks": probe(s.labelLast4Weeks),
            "labelWeeksOnTarget": probe(s.labelWeeksOnTarget),
            "rdGreen": probe(s.rdGreen),
            "rdOneOff": probe(s.rdOneOff),
            "rdSeveralOff": probe(s.rdSeveralOff),
            "rdLearning": probe(s.rdLearning),
            "rdMeaningGreen": probe(s.rdMeaningGreen),
            "rdMeaningOff": probe(s.rdMeaningOff),
            "rdMeaningRed": probe(s.rdMeaningRed),
            "ciLow": probe(s.ciLow),
            "ciOK": probe(s.ciOK),
            "ciMissing": probe(s.ciMissing),
            "ciLearning": probe(s.ciLearning),
            "ciAfterMatch": probe(s.ciAfterMatch),
            "ciShortNight": probe(s.ciShortNight),
            "ciNoReason": probe(s.ciNoReason),
            "ciInRange": probe(s.ciInRange),
            "ciItemLine": probe(s.ciItemLine),
            "ciStreak": probe(s.ciStreak),
            "ciRecurring": probe(s.ciRecurring),
            "ciTipFatigue": probe(s.ciTipFatigue),
            "ciTipSleep": probe(s.ciTipSleep),
            "ciTipSoreness": probe(s.ciTipSoreness),
            "ciTipStress": probe(s.ciTipStress),
            "ciTipMood": probe(s.ciTipMood),
            "ciSkipped": probe(s.ciSkipped),
            "ciFillDaily": probe(s.ciFillDaily),
            "ciPatternReturn": probe(s.ciPatternReturn),
            "ciPatternDip": probe(s.ciPatternDip),
            "ciPatternLowAfterMatch": probe(s.ciPatternLowAfterMatch),
            "slShort": probe(s.slShort),
            "slBelow": probe(s.slBelow),
            "slOK": probe(s.slOK),
            "slMissing": probe(s.slMissing),
            "slLearning": probe(s.slLearning),
            "slMeaningShort": probe(s.slMeaningShort),
            "slMeaningOK": probe(s.slMeaningOK),
            "slMatchSoon": probe(s.slMatchSoon),
            "slStreak": probe(s.slStreak),
            "slWeekBelow": probe(s.slWeekBelow),
            "slTipEarlier": probe(s.slTipEarlier),
            "slTipWear": probe(s.slTipWear),
            "slPatternBeforeMatch": probe(s.slPatternBeforeMatch),
            "slPatternSame": probe(s.slPatternSame),
            "slHintShortNights": probe(s.slHintShortNights),
            "rhHigh": probe(s.rhHigh),
            "rhOK": probe(s.rhOK),
            "rhLearning": probe(s.rhLearning),
            "rhMeaningHigh": probe(s.rhMeaningHigh),
            "rhMeaningTogether": probe(s.rhMeaningTogether),
            "rhMeaningOK": probe(s.rhMeaningOK),
            "rhRising": probe(s.rhRising),
            "rhTipHigh": probe(s.rhTipHigh),
            "rhFalling": probe(s.rhFalling),
            "rhPatternAfterMatch": probe(s.rhPatternAfterMatch),
            "hvLow": probe(s.hvLow),
            "hvOK": probe(s.hvOK),
            "hvNone": probe(s.hvNone),
            "hvLearning": probe(s.hvLearning),
            "hvMeaningLow": probe(s.hvMeaningLow),
            "hvMeaningOK": probe(s.hvMeaningOK),
            "hvStreak": probe(s.hvStreak),
            "hvTipRegular": probe(s.hvTipRegular),
            "hvTipNone": probe(s.hvTipNone),
            "hvPatternAfterMatch": probe(s.hvPatternAfterMatch),
            "ldAbove": probe(s.ldAbove),
            "ldBelow": probe(s.ldBelow),
            "ldUsual": probe(s.ldUsual),
            "ldLearning": probe(s.ldLearning),
            "ldPaused": probe(s.ldPaused),
            "ldAfterBreak": probe(s.ldAfterBreak),
            "ldOnBreak": probe(s.ldOnBreak),
            "ldUnratedUsual": probe(s.ldUnratedUsual),
            "ldMeaningAbove": probe(s.ldMeaningAbove),
            "ldMeaningUsual": probe(s.ldMeaningUsual),
            "ldMeaningBelow": probe(s.ldMeaningBelow),
            "ldCongested": probe(s.ldCongested),
            "ldTipEffort": probe(s.ldTipEffort),
            "ldTipLearning": probe(s.ldTipLearning),
            "ldPatternMatchShare": probe(s.ldPatternMatchShare),
            "ldIncludesEstimate": probe(s.ldIncludesEstimate),
            "daHeadline": probe(s.daHeadline),
            "daTipWarmUp": probe(s.daTipWarmUp),
            "wuHeadline": probe(s.wuHeadline),
            "wuMeaning": probe(s.wuMeaning),
            "wuGood": probe(s.wuGood),
            "wuTipNext": probe(s.wuTipNext),
            "wuTipReminder": probe(s.wuTipReminder),
            "rhLow": probe(s.rhLow),
            "rhMeaningLow": probe(s.rhMeaningLow),
            "hvHigh": probe(s.hvHigh),
        ]
    }

    static func fields(of s: ScheduleStrings) -> [String: [String]] {
        [
            "activityTitles": probe(s.activityTitles),
            "activityHowTos": probe(s.activityHowTos),
            "reasonStrengthSlot": probe(s.reasonStrengthSlot),
            "reasonStrengthNoMatch": probe(s.reasonStrengthNoMatch),
            "timingAfterTeamTraining": probe(s.timingAfterTeamTraining),
            "reasonUpperCore": probe(s.reasonUpperCore),
            "reasonIntervals": probe(s.reasonIntervals),
            "reasonEasyAerobic": probe(s.reasonEasyAerobic),
            "reasonRecovery": probe(s.reasonRecovery),
            "reasonMobilityDayBefore": probe(s.reasonMobilityDayBefore),
            "reasonMobilityFree": probe(s.reasonMobilityFree),
            "reasonTodayRed": probe(s.reasonTodayRed),
            "reasonTodayOrange": probe(s.reasonTodayOrange),
            "reasonShortNight": probe(s.reasonShortNight),
            "reasonLoadHigh": probe(s.reasonLoadHigh),
            "noteMatchDay": probe(s.noteMatchDay),
            "noteLightAfterMatch": probe(s.noteLightAfterMatch),
            "noteRest": probe(s.noteRest),
            "teamTraining": probe(s.teamTraining),
            "reasonTeamTrainingToday": probe(s.reasonTeamTrainingToday),
            "minutes": probe(s.minutes),
            "promptTrainingTitle": probe(s.promptTrainingTitle),
            "promptTrainingBody": probe(s.promptTrainingBody),
            "promptMatchTitle": probe(s.promptMatchTitle),
            "promptMatchBody": probe(s.promptMatchBody),
            "actionStartTraining": probe(s.actionStartTraining),
            "actionStartMatch": probe(s.actionStartMatch),
            "actionNotNow": probe(s.actionNotNow),
        ]
    }

    static func fields(of s: CommunityStrings) -> [String: [String]] {
        [
            "metricDistance": probe(s.metricDistance),
            "metricHighSpeed": probe(s.metricHighSpeed),
            "metricSprints": probe(s.metricSprints),
            "metricTopSpeed": probe(s.metricTopSpeed),
            "metricAccelerations": probe(s.metricAccelerations),
            "per90": probe(s.per90),
            "scopePosition": probe(s.scopePosition),
            "scopeEveryone": probe(s.scopeEveryone),
            "scopeNobody": probe(s.scopeNobody),
            "notEnoughMinutes": probe(s.notEnoughMinutes),
            "goalkeeperNotRanked": probe(s.goalkeeperNotRanked),
            "youLead": probe(s.youLead),
            "improveStep": probe(s.improveStep),
            "improve": probe(s.improve),
            "level": probe(s.level),
            "tooFewRanked": probe(s.tooFewRanked),
            "scoreNote": probe(s.scoreNote),
            "zClearlyAbove": probe(s.zClearlyAbove),
            "zAbove": probe(s.zAbove),
            "zAverage": probe(s.zAverage),
            "zBelow": probe(s.zBelow),
            "zClearlyBelow": probe(s.zClearlyBelow),
            "followErrorYourself": probe(s.followErrorYourself),
            "followErrorAlreadyFollowing": probe(s.followErrorAlreadyFollowing),
            "followErrorAlreadyRequested": probe(s.followErrorAlreadyRequested),
            "followErrorNotAccepting": probe(s.followErrorNotAccepting),
            "followErrorNotFound": probe(s.followErrorNotFound),
            "sharingNeedsICloud": probe(s.sharingNeedsICloud),
            "signInToICloud": probe(s.signInToICloud),
            "communityBusy": probe(s.communityBusy),
            "notYourRecord": probe(s.notYourRecord),
            "communityUnreachable": probe(s.communityUnreachable),
            "whoSees": probe(s.whoSees),
            "whoSeesComparison": probe(s.whoSeesComparison),
            "whoSeesFriends": probe(s.whoSeesFriends),
            "whoSeesOpen": probe(s.whoSeesOpen),
            "minors": probe(s.minors),
            "hubFooter": probe(s.hubFooter),
            "deleteNote": probe(s.deleteNote),
            "friendWaiting": probe(s.friendWaiting),
            "handleRefused": probe(s.handleRefused),
            "report": probe(s.report),
            "reportName": probe(s.reportName),
            "reportNumbers": probe(s.reportNumbers),
            "reportOther": probe(s.reportOther),
            "reportNote": probe(s.reportNote),
            "reportSent": probe(s.reportSent),
            "block": probe(s.block),
            "unblock": probe(s.unblock),
            "blocked": probe(s.blocked),
        ]
    }

    static func fields(of s: LevelStrings) -> [String: [String]] {
        [
            "title": probe(s.title),
            "openLevels": probe(s.openLevels),
            "shortDistance": probe(s.shortDistance),
            "shortHighSpeed": probe(s.shortHighSpeed),
            "shortSprints": probe(s.shortSprints),
            "shortTopSpeed": probe(s.shortTopSpeed),
            "demandHeader": probe(s.demandHeader),
            "yourCompetition": probe(s.yourCompetition),
            "demandPlace": probe(s.demandPlace),
            "demandPlaceCountry": probe(s.demandPlaceCountry),
            "demandIndex": probe(s.demandIndex),
            "onlyCompetition": probe(s.onlyCompetition),
            "ownTooFew": probe(s.ownTooFew),
            "noCompetition": probe(s.noCompetition),
            "notSharing": probe(s.notSharing),
            "yourValue": probe(s.yourValue),
            "notEnoughMinutes": probe(s.notEnoughMinutes),
            "players": probe(s.players),
            "yours": probe(s.yours),
            "youDiff": probe(s.youDiff),
            "nextLevelHeader": probe(s.nextLevelHeader),
            "inAppHeader": probe(s.inAppHeader),
            "inAppFooter": probe(s.inAppFooter),
            "studiesHeader": probe(s.studiesHeader),
            "studiesFooter": probe(s.studiesFooter),
            "levelName": probe(s.levelName),
            "levelSample": probe(s.levelSample),
            "gapCompetition": probe(s.gapCompetition),
            "gapUncertainty": probe(s.gapUncertainty),
            "gapSameLevel": probe(s.gapSameLevel),
            "studyStep": probe(s.studyStep),
            "studyNoDifference": probe(s.studyNoDifference),
            "sprintsNoStudies": probe(s.sprintsNoStudies),
            "consentMedians": probe(s.consentMedians),
        ]
    }

    static func fields(of s: PitchStrings) -> [String: [String]] {
        [
            "pitchAt": probe(s.pitchAt),
            "numbered": probe(s.numbered),
            "markingHint": probe(s.markingHint),
            "markingResult": probe(s.markingResult),
        ]
    }

    static func fields(of s: PlayerWidgetStrings) -> [String: [String]] {
        [
            "myWeek": probe(s.myWeek),
            "myWeekDescription": probe(s.myWeekDescription),
            "matchDescription": probe(s.matchDescription),
            "lastSession": probe(s.lastSession),
            "lastSessionDescription": probe(s.lastSessionDescription),
            "noSessionYet": probe(s.noSessionYet),
            "daysUnit": probe(s.daysUnit),
            "usual": probe(s.usual),
            "planned": probe(s.planned),
            "topSpeed": probe(s.topSpeed),
            "sprints": probe(s.sprints),
            "ofUsualDistance": probe(s.ofUsualDistance),
        ]
    }

    static func fields(of s: WidgetStrings) -> [String: [String]] {
        [
            "readiness": probe(s.readiness),
            "levelReady": probe(s.levelReady),
            "levelGoEasier": probe(s.levelGoEasier),
            "levelEasyDay": probe(s.levelEasyDay),
            "levelLearning": probe(s.levelLearning),
            "levelIll": probe(s.levelIll),
            "today": probe(s.today),
            "nextMatch": probe(s.nextMatch),
            "noMatchPlanned": probe(s.noMatchPlanned),
            "checkInPrompt": probe(s.checkInPrompt),
            "checkInAction": probe(s.checkInAction),
            "openToUpdate": probe(s.openToUpdate),
            "signCheckIn": probe(s.signCheckIn),
            "signSleep": probe(s.signSleep),
            "signRestingHR": probe(s.signRestingHR),
            "signHRV": probe(s.signHRV),
            "home": probe(s.home),
            "away": probe(s.away),
            "signsOff": probe(s.signsOff),
            "inDays": probe(s.inDays),
            "versus": probe(s.versus),
            "loadOfUsual": probe(s.loadOfUsual),
            "shortAdvice": probe(s.shortAdvice),
        ]
    }

    static func fields(of s: SeasonStrings) -> [String: [String]] {
        [
            "noMatchYet": probe(s.noMatchYet),
            "fewMatches": probe(s.fewMatches),
            "shortAppearances": probe(s.shortAppearances),
            "partialGPSMatches": probe(s.partialGPSMatches),
            "importedMatches": probe(s.importedMatches),
            "per90Note": probe(s.per90Note),
            "cardShowsSeason": probe(s.cardShowsSeason),
            "trendPreviousSeason": probe(s.trendPreviousSeason),
            "trendFirstHalf": probe(s.trendFirstHalf),
            "versus": probe(s.versus),
        ]
    }

    static func fields(of s: WatchPlayStrings) -> [String: [String]] {
        [
            "refereeTitle": probe(s.refereeTitle),
            "referee": probe(s.referee),
            "refereeStart": probe(s.refereeStart),
            "aboutTitle": probe(s.aboutTitle),
            "aboutIs": probe(s.aboutIs),
            "aboutEstimates": probe(s.aboutEstimates),
            "aboutNotMedical": probe(s.aboutNotMedical),
            "aboutData": probe(s.aboutData), "aboutDataWithoutPitchLookup": probe(s.aboutDataWithoutPitchLookup),
            "aboutCommunity": probe(s.aboutCommunity),
            "noticesHeader": probe(s.noticesHeader),
            "refereeLink": probe(s.refereeLink),
            "wearLink": probe(s.wearLink),
            "wearTitle": probe(s.wearTitle),
            "goalkeeperWear": probe(s.goalkeeperWear),
            "goalkeeperNote": probe(s.goalkeeperNote),
            "waterLockTitle": probe(s.waterLockTitle),
            "waterLockNote": probe(s.waterLockNote),
        ]
    }

    static func fields(of s: HalfTimeTipStrings) -> [String: [String]] {
        [
            "switchTitle": probe(s.switchTitle),
            "switchNote": probe(s.switchNote),
            "drink": probe(s.drink),
            "warmUp": probe(s.warmUp),
            "now": probe(s.now),
        ]
    }

    static func fields(of s: RecordingEditStrings) -> [String: [String]] {
        [
            "screenTitle": probe(s.screenTitle),
            "entryTitle": probe(s.entryTitle),
            "entryDetail": probe(s.entryDetail),
            "curveSpeed": probe(s.curveSpeed),
            "curveHeart": probe(s.curveHeart),
            "curveSpeedLabel": probe(s.curveSpeedLabel),
            "curveHeartLabel": probe(s.curveHeartLabel),
            "stretchesHeader": probe(s.stretchesHeader),
            "halfLabel": probe(s.halfLabel),
            "fromLabel": probe(s.fromLabel),
            "toLabel": probe(s.toLabel),
            "offLine": probe(s.offLine),
            "addOff": probe(s.addOff),
            "addOffTitle": probe(s.addOffTitle),
            "addOffAdd": probe(s.addOffAdd),
            "removeOff": probe(s.removeOff),
            "restore": probe(s.restore),
            "restoreConfirm": probe(s.restoreConfirm),
            "save": probe(s.save),
            "cancel": probe(s.cancel),
            "beforeAfter": probe(s.beforeAfter),
            "unchanged": probe(s.unchanged),
            "footKept": probe(s.footKept),
            "footHealth": probe(s.footHealth),
            "footLoad": probe(s.footLoad),
            "diaryNote": probe(s.diaryNote),
            "hintEnd": probe(s.hintEnd),
            "hintStart": probe(s.hintStart),
            "hintApply": probe(s.hintApply),
            "hintDismiss": probe(s.hintDismiss),
            "tooShort": probe(s.tooShort),
            "noStretchLeft": probe(s.noStretchLeft),
            "halfWouldBeEmpty": probe(s.halfWouldBeEmpty),
            "outsideRecording": probe(s.outsideRecording),
            "noSamples": probe(s.noSamples),
            "overlap": probe(s.overlap),
            "notSameHalf": probe(s.notSameHalf),
            "nothingToChange": probe(s.nothingToChange),
            "pitchLine": probe(s.pitchLine),
            "editedMark": probe(s.editedMark),
            "editedNote": probe(s.editedNote),
            "offThePitch": probe(s.offThePitch),
            "backOn": probe(s.backOn)
        ]
    }

    static func fields(of s: MatchRecordStrings) -> [String: [String]] {
        [
            "formatHeading": probe(s.formatHeading), "typeHeading": probe(s.typeHeading),
            "format11": probe(s.format11), "format9": probe(s.format9), "format7": probe(s.format7),
            "format5": probe(s.format5), "formatIndoor": probe(s.formatIndoor),
            "typeLeague": probe(s.typeLeague), "typeFriendly": probe(s.typeFriendly), "typeVeterans": probe(s.typeVeterans),
            "setupNote": probe(s.setupNote),
            "referenceOnly11": probe(s.referenceOnly11),
            "otherFormatsLeftOut": probe(s.otherFormatsLeftOut),
            "halfByFormatTitle": probe(s.halfByFormatTitle),
            "halfByFormatNote": probe(s.halfByFormatNote),
            "halfByFormatReset": probe(s.halfByFormatReset),
            "ratingAnchors": probe(s.ratingAnchors),
            "ratingLater": probe(s.ratingLater),
            "joyQuestion": probe(s.joyQuestion),
            "joyScale": probe(s.joyScale),
            "joyWhy": probe(s.joyWhy),
            "joyLabel": probe(s.joyLabel),
            "mirrorTitle": probe(s.mirrorTitle),
            "mirrorWin": probe(s.mirrorWin), "mirrorDraw": probe(s.mirrorDraw), "mirrorLoss": probe(s.mirrorLoss),
            "mirrorNote": probe(s.mirrorNote),
            "matchesCount": probe(s.matchesCount),
            "funTitle": probe(s.funTitle),
            "funDetail": probe(s.funDetail),
            "funWhy": probe(s.funWhy),
            "funOnNote": probe(s.funOnNote),
            "diaryPromptNoRating": probe(s.diaryPromptNoRating),
        ]
    }

    static func fields(of s: GPSQualityStrings) -> [String: [String]] {
        [
            "good": probe(s.good),
            "weak": probe(s.weak),
            "whyTitle": probe(s.whyTitle),
            "why": probe(s.why),
            "wearAdvice": probe(s.wearAdvice),
            "wearWhy": probe(s.wearWhy),
        ]
    }

    static func fields(of s: HeartRateTrustStrings) -> [String: [String]] {
        [
            "whyTitle": probe(s.whyTitle),
            "minutesNeed": probe(s.minutesNeed),
            "minutesWhy": probe(s.minutesWhy),
            "coverage": probe(s.coverage),
            "coverageFast": probe(s.coverageFast),
            "coverageWhy": probe(s.coverageWhy),
            "wearAdvice": probe(s.wearAdvice),
            "wearWhy": probe(s.wearWhy),
        ]
    }

    static func fields(of s: DayPlanStrings) -> [String: [String]] {
        [
            "targetRange": probe(s.targetRange),
            "targetRest": probe(s.targetRest),
            "targetHint": probe(s.targetHint),
            "targetRestHint": probe(s.targetRestHint),
            "basisSameDay": probe(s.basisSameDay),
            "basisUsual": probe(s.basisUsual),
            "basisTypical": probe(s.basisTypical),
            "targetLowered": probe(s.targetLowered),
            "outcomeOnTarget": probe(s.outcomeOnTarget),
            "outcomeOver": probe(s.outcomeOver),
            "outcomeUnder": probe(s.outcomeUnder),
            "outcomeNeedsEffort": probe(s.outcomeNeedsEffort),
            "bedtimeHeadline": probe(s.bedtimeHeadline),
            "bedtimeDetail": probe(s.bedtimeDetail),
            "bedtimeMatch": probe(s.bedtimeMatch),
            "wakeForKickoff": probe(s.wakeForKickoff),
            "needGoodNights": probe(s.needGoodNights),
            "needAllNights": probe(s.needAllNights),
            "needTypical": probe(s.needTypical),
            "needFloor": probe(s.needFloor),
            "wakeUsual": probe(s.wakeUsual),
            "wakeTypical": probe(s.wakeTypical),
            "shortfall": probe(s.shortfall),
            "reminderTitle": probe(s.reminderTitle),
            "reminderBody": probe(s.reminderBody),
            "reminderMatchBody": probe(s.reminderMatchBody),
            "statusHeadline": probe(s.statusHeadline),
            "fragLoadRising": probe(s.fragLoadRising),
            "fragLoadSteady": probe(s.fragLoadSteady),
            "fragLoadFalling": probe(s.fragLoadFalling),
            "fragFitnessLower": probe(s.fragFitnessLower),
            "fragFitnessHigher": probe(s.fragFitnessHigher),
            "fragFitnessSame": probe(s.fragFitnessSame),
            "fragSessions": probe(s.fragSessions),
            "fragLearning": probe(s.fragLearning),
            "detailLoad": probe(s.detailLoad),
            "detailLoadNoHistory": probe(s.detailLoadNoHistory),
            "statusNote": probe(s.statusNote),
            "habitTitleAlcohol": probe(s.habitTitleAlcohol),
            "habitTitleStress": probe(s.habitTitleStress),
            "condAlcohol": probe(s.condAlcohol),
            "condNoAlcohol": probe(s.condNoAlcohol),
            "condCaffeine": probe(s.condCaffeine),
            "condNoCaffeine": probe(s.condNoCaffeine),
            "condStressHigh": probe(s.condStressHigh),
            "condStressLow": probe(s.condStressLow),
            "metricSleep": probe(s.metricSleep),
            "metricSleepQuality": probe(s.metricSleepQuality),
            "habitGroup": probe(s.habitGroup),
            "habitLine": probe(s.habitLine),
            "habitSame": probe(s.habitSame),
            "habitNeedMore": probe(s.habitNeedMore),
            "habitNote": probe(s.habitNote),
            "ofFive": probe(s.ofFive),
        ]
    }

    static func fields(of s: FitnessStrings) -> [String: [String]] {
        [
            "title": probe(s.title),
            "submaxName": probe(s.submaxName),
            "submaxSubtitle": probe(s.submaxSubtitle),
            "iftName": probe(s.iftName),
            "iftSubtitle": probe(s.iftSubtitle),
            "submaxSteps": probe(s.submaxSteps),
            "iftSteps": probe(s.iftSteps),
            "iftSafety": probe(s.iftSafety),
            "start": probe(s.start),
            "stop": probe(s.stop),
            "done": probe(s.done),
            "endQuestion": probe(s.endQuestion),
            "endAndSave": probe(s.endAndSave),
            "discard": probe(s.discard),
            "stageOf": probe(s.stageOf),
            "target": probe(s.target),
            "paceSlow": probe(s.paceSlow),
            "paceFast": probe(s.paceFast),
            "paceOK": probe(s.paceOK),
            "paceNoGPS": probe(s.paceNoGPS),
            "measuring": probe(s.measuring),
            "restStill": probe(s.restStill),
            "next": probe(s.next),
            "recoveryStill": probe(s.recoveryStill),
            "iftStage": probe(s.iftStage),
            "iftRun": probe(s.iftRun),
            "iftWalk": probe(s.iftWalk),
            "iftEnterStage": probe(s.iftEnterStage),
            "courseTitle": probe(s.courseTitle),
            "coursePenaltyArea": probe(s.coursePenaltyArea),
            "courseTape": probe(s.courseTape),
            "courseZones": probe(s.courseZones),
            "autoEndRule": probe(s.autoEndRule),
            "courseCheck": probe(s.courseCheck),
            "courseAtFirst": probe(s.courseAtFirst),
            "courseAtFar": probe(s.courseAtFar),
            "courseHere": probe(s.courseHere),
            "courseMeasured": probe(s.courseMeasured),
            "courseOK": probe(s.courseOK),
            "courseTooShort": probe(s.courseTooShort),
            "courseTooLong": probe(s.courseTooLong),
            "courseWeakGPS": probe(s.courseWeakGPS),
            "autoEndQuestion": probe(s.autoEndQuestion),
            "autoEndReason": probe(s.autoEndReason),
            "save": probe(s.save),
            "change": probe(s.change),
            "stillRunning": probe(s.stillRunning),
            "doubleTapHint": probe(s.doubleTapHint),
            "sourceStrap": probe(s.sourceStrap),
            "sourceWatch": probe(s.sourceWatch),
            "trendSources": probe(s.trendSources),
            "heartRateAt": probe(s.heartRateAt),
            "offPace": probe(s.offPace),
            "noHeartRate": probe(s.noHeartRate),
            "recoveryDrop": probe(s.recoveryDrop),
            "recoveryInfo": probe(s.recoveryInfo),
            "partial": probe(s.partial),
            "vift": probe(s.vift),
            "viftNote": probe(s.viftNote),
            "sentToPhone": probe(s.sentToPhone),
            "correctedAt": probe(s.correctedAt),
            "lessPreciseShort": probe(s.lessPreciseShort),
            "trendLine": probe(s.trendLine),
            "trendFitter": probe(s.trendFitter),
            "trendProbablyFitter": probe(s.trendProbablyFitter),
            "trendWithin": probe(s.trendWithin),
            "trendProbablyLessFit": probe(s.trendProbablyLessFit),
            "trendLessFit": probe(s.trendLessFit),
            "trendBasisStrap": probe(s.trendBasisStrap),
            "trendBasisWatch": probe(s.trendBasisWatch),
            "trendLessPrecise": probe(s.trendLessPrecise),
            "trendConditions": probe(s.trendConditions),
            "trendNeedsMore": probe(s.trendNeedsMore),
            "period": probe(s.period),
            "capacityTitle": probe(s.capacityTitle),
            "viftFaster": probe(s.viftFaster),
            "viftSlower": probe(s.viftSlower),
            "viftSame": probe(s.viftSame),
            "viftNeedsMore": probe(s.viftNeedsMore),
            "viftEmpty": probe(s.viftEmpty),
            "viftChangeNote": probe(s.viftChangeNote),
            "viftWithinError": probe(s.viftWithinError),
            "viftLikelyChange": probe(s.viftLikelyChange),
            "viftClearChange": probe(s.viftClearChange),
            "viftFamiliarisation": probe(s.viftFamiliarisation),
            "viftFirstTest": probe(s.viftFirstTest),
            "steadyTitle": probe(s.steadyTitle),
            "steadyExplain": probe(s.steadyExplain),
            "steadyNeedsMore": probe(s.steadyNeedsMore),
            "steadyTrend": probe(s.steadyTrend),
            "steadyLower": probe(s.steadyLower),
            "steadyHigher": probe(s.steadyHigher),
            "steadySame": probe(s.steadySame),
            "steadyWatchSensor": probe(s.steadyWatchSensor),
            "morning": probe(s.morning),
            "afternoon": probe(s.afternoon),
            "evening": probe(s.evening),
            "temperature": probe(s.temperature),
            "notNoted": probe(s.notNoted),
            "conditionsHint": probe(s.conditionsHint),
            "explanation": probe(s.explanation),
            "sources": probe(s.sources),
            "empty": probe(s.empty),
            "latest": probe(s.latest),
            "history": probe(s.history),
            "benchmarkTitle": probe(s.benchmarkTitle),
            "positionPlural": probe(s.positionPlural),
            "benchmarkMatchLine": probe(s.benchmarkMatchLine),
            "benchmarkSeasonLine": probe(s.benchmarkSeasonLine),
            "benchmarkSource": probe(s.benchmarkSource),
        ]
    }

    static func fields(of s: MotivationStrings) -> [String: [String]] {
        [
            "title": probe(s.title),
            "rule": probe(s.rule),
            "category": probe(s.category),
            "progress": probe(s.progress),
            "streakNow": probe(s.streakNow),
            "bestSoFar": probe(s.bestSoFar),
            "unlocked": probe(s.unlocked),
            "newBest": probe(s.newBest),
            "third": probe(s.third),
            "channel": probe(s.channel),
            "zoneSentence": probe(s.zoneSentence),
            "zonesEstimated": probe(s.zonesEstimated),
            "zonesOutside": probe(s.zonesOutside),
            "ladderTitle": probe(s.ladderTitle),
            "ladderRule": probe(s.ladderRule),
            "ladderGroup": probe(s.ladderGroup),
            "tier": probe(s.tier),
            "amount": probe(s.amount),
            "nextTier": probe(s.nextTier),
            "newLevel": probe(s.newLevel),
            "levelsHeading": probe(s.levelsHeading),
            "levelsNote": probe(s.levelsNote),
            "challengeTitle": probe(s.challengeTitle),
            "challengeRule": probe(s.challengeRule),
            "challengesHeading": probe(s.challengesHeading),
            "daysLeft": probe(s.daysLeft),
            "pausedNote": probe(s.pausedNote),
            "challengeComplete": probe(s.challengeComplete),
            "challengeDone": probe(s.challengeDone),
            "monthResult": probe(s.monthResult),
            "pastMonths": probe(s.pastMonths),
            "noPastMonths": probe(s.noPastMonths),
            "earnedTotal": probe(s.earnedTotal),
            "principle": probe(s.principle),
            "streakPauseNote": probe(s.streakPauseNote),
        ]
    }

    static func fields(of s: PlanStrings) -> [String: [String]] {
        [
            "titles": probe(s.titles),
            "titleWinterBreak": probe(s.titleWinterBreak),
            "titleOffSeason": probe(s.titleOffSeason),
            "summaries": probe(s.summaries),
            "bases": probe(s.bases),
            "focusTitles": probe(s.focusTitles),
            "focusDetails": probe(s.focusDetails),
            "slotTitles": probe(s.slotTitles),
            "weekOf": probe(s.weekOf),
            "week": probe(s.week),
            "doneOf": probe(s.doneOf),
            "finished": probe(s.finished),
            "easeOrange": probe(s.easeOrange),
            "easeRed": probe(s.easeRed),
            "easeLoad": probe(s.easeLoad),
            "reasonPreseason": probe(s.reasonPreseason),
            "reasonInSeason": probe(s.reasonInSeason),
            "reasonBreak": probe(s.reasonBreak),
            "reasonBreakUntil": probe(s.reasonBreakUntil),
            "reasonComeback": probe(s.reasonComeback),
            "withIntervals": probe(s.withIntervals),
            "shorterSessions": probe(s.shorterSessions),
            "teamPaused": probe(s.teamPaused),
            "reasonIntervals": probe(s.reasonIntervals),
        ]
    }

    static func fields(of s: PlayerCardStrings) -> [String: [String]] {
        [
            "names": probe(s.names),
            "explanations": probe(s.explanations),
            "provisional": probe(s.provisional),
            "provisionalUneven": probe(s.provisionalUneven),
            "goalkeeperNote": probe(s.goalkeeperNote),
            "notEnoughData": probe(s.notEnoughData),
            "scaleNote": probe(s.scaleNote),
            "overallNote": probe(s.overallNote),
            "referenceNote": probe(s.referenceNote),
            "referenceNoPosition": probe(s.referenceNoPosition),
            "referenceGoalkeeper": probe(s.referenceGoalkeeper),
            "tScore": probe(s.tScore),
            "per90Unit": probe(s.per90Unit),
            "perWeekUnit": probe(s.perWeekUnit),
            "photoPrivacy": probe(s.photoPrivacy),
            "photoNoPerson": probe(s.photoNoPerson),
        ]
    }

    static func fields(of s: CardHonestStrings) -> [String: [String]] {
        [
            "bandBelowShort": probe(s.bandBelowShort), "bandWithinShort": probe(s.bandWithinShort),
            "bandAboveShort": probe(s.bandAboveShort),
            "bandBelow": probe(s.bandBelow), "bandWithin": probe(s.bandWithin), "bandAbove": probe(s.bandAbove),
            "rangeMetres": probe(s.rangeMetres),
            "rangeKilometres": probe(s.rangeKilometres),
            "spokenBanded": probe(s.spokenBanded),
            "whyBands": probe(s.whyBands),
            "funNote": probe(s.funNote),
            "noComparableNote": probe(s.noComparableNote),
            "developmentTitle": probe(s.developmentTitle),
            "comparisonTitle": probe(s.comparisonTitle),
        ]
    }

    static func fields(of s: FormStrings) -> [String: [String]] {
        [
            "football": probe(s.football),
            "body": probe(s.body),
            "lastFourWeeks": probe(s.lastFourWeeks),
            "comparedNote": probe(s.comparedNote),
            "matches": probe(s.matches),
            "trainings": probe(s.trainings),
            "before": probe(s.before),
            "playMore": probe(s.playMore),
            "playSame": probe(s.playSame),
            "playLess": probe(s.playLess),
            "trainMore": probe(s.trainMore),
            "trainSame": probe(s.trainSame),
            "trainLess": probe(s.trainLess),
            "nothingRecent": probe(s.nothingRecent),
            "learning": probe(s.learning),
            "bodyUsual": probe(s.bodyUsual),
            "bodyOff": probe(s.bodyOff),
            "bodyNoData": probe(s.bodyNoData),
        ]
    }

    static func fields(of s: ValuesStrings) -> [String: [String]] {
        [
            "title": probe(s.title), "men": probe(s.men), "women": probe(s.women), "footer": probe(s.footer),
            "noReference": probe(s.noReference), "standardZonesWomen": probe(s.standardZonesWomen), "standardComparisonWomen": probe(s.standardComparisonWomen),
            "per90NoteWomen": probe(s.per90NoteWomen), "cycleMass": probe(s.cycleMass),
        ]
    }

    static func fields(of s: MetricStrings) -> [String: [String]] {
        [
            "modeStandard": probe(s.modeStandard),
            "modePersonal": probe(s.modePersonal),
            "standardExplanation": probe(s.standardExplanation),
            "personalExplanation": probe(s.personalExplanation),
            "highSpeedFromTest": probe(s.highSpeedFromTest),
            "highSpeedNoTest": probe(s.highSpeedNoTest),
            "highSpeedStaleTest": probe(s.highSpeedStaleTest),
            "sprintFromTopSpeed": probe(s.sprintFromTopSpeed),
            "sprintFromReserve": probe(s.sprintFromReserve),
            "sprintAboveFastRunning": probe(s.sprintAboveFastRunning),
            "sprintLearning": probe(s.sprintLearning),
            "standardComparison": probe(s.standardComparison),
            "thresholdsPersonal": probe(s.thresholdsPersonal),
            "thresholdsStandard": probe(s.thresholdsStandard),
            "accelerationBadgeText": probe(s.accelerationBadgeText),
            "accelerationRuleText": probe(s.accelerationRuleText),
            "hrModeMaximum": probe(s.hrModeMaximum),
            "hrModeReserve": probe(s.hrModeReserve),
            "hrMaximumNote": probe(s.hrMaximumNote),
            "hrReserveNote": probe(s.hrReserveNote),
            "hrReserveMissing": probe(s.hrReserveMissing),
            "maxEstimated": probe(s.maxEstimated),
            "maxEstimateRises": probe(s.maxEstimateRises),
            "maxFallback": probe(s.maxFallback),
            "aboveShare": probe(s.aboveShare),
            "above90Rough": probe(s.above90Rough),
            "trendHighSpeedTitle": probe(s.trendHighSpeedTitle),
            "trendSprintsTitle": probe(s.trendSprintsTitle),
            "trendLearning": probe(s.trendLearning),
            "trendSteady": probe(s.trendSteady),
            "trendUp": probe(s.trendUp),
            "trendDown": probe(s.trendDown),
            "trendZonesPersonal": probe(s.trendZonesPersonal),
            "trendZonesStandard": probe(s.trendZonesStandard),
            "trendNote": probe(s.trendNote),
            "trendRecent": probe(s.trendRecent),
            "trendBandNote": probe(s.trendBandNote),
        ]
    }

    static func fields(of s: ReadinessStrings) -> [String: [String]] {
        [
            "checkInExpectedAfterMatch": probe(s.checkInExpectedAfterMatch),
            "checkInBelowPostMatch": probe(s.checkInBelowPostMatch),
            "checkInLowestItem": probe(s.checkInLowestItem),
            "checkInFocal": probe(s.checkInFocal),
            "playedDaysAgo": probe(s.playedDaysAgo),
            "sleepShortNight": probe(s.sleepShortNight),
            "sleepDebt": probe(s.sleepDebt),
            "sleepExpectedAfterEveningMatch": probe(s.sleepExpectedAfterEveningMatch),
            "sleepDebtAfterEveningMatch": probe(s.sleepDebtAfterEveningMatch),
            "restingAcute": probe(s.restingAcute),
            "restingAcuteCause": probe(s.restingAcuteCause),
            "restingSustained": probe(s.restingSustained),
            "restingNormal": probe(s.restingNormal),
            "restingFromStrap": probe(s.restingFromStrap),
            "hrvLearningSpan": probe(s.hrvLearningSpan),
            "hrvNotEnoughThisWeek": probe(s.hrvNotEnoughThisWeek),
            "hrvLow": probe(s.hrvLow),
            "hrvAlsoSharpDrop": probe(s.hrvAlsoSharpDrop),
            "hrvSharpDrop": probe(s.hrvSharpDrop),
            "hrvHigh": probe(s.hrvHigh),
            "hrvNormal": probe(s.hrvNormal),
            "hrvFewThisWeek": probe(s.hrvFewThisWeek),
            "illRest": probe(s.illRest),
            "reasonIll": probe(s.reasonIll),
            "signNames": probe(s.signNames),
            "causes": probe(s.causes),
            "sharedCause": probe(s.sharedCause),
            "joinAnd": probe(s.joinAnd),
            "offForDays": probe(s.offForDays),
            "provisional": probe(s.provisional),
            "basedOn": probe(s.basedOn),
            "needGoodRange": probe(s.needGoodRange),
            "planBanking": probe(s.planBanking),
            "planEveningMatchTonight": probe(s.planEveningMatchTonight),
            "planAfterEveningMatch": probe(s.planAfterEveningMatch),
            "planWeekDebt": probe(s.planWeekDebt),
            "planEarlyKickoff": probe(s.planEarlyKickoff),
            "recoveryNeed": probe(s.recoveryNeed),
            "recoveryExpectedDays": probe(s.recoveryExpectedDays),
            "lateMeasurement": probe(s.lateMeasurement),
            "patternClear": probe(s.patternClear),
            "patternHint": probe(s.patternHint),
            "habitualShortSleep": probe(s.habitualShortSleep),
            "hrvAfterMatch": probe(s.hrvAfterMatch),
            "restingAfterMatch": probe(s.restingAfterMatch),
            "loadNextMorning": probe(s.loadNextMorning),
            "caffeineTitle": probe(s.caffeineTitle),
            "condOneOrTwo": probe(s.condOneOrTwo),
            "condThreeOrMore": probe(s.condThreeOrMore),
            "metricCheckInWithoutStress": probe(s.metricCheckInWithoutStress),
            "habitHRV": probe(s.habitHRV),
            "habitHeartRate": probe(s.habitHeartRate),
            "habitGroupMornings": probe(s.habitGroupMornings),
            "habitWeekendOnly": probe(s.habitWeekendOnly),
            "habitContextAlcohol": probe(s.habitContextAlcohol),
            "habitNeedMore": probe(s.habitNeedMore),
            "habitExcluded": probe(s.habitExcluded),
            "condAlcoholAfterMatch": probe(s.condAlcoholAfterMatch),
            "condNoAlcoholAfterMatch": probe(s.condNoAlcoholAfterMatch),
            "habitAfterMatchOnly": probe(s.habitAfterMatchOnly),
            "habitNeedMoreAfterMatch": probe(s.habitNeedMoreAfterMatch),
            "habitAlcoholSleepWeak": probe(s.habitAlcoholSleepWeak),
            "eveningMatchExpected": probe(s.eveningMatchExpected),
            "eveningMatchWithAlcohol": probe(s.eveningMatchWithAlcohol),
            "hrvExpectedAfterEveningMatch": probe(s.hrvExpectedAfterEveningMatch),
            "recoveryCheckInAbove": probe(s.recoveryCheckInAbove),
            "recoveryCheckInFocal": probe(s.recoveryCheckInFocal),
            "recoverySleepDebt": probe(s.recoverySleepDebt),
            "recoverySleepExpected": probe(s.recoverySleepExpected),
            "recoverySleepLonger": probe(s.recoverySleepLonger),
            "recoveryRestingAcute": probe(s.recoveryRestingAcute),
            "recoveryRestingBelow": probe(s.recoveryRestingBelow),
            "recoveryHRVSharpDrop": probe(s.recoveryHRVSharpDrop),
            "recoveryHRVAbove": probe(s.recoveryHRVAbove),
            "recoveryDayInside": probe(s.recoveryDayInside),
            "recoveryDayAbove": probe(s.recoveryDayAbove),
            "recoveryDayBelow": probe(s.recoveryDayBelow),
            "recoveryDayBelowNotOff": probe(s.recoveryDayBelowNotOff),
            "recoveryDayFocal": probe(s.recoveryDayFocal),
            "recoveryDayBelowPostMatch": probe(s.recoveryDayBelowPostMatch),
            "recoveryDayExpectedAfterMatch": probe(s.recoveryDayExpectedAfterMatch),
            "recoveryDayShortNight": probe(s.recoveryDayShortNight),
            "recoveryDaySleepBelowUsual": probe(s.recoveryDaySleepBelowUsual),
            "recoveryDaySleepExpected": probe(s.recoveryDaySleepExpected),
            "recoveryDaySleepLonger": probe(s.recoveryDaySleepLonger),
            "recoveryDayHRVSharpDrop": probe(s.recoveryDayHRVSharpDrop),
            "recoveryDayLearning": probe(s.recoveryDayLearning),
            "recoveryDayNotJudged": probe(s.recoveryDayNotJudged),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: LoadStrings) -> [String: [String]] {
        [
            "reasonStreakLight": probe(s.reasonStreakLight),
            "reasonStreakRecovery": probe(s.reasonStreakRecovery),
            "reasonFatigueLight": probe(s.reasonFatigueLight),
            "reasonFatigueRecovery": probe(s.reasonFatigueRecovery),
            "reasonLegsLight": probe(s.reasonLegsLight),
            "reasonLegsRecovery": probe(s.reasonLegsRecovery),
            "reasonCoping": probe(s.reasonCoping),
            "reasonSignOff": probe(s.reasonSignOff),
            "reasonMatchAfterStreak": probe(s.reasonMatchAfterStreak),
            "reasonTopUp": probe(s.reasonTopUp),
            "reasonTeamAfterMatch": probe(s.reasonTeamAfterMatch),
            "reasonTeamHardDay": probe(s.reasonTeamHardDay),
            "reasonTeamNormalDay": probe(s.reasonTeamNormalDay),
            "reasonFreeDay": probe(s.reasonFreeDay),
            "reasonNoPlanKnown": probe(s.reasonNoPlanKnown),
            "reasonUsualHardWeekday": probe(s.reasonUsualHardWeekday),
            "reasonMatchInDaysPlain": probe(s.reasonMatchInDaysPlain),
            "reasonTeamOwnEffort": probe(s.reasonTeamOwnEffort),
            "reasonTeamRecovery": probe(s.reasonTeamRecovery),
            "weekdays": probe(s.weekdays),
            "dayWithMatch": probe(s.dayWithMatch),
            "hardMinutesRange": probe(s.hardMinutesRange),
            "hardMinutesMax": probe(s.hardMinutesMax),
            "hardMinutesBursts": probe(s.hardMinutesBursts),
            "hardMinutesNone": probe(s.hardMinutesNone),
            "highSpeedRange": probe(s.highSpeedRange),
            "highSpeedMax": probe(s.highSpeedMax),
            "budgetLowered": probe(s.budgetLowered),
            "fatigueLowered": probe(s.fatigueLowered),
            "hardDaysTitle": probe(s.hardDaysTitle),
            "hardDaysWeek": probe(s.hardDaysWeek),
            "hardDaysUsual": probe(s.hardDaysUsual),
            "hardDaysStreak": probe(s.hardDaysStreak),
            "ledgerNote": probe(s.ledgerNote),
            "noHardDays": probe(s.noHardDays),
            "manyHardDays": probe(s.manyHardDays),
            "manyHardDaysLoadHigh": probe(s.manyHardDaysLoadHigh),
            "manyHardDaysPlain": probe(s.manyHardDaysPlain),
            "freshnessLine": probe(s.freshnessLine),
            "freshnessLow": probe(s.freshnessLow),
            "freshnessTypical": probe(s.freshnessTypical),
            "freshnessPersonal": probe(s.freshnessPersonal),
            "sessionRated": probe(s.sessionRated),
            "sessionFromHeartRate": probe(s.sessionFromHeartRate),
            "sessionFromHeartRateApprox": probe(s.sessionFromHeartRateApprox),
            "sessionFromDuration": probe(s.sessionFromDuration),
            "sessionHardMinutes": probe(s.sessionHardMinutes),
            "sessionNoHardMinutes": probe(s.sessionNoHardMinutes),
            "sessionHighSpeed": probe(s.sessionHighSpeed),
            "sessionHighSpeedTypical": probe(s.sessionHighSpeedTypical),
            "sensorOptical": probe(s.sensorOptical),
            "sensorOpticalWhy": probe(s.sensorOpticalWhy),
            "restingAssumed": probe(s.restingAssumed),
            "metrics": probe(s.metrics),
            "dayAdviceAddendum": probe(s.dayAdviceAddendum),
            "extrasRestDay": probe(s.extrasRestDay),
            "extrasNoHard": probe(s.extrasNoHard),
        ]
    }

    static func fields(of s: HomeStrengthStrings) -> [String: [String]] {
        [
            "title": probe(s.title),
            "intro": probe(s.intro),
            "sameForEveryone": probe(s.sameForEveryone),
            "withWhat": probe(s.withWhat),
            "ownWeight": probe(s.ownWeight),
            "equipment": probe(s.equipment),
            "load": probe(s.load),
            "bandUnderFoot": probe(s.bandUnderFoot),
            "bandInHands": probe(s.bandInHands),
            "bandOnKnees": probe(s.bandOnKnees),
            "backpackOnBack": probe(s.backpackOnBack),
            "backpackOnHips": probe(s.backpackOnHips),
            "heelsOnChair": probe(s.heelsOnChair),
            "exercise": probe(s.exercise),
            "noSwap": probe(s.noSwap),
            "warmUpNote": probe(s.warmUpNote),
            "effortNote": probe(s.effortNote),
            "secondsEach": probe(s.secondsEach),
            "stopNote": probe(s.stopNote),
            "bandSafety": probe(s.bandSafety),
            "anchorSafety": probe(s.anchorSafety),
            "householdSafety": probe(s.householdSafety),
            "askFirst": probe(s.askFirst),
            "blockAreaRecently": probe(s.blockAreaRecently),
            "blockWeekDone": probe(s.blockWeekDone),
            "blockNordic": probe(s.blockNordic),
            "blockGymLegs": probe(s.blockGymLegs),
            "blockCopenhagen": probe(s.blockCopenhagen),
            "areasTitle": probe(s.areasTitle),
            "equipmentTitle": probe(s.equipmentTitle),
            "ownWeightEnough": probe(s.ownWeightEnough),
            "reminderToggle": probe(s.reminderToggle),
            "reminderTime": probe(s.reminderTime),
            "reminderNote": probe(s.reminderNote),
            "reminderBody": probe(s.reminderBody),
            "buildMine": probe(s.buildMine),
            "changeSetup": probe(s.changeSetup),
            "pickArea": probe(s.pickArea),
            "showToday": probe(s.showToday),
            "warmUpName": probe(s.warmUpName),
            "swap": probe(s.swap),
            "swapTitle": probe(s.swapTitle),
            "doneToday": probe(s.doneToday),
        ]
    }

    static func fields(of s: WorkoutStrings) -> [String: [String]] {
        [
            "addTraining": probe(s.addTraining),
            "whatToDo": probe(s.whatToDo),
            "whatToImprove": probe(s.whatToImprove),
            "bodyAreasTitle": probe(s.bodyAreasTitle),
            "bodyAreasIntro": probe(s.bodyAreasIntro),
            "fitsToday": probe(s.fitsToday),
            "anywayNote": probe(s.anywayNote),
            "startAnywayOnWatch": probe(s.startAnywayOnWatch),
            "notToday": probe(s.notToday),
            "insteadToday": probe(s.insteadToday),
            "todaySection": probe(s.todaySection),
            "warmUp": probe(s.warmUp),
            "mainSet": probe(s.mainSet),
            "coolDown": probe(s.coolDown),
            "howItShouldFeel": probe(s.howItShouldFeel),
            "whyItWorks": probe(s.whyItWorks),
            "yourLevel": probe(s.yourLevel),
            "safety": probe(s.safety),
            "youNeed": probe(s.youNeed),
            "coolDownNote": probe(s.coolDownNote),
            "safetyNote": probe(s.safetyNote),
            "painStopMessage": probe(s.painStopMessage),
            "recoveryOptional": probe(s.recoveryOptional),
            "swimmingNote": probe(s.swimmingNote),
            "matchIn": probe(s.matchIn),
            "matchTodayHeadline": probe(s.matchTodayHeadline),
            "matchTomorrowHeadline": probe(s.matchTomorrowHeadline),
            "dayAfterMatchHeadline": probe(s.dayAfterMatchHeadline),
            "dayAfterShortMatchHeadline": probe(s.dayAfterShortMatchHeadline),
            "noMatchHeadline": probe(s.noMatchHeadline),
            "hardFitsToday": probe(s.hardFitsToday),
            "easyOnlyToday": probe(s.easyOnlyToday),
            "activityOpen": probe(s.activityOpen),
            "activityEasyOnly": probe(s.activityEasyOnly),
            "activityClosed": probe(s.activityClosed),
            "activity": probe(s.activity),
            "goal": probe(s.goal),
            "goalDetail": probe(s.goalDetail),
            "workout": probe(s.workout),
            "exercise": probe(s.exercise),
            "workoutClass": probe(s.workoutClass),
            "equipment": probe(s.equipment),
            "evidence": probe(s.evidence),
            "population": probe(s.population),
            "restKind": probe(s.restKind),
            "source": probe(s.source),
            "duration": probe(s.duration),
            "perWeek": probe(s.perWeek),
            "onWeekday": probe(s.onWeekday),
            "inDays": probe(s.inDays),
            "nextPossible": probe(s.nextPossible),
            "notSoon": probe(s.notSoon),
            "unitMinutes": probe(s.unitMinutes),
            "perSide": probe(s.perSide),
            "perLeg": probe(s.perLeg),
            "rest": probe(s.rest),
            "betweenSets": probe(s.betweenSets),
            "percentMaxHR": probe(s.percentMaxHR),
            "belowPercentMaxHR": probe(s.belowPercentMaxHR),
            "bpm": probe(s.bpm),
            "percentVIFT": probe(s.percentVIFT),
            "metersIn": probe(s.metersIn),
            "shuttleNote": probe(s.shuttleNote),
            "effort": probe(s.effort),
            "repsInReserve": probe(s.repsInReserve),
            "percentEffort": probe(s.percentEffort),
            "maxIntent": probe(s.maxIntent),
            "talkTest": probe(s.talkTest),
            "lowering": probe(s.lowering),
            "hold": probe(s.hold),
            "cadence": probe(s.cadence),
            "fastNotSprint": probe(s.fastNotSprint),
            "contactsTotal": probe(s.contactsTotal),
            "noVIFT": probe(s.noVIFT),
            "viftBasis": probe(s.viftBasis),
            "viftOld": probe(s.viftOld),
            "maxHREstimated": probe(s.maxHREstimated),
            "maxHRMeasured": probe(s.maxHRMeasured),
            "maxHRFallback": probe(s.maxHRFallback),
            "bikeHeartRate": probe(s.bikeHeartRate),
            "fitnessTestLink": probe(s.fitnessTestLink),
            "level": probe(s.level),
            "levelStart": probe(s.levelStart),
            "levelAdvance": probe(s.levelAdvance),
            "levelRepeat": probe(s.levelRepeat),
            "levelRestart": probe(s.levelRestart),
            "levelRestartFirst": probe(s.levelRestartFirst),
            "levelTop": probe(s.levelTop),
            "deloadWeek": probe(s.deloadWeek),
            "maintenance": probe(s.maintenance),
            "speedLite": probe(s.speedLite),
            "flyingLite": probe(s.flyingLite),
            "timingAfterTeam": probe(s.timingAfterTeam),
            "timingAfterTeamOrApart": probe(s.timingAfterTeamOrApart),
            "timingAfterTeamWithoutSprints": probe(s.timingAfterTeamWithoutSprints),
            "noteConsiderBike": probe(s.noteConsiderBike),
            "noteFirstSessions": probe(s.noteFirstSessions),
            "noteKeepUpWeek": probe(s.noteKeepUpWeek),
            "minutesToday": probe(s.minutesToday),
            "blockPainStop": probe(s.blockPainStop),
            "blockSore": probe(s.blockSore),
            "blockMatchDay": probe(s.blockMatchDay),
            "blockMatchTomorrow": probe(s.blockMatchTomorrow),
            "blockCongested": probe(s.blockCongested),
            "blockTeamAfterMatch": probe(s.blockTeamAfterMatch),
            "blockDayAfterMatch": probe(s.blockDayAfterMatch),
            "blockBeforeMatch": probe(s.blockBeforeMatch),
            "blockAfterMatch": probe(s.blockAfterMatch),
            "blockNotReadyAfterMatch": probe(s.blockNotReadyAfterMatch),
            "blockSpeedLite": probe(s.blockSpeedLite),
            "blockNotShortAppearance": probe(s.blockNotShortAppearance),
            "blockTeamDay": probe(s.blockTeamDay),
            "blockTeamCarries": probe(s.blockTeamCarries),
            "blockJumpsAfterStrength": probe(s.blockJumpsAfterStrength),
            "blockReadinessRed": probe(s.blockReadinessRed),
            "blockReadinessOrange": probe(s.blockReadinessOrange),
            "blockShortNight": probe(s.blockShortNight),
            "blockSoreLegs": probe(s.blockSoreLegs),
            "blockRestRecovery": probe(s.blockRestRecovery),
            "blockRestLight": probe(s.blockRestLight),
            "blockHardStreak": probe(s.blockHardStreak),
            "blockLoadHigh": probe(s.blockLoadHigh),
            "blockOneHardPerDay": probe(s.blockOneHardPerDay),
            "blockWeeklyLimit": probe(s.blockWeeklyLimit),
            "blockPreparationOnly": probe(s.blockPreparationOnly),
            "blockWeeklyLimitElevenPlus": probe(s.blockWeeklyLimitElevenPlus),
            "blockNewExercise": probe(s.blockNewExercise),
            "blockAlreadyDone": probe(s.blockAlreadyDone),
            "blockPlanComeback": probe(s.blockPlanComeback),
            "blockPlanRestWeek": probe(s.blockPlanRestWeek),
            "done": probe(s.done),
            "howDidItGo": probe(s.howDidItGo),
            "minutesLabel": probe(s.minutesLabel),
            "effortLabel": probe(s.effortLabel),
            "targetEffort": probe(s.targetEffort),
            "save": probe(s.save),
            "logged": probe(s.logged),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: SleepProfileStrings) -> [String: [String]] {
        [
            "sleepSettingsTitle": probe(s.sleepSettingsTitle),
            "needQuestion": probe(s.needQuestion),
            "needQuestionNote": probe(s.needQuestionNote),
            "needNotSure": probe(s.needNotSure),
            "needAnswered": probe(s.needAnswered),
            "needCheck": probe(s.needCheck),
            "worksShifts": probe(s.worksShifts),
            "worksShiftsNote": probe(s.worksShiftsNote),
            "markNightTitle": probe(s.markNightTitle),
            "markNightNote": probe(s.markNightNote),
            "labelNightShift": probe(s.labelNightShift),
            "labelUnusual": probe(s.labelUnusual),
            "labelNone": probe(s.labelNone),
            "markedNight": probe(s.markedNight),
            "regularityTitle": probe(s.regularityTitle),
            "regularityLearning": probe(s.regularityLearning),
            "regularityAverages": probe(s.regularityAverages),
            "regularityVariation": probe(s.regularityVariation),
            "regularityVariationLater": probe(s.regularityVariationLater),
            "regularityLeftOut": probe(s.regularityLeftOut),
            "regularityNote": probe(s.regularityNote),
            "regularityShiftNote": probe(s.regularityShiftNote),
            "departureLabel": probe(s.departureLabel),
            "departureNone": probe(s.departureNone),
            "departureNote": probe(s.departureNote),
            "planDeparture": probe(s.planDeparture),
            "stagesNewAlgorithm": probe(s.stagesNewAlgorithm),
            "stagesShow": probe(s.stagesShow),
            "stagesHide": probe(s.stagesHide),
            "matchDayOff": probe(s.matchDayOff),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: SleepStageStrings) -> [String: [String]] {
        [
            "awake": probe(s.awake),
            "rem": probe(s.rem),
            "core": probe(s.core),
            "deep": probe(s.deep),
            "awakeInSentence": probe(s.awakeInSentence),
            "remInSentence": probe(s.remInSentence),
            "coreInSentence": probe(s.coreInSentence),
            "deepInSentence": probe(s.deepInSentence),
            "minutes": probe(s.minutes),
            "share": probe(s.share),
            "usual": probe(s.usual),
            "firstHalf": probe(s.firstHalf),
            "weekAbove": probe(s.weekAbove),
            "weekBelow": probe(s.weekBelow),
            "shorterNights": probe(s.shorterNights),
            "intro": probe(s.intro),
            "accuracyNote": probe(s.accuracyNote),
            "estimateNote": probe(s.estimateNote),
            "gaugeNote": probe(s.gaugeNote),
            "learning": probe(s.learning),
            "noStages": probe(s.noStages),
            "noStagesSource": probe(s.noStagesSource),
            "noStagesLastNight": probe(s.noStagesLastNight),
            "shorter": probe(s.shorter),
            "longer": probe(s.longer),
            "patternHeavyDrinks": probe(s.patternHeavyDrinks),
            "patternDrinks": probe(s.patternDrinks),
            "patternEveningMatch": probe(s.patternEveningMatch),
            "patternMatch": probe(s.patternMatch),
            "patternCaffeine": probe(s.patternCaffeine),
            "awakeSummary": probe(s.awakeSummary),
            "awakeWhat": probe(s.awakeWhat),
            "awakeHelps": probe(s.awakeHelps),
            "awakeDisrupts": probe(s.awakeDisrupts),
            "awakeEvidence": probe(s.awakeEvidence),
            "remSummary": probe(s.remSummary),
            "remWhat": probe(s.remWhat),
            "remHelps": probe(s.remHelps),
            "remDisrupts": probe(s.remDisrupts),
            "remEvidence": probe(s.remEvidence),
            "coreSummary": probe(s.coreSummary),
            "coreWhat": probe(s.coreWhat),
            "coreHelps": probe(s.coreHelps),
            "coreDisrupts": probe(s.coreDisrupts),
            "coreEvidence": probe(s.coreEvidence),
            "deepSummary": probe(s.deepSummary),
            "deepWhat": probe(s.deepWhat),
            "deepHelps": probe(s.deepHelps),
            "deepDisrupts": probe(s.deepDisrupts),
            "deepEvidence": probe(s.deepEvidence),
            "accuracy": probe(s.accuracy),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: WeatherStrings) -> [String: [String]] {
        [
            "title": probe(s.title),
            "temperature": probe(s.temperature),
            "notNoted": probe(s.notNoted),
            "humidity": probe(s.humidity),
            "from": probe(s.from),
            "humidityFrom": probe(s.humidityFrom),
            "enteredByYou": probe(s.enteredByYou),
            "temperatureByYou": probe(s.temperatureByYou),
            "openMeteo": probe(s.openMeteo),
            "appleWeather": probe(s.appleWeather),
            "automatic": probe(s.automatic),
            "pending": probe(s.pending),
            "failed": probe(s.failed),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: GuidedStrings) -> [String: [String]] {
        [
            "startOnWatch": probe(s.startOnWatch),
            "startAgainOnWatch": probe(s.startAgainOnWatch),
            "sentToWatch": probe(s.sentToWatch),
            "watchAppMissing": probe(s.watchAppMissing),
            "openingOnWatch": probe(s.openingOnWatch),
            "openedOnWatch": probe(s.openedOnWatch),
            "watchNotPaired": probe(s.watchNotPaired),
            "watchNotReached": probe(s.watchNotReached),
            "doneAfterWatch": probe(s.doneAfterWatch),
            "title": probe(s.title),
            "newFromPhone": probe(s.newFromPhone),
            "waitingForPlan": probe(s.waitingForPlan),
            "plansOnWatch": probe(s.plansOnWatch),
            "updateWatchApp": probe(s.updateWatchApp),
            "emptyList": probe(s.emptyList),
            "aboutMinutes": probe(s.aboutMinutes),
            "start": probe(s.start),
            "getReady": probe(s.getReady),
            "setOf": probe(s.setOf),
            "repOf": probe(s.repOf),
            "roundOf": probe(s.roundOf),
            "sideOf": probe(s.sideOf),
            "rest": probe(s.rest),
            "next": probe(s.next),
            "lastBlock": probe(s.lastBlock),
            "shortExercise": probe(s.shortExercise),
            "repsLabel": probe(s.repsLabel),
            "tapDone": probe(s.tapDone),
            "goWhenReady": probe(s.goWhenReady),
            "done": probe(s.done),
            "skip": probe(s.skip),
            "pause": probe(s.pause),
            "resume": probe(s.resume),
            "end": probe(s.end),
            "endQuestion": probe(s.endQuestion),
            "endAndSave": probe(s.endAndSave),
            "discard": probe(s.discard),
            "paused": probe(s.paused),
            "heartBelow": probe(s.heartBelow),
            "heartInRange": probe(s.heartInRange),
            "heartAbove": probe(s.heartAbove),
            "heartRising": probe(s.heartRising),
            "target": probe(s.target),
            "lastRep": probe(s.lastRep),
            "paceSection": probe(s.paceSection),
            "paceNone": probe(s.paceNone),
            "paceHint": probe(s.paceHint),
            "paceTaps": probe(s.paceTaps),
            "paceStyleTaps": probe(s.paceStyleTaps),
            "paceStyleOff": probe(s.paceStyleOff),
            "restByHeartRate": probe(s.restByHeartRate),
            "restRule": probe(s.restRule),
            "restUntil": probe(s.restUntil),
            "restAtLeast": probe(s.restAtLeast),
            "restAtMost": probe(s.restAtMost),
            "restReady": probe(s.restReady),
            "restNoHeartRate": probe(s.restNoHeartRate),
            "heartRecovering": probe(s.heartRecovering),
            "saved": probe(s.saved),
            "batterySaved": probe(s.batterySaved),
            "effortValue": probe(s.effortValue),
            "blocksDone": probe(s.blocksDone),
            "countsInLoad": probe(s.countsInLoad),
            "notInLoad": probe(s.notInLoad),
            "waitsForPhone": probe(s.waitsForPhone),
            "planDone": probe(s.planDone),
            "freeRunHint": probe(s.freeRunHint),
            "summaryAverage": probe(s.summaryAverage),
            "summaryMaximum": probe(s.summaryMaximum),
            "summaryFastestKm": probe(s.summaryFastestKm),
            "summaryOnTarget": probe(s.summaryOnTarget),
            "summaryFreePart": probe(s.summaryFreePart),
            "combineTitle": probe(s.combineTitle),
            "addPart": probe(s.addPart),
            "removePart": probe(s.removePart),
            "partsRule": probe(s.partsRule),
            "speedFirst": probe(s.speedFirst),
            "swapOrder": probe(s.swapOrder),
            "nothingToAdd": probe(s.nothingToAdd),
            "moveUp": probe(s.moveUp),
            "moveDown": probe(s.moveDown),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: PlanningStrings) -> [String: [String]] {
        [
            "easeOffMornings": probe(s.easeOffMornings),
            "easeRedTwoMornings": probe(s.easeRedTwoMornings),
            "easeAddBack": probe(s.easeAddBack),
            "baselineOwn": probe(s.baselineOwn),
            "baselineTypical": probe(s.baselineTypical),
            "weekGoal": probe(s.weekGoal),
            "lastWeek": probe(s.lastWeek),
            "gateMovesOn": probe(s.gateMovesOn),
            "gateTooLittle": probe(s.gateTooLittle),
            "gateRedDays": probe(s.gateRedDays),
            "gateEffort": probe(s.gateEffort),
            "taperWeek": probe(s.taperWeek),
            "driftStart": probe(s.driftStart),
            "compressed": probe(s.compressed),
            "comebackWeekOne": probe(s.comebackWeekOne),
            "fitnessMarker": probe(s.fitnessMarker),
            "rechargeWeek": probe(s.rechargeWeek),
            "keepFitWeek": probe(s.keepFitWeek),
            "twoMatchWeek": probe(s.twoMatchWeek),
            "lowExposureWeek": probe(s.lowExposureWeek),
            "repeatedWeek": probe(s.repeatedWeek),
            "hardSessions": probe(s.hardSessions),
            "reasonTaper": probe(s.reasonTaper),
            "reasonTeamCeiling": probe(s.reasonTeamCeiling),
            "reasonSoloActivation": probe(s.reasonSoloActivation),
            "reasonRedTwoMornings": probe(s.reasonRedTwoMornings),
            "reasonOffMornings": probe(s.reasonOffMornings),
            "reasonAddBack": probe(s.reasonAddBack),
            "taperTrimmed": probe(s.taperTrimmed),
            "budgetOverPlan": probe(s.budgetOverPlan),
            "teamCeiling": probe(s.teamCeiling),
            "extrasTrend": probe(s.extrasTrend),
            "extrasAddBack": probe(s.extrasAddBack),
            "importantMatch": probe(s.importantMatch),
            "importantMatchFooter": probe(s.importantMatchFooter),
            "warmUpModeTraining": probe(s.warmUpModeTraining),
            "warmUpModeMatch": probe(s.warmUpModeMatch),
            "warmUpModeSplit": probe(s.warmUpModeSplit),
            "warmUpModeAfter": probe(s.warmUpModeAfter),
            "warmUpFooter": probe(s.warmUpFooter),
            "warmUpAfterNote": probe(s.warmUpAfterNote),
            "teamDidWarmUp": probe(s.teamDidWarmUp),
            "teamWarmUpCounted": probe(s.teamWarmUpCounted),
            "postTrainingThisWeek": probe(s.postTrainingThisWeek),
            "levelSuggestion": probe(s.levelSuggestion),
            "lowAdherence": probe(s.lowAdherence),
            "teamLedNoReminders": probe(s.teamLedNoReminders),
            "warmUpSummary": probe(s.warmUpSummary),
            "warmUpHowItWorks": probe(s.warmUpHowItWorks),
            "dayAdviceAddendum": probe(s.dayAdviceAddendum),
            "metrics": probe(s.metrics),
        ]
    }
}

private func probe(_ f: (MobilityLength) -> String) -> [String] { MobilityLength.allCases.map(f) }
private func probe(_ f: (MobilityArea) -> String) -> [String] { MobilityArea.allCases.map(f) }
private func probe(_ f: (MobilitySetID) -> String) -> [String] { MobilitySetID.allCases.map(f) }
private func probe(_ f: (MobilityKind) -> String) -> [String] { MobilityKind.allCases.map(f) }
private func probe(_ f: (MobilityEquipment) -> String) -> [String] { MobilityEquipment.allCases.map(f) }
private func probe(_ f: (MobilityCaution) -> String) -> [String] { MobilityCaution.allCases.map(f) }
private func probe(_ f: (MobilityExerciseID) -> MobilityExerciseText) -> [String] { MobilityExerciseID.allCases.flatMap { f($0).all } }

extension LocalizationAuditTests {
    static func fields(of s: MobilityStrings) -> [String: [String]] {
        [
            "sectionTitle": probe(s.sectionTitle),
            "sectionFooter": probe(s.sectionFooter),
            "byArea": probe(s.byArea),
            "byAreaDetail": probe(s.byAreaDetail),
            "wholeSets": probe(s.wholeSets),
            "wholeSetsDetail": probe(s.wholeSetsDetail),
            "areasFooter": probe(s.areasFooter),
            "wholeSetsFooter": probe(s.wholeSetsFooter),
            "shortFitsToday": probe(s.shortFitsToday),
            "length": probe(s.length),
            "exercisesTitle": probe(s.exercisesTitle),
            "dynamicOnly": probe(s.dynamicOnly),
            "breakdownWork": probe(s.breakdownWork),
            "breakdownSwitches": probe(s.breakdownSwitches),
            "breakdownMoves": probe(s.breakdownMoves),
            "breakdownCountdown": probe(s.breakdownCountdown),
            "omitted": probe(s.omitted),
            "howTitle": probe(s.howTitle),
            "mistakeTitle": probe(s.mistakeTitle),
            "takeCareTitle": probe(s.takeCareTitle),
            "alternating": probe(s.alternating),
            "pnfDose": probe(s.pnfDose),
            "breaths": probe(s.breaths),
            "breathPattern": probe(s.breathPattern),
            "boxPattern": probe(s.boxPattern),
            "area": probe(s.area),
            "setTitle": probe(s.setTitle),
            "setPurpose": probe(s.setPurpose),
            "setWhy": probe(s.setWhy),
            "kind": probe(s.kind),
            "equipment": probe(s.equipment),
            "caution": probe(s.caution),
            "cautionStop": probe(s.cautionStop),
            "cautionProfessional": probe(s.cautionProfessional),
            "exercise": probe(s.exercise),
            "blockNothingToday": probe(s.blockNothingToday),
            "blockMatchDay": probe(s.blockMatchDay),
            "blockDynamicOnly": probe(s.blockDynamicOnly),
            "blockDayLimit": probe(s.blockDayLimit),
            "blockTooSoon": probe(s.blockTooSoon),
            "blockGentleOnly": probe(s.blockGentleOnly),
            "noteAfterTeam": probe(s.noteAfterTeam),
            "noteTeamWarmUp": probe(s.noteTeamWarmUp),
            "noteNotTraining": probe(s.noteNotTraining),
            "noteDayLimit": probe(s.noteDayLimit),
            "sideLeft": probe(s.sideLeft),
            "sideRight": probe(s.sideRight),
            "otherSide": probe(s.otherSide),
            "breatheIn": probe(s.breatheIn),
            "holdBreath": probe(s.holdBreath),
            "breatheOut": probe(s.breatheOut),
            "pnfPress": probe(s.pnfPress),
            "pnfLetGo": probe(s.pnfLetGo),
            "pnfStretch": probe(s.pnfStretch),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: GymStrings) -> [String: [String]] {
        [
            "title": probe(s.title),
            "intro": probe(s.intro),
            "buildSet": probe(s.buildSet),
            "historyTitle": probe(s.historyTitle),
            "noHistory": probe(s.noHistory),
            "partTitle": probe(s.partTitle),
            "part": probe(s.part),
            "variantTitle": probe(s.variantTitle),
            "variant": probe(s.variant),
            "variantDetail": probe(s.variantDetail),
            "mechanicsTitle": probe(s.mechanicsTitle),
            "mechanics": probe(s.mechanics),
            "placeTitle": probe(s.placeTitle),
            "place": probe(s.place),
            "homeNote": probe(s.homeNote),
            "partsHint": probe(s.partsHint),
            "timeTitle": probe(s.timeTitle),
            "noTimeLimit": probe(s.noTimeLimit),
            "minutesChoice": probe(s.minutesChoice),
            "combinedNote": probe(s.combinedNote),
            "separateNote": probe(s.separateNote),
            "alsoWorks": probe(s.alsoWorks),
            "exercisesTitle": probe(s.exercisesTitle),
            "setClass": probe(s.setClass),
            "window": probe(s.window),
            "nothingFits": probe(s.nothingFits),
            "start": probe(s.start),
            "swap": probe(s.swap),
            "remove": probe(s.remove),
            "minutes": probe(s.minutes),
            "contacts": probe(s.contacts),
            "limitedBy": probe(s.limitedBy),
            "safety": probe(s.safety),
            "setsReps": probe(s.setsReps),
            "setsSeconds": probe(s.setsSeconds),
            "setsMeters": probe(s.setsMeters),
            "kg": probe(s.kg),
            "bodyweight": probe(s.bodyweight),
            "rest": probe(s.rest),
            "tempo": probe(s.tempo),
            "perHand": probe(s.perHand),
            "swapTitle": probe(s.swapTitle),
            "samePattern": probe(s.samePattern),
            "samePart": probe(s.samePart),
            "notAgain": probe(s.notAgain),
            "dislikedTitle": probe(s.dislikedTitle),
            "offerAgain": probe(s.offerAgain),
            "difficulty": probe(s.difficulty),
            "tool": probe(s.tool),
            "noSwap": probe(s.noSwap),
            "setOf": probe(s.setOf),
            "suggested": probe(s.suggested),
            "weight": probe(s.weight),
            "reps": probe(s.reps),
            "seconds": probe(s.seconds),
            "howWasIt": probe(s.howWasIt),
            "rating": probe(s.rating),
            "ratingHint": probe(s.ratingHint),
            "afterEasy": probe(s.afterEasy),
            "afterHard": probe(s.afterHard),
            "afterRight": probe(s.afterRight),
            "calibration": probe(s.calibration),
            "fromEstimate": probe(s.fromEstimate),
            "topOfRange": probe(s.topOfRange),
            "eased": probe(s.eased),
            "restart": probe(s.restart),
            "bigJump": probe(s.bigJump),
            "logSet": probe(s.logSet),
            "undoSet": probe(s.undoSet),
            "finish": probe(s.finish),
            "exerciseDone": probe(s.exerciseDone),
            "exerciseOf": probe(s.exerciseOf),
            "nextUp": probe(s.nextUp),
            "continueSet": probe(s.continueSet),
            "restOver": probe(s.restOver),
            "techniqueQuestion": probe(s.techniqueQuestion),
            "setsWord": probe(s.setsWord),
            "effortWord": probe(s.effortWord),
            "coloursNote": probe(s.coloursNote),
            "lastTime": probe(s.lastTime),
            "discard": probe(s.discard),
            "discardQuestion": probe(s.discardQuestion),
            "discardConfirm": probe(s.discardConfirm),
            "summaryTitle": probe(s.summaryTitle),
            "estimate": probe(s.estimate),
            "nextTime": probe(s.nextTime),
            "nextTimeReps": probe(s.nextTimeReps),
            "nextTimeSeconds": probe(s.nextTimeSeconds),
            "lastSets": probe(s.lastSets),
            "workingWeight": probe(s.workingWeight),
            "lighter": probe(s.lighter),
            "heavier": probe(s.heavier),
            "estimateTrend": probe(s.estimateTrend),
            "sessionsCount": probe(s.sessionsCount),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: RepStrings) -> [String: [String]] {
        [
            "beta": probe(s.beta),
            "ofTarget": probe(s.ofTarget),
            "bothSides": probe(s.bothSides),
            "confirmTitle": probe(s.confirmTitle),
            "confirmHint": probe(s.confirmHint),
            "counted": probe(s.counted),
            "save": probe(s.save),
            "countingOff": probe(s.countingOff),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: ScoreStrings) -> [String: [String]] {
        [
            "name": probe(s.name),
            "outOf100": probe(s.outOf100),
            "usualDay": probe(s.usualDay),
            "withLevel": probe(s.withLevel),
            "accessibility": probe(s.accessibility),
            "todayAbove": probe(s.todayAbove),
            "todayNear": probe(s.todayNear),
            "todayBelow": probe(s.todayBelow),
            "off": probe(s.off),
            "expectedAfterMatch": probe(s.expectedAfterMatch),
            "adding": probe(s.adding),
            "affectedInside": probe(s.affectedInside),
            "taking": probe(s.taking),
            "allNearUsual": probe(s.allNearUsual),
            "restNearUsual": probe(s.restNearUsual),
            "provisional": probe(s.provisional),
            "learning": probe(s.learning),
            "ill": probe(s.ill),
            "changeUp": probe(s.changeUp),
            "changeDown": probe(s.changeDown),
            "barsTitle": probe(s.barsTitle),
            "notCounted": probe(s.notCounted),
            "offTag": probe(s.offTag),
            "afterMatchTag": probe(s.afterMatchTag),
            "illName": probe(s.illName),
            "trendNote": probe(s.trendNote),
            "trendCaption": probe(s.trendCaption),
            "trendEmpty": probe(s.trendEmpty),
            "trendLines": probe(s.trendLines),
            "legendNumber": probe(s.legendNumber),
            "legendProvisional": probe(s.legendProvisional),
            "metrics": probe(s.metrics),
        ]
    }

    static func fields(of s: SafetyStrings) -> [String: [String]] {
        [
            "footer": probe(s.footer),
            "whyTitle": probe(s.whyTitle),
            "libraryTitle": probe(s.libraryTitle),
            "libraryIntro": probe(s.libraryIntro),
            "levelQuestion": probe(s.levelQuestion),
            "levelCold": probe(s.levelCold),
            "levelColdDetail": probe(s.levelColdDetail),
            "levelWholeBody": probe(s.levelWholeBody),
            "levelWholeBodyDetail": probe(s.levelWholeBodyDetail),
            "wholeBodyAdvice": probe(s.wholeBodyAdvice),
            "stoppedToday": probe(s.stoppedToday),
            "testSessionReason": probe(s.testSessionReason),
            "illnessWhy": probe(s.illnessWhy),
            "offerTitle": probe(s.offerTitle),
            "offerBody": probe(s.offerBody),
            "offerBodyWholeBody": probe(s.offerBodyWholeBody),
            "offerStart": probe(s.offerStart),
            "offerDecline": probe(s.offerDecline),
            "shortCheckTitle": probe(s.shortCheckTitle),
            "shortCheckBody": probe(s.shortCheckBody),
            "checkClear": probe(s.checkClear),
            "checkSymptoms": probe(s.checkSymptoms),
            "symptomsAnswer": probe(s.symptomsAnswer),
            "dayCheckTitle": probe(s.dayCheckTitle),
            "dayCheckBody": probe(s.dayCheckBody),
            "dayWaiting": probe(s.dayWaiting),
            "aedHeading": probe(s.aedHeading),
            "aedQuestion": probe(s.aedQuestion),
            "aedKnown": probe(s.aedKnown),
            "aedNotKnown": probe(s.aedNotKnown),
            "aedNotePlaceholder": probe(s.aedNotePlaceholder),
            "aedReminder": probe(s.aedReminder),
            "aedOnDevice": probe(s.aedOnDevice),
            "aedLinkTitle": probe(s.aedLinkTitle),
            "aedUnanswered": probe(s.aedUnanswered),
            "collapseTitle": probe(s.collapseTitle),
            "collapseSummary": probe(s.collapseSummary),
            "collapseStepsHeading": probe(s.collapseStepsHeading),
            "collapseCall": probe(s.collapseCall), "collapseSteps": probe(s.collapseSteps),
            "callButton": probe(s.callButton),
            "collapseAEDHeading": probe(s.collapseAEDHeading),
            "collapseWhy": probe(s.collapseWhy),
            "heartTitle": probe(s.heartTitle),
            "heartSummary": probe(s.heartSummary),
            "heartWarningHeading": probe(s.heartWarningHeading),
            "heartWarning": probe(s.heartWarning),
            "heartAgeHeading": probe(s.heartAgeHeading),
            "heartAge": probe(s.heartAge),
            "heartWatchHeading": probe(s.heartWatchHeading),
            "heartWatch": probe(s.heartWatch),
            "heartWhy": probe(s.heartWhy),
            "recoveryTitle": probe(s.recoveryTitle),
            "recoverySummary": probe(s.recoverySummary),
            "recoveryFirstHeading": probe(s.recoveryFirstHeading),
            "recoveryFirst": probe(s.recoveryFirst),
            "recoveryNothingHeading": probe(s.recoveryNothingHeading),
            "recoveryNothing": probe(s.recoveryNothing),
            "recoveryFeelHeading": probe(s.recoveryFeelHeading),
            "recoveryFeel": probe(s.recoveryFeel),
            "recoveryIceHeading": probe(s.recoveryIceHeading),
            "recoveryIce": probe(s.recoveryIce),
            "recoveryRollerHeading": probe(s.recoveryRollerHeading),
            "recoveryRoller": probe(s.recoveryRoller),
            "recoveryWhy": probe(s.recoveryWhy),
            "gymIceNote": probe(s.gymIceNote),
            "ankleTitle": probe(s.ankleTitle),
            "ankleSummary": probe(s.ankleSummary),
            "ankleFoundHeading": probe(s.ankleFoundHeading),
            "ankleFound": probe(s.ankleFound),
            "ankleRoutine": probe(s.ankleRoutine),
            "ankleExamHeading": probe(s.ankleExamHeading),
            "ankleExam": probe(s.ankleExam),
            "ankleWhy": probe(s.ankleWhy),
        ]
    }

    static func fields(of s: SRPEStrings) -> [String: [String]] {
        [
            "lateMark": probe(s.lateMark),
            "lateWhy": probe(s.lateWhy),
            "lateCount": probe(s.lateCount),
            "unrecordedTitle": probe(s.unrecordedTitle),
            "unrecordedBody": probe(s.unrecordedBody),
            "unrecordedPlanned": probe(s.unrecordedPlanned),
            "addSession": probe(s.addSession),
            "addSessionTitle": probe(s.addSessionTitle),
            "sessionStart": probe(s.sessionStart),
            "sessionLength": probe(s.sessionLength),
            "sessionEffort": probe(s.sessionEffort),
            "minutesValue": probe(s.minutesValue),
            "byHand": probe(s.byHand),
            "returnShare": probe(s.returnShare),
            "hardDayOutside": probe(s.hardDayOutside),
            "hardDayOutsideNote": probe(s.hardDayOutsideNote),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: BloodOxygenStrings) -> [String: [String]] {
        ["title": probe(s.title), "percent": probe(s.percent), "usual": probe(s.usual), "usualLater": probe(s.usualLater),
         "lastNight": probe(s.lastNight), "empty": probe(s.empty),
         "measureNow": probe(s.measureNow), "howTo": probe(s.howTo), "lowHint": probe(s.lowHint),
         "followUp": probe(s.followUp), "stepSit": probe(s.stepSit),
         "stepMeasure": probe(s.stepMeasure), "warmUp": probe(s.warmUp), "warmUpAction": probe(s.warmUpAction),
         "breathing": probe(s.breathing), "breathingNote": probe(s.breathingNote), "footer": probe(s.footer)]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: LiveScreenStrings) -> [String: [String]] {
        ["title": probe(s.title), "match": probe(s.match), "training": probe(s.training), "run": probe(s.run),
         "shown": probe(s.shown), "hidden": probe(s.hidden), "reset": probe(s.reset), "bigNumber": probe(s.bigNumber),
         "preview": probe(s.preview), "add": probe(s.add), "hide": probe(s.hide), "needsKicks": probe(s.needsKicks),
         "turnOn": probe(s.turnOn), "info": probe(s.info), "kicksInfo": probe(s.kicksInfo), "timeLeft": probe(s.timeLeft),
         "distanceLeft": probe(s.distanceLeft), "caloriesLeft": probe(s.caloriesLeft), "perKilometer": probe(s.perKilometer), "zone": probe(s.zone),
         "periodClock": probe(s.periodClock), "periodClockCaption": probe(s.periodClockCaption), "totalTime": probe(s.totalTime), "totalTimeCaption": probe(s.totalTimeCaption),
         "distance": probe(s.distance), "distanceCaption": probe(s.distanceCaption), "heartRate": probe(s.heartRate), "heartRateCaption": probe(s.heartRateCaption),
         "speed": probe(s.speed), "speedCaption": probe(s.speedCaption), "fastestSprint": probe(s.fastestSprint), "fastestSprintCaption": probe(s.fastestSprintCaption),
         "topSpeed": probe(s.topSpeed), "topSpeedCaption": probe(s.topSpeedCaption), "sprints": probe(s.sprints), "sprintsCaption": probe(s.sprintsCaption),
         "accelerations": probe(s.accelerations), "accelerationsCaption": probe(s.accelerationsCaption), "kicks": probe(s.kicks), "kicksCaption": probe(s.kicksCaption),
         "averagePace": probe(s.averagePace), "averagePaceCaption": probe(s.averagePaceCaption), "averageSpeed": probe(s.averageSpeed), "averageSpeedCaption": probe(s.averageSpeedCaption),
         "pace": probe(s.pace), "paceCaption": probe(s.paceCaption), "calories": probe(s.calories), "caloriesCaption": probe(s.caloriesCaption)]
    }

    static func fields(of s: WatchStartStrings) -> [String: [String]] {
        ["today": probe(s.today), "allWorkouts": probe(s.allWorkouts), "openPhoneOnce": probe(s.openPhoneOnce),
         "restDay": probe(s.restDay), "doneToday": probe(s.doneToday), "startAnyway": probe(s.startAnyway), "match": probe(s.match),
         "change": probe(s.change)]
    }

    static func fields(of s: SavedSummaryStrings) -> [String: [String]] {
        ["sprints": probe(s.sprints), "topSpeed": probe(s.topSpeed), "time": probe(s.time), "heartRate": probe(s.heartRate),
         "pace": probe(s.pace), "blocks": probe(s.blocks), "effort": probe(s.effort), "fastestYet": probe(s.fastestYet),
         "longestSprintYet": probe(s.longestSprintYet)]
    }

    static func fields(of s: PlusStrings) -> [String: [String]] {
        ["headline": probe(s.headline), "title": PlusFeature.allCases.map(s.title), "line": PlusFeature.allCases.map(s.line),
         "staysFree": probe(s.staysFree), "year": probe(s.year), "month": probe(s.month), "freeMonth": probe(s.freeMonth),
         "renews": probe(s.renews), "enterCode": probe(s.enterCode), "restore": probe(s.restore), "nothingToRestore": probe(s.nothingToRestore),
         "manage": probe(s.manage), "terms": probe(s.terms), "privacy": probe(s.privacy), "unavailable": probe(s.unavailable),
         "tryAgain": probe(s.tryAgain), "pending": probe(s.pending), "failed": probe(s.failed), "active": probe(s.active),
         "early": probe(s.early), "partOfPlus": probe(s.partOfPlus), "see": probe(s.see), "close": probe(s.close)]
    }

    static func fields(of s: MeStrings) -> [String: [String]] {
        ["badges": probe(s.badges), "friends": probe(s.friends), "cardStays": probe(s.cardStays),
         "choiceStays": probe(s.choiceStays), "pitchSends": probe(s.pitchSends), "kickFile": probe(s.kickFile),
         "repStays": probe(s.repStays), "bodyPrivacy": probe(s.bodyPrivacy), "nutritionPrivacy": probe(s.nutritionPrivacy),
         "painPrivacy": probe(s.painPrivacy), "notMedical": probe(s.notMedical), "ageFormula": probe(s.ageFormula)]
    }

    static func fields(of s: KickStrings) -> [String: [String]] {
        ["title": probe(s.title), "autoTitle": probe(s.autoTitle), "autoText": probe(s.autoText),
         "chooseFolder": probe(s.chooseFolder), "chooseAgain": probe(s.chooseAgain), "autoOff": probe(s.autoOff),
         "autoOffNote": probe(s.autoOffNote), "autoCounts": probe(s.autoCounts), "autoLast": probe(s.autoLast),
         "autoFailed": probe(s.autoFailed), "shortPass": probe(s.shortPass), "longPass": probe(s.longPass), "shot": probe(s.shot),
         "noKicks": probe(s.noKicks), "minutes": probe(s.minutes), "hint": probe(s.hint), "getReady": probe(s.getReady),
         "stop": probe(s.stop), "howMany": probe(s.howMany), "save": probe(s.save), "discard": probe(s.discard),
         "saved": probe(s.saved), "failed": probe(s.failed), "settingsFooter": probe(s.settingsFooter),
         "shareNote": probe(s.shareNote), "found": probe(s.found), "yourCount": probe(s.yourCount), "estimate": probe(s.estimate),
         "estimateNote": probe(s.estimateNote), "noticeTitle": probe(s.noticeTitle), "noticeText": probe(s.noticeText), "settingsFooterInStore": probe(s.settingsFooterInStore),
         "turnOff": probe(s.turnOff), "shareAll": probe(s.shareAll), "shareCounts": probe(s.shareCounts),
         "nothingToShare": probe(s.nothingToShare)]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: MyRunStrings) -> [String: [String]] {
        [
            "run": probe(s.run),
            "quickGoals": probe(s.quickGoals),
            "openGoal": probe(s.openGoal),
            "openHint": probe(s.openHint),
            "time": probe(s.time),
            "distance": probe(s.distance),
            "calories": probe(s.calories),
            "pacer": probe(s.pacer),
            "pacerHint": probe(s.pacerHint),
            "myRuns": probe(s.myRuns),
            "noRuns": probe(s.noRuns),
            "newRun": probe(s.newRun),
            "editRun": probe(s.editRun),
            "name": probe(s.name),
            "start": probe(s.start),
            "save": probe(s.save),
            "cancel": probe(s.cancel),
            "saveToMyRuns": probe(s.saveToMyRuns),
            "savedToMyRuns": probe(s.savedToMyRuns),
            "full": probe(s.full),
            "runAgain": probe(s.runAgain),
            "rename": probe(s.rename),
            "duplicate": probe(s.duplicate),
            "delete": probe(s.delete),
            "deleteQuestion": probe(s.deleteQuestion),
            "deleteNote": probe(s.deleteNote),
            "copyName": probe(s.copyName),
            "work": probe(s.work),
            "recovery": probe(s.recovery),
            "warmUp": probe(s.warmUp),
            "coolDown": probe(s.coolDown),
            "repeats": probe(s.repeats),
            "addStep": probe(s.addStep),
            "addBlock": probe(s.addBlock),
            "removeBlock": probe(s.removeBlock),
            "duplicateStep": probe(s.duplicateStep),
            "removeStep": probe(s.removeStep),
            "moveUp": probe(s.moveUp),
            "moveDown": probe(s.moveDown),
            "stepType": probe(s.stepType),
            "endsBy": probe(s.endsBy),
            "endTap": probe(s.endTap),
            "target": probe(s.target),
            "noTarget": probe(s.noTarget),
            "paceTarget": probe(s.paceTarget),
            "heartTarget": probe(s.heartTarget),
            "fastest": probe(s.fastest),
            "slowest": probe(s.slowest),
            "from": probe(s.from),
            "to": probe(s.to),
            "inTime": probe(s.inTime),
            "estimate": probe(s.estimate),
            "openLength": probe(s.openLength),
            "plusOpen": probe(s.plusOpen),
            "totalLabel": probe(s.totalLabel),
            "next": probe(s.next),
            "goalReached": probe(s.goalReached),
            "runDone": probe(s.runDone),
            "keepRunning": probe(s.keepRunning),
            "halfway": probe(s.halfway),
            "kmSplit": probe(s.kmSplit),
            "ahead": probe(s.ahead),
            "behind": probe(s.behind),
            "onPace": probe(s.onPace),
            "noCalories": probe(s.noCalories),
            "kcalNote": probe(s.kcalNote),
            "nowShort": probe(s.nowShort),
            "avgShort": probe(s.avgShort),
            "splits": probe(s.splits),
            "kilometer": probe(s.kilometer),
            "lastSetting": probe(s.lastSetting),
            "sentToWatch": probe(s.sentToWatch),
            "cardSubtitle": probe(s.cardSubtitle),
            "intervals": probe(s.intervals),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: SessionViewStrings) -> [String: [String]] {
        [
            "monthMatches": probe(s.monthMatches),
            "monthTrainings": probe(s.monthTrainings),
            "monthRuns": probe(s.monthRuns),
            "monthGym": probe(s.monthGym),
            "monthOther": probe(s.monthOther),
            "firstMatch": probe(s.firstMatch),
            "howToRecord": probe(s.howToRecord),
            "tapSprint": probe(s.tapSprint),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: TodayFloorStrings) -> [String: [String]] {
        ["now": [s.now], "state": [s.state], "later": [s.later], "plan": [s.plan], "done": [s.done]]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: OnboardingStrings) -> [String: [String]] {
        [
            "healthTitle": probe(s.healthTitle),
            "healthSee": probe(s.healthSee),
            "example": probe(s.example),
            "restingHeartRate": probe(s.restingHeartRate),
            "changeLater": probe(s.changeLater),
            "birthTitle": probe(s.birthTitle),
            "zonesPicture": probe(s.zonesPicture),
            "clubLine": probe(s.clubLine),
            "matchDay": probe(s.matchDay),
            "recoveryDay": probe(s.recoveryDay),
            "hardDay": probe(s.hardDay),
            "watchPicture": probe(s.watchPicture),
            "sleepCardHealth": probe(s.sleepCardHealth),
            "choose": probe(s.choose),
        ]
    }
}

extension LocalizationAuditTests {
    static func fields(of s: FigureMuscleStrings) -> [String: [String]] {
        ["working": [s.working], "helping": [s.helping], "names": s.names]
    }

    static func fields(of s: UndoStrings) -> [String: [String]] {
        [
            "undo": probe(s.undo),
            "matchDeleted": probe(s.matchDeleted),
            "trainingDeleted": probe(s.trainingDeleted),
            "pitchDeleted": probe(s.pitchDeleted),
            "runDeleted": probe(s.runDeleted),
            "testDeleted": probe(s.testDeleted),
            "planRemoved": probe(s.planRemoved),
            "photoRemoved": probe(s.photoRemoved),
            "exerciseRemoved": probe(s.exerciseRemoved),
            "stepRemoved": probe(s.stepRemoved),
            "blockRemoved": probe(s.blockRemoved),
        ]
    }
}
