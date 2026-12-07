@testable import AppCore
import Foundation
import Testing

/// O2 and O5 (decided 4 Dec 2026): the days a break plan paused stay paused after the player stops or replaces it, and the
/// challenge note names the break.
extension AchievementsTests {
    /// Sessions on the Mondays 2–30 November at 18:00.
    var breakSessions: [SessionSummary] { [2, 9, 16, 23, 30].map { session(date(2026, 11, $0, hour: 18)) } }

    @Test func aStoppedBreakKeepsItsWeeksPaused() throws {
        let plan = TrainingPlan(kind: .seasonBreak, start: date(2026, 12, 7), weeks: nil)
        let running = evaluate(AchievementInput(today: date(2027, 1, 4, hour: 12), sessions: breakSessions, plan: plan))
        #expect(try #require(running.achievement(.activeWeeks4)).currentStreak == 5)
        let recorded = try #require(running.ledger.counted[AchievementLedger.breakDaysKey])
        #expect(recorded.count == 29)

        let stopped = evaluate(AchievementInput(today: date(2027, 1, 4, hour: 12), sessions: breakSessions, saved: running.saved,
                                                ledger: running.ledger))
        #expect(try #require(stopped.achievement(.activeWeeks4)).currentStreak == 5)
        let kept = stopped.ledger.counted[AchievementLedger.breakDaysKey] == recorded
        #expect(kept)
    }

    @Test func aStreakRunsOnAfterABreakEndedEarly() throws {
        let plan = TrainingPlan(kind: .seasonBreak, start: date(2026, 12, 7), weeks: nil)
        let running = evaluate(AchievementInput(today: date(2027, 1, 4, hour: 12), sessions: breakSessions, plan: plan))
        let sessions = breakSessions + [session(date(2027, 1, 6, hour: 18))]
        let after = evaluate(AchievementInput(today: date(2027, 1, 11, hour: 12), sessions: sessions, saved: running.saved,
                                              ledger: running.ledger))
        #expect(try #require(after.achievement(.activeWeeks4)).currentStreak == 6)
        #expect(try #require(after.achievement(.activeWeeks12)).currentStreak == 6)
        let without = evaluate(AchievementInput(today: date(2027, 1, 11, hour: 12), sessions: sessions))
        #expect(try #require(without.achievement(.activeWeeks4)).currentStreak == 1)
    }

    @Test func aBreakIsRecordedUpToTheDayItRan() {
        func count(_ ledger: AchievementLedger) -> Int { ledger.counted[AchievementLedger.breakDaysKey]?.count ?? 0 }
        let empty = AchievementLedger()
        let open = TrainingPlan(kind: .seasonBreak, start: date(2026, 12, 7), weeks: nil)
        let twoWeeks = TrainingPlan(kind: .seasonBreak, start: date(2026, 12, 7), weeks: 2)
        #expect(count(empty.recordingBreak(open, today: date(2026, 12, 20, hour: 9), calendar: prague)) == 14)
        #expect(count(empty.recordingBreak(twoWeeks, today: date(2027, 1, 4, hour: 9), calendar: prague)) == 14)

        let later = TrainingPlan(kind: .seasonBreak, start: date(2026, 12, 28), weeks: nil)
        let preseason = TrainingPlan(kind: .preseason, start: date(2026, 12, 7), weeks: 5)
        let notYet = empty.recordingBreak(later, today: date(2026, 12, 20, hour: 9), calendar: prague) == empty
        let otherPlan = empty.recordingBreak(preseason, today: date(2026, 12, 20, hour: 9), calendar: prague) == empty
        let noPlan = empty.recordingBreak(nil, today: date(2026, 12, 20, hour: 9), calendar: prague) == empty
        #expect(notYet)
        #expect(otherPlan)
        #expect(noPlan)

        let first = empty.recordingBreak(TrainingPlan(kind: .seasonBreak, start: date(2026, 11, 2), weeks: 1),
                                         today: date(2026, 11, 20, hour: 9), calendar: prague)
        #expect(count(first) == 7)
        #expect(count(first.recordingBreak(open, today: date(2026, 12, 20, hour: 9), calendar: prague)) == 21)

        let merged = AchievementLedger.merge(empty, first) ?? empty
        #expect(count(merged) == 7)
        #expect(LadderKind.allCases.allSatisfy { $0.rawValue != AchievementLedger.breakDaysKey })
    }

    @Test func theNoteNamesTheBreakAmongThePauses() throws {
        let ledger = monthLedger(november, [ChallengeRecord(kind: "mobility", target: 6)])
        let plan = TrainingPlan(kind: .seasonBreak, start: date(2026, 11, 16), weeks: nil)
        let report = evaluate(AchievementInput(today: date(2026, 11, 28, hour: 12), saved: [:], plan: plan, ledger: ledger))
        let mobility = try #require(report.challenges.challenges.first)
        // 16–28 November is 13 days; 6 × 17/30 = 3.4 → 4.
        #expect(mobility.target == 4)
        #expect(mobility.plannedTarget == 6)
        #expect(mobility.pausedDays == 13)
        let expected: [AppLanguage: String] = [
            .en: "Adjusted for 13 days of illness, pain or a break.",
            .cs: "Upraveno: 13 dní s nemocí, bolestí nebo pauzou.",
            .de: "Angepasst: 13 Tage krank, mit Schmerzen oder in der Pause.",
            .fr: "Ajusté : 13 jours malade, avec une douleur ou en pause.",
            .es: "Ajustado: 13 días con enfermedad, dolor o parón.",
            .pl: "Dostosowano: 13 dni choroby, bólu lub przerwy."
        ]
        for language in AppLanguage.allCases {
            let line = mobility.pauseLine(L10n.motivation(language)) ?? ""
            #expect(line == expected[language] ?? "-")
        }
    }
}
