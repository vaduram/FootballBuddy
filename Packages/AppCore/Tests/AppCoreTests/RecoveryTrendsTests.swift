@testable import AppCore
import Foundation
import Testing

struct RecoveryTrendsTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    let today = Date(timeIntervalSince1970: 1_795_608_000)

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: -offset, to: calendar.startOfDay(for: today))!
    }

    private func entry(_ offset: Int, total: Int) -> WellnessEntry {
        let base = total / 5, extra = total % 5
        let items = (0..<5).map { base + ($0 < extra ? 1 : 0) }
        return WellnessEntry(day: day(offset), fatigue: items[0], sleepQuality: items[1], soreness: items[2], stress: items[3], mood: items[4])
    }

    @Test func checkInLearnsThenMarksALowMorning() throws {
        var entries = (1...60).map { entry($0, total: $0 % 3 == 0 ? 17 : 19) }
        entries.append(entry(0, total: 12))

        let series = RecoveryTrends.checkIn(today: today, entries: entries, calendar: calendar)

        #expect(series.points.count == RecoveryTrends.windowDays)
        let first = try #require(series.points.first)
        let latest = try #require(series.points.last)
        let firstHasUsual = first.usual != nil
        #expect(firstHasUsual)
        #expect(latest.status == .deviation)
        let usual = try #require(latest.usual)
        #expect(latest.value < usual.lowerBound)
        let verdict = ReadinessCalculator.wellness(today: today, entries: entries, calendar: calendar)
        #expect(latest.status == verdict.status)
        #expect(series.deviations >= 1)
        #expect(series.caption.hasPrefix("Latest below your usual range · off on"))
    }

    /// Decision Z2: the day's note names the evening match and the 3-night shortfall together.
    @Test func anEveningMatchNightWithADebtSaysBoth() throws {
        var nights = (1...30).map { k in
            SleepNight(day: day(k), asleepSeconds: ([28, 21, 14].contains(k) ? 5.8 : k <= 2 ? 6.6 : 7.8) * 3600)
        }
        nights.append(SleepNight(day: day(0), asleepSeconds: 5.7 * 3600))
        let matches = [29, 22, 15, 1].map { PlayedMatch(kickoff: day($0).addingTimeInterval(19 * 3600)) }
        let series = RecoveryTrends.sleep(ReadinessInput(now: today, sleep: nights, matches: matches), calendar: calendar)
        let last = try #require(series.points.last)
        #expect(last.status == .deviation)
        let t = L10n.readiness(.en)
        #expect(last.note == t.recoveryDaySleepExpected + " · " + t.recoverySleepDebt)
    }

    /// Decision R13 (4 Dec 2026): 88 days of sleep judge every day of the four-week chart as the three-month view does.
    @Test func eightyEightDaysOfSleepJudgeTheWholeFourWeekChart() {
        #expect(RecoveryTrends.healthSleepDays == 88)
        // Long nights more than 50 days back move the sleep need of the oldest chart days.
        let nights = (0..<180).map { k in SleepNight(day: day(k), asleepSeconds: (k >= 50 ? 9.0 : k % 3 == 0 ? 6.3 : 7.0) * 3600) }
        let read = nights.filter { $0.day > day(RecoveryTrends.healthSleepDays) }
        let fourWeeks = RecoveryTrends.sleep(ReadinessInput(now: today.addingTimeInterval(4 * 3600), sleep: read), calendar: calendar)
        let threeMonths = RecoveryTrends.sleep(ReadinessInput(now: today.addingTimeInterval(4 * 3600), sleep: nights), calendar: calendar,
                                               days: 91)
        #expect(Array(threeMonths.points.suffix(fourWeeks.points.count)) == fourWeeks.points)
    }

    @Test func firstCheckInsAreStillLearning() throws {
        let entries = (0..<5).map { entry($0, total: 18) }

        let series = RecoveryTrends.checkIn(today: today, entries: entries, calendar: calendar)

        let latest = try #require(series.points.last)
        let learning = latest.usual == nil
        #expect(series.points.count == 5)
        #expect(learning)
        #expect(latest.status == .insufficientData)
        #expect(series.caption == "Learning your usual: needs \(ReadinessCalculator.wellnessMinEntries) check-ins")
    }

    /// The drawn band has to say the same as the rule: a point is off exactly when it is outside it.
    @Test(arguments: TestClocks.days)
    func bandsAgreeWithTheVerdictOnDemoData(_ clock: ClockCase) {
        let now = clock.now
        let local = clock.calendar
        let all = RecoveryTrends.all(
            today: now, entries: DemoData.wellness(now: now, calendar: local), nights: DemoData.sleepNights(now: now, calendar: local),
            restingHeartRate: DemoData.restingHeartRate(now: now, calendar: local), hrv: DemoData.morningHRV(now: now, calendar: local),
            calendar: local
        )

        #expect(all.map(\.id) == ["wellness", "sleep", "restingHR", "hrv"])
        for series in all {
            #expect(!series.points.isEmpty)
            #expect(series.points.contains { $0.usual != nil })
            for (index, point) in series.points.enumerated() {
                guard let usual = point.usual else { continue }
                let deviation = point.status == .deviation
                switch series.id {
                case "wellness":
                    // Off below the band, or for one very low answer (the focal-item rule).
                    let items = DemoData.wellness(now: now, calendar: local).first { local.isDate($0.day, inSameDayAs: point.day) }.map {
                        [$0.fatigue, $0.sleepQuality, $0.soreness, $0.stress, $0.mood]
                    } ?? []
                    if deviation { #expect(point.value <= usual.lowerBound + 1e-9 || items.contains { $0 <= 2 }, "\(point.day)") }
                    if point.status == .expected { #expect(point.value >= usual.lowerBound - 1e-9, "\(point.day)") }
                case "sleep":
                    if point.value <= ReadinessCalculator.acuteShortNightHours { #expect(point.status != .normal, "\(point.day)") }
                case "restingHR":
                    // Off when the 7-day average leaves the band, or on 2 of 3 days above the acute line.
                    if point.value > usual.upperBound { #expect(deviation, "\(point.day)") }
                    if deviation, point.value <= usual.upperBound, let alert = point.alert {
                        let recent = series.points[max(0, index - 2)...index].compactMap(\.measured).filter { $0 > alert }
                        #expect(recent.count >= 2, "\(point.day)")
                    }
                default:
                    if point.value < usual.lowerBound * (1 - 1e-9) { #expect(deviation, "\(point.day)") }
                    if deviation, point.value >= usual.lowerBound, let alert = point.alert, let measured = point.measured {
                        #expect(measured < alert, "\(point.day)")
                    }
                }
            }
        }
    }

    @Test func restingHeartRateJudgesTheWeeklyAverage() throws {
        var values = (7...40).map { DailyValue(day: day($0), value: $0 % 2 == 0 ? 52 : 54) }
        values += (0..<7).map { DailyValue(day: day($0), value: 60) }

        // In the afternoon, when Apple's value for today counts.
        let series = RecoveryTrends.restingHeartRate(today: today.addingTimeInterval(4 * 3600), days: values, calendar: calendar)

        let latest = try #require(series.points.last)
        let measured = try #require(latest.measured)
        #expect(latest.status == .deviation)
        #expect(abs(latest.value - 60) < 1e-9)
        #expect(abs(measured - 60) < 1e-9)
        let usual = try #require(latest.usual)
        #expect(usual.contains(53))
        #expect(series.caption.hasPrefix("7-day average above your usual range"))
    }

    @Test func hrvIsShownInMilliseconds() throws {
        let values = (0..<40).map { DailyValue(day: day($0), value: log(60 + Double($0 % 5))) }

        let series = RecoveryTrends.hrv(today: today, values: values, calendar: calendar)

        let latest = try #require(series.points.last)
        let usual = try #require(latest.usual)
        #expect(latest.value > 55 && latest.value < 70)
        #expect(usual.lowerBound > 55 && usual.upperBound < 70)
        #expect(series.unit == "ms")
    }

    @Test func emptySignalsExplainWhatToDo() {
        let all = RecoveryTrends.all(today: today, entries: [], nights: [], restingHeartRate: [], hrv: [], calendar: calendar)

        #expect(all.allSatisfy { $0.points.isEmpty })
        #expect(all[0].caption.contains("Today tab"))
        #expect(all[1].caption.contains("Apple Health"))
        #expect(all[3].caption.contains("chest strap"))
    }

    @Test func sleepHasTheSevenHourGuideAndOnlyFourWeeks() throws {
        let nights = (0..<60).map { SleepNight(day: day($0), asleepSeconds: 7.5 * 3600) }

        let series = RecoveryTrends.sleep(today: today, nights: nights, calendar: calendar)

        let reference = try #require(series.reference)
        let firstDay = try #require(series.points.first?.day)
        #expect(reference.value == ReadinessCalculator.shortNightHours)
        #expect(series.points.count == RecoveryTrends.windowDays)
        #expect(firstDay == day(RecoveryTrends.windowDays - 1))
        #expect(series.deviations == 0)
    }

    @Test func checkInDaysSayWhyTheyAreOff() throws {
        var entries = (1...60).map { entry($0, total: $0 % 3 == 0 ? 17 : 19) }
        entries.append(entry(0, total: 12))

        let series = RecoveryTrends.checkIn(today: today, entries: entries, calendar: calendar)

        let latest = try #require(series.points.last)
        let usual = try #require(series.points.first { $0.status == .normal && $0.usual?.contains($0.value) == true })
        #expect(latest.note == "Below your usual range")
        #expect(usual.note == "Inside your usual range")

        let learning = RecoveryTrends.checkIn(today: today, entries: (0..<5).map { entry($0, total: 18) }, calendar: calendar)
        #expect(learning.points.allSatisfy { $0.note == "Still learning your usual" })
    }

    @Test func sleepDaysNameTheRuleThatFired() throws {
        let hours = [0: 5.5, 10: 6.3, 20: 9.0]
        let nights = (0..<90).map { SleepNight(day: day($0), asleepSeconds: (hours[$0] ?? 7.5) * 3600) }

        let series = RecoveryTrends.sleep(today: today, nights: nights, calendar: calendar)

        func note(_ offset: Int) -> String? { series.points.first { $0.day == day(offset) }?.note }
        #expect(note(0) == "Short night: 6 h or less")
        #expect(note(10) == "Under 7 h and more than 1 h under your usual")
        #expect(note(20) == "Longer than usual")
        #expect(note(5) == "Inside your usual range")
    }

    @Test func restingHeartRateDayNamesBothRules() throws {
        var values = (7...40).map { DailyValue(day: day($0), value: $0 % 2 == 0 ? 52 : 54) }
        values += (0..<7).map { DailyValue(day: day($0), value: 60) }

        let series = RecoveryTrends.restingHeartRate(today: today.addingTimeInterval(4 * 3600), days: values, calendar: calendar)

        let latest = try #require(series.points.last)
        let note = try #require(latest.note)
        #expect(note.hasPrefix("7-day average above your usual range"))
        #expect(note.contains("on 3 of the last 3 days"))
    }

    /// Every day carries a note, and an off day never reads as inside the range.
    @Test(arguments: TestClocks.days)
    func everyDayOfTheDemoIsExplained(_ clock: ClockCase) {
        let now = clock.now
        let local = clock.calendar
        let all = RecoveryTrends.all(
            today: now, entries: DemoData.wellness(now: now, calendar: local), nights: DemoData.sleepNights(now: now, calendar: local),
            restingHeartRate: DemoData.restingHeartRate(now: now, calendar: local), hrv: DemoData.morningHRV(now: now, calendar: local),
            calendar: local
        )
        let quiet: Set<String?> = [L10n.readiness(.current).recoveryDayInside, L10n.s.recoveryRestingNormal, L10n.s.recoveryHRVNormal,
                                   L10n.readiness(.current).recoveryDayLearning]

        for series in all {
            for point in series.points {
                #expect(point.note?.isEmpty == false, "\(series.id) \(point.day)")
                if point.status == .deviation || point.status == .expected {
                    #expect(!quiet.contains(point.note), "\(series.id) \(point.day): \(point.note ?? "")")
                }
            }
        }
    }

    private func side(_ value: Double, _ band: ClosedRange<Double>) -> Int {
        value < band.lowerBound ? -1 : value > band.upperBound ? 1 : 0
    }

    /// Usual 18 ± 2: a total of 16 is off, so the range printed beside it must not start at 16.
    @Test func checkInRangeIsTheTotalsThatAreNotOff() throws {
        var entries = (1...20).map { entry($0, total: $0 % 2 == 0 ? 17 : 19) }
        entries.append(entry(0, total: 16))

        let series = RecoveryTrends.checkIn(today: today, entries: entries, calendar: calendar)

        let latest = try #require(series.points.last)
        let quoted = series.quote(latest)
        let usual = try #require(quoted.usual)
        #expect(latest.status == .deviation)
        #expect(latest.note == "Below your usual range")
        #expect(quoted.value == 16)
        #expect(usual == 17...20)
        #expect(quoted.digits == 0)
    }

    /// A 7-day average of 57.4 above a range ending at 57 reads "57.4" and "51.0–57.0", not "57" and "51–57".
    @Test func restingHeartRateRangeKeepsTheAverageOnItsSide() throws {
        var values = (8...40).map { DailyValue(day: day($0), value: 54) }
        values += zip(0..<7, [58.0, 57, 58, 57, 58, 57, 57]).map { DailyValue(day: day($0), value: $1) }

        let series = RecoveryTrends.restingHeartRate(today: today.addingTimeInterval(4 * 3600), days: values, calendar: calendar)

        let latest = try #require(series.points.last)
        let quoted = series.quote(latest)
        let usual = try #require(quoted.usual)
        #expect(latest.status == .deviation)
        #expect(quoted.digits == 1)
        #expect(abs(quoted.value - 57.4) < 1e-9)
        #expect(abs(usual.upperBound - 57) < 1e-9)
        #expect(quoted.value > usual.upperBound)
    }

    /// 6.96 h against a line at 7 h is off: "7.0 h" beside "Your usual: 7.0–9.2 h" would say the opposite.
    @Test func sleepRangeKeepsTheNightOnItsSide() throws {
        var nights = (1..<40).map { SleepNight(day: day($0), asleepSeconds: 8.2 * 3600) }
        nights.append(SleepNight(day: day(0), asleepSeconds: 6.96 * 3600))

        let series = RecoveryTrends.sleep(today: today, nights: nights, calendar: calendar)

        let latest = try #require(series.points.last)
        let quoted = series.quote(latest)
        let usual = try #require(quoted.usual)
        #expect(latest.status == .deviation)
        #expect(quoted.digits == 2)
        #expect(abs(quoted.value - 6.96) <= 0.01 + 1e-9)
        #expect(quoted.value < usual.lowerBound)
    }

    /// Printed numbers sit on the same side of the printed range as the exact ones, on every day of the demo.
    @Test(arguments: TestClocks.days)
    func quotedNumbersAgreeWithTheBandOnDemoData(_ clock: ClockCase) {
        let now = clock.now
        let local = clock.calendar
        let all = RecoveryTrends.all(
            today: now, entries: DemoData.wellness(now: now, calendar: local), nights: DemoData.sleepNights(now: now, calendar: local),
            restingHeartRate: DemoData.restingHeartRate(now: now, calendar: local), hrv: DemoData.morningHRV(now: now, calendar: local),
            calendar: local
        )

        for series in all {
            for point in series.points {
                guard let band = point.usual else { continue }
                let quoted = series.quote(point)
                guard let printed = quoted.usual else {
                    Issue.record("\(series.id) \(point.day): no printed range")
                    continue
                }
                #expect(side(quoted.value, printed) == side(point.value, band), "\(series.id) \(point.day)")
                #expect(quoted.digits >= series.digits)
            }
        }
    }

    /// A learned baseline with too few values in the last 7 days: the band stays, the day is not judged.
    @Test func restingHeartRateDayWithFewRecentValuesIsNotJudged() throws {
        var values = (8...40).map { DailyValue(day: day($0), value: $0 % 2 == 0 ? 52 : 54) }
        values += [0, 4].map { DailyValue(day: day($0), value: 53) }

        let series = RecoveryTrends.restingHeartRate(today: today.addingTimeInterval(4 * 3600), days: values, calendar: calendar)

        let latest = try #require(series.points.last)
        let hasUsual = latest.usual != nil
        #expect(latest.status == .insufficientData)
        #expect(hasUsual)
        #expect(latest.note == "Not judged: too few values in the last 7 days")
        #expect(series.caption.hasPrefix("Not judged: too few values in the last 7 days"))
    }

    /// The three-month view judges its last four weeks exactly like the four-week charts.
    @Test func longerPeriodKeepsTheLastFourWeeks() throws {
        let entries = (0..<150).map { entry($0, total: $0 % 4 == 0 ? 15 : 19) }
        let nights = (0..<180).map { SleepNight(day: day($0), asleepSeconds: ($0 % 5 == 0 ? 6.2 : 7.6) * 3600) }
        let resting = (0..<180).map { DailyValue(day: day($0), value: $0 % 6 == 0 ? 58 : 52) }
        let hrv = (0..<180).map { DailyValue(day: day($0), value: log($0 % 6 == 0 ? 48 : 62)) }
        let input = ReadinessInput(now: today.addingTimeInterval(4 * 3600), wellness: entries, sleep: nights,
                                   restingHeartRate: resting, morningHRV: hrv)

        let short = RecoveryTrends.all(input, calendar: calendar)
        let long = RecoveryTrends.all(input, calendar: calendar, days: 91)

        #expect(long.map(\.id) == short.map(\.id))
        for (four, three) in zip(short, long) {
            let first = try #require(three.points.first)
            #expect(first.day == day(91 - 1), "\(three.id)")
            #expect(three.points.count > four.points.count, "\(three.id)")
            #expect(Array(three.points.suffix(four.points.count)) == four.points, "\(three.id)")
        }
    }

    @Test func theWeekIsTheEndOfTheFourWeeksAndCountsItsOwnDays() throws {
        let entries = (0..<60).map { entry($0, total: $0 == 10 ? 8 : 18 + $0 % 3) }
        let input = ReadinessInput(now: today.addingTimeInterval(4 * 3600), wellness: entries)
        let four = RecoveryTrends.checkIn(input, calendar: calendar)
        let week = RecoveryTrends.checkIn(input, calendar: calendar, days: RecoveryTrends.weekDays)
        #expect(week.points == Array(four.points.suffix(7)))
        #expect(four.deviations > 0 && week.deviations == 0)
        #expect(ReadinessScoring.trend(input, calendar: calendar, days: RecoveryTrends.weekDays).points.count <= 7)
    }
}
