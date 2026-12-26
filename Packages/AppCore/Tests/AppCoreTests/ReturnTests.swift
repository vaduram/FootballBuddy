@testable import AppCore
import Foundation
import Testing

/// Package D4a: "Welcome back", the Returns badge, one challenge swap a month and the season goal.
extension AchievementsTests {
    /// 1 September 2026 plus `offset` days, in the evening.
    func atDay(_ offset: Int, hour: Int = 18) -> Date {
        prague.date(byAdding: .day, value: offset, to: date(2026, 9, 1, hour: hour))!
    }

    func dayNumber(_ offset: Int) -> Int { Days.day(atDay(offset), prague) }

    func welcome(_ offsets: [Int], today: Int, closed: Int? = nil) -> Int? {
        Returns.welcomeBack(sessions: offsets.map { atDay($0) }, today: atDay(today, hour: 8), closed: closed, calendar: prague)
    }

    // MARK: Welcome back

    @Test func aReturnIsASessionAfterFourteenOrMoreDaysWithoutOne() {
        #expect(Returns.gapDays == 14)
        // Days 1 to 13 without a session: 13 days. A match every second weekend is not a return.
        #expect(Returns.days(sessionDays: [0, 14].map(dayNumber)).isEmpty)
        #expect(Returns.days(sessionDays: [0, 14, 28, 42].map(dayNumber)).isEmpty)
        #expect(Returns.days(sessionDays: [0, 15].map(dayNumber)) == [dayNumber(15)])
        #expect(welcome([0, 14], today: 14) == nil)
        #expect(welcome([0, 15], today: 15) == dayNumber(15))
    }

    @Test func theFirstSessionEverIsNotAReturn() {
        #expect(welcome([30], today: 30) == nil)
        #expect(Returns.days(sessionDays: []).isEmpty)
        #expect(welcome([], today: 30) == nil)
    }

    @Test func theCardShowsOnTheDayOfTheReturnAndTheNextOne() {
        #expect(welcome([0, 20], today: 20) == dayNumber(20))
        #expect(welcome([0, 20], today: 21) == dayNumber(20))
        #expect(welcome([0, 20], today: 22) == nil)
        // Sessions that day or the day after do not make a new return, and do not hide the card.
        #expect(welcome([0, 20, 21], today: 21) == dayNumber(20))
        // Two sessions the same day count once.
        #expect(Returns.days(sessionDays: [0, 20, 20].map(dayNumber)) == [dayNumber(20)])
    }

    @Test func aClosedCardStaysClosedAndALaterReturnShowsAgain() {
        #expect(welcome([0, 20], today: 20, closed: dayNumber(20)) == nil)
        #expect(welcome([0, 20], today: 21, closed: dayNumber(20)) == nil)
        // Two returns in a row: closing the first one does not close the second.
        let sessions = [0, 20, 21, 50]
        #expect(Returns.days(sessionDays: sessions.map(dayNumber)) == [dayNumber(20), dayNumber(50)])
        #expect(welcome(sessions, today: 50, closed: dayNumber(20)) == dayNumber(50))
        #expect(welcome(sessions, today: 50, closed: dayNumber(50)) == nil)
    }

    @Test func sessionsAfterTodayAreIgnored() {
        #expect(welcome([0, 20], today: 10) == nil)
    }

    // MARK: Returns badge

    func returnsInput(_ offsets: [Int], today: Int, saved: [String: Date]? = [:], ledger: AchievementLedger? = AchievementLedger())
        -> AchievementInput {
        AchievementInput(today: atDay(today, hour: 20), sessions: offsets.map { session(atDay($0)) }, saved: saved, ledger: ledger)
    }

    @Test func returnsBeforeThisVersionCountWithoutACelebration() throws {
        // Two past breaks (days 15 and 40), the last session long ago.
        let report = evaluate(returnsInput([0, 15, 40, 41], today: 100))
        let badge = try #require(report.achievement(.returns))
        #expect(badge.isEarned && badge.count == 2)
        #expect(badge.earnedOn == Days.date(dayNumber(15), prague))
        #expect(!report.fresh.contains { $0.kind == .returns })
        #expect(text(badge, .en) == "Counted so far: 2")
    }

