@testable import AppCore
import Foundation
import Testing

/// Monthly challenges: chosen once per month from the history before it, progress, pauses and history.
extension AchievementsTests {
    var november: Int { 2026 * 12 + 10 }
    var december: Int { 2026 * 12 + 11 }

    /// `weeks` weeks before `end`: training on Tuesday and Thursday, a match on Saturday, check-ins on
    /// most mornings, sleep every night, the FIFA 11+ warm-up before most trainings.
    func richHistory(until end: Date, weeks: Int = 16) -> AchievementInput {
        var sessions: [SessionSummary] = []
        var wellness: [WellnessEntry] = []
        var sleep: [SleepNight] = []
        var warmUps: [Date] = []
        let endDay = prague.startOfDay(for: end)
        for offset in 1...(weeks * 7) {
            let day = prague.date(byAdding: .day, value: -offset, to: endDay)!
            let weekday = prague.component(.weekday, from: day)
            if weekday == 3 || weekday == 5 {
                sessions.append(session(day.addingTimeInterval(18 * 3600)))
                if offset % 3 != 0 { warmUps.append(day.addingTimeInterval(17.5 * 3600)) }
            }
            if weekday == 7 { sessions.append(session(day.addingTimeInterval(10 * 3600), kind: .match)) }
            if offset % 4 != 0 { wellness.append(checkIn(day)) }
            sleep.append(SleepNight(day: day, asleepSeconds: (offset % 3 == 0 ? 6.4 : 7.4) * 3600))
        }
        return AchievementInput(today: end, sessions: sessions, wellness: wellness, sleep: sleep, warmUps: warmUps)
    }

    func monthLedger(_ month: Int, _ records: [ChallengeRecord]) -> AchievementLedger {
        AchievementLedger(challengeMonths: [ChallengeMonth(month: month, challenges: records)])
    }

    @Test func aMonthsChallengesComeOnlyFromTheHistoryBeforeIt() throws {
        let early = evaluate(richHistory(until: date(2026, 12, 3, hour: 12)))
        var later = richHistory(until: date(2026, 12, 3, hour: 12))
        later.today = date(2026, 12, 20, hour: 12)
        later.wellness += (1...19).map { checkIn(date(2026, 12, $0)) }
        later.sessions += (1...5).map { session(date(2026, 12, 2 + 3 * $0, hour: 18)) }
        // The rest of the habits went on too, so every target can still be reached on the 20th.
        later.sleep += (3...19).map { SleepNight(day: date(2026, 12, $0), asleepSeconds: 7.5 * 3600) }
        later.warmUps += [3, 8, 10, 15, 17].map { date(2026, 12, $0, hour: 17) }
        let late = evaluate(later)

        #expect(early.challenges.month == december)
        #expect((2...3).contains(early.challenges.challenges.count))
        #expect(early.challenges.challenges.map(\.kind) == late.challenges.challenges.map(\.kind))
        #expect(early.challenges.challenges.map(\.plannedTarget) == late.challenges.challenges.map(\.plannedTarget))
    }

    @Test func aStoredMonthKeepsItsChallenges() throws {
        let first = evaluate(richHistory(until: date(2026, 12, 3, hour: 12)))
        let emptied = evaluate(AchievementInput(today: date(2026, 12, 10, hour: 12), saved: first.saved, ledger: first.ledger))
        #expect(emptied.challenges.challenges.map(\.kind) == first.challenges.challenges.map(\.kind))

        // Without any history a month starts with check-ins and the FIFA 11+ warm-up.
        let newcomer = evaluate(AchievementInput(today: date(2026, 12, 10, hour: 12)))
        #expect(Set(newcomer.challenges.challenges.map(\.kind)) == [.checkIns, .warmUpWeeks])
        let checkIns = try #require(newcomer.challenges.challenges.first { $0.kind == .checkIns })
        #expect(checkIns.target == 8)
        #expect(checkIns.rule(L10n.motivation(.en)) == "Check in on 8 mornings this month.")
    }

