@testable import AppCore
import Foundation
import Testing

// Scenario sweeps for sleep from Health to the screens: one source per night with naps, clock-change
// nights in Europe/Prague, the sleep need, tonight's bedtime and caffeine cut-off, and the sleep-stage
// statistics (docs/research/algorithms/READINESS.md 3.3 and 3.7, docs/research/SLEEP_STAGES.md 6).

private typealias S = ReadinessSweep

private let watch = HealthSource(id: "com.apple.health.A1", name: "Apple Watch", isAppleWatch: true)
private let oura = HealthSource(id: "com.ouraring.oura", name: "Oura", isAppleWatch: false)
private let garmin = HealthSource(id: "com.garmin.connect", name: "Garmin Connect", isAppleWatch: false)

// MARK: - Nights from Health

struct SleepSourceSweepTests {
    /// Up to three writers over three weeks: a main sleep split into parts, sometimes a nap in the
    /// afternoon, sometimes a night missing.
    static func samples(_ random: inout ReadinessSweepRandom, calendar: Calendar, start: Date) -> [HealthSleepSample] {
        let sources = [watch, oura, garmin].filter { _ in random.chance(0.7) }
        var samples: [HealthSleepSample] = []
        for source in sources.isEmpty ? [watch] : sources {
            for k in 0..<21 where !random.chance(0.15) {
                let day = calendar.date(byAdding: .day, value: k, to: start)!
                var t = day.addingTimeInterval(random.double(-3.5 ... 1.5) * 3600)
                for _ in 0..<random.int(1...4) {
                    let length = random.double(0.5...4) * 3600
                    samples.append(HealthSleepSample(source: source, start: t, end: t.addingTimeInterval(length), isAsleep: true,
                                                     stage: random.pick([SleepStage.core, .deep, .rem])))
                    t = t.addingTimeInterval(length + random.double(0...(random.chance(0.15) ? 3 : 0.4)) * 3600)
                }
                if random.chance(0.25) {
                    let nap = day.addingTimeInterval(random.double(13...18) * 3600)
                    samples.append(HealthSleepSample(source: source, start: nap, end: nap.addingTimeInterval(random.double(0.3...1.5) * 3600),
                                                     isAsleep: true))
                }
                if random.chance(0.2) {
                    samples.append(HealthSleepSample(source: source, start: t, end: t.addingTimeInterval(1800), isAsleep: false))
                }
            }
        }
        return samples
    }

    /// Each day takes exactly one writer's sleep, never two added up; the chosen writer wins when it has
    /// the night, otherwise the most complete night with Apple Watch winning a tie.
    @Test func eachNightTakesOneSourceAndNeverAddsTwo() {
        var random = ReadinessSweepRandom(seed: 101)
        let calendar = S.utc
        for run in 0..<40 {
            let start = S.day(-25)
            let samples = Self.samples(&random, calendar: calendar, start: start)
            let choice: HealthSourceChoice = random.chance(0.5) ? .automatic : .source(random.pick([watch, oura, garmin]).id)
            let nights = HealthSourceSelector.sleepNights(samples, choice: choice, calendar: calendar)
            let candidates = HealthSourceSelector.nightsBySource(samples, calendar: calendar)
            #expect(Set(nights.map(\.day)).count == nights.count, "run \(run): one night per day")
            #expect(nights.map(\.day) == nights.map(\.day).sorted(), "run \(run)")
            for night in nights {
                guard let source = night.source, let options = candidates[night.day], let own = options[source.id] else {
                    Issue.record("run \(run): a night without its source")
                    continue
                }
                // Only that writer's sleep: its own total, never more than the largest single writer's.
                #expect(abs(own.total - night.asleepSeconds) < 1e-6, "run \(run): only \(source.name)'s sleep")
                #expect(night.asleepSeconds <= (options.values.map(\.total).max() ?? 0) + 1e-6, "run \(run)")
                #expect(night.asleepSeconds >= own.seconds - 1e-6 && night.asleepSeconds <= 24 * 3600 + 1e-6, "run \(run)")
                let endsThatDay = night.endedAt.map { calendar.startOfDay(for: $0) == night.day } ?? false
                #expect(endsThatDay, "run \(run)")
                if case .source(let id) = choice, options[id] != nil {
                    #expect(source.id == id, "run \(run): the chosen source has this night")
                } else {
                    let longest = options.values.map(\.seconds).max() ?? 0
                    #expect(own.seconds >= longest - HealthSourceSelector.tieMargin - 1e-6, "run \(run)")
                    let watchTied = options.values.contains { $0.source.isAppleWatch && $0.seconds >= longest - HealthSourceSelector.tieMargin }
                    #expect(!watchTied || source.isAppleWatch, "run \(run): Apple Watch wins a tie")
                }
            }
        }
    }

