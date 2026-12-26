@testable import AppCore
import Foundation
import Testing

/// What the player tells the app about their sleep (SleepProfile): the need question, the regularity, the shift work label, the
/// departure time, the new series of the stages after a watchOS major version and the order of the match-day sentences.
struct SleepPresentationTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.locale = Locale(identifier: "en_US")
        return c
    }()
    /// Saturday 2026-11-28, 10:00 UTC.
    let now = Date(timeIntervalSince1970: 1_795_860_000)
    let watch = HealthSource(id: "com.apple.health.A1", name: "Apple Watch", isAppleWatch: true)

    func day(_ offset: Int, hour: Int = 0, minute: Int = 0) -> Date {
        let start = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
        return calendar.date(byAdding: .minute, value: hour * 60 + minute, to: start)!
    }

    func nights(_ hours: [Double]) -> [SleepNight] {
        hours.enumerated().map { SleepNight(day: day(-$0.offset), asleepSeconds: $0.element * 3600) }
    }

    func context(answer: Double? = nil, marked: [Int] = []) -> ReadinessContext {
        var profile = SleepProfile()
        profile.needAnswerHours = answer
        for offset in marked { profile.setLabel(.unusual, ofNight: day(-offset), calendar: calendar) }
        return ReadinessContext(calendar: calendar, sleepProfile: profile)
    }

    func need(_ nights: [SleepNight], _ context: ReadinessContext) -> SleepNeed {
        SleepPlanner.need(nights: nights, wellness: [], today: now, calendar: calendar, context: context)
    }

    // MARK: Sleep need question

    @Test func theAnswerIsTheStartingEstimateUntilThereAreEnoughNights() {
        let few = nights([7.0, 7.2, 7.4])
        let nine = need(few, context(answer: 9))
        #expect(nine.hours == 9 && nine.basis == .answered && !nine.raisedToFloor && nine.answer == nil)
        #expect(need(few, context()).basis == .typical)
        // The bounds of the rule stay: under 7 h is raised to 7, over 10 h comes down to 10.
        let low = need(few, context(answer: 5.5))
        #expect(low.hours == 7 && low.raisedToFloor && low.basis == .answered)
        #expect(need(few, context(answer: 11)).hours == 10)
    }

    @Test func theAnswerIsACheckNextToTheComputedNeedFromAnHourApart() {
        let seven = nights(Array(repeating: 7.5, count: 10))
        let near = need(seven, context(answer: 8.4))
        #expect(near.hours == 7.5 && near.basis == .allNights(10) && near.answer == nil)
        let apart = need(seven, context(answer: 8.5))
        #expect(apart.hours == 7.5, "the plan keeps the value from the nights")
        #expect(apart.answer == 8.5)
        let above = need(nights(Array(repeating: 9.5, count: 10)), context(answer: 8.0))
        #expect(above.hours == 9.5 && above.answer == 8.0)
        // The answer is held to the same bounds before it is compared.
        #expect(need(nights(Array(repeating: 7.2, count: 10)), context(answer: 6.0)).answer == nil)
    }

    @Test func theBasisLinesShowTheCheckAndTheAnswer() throws {
        let plan = try #require(SleepPlanner.plan(night: day(0), nights: nights(Array(repeating: 7.5, count: 10)), wellness: [],
                                                  fixtures: [], today: now, calendar: calendar, context: context(answer: 9)))
        #expect(plan.basisLines(language: .en).contains { $0.contains("You answered that you need about 9 h") })
        let answered = try #require(SleepPlanner.plan(night: day(0), nights: [], wellness: [], fixtures: [], today: now, calendar: calendar,
                                                      context: context(answer: 9)))
        #expect(answered.need.hours == 9)
        #expect(answered.basisLines(language: .en).first == "Your sleep need is your own answer until the watch has recorded a week of your nights.")
    }

    // MARK: Regularity

    /// Falls asleep at 23:30 and wakes at 06:45 on every night.
    func timedNights(_ count: Int, fall: Int = 23 * 60 + 30, wake: Int = 6 * 60 + 45, spread: Int = 0) -> [SleepNight] {
        (0..<count).map { k in
            let night = day(-k)
            let shift = k % 2 == 0 ? spread : -spread
            let start = calendar.date(byAdding: .minute, value: fall - 24 * 60 + shift, to: night)!
            return SleepNight(day: night, asleepSeconds: 7.25 * 3600, endedAt: calendar.date(byAdding: .minute, value: wake, to: night),
                              startedAt: start)
        }
    }

    @Test func theAveragesShowAfterAWeekOfNights() throws {
        let profile = SleepProfile()
        let six = SleepRegularityCalculator.report(nights: timedNights(6), profile: profile, today: now, calendar: calendar)
        #expect(six.averageFallAsleep == nil && six.averageWake == nil)
        #expect(six.lines(language: .en) == ["Average times show after a week of recorded nights."])
        let seven = SleepRegularityCalculator.report(nights: timedNights(7), profile: profile, today: now, calendar: calendar)
        #expect(seven.averageFallAsleep == 23 * 60 + 30 && seven.averageWake == 6 * 60 + 45)
        #expect(seven.variationMinutes == nil)
        #expect(seven.lines(language: .en).contains { $0.contains("fell asleep around") })
    }

    @Test func theAverageOfTimesAroundMidnightIsMidnight() {
        let report = SleepRegularityCalculator.report(nights: timedNights(14, spread: 30), profile: SleepProfile(), today: now,
                                                      calendar: calendar)
        #expect(report.averageFallAsleep == 23 * 60 + 30)
        let late = SleepRegularityCalculator.report(nights: timedNights(14, fall: 24 * 60, spread: 30), profile: SleepProfile(),
                                                    today: now, calendar: calendar)
        #expect(late.averageFallAsleep == 0)
    }

    @Test func theVariationShowsFrom44NightsAndWithoutAnyGoal() {
        let at43 = SleepRegularityCalculator.report(nights: timedNights(43, spread: 30), profile: SleepProfile(), today: now,
                                                    calendar: calendar)
        #expect(at43.variationMinutes == nil)
        #expect(at43.lines(language: .en).contains { $0.contains("after about six weeks") })
        let at44 = SleepRegularityCalculator.report(nights: timedNights(44, spread: 30), profile: SleepProfile(), today: now,
                                                    calendar: calendar)
        let spread = at44.variationMinutes ?? -1
        #expect((28...32).contains(spread), "spread \(spread)")
        let text = at44.lines(language: .en).joined(separator: " ")
        #expect(text.contains("by about \(spread) min"))
        for word in ["target", "should", "score", "badge", "verdict", "mistake"] {
            #expect(!text.lowercased().contains(word), "\(word) in: \(text)")
        }
        #expect(text.contains("not a goal"))
    }

    @Test func markedNightsAreLeftOutOfTheRegularity() {
        var profile = SleepProfile()
        // Seven nights; one of them marked as a night shift leaves six, so the averages wait.
        profile.setLabel(.nightShift, ofNight: day(-3), calendar: calendar)
        let report = SleepRegularityCalculator.report(nights: timedNights(7), profile: profile, today: now, calendar: calendar)
        #expect(report.averageFallAsleep == nil && report.leftOut == 1)
        let eight = SleepRegularityCalculator.report(nights: timedNights(8), profile: profile, today: now, calendar: calendar)
        #expect(eight.nights == 7 && eight.leftOut == 1 && eight.averageFallAsleep != nil)
        #expect(eight.lines(language: .en).contains("Nights you marked are left out."))
        // A night shift in the middle would pull the average away if it counted.
        var odd = timedNights(10)
        odd[3].startedAt = calendar.date(byAdding: .hour, value: 8, to: day(-3))
        let kept = SleepRegularityCalculator.report(nights: odd, profile: profile, today: now, calendar: calendar)
        #expect(kept.averageFallAsleep == 23 * 60 + 30)
        let counted = SleepRegularityCalculator.report(nights: odd, profile: SleepProfile(), today: now, calendar: calendar)
        #expect(counted.averageFallAsleep != 23 * 60 + 30)
    }

    @Test func aShiftWorkerNeverReadsRegularityAsAGoal() {
        var profile = SleepProfile()
        profile.worksShifts = true
        let text = SleepRegularityCalculator.report(nights: timedNights(20), profile: profile, today: now, calendar: calendar)
            .lines(language: .en).joined(separator: " ")
        #expect(text.contains("follow your shifts") && text.contains("information, not a goal"))
    }

    // MARK: Marked nights stay out of the usual range

    @Test func markedNightsStayOutOfTheNeedAndTheUsualSleep() {
        // Ten nights of 7.5 h and twelve long catch-up nights: marked, they change nothing.
        let list = nights(Array(repeating: 7.5, count: 10)) + (11...22).map { SleepNight(day: day(-$0), asleepSeconds: 11 * 3600) }
        let long = Array(11...22)
        #expect(need(list, context()).hours > 7.5)
        #expect(need(list, context(marked: long)).hours == 7.5)
        let usual = ReadinessCalculator.sleepMedian(day: day(0), nights: list, context: context(marked: long), calendar: calendar)
        #expect(usual == nil || usual == 7.5)
    }

    func sleepSign(_ hours: Double, marked: Bool) -> ReadinessComponent {
        var profile = SleepProfile()
        if marked { profile.setLabel(.nightShift, ofNight: day(0), calendar: calendar) }
        let input = ReadinessInput(now: now, sleep: nights([hours] + Array(repeating: 8, count: 20)), sleepProfile: profile)
        return ReadinessCalculator.sleep(today: now, nights: input.sleep, wellness: [], context: input.context(calendar: calendar),
                                         calendar: calendar, language: .en)
    }

    @Test func aMarkedNightIsNotComparedWithTheUsualAndCatchingUpIsNeverAMistake() {
        // 6 h 30 min against a usual 8 h is below the usual; marked, it is not compared.
        #expect(sleepSign(6.5, marked: false).status == .deviation)
        let below = sleepSign(6.5, marked: true)
        #expect(below.status == .normal)
        #expect(below.detail == "Last night 6 h 30 min. You marked this night, so it is not compared with your usual nights and stays out of your usual range.")
        #expect(sleepSign(10.5, marked: true).status == .normal)
    }

    @Test func aMarkedShortNightIsStillAShortNight() {
        // A label must not hide four and a half hours of sleep from the readiness light.
        let short = sleepSign(4.5, marked: true)
        #expect(short.status == .deviation && short.findings.contains(.shortNight))
        #expect(short.detail.hasPrefix("Last night 4 h 30 min. Nights of 6 hours or less"))
        #expect(short.detail.hasSuffix("stays out of your usual range."))
        // The chart and the score see the night's real hours, not a missing night.
        var profile = SleepProfile()
        profile.setLabel(.unusual, ofNight: day(0), calendar: calendar)
        let long = ReadinessInput(now: now, sleep: nights([9.5] + Array(repeating: 8, count: 20)), sleepProfile: profile)
        let point = RecoveryTrends.sleep(long, calendar: calendar).points.last
        #expect(point?.value == 9.5 && point?.status == .normal)
    }

    @Test func theLabelsAreStoredByTheDayTheNightEnded() {
        var profile = SleepProfile()
        profile.setLabel(.nightShift, ofNight: day(-2, hour: 6), calendar: calendar)
        #expect(profile.label(ofNight: day(-2), calendar: calendar) == .nightShift)
        profile.setLabel(.unusual, ofNight: day(-2), calendar: calendar)
        #expect(profile.nights.count == 1 && profile.label(ofNight: day(-2), calendar: calendar) == .unusual)
        profile.setLabel(nil, ofNight: day(-2), calendar: calendar)
        #expect(profile.nights.isEmpty)
    }

    // MARK: Departure time

    func awayMatch(kickoffHour: Int, id: String = "away") -> AppCore.Fixture {
        AppCore.Fixture(id: id, kickoff: day(1, hour: kickoffHour), opponent: "FK Dubina", isHome: false)
    }

    func usualNights() -> [SleepNight] {
        (0..<10).map { k in
            let night = day(-k)
            return SleepNight(day: night, asleepSeconds: 8 * 3600, endedAt: calendar.date(byAdding: .minute, value: 7 * 60, to: night))
        }
    }

    func plan(departure: Int?, kickoffHour: Int = 15) throws -> BedtimePlan {
        var profile = SleepProfile()
        profile.setDeparture(minutes: departure, fixture: "away")
        return try #require(SleepPlanner.plan(night: day(0), nights: usualNights(), wellness: [],
                                              fixtures: [awayMatch(kickoffHour: kickoffHour)], today: now, calendar: calendar,
                                              context: ReadinessContext(calendar: calendar, sleepProfile: profile)))
    }

    @Test func aDepartureMovesTheWakeUpAndTheBedtimeWithTheKickoffRule() throws {
        let without = try plan(departure: nil)
        #expect(without.wake == day(1, hour: 7) && without.departure == nil && !without.wakeFromKickoff)
        let early = try plan(departure: 6 * 60 + 30)
        #expect(early.wake == day(1, hour: 5, minute: 30), "an hour before the departure at 06:30")
        #expect(early.departure == 6 * 60 + 30 && !early.wakeFromKickoff)
        #expect(early.bedtime == without.bedtime.addingTimeInterval(-1.5 * 3600))
        let lines = early.lines(calendar: calendar, language: .en)
        #expect(lines.contains { $0.contains("wakes you an hour before that") && $0.contains("is an estimate") })
        // A departure at 08:00 asks for 07:00, the usual wake-up: nothing moves and nothing is said.
        let usual = try plan(departure: 8 * 60)
        #expect(usual.wake == without.wake && usual.departure == nil && usual.bedtime == without.bedtime)
    }

    @Test func aDepartureCountsOnlyWhereItIsEarlierThanTheKickoffRule() throws {
        // Departure 11:00 → latest wake 10:00, which is after the usual 07:00: nothing moves.
        let late = try plan(departure: 11 * 60)
        #expect(late.wake == day(1, hour: 7) && late.departure == nil)
        // A departure at or after the kickoff is ignored; the kickoff rule keeps working.
        let after = try plan(departure: 16 * 60, kickoffHour: 9)
        #expect(after.wake == day(1, hour: 6) && after.wakeFromKickoff && after.departure == nil)
        // Kickoff 09:00 asks for 06:00. A departure at 07:00 asks for the same 06:00: the kickoff rule keeps the wake-up.
        let tie = try plan(departure: 7 * 60, kickoffHour: 9)
        #expect(tie.wake == day(1, hour: 6) && tie.wakeFromKickoff && tie.departure == nil)
        // A departure at 06:00 asks for 05:00 and wins over the kickoff.
        let before = try plan(departure: 6 * 60, kickoffHour: 9)
        #expect(before.wake == day(1, hour: 5) && before.departure == 6 * 60 && !before.wakeFromKickoff)
    }

    @Test func theDepartureNeedsNoNewReminderAndKeepsTheBedtimeComputation() throws {
        let early = try plan(departure: 6 * 60)
        let reminders = SleepPlanner.reminderDates([early], now: now)
        #expect(reminders.count == 1)
        #expect(reminders[0].date == early.bedtime.addingTimeInterval(-Double(SleepPlanner.reminderLeadMinutes) * 60))
    }

    // MARK: A new series after a watchOS major version

    func stagedNight(_ offset: Int, os: Int?, source: HealthSource? = nil, deep: Double = 70) -> SleepNight {
        let stages = SleepStageBreakdown(awakeSeconds: 15 * 60, remSeconds: 100 * 60, coreSeconds: 240 * 60, deepSeconds: deep * 60)
        return SleepNight(day: day(-offset), asleepSeconds: stages.asleepSeconds, source: source ?? watch,
                          endedAt: day(-offset, hour: 7), stages: stages, startedAt: day(-offset, hour: 0), stagesOSMajor: os)
    }

    func report(_ list: [SleepNight]) -> SleepStageReport {
        SleepStages.report(PersonalInsightInput(today: now, sleep: list), calendar: calendar, language: .en)
    }

    @Test func theUsualRangeStartsAgainAtANewMajorVersion() throws {
        // 20 nights on watchOS 26, then 6 on 27: the baseline holds only the six.
        let list = (0..<6).map { stagedNight($0, os: 27) } + (6..<26).map { stagedNight($0, os: 26, deep: 100) }
        let mixed = report(list)
        #expect(mixed.status == .learning)
        #expect(mixed.usualNights == 5, "yesterday and the four nights before it: last night is not in its own baseline")
        let line = try #require(mixed.newSeries)
        #expect(line.contains("watchOS 27") && line.contains("probably differs") && line.contains("starts again"))
        #expect(line.contains(ScheduleFormat.dayMonth(day(-5), language: .en, timeZone: calendar.timeZone)))

        let steady = report((0..<20).map { stagedNight($0, os: 27) })
        #expect(steady.status == .ready && steady.newSeries == nil)
        let older = report((0..<20).map { stagedNight($0, os: 26) })
        #expect(older.status == .ready && older.newSeries == nil)
    }

    @Test func aNightWithoutAVersionBelongsToTheSeriesAndARingIsNeverSplit() {
        let ring = HealthSource(id: "com.ouraring.oura", name: "Oura", isAppleWatch: false)
        let unknown = (0..<20).map { stagedNight($0, os: $0 < 8 ? 27 : nil) }
        #expect(report(unknown).status == .ready)
        // A ring's app runs on the phone, so its version never says which algorithm wrote the stages.
        let samples = (0..<3).map { k in
            HealthSleepSample(source: ring, start: day(-k, hour: -1), end: day(-k, hour: 6), isAsleep: true, stage: .core, osMajor: 18)
        }
        let night = HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).last
        #expect(night?.stagesOSMajor == nil && night?.startedAt != nil)
    }

    @Test func theNewestMajorVersionOfAWatchNightIsKept() {
        let samples = [
            HealthSleepSample(source: watch, start: day(0, hour: -1), end: day(0, hour: 3), isAsleep: true, stage: .core, osMajor: 26),
            HealthSleepSample(source: watch, start: day(0, hour: 3), end: day(0, hour: 7), isAsleep: true, stage: .core, osMajor: 27),
        ]
        let night = HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: calendar).last
        #expect(night?.stagesOSMajor == 27)
        #expect(night?.startedAt == day(0, hour: -1))
    }

    @Test func markedNightsStayOutOfTheStageRange() {
        var profile = SleepProfile()
        for k in 1...6 { profile.setLabel(.nightShift, ofNight: day(-k), calendar: calendar) }
        let list = (0..<20).map { stagedNight($0, os: nil, deep: $0 < 7 && $0 > 0 ? 20 : 70) }
        let plain = SleepStages.report(PersonalInsightInput(today: now, sleep: list), calendar: calendar, language: .en)
        let marked = SleepStages.report(PersonalInsightInput(today: now, sleep: list, sleepProfile: profile), calendar: calendar,
                                        language: .en)
        #expect(marked.usualNights == plain.usualNights - 6)
    }

    // MARK: Match-day tone

    func score(off: [String], value: Int = 61) -> ReadinessScore {
        let others = ["wellness", "sleep", "restingHR"].filter { !off.contains($0) }
        let contributions = off.map { ScoreContribution(id: $0, points: -14, off: true) }
            + others.map { ScoreContribution(id: $0, points: 1) }
        return ReadinessScore(value: value, level: .orange, contributions: contributions, provisional: false, judged: 3, signs: 3)
    }

    @Test func onAMatchDayASleepThatIsOffNeverMakesTheFirstSentence() {
        let sleepOff = score(off: ["sleep"])
        let normal = ReadinessScoring.sentences(sleepOff, yesterday: nil, language: .en)
        #expect(normal.first == "Today 61: sleep (−14) outside your normal, so below 70.")
        let matchDay = ReadinessScoring.sentences(sleepOff, yesterday: nil, language: .en, matchDay: true)
        #expect(matchDay.first == "Today 61, below your usual day (85).")
        #expect(matchDay[1] == "Sleep (−14) outside your normal, so below 70.", "nothing is hidden")
        #expect(matchDay.count == normal.count + 1)
        // With another sign off, sleep comes last in the list; with sleep fine nothing changes.
        let both = ReadinessScoring.sentences(score(off: ["sleep", "wellness"], value: 40), yesterday: nil, language: .en, matchDay: true)
        #expect(both[1].hasPrefix("Check-in (−14) and sleep (−14) outside your normal"))
        let fine = score(off: ["wellness"])
        #expect(ReadinessScoring.sentences(fine, yesterday: nil, language: .en, matchDay: true)
                == ReadinessScoring.sentences(fine, yesterday: nil, language: .en))
    }

    @Test func theNotesThatNameTheNightComeLastOnAMatchDay() {
        let calendar = ReadinessSweep.utc
        let now = ReadinessSweep.now
        let sleep = [SleepNight(day: ReadinessSweep.day(0), asleepSeconds: 5 * 3600)]
            + (1..<25).map { SleepNight(day: ReadinessSweep.day(-$0), asleepSeconds: 8 * 3600) }
        let wellness = [WellnessEntry(day: ReadinessSweep.day(0), fatigue: 1, sleepQuality: 1, soreness: 1, stress: 1, mood: 1)]
            + (1..<25).map { WellnessEntry(day: ReadinessSweep.day(-$0), fatigue: 4, sleepQuality: 4, soreness: 4, stress: 4, mood: 4) }
        func notes(matchToday: Bool) -> [String] {
            let input = ReadinessInput(now: now, wellness: wellness, sleep: sleep, matchToday: matchToday)
            return ReadinessCalculator.evaluate(input, calendar: calendar, language: .en).notes
        }
        let usual = notes(matchToday: false)
        let matchDay = notes(matchToday: true)
        let shared = usual.firstIndex { $0.contains("one shared reason") }
        #expect(shared != nil, "\(usual)")
        guard let shared else { return }
        #expect(Set(usual) == Set(matchDay), "the same notes")
        #expect(matchDay.firstIndex { $0.contains("one shared reason") } == matchDay.count - 1)
        #expect(shared < usual.count - 1 || usual.count == 1)
    }

    // MARK: Old data and what leaves the device

    @Test func oldSettingsAndOldNightsStillLoad() throws {
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"birthYear":1992}"#.utf8))
        // A player past the onboarding has seen the sleep need question there.
        var seen = SleepProfile()
        seen.needAsked = true
        #expect(settings.sleepProfile == seen)
        let profile = try JSONDecoder().decode(SleepProfile.self, from: Data("{}".utf8))
        #expect(profile.needAnswerHours == nil && !profile.worksShifts && profile.nights.isEmpty && profile.departureMinutes.isEmpty)
        // A damaged answer or a departure outside the day is dropped, the rest stays.
        let odd = try JSONDecoder().decode(SleepProfile.self, from: Data(#"{"needAnswerHours":99,"worksShifts":true,"departureMinutes":{"a":480,"b":2000}}"#.utf8))
        #expect(odd.needAnswerHours == nil && odd.worksShifts && odd.departureMinutes == ["a": 480])
        let night = try JSONDecoder().decode(SleepNight.self, from: Data(#"{"day":0,"asleepSeconds":25200}"#.utf8))
        #expect(night.startedAt == nil && night.stagesOSMajor == nil)
    }

    @Test func theProfileStaysInTheOwnBackupAndOutOfEverythingShared() throws {
        var settings = AppSettings()
        settings.sleepProfile.needAnswerHours = 8.5
        settings.sleepProfile.worksShifts = true
        settings.sleepProfile.setLabel(.nightShift, ofNight: day(-1), calendar: calendar)
        settings.sleepProfile.setDeparture(minutes: 480, fixture: "away")
        let (restored, _) = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0", settings: settings)))
        #expect(restored.settings?.sleepProfile == settings.sleepProfile)
        // The shared recording is the session record alone, the community profile takes five named fields from Settings, and a
        // change of the profile never recomputes the stored sessions.
        var record = SessionRecord(kind: .match, startDate: now)
        record.details.notes = "x"
        let shared = String(decoding: try SessionCodec.encode(record.forSharing), as: UTF8.self)
        for key in ["sleepProfile", "needAnswerHours", "departureMinutes", "worksShifts"] { #expect(!shared.contains(key)) }
        var changed = settings
        changed.sleepProfile.worksShifts = false
        #expect(!AppSettings.changesAnalysis(from: settings, to: changed))
    }

    @Test func everyLanguageHasTheNewTexts() {
        for language in AppLanguage.allCases {
            let t = L10n.sleepProfile(language)
            let texts = [t.needQuestion, t.needQuestionNote, t.needAnswered, t.needCheck("9", "7"), t.worksShifts, t.worksShiftsNote,
                         t.markNightNote, t.markedNight, t.regularityAverages("23:00", "07:00"), t.regularityVariation(41),
                         t.regularityVariationLater, t.regularityShiftNote, t.departureNote, t.planDeparture("08:00"),
                         t.stagesNewAlgorithm("27", "1"), t.matchDayOff("a", 70)]
            for text in texts { #expect(!text.isEmpty, "\(language)") }
            // The answer and the numbers reach the translations.
            #expect(t.needCheck("9 h", "7 h").contains("9 h") && t.needCheck("9 h", "7 h").contains("7 h"), "\(language)")
            #expect(t.planDeparture("08:00").contains("08:00") && t.stagesNewAlgorithm("27", "12 Nov").contains("27"), "\(language)")
        }
    }
}
