@testable import AppCore
import Foundation
import Testing

/// The effort rating made honest (research Dec 2026, topic 03, decisions C8, P13, Q1): "added later", a session added by
/// hand, the return after a break as a share, one duration in effort × minutes, the label "hard day outside football" and
/// the stability check of the personal time constant.
struct SRPEHonestyTests {
    var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    let now = Date(timeIntervalSince1970: 1_795_900_000)
    var settings: AppSettings {
        var s = AppSettings()
        s.birthYear = 1992
        return s
    }

    // MARK: Added later

    @Test func aRatingIsLateOnlyAfterFortyEightHours() {
        let end = now
        func late(_ hours: Double, effort: Int? = 6) -> Bool {
            LateRating.isLate(effort: effort, ratedAt: end.addingTimeInterval(hours * 3600), sessionEnd: end)
        }
        #expect(!late(0.5))
        #expect(!late(47.9))
        #expect(!late(48))
        #expect(late(48.1))
        #expect(late(24 * 7))
        #expect(!late(100, effort: nil))
        #expect(!LateRating.isLate(effort: 6, ratedAt: nil, sessionEnd: end))
    }

    @Test func aRatingFromTheWatchIsOnTime() throws {
        var record = DemoData.session(kind: .training, startDate: now.addingTimeInterval(-10 * 86_400), effort: 6, seed: 3)
        record.details.effortRatedAt = nil
        let library = SessionLibrary(store: InMemorySessionStore())
        let summary = try library.save(record, settings: settings, now: now)
        #expect(!summary.ratedLate)
        #expect(summary.effortRatedAt == nil)
    }

    @Test func aRatingGivenOnThePhoneDaysLaterIsStampedAndMarked() throws {
        var record = DemoData.session(kind: .training, startDate: now.addingTimeInterval(-5 * 86_400), effort: 6, seed: 3)
        record.details.effort = nil
        let library = SessionLibrary(store: InMemorySessionStore())
        try library.save(record, settings: settings, now: now.addingTimeInterval(-5 * 86_400))

        var details = record.details
        details.effort = 7
        let rated = try library.updateDetails(record.id, details: details, settings: settings, now: now)
        #expect(rated.effortRatedAt == now)
        #expect(rated.ratedLate)
        #expect(isClose(rated.load ?? 0, 7 * record.recordedSeconds / 60))

        // Other details change, the rating and its stamp stay.
        var renamed = try library.store.record(record.id).details
        renamed.name = "Evening"
        let kept = try library.updateDetails(record.id, details: renamed, settings: settings, now: now.addingTimeInterval(3600))
        #expect(kept.effortRatedAt == now)

        // A cleared rating loses its mark.
        var cleared = renamed
        cleared.effort = nil
        let none = try library.updateDetails(record.id, details: cleared, settings: settings, now: now.addingTimeInterval(7200))
        #expect(none.effortRatedAt == nil)
        #expect(!none.ratedLate)
    }

    @Test func aRatingGivenTheSameEveningIsNotMarked() throws {
        var record = DemoData.session(kind: .training, startDate: now.addingTimeInterval(-3 * 3600), effort: 6, seed: 3)
        record.details.effort = nil
        let library = SessionLibrary(store: InMemorySessionStore())
        try library.save(record, settings: settings, now: now.addingTimeInterval(-3600))
        var details = record.details
        details.effort = 5
        let rated = try library.updateDetails(record.id, details: details, settings: settings, now: now)
        #expect(rated.effortRatedAt == now)
        #expect(!rated.ratedLate)
    }

    @Test func theWeeklyLoadCountsTheLateRatedSessionsInFull() {
        var late = LoadScenario.summary(start: now.addingTimeInterval(-2 * 86_400), effort: 6, minutes: 60)
        late.endDate = late.startDate.addingTimeInterval(3600)
        late.effortRatedAt = late.endDate?.addingTimeInterval(72 * 3600)
        let onTime = LoadScenario.summary(start: now.addingTimeInterval(-3 * 86_400), effort: 6, minutes: 60)
        let calibration = LoadCalibration()
        let loads = [late, onTime].map(calibration.load)
        #expect(loads.map(\.ratedLate) == [true, false])
        let trend = ReadinessCalculator.loadTrend(loads: loads, activity: [late.startDate, onTime.startDate], now: now, calendar: utc)
        #expect(trend.lateRated == 1)
        #expect(isClose(trend.lastSevenDays, 720))
    }