    /// Every sleep interval counts towards at most one night: the nights add up to no more than all sleep.
    @Test func noSleepCountsTwice() {
        var random = ReadinessSweepRandom(seed: 102)
        for run in 0..<40 {
            let samples = Self.samples(&random, calendar: S.utc, start: S.day(-25)).filter { $0.source.id == watch.id }
            let nights = HealthSourceSelector.sleepNights(samples, choice: .automatic, calendar: S.utc)
            let asleep = HealthSourceSelector.merged(samples.filter(\.isAsleep).map { ($0.start, $0.end) })
                .reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
            #expect(nights.reduce(0.0) { $0 + $1.asleepSeconds } <= asleep + 1e-6, "run \(run)")
        }
    }

    /// The nights the clocks change in Prague: 23:00 to 7:00 on the clock is 7 hours in March and 9 in
    /// October, and the night belongs to the Sunday.
    @Test func clockChangeNightsCountTheRealSleep() throws {
        let prague = S.prague
        for (year, month, day, hours) in [(2027, 3, 28, 7.0), (2026, 10, 25, 9.0), (2026, 3, 29, 7.0), (2027, 10, 31, 9.0)] {
            let sunday = try #require(prague.date(from: DateComponents(year: year, month: month, day: day)))
            let bed = try #require(prague.date(from: DateComponents(year: year, month: month, day: day - 1, hour: 23)))
            let up = try #require(prague.date(from: DateComponents(year: year, month: month, day: day, hour: 7)))
            let nights = HealthSourceSelector.sleepNights([HealthSleepSample(source: watch, start: bed, end: up, isAsleep: true, stage: .core)],
                                                          choice: .automatic, calendar: prague)
            let night = try #require(nights.first)
            #expect(night.day == sunday && abs(night.hours - hours) < 1e-9, "\(year)-\(month)-\(day): \(night.hours) h")
            #expect(R.hoursText(night.hours, language: .en) == "\(Int(hours)) h 0 min")
        }
    }
}

private typealias R = ReadinessCalculator

// MARK: - Sleep need, bedtime and caffeine

struct SleepPlanSweepTests {
    /// The need stays within 7–10 hours, comes from the basis it names, and ignores broken nights under 3 h.
    @Test func theNeedComesFromTheNightsItNames() {
        var random = ReadinessSweepRandom(seed: 103)
        for run in 0..<120 {
            let usual = random.double(5.5...10.5)
            let nights = (0..<random.int(0...50)).filter { _ in !random.chance(0.1) }.map { k in
                SleepNight(day: S.day(-k), asleepSeconds: (random.chance(0.1) ? random.double(0.2...2.9) : usual + random.double(-1.5...1.5)) * 3600)
            }
            let wellness = nights.filter { _ in random.chance(0.6) }.map { S.entry(S.utc.dateComponents([.day], from: S.day(0), to: $0.day).day!,
                                                                                   [3, random.int(1...5), 3, 3, 3]) }
            let need = SleepPlanner.need(nights: nights, wellness: wellness, today: S.now, calendar: S.utc)
            let counted = nights.filter { $0.hours >= 3 && $0.day > S.day(-60) }
            let goodDays = Set(wellness.filter { $0.sleepQuality >= 4 }.map(\.day))
            let good = counted.filter { goodDays.contains($0.day) }.map(\.hours)
            switch need.basis {
            case .goodNights(let n):
                #expect(n == good.count && n >= 5, "run \(run)")
                #expect(abs(need.hours - min(10, max(7, S.median(good)))) < 1e-9, "run \(run)")
                let range = need.goodRange ?? 0...0
                #expect(range.lowerBound >= good.min()! - 1e-9 && range.upperBound <= good.max()! + 1e-9, "run \(run)")
            case .allNights(let n):
                #expect(good.count < 5 && n == counted.count && n >= 7, "run \(run)")
                #expect(abs(need.hours - min(10, max(7, S.median(counted.map(\.hours))))) < 1e-9, "run \(run)")
            case .answered:
                Issue.record("run \(run): no answer was given")
            case .typical:
                #expect(good.count < 5 && counted.count < 7 && need.hours == 8, "run \(run)")
            }
            #expect(need.hours >= 7 && need.hours <= 10, "run \(run)")
        }
    }

