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
    @Test func bandsAgreeWithTheVerdictOnDemoData() {
        let now = Date()
        let local = Calendar(identifier: .gregorian)
        let all = RecoveryTrends.all(
            today: now, entries: DemoData.wellness(now: now), nights: DemoData.sleepNights(now: now),
            restingHeartRate: DemoData.restingHeartRate(now: now), hrv: DemoData.morningHRV(now: now), calendar: local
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
                    let items = DemoData.wellness(now: now).first { local.isDate($0.day, inSameDayAs: point.day) }.map {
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
    @Test func everyDayOfTheDemoIsExplained() {
        let now = Date()
        let local = Calendar(identifier: .gregorian)
        let all = RecoveryTrends.all(
            today: now, entries: DemoData.wellness(now: now), nights: DemoData.sleepNights(now: now),
            restingHeartRate: DemoData.restingHeartRate(now: now), hrv: DemoData.morningHRV(now: now), calendar: local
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

    /// The three-month view judges its last four weeks exactly like the four-week charts.
    @Test func longerPeriodKeepsTheLastFourWeeks() throws {
        let entries = (0..<150).map { entry($0, total: $0 % 4 == 0 ? 15 : 19) }
        let nights = (0..<180).map { SleepNight(day: day($0), asleepSeconds: ($0 % 5 == 0 ? 6.2 : 7.6) * 3600) }
        let resting = (0..<180).map { DailyValue(day: day($0), value: $0 % 6 == 0 ? 58 : 52) }
        let hrv = (0..<180).map { DailyValue(day: day($0), value: log($0 % 6 == 0 ? 48 : 62)) }
        let input = ReadinessInput(now: today.addingTimeInterval(4 * 3600), wellness: entries, sleep: nights,
                                   restingHeartRate: resting, morningHRV: hrv)

        let short = RecoveryTrends.all(input, calendar: calendar)
        let long = RecoveryTrends.all(input, calendar: calendar, days: RecoveryTrends.historyDays)

        #expect(long.map(\.id) == short.map(\.id))
        for (four, three) in zip(short, long) {
            let first = try #require(three.points.first)
            #expect(first.day == day(RecoveryTrends.historyDays - 1), "\(three.id)")
            #expect(three.points.count > four.points.count, "\(three.id)")
            #expect(Array(three.points.suffix(four.points.count)) == four.points, "\(three.id)")
        }
    }
}
