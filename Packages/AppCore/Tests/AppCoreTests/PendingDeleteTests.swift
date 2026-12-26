import Testing
@testable import AppCore

struct PendingDeleteTests {
    private let list = ["a", "b", "c"]

    private func shown(_ state: PendingDelete<String>) -> [String] {
        list.filter { !state.hides($0) }
    }

    @Test func aDeletedItemIsOnlyHiddenUntilItsTimeRunsOut() throws {
        var state = PendingDelete<String>()
        let previous = state.delete("b", key: "b")
        #expect(previous == nil)
        #expect(shown(state) == ["a", "c"])
        let id = try #require(state.pending?.id)
        let finished = state.expire(id)
        let expected: String? = "b"
        #expect(finished == expected)
        let gone = state.pending == nil
        #expect(gone)
    }

    @Test func undoShowsItInItsOldPlace() throws {
        var state = PendingDelete<String>()
        _ = state.delete("b", key: "b")
        let id = try #require(state.pending?.id)
        let back = state.undo()
        let expected: String? = "b"
        #expect(back == expected)
        #expect(shown(state) == list)
        // The old timer has nothing left to finish.
        let late = state.expire(id)
        #expect(late == nil)
    }

    @Test func aSecondDeletionFinishesTheFirstAndTheOldTimerLeavesItAlone() throws {
        var state = PendingDelete<String>()
        _ = state.delete("a", key: "a")
        let first = try #require(state.pending?.id)
        let previous = state.delete("c", key: "c")
        let a: String? = "a"
        #expect(previous == a)
        #expect(shown(state) == ["a", "b"])
        let late = state.expire(first)
        #expect(late == nil)
        let back = state.undo()
        let c: String? = "c"
        #expect(back == c)
    }

    @Test func leavingTheFrontFinishesItOnce() {
        var state = PendingDelete<String>()
        _ = state.delete("a", key: "a")
        let finished = state.finish()
        let again = state.finish()
        let a: String? = "a"
        #expect(finished == a)
        #expect(again == nil)
        let back = state.undo()
        #expect(back == nil)
    }

    @Test func theBarStaysLongerForVoiceOver() {
        #expect(PendingDelete<String>.seconds(voiceOver: false) == 8)
        #expect(PendingDelete<String>.seconds(voiceOver: true) == 30)
    }

    @Test func aRemovedElementGoesBackToItsPlaceOrTheEnd() {
        var parts = ["a", "c"]
        Reinsert.element("b", at: 1, in: &parts)
        #expect(parts == list)
        var shorter = ["a"]
        Reinsert.element("c", at: 2, in: &shorter)
        #expect(shorter == ["a", "c"])
    }
}