    /// Tonight's plan: the need plus 15 minutes to fall asleep (and the earlier minutes the lines name)
    /// before the wake-up, the wake-up at the usual clock time or 3 hours before kickoff, bedtime on a
    /// 5-minute mark, in UTC and in Prague around the clock changes.
    @Test func theBedtimeLeavesTheNeedBeforeTheWakeUp() throws {
        var random = ReadinessSweepRandom(seed: 104)
        let calendars = [S.utc, S.prague]
        let evenings = [(2026, 3, 28), (2026, 10, 24), (2027, 3, 27), (2027, 10, 30), (2026, 11, 25), (2026, 12, 4), (2027, 6, 12)]
        for run in 0..<50 {
            let calendar = random.pick(calendars)
            let date = random.pick(evenings)
            let evening = try #require(calendar.date(from: DateComponents(year: date.0, month: date.1, day: date.2 + random.int(-1...1), hour: 21)))
            let today = calendar.startOfDay(for: evening)
            let wakeMinute = random.int(5 * 12...9 * 12) * 5
            var nights: [SleepNight] = []
            for k in 0..<28 where !random.chance(0.2) {
                let morning = calendar.date(byAdding: .day, value: -k, to: today)!
                let end = calendar.clockTime(wakeMinute + random.pick([-20, -10, 0, 0, 10, 25]), on: morning)!
                nights.append(SleepNight(day: morning, asleepSeconds: random.double(5...9.5) * 3600, endedAt: end))
            }
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
            var fixtures: [AppCore.Fixture] = []
            let match = random.int(0...3)
            if match == 1 { fixtures.append(AppCore.Fixture(kickoff: calendar.clockTime(random.int(9...20) * 60, on: tomorrow)!, opponent: "FK Test", isHome: true)) }
            if match == 2 { fixtures.append(AppCore.Fixture(kickoff: calendar.clockTime(15 * 60, on: calendar.date(byAdding: .day, value: 1, to: tomorrow)!)!,
                                                    opponent: "FK Test", isHome: false)) }
            let plan = try #require(SleepPlanner.plan(night: evening, nights: nights, wellness: [], fixtures: fixtures, today: evening,
                                                      calendar: calendar))

            let need = SleepPlanner.need(nights: nights, wellness: [], today: evening, calendar: calendar)
            #expect(plan.need == need, "run \(run)")
            let earlier = match == 1 || match == 2 ? SleepPlanner.beforeMatchMinutes : 0
            let before = Double(S.minutes(need.hours) + SleepPlanner.fallAsleepMinutes + earlier) * 60
            let slept = plan.wake.timeIntervalSince(plan.bedtime)
            #expect(slept >= before - 1e-6 && slept < before + 300, "run \(run): \(slept / 60) min for \(before / 60)")
            let bed = calendar.dateComponents([.minute, .second], from: plan.bedtime)
            #expect(bed.minute! % 5 == 0 && bed.second! == 0, "run \(run)")

            // The wake-up clock: the usual one of the same kind of morning, or 3 hours before an early kickoff.
            let usual = SleepPlanner.usualWakeMinutes(nights: nights, before: evening, tomorrow: tomorrow, calendar: calendar).0
            var expected = usual
            if match == 1, let kickoff = fixtures.first?.kickoff {
                let k = calendar.dateComponents([.hour, .minute], from: kickoff)
                expected = min(usual, k.hour! * 60 + k.minute! - 180)
            }
            let wake = calendar.dateComponents([.hour, .minute], from: plan.wake)
            #expect(wake.hour! * 60 + wake.minute! == expected, "run \(run): \(date) \(calendar.timeZone.identifier)")
            #expect(calendar.isDate(plan.wake, inSameDayAs: tomorrow), "run \(run)")