    @Test func everyMonthGetsTwoOrThreeFromDifferentAreasAndTheyVary() throws {
        var ledger = AchievementLedger()
        var sets: [[ChallengeKind]] = []
        for month in 1...12 {
            var input = richHistory(until: date(2027, month, 2, hour: 12))
            input.saved = [:]
            input.ledger = ledger
            let report = evaluate(input)
            ledger = report.ledger
            let challenges = report.challenges.challenges
            #expect((2...3).contains(challenges.count))
            #expect(Set(challenges.map(\.kind)).count == challenges.count && Set(challenges.map(\.kind.group)).count >= 2, "\(month)")
            for challenge in challenges {
                #expect(challenge.plannedTarget >= 1 && challenge.plannedTarget <= 31, "\(challenge.kind)")
                #expect(challenge.kind.unit != .kilometres)
            }
            sets.append(challenges.map(\.kind))
        }
        #expect(Set(sets).count >= 3, "\(sets)")
        // No kind three months running.
        for i in 2..<sets.count {
            #expect(Set(sets[i]).intersection(sets[i - 1]).intersection(sets[i - 2]).isEmpty, "\(sets)")
        }
    }

    @Test func monthlyChoiceIsStableOnEveryPlatform() {
        let a = MonthlyChallenges.jitter(24_323, .checkIns)
        #expect(a == MonthlyChallenges.jitter(24_323, .checkIns))
        let values = (0..<24).map { MonthlyChallenges.jitter(24_300 + $0, .ratedSessions) }
        #expect(values.allSatisfy { $0 >= 0 && $0 < 1 })
        #expect(Set(values).count == 24)
    }

    @Test func aChallengeIsDoneOnTheDayItsTargetIsReached() throws {
        let ledger = monthLedger(december, [ChallengeRecord(kind: "checkIns", target: 8), ChallengeRecord(kind: "goodNights", target: 10)])
        let days = (1...10).map { date(2026, 12, $0) }
        let report = evaluate(AchievementInput(today: date(2026, 12, 10, hour: 9), wellness: days.map(checkIn), saved: [:], ledger: ledger))

        let checkIns = report.challenges.challenges[0]
        #expect(checkIns.isDone && checkIns.progress == 8)
        #expect(checkIns.completedOn == days[7])
        #expect(report.freshChallenges.map(\.kind) == [.checkIns])
        let last = try #require(report.celebrations.last)
        #expect(last.heading(L10n.motivation(.en)) == "Challenge complete")
        #expect(last.title(L10n.motivation(.cs)) == "Ranní dotazníky")
        let nights = report.challenges.challenges[1]
        #expect(!nights.isDone && nights.progress == 0)
        #expect(nights.progressLine(L10n.motivation(.cs)) == "0 z 10 nocí")
        #expect(report.challenges.daysLeft == 22)

        let again = evaluate(AchievementInput(today: date(2026, 12, 10, hour: 18), wellness: days.map(checkIn),
                                              saved: report.saved, ledger: report.ledger))
        #expect(again.freshChallenges.isEmpty)
        #expect(again.challenges.challenges[0].completedOn == days[7])
    }

    @Test func illDaysLowerTheTargetAndAMostlyIllWeekCountsAsDone() throws {
        let ledger = monthLedger(november, [ChallengeRecord(kind: "mobility", target: 6), ChallengeRecord(kind: "warmUpWeeks", target: 3)])
        let ill = (1...10).map {
            WellnessEntry(day: date(2026, 11, $0), fatigue: 2, sleepQuality: 3, soreness: 3, stress: 3, mood: 2, ill: true)
        }
        let mobility = [12, 15, 18, 21].map { ActivityLogEntry(day: date(2026, 11, $0), kind: .mobility, done: true) }
        let warmUps = [17, 19, 24, 26].map { date(2026, 11, $0, hour: 18) }
        let report = evaluate(AchievementInput(today: date(2026, 11, 28, hour: 12), wellness: ill, warmUps: warmUps,
                                               saved: [:], activities: mobility, ledger: ledger))

        let mob = report.challenges.challenges[0]
        // 6 × 20 of 30 days = 4.
        #expect(mob.target == 4 && mob.plannedTarget == 6 && mob.isDone)
        let line = try #require(mob.pauseLine(L10n.motivation(.en)))
        #expect(line == "Adjusted for 10 days of illness, pain or a break.")
        let warm = report.challenges.challenges[1]
        // The weeks of 2, 9, 16 and 23 November belong to the month; the first was mostly ill.
        #expect(warm.progress == 3 && warm.isDone)
    }

