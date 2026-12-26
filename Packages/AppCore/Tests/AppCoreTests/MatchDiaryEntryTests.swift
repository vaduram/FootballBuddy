@testable import AppCore
import Foundation
import Testing

/// Saving the diary sheet must not undo what changed the session while the sheet was open.
struct MatchDiaryEntryTests {
    @Test func savingTheDiaryKeepsAPitchFoundMeanwhile() {
        let opened = SessionDetails(name: "Match")
        var entry = MatchDiaryPrefill.prefill(opened, activeSeconds: 85 * 60, fixture: nil, position: .defender)
        entry.opponent = "FK Dubina"
        entry.goalsFor = 2
        entry.goalsAgainst = 1
        entry.diary?.rating = 7
        entry.notes = "Strong second half"

        let pitch = UUID()
        var current = opened
        current.pitchID = pitch
        current.effort = 8

        let saved = MatchDiaryPrefill.applyEntry(entry, to: current)
        #expect(saved.pitchID == pitch)
        #expect(saved.effort == 8)
        #expect(saved.opponent == "FK Dubina")
        #expect(saved.goalsFor == 2)
        #expect(saved.goalsAgainst == 1)
        #expect(saved.diary?.rating == 7)
        #expect(saved.diary?.minutesPlayed == 85)
        #expect(saved.notes == "Strong second half")
    }

    @Test func goalsMarkedOnTheWatchStartTheDiary() {
        let marks = [SessionMark(time: 60, kind: .goal), SessionMark(time: 90, kind: .shot), SessionMark(time: 900, kind: .goal)]
        let new = MatchDiaryPrefill.prefill(SessionDetails(name: "Match"), activeSeconds: 5400, fixture: nil, position: nil, marks: marks)
        #expect(new.diary?.goals == 2)
        let entered = SessionDetails(name: "Match", diary: MatchDiary(goals: 1))
        let kept = MatchDiaryPrefill.prefill(entered, activeSeconds: 5400, fixture: nil, position: nil, marks: marks)
        #expect(kept.diary?.goals == 1)
    }

    @Test func effortFromTheStepsIsSavedUnlessTheSessionHasOne() {
        var entry = SessionDetails(name: "Match")
        entry.effort = 7
        var current = SessionDetails(name: "Match")
        #expect(MatchDiaryPrefill.applyEntry(entry, to: current).effort == 7)
        current.effort = 5
        #expect(MatchDiaryPrefill.applyEntry(entry, to: current).effort == 5)
    }

    @Test func clearingAFieldInTheSheetClearsIt() {
        var current = SessionDetails(name: "Match", opponent: "Slavoj", goalsFor: 1, goalsAgainst: 1)
        current.attackingDirectionFlipped = true
        var entry = current
        entry.opponent = nil
        entry.goalsFor = nil
        entry.goalsAgainst = nil
        let saved = MatchDiaryPrefill.applyEntry(entry, to: current)
        #expect(saved.opponent == nil)
        #expect(saved.goalsFor == nil)
        #expect(saved.attackingDirectionFlipped == true)
    }
}
