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

    @Test func oneNilSideCountsAsWinInTheSeasonOnceCompleted() {
        var details = SessionDetails(name: "Match")
        details.setGoalsFor(2)
        #expect(details.enteredScore.map { $0.goalsFor > $0.goalsAgainst } == true)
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