    @Test func aRestDayEveryWeekNeedsADayWithoutTraining() throws {
        let ledger = monthLedger(november, [ChallengeRecord(kind: "restWeeks", target: 4)])
        let daily = (2...8).map { session(date(2026, 11, $0, hour: 18)) }
        let later = [10, 12, 17, 19, 24, 26].map { session(date(2026, 11, $0, hour: 18)) }
        let mobility = [ActivityLogEntry(day: date(2026, 11, 11), kind: .mobility, done: true)]
        let report = evaluate(AchievementInput(today: date(2026, 11, 30, hour: 12), sessions: daily + later, saved: [:],
                                               activities: mobility, ledger: ledger))
        let rest = report.challenges.challenges[0]
        #expect(rest.progress == 3 && !rest.isDone)
        #expect(rest.progressLine(L10n.motivation(.de)) == "3 von 4 Wochen")

        // Monday morning before any training: the day is not over, so it is no rest day yet.
        let monday = evaluate(AchievementInput(today: date(2026, 11, 9, hour: 7), sessions: daily, saved: [:], ledger: ledger))
        #expect(monday.challenges.challenges[0].progress == 0)
    }

    @Test func recoveryAfterMatchesNeedsSomethingLightWithinTwoDays() throws {
        let ledger = monthLedger(november, [ChallengeRecord(kind: "recoveryAfterMatches", target: 2)])
        let matches = [7, 14, 21].map { session(date(2026, 11, $0, hour: 15), kind: .match) }
        var recovery = session(date(2026, 11, 16, hour: 18))
        recovery.effort = 2
        let log = [ActivityLogEntry(day: date(2026, 11, 8), kind: .cycling, done: true, effort: 3)]
        let report = evaluate(AchievementInput(today: date(2026, 11, 22, hour: 12), sessions: matches + [recovery], saved: [:],
                                               activities: log, ledger: ledger))
        let challenge = report.challenges.challenges[0]
        #expect(challenge.isDone)
        #expect(challenge.completedOn == date(2026, 11, 16))
    }

    @Test func pastMonthsShowInTheHistoryNewestFirst() throws {
        let october = november - 1
        let ledger = AchievementLedger(challengeMonths: [
            ChallengeMonth(month: october, challenges: [ChallengeRecord(kind: "checkIns", target: 10, progress: 6, countedTarget: 10)]),
            ChallengeMonth(month: november, challenges: [
                ChallengeRecord(kind: "checkIns", target: 12, progress: 12, countedTarget: 12, completedOn: date(2026, 11, 20)),
                ChallengeRecord(kind: "mobility", target: 4, progress: 4, countedTarget: 4, completedOn: date(2026, 11, 25)),
            ]),
        ])
        let report = evaluate(AchievementInput(today: date(2026, 12, 15, hour: 12), saved: [:], ledger: ledger))
        #expect(report.challengeHistory.map(\.month) == [november, october])
        #expect(report.challengeHistory[0].completed == 2)
        #expect(report.challengeHistory[1].challenges[0].progress == 6)
        #expect(report.challenges.month == december)
        // Every challenge of November done: the full-month badge, dated by the last one.
        #expect(try #require(report.achievement(.fullMonth)).earnedOn == date(2026, 11, 25))
        #expect(try #require(report.ladder(.challenges)).count == 2)
        #expect(L10n.motivation(.cs).monthResult(2, 3) == "Splněno 2 ze 3")
        #expect(L10n.motivation(.en).monthResult(1, 2) == "1 of 2 done")
    }

    @Test func challengesAndLevelsNeverAskForLoad() {
        let banned = ["harder", "faster", "load", " km", "interval", "sprint", "hard day", "weight", "more training"]
        let en = L10n.motivation(.en)
        for kind in ChallengeKind.allCases {
            let rule = en.challengeRule(kind, 3).lowercased()
            #expect(!banned.contains { rule.contains($0) }, "\(kind): \(rule)")
        }
        for kind in LadderKind.allCases {
            let rule = en.ladderRule(kind).lowercased()
            #expect(!banned.contains { rule.contains($0) }, "\(kind): \(rule)")
        }
        for language in AppLanguage.allCases where language != .en {
            let s = L10n.motivation(language)
            for kind in ChallengeKind.allCases {
                #expect(s.challengeRule(kind, 5) != en.challengeRule(kind, 5), "\(language) \(kind) is not translated")
                #expect(s.challengeRule(kind, 5).contains("5"), "\(language) \(kind)")
            }
            for kind in LadderKind.allCases {
                #expect(s.ladderRule(kind) != en.ladderRule(kind), "\(language) \(kind) is not translated")
            }
        }
    }

