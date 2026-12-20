@testable import AppCore
import Foundation
import Testing

struct AchievementsTests {
    let prague = Self.calendar("Europe/Prague")

    static func calendar(_ identifier: String) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: identifier)!
        return c
    }

    func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0, minute: Int = 0, in calendar: Calendar? = nil) -> Date {
        let c = calendar ?? prague
        return c.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    func session(_ start: Date, kind: SessionKind = .training, meters: Double = 6000,
                 topSpeed: Double = 7, sprint: Double = 20) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: start)
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 3600)]
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                       context: AnalysisContext(currentYear: 2026)))
        s.meters = meters
        s.topSpeed = topSpeed
        s.sustainedTopSpeed = topSpeed
        s.longestSprintMeters = sprint
        return s
    }

    func checkIn(_ day: Date) -> WellnessEntry {
        WellnessEntry(day: day, fatigue: 4, sleepQuality: 4, soreness: 4, stress: 4, mood: 4)
    }

    func evaluate(_ input: AchievementInput, calendar: Calendar? = nil) -> AchievementReport {
        Achievements.evaluate(input, calendar: calendar ?? prague)
    }

    func text(_ achievement: Achievement, _ language: AppLanguage) -> String {
        achievement.status(L10n.motivation(language), language: language) ?? ""
    }

    // MARK: Streaks

    @Test func checkInStreakSurvivesTheDaylightSavingChange() throws {
        // Prague leaves summer time on Sunday 25 October 2026: that day has 25 hours.
        let days = (22...28).map { prague.startOfDay(for: date(2026, 10, $0, hour: 9)) }
        let report = evaluate(AchievementInput(today: date(2026, 10, 28, hour: 20), wellness: days.map(checkIn), saved: [:]))

        let week = try #require(report.achievement(.checkIn7))
        let earned = try #require(week.earnedOn)
        #expect(earned == days[6])
        #expect(week.currentStreak == 7)
        let month = try #require(report.achievement(.checkIn4Weeks))
        #expect(!month.isEarned)
        #expect(text(month, .en) == "0 of 4 weeks")
    }

    @Test func todayWithoutACheckInDoesNotBreakTheStreakButAMissedDayDoes() throws {
        let days = (20...24).map { date(2026, 11, $0) }
        let fromToday = evaluate(AchievementInput(today: date(2026, 11, 25, hour: 7), wellness: days.map(checkIn)))
        let running = try #require(fromToday.achievement(.checkIn7))
        #expect(running.progress == 5)
        #expect(text(running, .en) == "5 of 7 days")

        let dayLater = evaluate(AchievementInput(today: date(2026, 11, 26, hour: 7), wellness: days.map(checkIn)))
        let broken = try #require(dayLater.achievement(.checkIn7))
        #expect(broken.progress == 0)
        #expect(broken.currentStreak == 0)
    }

    @Test func checkInsStampedBeforeAFlightKeepTheirDay() throws {
        // Four mornings at home in Prague, then three in New York; the phone now runs on New York time.
        let newYork = Self.calendar("America/New_York")
        let home = (1...4).map { prague.startOfDay(for: date(2026, 11, $0, hour: 9)) }
        let away = (5...7).map { newYork.startOfDay(for: date(2026, 11, $0, hour: 9, in: newYork)) }
        let report = evaluate(AchievementInput(today: date(2026, 11, 7, hour: 20, in: newYork),
                                               wellness: (home + away).map(checkIn)), calendar: newYork)

        let week = try #require(report.achievement(.checkIn7))
        #expect(week.isEarned)
        #expect(week.currentStreak == 7)
    }

    @Test func warmUpWeeksFollowTheLocalWeekNotUTC() throws {
        // Monday 00:30 in Prague is still Sunday in UTC. Weeks: 2 + 2 + 2 + 2 completions.
        let warmUps = [
            date(2026, 11, 3, hour: 18), date(2026, 11, 8, hour: 23),   // week of 2 Nov
            date(2026, 11, 9, hour: 0, minute: 30), date(2026, 11, 12, hour: 18), // week of 9 Nov
            date(2026, 11, 17, hour: 18), date(2026, 11, 19, hour: 18), // week of 16 Nov
            date(2026, 11, 24, hour: 18), date(2026, 11, 26, hour: 18), // week of 23 Nov
        ]
        let report = evaluate(AchievementInput(today: date(2026, 11, 27, hour: 12), warmUps: warmUps))
        let habit = try #require(report.achievement(.warmUp4))
        let earned = try #require(habit.earnedOn)
        #expect(earned == warmUps[7])
        #expect(habit.currentStreak == 4)

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let inUTC = evaluate(AchievementInput(today: date(2026, 11, 27, hour: 12), warmUps: warmUps), calendar: utc)
        let utcHabit = try #require(inUTC.achievement(.warmUp4))
        #expect(!utcHabit.isEarned)
    }

    @Test func aWeekWithOneWarmUpBreaksTheHabitStreak() throws {
        let warmUps = [
            date(2026, 11, 3, hour: 18), date(2026, 11, 5, hour: 18),
            date(2026, 11, 10, hour: 18),
            date(2026, 11, 17, hour: 18), date(2026, 11, 19, hour: 18),
            date(2026, 11, 24, hour: 18), date(2026, 11, 26, hour: 18),
        ]
        let report = evaluate(AchievementInput(today: date(2026, 11, 27, hour: 12), warmUps: warmUps))
        let habit = try #require(report.achievement(.warmUp4))
        #expect(!habit.isEarned)
        #expect(habit.progress == 2)
        #expect(text(habit, .en) == "2 of 4 weeks")
    }

    @Test func thisWeekStillOpenKeepsTheWeeklyStreak() throws {
        // A session every week for 12 weeks up to last week; nothing yet this week.
        let lastMonday = date(2026, 11, 16, hour: 18)
        let sessions = (0..<12).map { session(prague.date(byAdding: .weekOfYear, value: -$0, to: lastMonday)!) }
        let report = evaluate(AchievementInput(today: date(2026, 11, 25, hour: 12), sessions: sessions))

        let four = try #require(report.achievement(.activeWeeks4))
        let twelve = try #require(report.achievement(.activeWeeks12))
        let fourOn = try #require(four.earnedOn)
        let twelveOn = try #require(twelve.earnedOn)
        #expect(fourOn == sessions[8].startDate)
        #expect(twelveOn == lastMonday)
        #expect(twelve.currentStreak == 12)
    }

    @Test func oneShortNightRestartsTheSleepStreak() throws {
        let hours: [Double] = [7.5, 8, 7.2, 6.9, 7.1, 7.4, 8.1, 7.0, 7.3]
        let nights = hours.enumerated().map { SleepNight(day: date(2026, 11, 10 + $0.offset), asleepSeconds: $0.element * 3600) }
        let report = evaluate(AchievementInput(today: date(2026, 11, 18, hour: 10), sleep: nights))
        let sleep = try #require(report.achievement(.sleep7))
        #expect(!sleep.isEarned)
        #expect(sleep.progress == 5)
        #expect(text(sleep, .cs) == "5 ze 7 nocí")
    }

    // MARK: Milestones

    @Test func milestonesAreDatedByTheSessionThatReachedThem() throws {
        let start = date(2026, 9, 1, hour: 18)
        var sessions = (0..<12).map { session(prague.date(byAdding: .day, value: 3 * $0, to: start)!, meters: 9000) }
        sessions[4].kind = .match
        for order in TestOrders.of(sessions) {
            let report = evaluate(AchievementInput(
                today: date(2026, 11, 1, hour: 12), sessions: order.items,
                morningHRV: [DailyValue(day: date(2026, 10, 2), value: 4), DailyValue(day: date(2026, 9, 20), value: 4.1)],
                hasPitch: true
            ))

            let firstMatch = try #require(report.achievement(.firstMatch))
            let count = try #require(report.ladder(.sessions))
            let distance = try #require(report.ladder(.distance))
            let hrv = try #require(report.achievement(.firstHRV))
            let pitch = try #require(report.achievement(.firstPitch))
            #expect(firstMatch.earnedOn == sessions[4].startDate, "\(order.label)")
            #expect(count.level == 1, "\(order.label)")
            #expect(count.earnedOn == sessions[9].startDate, "\(order.label)")
            #expect(count.progressLine(L10n.motivation(.de)) == "12 von 25 Einheiten", "\(order.label)")
            // 9 km a session: the 6th session passes 50 km, the 12th reaches 108 km.
            #expect(distance.level == 2, "\(order.label)")
            #expect(report.saved["distance@50"] == sessions[5].startDate, "\(order.label)")
            #expect(distance.earnedOn == sessions[11].startDate, "\(order.label)")
            #expect(distance.progressLine(L10n.motivation(.pl)) == "108 z 250 km", "\(order.label)")
            #expect(hrv.earnedOn == date(2026, 9, 20), "\(order.label)")
            #expect(pitch.earnedOn == date(2026, 11, 1, hour: 12), "\(order.label)")
        }
    }

    // MARK: Saving and celebrating

    @Test func theFirstEvaluationSavesEverythingWithoutCelebrating() throws {
        let sessions = (0..<10).map { session(date(2026, 11, 1 + 2 * $0, hour: 18), kind: $0 == 0 ? .match : .training) }
        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), sessions: sessions, saved: nil))

        #expect(report.fresh.isEmpty && report.freshLevels.isEmpty && report.freshChallenges.isEmpty)
        #expect(report.saved["sessions@10"] == sessions[9].startDate)
        #expect(report.saved["firstMatch"] == sessions[0].startDate)
        #expect(!report.saved.keys.contains("sessions@25"))
    }

    @Test func aNewUnlockIsCelebratedOnce() throws {
        let sessions = (0..<10).map { session(date(2026, 11, 1 + 2 * $0, hour: 18)) }
        let before = evaluate(AchievementInput(today: date(2026, 11, 18, hour: 12), sessions: Array(sessions.prefix(9)), saved: nil))
        #expect(!before.saved.keys.contains("sessions@10"))

        let after = evaluate(AchievementInput(today: date(2026, 11, 19, hour: 12), sessions: sessions, saved: before.saved,
                                              ledger: before.ledger))
        #expect(after.freshLevels == [LevelUnlock(kind: .sessions, level: 1, date: sessions[9].startDate)])
        #expect(after.celebrations.last?.title(L10n.motivation(.en)) == "Sessions · Bronze")
        #expect(after.celebrations.last?.heading(L10n.motivation(.cs)) == "Nová úroveň")

        let again = evaluate(AchievementInput(today: date(2026, 11, 19, hour: 13), sessions: sessions, saved: after.saved,
                                              ledger: after.ledger))
        #expect(again.freshLevels.isEmpty)
        #expect(again.saved == after.saved)
    }

    @Test func backfilledHistoryUnlocksQuietlyWithItsOwnDate() throws {
        // A restored backup brings ten sessions from September into an app that already evaluated.
        let old = (0..<10).map { session(date(2026, 9, 1 + 2 * $0, hour: 18)) }
        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), sessions: old, saved: ["firstPitch": date(2026, 8, 1)],
                                               ledger: AchievementLedger()))

        #expect(report.fresh.isEmpty && report.freshLevels.isEmpty)
        #expect(report.saved["sessions@10"] == old[9].startDate)
        let ten = try #require(report.ladder(.sessions))
        #expect(ten.earnedOn == old[9].startDate)
        #expect(report.saved["firstPitch"] == date(2026, 8, 1))
    }

    @Test func unlocksStayWhenTheirDataHasBeenTrimmed() throws {
        // Check-ins older than a year and Health sleep beyond 60 days are gone; the badge is not.
        let earned = date(2025, 6, 30)
        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), saved: ["checkIn4Weeks": earned]))
        let month = try #require(report.achievement(.checkIn4Weeks))
        #expect(month.earnedOn == earned)
        #expect(report.saved["checkIn4Weeks"] == earned)
        #expect(report.fresh.isEmpty)
    }

    // MARK: Four weeks with five check-ins (C21)

    /// Monday 7 September 2026 and the check-ins of the given weeks: `counts[i]` days from that week's Monday.
    private func weeksOfCheckIns(_ counts: [Int], firstMonday: Date? = nil) -> [WellnessEntry] {
        let monday = firstMonday ?? date(2026, 9, 7)
        return counts.enumerated().flatMap { week, count in
            (0..<count).map { day in
                checkIn(prague.date(byAdding: .day, value: week * 7 + day, to: prague.startOfDay(for: monday))!)
            }
        }
    }

    @Test func fourWeeksWithFiveCheckInsEarnTheBadgeButFiveFiveFiveFourDoesNot() throws {
        let today = date(2026, 10, 5, hour: 12)
        let yes = evaluate(AchievementInput(today: today, wellness: weeksOfCheckIns([5, 5, 5, 5]), saved: [:]))
        let badge = try #require(yes.achievement(.checkIn4Weeks))
        #expect(badge.isEarned)
        #expect(badge.earnedOn == date(2026, 10, 2))
        #expect(badge.currentStreak == 4)

        let no = evaluate(AchievementInput(today: today, wellness: weeksOfCheckIns([5, 5, 5, 4]), saved: [:]))
        let short = try #require(no.achievement(.checkIn4Weeks))
        #expect(!short.isEarned)
        #expect(short.progress == 0)
    }

    @Test func aWeekWithTooFewCheckInsStartsTheCountOver() throws {
        let today = date(2026, 10, 19, hour: 12)
        let report = evaluate(AchievementInput(today: today, wellness: weeksOfCheckIns([5, 5, 2, 5, 5, 5]), saved: [:]))
        let badge = try #require(report.achievement(.checkIn4Weeks))
        #expect(!badge.isEarned)
        #expect(badge.currentStreak == 3)
        #expect(text(badge, .en) == "3 of 4 weeks")
    }

    @Test func aGapWeekOfIllnessNeitherCountsNorBreaksTheRun() throws {
        var entries = weeksOfCheckIns([5, 5, 0, 5, 5])
        let ill = (0..<7).map { day -> WellnessEntry in
            var e = checkIn(prague.date(byAdding: .day, value: 14 + day, to: date(2026, 9, 7))!)
            e.ill = true
            return e
        }
        entries += ill.prefix(3)
        let today = date(2026, 10, 12, hour: 12)
        let report = evaluate(AchievementInput(today: today, wellness: entries, saved: [:]))
        let badge = try #require(report.achievement(.checkIn4Weeks))
        #expect(badge.isEarned)
    }

    @Test func theCurrentWeekDoesNotBreakTheRunBeforeItHasFiveDays() throws {
        let today = date(2026, 10, 7, hour: 12)
        let report = evaluate(AchievementInput(today: today, wellness: weeksOfCheckIns([5, 5, 5, 5, 2]), saved: [:]))
        let badge = try #require(report.achievement(.checkIn4Weeks))
        #expect(badge.isEarned)
        #expect(badge.currentStreak == 4)
    }

    @Test func theOldMonthBadgeKeepsItsDateUnderTheNewKey() throws {
        let earned = date(2026, 3, 3)
        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), saved: ["checkIn30": earned]))
        let badge = try #require(report.achievement(.checkIn4Weeks))
        #expect(badge.earnedOn == earned)
        #expect(report.saved["checkIn4Weeks"] == earned)
        #expect(report.saved["checkIn30"] == nil)
        #expect(!report.fresh.contains { $0.kind == .checkIn4Weeks })
    }

    @Test func aBadgeKeepsItsFirstDateWhenEarnedAgain() throws {
        let days = (1...7).map { date(2026, 11, $0) }
        let first = date(2026, 3, 7)
        let report = evaluate(AchievementInput(today: date(2026, 11, 7, hour: 12), wellness: days.map(checkIn),
                                               saved: ["checkIn7": first]))
        let week = try #require(report.achievement(.checkIn7))
        #expect(week.earnedOn == first)
        #expect(report.fresh.isEmpty)
    }

    // MARK: Personal bests

    @Test func personalBestsNeedHistoryAndAClearMargin() throws {
        // Every early session is faster than the one before, but none counts before five sessions.
        let speeds = [7.0, 7.2, 7.4, 7.6, 7.8, 8.0, 8.5]
        let sessions = speeds.enumerated().map { session(date(2026, 11, 1 + 3 * $0.offset, hour: 18), topSpeed: $0.element) }

        let five = evaluate(AchievementInput(today: date(2026, 11, 14, hour: 12), sessions: Array(sessions.prefix(5)), saved: [:]))
        let early = try #require(five.achievement(.topSpeed))
        #expect(!early.isEarned)
        #expect(text(early, .en) == "Best so far: 28.1 km/h")

        // 8.0 beats 7.8 by only 0.2 m/s: not a record.
        let six = evaluate(AchievementInput(today: date(2026, 11, 17, hour: 12), sessions: Array(sessions.prefix(6)), saved: five.saved))
        let notYet = try #require(six.achievement(.topSpeed))
        #expect(!notYet.isEarned)
        // The sixth session completes four weeks in a row, which is celebrated; the speed is not.
        #expect(six.fresh.map(\.kind) == [.activeWeeks4])

        let seven = evaluate(AchievementInput(today: date(2026, 11, 19, hour: 22), sessions: sessions, saved: six.saved))
        let record = try #require(seven.achievement(.topSpeed))
        #expect(record.earnedOn == sessions[6].startDate)
        #expect(text(record, .en) == "30.6 km/h")
        #expect(seven.fresh.map(\.kind) == [.topSpeed])
    }

    @Test func aLaterRecordIsCelebratedAgain() throws {
        var sprints: [Double] = [20, 22, 24, 21, 23, 30]
        let firstRecord = sprints.enumerated().map { session(date(2026, 11, 1 + 2 * $0.offset, hour: 18), sprint: $0.element) }
        let one = evaluate(AchievementInput(today: date(2026, 11, 12, hour: 12), sessions: firstRecord, saved: [:]))
        #expect(one.fresh.map(\.kind) == [.longestSprint])

        sprints.append(36)
        let more = sprints.enumerated().map { session(date(2026, 11, 1 + 2 * $0.offset, hour: 18), sprint: $0.element) }
        let two = evaluate(AchievementInput(today: date(2026, 11, 14, hour: 12), sessions: more, saved: one.saved))
        #expect(two.fresh.map(\.kind) == [.longestSprint])
        #expect(two.saved["longestSprint"] == more[6].startDate)
        let sprint = try #require(two.achievement(.longestSprint))
        #expect(text(sprint, .cs) == "36 m")
    }

    // MARK: Backup and settings

    @Test func backupRestoreKeepsUnlocksFromBothSides() throws {
        var phone = AppSettings()
        phone.onboardingDone = true
        phone.achievementDates = ["checkIn7": date(2026, 10, 1), "topSpeed": date(2026, 10, 5)]
        var restored = AppSettings()
        restored.achievementDates = ["checkIn7": date(2026, 3, 1), "topSpeed": date(2026, 4, 1), "sleep7": date(2026, 2, 1)]
        let backup = BackupContents(createdAt: date(2026, 11, 1), appVersion: "1.0", settings: restored)

        let result = BackupMerge.merge(backup, existingSessionIDs: [], settings: phone, wellness: [], morningHRV: [],
                                       fixtures: [], warmUps: [], settingsChoice: .keepCurrent)
        let dates = try #require(result.settings.achievementDates)
        #expect(dates["checkIn7"] == date(2026, 3, 1))
        #expect(dates["topSpeed"] == date(2026, 10, 5))
        #expect(dates["sleep7"] == date(2026, 2, 1))
    }

    @Test func settingsRoundTripTheDatesAndOldSettingsHaveNone() throws {
        var settings = AppSettings()
        settings.achievementDates = ["firstMatch": date(2026, 5, 3, hour: 18)]
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(decoded.achievementDates == settings.achievementDates)

        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))
        let none = old.achievementDates
        #expect(none == nil)
    }

    // MARK: Text

    @Test func everyLanguageNamesEveryAchievement() {
        let english = L10n.motivation(.en)
        for language in AppLanguage.allCases {
            let s = L10n.motivation(language)
            for kind in AchievementKind.allCases {
                #expect(!s.title(kind).isEmpty && !s.rule(kind).isEmpty, "\(language) \(kind)")
                if language != .en {
                    #expect(s.rule(kind) != english.rule(kind), "\(language) \(kind) is not translated")
                }
                let rule = s.rule(kind).lowercased()
                #expect(!(forbiddenClaimPhrases[language] ?? []).contains { rule.contains($0) }, "\(language) \(kind)")
            }
            for category in AchievementCategory.allCases {
                #expect(!s.category(category).isEmpty)
            }
            #expect(!s.unlocked.isEmpty && !s.newBest.isEmpty)
        }
    }

    @Test func progressAndStreakWording() {
        let cs = L10n.motivation(.cs), pl = L10n.motivation(.pl), fr = L10n.motivation(.fr), es = L10n.motivation(.es)
        #expect(cs.progress(4, 7, .days) == "4 ze 7 dní")
        #expect(cs.progress(3, 12, .weeks) == "3 z 12 týdnů")
        #expect(cs.progress(64, 100, .kilometres) == "64 ze 100 km")
        #expect(cs.streakNow(1, .days) == "Aktuální série: 1 den")
        #expect(cs.streakNow(3, .weeks) == "Aktuální série: 3 týdny")
        #expect(cs.streakNow(5, .nights) == "Aktuální série: 5 nocí")
        #expect(pl.streakNow(22, .days) == "Obecna seria: 22 dni")
        #expect(pl.streakNow(12, .weeks) == "Obecna seria: 12 tygodni")
        #expect(fr.streakNow(1, .weeks) == "Série en cours : 1 semaine")
        #expect(es.progress(1, 7, .nights) == "1 de 7 noches")
        #expect(L10n.motivation(.en).streakNow(1, .days) == "Current streak: 1 day")
    }

    @Test func czechPrepositionBeforeNumbers() {
        let ze = [2, 3, 4, 7, 13, 14, 17, 20, 30, 45, 70, 100, 150, 200, 400, 700]
        let z = [1, 5, 6, 8, 9, 10, 11, 12, 15, 50, 60, 80, 90, 500, 600, 1000]
        #expect(ze.allSatisfy { czechFrom($0) == "ze" })
        #expect(z.allSatisfy { czechFrom($0) == "z" })
    }

    @Test func dayNumbersMatchTheCalendar() {
        #expect(Days.civil(year: 1970, month: 1, day: 1) == 0)
        #expect(Days.civil(year: 2000, month: 3, day: 1) == 11017)
        #expect(Days.civil(year: 1969, month: 12, day: 31) == -1)
        // Monday 29 December 1969 starts week 0, Monday 5 January 1970 week 1.
        #expect(Days.week(-3) == 0 && Days.week(3) == 0 && Days.week(4) == 1 && Days.week(-4) == -1)
    }
}
