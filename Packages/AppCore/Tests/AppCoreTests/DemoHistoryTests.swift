@testable import AppCore
import Foundation
import Testing

/// The demo player's three months (`DemoData.historyDays`). Ranges: docs/research/algorithms/READINESS.md 1.1 (HRV spread),
/// 1.2 (resting heart rate spread), 1.4 (7 to 9 hours), 1.5 (alcohol), 3.8; algorithms/LOAD.md (an amateur week).
struct DemoHistoryTests {
    private static let clocks = TestClocks.days.filter { $0.hour == 12 }
    private let prague = ClockCase(zone: "Europe/Prague", year: 2026, month: 12, day: 9, hour: 12, minute: 0)

    private func summaries(_ clock: ClockCase) -> [SessionSummary] {
        DemoData.library(now: clock.now, calendar: clock.calendar).map {
            SessionSummary(record: $0, analysis: SessionAnalysis(record: $0, settings: AppSettings(), context: AnalysisContext(currentYear: 2026)))
        }
    }

    /// Every personal pattern the app can show for the demo player, with whether its verdict is "clear".
    private func shown(_ clock: ClockCase) -> [(text: String, clear: Bool)] {
        let calendar = clock.calendar
        let now = clock.now
        let sessions = summaries(clock)
        let fixtures = DemoData.fixtures(now: now, calendar: calendar)
        let wellness = DemoData.wellness(now: now, calendar: calendar)
        let nights = DemoData.sleepNights(now: now, calendar: calendar)
        let hrv = DemoData.morningHRV(now: now, calendar: calendar)
        let resting = DemoData.restingHeartRate(now: now, calendar: calendar)
        let morningHeart = DemoData.morningHeartRate(now: now, calendar: calendar)
        let input = PersonalInsightInput(today: now, wellness: wellness, sleep: nights, restingHeartRate: resting, morningHRV: hrv,
                                         sessions: sessions, fixtures: fixtures, morningHeartRate: morningHeart)
        let played = PlayedMatch.from(sessions: sessions, fixtures: fixtures, now: now, calendar: calendar)
        let habits = HabitPatterns.all(wellness: wellness, nights: nights, today: now, calendar: calendar, language: .en, matches: played,
                                       morningHRV: hrv, restingHeartRate: resting, morningHeartRate: morningHeart)
        let r = L10n.readiness(.en)
        let plan = L10n.plan(.en)
        var out: [(String, Bool)] = []
        for insight in PersonalInsights.all(input, calendar: calendar, language: .en) {
            for pattern in insight.patterns where pattern.text.hasSuffix(r.patternClear) || pattern.text.hasSuffix(r.patternHint) {
                out.append((pattern.text, pattern.text.hasSuffix(r.patternClear)))
            }
        }
        for pattern in SleepStages.report(input, calendar: calendar, language: .en).patterns {
            out.append((pattern.text, pattern.text.hasSuffix(r.patternClear)))
        }
        // A habit headline carries no suffix when its difference is clear.
        for habit in habits where habit.hasEnoughData {
            out.append((habit.text, !habit.text.hasSuffix(r.patternHint) && !habit.text.hasSuffix(plan.habitSame)))
            if habit.kind == .outsideStress {
                for line in habit.lines where line.hasSuffix(r.patternHint) || line.hasSuffix(plan.habitSame) { out.append((line, false)) }
            }
        }
        return out
    }

    /// The one pattern the demo builds in is the only one the app calls clear, on every weekday and in every time zone, and
    /// no other pattern shows as a hint.
    @Test(arguments: DemoHistoryTests.clocks)
    func exactlyOnePatternIsClear(_ clock: ClockCase) {
        let patterns = shown(clock)
        let clear = patterns.filter(\.clear)
        #expect(clear.count == 1, "\(clear.map(\.text))")
        #expect(clear.first?.text.hasPrefix("Next-morning heart rate after alcohol") == true, "\(clear.map(\.text))")
        let hints = patterns.filter { !$0.clear && $0.text.hasSuffix(L10n.readiness(.en).patternHint) }
        #expect(hints.isEmpty, "\(hints.map(\.text))")
    }

    /// The built-in difference lies about one standard deviation apart, as the document gives it (READINESS.md 1.2 and 1.5: +6 %
    /// of about 50 bpm against a spread of about 3 bpm).
    @Test func theBuiltInDifferenceIsAboutOneStandardDeviation() {
        let calendar = prague.calendar
        let now = prague.now
        let today = calendar.startOfDay(for: now)
        let drinks = DemoData.demoDrinkEvenings
        let values = DemoData.morningHeartRate(now: now, calendar: calendar).compactMap { value -> (Bool, Double)? in
            guard let offset = calendar.dateComponents([.day], from: value.day, to: today).day,
                  !DemoData.matchDaysAgo.contains(offset + 1), DemoData.demoIllDays[offset] == nil else { return nil }
            return (drinks.contains(offset), value.value)
        }
        let with = values.filter(\.0).map(\.1), without = values.filter { !$0.0 }.map(\.1)
        #expect(with.count >= 12 && without.count >= 40)
        let with0 = Stats(with)!, without0 = Stats(without)!
        let pooled = ((with0.sd * with0.sd + without0.sd * without0.sd) / 2).squareRoot()
        #expect((2.0...4.0).contains(with0.mean - without0.mean), "\(with0.mean - without0.mean) bpm")
        #expect((0.7...1.4).contains((with0.mean - without0.mean) / pooled), "d \((with0.mean - without0.mean) / pooled)")
        #expect((2.5...3.5).contains(without0.sd), "spread \(without0.sd) bpm")
    }

