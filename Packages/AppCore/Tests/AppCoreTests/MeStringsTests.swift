import Foundation
import Testing
@testable import AppCore

struct MeStringsTests {
    @Test func badgeTileCountsInEveryPluralForm() {
        let cs = [0, 1, 3, 51].map(MeStrings.cs.badges)
        #expect(cs == ["Odznaky", "1 odznak", "3 odznaky", "51 odznaků"])
        let pl = [1, 22, 25].map(MeStrings.pl.badges)
        #expect(pl == ["1 odznaka", "22 odznaki", "25 odznak"])
        let en = [0, 1, 2].map(MeStrings.en.badges)
        #expect(en == ["Badges", "1 badge", "2 badges"])
    }

    @Test func levelsDoNotCountAsBadges() {
        let report = Achievements.evaluate(AchievementInput(today: Date(timeIntervalSince1970: 1_800_000_000)),
                                                  calendar: Calendar(identifier: .gregorian))
        let earned = report.achievements.filter(\.isEarned).count
        #expect(report.badgesEarned == earned)
    }
}
