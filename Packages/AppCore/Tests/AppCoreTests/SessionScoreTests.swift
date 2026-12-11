import Foundation
import Testing
@testable import AppCore

struct SessionScoreTests {
    @Test func settingOneSideCompletesTheOther() {
        var details = SessionDetails(name: "Match")
        details.setGoalsFor(2)
        #expect(details.goalsFor == 2)
        #expect(details.goalsAgainst == 0)
        #expect(details.enteredScore?.goalsAgainst == 0)

        var conceded = SessionDetails(name: "Match")
        conceded.setGoalsAgainst(1)
        #expect(conceded.goalsFor == 0)
        #expect(conceded.goalsAgainst == 1)
    }

    @Test func settingASideKeepsTheOtherOne() {
        var details = SessionDetails(name: "Match", goalsFor: 3, goalsAgainst: 2)
        details.setGoalsFor(4)
        #expect(details.goalsAgainst == 2)
        details.setGoalsAgainst(0)
        #expect(details.goalsFor == 4)
    }

    @Test func goalessDrawCanBeEnteredAndCleared() {
        var details = SessionDetails(name: "Match")
        #expect(details.enteredScore == nil)
        #expect(!details.hasScoreInput)
        details.startScore()
        #expect(details.enteredScore?.goalsFor == 0 && details.enteredScore?.goalsAgainst == 0)
        details.clearScore()
        #expect(details.enteredScore == nil)
        #expect(!details.hasScoreInput)
    }

    @Test func halfScoreFromOlderDataIsCompleted() {
        let half = SessionDetails(name: "Match", goalsFor: 2)
        #expect(half.enteredScore == nil)
        #expect(half.hasScoreInput)
        let done = half.completingScore()
        #expect(done.goalsFor == 2 && done.goalsAgainst == 0)
        #expect(SessionDetails(name: "Match").completingScore().enteredScore == nil)
    }

    @Test func oneSideEnteredCountsInTheSeasonRecordOnceCompleted() {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let start = utc.date(from: DateComponents(year: 2026, month: 9, day: 5, hour: 15))!
        var won = SessionDetails(name: "Match")
        won.setGoalsFor(2)
        var lost = SessionDetails(name: "Match")
        lost.setGoalsAgainst(3)
        var drawn = SessionDetails(name: "Match")
        drawn.startScore()
        let summaries = [won, lost, drawn].enumerated().map { index, details -> SessionSummary in
            let record = SessionRecord(kind: .match, startDate: start.addingTimeInterval(Double(index) * 7 * 86_400), details: details)
            let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
            return SessionSummary(record: record, analysis: analysis)
        }
        let season = Season.containing(start, calendar: utc)

        let summary = SeasonCalculator.summary(summaries, season: season, calendar: utc)

        #expect(summary.wins == 1)
        #expect(summary.losses == 1)
        #expect(summary.draws == 1)
    }

    @Test func diaryEntryKeepsACompleteScore() {
        let entry = SessionDetails(name: "Match", goalsFor: 1)
        let saved = MatchDiaryPrefill.applyEntry(entry, to: SessionDetails(name: "Match"))
        #expect(saved.goalsFor == 1 && saved.goalsAgainst == 0)
    }
}

struct LabelledTextTests {
    @Test func frenchPutsASpaceBeforeTheColon() {
        #expect(AppLanguage.fr.labelled("Il te faut", "un ballon") == "Il te faut : un ballon")
        #expect(AppLanguage.en.labelled("You need", "a ball") == "You need: a ball")
        #expect(AppLanguage.cs.labelled("Potřebuješ", "míč") == "Potřebuješ: míč")
    }
}
