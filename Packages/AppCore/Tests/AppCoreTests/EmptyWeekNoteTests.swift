@testable import AppCore
import Foundation
import Testing

/// The week plan says why it has no extras when only the guessed number of team trainings keeps them out.
struct EmptyWeekNoteTests {
    func note(_ change: (inout AppSettings) -> Void = { _ in }, log: [ActivityLogEntry] = []) -> (week: [PlannedDay], text: String?) {
        var settings = AppSettings()
        settings.suggestExtraActivities = true
        settings.extraActivities = [.easyRun]
        change(&settings)
        let mirror = PhoneMirror(settings: settings, summaries: [], wellness: [], sleepNights: [], restingHeartRate: [],
                                 morningHRV: [], morningHeartRate: [], fixtures: [], warmUps: [], activityLog: log,
                                 painLog: PainLog(entries: [], morningChecks: []), videoTests: PerfData.videoTests,
                                 now: PerfData.now, calendar: PerfData.calendar)
        let week = mirror.weekPlan
        return (week, mirror.day.emptyWeekNote(week, readiness: mirror.readiness, load: mirror.loadTrend,
                                               memory: mirror.loadState.memory, plan: mirror.planSnapshot,
                                               adjustment: mirror.trainingAdjustment, language: .en))
    }

    @Test func aGuessedTeamWeekExplainsTheEmptyPlan() {
        let result = note()
        #expect(result.week.allSatisfy { $0.suggestions.isEmpty })
        #expect(result.text == TeamLevelStrings.strings(.en).emptyWeek(2))
        #expect(result.text?.contains("2 trainings a week") == true)
    }

    @Test func theCompetitionsGuessIsNamedToo() {
        #expect(note { $0.competitionLevel = .upperAmateur }.text
                == TeamLevelStrings.strings(.en).emptyWeek(CompetitionLevel.upperAmateur.defaultTeamSessions))
    }

    @Test func aNumberFromThePlayerNeedsNoExplanation() {
        #expect(note { $0.teamTrainingsPerWeek = 2 }.text == nil)
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 1080), TeamSession(weekday: 5, startMinutes: 1080)])
        #expect(note { $0.schedule = schedule }.text == nil)
    }

    @Test func aWeekWithExtrasOrWithoutTheOptInHasNone() {
        let strength = note { $0.extraActivities = [.easyRun, .gymStrength] }
        #expect(strength.week.contains { !$0.suggestions.isEmpty } && strength.text == nil)
        #expect(note { $0.suggestExtraActivities = false }.text == nil)
        // Nothing picked: a smaller number would not add anything either.
        #expect(note { $0.extraActivities = [] }.text == nil)
    }
}
