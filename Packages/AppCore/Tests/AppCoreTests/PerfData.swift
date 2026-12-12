import Foundation
@testable import AppCore

/// Two seasons of a player who trains on Tuesday and Thursday and plays on Saturday: about 300 sessions with
/// 1 Hz GPS and heart rate, matches in halves, a morning check-in every day, sleep and morning HRV, the gym and
/// mobility log, fixtures and pain entries. Deterministic: the same numbers on every run and platform.
/// The lists keep what the phone keeps: a year of check-ins and HRV, 60 nights and 70 resting heart rates from
/// Health (`AppModel.refreshHealth`), 60 days of the activity log, 200 warm-ups; oldest first, as the stores load them.
enum PerfData {
    static let calendar: Calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague") ?? TimeZone(secondsFromGMT: 3600)!)
    /// Monday 30 November 2026, 12:00 in Prague.
    static let now = Date(timeIntervalSince1970: 1_796_036_400)
    static let days = 728

    struct Plan: Sendable {
        var start: Date
        var kind: SessionKind
        var minutes: Int
        var seed: UInt64
    }

    /// Tuesday and Thursday trainings at 18:00, Saturday matches at 10:00 or 15:00 and a midweek cup match early in
    /// most months; no matches in the summer and winter breaks, and no training over Christmas.
    static let plan: [Plan] = {
        var out: [Plan] = []
        let today = calendar.startOfDay(for: now)
        var random = DemoRandom(seed: 7)
        for offset in stride(from: days, through: 1, by: -1) {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let weekday = calendar.component(.weekday, from: day)
            let month = calendar.component(.month, from: day)
            let dayOfMonth = calendar.component(.day, from: day)
            let summerBreak = (month == 6 && dayOfMonth > 20) || (month == 7 && dayOfMonth < 15)
            let winterBreak = (month == 12 && dayOfMonth > 15) || (month == 1) || (month == 2 && dayOfMonth < 7)
            let christmas = (month == 12 && dayOfMonth > 20) || (month == 1 && dayOfMonth < 6)
            let inBreak = summerBreak || winterBreak
            let seed = UInt64(offset) * 31 + 5
            switch weekday {
            case 3, 5:
                guard !christmas else { continue }
                // Now and then a training is missed.
                guard random.next() > 0.03 else { continue }
                let minutes = 60 + Int(random.next() * 40)
                out.append(Plan(start: day.addingTimeInterval(18 * 3600), kind: .training, minutes: minutes, seed: seed))
            case 4:
                guard !inBreak, dayOfMonth <= 7, ![6, 7, 8, 12].contains(month) else { continue }
                out.append(Plan(start: day.addingTimeInterval(17.5 * 3600), kind: .match, minutes: 90, seed: seed))
            case 7:
                guard !inBreak else { continue }
                let hour = random.next() < 0.5 ? 10 : 15
                out.append(Plan(start: day.addingTimeInterval(Double(hour) * 3600), kind: .match, minutes: 90, seed: seed))
            default:
                continue
            }
        }
        return out
    }()

    static let pitches = DemoData.pitches

    /// The full recordings, oldest first, with the demo's fitness tests (three submax runs and a 30-15 IFT) two hours
    /// after that evening's training.
    static let records: [SessionRecord] = {
        let tests = DemoData.fitnessTests(now: now, calendar: calendar).map { test in
            var moved = test
            moved.startDate = test.startDate.addingTimeInterval(2 * 3600)
            return moved
        }
        return (plan.enumerated().map { index, entry in record(entry, index: index) } + tests).sorted { $0.startDate < $1.startDate }
    }()

    static func record(_ entry: Plan, index: Int) -> SessionRecord {
        var record = session(kind: entry.kind, startDate: entry.start, minutes: entry.minutes, seed: entry.seed)
        record.details = details(entry, index: index, base: record.details)
        return record
    }

