import Foundation

public extension SeasonCalculator {
    /// The matches the "Distance per match" card shows, oldest first: the latest `limit` of the qualifying
    /// matches, so a match without GPS, with partial GPS, imported or short stays out (decisions O8, O9).
    /// `summaries` come newest first.
    static func recentDistanceMatches(_ summaries: [SessionSummary], limit: Int = 8) -> [SessionSummary] {
        Array(qualifyingMatches(summaries).prefix(limit).reversed())
    }
}
