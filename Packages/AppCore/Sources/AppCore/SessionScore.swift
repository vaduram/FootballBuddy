import Foundation

/// The match score as one value: it counts as entered only with both sides, which is what the season
/// record, the diary card and the share card need. A side the player never touched shows as 0 in a
/// stepper, so the sides are always written together.
public extension SessionDetails {
    /// Both sides, or `nil` when the player has not entered the score (or only half of it, from older data).
    var enteredScore: (goalsFor: Int, goalsAgainst: Int)? {
        guard let goalsFor, let goalsAgainst else { return nil }
        return (goalsFor, goalsAgainst)
    }

    /// Either side is set, so the score editor shows its steppers.
    var hasScoreInput: Bool { goalsFor != nil || goalsAgainst != nil }

    /// Sets the player's team's goals; a side not entered yet becomes 0, as the stepper showed.
    mutating func setGoalsFor(_ goals: Int) {
        goalsFor = goals
        if goalsAgainst == nil { goalsAgainst = 0 }
    }

    /// Sets the opponent's goals; a side not entered yet becomes 0, as the stepper showed.
    mutating func setGoalsAgainst(_ goals: Int) {
        goalsAgainst = goals
        if goalsFor == nil { goalsFor = 0 }
    }

    /// The player says the score is 0:0 (or starts from it); a side already entered stays.
    mutating func startScore() {
        goalsFor = goalsFor ?? 0
        goalsAgainst = goalsAgainst ?? 0
    }

    mutating func clearScore() {
        goalsFor = nil
        goalsAgainst = nil
    }

    /// A score with one side missing completed with 0 on that side, the way the steppers showed it.
    func completingScore() -> SessionDetails {
        var out = self
        if out.hasScoreInput { out.startScore() }
        return out
    }
}