    static func details(_ entry: Plan, index: Int, base: SessionDetails) -> SessionDetails {
        var random = DemoRandom(seed: entry.seed &+ 1)
        var details = base
        details.name = entry.kind == .match ? "League match" : "Training"
        details.effort = random.next() < 0.88 ? 4 + Int(random.next() * 5) : nil
        details.pitchID = pitches[index % 2].id
        if entry.kind == .match {
            details.opponent = "Opponent \(index % 14)"
            details.goalsFor = Int(random.next() * 4)
            details.goalsAgainst = Int(random.next() * 3)
            if random.next() < 0.6 {
                details.diary = MatchDiary(minutesPlayed: random.next() < 0.8 ? 90 : 60, position: .midfielder,
                                           goals: Int(random.next() * 2), assists: Int(random.next() * 2),
                                           rating: 5 + Int(random.next() * 4), isHome: index % 2 == 0)
            }
        }
        if random.next() < 0.7 {
            details.temperatureC = 4 + random.next() * 20
        }
        return details
    }

    /// A watch recording like `DemoData.session`, `minutes` long (a match in two halves of 45 with a 15-minute
    /// break), heart rate every second as from a chest strap.
    static func session(kind: SessionKind, startDate: Date, minutes: Int, seed: UInt64) -> SessionRecord {
        var random = DemoRandom(seed: seed)
        let periods = kind == .match ? 2 : 1
        let periodSeconds = kind == .match ? 45 * 60 : minutes * 60
        let breakSeconds = 15 * 60
        var recorder = SessionRecorder(
            id: DemoRandom.uuid(seed: seed), kind: kind, startDate: startDate, plannedPeriods: periods,
            plannedPeriodMinutes: kind == .match ? 45 : nil,
            capabilities: DeviceCapabilities(heartRate: true, gps: true, highRateMotion: false)
        )
        let offsetter = Offsetter(origin: DemoData.pitchOrigin)
        var time = 0.0
        var heartRate = 105.0
        var x = 52.0, y = 34.0, heading = random.next() * 2 * .pi
        var fastEffort: [Double] = []
        let wavePeriod = 35 + random.next() * 10
        for period in 0..<periods {
            if period == 0 { _ = recorder.start(at: time) } else { _ = recorder.startNextPeriod(at: time) }
            let home: (x: Double, y: Double) = period % 2 == 0 ? (60, 44) : (45, 24)
            for second in 0..<periodSeconds {
                if fastEffort.isEmpty && random.next() < (kind == .match ? 0.006 : 0.009) {
                    let sprint = random.next() < 0.35
                    let peak = sprint ? 25.8 + random.next() * 2.6 : 20.4 + random.next() * 4.2
                    let held = sprint ? 2 : 3 + Int(random.next() * 3)
                    fastEffort = [peak - 8] + Array(repeating: peak, count: held) + [peak - 10]
                }
                let speedKmh: Double
                if !fastEffort.isEmpty {
                    speedKmh = fastEffort.removeFirst() + (random.next() - 0.5) * 0.6
                } else {
                    let wave = 0.5 + 0.5 * sin(Double(second) / wavePeriod)
                    speedKmh = random.next() < 0.12 ? random.next() * 3 : 2 + wave * 7 + random.next() * 3
                }
                heading += (random.next() - 0.5) * 0.7
                let pull = atan2(home.y - y, home.x - x)
                heading += 0.15 * sin(pull - heading)
                let step = speedKmh / 3.6
                x = min(104, max(1, x + cos(heading) * step))
                y = min(67, max(1, y + sin(heading) * step))
                if x <= 1 || x >= 104 || y <= 1 || y >= 67 { heading += .pi / 2 }
                let target = 128 + speedKmh * 3 + Double(second) / Double(periodSeconds) * 10
                heartRate += (target - heartRate) * 0.04 + (random.next() - 0.5) * 1.5
                let jitter = 0.8 * sin(time / 23 + Double(seed % 1000))
                recorder.add(location: LocationSample(time: time, coordinate: offsetter.coordinate(x: x + jitter, y: y + jitter),
                                                      horizontalAccuracy: 4 + random.next() * 4))
                recorder.add(heartRate: HeartRateSample(time: time, bpm: min(196, heartRate)))
                time += 1
            }
            if period < periods - 1 {
                _ = recorder.endPeriod(at: time)
                time += Double(breakSeconds)
            }
        }
        return recorder.finish(at: time) ?? recorder.record
    }

