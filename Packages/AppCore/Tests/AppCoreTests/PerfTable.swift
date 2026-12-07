import Foundation
@testable import AppCore

extension PhoneMirror {
    /// One pass over what the Today cards read (TodayViews.swift and the cards it holds), in their order.
    func renderToday() {
        let advice = self.advice
        _ = loadState.memory.limits
        if let target = phoneFixes ? loadTarget(for: advice) : loadTarget {
            _ = TargetLoad.outcome(target, sessions: summaries, now: now, calendar: calendar)
        }
        _ = painBlocksSuggestions
        _ = readiness.ill
        _ = FIFA11Plus.completionsThisWeek(warmUps, now: now)
        _ = WeeklyReview.teaser(sessions: summaries, extras: activityLog, calibration: loadState.calibration, now: now)
        _ = weekPlan
        _ = planSnapshot
        _ = TrainingPlanner.suggest(today: now, fixtures: fixtures,
                                    recordedMatches: summaries.filter { $0.kind == .match }.map(\.startDate),
                                    lastFootball: summaries.first?.startDate, current: settings.trainingPlan,
                                    dismissed: settings.dismissedPlanSuggestion)
        let light = readiness
        _ = ReadinessScoring.report(light, input: readinessInput, calendar: calendar)
        for component in light.components {
            _ = personalHint(component.id)
        }
        _ = painLog.assessments(now: now, calendar: calendar)
        _ = painLog.morningChecksDue(trainedOn: summaries.map(\.startDate) + activityLog.filter(\.done).map(\.day) + warmUps,
                                     now: now, calendar: calendar)
        _ = painLog.stale(now: now, calendar: calendar)
        let trend = loadTrend
        _ = loadState.memory.ledgerLines(load: trend)
        _ = nextFixture
        _ = bedtimePlan
    }

    /// The subtitle of the Recovery row on Trends (TrendsViews.swift): the days off in four weeks.
    func renderTrendsSubtitle() {
        _ = recoveryTrends.reduce(0) { $0 + $1.deviations }
    }

    /// `AppModel.reload()` after `library.summaries()`: widget snapshot, achievements, watch settings.
    func reload(library: SessionLibrary) {
        _ = try? readinessSnapshot.encoded()
        _ = achievements
        _ = watchSettings(library: library)
    }
}

/// The timing table of `PerfBenchmarkTests`, without Swift Testing so a release build of a small executable can run it
/// too (compiling the whole test target with optimisation takes very long on Windows).
enum PerfTable {
    struct Missing: Error {}

    static func need<T>(_ value: T?) throws -> T {
        guard let value else { throw Missing() }
        return value
    }

    static func time(_ repeats: Int = 3, _ body: () throws -> Void) rethrows -> Double {
        let clock = ContinuousClock()
        var runs: [Double] = []
        for _ in 0..<repeats {
            let elapsed = try clock.measure { try body() }
            runs.append(Double(elapsed.components.seconds) * 1000 + Double(elapsed.components.attoseconds) / 1e15)
        }
        return runs.sorted()[runs.count / 2]
    }

    static func row(_ name: String, _ size: String, _ ms: Double, _ often: String) {
        let line = "| \(name) | \(size) | \(String(format: "%.2f", ms)) ms | \(often) |"
        print("PERF " + line)
        if let path = ProcessInfo.processInfo.environment["FB_PERF_OUT"],
           let handle = FileHandle(forWritingAtPath: path) ?? {
               FileManager.default.createFile(atPath: path, contents: nil)
               return FileHandle(forWritingAtPath: path)
           }() {
            handle.seekToEndOfFile()
            handle.write(Data((line + "\n").utf8))
            handle.closeFile()
        }
    }

