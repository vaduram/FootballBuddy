@testable import AppCore
import Foundation
import Testing

/// Endless levels, pauses for illness and pain, the new badges and what survives trimmed data.
extension AchievementsTests {
    // MARK: Levels

    @Test func levelsNeverRunOut() {
        #expect((1...10).map(LadderKind.sessions.threshold) == [10, 25, 50, 100, 250, 500, 1000, 1500, 2000, 2500])
        for kind in LadderKind.allCases {
            let thresholds = (1...200).map(kind.threshold)
            #expect(zip(thresholds, thresholds.dropFirst()).allSatisfy { $0 < $1 }, "\(kind)")
            for level in [1, 5, 50, 200] {
                #expect(kind.level(for: kind.threshold(level)) == level, "\(kind) \(level)")
                #expect(kind.level(for: kind.threshold(level) - 1) == level - 1, "\(kind) \(level)")
            }
        }
        let en = L10n.motivation(.en)
        #expect((1...6).map(en.tier) == ["Bronze", "Silver", "Gold", "Platinum", "Level 5", "Level 6"])
        #expect(L10n.motivation(.cs).tier(12) == "Úroveň 12")
    }

    @Test func aLevelShowsTheWayToTheNext() {
        let ladder = LadderProgress(kind: .checkIns, count: 62, level: 2, earnedOn: nil)
        #expect(ladder.floor == 30 && ladder.next == 100)
        #expect(abs(ladder.fraction - 32.0 / 70.0) < 1e-9)
        let cs = L10n.motivation(.cs)
        #expect(ladder.levelLine(cs) == "Stříbro · 30 dní")
        #expect(ladder.progressLine(cs) == "62 ze 100 dní")
        #expect(ladder.nextLine(cs) == "Další: Zlato")
        let none = LadderProgress(kind: .matchNotes, count: 0, level: 0, earnedOn: nil)
        let line = none.levelLine(cs)
        #expect(line == nil)
        #expect(none.progressLine(cs) == "0 z 1 zápasu")
        #expect(none.progressLine(L10n.motivation(.pl)) == "0 z 1 meczu")
        #expect(none.progressLine(L10n.motivation(.de)) == "0 von 1 Spiel")
    }

    @Test func countedDaysSurviveTrimmedData() throws {
        let days = (0..<100).map { prague.date(byAdding: .day, value: $0, to: date(2026, 6, 1))! }
        let first = evaluate(AchievementInput(today: date(2026, 9, 9, hour: 12), wellness: days.map(checkIn)))
        let before = try #require(first.ladder(.checkIns))
        #expect(before.count == 100 && before.level == 3)
        #expect(before.earnedOn == days[99])

        // Only the last ten check-ins are still kept, three new ones came: the count goes on from 100.
        let kept = Array(days.suffix(10)) + (1...3).map { prague.date(byAdding: .day, value: $0, to: days[99])! }
        let second = evaluate(AchievementInput(today: date(2026, 9, 12, hour: 12), wellness: kept.map(checkIn),
                                               saved: first.saved, ledger: first.ledger))
        let after = try #require(second.ladder(.checkIns))
        #expect(after.count == 103)
        #expect(after.earnedOn == days[99])
    }

    @Test func countedDaysAreStoredAsRanges() throws {
        var set = IntRanges(1...365)
        set.insert(contentsOf: [400, 402, 401, 0, 200])
        #expect(set.ranges == [0...365, 400...402])
        #expect(set.count == 369)
        let json = String(decoding: try JSONEncoder().encode(set), as: UTF8.self)
        #expect(json == "[0,365,400,402]")
        let back = try JSONDecoder().decode(IntRanges.self, from: Data(json.utf8))
        #expect(back == set)
        #expect(back.contains(401) && !back.contains(366))
    }