    @Test func theHistoryHoldsThreeMonthsOfAnAmateurWeek() throws {
        let calendar = prague.calendar
        let now = prague.now
        let today = calendar.startOfDay(for: now)
        func daysAgo(_ date: Date) -> Int { calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: today).day ?? -1 }
        let records = DemoData.library(now: now, calendar: calendar)
        let matches = records.filter { $0.kind == .match }
        #expect(DemoData.historyDays == 90)
        #expect(matches.count == 13)
        #expect(records.filter { $0.kind == .training }.count == 21)
        #expect(records.map { daysAgo($0.startDate) }.max() == 89)
        #expect(records.map { daysAgo($0.startDate) }.min() == 0)
        #expect(Set(records.map(\.id)).count == records.count)
        // Every older week: two team sessions and a match.
        for match in stride(from: 87, through: 31, by: -7) {
            let days = records.map { daysAgo($0.startDate) }
            #expect(days.contains(match), "match \(match)")
            for training in [match + 2, match + 4] where training < DemoData.historyDays { #expect(days.contains(training), "training \(training)") }
        }
        // The newest sessions are the ones the other demo screens build on.
        let newest = try #require(records.max { $0.startDate < $1.startDate })
        #expect(newest.id == DemoData.session(kind: .match, startDate: newest.startDate, effort: 7, seed: 18).id && newest.kind == .match)
        // Every match has a result and a diary except the newest.
        #expect(matches.filter { $0.details.opponent == nil }.map { daysAgo($0.startDate) } == [0])
        #expect(matches.compactMap { $0.details.diary?.enjoyment }.count == 9)
        #expect(matches.contains { $0.details.diary?.type == .friendly })
        // The fixtures cover every match.
        let fixtureDays = Set(DemoData.fixtures(now: now, calendar: calendar).map { daysAgo($0.kickoff) })
        #expect(Set(matches.map { daysAgo($0.startDate) }).isSubset(of: fixtureDays))

        let wellness = DemoData.wellness(now: now, calendar: calendar)
        let nights = DemoData.sleepNights(now: now, calendar: calendar)
        let hrv = DemoData.morningHRV(now: now, calendar: calendar)
        #expect((78...90).contains(wellness.count), "\(wellness.count) check-ins")
        #expect((80...90).contains(nights.count), "\(nights.count) nights")
        #expect((66...90).contains(hrv.count), "\(hrv.count) strap mornings")
        #expect(DemoData.restingHeartRate(now: now, calendar: calendar).count == 90)
        // Every one of the last 35 days has all three, and today is what the other demo screens expect.
        for offset in 0..<DemoData.demoRecentDays {
            let day = try #require(calendar.date(byAdding: .day, value: -offset, to: today))
            #expect(wellness.contains { calendar.isDate($0.day, inSameDayAs: day) }, "check-in \(offset)")
            #expect(nights.contains { calendar.isDate($0.day, inSameDayAs: day) }, "night \(offset)")
        }
        let todays = try #require(wellness.first)
        #expect(calendar.isDate(todays.day, inSameDayAs: today) && todays.fatigue == 2 && todays.mood == 3 && todays.ill == nil)
        #expect(nights.first.map { calendar.isDate($0.day, inSameDayAs: today) && $0.hours == 7.4 } == true)
        #expect(wellness.filter { $0.ill == true }.compactMap(\.illness).sorted { $0.rawValue < $1.rawValue } == [.cold, .cold, .wholeBody])
    }

    @Test func theNumbersStayInsideTheRangesTheDocumentsGive() {
        let calendar = prague.calendar
        let now = prague.now
        // READINESS.md 1.4: 7 to 9 hours (consensus), and a night with a drink only a little shorter.
        let nights = DemoData.sleepNights(now: now, calendar: calendar)
        #expect(nights.allSatisfy { (7.0...9.0).contains($0.hours) }, "\(nights.map(\.hours).min() ?? 0) to \(nights.map(\.hours).max() ?? 0) h")
        // READINESS.md 1.2: resting heart rate in the example's 55-59 range or just below, a day-to-day spread near 3 bpm.
        let resting = DemoData.restingHeartRate(now: now, calendar: calendar).map(\.value)
        #expect(resting.allSatisfy { (50.0...60.0).contains($0) })
        #expect((2.0...3.5).contains(Stats(resting)!.sd), "spread \(Stats(resting)!.sd)")
        // READINESS.md 1.1: the day-to-day variation of the HRV is 10 to 20 %.
        let hrv = DemoData.morningHRV(now: now, calendar: calendar).map { exp($0.value) }
        let variation = Stats(hrv)!.sd / Stats(hrv)!.mean
        #expect((0.09...0.20).contains(variation), "variation \(variation)")
        // READINESS.md 3.4: a typical check-in total of 18 to 20.
        let totals = DemoData.wellness(now: now, calendar: calendar).filter { $0.ill != true }.map { Double($0.total) }
        #expect((17.5...20.5).contains(Stats(totals)!.mean), "mean total \(Stats(totals)!.mean)")
    }