    static func run() throws {
        let clock = ContinuousClock()
        let records = PerfData.records
        let n = records.count
        let samples = records.reduce(0) { $0 + $1.locations.count }
        PerfTable.row("data set", "\(n) sessions, \(samples) GPS fixes", 0, "-")
        let settings = PerfData.settings

        // Session analysis
        let match = try need(records.last { $0.kind == .match })
        let training = try need(records.last { $0.kind == .training && $0.fitnessTest == nil && $0.details.name == "Training" })
        let anchors = AnalysisContext(currentYear: 2026, personalTopSpeedKmh: 30, measuredMaxHeartRate: 192)
        let matchMs = PerfTable.time { _ = SessionAnalysis(record: match, settings: settings, context: anchors) }
        PerfTable.row("SessionAnalysis, match", "\(match.locations.count) fixes", matchMs, "per arrival / open / edit")
        let trainingMs = PerfTable.time { _ = SessionAnalysis(record: training, settings: settings, context: anchors) }
        PerfTable.row("SessionAnalysis, training", "\(training.locations.count) fixes", trainingMs, "per arrival / open / edit")
        let codecMs = try PerfTable.time { _ = try SessionCodec.decode(SessionCodec.encode(match)) }
        PerfTable.row("SessionCodec encode + decode, match", "1 record", codecMs, "per save / open")

        // The library: summaries as they arrived, then a full reindex (analysis version bump, settings change). The
        // store decodes every summary on each full read, as the phone's SwiftData store does.
        let store = EncodedSessionStore()
        let library = SessionLibrary(store: store, calendar: PerfData.calendar)
        let ingest = clock.measure {
            for record in records { _ = try? library.save(record, settings: settings, now: record.startDate.addingTimeInterval(3600)) }
        }
        PerfTable.row("save every session (arrival order)", "\(n) sessions", PerfTable.ms(ingest) / Double(n),
                               "per arrival (mean); full summary reads \(store.summaryReads)")
        let summaries = try library.summaries()
        let readsBefore = store.summaryReads
        let reindex = try clock.measure { try library.reindex(settings: settings, now: PerfData.now) }
        PerfTable.row("SessionLibrary.reindex", "\(n) sessions", PerfTable.ms(reindex),
                               "once per analysis version (launch), per analysis setting or pitch change; full summary reads \(store.summaryReads - readsBefore)")
        let readMs = try PerfTable.time(5) { _ = try library.summaries() }
        PerfTable.row("store.summaries(), every summary decoded", "\(n) summaries", readMs,
                               "per reload (once: the watch context reuses them); once per reindex")
        let memory = SessionLibrary(store: InMemorySessionStore(), calendar: PerfData.calendar)
        for summary in summaries { try memory.store.save(try store.record(summary.id), summary: summary) }
        let contextMs = try PerfTable.time(5) { _ = try memory.context(now: PerfData.now, settings: settings) }
        PerfTable.row("SessionLibrary.context without decoding", "\(n) summaries", contextMs, "per reload, per arrival")
        let calendar = PerfData.calendar
        let calendarMs = PerfTable.time(3) {
            for i in 0..<10_000 { _ = calendar.startOfDay(for: PerfData.now.addingTimeInterval(Double(i) * 3600)) }
        }
        PerfTable.row("Calendar.startOfDay x 10 000 (calibration)", "", calendarMs, "-")
        let wellness = PerfData.wellness
        let scanMs = PerfTable.time(3) {
            for _ in 0..<100 { _ = wellness.first { calendar.isDate($0.day, inSameDayAs: PerfData.now) } }
        }
        PerfTable.row("today's check-in by isDate(inSameDayAs:) x 100", "\(wellness.count) check-ins, oldest first", scanMs, "-")
        let languageMs = PerfTable.time(3) { for _ in 0..<10_000 { _ = AppLanguage.current } }
        PerfTable.row("AppLanguage.current x 10 000", "", languageMs, "-")

        // reload() and Today
        let mirror = PhoneMirror.perf(summaries: try library.summaries())

        mirror.invalidate()
        let reloadMs = PerfTable.time(1) { mirror.reload(library: library) }
        PerfTable.row("reload() after summaries: widget + achievements + watch", "\(n) sessions", reloadMs,
                               "per reload; counts \(PerfTable.counts(mirror))")
        mirror.invalidate()
        let snapshotMs = PerfTable.time(1) { _ = try? mirror.readinessSnapshot.encoded() }
        PerfTable.row("  widget snapshot (cold load cache)", "", snapshotMs, "per reload, check-in, HRV, Health")
        let achievementsMs = PerfTable.time(3) { _ = mirror.achievements }
        PerfTable.row("  Achievements.evaluate (with challenges)", "", achievementsMs, "per reload and per log change")
        let watchMs = PerfTable.time(3) { _ = mirror.watchSettings(library: library) }
        PerfTable.row("  WatchSettings (context + max HR + pitches)", "", watchMs, "per reload, per foreground")

        mirror.invalidate()
        let coldToday = PerfTable.time(1) { mirror.renderToday() }
        PerfTable.row("Today, first render after reload", "", coldToday, "per reload; counts \(PerfTable.counts(mirror))")
        mirror.counts = [:]
        let warmToday = PerfTable.time(1) { mirror.renderToday() }
        PerfTable.row("Today, render again (load cache warm)", "", warmToday, "per state change on Today")
        mirror.phoneFixes = true
        mirror.invalidate()
        let fixedToday = PerfTable.time(1) { mirror.renderToday() }
        PerfTable.row("Today, first render, iPhone fixes (hints, load target)", "", fixedToday,
                      "per reload; counts \(PerfTable.counts(mirror))")
        mirror.counts = [:]
        let fixedWarm = PerfTable.time(1) { mirror.renderToday() }
        PerfTable.row("Today, render again, iPhone fixes", "", fixedWarm, "per state change on Today")
        mirror.phoneFixes = false
        // Anchored when it started, as `AppModel.startPlan` does.
        mirror.settings.trainingPlan = mirror.anchoredPlan(TrainingPlan(kind: .preseason, start: PerfData.now.addingTimeInterval(-15 * 86_400),
                                                                        weeks: 6))
        mirror.invalidate()
        let planToday = PerfTable.time(1) { mirror.renderToday() }
        PerfTable.row("Today, first render with a running preseason plan", "", planToday,
                      "per reload while a plan runs; counts \(PerfTable.counts(mirror))")
        mirror.phoneFixes = true
        mirror.invalidate()
        let planFixed = PerfTable.time(1) { mirror.renderToday() }
        PerfTable.row("Today, first render with the plan, iPhone fixes", "", planFixed,
                      "per reload while a plan runs; counts \(PerfTable.counts(mirror))")
        mirror.counts = [:]
        let planAgain = PerfTable.time(1) { mirror.renderToday() }
        PerfTable.row("Today with the plan, render again, iPhone fixes", "", planAgain,
                      "per state change on Today while a plan runs; counts \(PerfTable.counts(mirror))")
        mirror.now = PerfData.now.addingTimeInterval(3600)
        mirror.counts = [:]
        let planHour = PerfTable.time(1) { mirror.renderToday() }
        PerfTable.row("Today with the plan, an hour later, iPhone fixes", "", planHour,
                      "per hour while a plan runs; counts \(PerfTable.counts(mirror))")
        mirror.now = PerfData.now.addingTimeInterval(86_400)
        mirror.counts = [:]
        let planDay = PerfTable.time(1) { mirror.renderToday() }
        PerfTable.row("Today with the plan, a day later, iPhone fixes", "", planDay,
                      "per day while a plan runs; counts \(PerfTable.counts(mirror))")
        mirror.now = PerfData.now
        let planMs = PerfTable.time(3) { mirror.forgetReadiness(); _ = mirror.planSnapshot }
        PerfTable.row("  planSnapshot, computed (with readiness and step)", "", planMs,
                      "per read before V8, once per change of its key after")
        let planAgainMs = PerfTable.time(5) { _ = mirror.planSnapshot }
        PerfTable.row("  planSnapshot, read again", "", planAgainMs, "4 times per Today render while a plan runs")
        mirror.phoneFixes = false
        mirror.settings.trainingPlan = nil
        mirror.invalidate()
        let adviceMs = PerfTable.time(3) { _ = mirror.advice }
        PerfTable.row("  advice", "", adviceMs, "per Today render (several times)")
        let weekMs = PerfTable.time(3) { _ = mirror.weekPlan }
        PerfTable.row("  weekPlan", "", weekMs, "per Today render, Schedule")
        let readinessMs = PerfTable.time(5) { mirror.forgetReadiness(); _ = mirror.readiness }
        PerfTable.row("  readiness, computed", "", readinessMs, "once per change of its key (cached)")
        let readinessHitMs = PerfTable.time(5) { _ = mirror.readiness }
        PerfTable.row("  readiness, cached read (input + key)", "", readinessHitMs, "about 10 times per Today render")
        let input = mirror.readinessInput
        let light = mirror.readiness
        let context = input.context(calendar: PerfData.calendar)
        for id in ["wellness", "sleep", "restingHR", "hrv"] {
            let componentMs = PerfTable.time(5) {
                _ = ReadinessCalculator.component(id, input: input, at: PerfData.now, context: context, calendar: PerfData.calendar)
            }
            PerfTable.row("    readiness sign \(id)", "", componentMs, "per readiness, per morning in levels")
        }
        let scoreMs = PerfTable.time(5) { _ = ReadinessScoring.score(light, input: input, calendar: PerfData.calendar) }
        PerfTable.row("  readiness score", "", scoreMs, "per render, per reload")
        let adjustmentMs = PerfTable.time(3) { mirror.forgetReadiness(); _ = mirror.trainingAdjustment }
        PerfTable.row("  trainingAdjustment, computed (with readiness)", "", adjustmentMs, "once per change of its key (cached)")
        let adjustmentHitMs = PerfTable.time(5) { _ = mirror.trainingAdjustment }
        PerfTable.row("  trainingAdjustment, cached read (key)", "", adjustmentHitMs, "3 times per Today render, 6 with a plan")
        let loadMs = PerfTable.time(3) { mirror.invalidate(); _ = mirror.loadState }
        PerfTable.row("  LoadCalibration.learn + TrainingMemory.build", "", loadMs, "once per reload and per hour (cached)")
        let keyMs = PerfTable.time(5) { _ = mirror.loadStateKey }
        PerfTable.row("  loadState cache key (hash)", "", keyMs, "every trainingMemory read")
        let trendMs = PerfTable.time(5) { _ = mirror.loadTrend }
        PerfTable.row("  loadTrend", "", trendMs, "several times per render")
        let levelsMs = PerfTable.time(3) {
            _ = mirror.readinessLevels(from: PerfData.calendar.date(byAdding: .day, value: -6, to: PerfData.now) ?? PerfData.now)
        }
        PerfTable.row("  readiness levels, 7 mornings", "", levelsMs, "per trainingAdjustment")

        // Trends tab
        let recordsMs = PerfTable.time(5) { _ = Trends.records(summaries) }
        PerfTable.row("Trends.records", "\(n) sessions", recordsMs, "per Trends render")
        let season = Season.containing(PerfData.now)
        let seasonMs = PerfTable.time(5) { _ = SeasonCalculator.summary(summaries, season: season) }
        PerfTable.row("SeasonCalculator.summary", "", seasonMs, "per Season render")
        let ratingMs = PerfTable.time(5) {
            _ = PlayerRatingCalculator.rating(summaries: summaries, season: season, position: .midfielder, now: PerfData.now)
        }
        PerfTable.row("PlayerRatingCalculator.rating", "", ratingMs, "per player card")
        let weeklyMs = PerfTable.time(5) { _ = Trends.weekly(summaries, weeks: 52, now: PerfData.now) { $0.load } }
        PerfTable.row("Trends.weekly, 52 weeks", "", weeklyMs, "per Trends render")
        let recoveryMs = PerfTable.time(3) { _ = RecoveryTrends.all(input, calendar: PerfData.calendar) }
        PerfTable.row("RecoveryTrends.all, 4 weeks", "", recoveryMs, "once per change of its key (cached)")
        let subtitleMs = PerfTable.time(3) { mirror.forgetReadiness(); mirror.renderTrendsSubtitle() }
        PerfTable.row("Trends, Recovery subtitle, first after a change", "", subtitleMs, "per change of the readiness key")
        let subtitleHitMs = PerfTable.time(5) { mirror.renderTrendsSubtitle() }
        PerfTable.row("Trends, Recovery subtitle, again", "", subtitleHitMs, "per Trends render")
        let scoreTrendMs = PerfTable.time(3) { _ = ReadinessScoring.trend(input, calendar: PerfData.calendar) }
        PerfTable.row("ReadinessScoring.trend, 4 weeks", "", scoreTrendMs, "per Recovery render")
        let calibration = mirror.loadState.calibration
        let reviewMs = PerfTable.time(3) {
            _ = WeeklyReview.build(WeeklyReviewInput(now: PerfData.now, sessions: summaries, extras: PerfData.activityLog,
                                                     calibration: calibration, readiness: input, fixtures: PerfData.fixtures,
                                                     schedule: settings.schedule, warmUps: PerfData.warmUps))
        }
        PerfTable.row("WeeklyReview.build", "", reviewMs, "per week review render")

        // Backup
        var contents = BackupContents(createdAt: PerfData.now, appVersion: "1.0", sessions: records, settings: mirror.settings,
                                      wellness: PerfData.wellness, morningHRV: PerfData.morningHRV, fixtures: PerfData.fixtures,
                                      warmUps: PerfData.warmUps, activityLog: PerfData.activityLog,
                                      morningHeartRate: PerfData.morningHeartRate)
        contents.painLog = PerfData.painLog
        contents.gymLog = PerfData.gymLog
        contents.videoTests = PerfData.videoTests
        var data = Data()
        let encodeMs = try PerfTable.time(1) { data = try BackupArchive.encode(contents) }
        PerfTable.row("BackupArchive.encode", "\(n) records, \(data.count / 1_048_576) MB", encodeMs,
                               "30 s after a reload (iCloud), per manual backup")
        let restoreMs = try PerfTable.time(1) { _ = try BackupArchive.read(data) }
        PerfTable.row("BackupArchive.read", "", restoreMs, "per restore")
    }