    @Test func milestoneDatesBecomeLevelsQuietly() throws {
        let march = date(2026, 3, 1), june = date(2026, 6, 1)
        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12),
                                               saved: ["sessions10": march, "distance100": march, "distance500": june]))
        #expect(report.saved["sessions@10"] == march)
        let old = report.saved["sessions10"]
        #expect(old == nil)
        let sessions = try #require(report.ladder(.sessions))
        #expect(sessions.level == 1)
        let distance = try #require(report.ladder(.distance))
        // 500 km reaches 50, 100, 250 and 500.
        #expect(distance.level == 4 && distance.count == 500)
        #expect(report.saved["distance@50"] == march)
        #expect(report.saved["distance@250"] == june)
        #expect(report.freshLevels.isEmpty)
    }

    @Test func matchesRatingsNotesPitchesAndSeasonsCount() throws {
        let pitch = UUID()
        var sessions = (0..<10).map { session(prague.date(byAdding: .day, value: 7 * $0, to: date(2026, 7, 4, hour: 10))!,
                                              kind: $0.isMultiple(of: 2) ? .match : .training) }
        for i in sessions.indices {
            sessions[i].effort = i < 6 ? 5 : nil
            sessions[i].pitchLink = SessionPitchLink(pitchID: i < 3 ? pitch : UUID())
        }
        sessions[0].diary = MatchDiary(goals: 1)
        let report = evaluate(AchievementInput(today: date(2026, 9, 20, hour: 12), sessions: sessions))
        #expect(try #require(report.ladder(.matches)).count == 5)
        #expect(try #require(report.ladder(.ratedSessions)).count == 6)
        #expect(try #require(report.ladder(.matchNotes)).level == 1)
        // The first pitch three times, then seven new ones.
        #expect(try #require(report.ladder(.pitches)).count == 8)
        // Ten different weeks from July: the 8th week completes the season.
        let seasons = try #require(report.ladder(.seasons))
        #expect(seasons.level == 1)
        #expect(seasons.earnedOn == sessions[7].startDate)
    }

    @Test func fitnessTestsCountThreeWeeksApart() throws {
        let tests = [date(2026, 9, 1), date(2026, 9, 10), date(2026, 9, 25), date(2026, 10, 20)]
        let report = evaluate(AchievementInput(today: date(2026, 10, 21, hour: 12), videoTests: tests))
        let ladder = try #require(report.ladder(.fitnessTests))
        #expect(ladder.count == 3)
        #expect(ladder.level == 2)
        #expect(ladder.earnedOn == date(2026, 10, 20))
    }

    @Test func recoveryAfterAMatchCountsOnlySomethingLight() throws {
        let matches = [1, 8, 15].map { session(date(2026, 11, $0, hour: 15), kind: .match) }
        let log = [
            ActivityLogEntry(day: date(2026, 11, 2), kind: .mobility, done: true),
            ActivityLogEntry(day: date(2026, 11, 10), kind: .easyRun, done: true, effort: 7),
            ActivityLogEntry(day: date(2026, 11, 17), kind: .swimming, done: true, effort: 3),
        ]
        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), sessions: matches, activities: log))
        #expect(try #require(report.ladder(.recoveryAfterMatches)).count == 2)
        #expect(try #require(report.ladder(.mobility)).count == 1)
    }

    @Test func guidedWorkoutsCountOnceAWeekAndOnlyWhenFinished() throws {
        let log = [
            ActivityLogEntry(day: date(2026, 11, 2), kind: .intervals, done: true, workout: .fifteenFifteen),
            ActivityLogEntry(day: date(2026, 11, 4), kind: .intervals, done: true, workout: .fourByFour),
            ActivityLogEntry(day: date(2026, 11, 10), kind: .easyRun, done: true, workout: .easyRun, partial: true),
            ActivityLogEntry(day: date(2026, 11, 18), kind: .gymStrength, done: true, workout: .nordic),
        ]
        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), activities: log))
        let ladder = try #require(report.ladder(.guidedWeeks))
        #expect(ladder.count == 2 && ladder.level == 1)
        #expect(ladder.progressLine(L10n.motivation(.en)) == "2 of 4 weeks")
    }

    /// M13 (decided 4 Dec 2026): a mobility or yoga set longer than 10 min makes a guided week; short sets, breathing and a
    /// set stopped early don't.
    @Test func longMobilitySetsCountAsGuidedWeeks() throws {
        let yoga = MobilitySetKey(.yoga, .long), hips = MobilitySetKey(.hips, .short), breathing = MobilitySetKey(.breathing, .extended)
        #expect(MobilityCatalog.set(yoga).countsTowardWeeklyLimit)
        #expect(!MobilityCatalog.set(hips).countsTowardWeeklyLimit && !MobilityCatalog.set(breathing).countsTowardWeeklyLimit)
        func set(_ key: MobilitySetKey, _ day: Int, partial: Bool? = nil) -> ActivityLogEntry {
            ActivityLogEntry(day: date(2026, 11, day, hour: 19), kind: .mobility, done: true,
                             minutes: MobilityCatalog.set(key).plannedMinutes, effort: 2, partial: partial, mobility: key)
        }
        // Weeks of Monday 2, 9, 16 and 23 November: long yoga; a short set and breathing; yoga stopped early; a 15/15.
        let log = [set(yoga, 3), set(hips, 10), set(breathing, 11), set(yoga, 18, partial: true),
                   ActivityLogEntry(day: date(2026, 11, 24, hour: 18), kind: .intervals, done: true, workout: .fifteenFifteen)]
        let report = evaluate(AchievementInput(today: date(2026, 11, 27, hour: 12), activities: log))
        let ladder = try #require(report.ladder(.guidedWeeks))
        #expect(ladder.count == 2 && ladder.level == 1)
        #expect(L10n.motivation(.en).ladderRule(.guidedWeeks)
            == "Every week with a completed guided workout or a mobility or yoga set over 10 minutes. One a week is enough.")
    }

    @Test func aGuidedWorkoutOnSundayIsCelebratedOnItsOwnDay() throws {
        let sunday = date(2026, 11, 22, hour: 18).addingTimeInterval(0.4)
        let log = [ActivityLogEntry(day: sunday, kind: .intervals, done: true, workout: .fifteenFifteen, minutes: 25, effort: 7)]
        let report = evaluate(AchievementInput(today: date(2026, 11, 22, hour: 19), saved: [:], activities: log,
                                               ledger: AchievementLedger()))
        let ladder = try #require(report.ladder(.guidedWeeks))
        #expect(ladder.level == 1 && ladder.earnedOn == sunday)
        #expect(report.freshLevels.map(\.kind) == [.guidedWeeks])
    }

    @Test func extrasMarkedDoneKeepTheirDayAfterAFlightWest() throws {
        // "Done" on a suggestion stores the day's midnight in Prague; 16 November is a Monday.
        let log = [2, 4, 6, 9].map { ActivityLogEntry(day: date(2026, 11, $0), kind: .mobility, done: true) }
            + [ActivityLogEntry(day: date(2026, 11, 16), kind: .intervals, done: true, workout: .fifteenFifteen),
               ActivityLogEntry(day: date(2026, 11, 17, hour: 14).addingTimeInterval(0.4), kind: .mobility, done: true, minutes: 15)]
        var report = evaluate(AchievementInput(today: date(2026, 11, 18, hour: 12), saved: [:], activities: log, ledger: AchievementLedger()))
        #expect(try #require(report.ladder(.mobility)).count == 5)
        #expect(try #require(report.ladder(.guidedWeeks)).count == 1)
        for zone in ["Europe/London", "America/New_York", "Asia/Tokyo", "Europe/Prague"] {
            report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), saved: report.saved, activities: log,
                                               ledger: report.ledger), calendar: Self.calendar(zone))
            #expect(try #require(report.ladder(.mobility)).count == 5, "\(zone)")
            #expect(try #require(report.ladder(.guidedWeeks)).count == 1, "\(zone)")
        }
    }

    @Test func morningHRVLevelAppearsOnceThePlayerMeasures() throws {
        let none = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12)))
        #expect(!none.ladders.contains { $0.kind == .hrvMornings })
        let some = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), morningHRV: [DailyValue(day: date(2026, 11, 19), value: 4)]))
        #expect(try #require(some.ladder(.hrvMornings)).count == 1)
    }

    // MARK: Pauses

    @Test func painDaysPauseADailyStreakWithoutBreakingIt() throws {
        let days = [1, 2, 3, 4, 5, 8, 9].map { date(2026, 11, $0) }
        let pain = [
            PainEntry(region: .knee, level: 5, onset: .gradual, since: date(2026, 11, 6), recordedAt: date(2026, 11, 6, hour: 8)),
            PainEntry(region: .knee, level: 0, onset: .gradual, since: date(2026, 11, 8), recordedAt: date(2026, 11, 8, hour: 8)),
        ]
        let paused = evaluate(AchievementInput(today: date(2026, 11, 9, hour: 20), wellness: days.map(checkIn), pain: pain))
        let week = try #require(paused.achievement(.checkIn7))
        #expect(week.earnedOn == days[6])
        #expect(week.currentStreak == 7)

        let unpaused = evaluate(AchievementInput(today: date(2026, 11, 9, hour: 20), wellness: days.map(checkIn)))
        let broken = try #require(unpaused.achievement(.checkIn7))
        #expect(!broken.isEarned)
        #expect(broken.currentStreak == 2)
    }

    @Test func mildPainPausesNothing() throws {
        let days = [1, 2, 3, 4, 5, 8, 9].map { date(2026, 11, $0) }
        let pain = [PainEntry(region: .calf, level: 2, onset: .gradual, since: date(2026, 11, 6), recordedAt: date(2026, 11, 6, hour: 8))]
        let report = evaluate(AchievementInput(today: date(2026, 11, 9, hour: 20), wellness: days.map(checkIn), pain: pain))
        #expect(try #require(report.achievement(.checkIn7)).currentStreak == 2)
    }

    @Test func aWeekMostlyIllPausesTheWeeklyStreak() throws {
        // Sessions in the weeks of 2, 9, 23 and 30 November; ill from Monday to Thursday in the week of 16 November.
        let sessions = [2, 9, 23, 30].map { session(date(2026, 11, $0, hour: 18)) }
        let ill = (16...19).map {
            WellnessEntry(day: date(2026, 11, $0), fatigue: 2, sleepQuality: 3, soreness: 3, stress: 3, mood: 2, ill: true)
        }
        let report = evaluate(AchievementInput(today: date(2026, 12, 1, hour: 12), sessions: sessions, wellness: ill))
        let four = try #require(report.achievement(.activeWeeks4))
        #expect(four.earnedOn == sessions[3].startDate)
        #expect(four.currentStreak == 4)

        // One ill day does not pause the week.
        let oneDay = evaluate(AchievementInput(today: date(2026, 12, 1, hour: 12), sessions: sessions, wellness: [ill[0]]))
        let broken = try #require(oneDay.achievement(.activeWeeks4))
        #expect(!broken.isEarned)
        #expect(broken.currentStreak == 2)
    }

    @Test func aSeasonBreakPausesTheWeeklyStreaks() throws {
        let sessions = [2, 9, 16, 23, 30].map { session(date(2026, 11, $0, hour: 18)) }
        let plan = TrainingPlan(kind: .seasonBreak, start: date(2026, 12, 7), weeks: nil)
        let report = evaluate(AchievementInput(today: date(2027, 1, 4, hour: 12), sessions: sessions, plan: plan))
        #expect(try #require(report.achievement(.activeWeeks4)).currentStreak == 5)

        let without = evaluate(AchievementInput(today: date(2027, 1, 4, hour: 12), sessions: sessions))
        #expect(try #require(without.achievement(.activeWeeks4)).currentStreak == 0)
    }

    @Test func illDaysUpToTodayKeepTheStreakRunning() throws {
        // Check-ins 1–7 November, nothing since, ill the 8th and the 9th (no check-in those days), today the 10th.
        let days = (1...7).map { date(2026, 11, $0) }
        let pain = [PainEntry(region: .ankle, level: 6, onset: .sudden, since: date(2026, 11, 8), recordedAt: date(2026, 11, 8, hour: 9))]
        let report = evaluate(AchievementInput(today: date(2026, 11, 10, hour: 7), wellness: days.map(checkIn), pain: pain))
        #expect(try #require(report.achievement(.checkIn7)).currentStreak == 7)
    }

    // MARK: New badges

    @Test func communityBadgesAppearOnlyWhileSharing() throws {
        let off = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12)))
        #expect(!off.achievements.contains { $0.kind.category == .community })
        #expect(!off.ladders.contains { $0.kind == .friends })

        let community = CommunityProgress(joinedOn: date(2026, 10, 1), competitionSince: date(2026, 10, 2),
                                          friendsSince: [date(2026, 11, 3), date(2026, 10, 20), date(2026, 11, 10)])
        let on = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), community: community))
        #expect(try #require(on.achievement(.communityJoined)).earnedOn == date(2026, 10, 1))
        #expect(try #require(on.achievement(.firstFriend)).earnedOn == date(2026, 10, 20))
        #expect(try #require(on.achievement(.competitionComparison)).earnedOn == date(2026, 10, 2))
        let friends = try #require(on.ladder(.friends))
        #expect(friends.level == 1)
        #expect(friends.earnedOn == date(2026, 11, 10))
    }

    @Test func wholePitchNeedsAllNineZonesAndSkipsGoalkeepers() throws {
        var sessions = [session(date(2026, 11, 2, hour: 18)), session(date(2026, 11, 5, hour: 18))]
        sessions[0].pitchZonesVisited = PitchZoneTotals.allZones & ~(1 << 4)
        sessions[1].pitchZonesVisited = PitchZoneTotals.allZones
        let report = evaluate(AchievementInput(today: date(2026, 11, 6, hour: 12), sessions: sessions))
        #expect(try #require(report.achievement(.wholePitch)).earnedOn == sessions[1].startDate)

        let keeper = evaluate(AchievementInput(today: date(2026, 11, 6, hour: 12), sessions: sessions, position: .goalkeeper))
        #expect(!keeper.achievements.contains { $0.kind == .wholePitch })
    }

    @Test func zoneMaskCountsZonesWithThirtySeconds() {
        var totals = PitchZoneTotals()
        totals.seconds = [40, 0, 31, 29, 30, 0, 0, 0, 100]
        #expect(totals.mask(minSeconds: Achievements.zoneSeconds) == 0b1_0001_0101)
    }

    @Test func firstCheckInAndWarmUpAreBadges() throws {
        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), wellness: [checkIn(date(2026, 11, 3))],
                                               warmUps: [date(2026, 11, 5, hour: 18), date(2026, 11, 4, hour: 18)]))
        #expect(try #require(report.achievement(.firstCheckIn)).earnedOn == date(2026, 11, 3))
        #expect(try #require(report.achievement(.firstWarmUp)).earnedOn == date(2026, 11, 4, hour: 18))
    }

    @Test func upgradingSavesTheNewBadgesWithoutAToast() throws {
        // A player who used the app before levels existed: saved dates, no ledger, a check-in today.
        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), wellness: [checkIn(date(2026, 11, 20))],
                                               saved: ["firstMatch": date(2026, 9, 1)]))
        #expect(report.saved["firstCheckIn"] == date(2026, 11, 20))
        #expect(report.fresh.isEmpty && report.freshLevels.isEmpty)
        let next = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), wellness: [checkIn(date(2026, 11, 20))],
                                             saved: report.saved, ledger: report.ledger))
        #expect(next.celebrations.isEmpty)
    }

    // MARK: Backup and settings

    @Test func backupRestoreMergesTheLedger() throws {
        let november = 2026 * 12 + 10
        let phone = AchievementLedger(
            counted: ["checkIns": IntRanges([1, 2, 3])],
            challengeMonths: [ChallengeMonth(month: november, challenges: [ChallengeRecord(kind: "checkIns", target: 10, progress: 4)])]
        )
        let backup = AchievementLedger(
            counted: ["checkIns": IntRanges([3, 4]), "goodNights": IntRanges([9])],
            challengeMonths: [
                ChallengeMonth(month: november - 1, challenges: [ChallengeRecord(kind: "mobility", target: 4, progress: 4)]),
                ChallengeMonth(month: november, challenges: [
                    ChallengeRecord(kind: "checkIns", target: 12, progress: 10, completedOn: date(2026, 11, 20)),
                ]),
            ]
        )
        var phoneSettings = AppSettings()
        phoneSettings.achievementLedger = phone
        var backupSettings = AppSettings()
        backupSettings.achievementLedger = backup
        let result = BackupMerge.merge(BackupContents(createdAt: date(2026, 11, 21), appVersion: "1.0", settings: backupSettings),
                                       existingSessionIDs: [], settings: phoneSettings, wellness: [], morningHRV: [],
                                       fixtures: [], warmUps: [], settingsChoice: .keepCurrent)
        let merged = try #require(result.settings.achievementLedger)
        #expect(try #require(merged.counted["checkIns"]).values == [1, 2, 3, 4])
        #expect(try #require(merged.counted["goodNights"]).count == 1)
        #expect(merged.challengeMonths.map(\.month) == [november - 1, november])
        let mine = try #require(merged.challengeMonths.last?.challenges.first)
        #expect(mine.target == 10 && mine.progress == 10)
        #expect(mine.completedOn == date(2026, 11, 20))
    }

    @Test func aBackupRestoredOnANewPhoneKeepsTheMonthThePlayerWorkedOn() throws {
        let november = 2026 * 12 + 10
        // The new phone chose November from no history before the restore.
        let fresh = AchievementLedger(challengeMonths: [ChallengeMonth(month: november, challenges: [
            ChallengeRecord(kind: "checkIns", target: 8, progress: 1), ChallengeRecord(kind: "warmUpWeeks", target: 3),
        ])])
        let worked = AchievementLedger(challengeMonths: [ChallengeMonth(month: november, challenges: [
            ChallengeRecord(kind: "checkIns", target: 20, progress: 14),
            ChallengeRecord(kind: "goodNights", target: 18, progress: 18, completedOn: date(2026, 11, 19)),
            ChallengeRecord(kind: "ratedSessions", target: 6, progress: 3),
        ])])
        let restored = try #require(AchievementLedger.merge(fresh, worked))
        #expect(restored.challengeMonths == worked.challengeMonths)
        // A backup behind the phone's month leaves it as it is.
        let kept = try #require(AchievementLedger.merge(worked, fresh))
        #expect(kept.challengeMonths == worked.challengeMonths)
        // A backup made on the 1st, before anything counted, still brings the month chosen from the history.
        let untouched = AchievementLedger(challengeMonths: [ChallengeMonth(month: november, challenges: [
            ChallengeRecord(kind: "checkIns", target: 20), ChallengeRecord(kind: "goodNights", target: 18),
        ])])
        var empty = fresh
        empty.challengeMonths[0].challenges[0].progress = 0
        #expect(try #require(AchievementLedger.merge(empty, untouched)).challengeMonths == untouched.challengeMonths)

        let report = evaluate(AchievementInput(today: date(2026, 11, 21, hour: 12), saved: [:], ledger: restored))
        #expect(try #require(report.ladder(.challenges)).count == 1)
    }

    @Test func settingsRoundTripTheLedgerAndSkipUnknownChallenges() throws {
        var settings = AppSettings()
        settings.achievementLedger = AchievementLedger(
            counted: ["checkIns": IntRanges(10...40)],
            challengeMonths: [ChallengeMonth(month: 24_321, challenges: [ChallengeRecord(kind: "futureKind", target: 3)])]
        )
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(decoded.achievementLedger == settings.achievementLedger)

        let report = evaluate(AchievementInput(today: date(2026, 11, 20, hour: 12), saved: [:], ledger: decoded.achievementLedger))
        #expect(report.ledger.challengeMonths.contains { $0.challenges.contains { $0.kind == "futureKind" } })
        #expect(report.challengeHistory.allSatisfy { $0.challenges.allSatisfy { $0.kind.rawValue != "futureKind" } })
    }
}
