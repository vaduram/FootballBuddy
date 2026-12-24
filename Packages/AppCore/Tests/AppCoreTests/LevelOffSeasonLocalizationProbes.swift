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
private func probe(_ f: (BreakGoal) -> String) -> [String] { BreakGoal.allCases.map(f) }
private func probe(_ f: (BreakMix) -> String) -> [String] { BreakMix.allCases.map(f) }
private func probe(_ f: (BreakFocus) -> String) -> [String] { BreakFocus.allCases.map(f) }
private func probe(_ f: (BreakPlace) -> String) -> [String] { BreakPlace.allCases.map(f) }
private func probe(_ f: (BreakSport) -> String) -> [String] { BreakSport.allCases.map(f) }
private func probe(_ f: (BreakTest) -> String) -> [String] { BreakTest.allCases.map(f) }
private func probe(_ f: (BreakPhase) -> String) -> [String] { BreakPhase.allCases.map(f) }
private func probe(_ f: (BreakSlot) -> String) -> [String] { BreakSlot.allCases.map(f) }
private func probe(_ f: (BreakPhase, Int) -> String) -> [String] { BreakPhase.allCases.map { f($0, i1) } + Probe.counts.map { f(.block, $0) } }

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
            "useEstimate": probe(s.useEstimate),
            "emptyWeek": probe(s.emptyWeek),
        ]
    }

    static func fields(of s: BreakStrings) -> [String: [String]] {
        [
            "title": probe(s.title),
            "stepOf": probe(s.stepOf),
            "next": probe(s.next),
            "back": probe(s.back),
            "start": probe(s.start),
            "datesQuestion": probe(s.datesQuestion),
            "lastMatch": probe(s.lastMatch),
            "teamStart": probe(s.teamStart),
            "firstMatch": probe(s.firstMatch),
            "datesFooter": probe(s.datesFooter),
            "goalQuestion": probe(s.goalQuestion),
            "goalTitle": probe(s.goalTitle),
            "goalDetail": probe(s.goalDetail),
            "focusQuestion": probe(s.focusQuestion),
            "focusTitle": probe(s.focusTitle),
            "focusDetail": probe(s.focusDetail),
            "focusHint": probe(s.focusHint),
            "mixQuestion": probe(s.mixQuestion),
            "mixTitle": probe(s.mixTitle),
            "mixDetail": probe(s.mixDetail),
            "weakerFoot": probe(s.weakerFoot),
            "weakerFootDetail": probe(s.weakerFootDetail),
            "daysQuestion": probe(s.daysQuestion),
            "daysValue": probe(s.daysValue),
            "weekdaysHint": probe(s.weekdaysHint),
            "minutesQuestion": probe(s.minutesQuestion),
            "minutesValue": probe(s.minutesValue),
            "placesQuestion": probe(s.placesQuestion),
            "placeTitle": probe(s.placeTitle),
            "sportQuestion": probe(s.sportQuestion),
            "sportNone": probe(s.sportNone),
            "sportTitle": probe(s.sportTitle),
            "sportPerWeek": probe(s.sportPerWeek),
            "sportFooter": probe(s.sportFooter),
            "awayQuestion": probe(s.awayQuestion),
            "awayFooter": probe(s.awayFooter),
            "testQuestion": probe(s.testQuestion),
            "testTitle": probe(s.testTitle),
            "testFooter": probe(s.testFooter),
            "previewTitle": probe(s.previewTitle),
            "phaseTitle": probe(s.phaseTitle),
            "phaseNote": probe(s.phaseNote),
            "weeksCount": probe(s.weeksCount),
            "endsAt": probe(s.endsAt),
            "openEnded": probe(s.openEnded),
            "slotTitle": probe(s.slotTitle),
            "timelineHeader": probe(s.timelineHeader),
            "thisWeekHeader": probe(s.thisWeekHeader),
            "testThisWeek": probe(s.testThisWeek),
            "editAnswers": probe(s.editAnswers),
            "planIt": probe(s.planIt),
            "offerLighter": probe(s.offerLighter),
            "weekGoesOn": probe(s.weekGoesOn),
            "reason": probe(s.reason),
            "noteFreeDay": probe(s.noteFreeDay),
            "noteWeekDone": probe(s.noteWeekDone),
            "noteRecoveryWeek": probe(s.noteRecoveryWeek),
            "reasonTeamPreseason": probe(s.reasonTeamPreseason),
            "basis": probe(s.basis),
            "startsOn": probe(s.startsOn),
            "endsBeforeMatch": probe(s.endsBeforeMatch),
            "weekRest": probe(s.weekRest),
            "weekAway": probe(s.weekAway),
            "reasonDayDemanding": probe(s.reasonDayDemanding),
            "reasonDayOther": probe(s.reasonDayOther),
            "reasonDayFree": probe(s.reasonDayFree),
            "reasonDayRestWeek": probe(s.reasonDayRestWeek),
        ]
    }
}
