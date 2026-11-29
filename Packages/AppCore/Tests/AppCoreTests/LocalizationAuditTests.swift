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
        Table(name: "Strings", fields: { fields(of: L10n.strings($0)) }, instance: { L10n.strings($0) }),
        Table(name: "InsightStrings", fields: { fields(of: L10n.insights($0)) }, instance: { L10n.insights($0) }),
        Table(name: "ScheduleStrings", fields: { fields(of: L10n.schedule($0)) }, instance: { L10n.schedule($0) }),
        Table(name: "CommunityStrings", fields: { fields(of: L10n.communityStrings($0)) }, instance: { L10n.communityStrings($0) }),
        Table(name: "WidgetStrings", fields: { fields(of: WidgetStrings.strings($0)) }, instance: { WidgetStrings.strings($0) }),
        Table(name: "SeasonStrings", fields: { fields(of: SeasonStrings.strings($0)) }, instance: { SeasonStrings.strings($0) }),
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
        ("InsightStrings", "ciLearning"), ("InsightStrings", "slLearning"), ("InsightStrings", "hvLearning"),
        ("InsightStrings", "ldTipLearning"), ("InsightStrings", "hvTipRegular"),
        ("CommunityStrings", "scopePosition"), ("SeasonStrings", "fewMatches"),
    ]

    /// Words that do not change with the count in that language ("2×", "2 fois", Czech "měření").
    static let invariant: Set<String> = [
        "hvTipRegular en", "hvTipRegular de", "hvTipRegular fr", "hvTipRegular cs", "hvLearning cs",
        "scopePosition cs", "scopePosition pl",
    ]

    /// The text for `n` with the number itself blanked, so only the words are compared.
    static func words(_ table: String, _ field: String, _ language: AppLanguage, _ n: Int) -> String {
        let fields = tables.first { $0.name == table }!.fields(language)
        let index = 1 + Probe.counts.firstIndex(of: n)!
        return fields[field]![index].replacingOccurrences(of: "\(n)", with: "#")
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

    @Test func pluralRules() {
        let czech = [1, 2, 4, 5, 12, 22, 104].map { czechPlural($0, one: "one", few: "few", many: "many") }
        let polish = [1, 2, 4, 5, 12, 22, 112, 104].map { slavicPlural($0, one: "one", few: "few", many: "many") }
        let other = [0, 1, 2].map { simplePlural($0, "one", "other") }
        #expect(czech == ["one", "few", "few", "many", "many", "many", "many"])
        #expect(polish == ["one", "few", "few", "many", "many", "few", "many", "few"])
        #expect(other == ["other", "one", "other"])
    }
}

/// Arguments the closures get; numbers and names nobody writes by accident.
enum Probe {
    static let ints = [7391, 8462, 9573, 6284]
    static let texts = ["qxa", "qxb", "qxc", "qxd"]
    /// Counts that pick every plural form in the six languages.
    static let counts = [0, 1, 2, 5, 22]
}

private let (i1, i2, i3, i4) = (Probe.ints[0], Probe.ints[1], Probe.ints[2], Probe.ints[3])
private let (s1, s2, s3) = (Probe.texts[0], Probe.texts[1], Probe.texts[2])

private func probe(_ v: String) -> [String] { [v] }
private func probe(_ f: (Int) -> String) -> [String] { [f(i1)] + Probe.counts.map(f) }
private func probe(_ f: (String) -> String) -> [String] { [f(s1)] }
private func probe(_ f: (String?) -> String) -> [String] { [f(s1), f(nil)] }
private func probe(_ f: (Int, Int) -> String) -> [String] { [f(i1, i2), f(1, 4), f(2, 4), f(5, 22)] }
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
private func probe(_ v: [ActivityKind: String]) -> [String] { ActivityKind.allCases.map { v[$0] ?? "" } }
private func probe(_ v: [String: String]) -> [String] { v.keys.sorted().map { v[$0] ?? "" } }
private func probe(_ v: [[String]]) -> [String] { v.flatMap { $0 } }
/// LocalizationTests.everyLanguageExplainsTheSameMetrics covers the metric guide.
private func probe(_ f: () -> [MetricExplanation]) -> [String] { ["metrics"] }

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
            "ldMeaningAbove": probe(s.ldMeaningAbove),
            "ldMeaningUsual": probe(s.ldMeaningUsual),
            "ldMeaningBelow": probe(s.ldMeaningBelow),
            "ldCongested": probe(s.ldCongested),
            "ldTipEffort": probe(s.ldTipEffort),
            "ldTipLearning": probe(s.ldTipLearning),
            "ldPatternMatchShare": probe(s.ldPatternMatchShare),
            "daHeadline": probe(s.daHeadline),
            "daTipWarmUp": probe(s.daTipWarmUp),
            "wuHeadline": probe(s.wuHeadline),
            "wuMeaning": probe(s.wuMeaning),
            "wuGood": probe(s.wuGood),
            "wuTipNext": probe(s.wuTipNext),
            "wuTipReminder": probe(s.wuTipReminder),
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
            "noteDayOff": probe(s.noteDayOff),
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
            "followErrorYourself": probe(s.followErrorYourself),
            "followErrorAlreadyFollowing": probe(s.followErrorAlreadyFollowing),
            "followErrorAlreadyRequested": probe(s.followErrorAlreadyRequested),
            "followErrorNotAccepting": probe(s.followErrorNotAccepting),
            "followErrorNotFound": probe(s.followErrorNotFound),
        ]
    }

    static func fields(of s: WidgetStrings) -> [String: [String]] {
        [
            "readiness": probe(s.readiness),
            "levelReady": probe(s.levelReady),
            "levelGoEasier": probe(s.levelGoEasier),
            "levelEasyDay": probe(s.levelEasyDay),
            "levelLearning": probe(s.levelLearning),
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
        ]
    }

    static func fields(of s: SeasonStrings) -> [String: [String]] {
        [
            "noMatchYet": probe(s.noMatchYet),
            "fewMatches": probe(s.fewMatches),
            "trendPreviousSeason": probe(s.trendPreviousSeason),
            "trendFirstHalf": probe(s.trendFirstHalf),
            "versus": probe(s.versus),
        ]
    }

}