    static var settings: AppSettings {
        var settings = AppSettings()
        settings.onboardingDone = true
        settings.birthYear = 1994
        settings.position = .midfielder
        settings.foot = .right
        settings.pitches = pitches
        settings.checkInReminderHour = 8
        settings.warmUpReminder = true
        settings.schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60),
                                                      TeamSession(weekday: 5, startMinutes: 18 * 60)])
        settings.suggestExtraActivities = true
        settings.extraActivities = [.gymStrength, .mobility, .easyRun]
        settings.bedtimeReminder = true
        settings.habitQuestions = true
        settings.country = "CZ"
        settings.club = DemoData.club
        settings.competition = DemoData.competition
        settings.fixtureSource = .calendarLink
        settings.painLogConsent = now.addingTimeInterval(-300 * 86_400)
        return settings
    }

    private static func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: -offset, to: calendar.startOfDay(for: now)) ?? now
    }

    /// Every morning of the last year.
    static let wellness: [WellnessEntry] = {
        var random = DemoRandom(seed: 41)
        return (0..<365).reversed().map { offset in
            func item() -> Int { 2 + Int(random.next() * 3.2) }
            var entry = WellnessEntry(day: day(offset), fatigue: item(), sleepQuality: item(), soreness: item(), stress: item(),
                                      mood: item())
            entry.alcohol = random.next() < 0.15 ? .oneOrTwo : .zero
            entry.lateCaffeine = random.next() < 0.3
            entry.outsideStress = 1 + Int(random.next() * 4.99)
            if offset % 97 == 40 { entry.ill = true }
            return entry
        }
    }()

    /// What Health gives for the last 60 nights.
    static let sleepNights: [SleepNight] = {
        var random = DemoRandom(seed: 42)
        return (0..<60).reversed().map { offset in
            let hours = 6.2 + random.next() * 2.2
            let wake = 400 + Int(random.next() * 60)
            let deep = 60 + random.next() * 20
            let rem = hours * 60 * 0.22
            let stages = SleepStageBreakdown(awakeSeconds: (12 + random.next() * 10) * 60, remSeconds: rem * 60,
                                             coreSeconds: (hours * 60 - deep - rem) * 60, deepSeconds: deep * 60,
                                             deepFirstHalfSeconds: deep * 60 * 0.75, remFirstHalfSeconds: rem * 60 * 0.3)
            return SleepNight(day: day(offset), asleepSeconds: hours * 3600,
                              endedAt: calendar.date(byAdding: .minute, value: wake, to: day(offset)), stages: stages)
        }
    }()

    static let restingHeartRate: [DailyValue] = {
        var random = DemoRandom(seed: 43)
        return (0..<70).reversed().map { DailyValue(day: day($0), value: (50 + random.next() * 6).rounded()) }
    }()

    /// A strap user who measures on most mornings.
    static let morningHRV: [DailyValue] = {
        var random = DemoRandom(seed: 44)
        return (0..<365).reversed().compactMap { offset in
            random.next() < 0.8 ? DailyValue(day: day(offset), value: log(50 + random.next() * 20)) : nil
        }
    }()

    static let morningHeartRate: [DailyValue] = {
        var random = DemoRandom(seed: 45)
        return morningHRV.map { DailyValue(day: $0.day, value: (46 + random.next() * 6).rounded()) }
    }()

    /// FIFA 11+ before most sessions; the app keeps the last 200.
    static let warmUps: [Date] = Array(plan.map { $0.start.addingTimeInterval(-30 * 60) }.suffix(200))

    /// Gym twice a week, mobility twice, an easy run once, for the 60 days the app keeps.
    static let activityLog: [ActivityLogEntry] = (0..<60).reversed().compactMap { offset in
        let weekday = calendar.component(.weekday, from: day(offset))
        let date = day(offset).addingTimeInterval(19 * 3600)
        switch weekday {
        case 2: return ActivityLogEntry(day: date, kind: .gymStrength, done: true, workout: .heavyLegs, minutes: 45, effort: 6)
        case 4: return ActivityLogEntry(day: date, kind: .mobility, done: true, minutes: 20, effort: 2,
                                        mobility: MobilitySetKey(.evening, .short))
        case 6: return ActivityLogEntry(day: date, kind: .gymUpperCore, done: offset % 3 != 0, minutes: 30, effort: 5)
        case 1: return ActivityLogEntry(day: date, kind: .easyRun, done: true, minutes: 30, effort: 4)
        default: return nil
        }
    }

    /// The gym diary of two years: the demo log's sessions repeated twice a week.
    static let gymLog: GymLog = {
        let base = DemoData.gymLog(now: now, calendar: calendar).sessions
        guard !base.isEmpty else { return GymLog() }
        var sessions: [GymSessionLog] = []
        for week in 0..<(days / 7) {
            for (n, weekday) in [0, 3].enumerated() {
                var session = base[(week + n) % base.count]
                session.id = DemoRandom.uuid(seed: UInt64(5_000 + week * 2 + n))
                session.date = day(week * 7 + weekday).addingTimeInterval(19 * 3600)
                sessions.append(session)
            }
        }
        return GymLog(sessions: sessions)
    }()

    /// The current season's calendar: every Saturday match since August and twelve weeks ahead.
    static let fixtures: [AppCore.Fixture] = {
        let seasonStart = calendar.date(from: DateComponents(year: 2026, month: 8, day: 1)) ?? now
        let past = plan.filter { $0.kind == .match && $0.start >= seasonStart }.map(\.start)
        let future = (1...12).compactMap { week -> Date? in
            let saturday = calendar.date(byAdding: .day, value: 5 + 7 * (week - 1), to: calendar.startOfDay(for: now))
            return saturday.map { $0.addingTimeInterval(15 * 3600) }
        }
        return (past + future).enumerated().map { index, kickoff in
            AppCore.Fixture(id: "perf-\(index)", kickoff: kickoff, opponent: "Opponent \(index % 14)", isHome: index % 2 == 0,
                    competition: DemoData.competition, source: .calendarLink)
        }
    }()

    /// A dozen knocks over the year, the latest still open.
    static let painLog: PainLog = {
        let regions: [BodyRegion] = [.ankle, .knee, .hamstring, .calf, .groin, .hip]
        let entries = (0..<12).map { index -> PainEntry in
            let offset = 3 + index * 29
            let recorded = day(offset).addingTimeInterval(20 * 3600)
            return PainEntry(id: DemoRandom.uuid(seed: UInt64(9_000 + index)), region: regions[index % regions.count],
                             level: 2 + index % 4, onset: index % 2 == 0 ? .sudden : .gradual, since: recorded,
                             recordedAt: recorded, clearedAt: index == 0 ? nil : recorded.addingTimeInterval(5 * 86_400))
        }
        return PainLog(entries: entries)
    }()

    static let videoTests: VideoTestLog = DemoData.videoTests(now: now, calendar: calendar)

    /// The library as the phone holds it after `count` sessions were saved, newest first.
    static func library(count: Int? = nil) -> SessionLibrary {
        let library = SessionLibrary(store: InMemorySessionStore(), calendar: calendar)
        let chosen = count.map { Array(records.suffix($0)) } ?? records
        for record in chosen {
            _ = try? library.save(record, settings: settings, now: record.startDate.addingTimeInterval(3 * 3600))
        }
        return library
    }

    /// The sessions of the last 120 days without their tracks: dates, kinds and details for the calculators that
    /// read no movement data, cheap enough for the regular suite.
    static let lightSummaries: [SessionSummary] = plan.enumerated()
        .filter { $0.element.start > now.addingTimeInterval(-120 * 86_400) }
        .map { index, entry in
            var record = SessionRecord(id: DemoRandom.uuid(seed: entry.seed), kind: entry.kind, startDate: entry.start,
                                       plannedPeriods: entry.kind == .match ? 2 : 1,
                                       intervals: [ActiveInterval(period: 0, start: 0, end: Double(entry.minutes * 60))])
            record.details = details(entry, index: index, base: record.details)
            return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: settings,
                                                                            context: AnalysisContext(currentYear: 2026)))
        }
        .sorted { $0.startDate > $1.startDate }

    /// Summaries of every session, analysed as they arrived (each with the anchors of its own day).
    static let summaries: [SessionSummary] = (try? library().summaries()) ?? []
}