            // The lines quote those numbers.
            let lines = plan.lines(calendar: calendar, language: .en)
            #expect(lines.first == "\(R.hoursText(need.hours, language: .en)) of sleep before you wake at \(SleepPlanner.clock(plan.wake, calendar: calendar, language: .en))",
                    "run \(run): \(lines)")
            #expect(plan.headline(calendar: calendar, language: .en) == "In bed by \(SleepPlanner.clock(plan.bedtime, calendar: calendar, language: .en))")
            if match == 1 { #expect(lines.contains { $0.contains("\(SleepPlanner.beforeMatchMinutes) minutes earlier tonight") }, "run \(run)") }
            if match == 2 { #expect(lines.contains(L10n.readiness(.en).planBanking(SleepPlanner.beforeMatchMinutes)), "run \(run)") }
            let shortfall = (0..<3).reduce(0.0) { sum, back in
                let day = calendar.date(byAdding: .day, value: -back, to: today)!
                return sum + (nights.first { calendar.isDate($0.day, inSameDayAs: day) }.map { max(0, need.hours - $0.hours) } ?? 0)
            }
            #expect(lines.contains { $0.hasPrefix("The last 3 nights were") } == (shortfall >= 1.5), "run \(run): \(shortfall)")
        }
    }

    /// The Saturday evenings before the clocks change in Prague: the usual 7:00 wake-up stays 7:00 on the
    /// clock, and the bedtime leaves the real 8 h 15 min before it.
    @Test func theWakeUpKeepsItsClockTimeWhenTheClocksChange() throws {
        let prague = S.prague
        for (year, month, day) in [(2027, 3, 27), (2027, 10, 30)] {
            let saturday = try #require(prague.date(from: DateComponents(year: year, month: month, day: day, hour: 20)))
            let plan = try #require(SleepPlanner.plan(night: saturday, nights: [], wellness: [], fixtures: [], today: saturday, calendar: prague))
            let wake = prague.dateComponents([.hour, .minute], from: plan.wake)
            let clock = (wake.hour ?? -1) * 60 + (wake.minute ?? -1)
            #expect(clock == 7 * 60, "\(month)/\(day): wake \(clock / 60):\(clock % 60)")
            #expect(plan.wake.timeIntervalSince(plan.bedtime) == (8 * 60 + 15) * 60)
            #expect(plan.lines(calendar: prague, language: .en).first == "8 h 0 min of sleep before you wake at " + ScheduleFormat.time(minutes: 7 * 60, language: .en))
        }
    }

    /// Wake-ups at 23:58 and 23:59: the median rounds to 24:00, which is no clock time. It is 00:00, so tonight's
    /// bedtime, the usual bedtime and the caffeine cut-off are still there.
    @Test func aWakeUpMedianAtMidnightStillGivesABedtime() throws {
        let evening = S.day(0, hour: 21)
        let tomorrow = S.day(1)
        for minute in [58, 59] {
            let nights = (0..<7).map { SleepNight(day: S.day(-$0), asleepSeconds: 7.5 * 3600,
                                                   endedAt: S.day(-$0).addingTimeInterval(Double(23 * 3600 + minute * 60))) }
            let (wake, _) = SleepPlanner.usualWakeMinutes(nights: nights, before: evening, tomorrow: tomorrow, calendar: S.utc)
            #expect(wake == 0, "23:\(minute)")
            let plan = try #require(SleepPlanner.plan(night: evening, nights: nights, wellness: [], fixtures: [], today: evening, calendar: S.utc))
            #expect(plan.wake == tomorrow, "23:\(minute)")
            let bedtime = SleepPlanner.usualBedtime(evening: evening, nights: nights, wellness: [], today: evening, calendar: S.utc)
            #expect(bedtime != nil, "23:\(minute)")
        }
    }

    /// A match tomorrow or in two days never moves the bedtime later.
    @Test func aMatchNeverMovesTheBedtimeLater() throws {
        var random = ReadinessSweepRandom(seed: 105)
        for run in 0..<40 {
            let evening = S.day(random.int(-20...20), hour: 21)
            let nights = (0..<28).map { SleepNight(day: S.day(-$0), asleepSeconds: random.double(6...9) * 3600,
                                                    endedAt: S.day(-$0, hour: random.double(6...8.5))) }
            let tomorrow = S.utc.date(byAdding: .day, value: 1, to: S.utc.startOfDay(for: evening))!
            let kickoff = tomorrow.addingTimeInterval(Double(random.int(0...2)) * 86_400 / 2 + random.double(9...20) * 3600)
            let free = try #require(SleepPlanner.plan(night: evening, nights: nights, wellness: [], fixtures: [], today: evening, calendar: S.utc))
            let match = try #require(SleepPlanner.plan(night: evening, nights: nights, wellness: [],
                                                       fixtures: [AppCore.Fixture(kickoff: kickoff, opponent: "FK Test", isHome: nil)], today: evening,
                                                       calendar: S.utc))
            #expect(match.bedtime <= free.bedtime, "run \(run)")
        }
    }

    /// The caffeine cut-off is 9 hours before bed, rounded down to the half hour.
    @Test func theCaffeineCutOffIsNineHoursBeforeBed() {
        var random = ReadinessSweepRandom(seed: 106)
        for run in 0..<200 {
            let calendar = random.pick([S.utc, S.prague])
            let bedtime = S.day(random.int(-200...200)).addingTimeInterval(Double(random.int(0...287)) * 300)
            let cutoff = SleepPlanner.caffeineCutoff(bedtime: bedtime, calendar: calendar)
            let latest = calendar.dateComponents([.hour, .minute], from: bedtime.addingTimeInterval(-9 * 3600))
            let latestMinute = latest.hour! * 60 + latest.minute!
            let cutoffMinute = cutoff.hour * 60 + cutoff.minute
            #expect(cutoff.minute == 0 || cutoff.minute == 30, "run \(run)")
            #expect(cutoffMinute <= latestMinute && latestMinute - cutoffMinute < 30, "run \(run): \(cutoff) for \(latest)")
        }
    }

    /// The typical wake-up is written as every clock time: "7:00 AM" in English, "7:00" in Czech.
    @Test func theTypicalWakeUpUsesTheLanguagesClock() throws {
        let calendar = S.utc
        let evening = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 20)))
        let plan = try #require(SleepPlanner.plan(night: evening, nights: [], wellness: [], fixtures: [], today: evening,
                                                  calendar: calendar))
        for language in AppLanguage.allCases {
            let clock = ScheduleFormat.time(minutes: SleepPlanner.typicalWakeMinutes, language: language)
            let lines = plan.basisLines(language: language)
            #expect(lines.contains { $0.contains(clock) }, "\(language): \(lines)")
        }
    }
}