    // MARK: Session without the watch

    @Test func aSessionAddedByHandCountsInTheLoadAndStaysOutOfTheCard() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        let start = now.addingTimeInterval(-26 * 3600)
        let summary = try library.addManual(kind: .match, start: start, minutes: 80, effort: 8, settings: settings, now: now)
        #expect(summary.addedByHand == true)
        #expect(summary.kind == .match)
        #expect(isClose(summary.recordedSeconds, 80 * 60))
        #expect(isClose(summary.load ?? 0, 8 * 80))
        #expect(summary.meters == 0)
        #expect(SeasonCalculator.exclusion(summary) == .noGPS)
        #expect(try library.store.summaries().count == 1)

        let load = LoadCalibration().load(summary)
        #expect(load.source == .rated)
        #expect(isClose(load.load, 640))
    }

    @Test func aSessionAddedByHandKeepsItsLengthWithinLimits() {
        let long = ManualSession.record(kind: .training, start: now, minutes: 9_999, effort: 5, now: now)
        #expect(long.recordedSeconds == Double(ManualSession.minutes.upperBound) * 60)
        let short = ManualSession.record(kind: .training, start: now, minutes: 0, effort: 5, now: now)
        #expect(short.recordedSeconds == Double(ManualSession.minutes.lowerBound) * 60)
    }

    @Test func theReviewAsksAboutAPlannedTrainingWithoutARecording() {
        let calendar = Trends.weekCalendar()
        let week = WeeklyReview.reviewedWeek(now: now, calendar: calendar)
        let monday = week.start
        let tuesday = calendar.date(byAdding: .day, value: 1, to: monday)!
        let thursday = calendar.date(byAdding: .day, value: 3, to: monday)!
        let schedule = WeeklySchedule(sessions: [
            TeamSession(weekday: calendar.component(.weekday, from: tuesday), startMinutes: 18 * 60, durationMinutes: 75),
            TeamSession(weekday: calendar.component(.weekday, from: thursday), startMinutes: 18 * 60),
        ])
        let recorded = LoadScenario.summary(start: thursday.addingTimeInterval(18 * 3600), effort: 6, minutes: 80)
        let input = WeeklyReviewInput(now: week.end.addingTimeInterval(3600), sessions: [recorded], schedule: schedule)
        let missing = WeeklyReview.missingSessions(input, week: week, sessions: [recorded], calendar: calendar)
        #expect(missing.count == 1)
        #expect(calendar.isDate(missing[0].day, inSameDayAs: tuesday))
        #expect(missing[0].minutes == 75)
        #expect(missing[0].start == calendar.date(byAdding: .minute, value: 18 * 60, to: calendar.startOfDay(for: tuesday)))
    }

    // MARK: Return after a break

    func rated(_ day: Date, load: Double) -> SessionLoad {
        LoadScenario.load(end: day.addingTimeInterval(20 * 3600), load: load, intensity: .moderate, source: .rated)
    }

    @Test func theReturnIsAShareOfTheUsualWeekBeforeTheBreak() throws {
        let calendar = utc
        let start = calendar.startOfDay(for: now)
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: start)! }
        // 28 days (0-27) with eight sessions of 300 (600 a week), then 20 days without a session, then 360 in the first days back.
        var loads: [SessionLoad] = [0, 3, 7, 10, 14, 17, 21, 27].map { rated(day($0), load: 300) }
        loads.append(rated(day(48), load: 180))
        loads.append(rated(day(50), load: 180))
        let activity = loads.map(\.start)
        let trend = ReadinessCalculator.loadTrend(loads: loads, activity: activity, now: day(51), calendar: calendar)
        guard case .afterBreak? = trend.pause else { Issue.record("expected the break pause, got \(String(describing: trend.pause))"); return }
        let share = try #require(trend.returnShare)
        #expect(isClose(share.usualBefore, 600, tolerance: 1))
        #expect(share.percent == 60)
        let sentence = try #require(trend.pauseSentence(language: .en))
        #expect(sentence.contains("60 % of your usual week before the break"))
        for language in AppLanguage.allCases {
            let text = try #require(trend.pauseSentence(language: language))
            #expect(!text.lowercased().contains("risk"))
        }
    }

    @Test func noShareWithLessThanTwoWeeksBeforeTheBreak() {
        let calendar = utc
        let start = calendar.startOfDay(for: now)
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: start)! }
        let loads = [rated(day(0), load: 300), rated(day(6), load: 300), rated(day(40), load: 200)]
        let trend = ReadinessCalculator.loadTrend(loads: loads, activity: loads.map(\.start), now: day(41), calendar: calendar)
        #expect(trend.returnShare == nil)
    }

    // MARK: One duration

    @Test func theLoadUsesTheWholeRecordedSession() throws {
        var record = SessionRecord(kind: .match, startDate: now, intervals: [
            ActiveInterval(period: 0, start: 0, end: 45 * 60),
            ActiveInterval(period: 1, start: 60 * 60, end: 105 * 60),
        ])
        record.details.effort = 7
        #expect(record.activeSeconds == 90 * 60)
        #expect(record.recordedSeconds == 105 * 60)
        let analysis = SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))
        #expect(isClose(analysis.load ?? 0, 7 * 105))
        let summary = SessionSummary(record: record, analysis: analysis)
        #expect(isClose(summary.load ?? 0, 7 * 105))
        #expect(isClose(summary.recordedSeconds, 105 * 60))
        #expect(summary.activeSeconds == 90 * 60)
    }

    @Test func theEstimateWithoutARatingUsesTheSameDuration() {
        var summary = LoadScenario.summary(start: now, effort: nil, minutes: 90)
        summary.endDate = summary.startDate.addingTimeInterval(105 * 60)
        var calibration = LoadCalibration()
        calibration.loadPerMinute[.training] = 5
        let load = calibration.load(summary)
        #expect(load.source == .duration)
        #expect(isClose(load.load, 5 * 105))
        #expect(isClose(load.activeMinutes, 90))
    }

    @Test func aSummaryFromBeforeVersionFifteenIsRecomputed() {
        var summary = LoadScenario.summary(start: now, effort: 6, minutes: 60)
        summary.analysisVersion = 14
        #expect(summary.isOutdated)
        #expect(SessionSummary.currentAnalysisVersion >= 15)
    }

    @Test func aStoredSummaryFromVersionFourteenIsRebuiltWithTheWholeSession() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        var record = SessionRecord(kind: .match, startDate: now.addingTimeInterval(-86_400), intervals: [
            ActiveInterval(period: 0, start: 0, end: 45 * 60),
            ActiveInterval(period: 1, start: 60 * 60, end: 105 * 60),
        ])
        record.details.effort = 7
        let fresh = try library.save(record, settings: settings, now: now)
        var old = fresh
        old.analysisVersion = 14
        old.load = 7 * 90
        try library.store.saveSummary(old)
        let stored = try #require(try library.store.summaries().first)
        #expect(stored.isOutdated)
        let rebuilt = try library.updateDetails(record.id, details: record.details, settings: settings, now: now)
        #expect(!rebuilt.isOutdated)
        #expect(isClose(rebuilt.load ?? 0, 7 * 105))
    }

    // MARK: Hard day outside football

    @Test func aDayCanBeLabelledAndTheLabelSurvivesSaving() throws {
        let calendar = utc
        var s = AppSettings()
        let day = calendar.startOfDay(for: now)
        #expect(!s.isHardDayOutside(day, calendar: calendar))
        s.setHardDayOutside(day.addingTimeInterval(9 * 3600), true, calendar: calendar)
        #expect(s.isHardDayOutside(day, calendar: calendar))
        #expect(!s.isHardDayOutside(day.addingTimeInterval(86_400), calendar: calendar))
        s.setHardDayOutside(day, true, calendar: calendar)
        #expect(s.hardDaysOutside.count == 1)

        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(s))
        #expect(decoded.isHardDayOutside(day, calendar: calendar))

        s.setHardDayOutside(day, false, calendar: calendar)
        #expect(!s.isHardDayOutside(day, calendar: calendar))
        let old = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(old.hardDaysOutside.isEmpty)
    }

    @Test func theLabelChangesNoNumber() throws {
        let calendar = utc
        let summaries = (1...6).map { LoadScenario.summary(start: now.addingTimeInterval(-Double($0) * 86_400), effort: 7, minutes: 70) }
        let calibration = LoadCalibration()
        let before = summaries.map { calibration.load($0).load }
        var s = AppSettings()
        for summary in summaries { s.setHardDayOutside(summary.startDate, true, calendar: calendar) }
        let after = summaries.map { calibration.load($0).load }
        #expect(before == after)
        let trend = ReadinessCalculator.loadTrend(summaries, calibration: calibration, extras: [], now: now, calendar: calendar)
        #expect(isClose(trend.lastSevenDays, 6 * 7 * 70))
    }

    // MARK: Stability of the personal time constant

    /// Mornings whose check-in follows the residual of a recoverer with the time constant `tau(day)`.
    func mornings(days: Int, tau: (Int) -> Double) -> (loads: [SessionLoad], wellness: [WellnessEntry], now: Date) {
        let calendar = utc
        let start = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_000_000_000))
        var loads: [SessionLoad] = []
        var wellness: [WellnessEntry] = []
        var generator = SplitMix(seed: 7)
        for d in 0..<days {
            let dayStart = calendar.date(byAdding: .day, value: d, to: start)!
            if generator.next() < 0.7 {
                let load = 200 + generator.next() * 500
                let end = dayStart.addingTimeInterval(20 * 3600)
                loads.append(SessionLoad(id: UUID(), kind: .training, start: end.addingTimeInterval(-5400), end: end, activeMinutes: 90,
                                         load: load, source: .rated, effort: nil, heartRate: nil, mechanical: nil, highSpeedShare: nil,
                                         intensity: load > 450 ? .hard : .moderate))
            }
            let truth = FatigueParameters(hardTau: tau(d), recoveryThreshold: 1.2, basis: .typical)
            let morning = ResidualFatigue.morning(of: dayStart, calendar: calendar)
            let fi = ResidualFatigue.state(loads, at: morning, parameters: truth, matchLoad: 720).index
            let score = max(1, min(5, Int((5 - 3 * fi).rounded())))
            wellness.append(WellnessEntry(day: dayStart, fatigue: score, sleepQuality: 4, soreness: score, stress: 4, mood: 4))
        }
        return (loads, wellness, calendar.date(byAdding: .day, value: days, to: start)!)
    }

    func fit(_ data: (loads: [SessionLoad], wellness: [WellnessEntry], now: Date), keeping range: Range<Int>? = nil) -> FatigueParameters {
        let wellness = range.map { Array(data.wellness[$0]) } ?? data.wellness
        return FatigueCalibration.fit(loads: data.loads, wellness: wellness, matchLoad: 720, now: data.now, calendar: utc)
    }

    @Test func aTimeConstantThatBothHalvesPickIsAdopted() {
        let steady = mornings(days: 140) { _ in 1.0 }
        #expect(fit(steady).hardTau == 1.0)
        #expect(fit(steady, keeping: 0..<70).hardTau == 1.0)
        #expect(fit(steady, keeping: 70..<140).hardTau == 1.0)
    }

    @Test func aTimeConstantThatTheHalvesDisagreeOnIsNotAdopted() {
        let changing = mornings(days: 140) { $0 < 70 ? 1.0 : 3.0 }
        let early = fit(changing, keeping: 0..<70)
        let late = fit(changing, keeping: 70..<140)
        #expect(early.hardTau == 1.0)
        #expect(late.hardTau != early.hardTau)
        #expect(fit(changing).hardTau == FatigueParameters.defaultHardTau)
    }
}