/// A store that keeps every summary and record encoded, as the phone's SwiftData store does
/// (iOSApp/Persistence/SwiftDataStores.swift): `summaries()` decodes every summary, `record` decodes one record.
/// It counts the full reads, the cost that grows with the library.
final class EncodedSessionStore: SessionStore {
    private var rows: [UUID: (summary: Data, record: Data)] = [:]
    private(set) var summaryReads = 0
    /// Records encoded and written (`save`); a reindex must write summaries only.
    private(set) var recordWrites = 0
    /// Summaries written by `save` and `saveSummary`.
    private(set) var summaryWrites = 0

    /// Rows whose summary bytes no longer decode, as in SwiftDataSessionStore: `summaries()` leaves them out,
    /// `storedIDs()` lists them, and a new summary (`save`, `saveSummary`) makes them readable again.
    private var unreadable: Set<UUID> = []

    /// What `rowStamp` answers; `touch` moves it, as a changed row would.
    private var stamps: [UUID: Date] = [:]

    func touch(_ id: UUID) {
        stamps[id] = Date(timeIntervalSince1970: (stamps[id]?.timeIntervalSince1970 ?? 0) + 1)
    }

    func rowStamp(_ id: UUID) throws -> Date? { stamps[id] }

    func hideSummary(_ id: UUID) {
        unreadable.insert(id)
    }