// MARK: - Sleep stages

struct SleepStageSweepTests {
    static func staged(_ random: inout ReadinessSweepRandom, hours: Double, deepShift: Double = 0) -> SleepStageBreakdown {
        let asleep = hours * 3600
        let deep = max(0, asleep * (random.double(0.1...0.2) + deepShift)), rem = asleep * random.double(0.15...0.25)
        return SleepStageBreakdown(awakeSeconds: random.double(5...40) * 60, remSeconds: rem, coreSeconds: max(0, asleep - deep - rem),
                                   deepSeconds: deep)
    }

    /// Forty nights from one or two devices, some short or without stages, sometimes a changed last week:
    /// the usual range comes from the device's own nights of 3 h or more, a week is flagged only when its
    /// median is outside that range, and every number on a row agrees with the others.
    @Test func everyStageRowAgreesWithItsNumbers() {
        var random = ReadinessSweepRandom(seed: 107)
        var flagged = 0
        for run in 0..<60 {
            let shift = random.pick([0.0, 0, -0.08, 0.08])
            let nights = (0..<40).compactMap { k -> SleepNight? in
                guard k == 0 || !random.chance(0.1) else { return nil }
                let hours = random.chance(0.08) ? random.double(1...2.9) : random.double(6...8.5)
                let source = random.chance(0.1) ? oura : watch
                let stages = random.chance(0.08) ? nil : Self.staged(&random, hours: hours, deepShift: k < 7 ? shift : 0)
                return SleepNight(day: S.day(-k), asleepSeconds: hours * 3600, source: source, stages: stages)
            }
            let report = SleepStages.report(PersonalInsightInput(today: S.now, sleep: nights), calendar: S.utc, language: .en)
            let latestSource = nights.filter { $0.stages != nil }.max { $0.day < $1.day }?.source?.id
            let baseline = nights.filter {
                $0.day < S.day(0) && $0.day >= S.day(-28) && $0.source?.id == latestSource && ($0.stages?.asleepSeconds ?? 0) >= 3 * 3600
            }
            #expect(report.usualNights == baseline.count, "run \(run)")
            guard report.status == .ready || report.status == .learning else { continue }
            #expect((report.status == .ready) == (baseline.count >= 14), "run \(run)")
            let shares = report.rows.compactMap(\.share).map { S.numbers($0)[0] }
            #expect(shares.allSatisfy { $0 >= 0 && $0 <= 100 } && abs(shares.reduce(0, +) - 100) <= 2, "run \(run): \(shares)")
            for row in report.rows {
                #expect(row.minutes >= 0, "run \(run)")
                guard let range = row.usualMinutes else {
                    #expect(row.deviation == nil, "run \(run)")
                    continue
                }
                #expect(range.lowerBound >= 0 && range.lowerBound <= range.upperBound, "run \(run)")
                guard let deviation = row.deviation, let text = row.deviationText, let usual = row.usual else { continue }
                flagged += 1
                // "Last 7 nights less than usual (median 52 min)" against "usually 60–85": the median lies outside.
                let week = Self.minutes(S.numbers(text).dropFirst())
                let bounds = Self.bounds(usual)
                #expect(deviation == .below ? week < bounds.low : week > bounds.high, "run \(run): \(text) vs \(usual)")
            }
        }
        #expect(flagged > 5, "\(flagged) weeks flagged")
    }

