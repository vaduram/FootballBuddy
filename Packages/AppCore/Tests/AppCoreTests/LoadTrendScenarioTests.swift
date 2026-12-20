@testable import AppCore
import Foundation
import Testing

/// The rolling 7 days against the usual week, the extras on top, under-load and add-back, and the weekly
/// review's load section (LOAD.md 3.2, 3.7; PLANNING.md R13; WEEKLY_REVIEW.md) across many histories: each
/// window holds what it says, the bands agree with the percent shown, and the review repeats Today's numbers.
struct LoadTrendScenarioTests {
    let calendar = LoadScenario.calendar()
    let now = LoadScenario.now
    /// Saturday 2026-11-28 00:00 UTC.
    let today = Date(timeIntervalSince1970: 1_795_824_000)

    func day(_ offset: Int, hour: Double = 0) -> Date {
        today.addingTimeInterval(Double(offset) * 86_400 + hour * 3600)
    }

    func randomSessions(_ r: inout LoadScenarioRandom, from first: Int = -60, count: ClosedRange<Int> = 0...40) -> [SessionSummary] {
        (0..<r.int(count)).map { _ in
            let offset = r.int(first...0)
            let hour = offset == 0 ? r.double(0...9.9) : r.double(0...23.9)
            return LoadScenario.summary(start: day(offset, hour: hour), kind: r.chance(0.2) ? .match : .training,
                                        effort: r.chance(0.8) ? r.int(1...10) : nil, minutes: r.double(10...110))
        }
    }

    func trend(_ sessions: [SessionSummary]) -> LoadTrend {
        ReadinessCalculator.loadTrend(sessions, now: now, calendar: calendar)
    }

    // MARK: The windows (LOAD.md 3.2, phase a)