    @Test func aNewReturnRaisesTheNumberAndIsNotCelebratedASecondTime() throws {
        // The first return is celebrated on the day.
        let first = evaluate(returnsInput([0, 20], today: 20))
        #expect(first.fresh.contains { $0.kind == .returns })
        #expect(first.achievement(.returns)?.count == 1)
        // The next return, 60 days later: the number goes up, no toast for the badge.
        let second = evaluate(returnsInput([0, 20, 80], today: 80, saved: first.saved, ledger: first.ledger))
        let badge = try #require(second.achievement(.returns))
        #expect(badge.count == 2)
        #expect(!second.fresh.contains { $0.kind == .returns })
        #expect(badge.earnedOn == first.achievement(.returns)?.earnedOn)
    }

    @Test func theBadgeIsNotShownBeforeTheFirstReturnAndHasNoLevels() {
        let report = evaluate(returnsInput([0, 5, 10], today: 11))
        #expect(report.achievement(.returns) == nil)
        #expect(!report.ledger.counted.keys.contains(AchievementLedger.returnsKey))
        #expect(AchievementKind.returns.target == 1)
        #expect(report.ladders.allSatisfy { $0.kind.rawValue != "returns" })
    }

    @Test func theCountSurvivesATrimmedHistoryAndABackup() throws {
        let first = evaluate(returnsInput([0, 20, 60, 100], today: 100))
        #expect(first.achievement(.returns)?.count == 3)
        // Only the last session is left.
        let trimmed = evaluate(returnsInput([100], today: 140, saved: first.saved, ledger: first.ledger))
        #expect(trimmed.achievement(.returns)?.count == 3)
        // The ledger travels through JSON and through the backup merge.
        let data = try JSONEncoder().encode(first.ledger)
        let decoded = try JSONDecoder().decode(AchievementLedger.self, from: data)
        #expect(decoded == first.ledger)
        let merged = try #require(AchievementLedger.merge(AchievementLedger(), first.ledger))
        #expect(Returns.count(merged) == 3)
    }