    /// The reindex alone, to compare two builds back to back.
    static func reindexOnly() throws {
        let store = EncodedSessionStore()
        let library = SessionLibrary(store: store, calendar: PerfData.calendar)
        for record in PerfData.records {
            _ = try? library.save(record, settings: PerfData.settings, now: record.startDate.addingTimeInterval(3600))
        }
        let before = store.summaryReads
        let duration = try ContinuousClock().measure { try library.reindex(settings: PerfData.settings, now: PerfData.now) }
        row("SessionLibrary.reindex alone", "\(PerfData.records.count) sessions", ms(duration),
            "full summary reads \(store.summaryReads - before)")
    }

    /// Everything the measured paths produce for the synthetic data, as text, for 60 days back from `PerfData.now`:
    /// written before and after a change, the two files must be identical. The mirror keeps its caches from day to day,
    /// so a key that missed the new day would show here.
    static func fingerprint(to path: String, onlyCharts: Bool = false) throws {
        let mirror = PhoneMirror.perf()
        let calendar = PerfData.calendar
        var lines: [String] = []
        func add(_ label: String, _ value: Any) { lines.append("\(label): \(String(describing: value))") }
        add("hash seed", "abc".hashValue)
        for back in 0..<60 {
            mirror.now = PerfData.now.addingTimeInterval(-Double(back) * 86_400)
            let input = mirror.readinessInput
            if onlyCharts {
                if back % 7 == 0 { add("recovery \(back)", RecoveryTrends.all(input, calendar: calendar)) }
                continue
            }
            let light = mirror.readiness
            add("readiness \(back)", light)
            add("score \(back)", ReadinessScoring.report(light, input: input, calendar: calendar))
            add("levels \(back)", mirror.readinessLevels(from: calendar.date(byAdding: .day, value: -6, to: mirror.now) ?? mirror.now)
                .sorted { $0.key < $1.key })
            add("advice \(back)", mirror.advice)
            add("week \(back)", mirror.weekPlan)
            add("adjustment \(back)", mirror.trainingAdjustment)
            add("snapshot \(back)", mirror.readinessSnapshot)
            add("target \(back)", mirror.loadTarget as Any)
            add("bedtime \(back)", mirror.bedtimePlan as Any)
            add("target for advice \(back)", mirror.loadTarget(for: mirror.advice) as Any)
            for id in ["wellness", "sleep", "restingHR", "hrv"] {
                add("hint \(id) \(back)", PersonalInsights.rowHint(component: id, mirror.insightInput, calendar: calendar) as Any)
                mirror.phoneFixes = true
                add("hint without advice \(id) \(back)", mirror.personalHint(id) as Any)
                mirror.phoneFixes = false
            }
            if back % 7 == 0 {
                add("recovery \(back)", mirror.recoveryTrends)
                add("scoreTrend \(back)", ReadinessScoring.trend(input, calendar: calendar))
                add("insights \(back)", PersonalInsights.all(mirror.insightInput, calendar: calendar))
                add("achievements \(back)", mirror.achievements)
                add("records \(back)", Trends.records(mirror.summaries))
            }
        }
        try lines.joined(separator: "\n").write(toFile: path, atomically: true, encoding: .utf8)
    }