    /// One match lost the GPS for a third of its time: "GPS: weak", and out of the season numbers; the others are good.
    @Test func oneMatchHasWeakGPSAndTheOthersAreGood() {
        let all = summaries(prague)
        let matches = all.filter { $0.kind == .match }
        let weak = matches.filter { ($0.gpsShare ?? 1) < SeasonCalculator.minimumGPSShare }
        #expect(weak.count == 1)
        let calendar = prague.calendar
        let weakDay = weak.first.flatMap { calendar.dateComponents([.day], from: calendar.startOfDay(for: $0.startDate),
                                                                   to: calendar.startOfDay(for: prague.now)).day }
        #expect(weakDay == DemoData.weakGPSDaysAgo)
        #expect(matches.filter { ($0.gpsShare ?? 0) >= SeasonCalculator.minimumGPSShare }.count == 12)
        #expect(PlayerRatingCalculator.comparisonMatches(all).count == 12)
    }

    /// The sleep view's regularity: its averages after 7 nights and its variation after 44, with nights to spare.
    @Test func theSleepRegularityHasItsAveragesAndItsVariation() {
        let calendar = prague.calendar
        let report = SleepRegularityCalculator.report(nights: DemoData.sleepNights(now: prague.now, calendar: calendar), profile: SleepProfile(),
                                                      today: prague.now, calendar: calendar)
        #expect(report.nights >= SleepRegularityCalculator.averageNights)
        #expect(report.variationNightsHave >= SleepRegularityCalculator.variationNights)
        #expect(report.averageFallAsleep != nil && report.averageWake != nil)
        #expect((20...75).contains(report.variationMinutes ?? 0), "\(report.variationMinutes ?? -1) min")
    }

    @Test func theHistoryIsTheSameOnEveryRun() {
        let calendar = prague.calendar
        let now = prague.now
        #expect(DemoData.library(now: now, calendar: calendar) == DemoData.library(now: now, calendar: calendar))
        #expect(DemoData.wellness(now: now, calendar: calendar) == DemoData.wellness(now: now, calendar: calendar))
        #expect(DemoData.sleepNights(now: now, calendar: calendar) == DemoData.sleepNights(now: now, calendar: calendar))
        #expect(DemoData.morningHRV(now: now, calendar: calendar) == DemoData.morningHRV(now: now, calendar: calendar))
        #expect(DemoData.morningHeartRate(now: now, calendar: calendar) == DemoData.morningHeartRate(now: now, calendar: calendar))
    }

    /// The demo is built on the main thread when the app starts with `-demo`, and the screenshots are taken seconds later.
    /// Generating is the part bounded here; saving the recordings (their analysis) takes longer and is only printed.
    @Test func theDemoIsGeneratedQuickly() throws {
        let calendar = prague.calendar
        let now = prague.now
        let start = Date()
        let library = DemoData.library(now: now, calendar: calendar)
        print("DEMO library only \(Date().timeIntervalSince(start)) s")
        _ = DemoData.fixtures(now: now, calendar: calendar)
        _ = DemoData.wellness(now: now, calendar: calendar)
        _ = DemoData.sleepNights(now: now, calendar: calendar)
        _ = DemoData.restingHeartRate(now: now, calendar: calendar)
        _ = DemoData.morningHRV(now: now, calendar: calendar)
        _ = DemoData.morningHeartRate(now: now, calendar: calendar)
        _ = DemoData.warmUps(now: now, calendar: calendar)
        _ = DemoData.bodyReadings(now: now, calendar: calendar)
        let seconds = Date().timeIntervalSince(start)
        print("DEMO generation \(seconds) s for \(library.count) sessions")
        // 0.45 s on a quiet machine (debug build); the bound leaves room for the full suite running in parallel. Feeding the
        // fixes through the live recorder, as it was, took 8.7 s here.
        #expect(seconds < 4.0, "\(seconds) s")

        let saving = Date()
        let store = SessionLibrary(store: InMemorySessionStore())
        var settings = AppSettings()
        settings.pitches = DemoData.pitches
        for record in library { try store.save(record, settings: settings, now: now) }
        print("DEMO saving (analysis) \(Date().timeIntervalSince(saving)) s")
    }
}