    /// The last 7 days hold the load from 6 days ago to today, rated or estimated; the usual is a quarter of days 8–35
    /// back, once the history reaches into the first of those weeks.
    @Test func windowsHoldWhatTheySay() {
        var r = LoadScenarioRandom(3001)
        for _ in 0..<300 {
            let first = r.int(-60 ... -1)
            let sessions = randomSessions(&r, from: first)
            let t = trend(sessions)
            let recent = sessions.filter { $0.startDate >= day(-6) && $0.startDate < day(1) }
            let usualWindow = sessions.filter { $0.startDate >= day(-34) && $0.startDate < day(-6) }
            let typical = LoadCalibration()
            #expect(abs(t.lastSevenDays - recent.map(typical.load).reduce(0) { $0 + $1.load }) < 1e-9)
            #expect(t.estimated == recent.map(typical.load).filter(\.isEstimated).count)
            let reaches = sessions.contains { $0.startDate < day(-27) }
            if reaches {
                #expect(abs((t.usual ?? -1) - usualWindow.map(typical.load).reduce(0) { $0 + $1.load } / 4) < 1e-9)
                #expect(t.estimatedInUsual == usualWindow.map(typical.load).filter(\.isEstimated).count)
            } else {
                let none: Double? = nil
                #expect(t.usual == none)
            }
            #expect(t.lastSevenDays >= 0)
            if let ratio = t.ratio { #expect(ratio >= 0 && ratio.isFinite) }
        }
    }

    /// A rated session moves only the window it falls in, and the ratio the right way.
    @Test func aSessionMovesOnlyItsOwnWindow() {
        var r = LoadScenarioRandom(3002)
        for _ in 0..<300 {
            let sessions = randomSessions(&r, from: -50, count: 5...40) + [LoadScenario.summary(start: day(-40), effort: 5, minutes: 60)]
            let before = trend(sessions)
            let offset = r.int(-45...0)
            let extra = LoadScenario.summary(start: day(offset, hour: offset == 0 ? 8 : 12), effort: r.int(1...10), minutes: r.double(10...100))
            let after = trend(sessions + [extra])
            let load = extra.load ?? 0
            switch offset {
            case -6...0:
                #expect(abs(after.lastSevenDays - before.lastSevenDays - load) < 1e-9)
                #expect(after.usual == before.usual)
                if let a = after.ratio, let b = before.ratio { #expect(a > b) }
            case -34 ... -7:
                #expect(after.lastSevenDays == before.lastSevenDays)
                #expect(abs((after.usual ?? 0) - (before.usual ?? 0) - load / 4) < 1e-9)
                if let a = after.ratio, let b = before.ratio { #expect(a <= b) }
            default:
                // After a break the share of the usual week before it reads the weeks before the break, however far back.
                var changed = after
                changed.returnShare = before.returnShare
                #expect(changed == before)
            }
        }
    }

    // MARK: Advice vs data: the bands and the percent shown

    /// History with a usual week of exactly 1000 and the given load in the last 7 days.
    func history(lastSevenDays: Double) -> [SessionSummary] {
        [-8, -15, -22, -29].map { LoadScenario.summary(start: day($0, hour: 18), effort: 10, minutes: 100) }
            + (lastSevenDays > 0 ? [LoadScenario.summary(start: day(-1, hour: 18), effort: 10, minutes: lastSevenDays / 10)] : [])
    }

    /// "Heavy week: 130 %" next to "Usual week: 130 %" would contradict itself: above and below are judged on
    /// the whole percent the player reads, everywhere the ratio is shown.
    @Test func bandsAgreeWithThePercentShown() {
        for step in 0...4000 {
            let ratio = Double(step) / 2000
            let t = LoadTrend(lastSevenDays: ratio * 1000, usual: 1000)
            let percent = Int(((t.ratio ?? 0) * 100).rounded())
            #expect(t.percent == percent)
            #expect(t.isWellAbove == (percent > 130), "\(ratio) reads \(percent) %")
            #expect(t.isWellBelow == (percent < 70), "\(ratio) reads \(percent) %")
        }
        let unknown = LoadTrend(lastSevenDays: 500, usual: nil)
        #expect(!unknown.isWellAbove && !unknown.isWellBelow)
        let empty = LoadTrend(lastSevenDays: 500, usual: 0)
        let noPercent: Int? = nil
        #expect(empty.percent == noPercent)
        #expect(!empty.isWellAbove)
    }

    @Test func loadInsightHeadlineMatchesItsPercent() throws {
        let t = L10n.insights(.en)
        for load in [0.0, 500, 694, 696, 700, 1000, 1294, 1296, 1300, 1304, 1306, 1310, 2500] {
            let input = PersonalInsightInput(today: now, sessions: history(lastSevenDays: load))
            let insight = try #require(PersonalInsights.insight("load", input, calendar: calendar, language: .en))
            let percent = Int((load / 10).rounded())
            let expected = percent > 130 ? t.ldAbove(percent) : percent < 70 ? t.ldBelow(percent) : t.ldUsual(percent)
            #expect(insight.headline == expected, "\(load)")
            #expect(insight.meaning.contains(t.ldMeaningAbove) == (percent > 130))
            let week = insight.numbers.first { $0.id == "week" }
            let weekValue = week?.value, weekUsual = week?.usual
            let quotedWeek = "\(Int(load.rounded()))", quotedUsual = t.usually("1000")
            #expect(weekValue == quotedWeek)
            #expect(weekUsual == quotedUsual)
            let advice = try #require(PersonalInsights.insight("dayAdvice", input, calendar: calendar, language: .en))
            let number = advice.numbers.first { $0.id == "load" }
            let numberValue = number?.value, quotedPercent = "\(percent) %"
            let caution = number?.tone == .caution
            #expect(numberValue == quotedPercent)
            #expect(caution == (percent > 130))
            for language in AppLanguage.allCases {
                let other = try #require(PersonalInsights.insight("load", input, calendar: calendar, language: language))
                #expect(LoadScenario.numbers(other.headline) == ["\(percent)"], "\(language): \(other.headline)")
            }
        }
    }

    /// The day advice says "well above your usual week" only when the percent shown is above 130.
    @Test func wellAboveReasonMatchesThePercent() {
        let s = L10n.strings(.en)
        for load in [1200.0, 1300, 1304, 1306, 1400, 2000] {
            let trend = trend(history(lastSevenDays: load))
            let percent = Int((load / 10).rounded())
            let context = DayContext(today: now, lastMatch: nil, nextMatch: day(4, hour: 15), readiness: .init(level: .green, components: []),
                                     lastNightHours: 8, load: trend)
            let advice = DayPlanner.advise(context, calendar: calendar, language: .en)
            #expect(advice.reasons.contains(s.reasonLoadWellAbove) == (percent > 130), "\(load): \(advice.reasons)")
            if percent > 130 { #expect(advice.type.intensity <= TrainingType.moderate.intensity) }
        }
    }

    // MARK: Extras logged from the library (WorkoutLoad.swift)

    @Test func ratedExtrasCountLikeRatedSessions() {
        var r = LoadScenarioRandom(3003)
        for _ in 0..<200 {
            let sessions = randomSessions(&r)
            let base = ReadinessCalculator.loadTrend(sessions, calibration: LoadCalibration(), extras: [], now: now, calendar: calendar)
            let log = (0..<r.int(0...12)).map { _ in
                ActivityLogEntry(day: day(r.int(-40...0), hour: r.double(0...9.9)), kind: .gymStrength, done: r.chance(0.85),
                                 minutes: r.chance(0.1) ? nil : r.int(0...90), effort: r.chance(0.2) ? nil : r.int(0...10))
            }
            let adjusted = ReadinessCalculator.loadTrend(sessions, calibration: LoadCalibration(), extras: log, now: now, calendar: calendar)
            let counted = log.filter { $0.done && ($0.minutes ?? 0) > 0 && $0.effort != nil }
            let extraLoads = WorkoutLoad.sessionLoads(log)
            func sum(_ from: Int, _ to: Int) -> Double {
                extraLoads.filter { $0.start >= day(from) && $0.start < day(to) }.reduce(0.0) { $0 + $1.load }
            }
            #expect(abs(adjusted.lastSevenDays - base.lastSevenDays - sum(-6, 1)) < 1e-9)
            if let usual = base.usual {
                #expect(abs((adjusted.usual ?? 0) - usual - sum(-34, -6) / 4) < 1e-9)
            }
            #expect(adjusted.estimated == base.estimated)
            #expect(adjusted.lastSevenDays >= base.lastSevenDays)

            let loads = WorkoutLoad.sessionLoads(log)
            #expect(loads.count == counted.count)
            for (load, entry) in zip(loads, counted) {
                #expect(load.end == entry.day)
                #expect(abs(load.end.timeIntervalSince(load.start) - Double(entry.minutes ?? 0) * 60) < 1e-6)
                #expect(load.source == .rated)
                #expect(load.load == Double((entry.effort ?? 0) * (entry.minutes ?? 0)))
                #expect(load.intensity == LoadCalibration.intensity(effort: entry.effort, heartRate: nil, kind: .training,
                                                                    minutes: Double(entry.minutes ?? 0)))
            }
            #expect(WorkoutLoad.sessionLoads(log).map(\.id) == loads.map(\.id))
        }
    }

    // MARK: Under-load and add-back (LOAD.md 3.7, PLANNING.md R13)

    @Test func underLoadSweep() {
        var r = LoadScenarioRandom(3004)
        for _ in 0..<400 {
            let loads = (0..<r.int(0...12)).map { _ in
                LoadScenario.load(end: day(r.int(-20...0), hour: r.double(0...9.9)), load: r.double(0...700), intensity: .moderate)
            }
            let usual: Double? = r.chance(0.1) ? nil : r.chance(0.05) ? 0 : r.double(100...2500)
            let result = TrainingAdjustment.underLoaded(loads, usualWeek: usual, now: now, calendar: calendar)
            let sum = loads.filter { $0.start >= day(-13) && $0.start <= now }.reduce(0) { $0 + $1.load }
            #expect(result == ((usual ?? 0) > 0 && sum < 0.7 * (usual ?? 0) * 2))
            // More load never makes it under-loaded; a larger usual week never takes it away.
            let more = loads + [LoadScenario.load(end: day(-r.int(0...13), hour: 9), load: r.double(1...500), intensity: .easy)]
            if !result { #expect(!TrainingAdjustment.underLoaded(more, usualWeek: usual, now: now, calendar: calendar)) }
            if result, let usual {
                #expect(TrainingAdjustment.underLoaded(loads, usualWeek: usual * r.double(1...3), now: now, calendar: calendar))
            }
        }
    }

    /// Work comes back only on a green day with nothing else off, never with the load well above usual,
    /// never after a day marked ill in the window and never during a comeback or break plan.
    @Test func addBackNeedsEverythingQuiet() {
        let levels: [ReadinessLevel] = [.green, .orange, .red, .unknown]
        let trends: [ReadinessTrend?] = [nil, ReadinessTrend(mornings: [.green, .green, .green, .green, .green]),
                                         ReadinessTrend(mornings: [.green, .green, .green, .red, .green]),
                                         ReadinessTrend(mornings: [.orange, .orange, .orange, .green, .green]),
                                         ReadinessTrend(mornings: [.green, .green, .green, .red, .red])]
        for readiness in levels {
            for trend in trends {
                for wellAbove in [false, true] {
                    for underLoaded in [false, true] {
                        let a = TrainingAdjustment.decide(readiness: readiness, trend: trend, loadWellAbove: wellAbove, underLoaded: underLoaded)
                        let quiet = readiness == .green && !wellAbove && !(trend?.lighterWeek ?? false) && !(trend?.redTwoMornings ?? false)
                            && (trend?.mornings.suffix(3).allSatisfy { $0 != .red } ?? true)
                        #expect(a.addBack == (underLoaded && quiet))
                        if a.addBack { #expect(a.step == .none) }
                        let ill = a.respectingBreaks(running: nil, wellness: [WellnessEntry(day: day(-3), fatigue: 3, sleepQuality: 3,
                                                                                             soreness: 3, stress: 3, mood: 3, ill: true)],
                                                     now: now, calendar: calendar)
                        #expect(!ill.addBack)
                        let oldIllness = a.respectingBreaks(running: nil, wellness: [WellnessEntry(day: day(-20), fatigue: 3, sleepQuality: 3,
                                                                                                    soreness: 3, stress: 3, mood: 3, ill: true)],
                                                            now: now, calendar: calendar)
                        #expect(oldIllness.addBack == a.addBack)
                        for plan in [TrainingPlanKind.comeback, .seasonBreak] {
                            #expect(!a.respectingBreaks(running: plan, wellness: [], now: now, calendar: calendar).addBack)
                        }
                    }
                }
            }
        }
    }

    /// With add-back on, a harder day comes only on a green free day at least 3 days from any match, and the
    /// sentence never sits next to "well above your usual week" or a rest-day reason.
    @Test func addBackAdviceSweep() {
        var r = LoadScenarioRandom(3005)
        let tueThu = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        let p = L10n.planning(.en)
        let s = L10n.strings(.en)
        var addedBack = 0
        for _ in 0..<300 {
            let level: ReadinessLevel = r.pick([.green, .green, .orange, .red, .unknown])
            let components = level == .unknown ? [] : (0..<3).map {
                ReadinessComponent(id: "c\($0)", title: "", status: $0 < (level == .red ? 2 : level == .orange ? 1 : 0) ? .deviation : .normal, detail: "")
            }
            let readiness = ReadinessCalculator.readiness(components)
            let load = trend(history(lastSevenDays: r.pick([300, 600, 1000, 1500])))
            let underLoaded = r.chance(0.7)
            var context = DayContext(today: day(r.int(0...6), hour: 9), lastMatch: r.chance(0.5) ? day(-r.int(1...6), hour: 15) : nil,
                                     nextMatch: r.chance(0.5) ? day(r.int(7...12), hour: 15) : nil, readiness: readiness,
                                     lastNightHours: r.double(5...9), load: load)
            if r.chance(0.5) {
                context.schedule = tueThu
                context.teamSession = tueThu.sessions(on: context.today, calendar: calendar).first
            }
            context.adjustment = TrainingAdjustment.decide(readiness: readiness.level, loadWellAbove: load.isWellAbove, underLoaded: underLoaded)
            let advice = DayPlanner.advise(context, calendar: calendar, language: .en)
            guard advice.reasons.contains(p.reasonAddBack) else { continue }
            addedBack += 1
            #expect(advice.type == .main)
            #expect(readiness.level == .green)
            #expect(context.teamSession == nil)
            #expect(!load.isWellAbove)
            #expect(!advice.reasons.contains(s.reasonLoadWellAbove))
            #expect(!advice.reasons.contains { $0.hasPrefix("Rest day due") || $0.hasSuffix("keep today light.") })
            let todayStart = calendar.startOfDay(for: context.today)
            if let next = context.nextMatch { #expect(calendar.startOfDay(for: next).timeIntervalSince(todayStart) >= 3 * 86_400) }
            if let last = context.lastMatch { #expect(todayStart.timeIntervalSince(calendar.startOfDay(for: last)) >= 3 * 86_400) }
        }
        #expect(addedBack > 5)
    }

    // MARK: The weekly review's load section (WEEKLY_REVIEW.md: the same values Today and Trends use)

    /// Random weeks reviewed on Sunday evening: the load, the hard days and their usual are the ones Today
    /// shows that evening; Monday morning's leftover fatigue is the one Today shows on Monday; every
    /// line quotes those numbers in all six languages, and the teaser on Today repeats them.
    @Test func reviewRepeatsTodaysNumbers() throws {
        var r = LoadScenarioRandom(3006)
        let calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: false, maxHeartRate: 190)
        // Sunday 2026-11-29, 19:30 UTC, reviewing Monday 23 to Sunday 29 November.
        let sunday = day(1, hour: 19.5)
        for _ in 0..<25 {
            let sessions = randomSessions(&r, from: -55, count: 5...45).filter { $0.startDate < day(1, hour: 18) }
                + (r.chance(0.5) ? [LoadScenario.summary(start: day(1, hour: 17), effort: r.int(3...9), minutes: 70)] : [])
            let extras = (0..<r.int(0...4)).map { _ in
                ActivityLogEntry(day: day(r.int(-30...1), hour: r.double(6...17)), kind: .gymStrength, done: true,
                                 minutes: r.int(10...60), effort: r.int(2...8))
            }
            var input = WeeklyReviewInput(now: sunday, sessions: sessions, extras: extras, calibration: calibration)
            input.readiness.now = sunday
            let review = WeeklyReview.build(input, calendar: calendar, language: .en)
            #expect(review.week.start == day(-5))
            #expect(review.week.end == day(2))

            let todayTrend = ReadinessCalculator.loadTrend(sessions, calibration: calibration, extras: extras, now: sunday,
                                                           calendar: calendar)
            #expect(isClose(review.load.lastSevenDays, todayTrend.lastSevenDays, tolerance: 1e-6))
            #expect(isClose(review.load.usual ?? -1, todayTrend.usual ?? -1, tolerance: 1e-6))
            #expect(review.load.estimated == todayTrend.estimated && review.load.estimatedInUsual == todayTrend.estimatedInUsual)
            #expect(review.load.pause == todayTrend.pause && review.load.learningWeeksLeft == todayTrend.learningWeeksLeft)
            let todayMemory = TrainingMemory.build(sessions: sessions, calibration: calibration, now: sunday, calendar: calendar,
                                                   extras: WorkoutLoad.sessionLoads(extras))
            #expect(review.hardDays == todayMemory.hardDays.lastSevenDays)
            #expect(review.usualHardDays == todayMemory.hardDays.usualPerWeek)
            let monday = TrainingMemory.build(sessions: sessions, calibration: calibration, now: day(2, hour: 9), calendar: calendar,
                                              extras: WorkoutLoad.sessionLoads(extras))
            #expect(review.fatigue.percent == monday.fatigue.percent)
            #expect(review.fatigue.level == monday.fatigue.level)
            #expect(review.fatigueLine(in: .en) == monday.ledgerLines(language: .en).last)

            let inWeek = sessions.filter { $0.startDate >= day(-5) && $0.startDate < day(2) }
            #expect(review.totals.sessions == inWeek.count)
            #expect(abs(review.totals.minutes - inWeek.reduce(0) { $0 + $1.activeSeconds / 60 }) < 1e-6)
            let ratedInWeek = inWeek.map(calibration.load).reduce(0) { $0 + $1.load }
            let extrasInWeek = extras.filter { $0.day >= day(-5) && $0.day < day(2) }.reduce(0.0) { $0 + Double($1.effort! * $1.minutes!) }
            #expect(abs(review.load.lastSevenDays - ratedInWeek - extrasInWeek) < 1e-6)

            let line = review.hardDaysLine(in: .en)
            let usual = review.usualHardDays.map { $0 == $0.rounded() ? "\(Int($0))" : Format.number($0, digits: 1, language: .en) }
            #expect(LoadScenario.numbers(line) == ["\(review.hardDays)"] + (usual.map { [$0] } ?? []))
            LoadScenario.sameNumbers({ review.hardDaysLine(in: $0) }, "hard-days line")
            LoadScenario.sameNumbers({ review.fatigueLine(in: $0) }, "fatigue line")

            let teaser = WeeklyReview.teaser(sessions: sessions, extras: extras, calibration: calibration, now: sunday, calendar: calendar, language: .en)
            let quoted = ["\(inWeek.count)", "\(Int(review.load.lastSevenDays.rounded()))"]
                + (review.load.usual.map { ["\(Int($0.rounded()))"] } ?? [])
            #expect(LoadScenario.numbers(teaser) == quoted, "\(teaser)")
            LoadScenario.sameNumbers({ WeeklyReview.teaser(sessions: sessions, extras: extras, calibration: calibration, now: sunday, calendar: calendar, language: $0) },
                                     "teaser")
        }
    }

    @Test func emptyWeekReview() {
        var input = WeeklyReviewInput(now: day(1, hour: 20), sessions: [])
        input.readiness.now = day(1, hour: 20)
        let review = WeeklyReview.build(input, calendar: calendar, language: .en)
        #expect(review.load.lastSevenDays == 0)
        let none: Double? = nil
        #expect(review.load.usual == none)
        #expect(review.hardDays == 0)
        #expect(review.fatigue.index == 0)
        #expect(review.fatigueLine(in: .en) == L10n.load(.en).freshnessLow)
        #expect(review.hardDaysLine(in: .en) == "0 hard days this week")
        #expect(review.totals.sessions == 0)
    }

    /// Weeks with a daylight-saving change in Europe/Prague are 167 and 169 hours long; a session late on the
    /// DST Sunday belongs to that week, one just after midnight to the next.
    @Test func reviewWeeksAcrossDaylightSaving() throws {
        let prague = LoadScenario.calendar("Europe/Prague")
        func local(_ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
            prague.date(from: DateComponents(year: 2026, month: m, day: d, hour: h, minute: min))!
        }
        for (month, monday, hours) in [(3, 23, 167.0), (10, 19, 169.0)] {
            let sunday = monday + 6
            let sessions = [
                LoadScenario.summary(start: local(month, monday, 0, 30), effort: 5, minutes: 60),
                LoadScenario.summary(start: local(month, sunday, 23, 0), effort: 7, minutes: 50),
                LoadScenario.summary(start: local(month, sunday + 1, 0, 30), effort: 9, minutes: 60),
                LoadScenario.summary(start: local(month, monday - 1, 23, 30), effort: 9, minutes: 20),
            ]
            var input = WeeklyReviewInput(now: local(month, sunday + 2, 10), sessions: sessions)
            input.readiness.now = input.now
            let review = WeeklyReview.build(input, calendar: prague, language: .en)
            #expect(review.week.start == local(month, monday, 0))
            #expect(abs(review.week.duration / 3600 - hours) < 1e-9)
            #expect(review.totals.sessions == 2)
            #expect(review.load.lastSevenDays == 300 + 350)
            #expect(review.hardDays == 1)
            let trend = ReadinessCalculator.loadTrend(sessions, now: local(month, sunday, 12), calendar: prague)
            #expect(trend.lastSevenDays == 650)
        }
    }
}