    func storedIDs() throws -> [UUID] {
        Array(rows.keys)
    }

    func summaries() throws -> [SessionSummary] {
        summaryReads += 1
        let decoder = JSONDecoder()
        return try rows.filter { !unreadable.contains($0.key) }.values.map { try decoder.decode(SessionSummary.self, from: $0.summary) }.sorted { $0.startDate > $1.startDate }
    }

    func record(_ id: UUID) throws -> SessionRecord {
        guard let row = rows[id] else { throw SessionStoreError.notFound(id) }
        return try SessionCodec.decode(row.record)
    }

    func save(_ record: SessionRecord, summary: SessionSummary) throws {
        rows[record.id] = (try JSONEncoder().encode(summary), try SessionCodec.encode(record))
        unreadable.remove(record.id)
        recordWrites += 1
        summaryWrites += 1
    }

    func storedRecord(_ id: UUID) throws -> StoredRecord {
        guard let row = rows[id] else { throw SessionStoreError.notFound(id) }
        let data = row.record
        return StoredRecord(id: id) { try SessionCodec.decode(data) }
    }

    func saveSummary(_ summary: SessionSummary) throws {
        guard let row = rows[summary.id] else { throw SessionStoreError.notFound(summary.id) }
        rows[summary.id] = (try JSONEncoder().encode(summary), row.record)
        unreadable.remove(summary.id)
        summaryWrites += 1
    }

    /// Bytes no codec reads, as a damaged file would be.
    func breakRecord(_ id: UUID) {
        rows[id]?.record = Data("not a session".utf8)
    }

    func delete(_ id: UUID) throws {
        rows[id] = nil
        unreadable.remove(id)
    }
}