    /// One unusual night never flags the week, however extreme: the week's median has to move. The other
    /// nights vary by a few minutes, so only last night can make a difference.
    @Test func oneNightNeverFlagsTheWeek() {
        var random = ReadinessSweepRandom(seed: 108)
        func night(_ k: Int, deep: Double, rem: Double, awake: Double) -> SleepNight {
            SleepNight(day: S.day(-k), asleepSeconds: 7.5 * 3600, source: watch,
                       stages: SleepStageBreakdown(awakeSeconds: awake * 60, remSeconds: rem * 60, coreSeconds: (450 - deep - rem) * 60,
                                                   deepSeconds: deep * 60))
        }
        for run in 0..<30 {
            var nights = (1..<35).map { night($0, deep: 60 + random.double(-4...4), rem: 95 + random.double(-4...4), awake: 20 + random.double(-3...3)) }
            nights.append(night(0, deep: random.pick([0, 5, 200]), rem: random.pick([0, 10, 220]), awake: random.pick([0, 120])))
            let report = SleepStages.report(PersonalInsightInput(today: S.now, sleep: nights), calendar: S.utc, language: .en)
            #expect(report.status == .ready && report.rows.allSatisfy { $0.deviation == nil }, "run \(run)")
        }
    }

    /// Every language shows the same minutes, shares and ranges.
    @Test func everyLanguageQuotesTheSameNumbers() {
        var random = ReadinessSweepRandom(seed: 109)
        for run in 0..<6 {
            let nights = (0..<30).map { k in
                SleepNight(day: S.day(-k), asleepSeconds: 7 * 3600, source: watch, stages: Self.staged(&random, hours: 7, deepShift: k < 7 ? -0.08 : 0))
            }
            let input = PersonalInsightInput(today: S.now, sleep: nights)
            let english = SleepStages.report(input, calendar: S.utc, language: .en)
            for language in AppLanguage.allCases where language != .en {
                let other = SleepStages.report(input, calendar: S.utc, language: language)
                for (a, b) in zip(english.rows, other.rows) {
                    let left = [a.value, a.share ?? "", a.usual ?? "", a.deviationText ?? "", a.firstHalf ?? ""].map { S.numbers($0) }
                    let right = [b.value, b.share ?? "", b.usual ?? "", b.deviationText ?? "", b.firstHalf ?? ""].map { S.numbers($0) }
                    #expect(left == right, "run \(run) \(language): \(left) | \(right)")
                }
                #expect(S.numbers(english.context ?? "").sorted() == S.numbers(other.context ?? "").sorted(), "run \(run) \(language)")
            }
        }
    }

    /// "45 min" or "1 h 40 min" as minutes.
    static func minutes<C: Collection>(_ numbers: C) -> Double where C.Element == Double {
        let values = Array(numbers)
        return values.count >= 2 ? values[0] * 60 + values[1] : values.first ?? 0
    }

    /// "usually 60–85" or "usually 1 h 5 min–1 h 40 min".
    static func bounds(_ usual: String) -> (low: Double, high: Double) {
        let parts = usual.components(separatedBy: "–")
        return (minutes(S.numbers(parts[0])), minutes(S.numbers(parts.count > 1 ? parts[1] : parts[0])))
    }
}
