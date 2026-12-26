import Testing
@testable import AppCore

struct OwnSessionNameTests {
    @Test func aNameThePlayerWroteIsKept() {
        #expect(SessionKind.match.ownName(" Cup final ", opponent: "Rovers") == "Cup final")
        #expect(SessionKind.training.ownName("Match", opponent: nil) == "Match")
    }

    @Test(arguments: AppLanguage.allCases) func theStartingNameIsNotTheirs(language: AppLanguage) {
        #expect(SessionKind.match.ownName(SessionKind.match.title(in: language), opponent: nil) == nil)
    }

    @Test func theOpponentIsNotSaidTwice() {
        #expect(SessionKind.match.ownName("Rovers", opponent: "Rovers") == nil)
        #expect(SessionKind.match.ownName("  ", opponent: nil) == nil)
    }
}