    @Test func aLedgerFromBeforeReturnsLoadsAndCountsFromTheHistory() throws {
        let old = try JSONDecoder().decode(AchievementLedger.self, from: Data(#"{"counted":{"checkIns":[1,5]},"challengeMonths":[]}"#.utf8))
        let report = evaluate(returnsInput([0, 20], today: 20, saved: [:], ledger: old))
        #expect(report.achievement(.returns)?.count == 1)
    }

    @Test func returnsAreWrittenInEveryLanguage() {
        for language in AppLanguage.allCases {
            let s = L10n.motivation(language)
            #expect(!s.title(.returns).isEmpty && !s.rule(.returns).isEmpty)
            let strings = ReturnStrings.strings(language)
            #expect(strings.returnsCount(7391).contains("7391"))
            let words = [strings.welcomeTitle, strings.welcomeBody, s.rule(.returns)].joined(separator: " ").lowercased()
            // Never a count of missed days, never a broken series, never health.
            for forbidden in ["missed", "broke", "injur", "pain", "zmeškal", "přerušen", "zranění", "verpasst", "blessure", "lesión",
                              "kontuzj"] {
                #expect(!words.contains(forbidden), "\(language): \(forbidden)")
            }
        }
    }

    // MARK: Swap

    func decemberInput() -> AchievementInput { richHistory(until: date(2026, 12, 3, hour: 12)) }

    @Test func aChallengeCanBeSwappedOnceAMonthForTheNextCandidate() throws {
        var input = decemberInput()
        input.saved = [:]
        let first = evaluate(input)
        input.ledger = first.ledger
        let kinds = first.challenges.challenges.map(\.kind)
        let offered = try #require(first.challenges.challenges.first { $0.swapTo != nil })
        let target = try #require(offered.swapTo)
        #expect(!kinds.contains(target))

        let swappedLedger = try #require(Achievements.swapChallenge(offered.kind, input: input, calendar: prague))
        let again = try #require(Achievements.swapChallenge(offered.kind, input: input, calendar: prague))
        #expect(swappedLedger == again, "the same history gives the same replacement")
        let month = try #require(swappedLedger.challengeMonths.first { $0.month == december })
        #expect(month.swappedFrom == offered.kind.rawValue)
        let after = Set(month.challenges.compactMap { ChallengeKind(rawValue: $0.kind) })
        #expect(after == Set(kinds).subtracting([offered.kind]).union([target]))
        #expect(month.challenges.count == kinds.count)

        // The new challenge counts from the start of the month; no second swap, and nothing offers one.
        input.ledger = swappedLedger
        let report = evaluate(input)
        #expect(report.challenges.challenges.allSatisfy { $0.swapTo == nil })
        for challenge in report.challenges.challenges {
            #expect(Achievements.swapChallenge(challenge.kind, input: input, calendar: prague) == nil)
        }
        #expect(!report.challenges.challenges.contains { $0.kind == offered.kind })
    }

    @Test func aSwappedMonthSurvivesEncodingAndAnOlderMonthStillLoads() throws {
        var input = decemberInput()
        input.saved = [:]
        let first = evaluate(input)
        input.ledger = first.ledger
        let kind = try #require(first.challenges.challenges.first { $0.swapTo != nil }?.kind)
        let ledger = try #require(Achievements.swapChallenge(kind, input: input, calendar: prague))
        let decoded = try JSONDecoder().decode(AchievementLedger.self, from: JSONEncoder().encode(ledger))
        #expect(decoded == ledger)
        #expect(decoded.challengeMonths.last?.swappedFrom == kind.rawValue)

        let old = try JSONDecoder().decode(
            ChallengeMonth.self, from: Data(#"{"month":24323,"challenges":[{"kind":"checkIns","target":12,"progress":3}]}"#.utf8))
        #expect(old.swappedFrom == nil)
        #expect(old.challenges.first?.basisDone == nil)
        // Merging a swapped month with the same month from a phone that has not swapped keeps the mark.
        var other = ledger
        other.challengeMonths[other.challengeMonths.count - 1].swappedFrom = nil
        let merged = try #require(AchievementLedger.merge(other, ledger))
        #expect(merged.challengeMonths.last?.swappedFrom == kind.rawValue)
    }

    @Test func aSwapPicksTheNextCandidateWhenTheFirstWouldBeDoneAtOnce() throws {
        // Twenty check-ins already this month: a check-in challenge would be done the moment it is swapped in.
        var input = AchievementInput(today: date(2026, 12, 20, hour: 12))
        input.wellness = (1...19).map { checkIn(date(2026, 12, $0)) }
        let data = AchievementData(input, calendar: prague)
        let month = ChallengeMonth(month: december, challenges: [ChallengeRecord(kind: "warmUpWeeks", target: 2)])
        let ranked = [
            MonthlyChallenges.Candidate(kind: .checkIns, target: 8, need: 1, basisDone: 1, basisOf: 56),
            MonthlyChallenges.Candidate(kind: .mobility, target: 4, need: 0.5, basisDone: 1, basisOf: 56),
        ]
        let next = try #require(MonthlyChallenges.replacement(for: .warmUpWeeks, in: month, ranked: ranked, data))
        #expect(next.kind == .mobility)
        // Nothing left: not offered.
        #expect(MonthlyChallenges.replacement(for: .warmUpWeeks, in: month, ranked: [ranked[0]], data) == nil)
        // The challenge being swapped must not be a candidate itself.
        let same = [MonthlyChallenges.Candidate(kind: .warmUpWeeks, target: 2, need: 1, basisDone: 0, basisOf: 8)]
        #expect(MonthlyChallenges.replacement(for: .warmUpWeeks, in: month, ranked: same, data) == nil)
    }

    @Test func aNewcomerWithOnlyTwoCandidatesIsNotOfferedASwap() {
        let report = evaluate(AchievementInput(today: date(2026, 12, 10, hour: 12)))
        #expect(Set(report.challenges.challenges.map(\.kind)) == [.checkIns, .warmUpWeeks])
        #expect(report.challenges.challenges.allSatisfy { $0.swapTo == nil })
    }

    @Test func aDoneChallengeIsNotSwapped() throws {
        var input = decemberInput()
        input.saved = [:]
        let first = evaluate(input)
        var ledger = first.ledger
        let index = ledger.challengeMonths.count - 1
        ledger.challengeMonths[index].challenges[0].completedOn = date(2026, 12, 2)
        input.ledger = ledger
        let done = try #require(ChallengeKind(rawValue: ledger.challengeMonths[index].challenges[0].kind))
        #expect(Achievements.swapChallenge(done, input: input, calendar: prague) == nil)
    }

    @Test func everyChallengeSaysWhyItWasChosenFromThePlayersOwnNumbers() throws {
        var input = decemberInput()
        input.saved = [:]
        let report = evaluate(input)
        for challenge in report.challenges.challenges {
            let line = try #require(challenge.whyLine(ReturnStrings.strings(.en)))
            #expect(line.hasPrefix("Why this one: in the 8 weeks before this month, "), "\(line)")
            #expect(line.contains(" of "), "\(line)")
            #expect(challenge.basisOf ?? 0 > 0)
        }
        // The numbers are kept with the record, so a later trim of the data does not change the line.
        let later = evaluate(AchievementInput(today: date(2026, 12, 28, hour: 12), saved: report.saved, ledger: report.ledger))
        #expect(later.challenges.challenges.map { $0.whyLine(ReturnStrings.strings(.en)) }
            == report.challenges.challenges.map { $0.whyLine(ReturnStrings.strings(.en)) })
    }

    @Test func noNewChallengeKindAndNoPointsAreAdded() {
        #expect(ChallengeKind.allCases.count == 9)
        #expect(ChallengeKind.allCases.allSatisfy { $0.unit != .kilometres })
    }
}

/// The season goal.
struct SeasonGoalTests {
    let prague: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Prague")!
        return c
    }()

    func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        prague.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    @Test func aSeasonHasTwoHalvesOfSixMonths() {
        let autumn = 2026 * 12 + 6
        #expect(SeasonGoals.half(containing: date(2026, 7, 1), calendar: prague) == autumn)
        #expect(SeasonGoals.half(containing: date(2026, 12, 31), calendar: prague) == autumn)
        #expect(SeasonGoals.half(containing: date(2027, 1, 1), calendar: prague) == autumn + 6)
        #expect(SeasonGoals.half(containing: date(2027, 6, 30), calendar: prague) == autumn + 6)
        #expect(SeasonGoals.half(containing: date(2027, 7, 1), calendar: prague) == autumn + 12)
        let season = Season.containing(date(2026, 11, 10), calendar: prague)
        #expect(SeasonGoals.halves(of: season, calendar: prague) == [autumn, autumn + 6])
    }

    @Test func aGoalIsShortTrimmedAndEmptyRemovesIt() {
        var goals: [SeasonGoal] = []
        SeasonGoals.set(&goals, half: 100, text: "  Two trainings a week \n")
        #expect(SeasonGoals.text(goals, half: 100) == "Two trainings a week")
        SeasonGoals.set(&goals, half: 106, text: String(repeating: "a", count: 200))
        #expect(SeasonGoals.text(goals, half: 106)?.count == SeasonGoals.limit)
        SeasonGoals.set(&goals, half: 100, text: "   ")
        #expect(SeasonGoals.text(goals, half: 100) == nil)
        #expect(goals.count == 1, "the other half-season stays")
    }

    @Test func theOldGoalStaysInThePastSeason() {
        var goals: [SeasonGoal] = []
        SeasonGoals.set(&goals, half: 100, text: "Warm up before every match")
        SeasonGoals.set(&goals, half: 106, text: "Two trainings a week")
        #expect(SeasonGoals.text(goals, half: 100) == "Warm up before every match")
        #expect(goals.map(\.half) == [100, 106])
    }

    @Test func aCountedGoalIsWordedInTheLanguageAndSurvivesStorage() throws {
        let goal = WeeklyGoal(kind: .trainings, perWeek: 2)
        var settings = AppSettings()
        SeasonGoals.set(&settings.seasonGoals, half: 100, text: "2 trainings a week", weekly: goal)
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(SeasonGoals.weekly(decoded.seasonGoals, half: 100) == goal)
        #expect(SeasonGoals.text(decoded.seasonGoals, half: 100, language: .cs) == "2 tréninky týdně")

        let unknown = try JSONDecoder().decode(AppSettings.self, from: Data(
            #"{"seasonGoals":[{"half":100,"text":"Line","weekly":{"kind":"runs","perWeek":2}}]}"#.utf8))
        #expect(unknown.seasonGoals == [SeasonGoal(half: 100, text: "Line")])
    }

    @Test func aCountedGoalCountsItsKindWeekByWeekFromTheFirstRecording() {
        let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)
        func day(_ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 18))!
        }
        let half = 2026 * 12 + 6
        let goal = WeeklyGoal(kind: .trainings, perWeek: 2)
        let sessions: [(kind: SessionKind, date: Date)] = [
            (.training, day(9, 1)), (.training, day(9, 3)), (.match, day(9, 5)), (.training, day(9, 15)),
        ]
        let weeks = SeasonGoals.weeks(goal, half: half, sessions: sessions, now: day(9, 17), calendar: calendar)
        #expect(weeks.map(\.done) == [2, 0, 1])
        #expect(weeks.map(\.isCurrent) == [false, false, true])
        let later = SeasonGoals.weeks(goal, half: half, sessions: sessions, now: day(12, 20), calendar: calendar)
        #expect(later.count == SeasonGoals.weekLimit)
        #expect(SeasonGoals.weeks(goal, half: half, sessions: [], now: day(9, 17), calendar: calendar).map(\.done) == [0])
        #expect(SeasonGoals.weeks(goal, half: half + 6, sessions: sessions, now: day(9, 17), calendar: calendar).isEmpty)
    }

    @Test func goalsGoThroughStorageAndOldSettingsStillLoad() throws {
        var settings = AppSettings()
        SeasonGoals.set(&settings.seasonGoals, half: 100, text: "Two trainings a week")
        settings.welcomeBackClosed = 20_000
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(decoded.seasonGoals == settings.seasonGoals)
        #expect(decoded.welcomeBackClosed == 20_000)

        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))
        #expect(old.seasonGoals.isEmpty && old.welcomeBackClosed == nil)
        let broken = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"seasonGoals":"x","welcomeBackClosed":"y"}"#.utf8))
        #expect(broken.seasonGoals.isEmpty && broken.welcomeBackClosed == nil)
        let long = String(repeating: "b", count: 300)
        let edited = try JSONDecoder().decode(
            AppSettings.self, from: Data(#"{"seasonGoals":[{"half":5,"text":"\#(long)"},{"half":6,"text":"  "}]}"#.utf8))
        #expect(edited.seasonGoals.count == 1 && edited.seasonGoals[0].text.count == SeasonGoals.limit)
    }

    @Test func deleteAllDataClearsTheGoalsAndTheClosedCard() {
        var settings = AppSettings()
        SeasonGoals.set(&settings.seasonGoals, half: 100, text: "Two trainings a week")
        settings.welcomeBackClosed = 5
        settings.clearSeasonGoals()
        settings.clearWelcomeBack()
        #expect(settings.seasonGoals.isEmpty && settings.welcomeBackClosed == nil)
    }

    @Test func aBackupCarriesTheGoalsWhicheverSettingsAreKept() {
        var phone = AppSettings()
        SeasonGoals.set(&phone.seasonGoals, half: 100, text: "On the phone")
        var other = AppSettings()
        SeasonGoals.set(&other.seasonGoals, half: 100, text: "In the backup")
        SeasonGoals.set(&other.seasonGoals, half: 106, text: "Only in the backup")
        let backup = BackupContents(createdAt: Date(), appVersion: "1", settings: other)
        let kept = BackupMerge.merge(backup, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [], fixtures: [],
                                     warmUps: [], settingsChoice: .keepCurrent)
        #expect(SeasonGoals.text(kept.settings.seasonGoals, half: 100) == "On the phone")
        #expect(SeasonGoals.text(kept.settings.seasonGoals, half: 106) == "Only in the backup")
        let replaced = BackupMerge.merge(backup, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [], fixtures: [],
                                         warmUps: [], settingsChoice: .replace)
        #expect(SeasonGoals.text(replaced.settings.seasonGoals, half: 100) == "In the backup")
        #expect(replaced.settings.seasonGoals.count == 2)
    }

    @Test func theGoalIsInNoExportThatLeavesTheDevice() throws {
        let marker = "qzgoalmarkerqz"
        var settings = AppSettings()
        settings.club = "TJ Test"
        SeasonGoals.set(&settings.seasonGoals, half: 100, text: marker)
        let profile = PlayerShareProfile(handle: "#Test").updated(from: settings)
        let week = SharedWeekStats(playerID: profile.id, weekStart: Date(), minutes: 90, distanceMeters: 8000, highSpeedMeters: 300,
                                   sprints: 4, topSpeed: 8, accelerations: 20, sessions: 2, matches: 1)
        let encoder = JSONEncoder()
        for payload in [try encoder.encode(profile), try encoder.encode(week)] {
            #expect(!String(decoding: payload, as: UTF8.self).contains(marker))
        }
        // The player's own backup carries the settings, so it carries the goal.
        #expect(String(decoding: try encoder.encode(settings), as: UTF8.self).contains(marker))
    }

    @Test func goalTextsAreWrittenInEveryLanguageWithoutAStudyOrANumber() {
        for language in AppLanguage.allCases {
            let s = ReturnStrings.strings(language)
            for text in [s.goalTitle, s.goalHint, s.goalPlaceholder, s.goalOffer, s.goalSave, s.goalEdit, s.goalPrivacy, s.goalEarlier] {
                #expect(!text.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            #expect(!s.goalHint.contains { $0.isNumber }, "the hint quotes no number: \(language)")
            #expect(s.goalHalf(1, "2026/27").contains("2026/27") && s.goalHalf(2, "2026/27").contains("2026/27"))
            #expect(s.goalHalf(1, "x") != s.goalHalf(2, "x"))
            #expect(s.reviewGoal("qxa").contains("qxa"))
            #expect(s.swapConfirmTitle("qxa").contains("qxa"))
            for kind in ChallengeKind.allCases {
                let line = s.whyChallenge(kind, 7391, 8462)
                #expect(line.contains("7391") && line.contains("8462"), "\(language) \(kind)")
            }
        }
    }
}

extension LocalizationAuditTests {
    static func fields(of s: ReturnStrings) -> [String: [String]] {
        [
            "welcomeTitle": [s.welcomeTitle],
            "welcomeBody": [s.welcomeBody],
            "welcomeClose": [s.welcomeClose],
            "returnsCount": [s.returnsCount(Probe.ints[0])],
            "swapAction": [s.swapAction],
            "swapConfirmTitle": [s.swapConfirmTitle(Probe.texts[0])],
            "swapConfirmMessage": [s.swapConfirmMessage],
            "swapConfirm": [s.swapConfirm],
            "whyChallenge": ChallengeKind.allCases.map { s.whyChallenge($0, Probe.ints[0], Probe.ints[1]) },
            "whyFresh": [s.whyFresh],
            "goalTitle": [s.goalTitle],
            "goalHint": [s.goalHint],
            "goalPlaceholder": [s.goalPlaceholder],
            "goalOffer": [s.goalOffer],
            "goalSave": [s.goalSave],
            "goalEdit": [s.goalEdit],
            "goalPrivacy": [s.goalPrivacy],
            "goalHalf": [s.goalHalf(1, Probe.texts[0]), s.goalHalf(2, Probe.texts[0])],
            "goalEarlier": [s.goalEarlier],
            "reviewGoal": [s.reviewGoal(Probe.texts[0])],
            "goalCounted": [s.goalCounted],
            "goalCountedTitle": WeeklyGoal.Kind.allCases.map { s.goalCountedTitle($0, Probe.ints[0]) },
            "goalCountedNote": [s.goalCountedNote],
            "goalWeeksMet": [s.goalWeeksMet(Probe.ints[0], Probe.ints[1])],
            "goalThisWeek": [s.goalThisWeek(Probe.ints[0], Probe.ints[1])],
            "goalWeekSpoken": [s.goalWeekSpoken(Probe.texts[0], Probe.ints[0], Probe.ints[1])],
        ]
    }
}