    /// The plan's outputs for 60 days back from `PerfData.now`, with a pre-season and then a comeback stored, each
    /// starting and ending inside the 60 days; the mirror keeps its caches from day to day, as in `fingerprint`. The
    /// anchor's weekday efforts are written sorted, since a dictionary prints in the order of the hash seed.
    static func planFingerprint(to path: String) throws {
        var lines: [String] = []
        func add(_ label: String, _ value: Any) { lines.append("\(label): \(String(describing: value))") }
        add("hash seed", "abc".hashValue)
        let plans = [TrainingPlan(kind: .preseason, start: PerfData.now.addingTimeInterval(-50 * 86_400), weeks: 6),
                     TrainingPlan(kind: .comeback, start: PerfData.now.addingTimeInterval(-26 * 86_400), weeks: 3)]
        for plan in plans {
            let mirror = PhoneMirror.perf()
            mirror.phoneFixes = true
            let anchored = mirror.anchoredPlan(plan)
            mirror.settings.trainingPlan = anchored
            mirror.invalidate()
            func plain(_ anchor: PlanAnchor?) -> String {
                guard var anchor else { return "nil" }
                let efforts = anchor.effortByWeekday.sorted { $0.key < $1.key }
                anchor.effortByWeekday = [:]
                return "\(anchor), efforts \(efforts)"
            }
            add("\(plan.kind) anchor", plain(anchored.anchor))
            for back in 0..<60 {
                mirror.now = PerfData.now.addingTimeInterval(-Double(back) * 86_400)
                let label = "\(plan.kind) \(back)"
                if var snapshot = mirror.planSnapshot {
                    let anchor = snapshot.anchor == anchored.anchor ? "stored" : plain(snapshot.anchor)
                    let stored = snapshot.plan == anchored ? "stored" : plain(snapshot.plan.anchor)
                    snapshot.anchor = nil
                    snapshot.plan.anchor = nil
                    add("plan \(label)", "\(snapshot), anchor \(anchor), plan anchor \(stored)")
                } else {
                    add("plan \(label)", "nil")
                }
                add("levels \(label)", mirror.readinessLevels(from: plan.start).sorted { $0.key < $1.key })
                let advice = mirror.advice
                add("advice \(label)", advice)
                add("day adjustment \(label)", mirror.dayAdjustment)
                add("adjustment \(label)", mirror.trainingAdjustment)
                add("week target \(label)", mirror.weekPlanTarget as Any)
                add("week \(label)", mirror.weekPlan)
                add("target \(label)", mirror.loadTarget(for: advice) as Any)
            }
        }
        try lines.joined(separator: "\n").write(toFile: path, atomically: true, encoding: .utf8)
    }

    static func ms(_ duration: Duration) -> Double {
        Double(duration.components.seconds) * 1000 + Double(duration.components.attoseconds) / 1e15
    }

    static func counts(_ mirror: PhoneMirror) -> String {
        mirror.counts.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
    }
}
