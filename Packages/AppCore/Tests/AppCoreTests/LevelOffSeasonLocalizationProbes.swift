@testable import AppCore
import Foundation

// Field probes for the level and off-season tables (LocalizationAuditTests); kept apart so the shared audit file
// only gains the table rows.

private let (i1, i2) = (Probe.ints[0], Probe.ints[1])
private let s1 = Probe.texts[0]

private func probe(_ v: String) -> [String] { [v] }
private func probe(_ f: (Int) -> String) -> [String] { [f(i1)] + Probe.counts.map(f) }
private func probe(_ f: (String) -> String) -> [String] { [f(s1)] }
private func probe(_ f: (String, Int) -> String) -> [String] { [f(s1, i1)] + Probe.counts.map { f(s1, $0) } }
private func probe(_ f: (Int, Int) -> String) -> [String] { [f(i1, i2), f(1, 4), f(2, 4), f(5, 22)] }
private func probe(_ f: (CompetitionLevel) -> String) -> [String] { CompetitionLevel.allCases.map(f) }
private func probe(_ f: (LevelAmbition) -> String) -> [String] { LevelAmbition.allCases.map(f) }

extension LocalizationAuditTests {
    static func fields(of s: TeamLevelStrings) -> [String: [String]] {
        [
            "header": probe(s.header),
            "competition": probe(s.competition),
            "level": probe(s.level),
            "notSet": probe(s.notSet),
            "levelTitle": probe(s.levelTitle),
            "levelExample": probe(s.levelExample),
            "trainingsQuestion": probe(s.trainingsQuestion),
            "timesAWeek": probe(s.timesAWeek),
            "fromSchedule": probe(s.fromSchedule),
            "fromAnswer": probe(s.fromAnswer),
            "levelEstimate": probe(s.levelEstimate),
            "unknownLevel": probe(s.unknownLevel),
            "whyWeAsk": probe(s.whyWeAsk),
            "ambition": probe(s.ambition),
            "ambitionTitle": probe(s.ambitionTitle),
            "ambitionDetail": probe(s.ambitionDetail),
            "baselineTypicalTeam": probe(s.baselineTypicalTeam),
            "nextLevelFolded": probe(s.nextLevelFolded),
            "ownMedian": probe(s.ownMedian),
            "keepUpHint": probe(s.keepUpHint),
        ]
    }
}