    @Test func challengeWording() {
        let cs = L10n.motivation(.cs), pl = L10n.motivation(.pl), de = L10n.motivation(.de)
        #expect(cs.daysLeft(1) == "Zbývá 1 den")
        #expect(cs.daysLeft(3) == "Zbývají 3 dny")
        #expect(cs.daysLeft(12) == "Zbývá 12 dní")
        #expect(pl.daysLeft(2) == "Zostały 2 dni")
        #expect(pl.daysLeft(5) == "Zostało 5 dni")
        #expect(de.challengeRule(.checkIns, 20) == "Mach an 20 Morgen diesen Monat deinen Check-in.")
        #expect(de.challengeRule(.matchNotes, 1) == "Füll nach 1 Spiel das Spieltagebuch aus.")
        #expect(cs.challengeRule(.goodNights, 3) == "Spi aspoň 7 hodin 3 noci tohoto měsíce.")
        #expect(pl.amount(22, .matches) == "22 mecze")
        #expect(L10n.motivation(.fr).amount(1, .friends) == "1 ami")
    }

    @Test func aMonthFirstSeenLateAsksOnlyForWhatItsDaysCanStillBring() throws {
        // A newcomer on Sunday 27 December: five mornings are left, and only the week of 28 December can still
        // have two warm-ups (the week of 21 December has just today).
        let first = evaluate(AchievementInput(today: date(2026, 12, 27, hour: 12)))
        let checkIns = try #require(first.challenges.challenges.first { $0.kind == .checkIns })
        #expect(checkIns.plannedTarget == 5)
        let warmUps = try #require(first.challenges.challenges.first { $0.kind == .warmUpWeeks })
        #expect(warmUps.plannedTarget == 1)

        // A perfect rest of the month completes every challenge.
        let input = AchievementInput(today: date(2027, 1, 1, hour: 12), wellness: (27...31).map { checkIn(date(2026, 12, $0)) },
                                     warmUps: [date(2026, 12, 29, hour: 18), date(2026, 12, 31, hour: 18)],
                                     saved: first.saved, ledger: first.ledger)
        let past = try #require(evaluate(input).challengeHistory.first { $0.month == december })
        #expect(past.completed == past.challenges.count)
    }

    @Test func rateYourSessionsNeverAsksForMoreSessionsThanUsual() throws {
        // Two sessions a month: rating three would need more sessions than usual.
        var offered: [ChallengeStatus] = []
        for month in 1...24 {
            let start = date(2025 + (month - 1) / 12, (month - 1) % 12 + 1, 1)
            let few = [10, 24, 38, 52].map { session(prague.date(byAdding: .day, value: -$0, to: start)!.addingTimeInterval(18 * 3600)) }
            let report = evaluate(AchievementInput(today: start.addingTimeInterval(12 * 3600), sessions: few))
            offered += report.challenges.challenges.filter { $0.kind == .ratedSessions }
        }
        #expect(offered.isEmpty, "\(offered.map(\.plannedTarget))")

        // Two sessions a week: three of every four rated.
        var regular = false
        for month in 1...12 {
            let start = date(2026, month, 1)
            let sessions = (1...16).map { session(prague.date(byAdding: .day, value: -3 * $0 - 1, to: start)!.addingTimeInterval(18 * 3600)) }
            let report = evaluate(AchievementInput(today: start.addingTimeInterval(12 * 3600), sessions: sessions))
            if let rated = report.challenges.challenges.first(where: { $0.kind == .ratedSessions }) {
                #expect(rated.plannedTarget <= 16 * 31 / 56)
                regular = true
            }
        }
        #expect(regular)
    }
}

struct ChallengeOrderTests {
    @Test func theClosestOpenChallengeComesFirstAndDoneOnesLast() {
        func status(_ kind: ChallengeKind, _ progress: Int, _ target: Int) -> ChallengeStatus {
            ChallengeStatus(kind: kind, month: 24_311, target: target, plannedTarget: target, progress: progress,
                            completedOn: progress >= target ? Date(timeIntervalSince1970: 0) : nil, pausedDays: 0)
        }
        let report = ChallengeMonthReport(month: 24_311, challenges: [
            status(.mobility, 4, 4), status(.checkIns, 2, 4), status(.hrvMornings, 19, 23), status(.goodNights, 10, 20),
        ], daysLeft: 5)
        #expect(report.closestFirst.map(\.kind) == [.hrvMornings, .checkIns, .goodNights, .mobility])
    }
}
