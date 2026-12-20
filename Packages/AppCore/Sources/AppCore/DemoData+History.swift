import Foundation

extension DemoData {
    /// Days of history the demo holds: about three months, so a habit or a match pattern has the 8 cases per group
    /// `PatternTest` asks for, and the sleep regularity its 44 nights.
    static let historyDays = 90

    /// The last five weeks, where the demo's other screens set up their own state; older mornings may be missing.
    static let demoRecentDays = 35

    /// Older weeks of an amateur player: two team sessions (the Tuesday and the Thursday before) and a match on the Saturday,
    /// every seventh day back from the match 31 days ago (LOAD.md: "2-4 team sessions + 1 match a week"). The player was
    /// ill in two of them (`demoIllDays`) and still trained on most days.
    static let olderPlan: [(daysAgo: Int, kind: SessionKind, effort: Int, seed: UInt64)] = {
        var plan: [(daysAgo: Int, kind: SessionKind, effort: Int, seed: UInt64)] = []
        // Seeds whose recordings lie inside the amateur ranges of `DemoDataTests.demoSessionsLookLikeAnAmateur`, with room to spare.
        var matchSeeds: [UInt64] = [102, 103, 104, 105, 107, 108, 109, 110, 111]
        var trainingSeeds: [UInt64] = [100, 106, 112, 113, 114, 115, 117, 118, 119, 120, 121, 122, 123, 124, 126, 128, 129]
        for match in stride(from: 87, through: 31, by: -7) {
            for (extra, kind) in [(4, SessionKind.training), (2, .training), (0, .match)] where match + extra < historyDays {
                let seed = kind == .match ? matchSeeds.removeFirst() : trainingSeeds.removeFirst()
                plan.append((match + extra, kind, kind == .match ? 6 + Int(seed % 3) : 5 + Int(seed % 2), seed))
            }
        }
        return plan
    }()

    /// The match whose watch lost the GPS for a third of the time (screen "GPS: weak").
    static let weakGPSDaysAgo = 59

    /// What the player entered after the older matches, 11 a side; one of them a friendly. With the three results of the last four
    /// weeks that is five wins, five losses and two draws, so the rating by result shows the wins and the losses and hides the draws.
    static let olderDiaryPlan: [Int: (opponent: String, goalsFor: Int, goalsAgainst: Int, diary: MatchDiary)] = [
        31: ("TJ Start Lhota", 0, 1, MatchDiary(minutesPlayed: 90, position: .midfielder, goals: 0, assists: 0, rating: 5, isHome: false, enjoyment: 2)),
        38: ("FK Meteor Vranov", 3, 0, MatchDiary(minutesPlayed: 90, position: .midfielder, goals: 1, assists: 1, rating: 8, isHome: true, enjoyment: 5,
                                           shotsOnTarget: 4)),
        45: ("SK Javorník B", 0, 2, MatchDiary(minutesPlayed: 75, position: .midfielder, goals: 0, assists: 0, rating: 5, isHome: false, enjoyment: 2)),
        52: ("FK Spartak Doubrava", 2, 1, MatchDiary(minutesPlayed: 90, position: .midfielder, goals: 0, assists: 1, rating: 7, isHome: true, enjoyment: 4)),
        59: ("TJ Družstevník Podhradí", 1, 3, MatchDiary(minutesPlayed: 90, position: .midfielder, goals: 0, assists: 0, rating: 5, isHome: false, enjoyment: 3)),
        66: ("FC Viktorie Brod", 2, 2, MatchDiary(minutesPlayed: 82, position: .midfielder, goals: 1, assists: 0, rating: 7, isHome: true, enjoyment: 4)),
        73: ("TJ Slavoj Krásná", 4, 1, MatchDiary(minutesPlayed: 90, position: .midfielder, goals: 2, assists: 0, rating: 9, isHome: false, type: .friendly, enjoyment: 5)),
        80: ("FK Dubina", 1, 0, MatchDiary(minutesPlayed: 90, position: .midfielder, goals: 0, assists: 0, rating: 7, isHome: false, enjoyment: 4)),
        87: ("SK Olšany", 0, 1, MatchDiary(minutesPlayed: 90, position: .midfielder, goals: 0, assists: 0, rating: 6, isHome: true, enjoyment: 3)),
    ]

    /// The fixtures of the older matches: the same made-up clubs as the future ones, the other leg.
    static let olderFixtures: [(day: Int, hour: Int, minute: Int, opponent: String, home: Bool)] = [
        (-38, 10, 0, "FK Meteor Vranov", true), (-45, 10, 0, "SK Javorník B", false), (-52, 10, 0, "FK Spartak Doubrava", true),
        (-59, 10, 0, "TJ Družstevník Podhradí", false), (-66, 10, 0, "FC Viktorie Brod", true), (-73, 10, 0, "TJ Slavoj Krásná", false),
        (-80, 10, 0, "FK Dubina", false), (-87, 10, 0, "SK Olšany", true),
    ]

    /// Drops the GPS fixes of two stretches, one in each half, so the share of the active time with a usable position falls
    /// to about two thirds.
    static func dropFixes(_ record: inout SessionRecord) {
        let lost: [ClosedRange<Double>] = [1000...1900, 4300...5200]
        record.locations.removeAll { sample in lost.contains { $0.contains(sample.time) } }
    }
}
