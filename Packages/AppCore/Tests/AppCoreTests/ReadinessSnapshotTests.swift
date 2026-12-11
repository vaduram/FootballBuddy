@testable import AppCore
import Foundation
import Testing

struct ReadinessSnapshotTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// 07:00 UTC.
    private let morning = Date(timeIntervalSince1970: 1_796_022_000)

    private func readiness() -> Readiness {
        Readiness(level: .orange, components: [
            ReadinessComponent(id: "wellness", title: "Check-in", status: .normal, detail: ""),
            ReadinessComponent(id: "sleep", title: "Sleep", status: .deviation, detail: ""),
            ReadinessComponent(id: "restingHR", title: "Resting heart rate", status: .normal, detail: ""),
            ReadinessComponent(id: "hrv", title: "HRV", status: .insufficientData, detail: ""),
        ])
    }

    private func snapshot(checkInDone: Bool = true, matchInDays: Int? = 2, at now: Date? = nil) -> ReadinessSnapshot {
        let now = now ?? morning
        let match = matchInDays.map {
            ReadinessSnapshot.NextMatch(date: now.addingTimeInterval(Double($0) * 86_400), hasKickoffTime: true,
                                        opponent: "FK Dubina", isHome: true)
        }
        return ReadinessSnapshot(readiness: readiness(), advice: TrainingAdvice(type: .light, reasons: [], tip: ""),
                                 nextMatch: match, load: LoadTrend(lastSevenDays: 1210, usual: 1350),
                                 checkInDone: checkInDone, now: now)
    }

    @Test func mirrorsTheTodayCalculators() {
        let s = snapshot()
        #expect(s.level == .orange)
        #expect(s.signsOff == 1)
        #expect(s.signsCounted == 3)
        #expect(s.adviceType == TrainingType.light.rawValue)
        let ratio = s.loadRatio ?? 0
        #expect(abs(ratio - 1210.0 / 1350.0) < 1e-9)
    }

    @Test func roundTripsThroughData() throws {
        let s = snapshot()
        let decoded = try #require(ReadinessSnapshot.decode(try s.encoded()))
        #expect(decoded == s)
        let garbageRejected = ReadinessSnapshot.decode(Data("nope".utf8)) == nil
        #expect(garbageRejected)
    }

    @Test func yesterdaysSnapshotIsStale() {
        let s = snapshot()
        let laterToday = morning.addingTimeInterval(10 * 3600)
        let tomorrow = morning.addingTimeInterval(20 * 3600)
        #expect(!s.isStale(now: laterToday, calendar: calendar))
        #expect(s.isStale(now: tomorrow, calendar: calendar))
    }

    @Test func sameContentIgnoresTheTimestampWithinADay() {
        let a = snapshot()
        var later = a
        later.generatedAt = morning.addingTimeInterval(3600)
        var nextDay = a
        nextDay.generatedAt = morning.addingTimeInterval(86_400)
        var noCheckIn = later
        noCheckIn.checkInDone = false
        #expect(later.hasSameContent(as: a, calendar: calendar))
        #expect(!nextDay.hasSameContent(as: a, calendar: calendar))
        #expect(!noCheckIn.hasSameContent(as: a, calendar: calendar))
    }

    @Test func daysToTheNextMatch() {
        let inTwo = snapshot(matchInDays: 2).daysToNextMatch(now: morning, calendar: calendar)
        let none = snapshot(matchInDays: nil).daysToNextMatch(now: morning, calendar: calendar)
        let twoDays = 2
        #expect(inTwo == twoDays)
        let noneIsNil = none == nil
        #expect(noneIsNil)
    }

    /// Today's match kicked off at 07:00: two hours later it is over, and the widgets move on to the next one
    /// as Today does (`MatchSchedule.upcoming`), without the app running.
    @Test func aMatchThatIsOverGivesWayToTheFollowingOne() {
        var s = snapshot(matchInDays: 0)
        s.followingMatch = ReadinessSnapshot.NextMatch(date: morning.addingTimeInterval(7 * 86_400), hasKickoffTime: true,
                                                       opponent: "SK Lipová", isHome: false)
        let during = morning.addingTimeInterval(3600)
        let after = morning.addingTimeInterval(2 * 3600)
        let duringOpponent = s.upcomingMatch(now: during, calendar: calendar)?.opponent
        let afterOpponent = s.upcomingMatch(now: after, calendar: calendar)?.opponent
        let dubina: String? = "FK Dubina", lipova: String? = "SK Lipová"
        #expect(duringOpponent == dubina)
        #expect(afterOpponent == lipova)
        let duringDays = s.daysToNextMatch(now: during, calendar: calendar)
        let afterDays = s.daysToNextMatch(now: after, calendar: calendar)
        let today: Int? = 0, inSeven: Int? = 7
        #expect(duringDays == today)
        #expect(afterDays == inSeven)
        #expect(s.relevance(now: during, calendar: calendar) == 90)
        #expect(s.relevance(now: after, calendar: calendar) < 90)

        s.followingMatch = nil
        let none = s.upcomingMatch(now: after, calendar: calendar) == nil && s.daysToNextMatch(now: after, calendar: calendar) == nil
        #expect(none)
    }

    /// An all-day fixture or a date set by hand has no kick-off: the match stays "today" until midnight.
    @Test func aMatchWithoutKickOffTimeLastsTheDay() {
        var s = snapshot(matchInDays: nil)
        s.nextMatch = ReadinessSnapshot.NextMatch(date: morning, hasKickoffTime: false, opponent: nil, isHome: nil)
        let evening = morning.addingTimeInterval(15 * 3600)
        let nextDay = morning.addingTimeInterval(18 * 3600)
        let eveningDays = s.daysToNextMatch(now: evening, calendar: calendar)
        let today: Int? = 0
        #expect(eveningDays == today)
        let gone = s.daysToNextMatch(now: nextDay, calendar: calendar) == nil
        #expect(gone)
    }

    /// A 22:30 kick-off runs past midnight, but after midnight it is yesterday's match, as on Today
    /// (`MatchSchedule.upcoming`): the widgets name the following one, never "match in -1 days" or none at all.
    @Test func aLateKickOffIsOverAtMidnight() {
        var s = snapshot(matchInDays: nil)
        s.nextMatch = ReadinessSnapshot.NextMatch(date: morning.addingTimeInterval(15.5 * 3600), hasKickoffTime: true,
                                                  opponent: "FK Dubina", isHome: true)
        s.followingMatch = ReadinessSnapshot.NextMatch(date: morning.addingTimeInterval(7 * 86_400), hasKickoffTime: true,
                                                       opponent: "SK Lipová", isHome: false)
        let beforeMidnight = morning.addingTimeInterval(16.5 * 3600)
        let afterMidnight = morning.addingTimeInterval(17 * 3600 + 600)
        let beforeOpponent = s.upcomingMatch(now: beforeMidnight, calendar: calendar)?.opponent
        let afterOpponent = s.upcomingMatch(now: afterMidnight, calendar: calendar)?.opponent
        let dubina: String? = "FK Dubina", lipova: String? = "SK Lipová"
        #expect(beforeOpponent == dubina)
        #expect(afterOpponent == lipova)
        let afterDays = s.daysToNextMatch(now: afterMidnight, calendar: calendar)
        let inSix: Int? = 6
        #expect(afterDays == inSix)
    }

    @Test func matchesComeFromTheFixturesElseTheDateSetByHand() {
        let past = AppCore.Fixture(kickoff: morning.addingTimeInterval(-3 * 86_400), opponent: "Old", isHome: true)
        let next = AppCore.Fixture(kickoff: morning.addingTimeInterval(86_400), opponent: "FK Dubina", isHome: true)
        let later = AppCore.Fixture(kickoff: morning.addingTimeInterval(8 * 86_400), hasKickoffTime: false, opponent: "SK Lipová",
                                    isHome: nil)
        let manual = calendar.startOfDay(for: morning.addingTimeInterval(2 * 86_400))
        let fromFixtures = ReadinessSnapshot.matches(fixtures: [later, past, next], manual: manual, now: morning, calendar: calendar)
        let expectedNext: ReadinessSnapshot.NextMatch? = ReadinessSnapshot.NextMatch(next)
        let expectedFollowing: ReadinessSnapshot.NextMatch? = ReadinessSnapshot.NextMatch(later)
        #expect(fromFixtures.next == expectedNext)
        #expect(fromFixtures.following == expectedFollowing)

        let byHand = ReadinessSnapshot.matches(fixtures: [past], manual: manual, now: morning, calendar: calendar)
        let manualMatch: ReadinessSnapshot.NextMatch? = ReadinessSnapshot.NextMatch(date: manual, hasKickoffTime: false,
                                                                                   opponent: nil, isHome: nil)
        #expect(byHand.next == manualMatch)
        let noFollowing = byHand.following == nil
        #expect(noFollowing)

        let nothing = ReadinessSnapshot.matches(fixtures: [past], manual: past.kickoff, now: morning, calendar: calendar)
        let empty = nothing.next == nil && nothing.following == nil
        #expect(empty)
    }

    /// Snapshots from before `followingMatch` existed still decode.
    @Test func olderSnapshotsWithoutTheFollowingMatchDecode() throws {
        var s = snapshot()
        s.followingMatch = nil
        let json = try #require(try JSONSerialization.jsonObject(with: s.encoded()) as? [String: Any])
        let hasKey = json["followingMatch"] != nil
        #expect(!hasKey)
        let decoded = try #require(ReadinessSnapshot.decode(try s.encoded()))
        #expect(decoded == s)
    }

    /// The watch app can be older than the phone's: a level or sign status it does not know reads as unknown or as
    /// not enough data, instead of losing the whole snapshot (the watch widget would keep yesterday's).
    @Test func unknownValuesFromANewerPhoneKeepTheSnapshot() throws {
        let s = snapshot()
        var json = try #require(try JSONSerialization.jsonObject(with: s.encoded()) as? [String: Any])
        json["level"] = "purple"
        var signs = try #require(json["signs"] as? [[String: Any]])
        signs[0]["status"] = "trendingDown"
        json["signs"] = signs
        let decoded = try #require(ReadinessSnapshot.decode(try JSONSerialization.data(withJSONObject: json)))
        #expect(decoded.level == .unknown)
        #expect(decoded.signs[0] == ReadinessSnapshot.Sign(id: "wellness", status: .insufficientData))
        #expect(Array(decoded.signs.dropFirst()) == Array(s.signs.dropFirst()))
        #expect(decoded.adviceType == s.adviceType)
        #expect(decoded.nextMatch == s.nextMatch)
    }

    @Test func smartStackRelevanceFollowsTheDay() {
        let matchDay = snapshot(matchInDays: 0).relevance(now: morning, calendar: calendar)
        let noCheckIn = snapshot(checkInDone: false).relevance(now: morning, calendar: calendar)
        let afternoon = snapshot().relevance(now: morning.addingTimeInterval(8 * 3600), calendar: calendar)
        let stale = snapshot().relevance(now: morning.addingTimeInterval(30 * 3600), calendar: calendar)
        #expect(matchDay > noCheckIn)
        #expect(noCheckIn > afternoon)
        #expect(stale < afternoon || stale == 5)
    }

    @Test func widgetTextsExistInEveryLanguage() {
        for language in AppLanguage.allCases {
            let w = WidgetStrings.strings(language)
            let texts = [w.readiness, w.levelReady, w.levelGoEasier, w.levelEasyDay, w.levelLearning, w.today,
                         w.nextMatch, w.noMatchPlanned, w.checkInPrompt, w.checkInAction, w.openToUpdate,
                         w.signCheckIn, w.signSleep, w.signRestingHR, w.signHRV, w.home, w.away,
                         w.signsOff(1, 4), w.inDays(3), w.versus("X"), w.loadOfUsual(90)]
            #expect(texts.allSatisfy { !$0.isEmpty }, "\(language) has an empty widget text")
        }
    }

    @Test func shortAdviceTitlesFitTheWatchCorner() {
        for language in AppLanguage.allCases {
            let w = WidgetStrings.strings(language)
            let shorts = TrainingType.allCases.map(w.shortAdvice)
            #expect(Set(shorts).count == TrainingType.allCases.count, "\(language): two suggestions share a short title")
            for type in TrainingType.allCases {
                let short = w.shortAdvice(type)
                let full = type.title(in: language)
                #expect(!short.isEmpty && short.count <= WidgetStrings.shortAdviceLimit,
                        "\(language) \(type): \"\(short)\" has \(short.count) characters")
                #expect(short.count <= full.count, "\(language) \(type): \"\(short)\" is longer than \"\(full)\"")
            }
        }
        let english = WidgetStrings.strings(.en).shortAdviceTitle(snapshot())
        #expect(english == "Light day")
    }

    @Test func czechDaysAndMatchLine() {
        let cs = WidgetStrings.strings(.cs)
        #expect(cs.inDays(0) == "dnes")
        #expect(cs.inDays(3) == "za 3 dny")
        #expect(cs.inDays(5) == "za 5 dní")
        let match = ReadinessSnapshot.NextMatch(date: morning, hasKickoffTime: true, opponent: "FK Dubina", isHome: false)
        #expect(cs.matchLine(match, days: 2) == "proti FK Dubina · venku · za 2 dny")
        let en = WidgetStrings.strings(.en)
        #expect(en.level(.red) == "Easy day")
        #expect(en.sign("restingHR") == "Resting HR")
    }

    /// H15: the iPhone widget rises in the morning after yesterday's snapshot and its tap opens the check-in; the watch's
    /// stays at 5 and opens Today.
    @Test func yesterdaysSnapshotRaisesTheIPhoneWidgetInTheMorning() {
        let lastNight = snapshot(at: morning.addingTimeInterval(-11 * 3600))   // 29 Nov 20:00 UTC
        #expect(lastNight.isFromYesterday(now: morning, calendar: calendar))
        #expect(lastNight.relevance(now: morning, calendar: calendar, onPhone: true) == 80)
        #expect(lastNight.relevance(now: morning, calendar: calendar) == 5)
        #expect(ReadinessSnapshot.widgetOpensCheckIn(lastNight, now: morning, calendar: calendar, onPhone: true))
        #expect(!ReadinessSnapshot.widgetOpensCheckIn(lastNight, now: morning, calendar: calendar, onPhone: false))
    }

    /// H15 holds from 05:00 to 10:59, as the existing morning rule.
    @Test func theMorningAfterYesterdaysSnapshotRunsFromFiveToEleven() {
        let lastNight = snapshot(at: morning.addingTimeInterval(-11 * 3600))
        let beforeFive = morning.addingTimeInterval(-2 * 3600 - 60)    // 04:59
        let five = morning.addingTimeInterval(-2 * 3600)               // 05:00
        let beforeEleven = morning.addingTimeInterval(4 * 3600 - 60)   // 10:59
        let eleven = morning.addingTimeInterval(4 * 3600)              // 11:00
        #expect(lastNight.relevance(now: beforeFive, calendar: calendar, onPhone: true) == 5)
        #expect(lastNight.relevance(now: five, calendar: calendar, onPhone: true) == 80)
        #expect(lastNight.relevance(now: beforeEleven, calendar: calendar, onPhone: true) == 80)
        #expect(lastNight.relevance(now: eleven, calendar: calendar, onPhone: true) == 5)
        #expect(!ReadinessSnapshot.widgetOpensCheckIn(lastNight, now: eleven, calendar: calendar, onPhone: true))
    }

    /// Only yesterday's snapshot: one from two days ago stays at 5 and opens Today (decision text "ze včerejška").
    @Test func anOlderSnapshotStaysLow() {
        let twoDaysAgo = snapshot(at: morning.addingTimeInterval(-50 * 3600))   // 28 Nov 05:00 UTC
        #expect(!twoDaysAgo.isFromYesterday(now: morning, calendar: calendar))
        #expect(twoDaysAgo.relevance(now: morning, calendar: calendar, onPhone: true) == 5)
        #expect(!ReadinessSnapshot.widgetOpensCheckIn(twoDaysAgo, now: morning, calendar: calendar, onPhone: true))
    }

    /// A fresh snapshot ranks and opens the same on the iPhone and the watch (the rule before H15).
    @Test func aFreshSnapshotIsTheSameOnPhoneAndWatch() {
        for s in [snapshot(), snapshot(checkInDone: false), snapshot(matchInDays: 0)] {
            for hours in [0.0, 3, 8] {
                let now = morning.addingTimeInterval(hours * 3600)
                #expect(s.relevance(now: now, calendar: calendar, onPhone: true) == s.relevance(now: now, calendar: calendar))
            }
        }
        #expect(ReadinessSnapshot.widgetOpensCheckIn(snapshot(checkInDone: false), now: morning, calendar: calendar, onPhone: true))
        #expect(!ReadinessSnapshot.widgetOpensCheckIn(snapshot(), now: morning, calendar: calendar, onPhone: true))
        #expect(!ReadinessSnapshot.widgetOpensCheckIn(nil, now: morning, calendar: calendar, onPhone: true))
    }

    /// The watch app has no check-in: its widget never promises a tap and never links to `footballbuddy://checkin`.
    @Test func theWatchWidgetDoesNotPromiseACheckIn() {
        let missing = snapshot(checkInDone: false)
        for language in AppLanguage.allCases {
            let strings = WidgetStrings.strings(language)
            let onPhone = strings.matchOrCheckInLine(missing, now: morning, onPhone: true, calendar: calendar)
            let onWatch = strings.matchOrCheckInLine(missing, now: morning, onPhone: false, calendar: calendar)
            #expect(onPhone.contains(strings.checkInAction))
            #expect(onWatch == strings.checkInPrompt)
            #expect(!onWatch.contains(strings.checkInAction))
        }
        #expect(!ReadinessSnapshot.widgetOpensCheckIn(missing, now: morning, calendar: calendar, onPhone: false))
        let en = WidgetStrings.strings(.en)
        #expect(en.matchOrCheckInLine(snapshot(), now: morning, onPhone: false, calendar: calendar)
                == en.matchOrCheckInLine(snapshot(), now: morning, onPhone: true, calendar: calendar))
    }

    /// "Yesterday" is the calendar day in the phone's zone, also on the night the clocks go forward (Prague, 29 Mar 2026):
    /// a snapshot from 23:30 is yesterday's at 05:00, 4.5 hours later.
    @Test func yesterdayIsTheCalendarDayAcrossTheClockChange() throws {
        var prague = Calendar(identifier: .gregorian)
        prague.timeZone = try #require(TimeZone(identifier: "Europe/Prague"))
        let lateEvening = try #require(prague.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 23, minute: 30)))
        let fiveAM = try #require(prague.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 5)))
        let s = snapshot(at: lateEvening)
        #expect(s.isFromYesterday(now: fiveAM, calendar: prague))
        #expect(s.relevance(now: fiveAM, calendar: prague, onPhone: true) == 80)
        #expect(ReadinessSnapshot.widgetOpensCheckIn(s, now: fiveAM, calendar: prague, onPhone: true))
    }

    /// U1: the number is the widget's: none without a score, none on a day marked ill.
    @Test func theShownScoreIsTheWidgetsNumber() {
        var s = snapshot()
        let none: Int? = nil
        #expect(s.shownScore == none)
        s.score = 82
        let shown: Int? = 82
        #expect(s.shownScore == shown)
        #expect(L10n.score(.en).headline(s, widget: WidgetStrings.strings(.en)) == "82 · Go easier")
        s.ill = true
        #expect(s.shownScore == none)
        #expect(L10n.score(.en).headline(s, widget: WidgetStrings.strings(.en)) == "Rest today")
    }
}
